extends Node
## The festival uses a separate camera and light. Only podium records and
## the earned difference enter a campaign. No player, car or bystander is
## moved into the downhill set, and pressing Retry never reloads the city.
const Sim:=preload("res://sim/cart_physics.gd")
const Crossing:=preload("res://sim/crosswalk.gd")
const Course:=preload("res://sim/cart_course.gd")
const Records:=preload("res://sim/cart_records.gd")
const Hill:=preload("res://world/market_hill.gd")
const Stage:=preload("res://world/pushcart/trackside.gd")
const Overlay:=preload("res://ui/cart_overlay.gd")
const Sound:=preload("res://audio/market_hill.gd")
const HOURS:=[11.4,15.,18.4]
const BOARD:=Vector3(19.2,.04,63.9)
const BACK:=[
	"Нина поднимает арбуз над головой. «Держи сдачу, Тём. И не вздумай называть это доставкой».",
	"Санёк смотрит на весы. «Подожди. Я расплатился за восемь кило, а приехало девять».",
	"Капитан придерживает трап ботинком. «Фрукты беру. На обратном пути тележку вам за борт не катить!»"
]
var game
var solo:Dictionary={}
var solo_mode:=false
var sim:Sim
var hill:Hill
var track:Stage
var camera:Camera3D
var display:Overlay
var sound:Sound
var sun:DirectionalLight3D
var arena:Node3D
var step:=""
var last:Dictionary={}
var paused:=false
var view:=0
var clock:=.0
var countdown:=.0
var finish_clock:=.0
var pulse:=.0
var auto_kick:=false
var flash:=.0
var line:=""
var tone:=Color.WHITE
var sign_time:=.0
var score_report:={}
var _start_angle:=1.8
var _held_jump:=.0
var _contact:=false
var _x:=.0
var _lift:=.0
var _bob:=.0
var _shake:=.0
var _skew:=.0
var _lane:=.0
var _state_cue:=-1
var _announce:=.0
var _had_sun:=false
var _current:=-1
var zap:=.0
var slow:=.0
var cheered:=.0


func _ready() -> void:
	game=get_parent()
	sound=Sound.new()
	add_child(sound)


func near(at:Vector3) -> bool:
	return absf(at.y-BOARD.y)<1.57 and Vector2(at.x-20.6,at.z-62.07).length()<2.42


func active() -> bool:
	return game.mode=="cart" and is_instance_valid(arena)


func learned() -> int:
	var count:=0
	var saved:Dictionary=game.dinner.state.get("cart_scores",{})
	for key in ["0","1","2"]:
		count+=maxi(int(solo.get(key,{}).get("market",0)),int(saved.get(key,{}).get("market",0)))
	return count


func grade() -> int:
	return Crossing.grade(learned())


func _rows() -> Dictionary:
	if solo_mode:
		return solo
	return game.dinner.state.get_or_add("cart_scores",{})


func directory(from_menu:=false) -> void:
	if active() or game.mode=="building":
		return
	if not from_menu:
		var why:String=game.trips.reason()
		if why!="":
			if game.mode=="modal":
				game._close()
			game.hud.message(why)
			return
	solo_mode=from_menu
	var book:=_rows()
	var completed:=Records.cup(book)
	var actions:=[]
	for id:int in 3:
		var row:Dictionary=book.get(str(id),{})
		var result:String=("  ·  %s  %.2f с"%[Course.FINES[int(row.medal)],row.best]) if not row.is_empty() else ("   ·   %d м"%int(Course.LENGTHS[id]))
		actions.append([str(id+1)+"    "+str(Course.NAMES[id])+result,details.bind(id)])
	if completed>=3:
		actions.append(["Ужин на колёсах   ·   эпилог",party])
	actions.append(["Вернуться в меню" if solo_mode else "Вернуться в город",leave])
	var extra:="Свободный заезд. Сюжетное сохранение останется на месте." if solo_mode else "За медаль Нина платит на карту. Повысишь результат — получишь разницу."
	game.hud.race_art="trolley"
	game._open("cart_menu","РЫНОК   /   %d ИЗ 3 ЗОЛОТЫХ"%completed,"Тормоза потом",
		"Наглость на колёсах    %d / 3    ·    %s\nЗадень покупателя и нажми Shift для рывка. Навык действует и в городе.\n\n"%[grade(),Crossing.TITLES[grade()]]+extra,actions)


func details(id:int) -> void:
	if id<0 or id>=3:
		return
	var instructions:="W — толкаться, A и D — рулить, S — тормоз. Пробел — прыжок. На повороте держи C, отпусти для рывка."
	if game.hud.touch:
		instructions="Толчки автоматические. Кнопки слева поворачивают. На повороте удерживай «Занос», для рывка отпусти."
	elif not Input.get_connected_joypads().is_empty():
		instructions="Стик — руль. RB — толкаться, X — тормоз, B — прыжок. В повороте зажми LB и отпусти для рывка."
	var conditions:="Золото   ·   до %.1f с   ·   груз %d/12   ·   жетоны %d"%[Course.TARGET[id],Course.FRUIT_GOAL[id],Course.TOKEN_GOAL[id]]
	var row:Dictionary=_rows().get(str(id),{})
	var title:="СПУСК 0%d   /   %d М"%( [id+1,int(Course.LENGTHS[id])] )
	if not solo_mode:
		title+="    /    ДО %d ₽"%Course.PURSE[id]
	var best:="\nРекорд   ·   %d очков за %d попыток"%[row.points,row.runs] if not row.is_empty() else ""
	game.hud.race_art="trolley"
	game._open("cart_offer",title,Course.NAMES[id],str(Course.BRIEF[id])+"\n\n"+instructions+"\n\n"+conditions+best,
		[["На старт",launch.bind(id)],["Другой спуск",directory.bind(solo_mode)],["Назад",leave]])


func launch(id:int) -> void:
	if id<0 or id>=3 or active() or game.mode=="building":
		return
	if not solo_mode and not game.trips.reason().is_empty():
		leave()
		return
	game.sound.hush()
	game.sound.ambience(false)
	game.dialogue.stop(game)
	if not solo_mode:
		game.street_games.clear()
		game.scooter.drop(game)
		game.player.stop()
		game._save()
	game.mode="building"
	game.panel="cart_building"
	game.hud.clear_overlay()
	game.hud.hud.hide()
	game.hud.notice.get_parent().hide()
	game.hud.marker.hide()
	if game.hud.touch:
		game.tactile._clear()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if OS.has_feature("web"):
		var window:=JavaScriptBridge.get_interface("window")
		window.chertBuilding("Считаем арбузы…")
		await get_tree().process_frame
		await get_tree().process_frame
	_build(id)
	if OS.has_feature("web"):
		await RenderingServer.frame_post_draw
		JavaScriptBridge.get_interface("window").chertBuilding("")


func _build(id:int) -> void:
	_current=id
	sim=Sim.new(id)
	arena=Node3D.new()
	arena.name="FruitDelivery"
	arena.position=Vector3(0.,0.,-20600.)
	add_child(arena)
	_had_sun=game.world._sun.visible
	game.world._sun.hide()
	hill=Hill.new()
	arena.add_child(hill)
	hill.build(sim.road)
	sun=DirectionalLight3D.new()
	arena.add_child(sun)
	var hour:float=HOURS[id]
	var sunset:=smoothstep(14.7,18.51,hour)
	sun.rotation_degrees=hill.sun_angles(hour)
	sun.light_color=Color("#fff0d1").lerp(Color("#ffc388"),sunset)
	sun.light_energy=lerpf(1.22,1.38,sunset)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=55.
	sun.directional_shadow_split_1=.27
	track=Stage.new()
	arena.add_child(track)
	track.build(sim.road,{} if solo_mode else game.dinner.state,game.hud.reduced)
	camera=Camera3D.new()
	camera.near=.083
	camera.far=1190.
	camera.environment=Environment.new()
	hill.configure_environment(camera.environment,hour)
	arena.add_child(camera)
	camera.make_current()
	display=Overlay.new()
	display.host=self
	display.touch=game.hud.touch
	display.pad=not Input.get_connected_joypads().is_empty()
	game.hud.root.add_child(display)
	view=0
	_start(false)


func _start(repeat:bool) -> void:
	if repeat:
		sim=Sim.new(_current)
		track.restart()
	step="ready"
	zap=.0
	slow=.0
	cheered=.0
	sim.crossing.learn(learned())
	game.mode="cart"
	game.panel=""
	game.qa_choices.clear()
	paused=false
	score_report={}
	_state_cue=-1
	auto_kick=game.hud.touch
	_held_jump=.0
	_contact=false
	_start_angle=1.94
	_x=.0
	_lift=.0
	_bob=.0
	_shake=.0
	_skew=.0
	_lane=.0
	pulse=.0
	flash=.0
	line=""
	sign_time=.0
	clock=.0
	finish_clock=.0
	_announce=.0
	countdown=2.24
	display.reset()
	track.animate(.0,sim)
	hill.advance(.0,.0)
	_frame(.0)
	sound.start(game,_current)
	game._publish_qa()


func count() -> void:
	if not active() or paused or step!="ready":
		return
	step="count"
	_state_cue=-1
	countdown=2.04
	game._publish_qa()


func hold(value:bool) -> void:
	if not active() or paused==value or step=="finish":
		return
	paused=value
	sound.hold(paused)
	_held_jump=.0
	display.reset()
	display.queue_redraw()
	game._publish_qa()


func _talk(note:String,col:Color,duration:=.90) -> void:
	line=note
	tone=col
	sign_time=duration


func _event(ev:Dictionary) -> void:
	sound.event(ev.type,ev.value)
	track.event(ev,sim)
	match ev.type:
		"boost":
			pulse=.50
			_talk("Разгон!",Overlay.MINT,.67)
		"land":
			_bob=.135*ev.value
			if ev.s-sim._air_start>10. and sign_time<=.1:
				_talk("В полёте %d м"%roundi(ev.s-sim._air_start),Overlay.GOLD,.76)
			game._rumble(.10*ev.value,.08)
		"gasp":
			game.sound.cue("whip",-16.)
		"brush":
			if sign_time<.2:
				_talk("Впритирку   +80",Overlay.MINT,.63)
		"bump":
			_knock(ev)
		"coin":
			flash=.19
			if sim.combo>5 and sim.combo%5==0 and sign_time<=.0:
				_talk("Серия ×%d"%sim.combo,Overlay.GOLD,.71)
		"crash":
			_shake=maxf(_shake,.22*ev.value)
			game._rumble(.55*ev.value,.17)
			_talk("Ящик вдребезги!" if ev.index>=0 else "Бордюр!",Overlay.CORAL,.75)
		"loss":
			_talk("В корзине %d из 12"%sim.cargo.remaining,Overlay.CORAL,1.15)
		"splash":
			_talk("Скользко!",Overlay.MINT,.9)
		"jump":
			_lift=.14
		"drift":
			_talk("Рывок!",Overlay.MINT,.74)
		"finish":
			step="finish"
			finish_clock=.0
			score_report=Records.sign(_rows(),sim,null if solo_mode else game.friday.campaign.ledger)
			last={"track":_current,"time":sim.elapsed,"score":sim.points,"medal":sim.medal,"fruit":sim.cargo.remaining,"coins":sim.coins,"payout":score_report.payout,"solo":solo_mode,"bumps":sim.crossing.bumps,"grade":grade()}
			if not solo_mode and sim.crossing.bumps>0 and game.infamy!=null:
				game.infamy.act("hill/"+str(_current),"cart",["brod.022","brod.044","brod.045"][_current],"Устроил переполох на спуске «%s»."%Course.NAMES[_current],[],0,"market")
			if solo_mode:
				game._save_preferences()
			else:
				game._save()
			game._rumble(.29,.34)


func _knock(ev:Dictionary) -> void:
	var person:=track.shoppers.knocked(ev.index)
	var i:int=ev.index%track.shoppers.NAMES.size()
	if cheered<=.0:
		game.sound.dialogue("road_"+str(track.shoppers.LINES[i]),person,"guard")
		cheered=1.
	game.sound.cue("bonk",-6.)
	game.sound.cue("clatter",-10.)
	game._rumble(.42,.21)
	zap=.64
	_shake=.144*ev.value
	if not game.hud.reduced:
		slow=.37
	_talk("Скандал!  +225",Overlay.CORAL,.85)


func _controls(dt:float) -> void:
	var left:=Input.get_axis("move_left","move_right")
	if display.pressed("left") or display.pressed("right"):
		left=float(display.pressed("right"))-float(display.pressed("left"))
	var push:=Input.get_action_strength("move_forward")
	if auto_kick or Input.is_action_pressed("run") or display.pressed("gas"):
		push=1.
	var stop:=Input.get_action_strength("move_back")
	if display.pressed("stop") or Input.is_action_pressed("transport"):
		stop=1.
	var slip:=Input.is_action_pressed("crouch") or Input.is_action_pressed("provoke") or display.pressed("drift")
	var hop:=Input.is_action_pressed("jump") or _held_jump>.0 or display.pressed("jump")
	if Input.is_action_just_pressed("run") or display.pressed("charge"):
		sim.crossing.burst(sim)
	sim.step(dt,left,push,stop,slip,hop)
	_held_jump=maxf(.0,_held_jump-dt)
	for event:Dictionary in sim.events:
		_event(event)
	sim.events.clear()


func advance(dt:float) -> void:
	if not active() or paused:
		return
	dt=clampf(dt,.0,.125)
	slow=maxf(.0,slow-dt)
	zap=maxf(.0,zap-dt)
	cheered=maxf(.0,cheered-dt)
	if slow>.0 and step=="run":
		dt*=1.-.61*smoothstep(.0,.22,slow)
	clock+=dt
	sign_time=maxf(.0,sign_time-dt)
	flash=maxf(.0,flash-dt)
	pulse=maxf(.0,pulse-dt)
	_shake=maxf(.0,_shake-dt)
	_lift=maxf(.0,_lift-dt)
	_bob=move_toward(_bob,.0,dt*.64)
	if step=="ready":
		if Input.is_action_pressed("move_forward") or Input.is_action_pressed("run"):
			count()
	elif step=="count":
		countdown-=dt
		var n:=ceili(countdown/.68)
		if n!=_state_cue:
			_state_cue=n
			if n<=0:
				sound.event("go")
				step="run"
				_talk("Марш!",Overlay.MINT,.62)
			else:
				sound.event("count")
	elif step=="run":
		_controls(dt)
	elif step=="finish":
		finish_clock+=dt
		sim.v*=exp(-1.52*dt)
		sim.s+=sim.v*dt
		sim.x+=sim.u*dt*.3
		sim.u*=exp(-4.*dt)
		sim.y=move_toward(sim.y,sim.road.elevation(sim.s,sim.x),dt*6.)
		sim.air=move_toward(sim.air,.0,dt*8.)
		sim.pivot=move_toward(sim.pivot,.0,dt*1.42)
		sim.roll=move_toward(sim.roll,.0,dt*.55)
		sim.pitch=move_toward(sim.pitch,.0,dt*.68)
		sim.push=.0
		if finish_clock>1.82:
			results()
			return
	track.animate(dt,sim)
	hill.advance(sim.s,dt)
	sound.step(dt,sim.v,sim.slip,sim.floor_contact,sim.boost,sim.brake,sim.stress)
	_frame(dt)
	display.queue_redraw()
	if game.qa:
		_announce-=dt
		if _announce<=.0:
			_announce=.047
			game._publish_qa()


func _frame(dt:float) -> void:
	var s:=sim.s
	var road:=sim.road
	var pace:=smoothstep(0.,20.,sim.v)
	var basis:=road.frame(s)
	var choice:=1.-smoothstep(.0,1.,countdown/2.04)
	var intro:=1. if step=="ready" else (1.-choice if step=="count" else 0.)
	var finish:=smoothstep(.0,1.62,finish_clock)
	var chase:=1.-maxf(intro,finish)
	var calm:bool=game.hud.reduced
	var follow:=1.-exp(-dt*9.8)
	_x=lerpf(_x,sim.x,follow)
	_lane=lerpf(_lane,clampf(sim.u*.19,-1.21,1.21),1.-exp(-dt*5.8))
	_lift=lerpf(_lift,sim.height*.73,1.-exp(-dt*11.8))
	_skew=lerpf(_skew,sim.turn*.038+sim.roll*.16,1.-exp(-dt*6.8))
	var point:=sim.transform().origin
	var angle:=_start_angle+sin(clock*.43)*.148
	var orbit:=lerpf(.0,angle,intro)-2.63*finish
	var ahead:float=[5.4,8.8,3.42][view]
	var height:float=[3.05,5.72,2.51][view]
	var back:float=[5.1,6.45,3.98][view]
	var lead:=ahead+pace*1.65
	var aim:=road.pos(s+lead,_x*.71+_lane,.62+height*.14+_lift)
	var rear:=road.pos(s-back,_x*.83,height+_lift)
	# Keep the horizon stable while the basket oscillates over the joints.
	var aim0:=point+Vector3.UP*(1.27+.13*finish)+basis.z*.38
	var mid:=point+basis.z*.45+Vector3.UP*lerpf(2.15,2.41,finish)
	var at:=mid+(basis.z*cos(orbit)+basis.x*sin(orbit))*(3.82+finish*.61)
	if intro>0. or finish>.0:
		var orbit_rear:=mid+basis.z*3.82
		rear=at+(rear-orbit_rear)*chase
		aim=aim0.lerp(aim,chase)
	var scale_shake:float=game.lens.intensity() if game.get("lens") else (0. if calm else 1.)
	var wave:float=scale_shake*_shake
	var shake:=basis.x*wave*sin(clock*121.)+basis.y*(wave*cos(clock*83.)-_bob*(.94*scale_shake))
	# Limit slap on landing. Camera collisions are unnecessary beyond the
	# road edges because even the wide chase stays inside the track width.
	camera.position=rear+shake
	camera.look_at(arena.to_global(aim),Vector3.UP)
	var bank:=clampf(_skew,-.041,.041)*chase
	if not calm:
		camera.rotate_object_local(Vector3.BACK,bank*scale_shake)
	var fov:float=lerpf(48.,lerpf(54.,64.,pace)+(0. if calm else pulse*9.),chase)
	camera.fov=fov


func handle(event:InputEvent) -> void:
	if not active():
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton:
		display.pointer(event)
		return
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed("pause"):
		hold(not paused)
		return
	if paused:
		if event.is_action_pressed("move_forward"):
			display.option=posmod(display.option-1,3)
		elif event.is_action_pressed("move_back"):
			display.option=posmod(display.option+1,3)
		elif event.is_action_pressed("ui_accept") or event.is_action_pressed("act"):
			pause_option(display.option)
		elif event is InputEventKey and event.physical_keycode in [KEY_1,KEY_2,KEY_3]:
			pause_option(event.physical_keycode-KEY_1)
		if is_instance_valid(display):
			display.queue_redraw()
		return
	if step=="finish":
		if finish_clock>.52 and (event.is_action_pressed("act") or event.is_action_pressed("ui_accept")):
			results()
		return
	if event.is_action_pressed("jump"):
		_held_jump=.086
	if event.is_action_pressed("scooter"):
		switch_camera()
	if event is InputEventKey and event.physical_keycode==KEY_L:
		_start(true)
		count()
		return
	if step=="ready" and (event.is_action_pressed("act") or event.is_action_pressed("ui_accept") or event.is_action_pressed("move_forward") or event.is_action_pressed("run") or event.is_action_pressed("jump")):
		count()


func switch_camera() -> void:
	view=posmod(view+1,3)
	_talk(["В погоне","С высоты","У тележки"][view],Overlay.CREAM,.76)


func pause_option(n:int) -> void:
	match n:
		0: hold(false)
		1:
			_start(true)
			count()
		2:
			_release()
			directory(solo_mode)


func _release() -> void:
	if not is_instance_valid(arena):
		return
	sound.stop()
	game.sound.hush()
	game.camera.make_current()
	game.world._sun.visible=_had_sun
	arena.hide()
	arena.queue_free()
	if is_instance_valid(display):
		display.hide()
		display.queue_free()
	arena=null
	hill=null
	track=null
	display=null
	camera=null
	sun=null
	step=""
	paused=false
	game.reset_camera=true
	game.mode="modal"


func results() -> void:
	if not active() or not sim.finished:
		return
	var claim:=score_report
	var id:=_current
	var place:String=Course.FINES[sim.medal]
	var missing:=PackedStringArray()
	if sim.elapsed>Course.TARGET[id]:
		missing.append("сбросить %.1f с"%(sim.elapsed-Course.TARGET[id]+.05))
	if sim.cargo.remaining<Course.FRUIT_GOAL[id]:
		missing.append("довезти ещё %d плодов"%(Course.FRUIT_GOAL[id]-sim.cargo.remaining))
	if sim.coins<Course.TOKEN_GOAL[id]:
		missing.append("собрать ещё %d жетонов"%(Course.TOKEN_GOAL[id]-sim.coins))
	var text:="%.2f с   ·   %d очков   ·   груз %d/12   ·   жетоны %d\n"%[sim.elapsed,sim.points,sim.cargo.remaining,sim.coins]
	if not missing.is_empty():
		text+="До золота нужно "+", ".join(missing)+"."
	else:
		text+=BACK[id]
	text+="\nНаглость   ·   %s   ·   скандалов %d   ·   уровень %d/3"%[Crossing.TITLES[grade()],sim.crossing.bumps,grade()]
	if claim.payout>0:
		text+="\nНина перевела на карту %d ₽."%claim.payout
	elif claim.pb:
		text+="\nЛичный рекорд!"
	var rows:=[]
	if Records.cup(_rows())>=3:
		rows.append(["Ужин на колёсах   ·   эпилог",party])
	if id<2:
		rows.append(["Дальше   ·   "+str(Course.NAMES[id+1]),details.bind(id+1)])
	rows.append(["Ещё попытка",launch.bind(id)])
	rows.append(["Все спуски",directory.bind(solo_mode)])
	rows.append(["К главному меню" if solo_mode else "Вернуться в город",leave])
	_release()
	game.sound.cue("win",-12.)
	game.hud.race_art="trolley"
	game._open("cart_result","ФИНИШ    /    "+str(Course.NAMES[id]).to_upper(),place,text,rows)
	sim=null


func party() -> void:
	if Records.cup(_rows())!=3:
		return
	game.hud.race_art="brakes"
	game._open("cart_party","ТРИ ЗОЛОТА    /    ПОСЛЕ МАГАЗИНА","Ужин на колёсах",
		"К ужину Артём привёз всё, что обещал. Нина посадила своих в тележку и попросила вернуть их по дороге наверх.\n\nСанёк уже пристраивает сзади багажник. «Ну и сколько теперь с человека?»\n\n«С человека бесплатно. За каждый арбуз по тарифу».",
		[["Все спуски",directory.bind(solo_mode)],["К главному меню" if solo_mode else "Вернуться в город",leave]])


func leave() -> void:
	_release()
	sim=null
	if solo_mode:
		game._show_title()
	else:
		game._close()
		game._follow_camera(.016)
		game._update_marker()


func report() -> Dictionary:
	var result:={"state":step,"last":last,"solo":solo_mode,"paused":paused,"view":view,"track":_current}
	if sim:
		result.merge({"s":sim.s,"x":sim.x,"v":sim.v,"fruit":sim.cargo.remaining,"coins":sim.coins,"air":sim.air,"stress":sim.stress,
			"time":sim.elapsed,"drifts":sim.drifts,"combo":sim.combo,"hits":sim.hits,"steer":sim.steer,"bumps":sim.crossing.bumps,"passes":sim.crossing.passes,"grade":sim.crossing.rank,"skill":sim.crossing.fuel,"surge":sim.crossing.surge,"slow":slow,"hops":sim.jumps,"boost":sim.boost,"charge":sim.charge,
			"fx":track.chunks.size() if is_instance_valid(track) else 0})
	return result
