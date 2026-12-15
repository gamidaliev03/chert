extends CanvasLayer

## In-engine photo mode. Freeze the world at the exact frame the user chose.
## Never write a paused trick, a cabin position or a temporary camera to disk.
const Book := preload("res://sim/postcards.gd")
const Gazette:=preload("res://ui/gazette.gd")
var proof_page:Texture2D
var full_page:=PackedByteArray()
var print_job:SubViewport
const Lens := preload("res://ui/viewfinder.gd")
var game
var ui: Lens
var from_ride := false
var orbit := false
var yaw := .0
var pitch := .0
var distance := 4.
var focus := Vector3.ZERO
var prior := Transform3D.IDENTITY
var field := 63.
var mouse := Input.MOUSE_MODE_VISIBLE
var yaw_home := .0
var pitch_home := .0
var distance_home := 4.
var drag := -1
var busy := false
var key := ""
var card := 0
var paid := false
var thumbs := {}
var original: Image
var original_id := ""
var last_note := ""
var note_time := .0
var _since := .0
var _silence := .0
var _return_album := false
var _free_stick := false


func _ready() -> void:
	game=get_parent()
	layer=95
	process_mode=Node.PROCESS_MODE_ALWAYS
	ui=Lens.new()
	add_child(ui)
	ui.album=self
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss()


func reset() -> void:
	_forget_page()
	thumbs.clear()
	original=null
	original_id=""
	key=""
	card=0
	paid=false
	last_note=""
	note_time=.0
	from_ride=false
	dismiss()


func count_cards() -> int:
	return Book.total(game.dinner.state)


func report() -> Dictionary:
	return {"count":count_cards(),"fee":bool(game.dinner.state.get("photo_fee",false)),"subject":key,"card":card,"busy":busy,"printed":full_page.size()}


func dismiss() -> void:
	hide()
	set_process(false)
	set_process_input(false)
	drag=-1


func _appear(mode:String) -> void:
	game.mode=mode
	game.panel=""
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if game.hud.touch:
		game.tactile._clear()
	game.hud.hide()
	show()
	set_process(true)
	set_process_input(true)
	ui.queue_redraw()
	game._publish_qa()


func ride_overlay() -> void:
	_silence=.12
	_appear("ferris")


func _freeze() -> void:
	if game.mode=="modal":
		game._close()
	from_ride=game.mode=="ferris"
	mouse=Input.mouse_mode
	prior=game.camera.transform
	field=game.camera.fov
	orbit=not from_ride and not (game.friday.region!=null and (game.friday.region.in_transit() or game.friday.region.rotor.riding() or game.friday.region.lost.inspecting_yard))
	focus=game.player.global_position+Vector3.UP*(.7 if game.player.crouched else 1.)
	if game.driving:
		focus=game.car.global_position+Vector3.UP*.94
	var axis:=prior.origin-focus
	distance_home=axis.length()
	yaw_home=atan2(axis.x,axis.z)
	pitch_home=atan2(axis.y,Vector2(axis.x,axis.z).length())
	_default_camera()
	_free_stick=Input.get_vector("move_left","move_right","move_forward","move_back").length()<.05
	key=Book.subject(game,from_ride)
	paid=false
	last_note=""
	game.input_buffer=.0
	game.get_tree().paused=true


func camera_mode() -> void:
	if busy:
		return
	_return_album=false
	if game.mode in ["play","modal","ferris"]:
		_freeze()
	if game.mode=="album" and not last_note.is_empty():
		last_note=""
	drag=-1
	_appear("photo")


func _default_camera() -> void:
	yaw=yaw_home
	pitch=pitch_home
	distance=distance_home
	game.camera.transform=prior
	game.camera.fov=field


func gallery() -> void:
	last_note=""
	if game.mode in ["play","modal","ferris"]:
		_freeze()
		_return_album=false
	elif game.mode=="photo":
		_return_album=true
	if key in Book.CARDS:
		card=Book.CARDS.keys().find(key)
	else:
		for i in Book.CARDS.size():
			if not game.dinner.state.get("postcards",{}).has(Book.CARDS.keys()[i]):
				card=i
				break
	_thumbnails()
	_appear("album")


func _thumbnails() -> void:
	var records:Dictionary=game.dinner.state.get("postcards",{})
	for id:String in records:
		if thumbs.has(id) or not (id in Book.CARDS or id=="free"):
			continue
		var data:=str(records[id].get("image",""))
		if data.is_empty() or data.length()>52500:
			continue
		var image:=Image.new()
		if image.load_jpg_from_buffer(Marshalls.base64_to_raw(data))==OK:
			thumbs[id]=ImageTexture.create_from_image(image)


func _exit() -> void:
	_forget_page()
	game.get_tree().paused=false
	_default_camera()
	dismiss()
	if from_ride:
		ride_overlay()
		return
	game.mode="play"
	game.hud.show()
	game._refresh_readout(1.)
	if mouse==Input.MOUSE_MODE_CAPTURED and not game.hud.touch:
		Input.mouse_mode=mouse
	if paid:
		game.hud.message("Все шесть снимков в газете!  +%d ₽ за репортаж."%Book.PAY)
	game._publish_qa()


func _process(dt:float) -> void:
	_silence=maxf(.0,_silence-dt)
	if busy:
		return
	_since+=dt
	if _since>.19 and game.qa:
		_since=.0
		game._publish_qa()
	if note_time>.0:
		note_time-=dt
		if note_time<=0.:
			last_note=""
			ui.queue_redraw()
	if game.mode=="ferris":
		ui.queue_redraw()
	elif game.mode=="photo":
		var axes:=Input.get_vector("move_left","move_right","move_forward","move_back")
		if axes.is_zero_approx():
			_free_stick=true
		elif _free_stick:
			_aim(axes*minf(dt,.065)*316.)


func _aim(delta:Vector2) -> void:
	if orbit:
		yaw-=delta.x*.0055
		pitch=clampf(pitch+delta.y*.0044,-.44,1.34)
		var axis:=Vector3(.0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
		var end:Vector3=game._camera_end(focus,focus+axis*clampf(distance,.95,12.))
		if end.distance_squared_to(focus)>.36:
			game.camera.position=end
			game.camera.look_at(focus)
	else:
		game.camera.rotate_y(-delta.x*.004)
		game.camera.rotation.x=clampf(game.camera.rotation.x-delta.y*.004,-1.26,1.26)
	ui.queue_redraw()


func _capture() -> void:
	if busy or game.mode!="photo":
		return
	busy=true
	ui.hide()
	game._publish_qa()
	# Some WebGL backends present the previous backbuffer to a draw callback.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(game):
		return
	var image:Image=game.get_viewport().get_texture().get_image()
	busy=false
	ui.show()
	if image==null or image.is_empty():
		last_note="Браузер не смог прочитать кадр. Попробуй ещё раз."
		note_time=3.
		ui.queue_redraw()
		game._publish_qa()
		return
	image.convert(Image.FORMAT_RGB8)
	original=image
	original_id=key
	var thumb:=image.duplicate() as Image
	var scale:=minf(352./thumb.get_width(),216./thumb.get_height())
	thumb.resize(maxi(1,roundi(thumb.get_width()*scale)),maxi(1,roundi(thumb.get_height()*scale)),Image.INTERPOLATE_BILINEAR)
	var data:=thumb.save_jpg_to_buffer(.72)
	if data.size()>39000:
		data=thumb.save_jpg_to_buffer(.47)
	_forget_page()
	paid=Book.submit(game.dinner.state,game.friday.campaign.ledger,key,data) or paid
	thumbs[key]=ImageTexture.create_from_image(thumb)
	if not game.street_games.gates() and (game.player.is_on_floor() or from_ride or game.driving):
		game._save()
	else:
		game.save_tick=12.
	last_note=""
	game.sound.cue("latch",-13)
	_appear("proof")


func _forget_page() -> void:
	if is_instance_valid(print_job):
		print_job.queue_free()
	print_job=null
	proof_page=null
	full_page=PackedByteArray()


func _paper() -> void:
	if count_cards()!=6 or not game.dinner.state.get("photo_fee",false):
		return
	_thumbnails()
	last_note=""
	game.sound.cue("task",-14.)
	_appear("edition")
	if proof_page!=null or is_instance_valid(print_job) or DisplayServer.get_name()=="headless":
		return
	print_job=SubViewport.new()
	print_job.size=Gazette.DIMENSIONS
	print_job.disable_3d=true
	print_job.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(print_job)
	var viewport:=print_job
	var press:=Gazette.new()
	press.photos=thumbs
	press.dates=game.dinner.state.get("postcards",{})
	viewport.add_child(press)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(viewport) or viewport!=print_job:
		return
	var rendered:Image=viewport.get_texture().get_image()
	if rendered!=null and not rendered.is_empty():
		rendered.convert(Image.FORMAT_RGB8)
		full_page=rendered.save_jpg_to_buffer(.947)
		proof_page=ImageTexture.create_from_image(rendered)
	else:
		last_note="Не удалось получить полосу. Открой газету ещё раз."
		note_time=3.5
	viewport.queue_free()
	print_job=null
	ui.queue_redraw()
	game._publish_qa()


func _download(id:String) -> void:
	var full:=id==original_id and original!=null
	var data:PackedByteArray
	if id=="gazette" and not full_page.is_empty():
		data=full_page
	elif full:
		data=original.save_jpg_to_buffer(.94)
	elif thumbs.has(id):
		data=Marshalls.base64_to_raw(str(game.dinner.state.postcards[id].image))
	else:
		return
	var file:="Чёрт-%s-%d.jpg"%[id,int(Time.get_unix_time_from_system())]
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(data,file,"image/jpeg")
		last_note="Газета отправлена в загрузки." if id=="gazette" else ("Снимок отправлен в загрузки." if full else "Миниатюра отправлена в загрузки.")
	else:
		var stored:=FileAccess.open("user://"+file,FileAccess.WRITE)
		if stored!=null:
			stored.store_buffer(data)
			stored.close()
			last_note=ProjectSettings.globalize_path("user://"+file)
	note_time=2.6
	ui.queue_redraw()


func _do(action:String) -> void:
	if busy:
		return
	drag=-1
	if action.begins_with("pick_"):
		card=int(action.trim_prefix("pick_"))
		game._publish_qa()
	elif action=="back":
		if game.mode=="spread":
			last_note=""
			_appear("edition")
		elif game.mode=="edition":
			last_note=""
			_appear("album")
		elif game.mode=="ferris":
			game.wheel.leave()
		elif game.mode=="album" and _return_album:
			camera_mode()
		else:
			_exit()
	elif action=="paper":
		_paper()
	elif action=="spread":
		if proof_page!=null:
			last_note=""
			game.sound.cue("choose",-12.)
			_appear("spread")
	elif action=="page":
		_download("gazette")
	elif action=="photo":
		camera_mode()
	elif action=="book":
		gallery()
	elif action=="take":
		_capture()
	elif action=="switch":
		game.wheel.switch()
	elif action=="reset":
		_default_camera()
	elif action in ["zoom","widen"]:
		game.camera.fov=clampf(game.camera.fov+(-4. if action=="zoom" else 4.),28.,90.)
	elif action=="front":
		if orbit:
			_aim(Vector2(PI/.0055,0))
		elif from_ride:
			game.wheel.switch()
			prior=game.camera.transform
			field=game.camera.fov
	elif action=="download":
		_download(key)
	elif action=="postcard":
		_download(Book.CARDS.keys()[card])
	elif action=="free":
		_download("free")
	elif action=="pin":
		var dest:String=Book.CARDS.values()[card][2]
		if from_ride or game.street_games.active():
			last_note="Сначала заверши заезд или спустись с колеса."
			note_time=2.7
		else:
			_exit()
			game.friday._street_pin(dest)
	ui.queue_redraw()


func _input(event:InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if busy or _silence>0.:
		return
	if event is InputEventMouse:
		if event.device==-1:
			return
		if event is InputEventMouseMotion:
			if drag==-2 and game.mode=="photo":
				_aim(event.relative)
			else:
				ui.point(event.position)
			return
		if event is InputEventMouseButton:
			if not event.pressed:
				drag=-1
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and game.mode=="photo":
				_do("zoom" if event.button_index==MOUSE_BUTTON_WHEEL_UP else "widen")
			elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
				_tap(event.position,-2)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_tap(event.position,event.index)
		elif event.index==drag:
			drag=-1
		return
	if event is InputEventScreenDrag:
		if event.index==drag and game.mode=="photo":
			_aim(event.relative)
		return
	if event.is_echo() or not event is InputEventKey and not event is InputEventJoypadButton:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_do("back")
	elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_N and game.mode in ["proof","album"]:
		_do("paper")
	elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_D and game.mode in ["edition","spread"]:
		_do("page")
	elif event.is_action_pressed("album"):
		_do("back" if game.mode=="album" else "book")
	elif event.is_action_pressed("photo"):
		_do("take" if game.mode=="photo" else "photo")
	elif event.is_action_pressed("act") or event.is_action_pressed("ui_accept") or event.is_action_pressed("jump"):
		_do({"photo":"take","proof":"back","ferris":"switch","album":"pin","edition":"spread","spread":"page"}.get(game.mode,""))
	elif game.mode=="album":
		if event.is_action_pressed("move_left"):
			card=posmod(card-1,6)
		if event.is_action_pressed("move_right"):
			card=(card+1)%6
		if event.is_action_pressed("move_forward") or event.is_action_pressed("move_back"):
			card=(card+3)%6
		if event is InputEventKey and event.pressed and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_6:
			card=event.physical_keycode-KEY_1
		ui.queue_redraw()
	elif game.mode=="photo" and event.is_action_pressed("scooter"):
		_do("front")
	elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_D and game.mode=="proof":
		_do("download")


func _tap(position:Vector2,id:int) -> void:
	var action:=ui.hit(position)
	if action.is_empty():
		drag=id
	else:
		_do(action)
