extends "turn.gd"
## A short courier film played on a physical proscenium. Ground height,
## scooter wheels and ticket pickups share the same collision timeline.
const FILMS:=["Курьер и караси","Лимонадный экспресс","До рассвета"]
const THAT_WAY:=["Удочки по почте!","За лимонадом!","Последний трамвай!"]
const ENDS:=["Карасей довезли до реки. На мосту стояли с оркестром.",
	"Успел! Пузырьков в лимонаде хватило даже на титры.",
	"Утренняя смена машет Артёму из первого трамвая."]
const CUTS:=["Чайки подписали акт о недостаче рыбы.","Ящик помялся. Получился лимонный лёд.",
	"За трамваем бежал весь зал. Зато было весело!"]
const X:=-1.139
const TOP:=.674
const LOW:=.453
const SHIFT:=.17
const GRAVITY:=6.519
const STEP:=1./120.
const BAGS:="crates"
const BANNER:="banner"
const EASY:="star"
var obstacles:Array[Dictionary]=[]
var x:=X
var y:=.0
var vx:=.0
var vy:=.0
var crouch:=.0
var reel:=.0
var pace:=.0
var duration:=.0
var total:=0
var crossed:=0
var cleared:=0
var tickets:=0
var dropped:=0
var horns:=0
var misses:=0
var stopped:=false
var pause_at:=.0
var checkpoint:=-1
var lane_hint:=""
var mode:=""
var remaining:=.0
var stamp:=.0
var punch:=.0
var thud:=.0
var glow:=.0
var projection:=.0
var frame:=false
var aisle:=false
var garage:=false
var stopped_at:=.0
var ticket_at:=Vector2.ZERO
var ground:=true
var _left:=.0
var _t:=.0
var _jump_at:=-1.
var _held_until:=.0
var _pause_end:=.0
var _drive:=.0
var _freeze:=.0


func preview() -> void:
	frame=book.venue.ends_with("_oskol")
	aisle=book.venue.ends_with("_vagon")
	garage=book.venue.ends_with("_ekran")
	theme=["film","swing","funk"][variant]
	bpm=[120,126,114][variant]
	heading=FILMS[variant]
	instruction="Перепрыгни ящики и собери билеты" if variant==0 else "Ящик — прыжок, флаг — пригнись"
	badge="Диафильм" if frame else "Вагон 7" if aisle else "Крыша гаража" if garage else "Выбери ленту"
	book.music(theme,bpm)
	mode=""
	status=""
	stopped=false
	x=X
	y=.0
	crouch=.0
	reel=.0
	obstacles.clear()


func begin() -> void:
	mode="count"
	reel=.0
	_t=.0
	_left=.0
	x=X
	y=.0
	vx=.0
	vy=.0
	crouch=.0
	ground=true
	stopped=false
	thud=.0
	stamp=.0
	glow=.0
	punch=.0
	_jump_at=-1.
	_held_until=.0
	_pause_end=.0
	_freeze=.0
	tickets=0
	horns=0
	dropped=0
	cleared=0
	crossed=0
	misses=0
	pace=1.848+.227*variant
	if aisle:
		pace+=.126
	duration=.0
	checkpoint=-1
	_make_movie()
	heading=THAT_WAY[variant]
	badge="Мотор!"
	lane_hint=""
	instruction="Следи за билетами"
	remaining=duration
	book.music(theme,bpm,true)
	book.cue("reel",.831,.899)


func _make_movie() -> void:
	obstacles.clear()
	total=9+2*variant
	var mark:=3.364
	for i in total:
		var kind:=BAGS
		if i in [1,5,10]:
			kind=EASY
		elif variant>0 and i>0:
			kind=BANNER if (i%3==2 or variant==2 and book.rng.randi()%3==0) else BAGS
		var h:=.179 if variant==0 else .224 if i%2 else .231
		var ticket:=.891 if kind==BAGS else .211 if kind==BANNER else .446
		var distance:=pace*(1.652-.073*variant+book.rng.randf_range(-.082,.142))
		obstacles.append({"kind":kind,"index":i,"mark":mark,"h":h,"ticket":ticket,
			"hit":false,"reached":false,"taken":false,"broken":false,"timed":false,"ring":false,"cleared":false})
		mark+=distance
	duration=(mark-pace*.721)/pace


func road(o:Dictionary) -> float:
	return X+float(o.mark)-reel


func _jump() -> void:
	if not ground:
		return
	ground=false
	_jump_at=_t
	vy=2.759
	_held_until=.0
	book.cue("jump",1.114,.753)


func _duck() -> void:
	if ground:
		_held_until=maxf(_held_until,_t+.731)
		book.cue("swish",.821,.6)
	else:
		vy=minf(vy,-1.844)
		_held_until=maxf(_held_until,_t+.425)


func _bell() -> void:
	if punch>.0:
		return
	punch=.372
	book.cue("bell",1.417,.735)
	if checkpoint>=0 and checkpoint<obstacles.size():
		var o:=obstacles[checkpoint]
		if o.ring or absf(road(o)-x)>.552:
			return
		o.ring=true
		horns+=1
		stamp=.51
		say("Звонок в такт!",false,.527)


func _active() -> void:
	if crossed>=total:
		return
	var next:=obstacles[crossed]
	var dx:=road(next)-x
	if dx<2.183 and checkpoint!=crossed:
		checkpoint=crossed
		lane_hint=next.kind
		instruction="Прыжок!" if next.kind==BAGS else "Под флаг!" if next.kind==BANNER else "Звонок у билета!"
		book.cue("rim",.946+variant*.083,.576)
	badge="Билеты  %d / %d"%[tickets,total]
	if frame and dx<=pace*.426 and not next.timed and not next.reached and next.kind!=EASY:
		next.timed=true
		stopped=true
		mode="frame"
		pause_at=_t
		stopped_at=dx
		instruction="Следующий кадр   ·   "+("Прыжок" if next.kind==BAGS else "Пригнись")
		book.cue("clack",1.21,.892)


func _contact(o:Dictionary) -> void:
	o.hit=true
	o.broken=true
	misses+=1
	thud=.443
	_freeze=.072
	streak=0
	book.cue("spring",.831,.81)
	book.emit("bump")
	say("Ещё дубль!",true,.596)


func _events() -> void:
	for o:Dictionary in obstacles:
		if o.reached:
			continue
		var dx:=road(o)-x
		if dx>1.436:
			break
		if absf(dx)<.242 and not o.hit:
			if o.kind==BAGS and y<o.h-.016:
				_contact(o)
			elif o.kind==BANNER and y+lerpf(TOP,.372,crouch)>LOW:
				_contact(o)
		if not o.hit and not o.taken and absf(dx)<.151:
			var d:=absf(y+.419-.194*crouch-o.ticket)
			if d<.174:
				o.taken=true
				tickets+=1
				ticket_at=Vector2(road(o),o.ticket)
				glow=.349
				book.cue("tip",1.092+.051*(tickets%4),.619)
		if dx<-.303:
			o.reached=true
			crossed+=1
			if not o.hit:
				get_point(o.taken)
				cleared+=1
				o.cleared=true
			if not o.taken:
				dropped+=1
			_active()


func _project(dt:float,held:Dictionary) -> void:
	if mode=="count":
		projection=smoothstep(.0,.763,_t)
		if _t>.898:
			mode="run"
			book.cue("pick",1.33,.832)
		return
	if stopped:
		if _t-pause_at<1.577:
			return
		stopped=false
		mode="run"
	if mode=="finish":
		if _t-_pause_end>=1.181:
			_end_film()
		return
	var old_x:=x
	vx+=((X+_drive*.557-x)*49.83-vx*12.58)*dt
	x=clampf(x+vx*dt,-1.883,-.442)
	if _drive<-.1 and x<old_x:
		x=maxf(x,old_x-pace*.74*dt)
	vy-=GRAVITY*dt
	y=maxf(.0,y+vy*dt)
	if y==.0:
		if not ground:
			book.cue("rubber",1.091,.422)
		ground=true
		vy=.0
	var sliding:=held.has("secondary") or held.has("down") or _t<_held_until
	crouch=move_toward(crouch,1. if sliding and ground else .0,dt*(10.355 if sliding else 8.241))
	reel+=pace*dt
	remaining=maxf(.0,duration-reel/pace)
	progress=minf(1.,reel/(duration*pace))
	_active()
	_events()
	if remaining<=.0 and crossed>=total:
		mode="finish"
		_pause_end=_t
		instruction="Титры"
		book.cue("chime",.935,.735)


func _end_film() -> void:
	mode="credits"
	var ok:=cleared>=ceili(total*.721)
	var points:=clampi(roundi((cleared*65.+tickets*35.)/total)+horns*3,0,100)
	var caption:String=ENDS[variant] if ok else CUTS[variant]
	heading=FILMS[variant]
	badge="Билеты  %d / %d"%[tickets,total]
	finish("won" if ok else "lost",points,"film",caption,12+variant*2,{"title":heading,"tickets":tickets,"total":total,
		"horns":horns,"cleared":cleared,"gags":misses,"credits":true,"helped_friend":ok and misses==0})


func tick(dt:float,motion:Vector2,held:Dictionary) -> void:
	_drive=motion.x
	_left+=dt
	while phase=="play" and _left>=STEP:
		_left-=STEP
		_t+=STEP
		thud=maxf(.0,thud-STEP)
		glow=maxf(.0,glow-STEP)
		stamp=maxf(.0,stamp-STEP)
		punch=maxf(.0,punch-STEP)
		if _freeze>.0:
			_freeze-=STEP
			continue
		_project(STEP,held)


func action(key:String) -> void:
	if mode in ["count","finish"]:
		return
	if key in ["accept","up","secondary","down"]:
		if stopped:
			stopped=false
			mode="run"
			book.cue("clack",1.416,.687)
		if key=="up" or key=="accept":
			_jump()
		else:
			_duck()
	elif key=="third":
		_bell()


func point(p:Vector2,drag:bool,release:bool) -> void:
	if drag or release or phase!="play":
		return
	action("accept" if p.y>.659 else "secondary")


func actions() -> Array:
	if phase!="play":
		var go:="Билет вверх" if aisle else "Крутить" if frame else "Занять стул" if garage else "Смотреть"
		return [button("left",""),button("accept",go if phase=="ready" else "Ещё дубль",true),button("right","")]
	if mode=="finish":
		return []
	var controls:=[]
	if variant>0:
		controls.append(button("secondary","Пригнись",lane_hint==BANNER))
	controls.append(button("accept","Прыжок",lane_hint!=BANNER))
	controls.append(button("third","Звонок",lane_hint==EASY))
	return controls


func report() -> Dictionary:
	var data:=super.report()
	var upcoming:=road(obstacles[crossed])-x if crossed<obstacles.size() else 0.
	data.merge({"mode":mode,"x":x,"jump":y,"ground":ground,"slide":crouch,"cleared":cleared,
		"tickets":tickets,"count":total,"misses":misses,"upcoming":upcoming,"obstacle":lane_hint,
		"reel":reel,"stopped":stopped,"horns":horns,"pace":pace})
	return data

