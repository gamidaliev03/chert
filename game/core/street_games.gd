extends Node3D

const Race := preload("res://sim/street_race.gd")
const Tape := preload("res://core/time_trial.gd")
const Flag := preload("res://core/street_flag.gd")
var game
var tape:Tape
var run: Race
var flags: Array = []
var current := ""
var toast := ""
var cue := -1
var tick := 0.0
var result := {}
var shown := -1
var guard := .0
var previous_spin := 0
var flag_root: Node3D


func active() -> bool:
	return run!=null


func _ready() -> void:
	game=get_parent()


func _here() -> Vector3:
	return game.car.global_position if game.driving else game.player.global_position


func _location() -> Vector3:
	return _here() if game.friday.room.is_empty() else game.friday.rooms.door(game.friday.room)


func gates() -> bool:
	return current in ["go","wait"]


func _can_start() -> bool:
	return (game.friday.active and not game.visit_was_inside and game.friday.room.is_empty()
		and not game.player.seated and not game.friday.conflict.active()
		and (game.friday.region==null or (not game.friday.region.in_transit() and not game.friday.region.rotor.riding() and not game.friday.region.freight.riding())))


func _records() -> Dictionary:
	return game.dinner.state.get_or_add("street_records",{})


func directory() -> void:
	if active():
		_art(run)
	else:
		game.hud.race_art="wheels" if game.scooter.active else ("drive" if game.driving else "sprint")
	if active():
		var step:= "Дойди до старта" if current=="stage" else "Ворота %d из %d, серия %d" % [run.index+1,run.points.size(),run.chain]
		var commands:=[["Продолжить",game._close]]
		if gates():
			commands.append(["Заново со старта",retry.bind(run.id)])
		commands.append(["Свернуть трассу",_cancel])
		commands.append(["Другие заезды",_other])
		game._open("race_in","САДОВАЯ    /    ГДЕ СДАЧА?",Race.OFFERS[run.id][0],step+". Пока читаешь, секундомер стоит.",commands)
		return
	var here:=_location()
	var ids:=range(Race.OFFERS.size())
	ids.sort_custom(func(a,b):
		var l:=Race.new(a)
		var r:=Race.new(b)
		if l.wheel!=r.wheel and game.scooter.active:
			return l.wheel
		if l.motor!=r.motor:
			return l.motor==game.driving
		return here.distance_squared_to(l.start)<here.distance_squared_to(r.start))
	var rows:=[]
	var awards:=0
	for i:int in ids:
		var race:=Race.new(i)
		var record:Dictionary=_records().get(str(i),{})
		var medal:=int(record.get("medal",0))
		if medal==3: awards+=1
		var label: String=Race.OFFERS[i][0]
		var line:="%.2f с  ·  %s" % [record.best,Race.MEDALS[medal]] if medal>0 else "%d м"%roundi(here.distance_to(race.start))
		rows.append([("Самокат" if race.wheel else ("Авто" if race.motor else "Бег"))+"  /  "+label+"  ·  "+line,_details.bind(i)])
	rows.append(["Тележка  /  Тормоза потом",game.downhill.directory.bind(false)])
	rows.append(["Вернуться в игру",game._close])
	game._open("race_dir","СПОР С ЛЁХОЙ   /   %d ИЗ %d ЗОЛОТЫХ"%[awards,Race.OFFERS.size()],"Где сдача?","Найди зелёную арку. Отсчёт начнётся на старте." if game.hud.touch else "Лёха ставит, что ты не успеешь. T — убрать трассу.",rows)


func _art(race:Race) -> void:
	game.hud.race_art="wheels" if race.wheel else ("drive" if race.motor else "sprint")


func _details(i:int) -> void:
	var race:=Race.new(i)
	_art(race)
	var task:Array=Race.OFFERS[i]
	var text:String=task[2]+"\n\n"
	if race.wheel:
		text+="Самокат раскладывается автоматически на старте. "
	elif race.motor:
		text+="Нужна машина. На время заезда Садовую перекроют. W — газ, S и пробел — тормоз. "
	else:
		text+="Бег — Shift. Красные ящики — прыжок, синие ленты — подкат на C. "
	text+="Золото за %.1f с без промахов. Приз до %d ₽. За повтор платят разницу при улучшении медали." % [race.gold,task[8]]
	if game.hud.touch:
		text=text.replace("Shift + W","бег").replace("W и Shift","джойстик вверх до края").replace("на W и Shift","джойстиком на полную").replace("Бег — Shift.","Сдвинь джойстик к краю для бега.").replace("подкат на C","кнопка «Вниз»").replace("зажми пробел","зажми «Прыжок»").replace("нажимай C","жми «Трюк»").replace("нажми C","жми «Трюк»").replace("W — газ, S и пробел — тормоз.","Джойстик вверх — газ, вниз — тормоз.")
	var commands:=[["Отметить старт",stage.bind(i)],["Выбрать другой маршрут",directory],["Отложить",game._close]]
	if game.dinner.state.get("race_tapes",{}).has(str(i)):
		var ghost:bool=bool(game.dinner.state.get("race_rival",true))
		text+="\n\nБирюзовый силуэт повторяет твой лучший заезд. На воротах сравни время." if ghost else ""
		commands.append(["Скрыть рекордсмена" if ghost else "Показать рекордсмена",_toggle_rival.bind(i)])
	game._open("race_card",task[1].to_upper(),task[0],text,commands)


func _toggle_rival(id:int) -> void:
	game.dinner.state.race_rival=not bool(game.dinner.state.get("race_rival",true))
	game._save()
	_details(id)


# A retry is only offered from a timed attempt or the finish panel. It never
# carries someone to a new course and still checks the start for obstructions.
func retry(id:int) -> void:
	if game.mode!="modal" or game.panel not in ["race_result","race_in"] or not _can_start():
		return
	if (run==null and result.get("id",-1)!=id) or (run!=null and (run.id!=id or not gates())):
		return
	var course:=Race.new(id)
	if course.motor!=game.driving:
		return
	clear()
	game.scooter.drop(game)
	var spot:=course.start
	var yaw:=.0 if course.direction<0 else PI
	var clear_start:=false
	if course.motor:
		game.traffic.divert(true)
		var where:Vector3=game.car.position
		game.car.position=spot
		clear_start=game.car._yaw_clear(yaw)
		if clear_start:
			game.car.rotation.y=yaw
			game.car.reset_motion()
		else:
			game.car.position=where
			game.traffic.divert(false)
	else:
		var query:=PhysicsShapeQueryParameters3D.new()
		var shape:=CapsuleShape3D.new()
		shape.height=1.69
		shape.radius=.31
		query.shape=shape
		query.collision_mask=game.player.collision_mask
		query.exclude=[game.player.get_rid()]
		for offset:float in [.0,.54,-.54,.89,-.89]:
			spot=course.start+Vector3.RIGHT*offset
			query.transform=Transform3D(Basis.IDENTITY,spot+Vector3.UP*.89)
			if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
				clear_start=true
				break
	if not clear_start:
		stage(id)
		game.hud.message("Старт пока занят. Разметку оставил, подходи, как освободится.")
		return
	game.player.position=spot
	game.player.heading=yaw
	game.player.stop()
	game.player.set_crouched(false)
	game.reset_camera=true
	game.turn_help=.0
	game.footpath.reset()
	stage(id)
	if course.motor:
		game.traffic.divert(true)
	game.hud.notice.get_parent().hide()


func stage(id:int) -> void:
	clear()
	run=Race.new(id)
	current="stage"
	_show_flags()
	game._close()
	game.hud.message("Надо сесть в машину и встать под аркой." if run.motor else "К зелёной арке · T отменяет маршрут.")
	game._update_marker()


func _show_flags() -> void:
	flag_root=Node3D.new()
	add_child(flag_root)
	_add("S",run.start)
	for i in run.points.size():
		_add(run.types[i],run.points[i])
	_refresh_flags()


func _add(kind:String,at:Vector3) -> void:
	var gate:=Flag.new()
	flag_root.add_child(gate)
	gate.global_position=at
	gate.setup(kind,run.motor,run.direction)
	flags.append(gate)


func _refresh_flags() -> void:
	if not run:
		return
	var pos:=_location()
	for index in flags.size():
		var f: Flag=flags[index]
		if not is_instance_valid(f) or f.tearing:
			continue
		f.visible=(index>run.index or (index==0 and current=="stage")) and pos.distance_to(f.global_position)<(105 if run.motor else 67)


func clear() -> void:
	if game!=null and is_instance_valid(game.traffic):
		game.traffic.divert(false)
	if is_instance_valid(flag_root):
		flag_root.hide()
		flag_root.queue_free()
	flag_root=null
	tape=null
	run=null
	flags.clear()
	current=""
	cue=-1
	tick=0
	guard=0
	shown=-1
	if game!=null and is_instance_valid(game.player):
		game.player.flow_bonus=0.0


func _cancel() -> void:
	clear()
	game._close()
	game.hud.message("Разметка убрана. T — выбрать забег.")


func _other() -> void:
	clear()
	directory()


func guide() -> Dictionary:
	if not run:
		return {}
	if not game.friday.room.is_empty() or game.visit_was_inside:
		return {}
	if current=="stage":
		return {"at":run.start,"name":"Старт · "+str(Race.OFFERS[run.id][0])}
	if gates():
		return {"at":run.points[run.index],"name":Race.HINT[run.types[run.index]]}
	return {}


func objective() -> String:
	if not run:
		return ""
	if current=="stage":
		if not _can_start():
			return "Выйди на Садовую · T — снять"
		if run.motor!=game.driving:
			return "Найди машину и подрули к старту" if run.motor else "Забег пешком · F, чтобы выйти"
		return ("Остановись" if run.motor or run.wheel else "Встань")+" под аркой старта"
	if current=="wait":
		return "На старт!    "+str(ceili(tick))
	if current=="go":
		if run.wheel and run.types[run.index]=="H":
			return "Прыгай!  ·  Пробел" if run.last_gap<4.75 else "На трамплин  ·  Shift + W"
		return "№ %02d    /    %s" % [run.index+1,Race.HINT[run.types[run.index]]]
	return ""


func refresh_hud() -> void:
	if not run:
		return
	var bar:=float(run.index)/run.points.size()
	var badge: String=Race.OFFERS[run.id][0]
	var stamp:=("Золото · %.1f с"%run.gold) if current=="stage" else "Серия ×%d   •   +%.1f с" % [run.chain,run.penalty]
	if current=="go":
		badge="%.1f с   ·   %d/%d   ·   T — снять"%[run.elapsed(),run.hits,run.points.size()]
		if guard>.0:
			badge=toast+"    /    %.1f с"%run.elapsed()
	if run.wheel and current=="go":
		stamp=game.scooter.status()
	if tape and tape.on_track:
		stamp=tape.comparison()
	game.hud.progress(badge,bar,stamp,"race_%d_%s_%d"%[run.id,current,run.index])
	if run.motor and game.driving:
		game.hud.controls.text="%.0f км/ч     Пробел · Ручник    T · Заезд" % absf(game.car.speed*3.6)
	elif gates() and run.wheel:
		game.hud.controls.text="Shift · Разгон     Пробел · Прыжок     C · Оборот"
	elif gates():
		game.hud.controls.text="Shift · Бег     C · Подкат     Пробел · Прыжок"


func step(dt:float) -> void:
	if not run:
		return
	guard=maxf(.0,guard-dt)
	_refresh_flags()
	for flag:Flag in flags:
		if is_instance_valid(flag) and flag.visible:
			flag.animate(dt)
	if current=="stage":
		if not _can_start() or run.motor!=game.driving:
			return
		var delta:=_here()-run.start
		if absf(delta.z)>1.88 or absf(delta.x)>(2.31 if run.motor else 1.42) or (run.motor and absf(game.car.speed)>1.8):
			return
		if run.wheel and (not game.scooter.available(game) or game.scooter.speed>1.8):
			return
		if not run.motor and (not game.player.is_on_floor() or game.player.position.y>1.03):
			return
		if run.motor:
			# Align the car only when the hull fits, so no wheel is placed through a wall.
			var facing:=.0 if run.direction<0 else PI
			if not game.car._yaw_clear(facing):
				return
			game.traffic.divert(true)
			game.car.rotation.y=facing
			game.car.reset_motion()
		else:
			game.scooter.drop(game)
			game.player.stop()
			game.player.set_crouched(false)
			game.player.heading=.0 if run.direction<0 else PI
			game.player.visual.rotation.y=game.player.heading
			game.player.pitch=-.225
			if run.wheel:
				game.scooter.toggle(game)
				if not game.scooter.active:
					return
				previous_spin=game.scooter.spin_count
		current="wait"
		game.reset_camera=true
		game.hud.notice.get_parent().hide()
		tick=2.42
		game.sound.cue("flip",-12)
		game._rumble(.17,.09)
		return
	if not _can_start() or run.motor!=game.driving or (run.wheel and not game.scooter.active):
		clear()
		game.hud.message("Заезд прерван. T — другие заезды.")
		return
	if current=="wait":
		tick-=dt
		var count:=ceili(tick)
		if cue!=count:
			game.sound.cue("choose" if count>0 else "task",-14)
			cue=count
		if tick>0:
			if run.wheel and game.player.visual.has_method("scoot_pose"):
				game.scooter.weight=move_toward(game.scooter.weight,1.,dt*6.67)
				game.player.visual.call("scoot_pose",game.scooter.weight,.0,.0,.0,.0,.0,.0)
			if not run.motor:
				game.player.visual.call("pose",.0,false,dt)
			return
		current="go"
		tape=Tape.new()
		flag_root.add_child(tape)
		tape.begin(game,run)
		guard=1.15
		toast="Поехали!" if run.motor or run.wheel else "Беги!"
		game.fx.celebrate(_here(),false)
		game._rumble(.22,.10)
		return
	var where:=_here()
	var before:=run.index
	var speed:float=absf(game.car.speed)*3.6 if run.motor else 0.
	if run.wheel:
		run.spins=game.scooter.spin_count-previous_spin
	var change:=run.step(dt,where,where.y,game.player.crouched,speed)
	if tape:
		tape.advance(dt,where,change!=0)
	if not run.motor and not run.wheel:
		game.player.flow_bonus=run.combo*.77
	if change!=0:
		if run.wheel and run.types[before] in ["K","H"]:
			previous_spin=game.scooter.spin_count
		var gate:Flag=flags[before+1]
		guard=1.30
		if change>0:
			if is_instance_valid(gate):
				gate.hide()
			game.fx.celebrate(where,true)
			game.sound.cue("earn",-14)
			game._rumble(.13,.066)
			toast="Чисто! ×%d" % run.chain
		else:
			if is_instance_valid(gate):
				gate.split()
			if run.wheel:
				game.scooter.speed*=.82
			elif not run.motor:
				game.player.velocity*=.49
			game.fx.impact(where+Vector3.UP*.65,.73,false)
			game.sound.cue("bonk",-12)
			game._rumble(.24,.16)
			toast="Задел · +%.1f с" % (2.5 if run.motor else 2.0)
	if run.done:
		_finish()
	elif run.time>run.gold*3.5 or maxf(absf(where.x),absf(where.z-116.))>165.:
		clear()
		game.hud.message("Время вышло. T — вернуться к забегам.")


func _finish() -> void:
	_art(run)
	var claim:=run.record(game.dinner.state,game.friday.campaign.ledger)
	if claim.pb and tape:
		tape.save_personal_best()
	var badge:=str(Race.MEDALS[int(claim.medal)])
	var text:="%.2f с   ·   рекорд %.2f с\nСерия %d. Сбито ворот %d. Штраф %.1f с."%[run.elapsed(),claim.best,run.longest,run.misses,run.penalty]
	if int(claim.payout)>0:
		text+="\n\nЛёха пересчитал сдачу. Твои %d ₽."%claim.payout
	elif claim.pb:
		text+="\n\nНовый рекорд! Деньги за эту медаль уже получены."
	else:
		text+="\n\n«Ну да, ничего. Только ветер попутный был», — говорит Лёха."
	if tape and tape.on_track:
		text+="\n"+tape.comparison()
	var label:=str(Race.OFFERS[run.id][0])
	var next:=_next()
	result={"id":run.id,"time":run.elapsed(),"chain":run.longest,"medal":claim.medal,"hits":run.hits,"misses":run.misses,"money":claim.payout}
	var rows:=[["Вернуться в город",game._close]]
	if next>=0:
		rows.append(["Следующий · "+str(Race.OFFERS[next][0]),_details.bind(next)])
	rows.append(["Реванш  ·  со старта",retry.bind(run.id)])
	rows.append(["Все рекорды",directory])
	game.sound.cue("win",-12)
	game._rumble(.26,.26)
	if run.motor:
		game.car.reset_motion()
	if run.wheel:
		game.scooter.drop(game)
	clear()
	game._save()
	game._open("race_result","ФИНИШ   /   "+label.to_upper(),badge,text,rows)


func _next() -> int:
	if run.wheel:
		return 6+posmod(run.id-5,3)
	if run.id in [0,1,2]:
		return posmod(run.id+1,3)
	return 5 if run.id==4 else (4 if run.id==5 else -1)


func report() -> Dictionary:
	if not run:
		return {"last":result,"state":""}
	return {"id":run.id,"rival":tape!=null and tape.on_track,"pace":tape.comparison() if tape!=null else "","state":current,"time":run.elapsed(),"index":run.index,"misses":run.misses,"combo":run.combo,"gap":run.last_gap if is_finite(run.last_gap) else -1.0}

