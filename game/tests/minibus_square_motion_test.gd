extends SceneTree
const Round:=preload("res://sim/minibus/plaza_round.gd")
var errors:=0
var checks:=0
var frames:=0
var rounds:=0
var times:={}
var score_range:={}
var tags:={}


func _check(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=10:
			push_error(message)


func _example(kind:String,variation:int,hz:float,easy:bool)->void:
	var r:=Round.new({"id":"brod."+str(variation),"serial":variation+1,"kind":kind},easy,variation%2==0)
	var dt:=1./hz
	rounds+=1
	r.tick(.0)
	r.tick(-1.)
	r.tick(NAN)
	_check(r.state=="ready" and r.elapsed==.0,"Неверный шаг времени")
	r.command("act")
	var travel:=.0
	var held:=true
	for i in ceili(hz*38.):
		if i==8:
			r.suspend(true)
			var snapshot:=r.report()
			r.tick(.136,-1.,true)
			_check(snapshot==r.report(),"Пауза сохраняет положение")
			r.suspend(false)
			if kind!="concert":
				r.command("act")
		var axis:=.0
		if kind=="tea":
			axis=clampf((-r.support-r.tilt_v*.12)*1.66,-1.,1.)
		if kind=="concert" and r.due<r.melody.size() and r.clock>=r.scheduled(r.due)-dt*.47:
			var note:String=r.LANES[r.melody[r.due]]
			r.command(note)
			r.command(note,false)
		if kind=="rematch":
			axis=1.
			if variation%2==1:
				if held and r.charged[0]>.862:
					held=false
					r.command("act",false)
				elif not held and r.cool[0]<=.0:
					r.command("act")
					held=true
		frames+=1
		r.tick(dt,axis)
		if kind=="tea":
			_check(r.distance>=travel and r.progress<=1. and absf(r.tilt)<=.465 and absf(r.rock)<.08,"Устойчивое движение по уклону")
			travel=r.distance
		if kind=="rematch":
			_check(r.x[1]>r.x[0]+.681,"Тела за границей подушек")
		if r.state!="play":
			break
	_check(r.state=="won",kind+" / "+str(hz)+" Гц "+str(r.report()))
	_check(r.stars>0 and r.score<=1000 and r.tender==r.Ticket.amount(kind,r.stars),"Сумма по оценке")
	if kind=="concert":
		_check(r.hits==16 and r.due==16 and r.next_partner==16,"Все 16 пар")
	if kind=="rematch":
		_check(int(r.points[0])==2,"До двух очков")
	for event in r.events:
		tags[event.code]=true
	var bounds:Array=times.get(kind,[INF,.0])
	times[kind]=[minf(r.time,bounds[0]),maxf(r.time,bounds[1])]
	var scores:Array=score_range.get(kind,[1000,0])
	score_range[kind]=[mini(r.score,scores[0]),maxi(r.score,scores[1])]
	r.tick(.2)
	r.tick(.2)
	r.command("act")
	r.command("act")
	_check(r.events.count({"code":"finish"})==1,"Единственное подтверждение")


func _mistakes(kind:String)->void:
	var r:=Round.new({"id":"lida","serial":12,"kind":kind},false,false)
	r.command("act")
	for i in 1230:
		r.tick(.025,-1. if kind=="rematch" else 1.)
		if r.state!="play":
			break
	_check(r.state=="lost" and r.tender==0,"Промах без награды "+kind)
	r.tick(.2)
	r.tick(.2)
	r.command("act")
	_check(r.state=="ready" and r.points==[0,0] and r.spills==0 and r.misses==0,"Шанс повторить "+kind)
	r.command("easy")
	r.command("act")
	_check(r.assist and r.tries==2,"Новая попытка")
	if kind=="concert":
		for i in 92:
			r.tick(.139)
		_check(r.due==0 and absf(r.clock-r.scheduled(0))<.01,"Режим ожидания ноты")
	r.command("exit")
	_check(r.paused and r.choice==1,"Уход с подтверждением")
	r.command("act")
	_check(r.finished and r.result().state=="left","Выход без расчёта")


func _initialize()->void:
	for kind:String in ["tea","concert","rematch"]:
		_mistakes(kind)
		for n in 9:
			for hz:float in [12.,17.,24.,30.,48.,60.,90.,100.,144.]:
				for easy in [false,true]:
					_example(kind,n,hz,easy)
	_check(tags.has_all(["step","hint1","hint2","hint3","note1","note2","note3","coin","swish","puff","solve"]),"Озвучка действий")
	print("Площадь, физика. Раундов ",rounds,", кадров ",frames,", проверок ",checks,", время ",times,", счёт ",score_range,", ошибок ",errors)
	quit(1 if errors else 0)
