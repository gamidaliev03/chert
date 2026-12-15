extends "turn.gd"
const Slate:=preload("cushions.gd")
const X:=Slate.X
const Z:=Slate.Z
const R:=Slate.R
const D:=Slate.D
const NAMES:=["Три шара","Восьмёрка","Шесть луз"]
const SHOT_LIMIT:=7
const MATCH_LIMIT:=64
const SPIN:=[.0,-.92,.92]
var table:=Slate.new()
var aim:=.0
var power:=.64
var english:=0
var targets:=[0,0]
var rival:=false
var shots:=0
var vertical:=false
var opponent:=""
var scored:=0
var player_pots:=0
var practice:=0
var remaining:=.0
var thinking:=.0
var aiming:=false
var assists:=0
var contact:=.0
var impact_site:=Vector2.ZERO
var striking:=.0
var placement:=false
var adjust:=.0
var break_shot:=false
var bonus:=0
var suggested:=Vector2.ZERO
var _down:=false
var _to:=.0
var _strength:=.0
var _spin:=0
var _want:=[]
var _slow:=false


func preview() -> void:
	heading=NAMES[variant]
	opponent=book.companion if book.companion!="" else book.host
	instruction=["Три шара за семь ударов","Соперник  ·  %s    Чёрный последним"%opponent,"Убери все шары за минуту"][variant]
	practice=int(book.memory.get("rack",0))
	_rack()
	badge="№ %d"%(practice%10+1) if variant==0 else "8" if variant==1 else "60 с"


func _rack() -> void:
	table.layout(variant,practice,book.rng)
	aim=.0
	power=.928 if variant==1 else .60
	english=0
	rival=false
	thinking=.0
	contact=.0
	striking=.0
	placement=false
	shots=0
	player_pots=0
	scored=0
	bonus=0
	targets=[0,0]
	break_shot=variant==1
	remaining=60.
	adjust=.0
	assists=0
	_down=false
	assisted(false)


func begin() -> void:
	_rack()
	_caption()
	# The first shot is lined up, subsequent shots are fully manual.
	if variant==1:
		say("Ваш разбой",false,1.4)
	else:
		say("Выбери направление кием",false,1.45)


func _group(ball:int) -> int:
	return 0 if ball==0 else 8 if ball==8 else 1 if ball<8 else 2


func _remaining(group:int) -> int:
	var n:=0
	for j in range(1,16):
		if table.balls[j] and (group==0 or _group(j)==group):
			n+=1
	return n


func _legal() -> Array:
	var allowed:=[]
	var suit:int=targets[int(rival)]
	for j in range(1,16):
		if not table.balls[j]:
			continue
		if variant!=1 or (j!=8 and (suit==0 or _group(j)==suit)):
			allowed.append(j)
	if allowed.is_empty() and variant==1:
		allowed=[8]
	return allowed


func _search(cpu:bool) -> Dictionary:
	var best:={}
	var cost:=100.
	var ball:=table.pos[0]
	var fallback:={}
	var backup:=100.
	if break_shot:
		return {"angle":.0,"power":.954,"spin":0,"target":1,"pocket":-1}
	for j:int in _legal():
		var object:=table.pos[j]
		var distance:=ball.distance_to(object)
		var path:=table.path(ball,object,0,j,-.0005)
		var penalty:=distance+(.0 if path else 5.)
		if penalty<backup:
			backup=penalty
			fallback={"angle":ball.angle_to_point(object),"power":.547,"spin":0,"target":j,"pocket":-1}
		for k in Slate.POCKETS.size():
			var pocket:Vector2=Slate.POCKETS[k]
			var out:=(pocket-object).normalized()
			var ghost:=object-out*(D+.0001)
			if absf(ghost.x)>X-R or absf(ghost.y)>Z-R:
				continue
			var incidence:=(ghost-ball).normalized().dot(out)
			if incidence<.286:
				continue
			if not table.path(object,pocket,j,0,.0008) or not table.path(ball,ghost,0,j,.0005):
				continue
			var travel:=object.distance_to(pocket)
			var scale:=distance*.32+travel*.33+(1.-incidence)*1.36
			if k%3==1 and absf(out.y)<.65:
				scale+=1.55
			if cpu:
				scale+=book.rng.randf_range(.0,.18)
			if scale<cost:
				cost=scale
				var v1:=(.762+sqrt(.86*travel)+travel*.225)/incidence
				var v:=sqrt(v1*v1+.79*distance)+distance*.293
				best={"angle":ball.angle_to_point(ghost),"power":clampf(sqrt(maxf(.0,(v-.45)/5.77)),.27,.91),"spin":0,"target":j,"pocket":k}
	return fallback if best.is_empty() else best


func assisted(announce:=true) -> void:
	if not table.balls[0] or table.moving or striking>.0:
		return
	var solution:=_search(false)
	if solution.is_empty():
		return
	aim=solution.angle
	power=solution.power
	english=0
	suggested=table.pos[solution.target]
	if announce:
		assists+=1
		_slow=true
		say("Линия до лузы  ·  −3 очка" if int(solution.pocket)>=0 else "Прямой удар  ·  −3 очка",false,1.23)
		book.cue("tick")


func _cue_rival() -> void:
	thinking=1.09
	var solution:=_search(true)
	if solution.is_empty():
		thinking=.0
		return
	var error:=.022 if solution.pocket>=0 else .086
	_to=solution.angle+book.rng.randfn(.0,error)
	_strength=clampf(solution.power*book.rng.randf_range(.87,1.19),.25,.964)
	_spin=0 if book.rng.randf()>.15 else book.rng.randi_range(1,2)


func _caption() -> void:
	if phase!="play":
		return
	match variant:
		0:
			heading="Три шара"
			badge="Удары  %d / %d"%[mini(shots,SHOT_LIMIT),SHOT_LIMIT]
			progress=scored/3.
		1:
			heading=opponent if rival else "Твой ход"
			var suit:int=targets[int(rival)]
			badge="Открытый стол" if suit==0 else "Чёрный № 8" if _remaining(suit)==0 else ("Сплошные" if suit==1 else "Полосатые")+"  ·  %d"%_remaining(suit)
			progress=.0 if suit==0 else 1.-_remaining(suit)/7.
		2:
			heading="На время"
			badge="%d с  ·  %d/6"%[ceili(remaining),scored]
			progress=remaining/60.
	if placement:
		instruction="Поставь белый на свободное место"
	elif rival:
		instruction="Соперник целится" if not table.moving else ""
	elif not table.moving and not striking>.0:
		instruction="Коснись сукна или поверни кий"
	else:
		instruction=""


func action(key:String) -> void:
	if table.moving or rival or striking>.0:
		return
	if placement:
		if key=="accept":
			placement=false
			assisted(false)
			_caption()
		return
	match key:
		"left","right":
			aim+=.0047 if key=="right" else -.0047
		"up","down":
			power=clampf(power+(.035 if key=="up" else -.035),.094,1.)
		"accept":
			_wind()
		"secondary":
			english=(english+1)%3
			say(["По центру","Винт влево","Винт вправо"][english],false,1.)
			book.cue("tick")
		"third":
			assisted()
		"alternate":
			_slow=not _slow
			say("Тонкая наводка" if _slow else "Обычная наводка")
		"choice":
			power=clampf(power+.18 if power<.93 else .19,.094,1.)
			book.cue("tick")


func point(p:Vector2,drag:bool,release:bool) -> void:
	if phase!="play" or rival or table.moving or striking>.0:
		return
	if release:
		_down=false
		return
	if absf(p.x)>X+.19 or absf(p.y)>Z+.14:
		return
	if placement:
		if table.clear(p):
			table.pos[0]=p
		return
	var delta:=p-table.pos[0]
	if delta.length()>.054:
		if not drag:
			_down=true
		if _down:
			aim=delta.angle()
			_slow=true


func _wind() -> void:
	_want=_legal()
	striking=.211
	contact=.0
	placement=false
	_slow=false
	_down=false
	_caption()


func _strike() -> void:
	shots+=1
	impact_site=table.pos[0]
	contact=.246
	table.strike(Vector2.from_angle(aim),.45+5.77*power*power,SPIN[english])
	_caption()


func tick(dt:float,motion:Vector2,held:Dictionary) -> void:
	if variant==2:
		remaining=maxf(.0,remaining-dt)
		if remaining==.0 and not table.moving and striking<=.0:
			_complete(scored==6)
			return
		_caption()
	contact=maxf(.0,contact-dt)
	if table.moving:
		table.advance(dt*(1.33 if rival else 1.))
		for sound:String in table.sounds:
			var v:float=table.sounds[sound]
			book.cue(sound,clampf(.93+.039*v,.92,1.146),clampf(.39+v*.29,.4,1.19))
		table.sounds.clear()
		if not table.moving:
			_resolve()
		return
	if striking>.0:
		striking=maxf(.0,striking-dt)
		if striking<=.0:
			_strike()
		return
	if rival:
		thinking=maxf(.0,thinking-dt)
		aim=lerp_angle(aim,_to,1.-exp(-dt*7.7))
		power=lerpf(power,_strength,1.-exp(-dt*6.))
		if thinking<=.0:
			aim=_to
			power=_strength
			english=_spin
			_wind()
		return
	if placement:
		var direction:=Vector2(-motion.y,motion.x) if vertical else motion
		var p:=table.pos[0]+direction*dt*.972
		if table.clear(p):
			table.pos[0]=p
		return
	adjust=adjust+dt if absf(motion.x)>.02 else .0
	var rate:=.221 if _slow or held.has("precision") else lerpf(.246,2.21,smoothstep(.0,.61,adjust))
	aim=wrapf(aim+motion.x*dt*rate,-PI,PI)
	power=clampf(power-motion.y*dt*.48,.094,1.)


func _resolve() -> void:
	var scratch:=0 in table.sunk
	var got:=table.sunk.size()-int(scratch)
	scored+=got
	if not rival:
		player_pots+=got
	if got>=2:
		bonus+=1
	if variant!=1:
		if scratch:
			table.place(0,table.respot(Vector2(-.67,.0)))
			placement=true
			say("Белый в лузе. Поставь его заново.",true,1.67)
		elif got:
			say("Дуплет!" if got>1 else "В лузе!")
			book.cue("tip")
		elif table.first<0:
			say("Мимо",true,.88)
		if not _remaining(0) or (variant==0 and shots>=SHOT_LIMIT) or (variant==2 and remaining<=.0):
			_complete(not _remaining(0))
			return
		english=0
		_caption()
		return
	var index:=int(rival)
	var fumbled:=scratch or table.first not in _want or (not table.rail and got==0)
	var group:int=targets[index]
	if 8 in table.sunk:
		if break_shot and not fumbled:
			table.place(8,table.respot(Vector2(.585,.0),8))
			got-=1
		else:
			var legal_finish:=8 in _want and not fumbled
			_complete(legal_finish!=rival, "Чёрный в лузе!" if legal_finish else "Чёрный вне очереди.")
			return
	var keep:=false
	for ball:int in table.sunk:
		if ball==0 or ball==8:
			continue
		if group==0 and not fumbled:
			group=_group(ball)
			targets[index]=group
			targets[1-index]=3-group
		if _group(ball)==group:
			keep=true
	if shots>=MATCH_LIMIT:
		_complete(false,"Время стола истекло.")
		return
	if fumbled or not keep:
		rival=not rival
	if fumbled:
		table.place(0,table.respot(Vector2(-.596,book.rng.randf_range(-.28,.28))))
		placement=not rival
		say("Фол. Белый с руки",rival,1.73)
	elif keep:
		say("Серия!" if got>1 else "Ещё удар",false,1.47)
		book.cue("tip")
	else:
		say("Смена хода",false,.87)
	break_shot=false
	english=0
	if rival:
		_cue_rival()
	_caption()


func _complete(ok:bool,why:="") -> void:
	var message:=why
	var points:=0
	if variant==0:
		message="Три шара! Ударов — %d."%shots if ok else "За семь ударов в лузах %d из 3."%scored
		points=100-(shots-3)*7 if ok else scored*24
		if ok:
			book.memory.rack=practice+1
			practice+=1
	elif variant==2:
		message="Все шесть луз за %d с!"%ceili(60.-remaining) if ok else "До звонка забито %d из 6."%scored
		points=clampi(74+roundi(remaining),74,100) if ok else scored*12
	else:
		points=100 if ok else mini(62,player_pots*8)
		message+=" "+("Твоя партия." if ok else "Партия соперника.")
	points=maxi(1 if ok else 0,points-3*assists)
	badge="Ударов  ·  %d"%shots
	heading=NAMES[variant]
	finish("won" if ok else "lost",points,"billiards",message,15 if variant==1 else 6,
		{"shots":shots,"assists":assists,"potted":player_pots,"doubles":bonus,"mode":variant})


func actions() -> Array:
	if phase!="play":
		return [button("left",""),button("accept","К столу" if phase=="ready" else "Ещё партию",true),button("right","")]
	if table.moving or rival or striking>.0:
		return []
	if placement:
		return [button("accept","Поставить",true)]
	return [button("third","Прицел −3"),button("accept","Удар",true),button("secondary",["Винт","Влево","Вправо"][english])]


func report() -> Dictionary:
	var data:=super.report()
	data.merge({"shots":shots,"assists":assists,"potted":player_pots,"on_table":_remaining(0),"rival":rival,
		"moving":table.moving,"angle":aim,"power":power,"spin":english,"placement":placement,
		"groups":targets.duplicate(),"strike":striking,"first":table.first})
	return data

