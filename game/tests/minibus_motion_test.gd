extends SceneTree
const Motion:=preload("res://sim/minibus/challenge.gd")
const Ride:=preload("res://sim/minibus/ride.gd")
var failures:=0
var attempts:=0
var frames:=0
var maximum:={}


func _check(pass_test:bool,msg:String) -> void:
	if pass_test:
		return
	failures+=1
	if failures<10:
		push_error(msg)


static func axis(m:Motion) -> int:
	if not m.ready():
		return 0
	match m.kind:
		"pies":
			var amount:=m.roll+.705*m.spring+.58*m.v+1.27*m.x
			return int(-signf(amount)) if absf(amount)>.13 else 0
		"catch","punch":
			var delta:=m.target-m.x-.091*m.v
			return int(signf(delta)) if absf(delta)>.062 else 0
	return 0


static func key(m:Motion) -> String:
	if not m.ready():
		return ""
	match m.kind:
		"punch","photo","wallet": return "act" if m.aligned() else ""
		"song": return ["left","act","right"][int(m.target)+1] if m.age>.45 else ""
		"fight": return "hold" if not m.held and m.age>.18 else ""
	return ""


func _example(kind:String,variation:int,hz:float,touch:bool,help:bool) -> void:
	var m:=Motion.new(kind,variation,help)
	attempts+=1
	for step in ceili(hz*15.):
		var input:=axis(m)
		var code:=key(m)
		if code=="hold":
			m.button("act",true)
		elif not code.is_empty():
			m.button(code,true)
			m.button(code,false)
		var target:=INF
		if touch and kind in ["catch","punch"]:
			target=m.target
			input=0
		m.tick(1./hz,input,target)
		frames+=1
		if m.result!=0:
			break
	maximum[kind]=maxf(float(maximum.get(kind,0)),snappedf(m.clock,.01))
	_check(m.result==1 and m.progress==m.count,"Не завершилось %s при %.1f кадр/с, %d, %s" % [kind,hz,variation,m.report()])
	_check(is_finite(m.x) and is_finite(m.v) and is_finite(m.y),"Движение "+kind)


func _initialize()->void:
	for hz:float in [15.,23.,30.,60.,97.,144.]:
		for variation in 3:
			for touch in [false,true]:
				for help in [false,true]:
					for kind:String in Motion.LEN:
						_example(kind,variation,hz,touch,help)
	for kind:String in ["wallet","punch","catch","photo","pies"]:
		var task:=Motion.new(kind,6)
		task.tick(.164,.0)
		var position:=task.x
		var former:=task.tolerance
		task.assist(true)
		_check(task.tolerance>former and task.x==position,"Подсказка сразу меняет допуск, сохраняя положение "+kind)
	var duel:=Motion.new("fight",1)
	for i in 360:
		duel.tick(.04,.0)
	_check(duel.result==-1 and duel.rival==2,"Можно проиграть дуэль")
	var wallet:=Motion.new("wallet",2)
	for i in 120:
		wallet.tick(.04,.0)
	_check(wallet.result==-1,"Прыжок закончился")
	var assist:=Motion.new("pies",0)
	for i in 600:
		assist.tick(.04,.0)
	_check(assist.result==1 and assist.easy,"Подхват после двух поворотов")
	print("Маршрутка · испытаний ",attempts," · кадров ",frames," · максимум в секундах ",maximum)
	quit(failures)
