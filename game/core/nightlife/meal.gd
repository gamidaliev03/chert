extends "turn.gd"
## Three table games. The lunch counter throws pastries, the turntable
## serves a shared supper and the cellar matches labels before a pour.
const MENU:=["Вареники с вишней","Пирожки с луком","Сырники","Хинкали","Чебуреки","Рыба с лимоном","Кусочек торта","Яичница","Золотая груша"]
const STYLES:=[0,1,2,3,4]
const EVENING:=[[0,5,6],[7,3,2],[5,4,8],[1,3,6],[7,0,8]]
const VINE:=["Красное у моря","Белая терраса","Вишнёвый компот"]
const GAG:=["В компот укроп? Это уже окрошка!","Уберите лес. Я заказывал сырник!","Виноград, не винегрет!"]
const FALL:=Vector3(.0,-7.62,.0)
const SERVE_Y:=.796
const TRAY_Z:=.361
const SLOTS:=[Vector3(-.854,.749,-.548),Vector3(.0,.749,-.548),Vector3(.854,.749,-.548)]
const CENTER:=Vector3(.0,.821,.192)
const DISH_R:=Vector2(.658,.326)
const PITCHER:=Vector3(.0,.823,.168)
const STORE:=[Vector3(-.658,.752,.031),Vector3(.658,.752,.031)]
const TWO_PI_THIRDS:=TAU/3.
const STEP:=1./120.
var mode:=""
var course:=0
var total:=0
var good:=0
var misses:=0
var dill:=false
var chosen:=[]
var target:=1
var call:=""
var guest:=""
var dish_index:=0
var spins:=.0
var fall_time:=.0
var duration:=.0
var throw_from:=Vector3.ZERO
var velocity:=Vector3.ZERO
var pastry:=Vector3.ZERO
var fly_to:=.0
var tray_x:=.0
var tray_speed:=.0
var palm:=.0
var forearm:=.0
var timer:=.0
var radial:=.0
var direction:=1.
var angle:=.0
var want:=0
var selected:=0
var serve:=-1
var start_point:=Vector3.ZERO
var destination:=Vector3.ZERO
var reach:=.0
var appeared:=[-1,-1,-1]
var bottles:=[]
var variety:=[]
var order:=0
var height:=.0
var minimum:=.0
var maximum:=.0
var goal:=.0
var flow:=.0
var tilt_bottle:=.0
var syrup:=.0
var overflow:=.0
var assist:=false
var _available:=.0
var _frame:=.0
var _clock:=.0
var _dill_at:=-10.
var _good:=false
var _aim:=0
var _marked:=false
var _stamp:=0
var _until:=.0
var _pick_x:=.0
var _picked:=false
var _turn:=.0
var _spin:=.0
var _wait:=.0
var _desired:=.0
var _flavor:=0
var _tapped:=false
var _spent:=.0
var _pour_at:=.0
var _drops:=[]
var _deliveries:=[]
var _stamps:=[]


func preview() -> void:
	_flavor=book.flavour()
	assist=book.company.assistance
	status=""
	dill=false
	mode=""
	chosen.clear()
	call=""
	appeared=[-1,-1,-1]
	match id:
		"canteen":
			dish_index=STYLES[(_flavor+variant)%STYLES.size()]
			heading=MENU[dish_index]
			badge=["Первая раздача","Двойная порция","Ударный обед"][variant]
			instruction="Подставь тарелку под зелёный круг"
			theme="supper"
			bpm=108+variant*4
		"dinner":
			chosen=EVENING[(_flavor+variant)%EVENING.size()].duplicate()
			heading=["Ужин с друзьями","Стол у моря","Семейный круг"][variant]
			badge=book.companion if book.companion!="" else "Делимся"
			instruction="Подай каждому его блюдо"
			theme="bossa" if variant==0 else "swing" if variant==1 else "supper"
			bpm=[90,108,111][variant]
			angle=.0
			target=1
			want=0
			selected=0
			serve=-1
		"wine":
			heading=VINE[variant]
			instruction="Сверь номер и налей до полосы"
			badge="Седьмой ящик" if _crate() else "Маленькая порция" if _small() else "Подвал"
			theme=["bossa","blues","supper"][variant]
			bpm=[88,84,105][variant]
			bottles=[21,72]
			variety=[variant,(variant+1)%3]
			selected=0
			order=0
			goal=.535
			height=.0
			tilt_bottle=.0
	book.music(theme,bpm)


func begin() -> void:
	course=0
	good=0
	misses=0
	_available=.0
	_frame=.0
	_clock=.0
	_tapped=false
	_spent=.0
	_picked=false
	_until=.0
	_deliveries.clear()
	_stamps.clear()
	match id:
		"canteen":
			total=10+variant*2
			palm=.0
			tray_speed=.0
			tray_x=.0
			_launch()
		"dinner":
			total=6+variant
			appeared=[-1,-1,-1]
			radial=.0
			_turn=.0
			_order_food()
		"wine":
			total=4
			_bottle()


func _crate() -> bool:
	return book.venue.ends_with("_sedmoy_yaschik")


func _small() -> bool:
	return book.venue.ends_with("_na_mizinec")


func _herb() -> void:
	if clock<_dill_at+.316:
		return
	dill=not dill
	_dill_at=clock
	book.cue("dill",1.117 if dill else .811)
	book.emit("herb","on" if dill else "off")
	if dill:
		say(GAG[["canteen","dinner","wine"].find(id)],false,1.828)
	else:
		say("Лес убрали",false,.831)


func _launch() -> void:
	mode="launch"
	var last:=fly_to
	fly_to=book.rng.randf_range(-.963,.963)
	if absf(fly_to-last)<.32:
		fly_to=.77 if last<.0 else -.77
	var x:=book.rng.randf_range(-.516,.516)
	throw_from=Vector3(x,1.176,-.431)
	duration=1.129-.093*variant-.016*course
	fall_time=.0
	velocity=(Vector3(fly_to,SERVE_Y+.052,TRAY_Z)-throw_from)/duration-FALL*duration*.5
	pastry=throw_from
	forearm=.0
	spins=.0
	_good=false
	_available=_clock+.387-.064*variant
	timer=_available-_clock+duration
	badge="Порция  %d / %d"%[course+1,total]
	instruction="Под зелёный круг! Подброс за точность"
	book.cue("bell",.93+.079*variant,.533)


func food_plate() -> Vector3:
	return Vector3(tray_x,SERVE_Y+palm,TRAY_Z)


func _lift() -> void:
	if _clock<_until:
		return
	_until=_clock+.491
	forearm=.394
	book.cue("swish",1.339,.51)


func _lunch(dt:float,motion:Vector2) -> void:
	forearm=maxf(.0,forearm-dt)
	palm=.213*sin(PI*forearm/.394)
	var velocity_x:=4.231*motion.x
	if _picked:
		velocity_x=clampf((_pick_x-tray_x)*22.,-6.482,6.482)
	tray_speed=lerpf(tray_speed,velocity_x,1.-exp(-dt*18.737))
	tray_x=clampf(tray_x+tray_speed*dt,-1.047,1.047)
	timer=maxf(.0,timer-dt)
	match mode:
		"launch":
			if _clock>=_available:
				mode="sail"
				book.cue("swish",.942,.593)
		"sail":
			fall_time+=dt
			pastry=throw_from+velocity*fall_time+FALL*.5*fall_time*fall_time
			spins=TAU*fall_time/duration
			var d:=food_plate()
			var dx:=absf(pastry.x-d.x)
			var dish:=.227+(.023 if assist else .0)-.009*variant
			if fall_time>duration*.68 and pastry.y<=d.y+.052 and absf(pastry.z-d.z)<.194 and dx<dish:
				_good=true
				var clean:=dx<.096 or palm>.079
				get_point(clean)
				_resolve(true,"Подхватил!" if clean and palm>.044 else "Точно!" if clean else "На краешке!")
			elif pastry.y<=.811:
				_resolve(false,"Уехал под стол!")
		"settle":
			var t:=_clock-_available
			if _good:
				pastry=food_plate()+Vector3(.0,.052+.048*absf(sin(t*18.))*(1.-minf(1.,t/.421)),.0)
				spins=.0
			else:
				pastry.z+=dt*.641
				if pastry.z>.685:
					pastry.y=maxf(.071,pastry.y-dt*3.75)
				else:
					pastry.y=.799+.108*absf(sin(t*13.42))*(1.-minf(1.,t/.437))
				spins+=dt*8.874
			if t>.558:
				_next()


func _order_food() -> void:
	mode="turn"
	serve=-1
	var prior:=target
	target=posmod(course+_flavor,3)
	if prior==target and course>0:
		target=posmod(target+1,3)
	want=posmod(_aim+1+book.rng.randi_range(0,1),3)
	_aim=want
	guest=book.company.first_name(target)
	call=MENU[chosen[want]]
	heading=call
	badge="%s   ·   %d / %d"%[guest,course+1,total]
	instruction="Поверни блюдо к стрелке и подай"
	direction=1. if (course+variant)%2==0 else -1.
	timer=7.151-.717*variant
	_available=_clock+.926
	_desired=angle
	_picked=false
	book.cue("tap",1.161,.711)


func dish_angle(index:int) -> float:
	return wrapf(angle+TWO_PI_THIRDS*index,-PI,PI)


func on_table(index:int) -> Vector3:
	if serve==index and mode in ["feed","settle"]:
		var p:=start_point.lerp(destination,smoothstep(.0,1.,reach))
		p.y+=.237*4.*reach*(1.-reach)
		return p
	var az:=dish_angle(index)
	return CENTER+Vector3(sin(az)*DISH_R.x,.0,-cos(az)*DISH_R.y)


func _pick_dish(i:int) -> void:
	if mode!="turn":
		return
	_picked=true
	_desired=angle-dish_angle(i)
	_spin=angle
	_turn=_clock
	_available=_clock+1.74
	book.cue("roll",1.281,.421)


func _choose(direction_key:int) -> void:
	if mode!="turn":
		return
	var active:=posmod(roundi(-_desired/TWO_PI_THIRDS),3) if _picked else selected
	_pick_dish(posmod(active+direction_key,3))


func _offer() -> void:
	if mode!="turn":
		return
	if _picked and _clock-_turn<.252:
		_tapped=true
		return
	serve=selected
	start_point=on_table(serve)
	destination=SLOTS[target]
	mode="feed"
	reach=.0
	_available=_clock
	_tapped=false
	book.cue("swish",1.069,.716)


func _supper(_dt:float) -> void:
	if mode=="turn":
		timer=maxf(.0,timer-_dt)
		if _picked:
			angle=lerpf(_spin,_desired,smoothstep(.0,.251,_clock-_turn))
		if _clock>_available:
			_picked=false
			angle+=direction*(.94+.244*variant+.07*course)*_dt
			_desired=angle
		selected=posmod(roundi(-angle/TWO_PI_THIRDS),3)
		if _tapped and _clock>_turn+.251 or timer<=.0:
			_offer()
	elif mode=="feed":
		reach=clampf((_clock-_available)*1.937,.0,1.)
		if reach>=1.:
			var right:=serve==want
			if right:
				get_point(absf(dish_angle(serve))<.219)
			appeared[target]=chosen[serve]
			_deliveries.append({"guest":guest,"food":MENU[chosen[serve]],"right":right})
			_resolve(right,"%s  «То, что надо!»"%guest if right else "%s  «Поменяемся?»"%guest)
	elif mode=="settle" and _clock>_available+.829:
		_next()



func _bottle() -> void:
	mode="serve"
	height=.0
	syrup=.0
	overflow=.0
	flow=.0
	tilt_bottle=.0
	_pour_at=.0
	_marked=false
	_spent=.0
	_drops.clear()
	selected=book.rng.randi_range(0,1)
	order=book.rng.randi_range(0,1)
	bottles=[book.rng.randi_range(11,51),book.rng.randi_range(52,98)]
	if book.rng.randi()%2:
		bottles.reverse()
	_stamp=bottles[order]
	variety=[variant,variant]
	variety[1-order]=posmod(variant+1+book.rng.randi_range(0,1),3)
	goal=book.rng.randf_range(.277,.44) if _small() else book.rng.randf_range(.425,.779)
	var margin:=(.092 if assist else .075)-.003*course
	minimum=goal-margin
	maximum=goal+margin
	dish_index=variant
	timer=9.177
	heading="%s  № %d"%["Ящик" if _crate() else "Этикетка" if _small() else "Бутылка",_stamp]
	instruction="Выбери тот же номер"
	badge="%s   ·   %d / %d"%[VINE[variant],course+1,total]
	revision+=1
	book.cue("tap",.963,.584)


func _pick_bottle(i:int) -> void:
	if mode!="serve":
		return
	selected=clampi(i,0,1)
	book.cue("pick",1.221,.528)


func _pour() -> void:
	if mode=="serve":
		mode="pour"
		instruction="Останови струю у светлой полосы"
		_pour_at=_clock
		_marked=false
		book.cue("lever",1.118,.669)
	elif mode=="pour":
		_stop()


func _stop() -> void:
	mode="drip"
	_spent=_clock
	book.cue("cup",1.226,.779)


func spout(i:int) -> Vector3:
	var side:=i*2.-1.
	var p:Vector3=STORE[i]+Vector3.UP*.552
	if i!=selected:
		return p
	var t:=clampf(tilt_bottle,.0,1.)
	p=p.lerp(Vector3(.047*side,1.487,.168),smoothstep(.0,1.,t))
	p.y+=.208*sin(t*PI)
	return p


func vessel(i:int) -> Transform3D:
	var a:=(i*2.-1.)*1.993*tilt_bottle if i==selected else .0
	var rot:=Basis(Vector3.BACK,a)
	return Transform3D(rot,spout(i)-rot.y*.552)


func liquid_y() -> float:
	return PITCHER.y+.171+.315*height


func drips() -> Array:
	return _drops


func _barrel(dt:float,held:Dictionary) -> void:
	if mode=="serve":
		timer=maxf(.0,timer-dt)
		if timer<=.0:
			_resolve(false,"Этикетку унесли")
		return
	if mode=="settle":
		if _clock>_available+.911:
			_next()
		return
	if mode=="pour":
		if held.has("accept") and _clock-_pour_at>.296:
			_marked=true
		if _marked and not held.has("accept"):
			_stop()
		tilt_bottle=minf(1.,tilt_bottle+dt*2.73)
		if tilt_bottle>.86:
			var velocity_in:=.382+.069*course+.031*sin(_clock*5.287)
			flow=lerpf(flow,velocity_in,1.-exp(-dt*27.128))
			if _clock>_wait:
				book.cue("slurp",.696+height*.333,.529)
				_wait=_clock+.347
	elif mode=="drip":
		flow=maxf(.0,flow-3.366*dt)
		if flow<=.0:
			tilt_bottle=maxf(.0,tilt_bottle-2.462*dt)
	if flow>.001:
		var p:=spout(selected)
		_drops.append({"p":p,"v":Vector3((PITCHER.x-p.x)*5.7,-1.42,.0),"volume":flow*dt})
	for j in range(_drops.size()-1,-1,-1):
		var d:Dictionary=_drops[j]
		d.v.y-=9.81*dt
		d.p+=d.v*dt
		if d.p.y<=liquid_y():
			height+=d.volume
			if height>1.:
				overflow+=height-1.
				height=1.
			_drops.remove_at(j)
	syrup=lerpf(syrup,height,1.-exp(-dt*24.))
	if mode=="pour" and (height>=.99 or _clock-_pour_at>3.327):
		_stop()
	elif mode=="drip" and tilt_bottle<=.0 and _drops.is_empty():
		var matches:=selected==order
		var level:=height>=minimum and height<=maximum
		var text:="Заказ принят!" if matches and level else "Это другой ящик" if _crate() and not matches else "Номер не тот" if not matches else "Недолив" if height<minimum else "Через край!" if overflow>.0 else "Выше отметки"
		if matches and level:
			get_point(absf(height-goal)<.037)
		_stamps.append({"number":_stamp,"selection":bottles[selected],"flavor":VINE[variety[selected]],"matched":matches,
			"level":height,"requested":goal,"overflow":overflow})
		if overflow>.0:
			book.cue("splash",.713)
		_resolve(matches and level,text)


func _resolve(ok:bool,text:String) -> void:
	_good=ok
	mode="settle"
	_available=_clock
	progress=(course+1.)/total
	if ok:
		good+=1
		book.cue("cup",.855+.031*good,.76)
		book.cue("tip",1.177,.694)
	else:
		misses+=1
		streak=0
		book.cue("no",1.093,.651)
	if clock-_dill_at>1.05:
		say(text,not ok,.914)


func _next() -> void:
	course+=1
	if course>=total:
		_complete()
		return
	match id:
		"canteen":_launch()
		"dinner":_order_food()
		"wine":_bottle()


func _complete() -> void:
	mode="done"
	var ok:=good>=ceili(total*.62)
	var line:=""
	var minutes:=8
	var details:={"served":good,"total":total,"dill":dill,"perfect":perfect,"helped_friend":ok and good==total}
	match id:
		"canteen":
			heading=MENU[dish_index]
			details.dish=heading
			line="Обед пойман. Повариха просит подержать ещё и половник." if ok else "Под столом обедает местный кот."
			if dill:
				line="Компот с укропом? Это уже окрошка!"
		"dinner":
			heading="Стол на троих"
			minutes=18
			details.guests=_deliveries.duplicate(true)
			line="Добавку просят сразу трое!" if ok else "Меняемся тарелками по часовой стрелке."
			if dill:
				line="«Торт с укропом?» На кухне объявили конкурс смельчаков."
		"wine":
			heading=VINE[variant]
			minutes=10
			details.bottles=_stamps.duplicate(true)
			details.compote=variant==2
			line="Все накладные на месте, бокал у хозяина." if ok else "Хозяин уносит лишнюю бутылку обратно в погреб."
			if dill:
				line="«Аромат южного склона?» — «Нет. Это укроп»."
	badge="%d / %d  ·  %d точно"%[good,total,perfect]
	finish("won" if ok else "lost",roundi(good*100./total),id,line,minutes,details)


func tick(dt:float,motion:Vector2,held:Dictionary) -> void:
	_frame+=dt
	while phase=="play" and _frame>=STEP:
		_clock+=STEP
		match id:
			"canteen":_lunch(STEP,motion)
			"dinner":_supper(STEP)
			"wine":_barrel(STEP,held)
		_frame-=STEP


func idle(dt:float) -> void:
	if phase=="ready" and id=="dinner":
		angle+=dt*.397


func extra(key:String) -> void:
	if key=="secondary" and phase=="ready":
		_herb()


func action(key:String) -> void:
	if key=="secondary":
		_herb()
		return
	match id:
		"canteen":
			if key=="accept":
				_lift()
			elif key in ["left","right"]:
				_picked=false
				tray_speed=2.984 if key=="right" else -2.984
		"dinner":
			if key=="accept":
				_offer()
			elif key in ["left","right"]:
				_choose(1 if key=="right" else -1)
		"wine":
			if key=="accept":
				_pour()
			elif key in ["left","right"]:
				_pick_bottle(1-selected)


func point(p:Vector2,_drag:bool,release:bool) -> void:
	if phase!="play":
		return
	if id=="canteen":
		_picked=not release
		_pick_x=clampf(p.x,-1.079,1.079)
	elif not release and not _drag:
		if id=="dinner" and mode=="turn":
			var best:=.48
			var nearest:=-1
			for i in 3:
				var q:=on_table(i)
				var d:=p.distance_to(Vector2(q.x,q.z))
				if d<best:
					best=d
					nearest=i
			if nearest==selected:
				_offer()
			elif nearest>=0:
				_pick_dish(nearest)
		elif id=="wine":
			if absf(p.x)>.341 and mode=="serve":
				_pick_bottle(1 if p.x>.0 else 0)
			else:
				_pour()


func actions() -> Array:
	var joke:="Убрать укроп" if dill else "Укроп"
	if phase!="play":
		var label:="Поймать" if id=="canteen" else "Угостить" if id=="dinner" else "Подать"
		var options:=[button("left",""),button("accept",label if phase=="ready" else "Ещё раз",true),button("right","")]
		if phase=="ready":
			options.append(button("secondary",joke))
		return options
	if id=="wine" and mode not in ["serve","pour"]:
		return []
	if id=="dinner" and mode!="turn":
		return []
	if id=="wine" and mode=="pour":
		return [button("accept","Стоп",true)]
	var label:="Подхватить" if id=="canteen" else "Подать" if id=="dinner" else "Налить"
	return [button("left",""),button("accept",label,true),button("right",""),button("secondary",joke)]


func report() -> Dictionary:
	var data:=super.report()
	data.merge({"mode":mode,"course":course,"total":total,"served":good,"misses":misses,"target":target,"dill":dill,
		"tray_x":tray_x,"fly_to":fly_to,"angle":angle,"selected":selected,"want":want,"caller":guest,"dish":call,
		"order":order,"stamp":_stamp,"bottles":bottles.duplicate(),"volume":height,"goal":goal,"timer":timer})
	return data

