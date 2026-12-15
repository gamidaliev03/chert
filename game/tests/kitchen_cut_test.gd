extends SceneTree

const Slot:=preload("res://core/slot.gd")
const Take:=preload("res://core/kitchen_cut.gd")
const Clips:=preload("res://audio/drama.gd").LINES

class Local extends Slot:
	var record:Dictionary
	func load_latest() -> Dictionary:
		return record.duplicate(true)
	func write(data:Dictionary) -> bool:
		record=data.duplicate(true)
		revision+=1
		return true

var errors:=0
var checks:=0


func _initialize() -> void:
	run.call_deferred()


func expect(ok:bool,note:String) -> void:
	checks+=1
	if not ok:
		push_error(note)
		errors+=1


func run() -> void:
	var sources:=""
	for file in ["sim/serial_scenes","core/friday","core/wheel_ride"]:
		sources+=FileAccess.get_file_as_string("res://"+file+".gd")
	var game:=preload("res://core/main.tscn").instantiate()
	var slot:=Local.new()
	game.slot=slot
	root.add_child(game)
	await process_frame
	for tag:String in Clips:
		var clip:Dictionary=Clips[tag]
		var audio:AudioStream=load("res://audio/clips/line_"+tag+".ogg")
		expect(audio!=null and absf(audio.get_length()-clip.seconds)<.10,"Длина реплики "+tag)
		expect(absf(clip.cue.length()/25.-clip.seconds)<.06,"Огибающая "+tag)
		if clip["match"]!="":
			expect(sources.contains(clip["match"]) and game.sound.line_for(clip["match"])==tag,"Строка диалога "+tag)
	game._launch(false,true)
	expect(game.mode=="opening" and not game.hud.hud.visible,"Сразу после начала")
	var at:Vector3=game.player.position
	var before:=slot.revision
	var minutes:float=game.minutes
	var takes:Array=[]
	var view:=true
	var last:=""
	var elapsed:=.0
	for i in 1500:
		if game.mode!="opening":
			break
		game.intro.step(.016667)
		game.sound._process(.016667)
		elapsed+=.016667
		var id:String=game.sound.line_id
		if id!="" and id!=last:
			takes.append(id)
			last=id
			expect(is_instance_valid(game.sound.lip_actor) and float(game.sound.lip_actor.get_meta("voice_jaw"))>=0.,"Привязка к актёру "+id)
		view=view and game.camera.global_transform.is_finite() and game.player.position==at
	expect(view,"Отдельно от физического контроллера")
	expect(takes.size()==Take.TAKES.size() and last=="shift" and elapsed>12. and elapsed<20.,"Первая сцена, все реплики")
	expect(game.mode=="play" and game.hud.hud.visible and game.minutes==minutes and game.camera.fov==63.,"Конец без сдвига часов")
	expect(slot.revision==before and game.player.visual.position.length()<.01 and game.sound.line_id=="","Восстановление позы без второго автосохранения")
	var mom:Transform3D=game.friday.cast.valentina.transform
	var mouse:=InputEventMouseButton.new()
	mouse.pressed=true
	mouse.button_index=MOUSE_BUTTON_LEFT
	var touch:=InputEventScreenTouch.new()
	touch.pressed=true
	var pad:=InputEventJoypadButton.new()
	pad.pressed=true
	pad.button_index=JOY_BUTTON_A
	var key:=InputEventKey.new()
	key.pressed=true
	key.physical_keycode=KEY_E
	for event:InputEvent in [key,touch,mouse,pad]:
		game.friday._kitchen()
		game.intro.start(game,true)
		for i in 19:
			game.intro.step(.05)
		game._unhandled_input(event)
		expect(game.mode=="play" and game.friday.room=="home" and game.player.position==at and game.friday.cast.valentina.transform.is_equal_approx(mom),"Пропуск без перехода по нажатию "+event.get_class())
	game.friday._mother()
	expect(game.sound.line_id=="casserole" and game.dialogue.active,"Разговор с мамой")
	game._close()
	expect(game.sound.line_id=="" and not game.dialogue.active,"Возврат к управлению")
	game._launch(true,true)
	expect(game.mode=="play" and game.player.position.distance_to(at)<.1,"Продолжение без повтора сцены")
	game._launch(false,false)
	expect(game.mode=="play" and not game.friday.active,"Своя точка входа для ужина")
	game.queue_free()
	await process_frame
	await process_frame
	print("KITCHEN  ",checks," проверок, ",errors," ошибок, сцена ",snappedf(elapsed,.01)," с")
	quit(int(errors>0))
