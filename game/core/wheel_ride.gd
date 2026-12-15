extends RefCounted

## One real gondola, twelve moving hangers. The player's physics body and
## the portable checkpoint stay on the pavement while only the rig rides.
const BOOTH := Vector3(65.90,1.1333,226.04)
const PRICE := 120
const SECONDS := 34.0
const RAMP := 3.2
const VIEWS := ["Кабинка","С высоты","Общий план"]
var game
var wheel
var cabin: Node3D
var elapsed := .0
var angle := .0
var station := .0
var view := 0
var floor_pose := Transform3D.IDENTITY
var old_camera := Transform3D.IDENTITY
var old_lens := 63.
var high := false
var last_click := -1


func _init(owner_game) -> void:
	game=owner_game


func near(at:Vector3) -> bool:
	return at.distance_squared_to(BOOTH)<5.95 and not game.street_games.gates()


func _state() -> Dictionary:
	return game.dinner.state.get_or_add("observation",{"ticket":false,"rides":0})


func ticket_desk() -> void:
	var paid:=bool(_state().ticket)
	var message:="— Первый раз? Ногами не раскачивай. Вот доедешь до самого верха, там сфоткайся. Отсюда даже мамина кухня видна."
	if int(_state().rides)>0:
		message="— Тебе бы уже здесь прописаться. В этот раз колёса на месте, я сам считал."
	if paid:
		message="— Билет у тебя ещё целый. Входи, не задерживай очередь."
	game._open("ferris_ticket","ЯРМАРКА    /    ДЯДЯ СЕВА","Один круг",message,[
		["Показать билет" if paid else "Прокатиться   ·   %d ₽"%PRICE,board],
		["В другой раз",game._close]])


func board() -> void:
	wheel=game.get_tree().get_first_node_in_group("brod_ferris")
	if not is_instance_valid(wheel) or wheel.is_queued_for_deletion() or wheel.cars.is_empty() or not near(game.player.position):
		game._close()
		game.hud.message("Подойди к окошку кассы под колесом.")
		return
	var state:=_state()
	if not bool(state.ticket):
		if not game.friday.campaign.ledger.transfer("hero","jobs",PRICE,"ferris_ticket"):
			game._close()
			game.hud.message("Билет стоит 120 ₽. Пока не хватает.")
			return
		state.ticket=true
	game._close()
	game.player.set_crouched(false)
	game.player.stop()
	game._save()
	game.mode="ferris"
	game.panel=""
	game.hud.hide()
	game.sound.cue("latch",-15)
	wheel.controlled=true
	var slots:int=wheel.cars.size()
	var stop:=roundi(wheel.rotation.z*slots/TAU)
	station=float(stop)*TAU/slots
	cabin=wheel.cars[posmod(-stop,slots)]
	floor_pose=game.player.visual.transform
	old_camera=game.camera.transform
	old_lens=game.camera.fov
	elapsed=.0
	view=0
	high=false
	last_click=-1
	angle=.0
	game.player.visual.call("hold","")
	game.player.visual.call("pose",.0,true,.5)
	_motion(.0)
	game.album.ride_overlay()
	game._publish_qa()


# A half-cosine torque ramp avoids the jerk at launch and at the platform.
# The integrated area is exactly SECONDS - RAMP, so all seats arrive level.
static func phase(t:float) -> float:
	var u:=clampf(t,.0,SECONDS)
	if u>SECONDS-RAMP:
		return 1.-phase(SECONDS-u)
	if u<RAMP:
		return .5*(u-sin(PI*u/RAMP)*RAMP/PI)/(SECONDS-RAMP)
	return (u-.5*RAMP)/(SECONDS-RAMP)


func step(dt:float) -> void:
	elapsed+=minf(dt,.12)
	if elapsed>=SECONDS+1.6 or not is_instance_valid(cabin):
		leave()
		return
	_motion(dt)


func _motion(dt:float) -> void:
	angle=phase(elapsed-1.0)*TAU
	wheel.set_angle(station+angle)
	game.player.visual.global_position=cabin.global_position-Vector3.UP*2.003
	game.player.visual.global_rotation=Vector3(.0,PI,.0)
	game.player.visual.call("pose",.0,true,dt)
	high=cos(angle)<-.36
	var tooth:=floori(angle*12./TAU)
	if tooth>last_click:
		last_click=tooth
		if tooth>0:
			game.sound.cue("latch",-33.)
		if tooth==4:
			game.sound.cue("task",-14.)
	frame()


func switch() -> void:
	view=(view+1)%VIEWS.size()
	game.sound.cue("choose",-17.)
	frame()


func frame() -> void:
	if not is_instance_valid(cabin):
		return
	var focus:=cabin.global_position-Vector3.UP*1.044
	var lens:Camera3D=game.camera
	wheel.close_view(view==0)
	lens.fov=55.
	match view:
		0:
			var open:=smoothstep(2.7,7.8,focus.y)
			lens.position=focus+Vector3(1.46-.83*open,.44+.36*open,2.18+1.78*open)
			lens.look_at(focus+Vector3.UP*.06)
		1:
			lens.position=focus+Vector3(0,.294,.48)
			var lift:=smoothstep(3.,12.,focus.y)
			lens.look_at(lens.position+Vector3(-.88-.5*lift,-.12-.58*lift,1.0))
			lens.fov=69.
		2:
			lens.position=Vector3(52.64,10.05,241.44)
			lens.look_at(wheel.global_position.lerp(focus,.22))
			lens.fov=60.


func leave() -> void:
	if game.mode!="ferris":
		return
	if is_instance_valid(wheel):
		wheel.set_angle(station)
		wheel.close_view(false)
		wheel.controlled=false
	high=false
	cabin=null
	wheel=null
	var state:=_state()
	state.ticket=false
	state.rides=int(state.rides)+1
	game.player.visual.transform=floor_pose
	game.player.visual.call("pose",.0,false,.48)
	game.camera.transform=old_camera
	game.camera.fov=old_lens
	game.reset_camera=true
	game.album.dismiss()
	game.hud.show()
	game._close()
	game.friday.absolute_minute+=4.
	game.friday.advance(.0)
	game.sound.cue("latch",-13.)
	game._save()
	if game.mode=="play":
		game.hud.message("Круг пройден.  ·  Четыре минуты над Бродом.")
