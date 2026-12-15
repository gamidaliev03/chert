extends RefCounted

# Start and finish are real places in the town, the clock follows physics ticks.
# A missed gate costs time but never forces the player to turn back.
const OFFERS := [
	["Летучая сдача","Садовая, 12  →  Подстанция","Водитель дал сдачу купюрами. Сквозняк — мелочью. Подними жетоны раньше Толи.",false,208.6,147.5,"oooJoo",12.5,350],
	["Осторожно, торт","Подстанция  →  Рынок","Не дай крему осесть. Перепрыгни ящики и проскользни под лентой.",false,147.5,65.0,"oJooLoJo",16.6,600],
	["Рано закрыл","Рынок  →  Дом","Ключи, кошелёк, салат. Быстро домой, пока мама не захлопнула дверь.",false,65.0,208.6,"oLJooJoLoJooL",26.8,900],
	["Курьерский рекорд","Дом  →  Автостанция","У Лёхи неделя на отчёт. У тебя полминуты на весь город. Не урони серию.",false,208.6,27.2,"oJLJoLoJoLJoJLoJL",32.4,1400],
	["Сдачи не надо","Автостанция  →  Дом","По дороге забери пакеты. В жёлтых воротах притормози до 32 км/ч. Время на финише решает.",true,27.2,208.6,"ooBooBo",21.2,850],
	["Рейс без билета","Дом  →  Автостанция","Извилистый утренний рейс. Зелёные ворота проходи ходом. Жёлтые — до 32 км/ч.",true,208.6,27.2,"oBooBoBo",21.5,1350],
	["Первая доска","Парк «Без сдачи» · красная","Жми W и Shift. На красном трамплине зажми пробел у последней стрелки. Достань жетон над лентой и приземлись до финиша.",false,204.5,168.5,"oHo",6.6,450],
	["Колёса на месте","Парк «Без сдачи» · жёлтая","Набери ход на W и Shift. У края трамплина зажми пробел, затем нажми C. Успей провернуть деку и встать на неё до зелёной арки.",false,204.5,168.5,"oHK",6.2,750],
	["За двоих","Парк «Без сдачи» · зелёная","Два трамплина, два оборота подряд. Прыгай на подъёме и сразу нажимай C. Серьёзно, говоришь, первый раз?",false,204.5,168.5,"HKHK",5.95,1100],
]
const MEDALS := ["Без медали","Бронза","Серебро","Золото"]
const HINT := {"o":"Жетон","J":"Прыжок · Пробел","L":"Подкат · C","B":"Тормози · до 32 км/ч","H":"Трамплин · Пробел","K":"Оборот · C в прыжке","F":"Финиш","S":"Старт"}
var points: Array[Vector3] = []
var types: Array[String] = []
var id := -1
var direction := -1
var motor := false
var wheel := false
var spins := 0
var index := 0
var time := 0.0
var penalty := 0.0
var chain := 0
var longest := 0
var hits := 0
var misses := 0
var best := 0.0
var start: Vector3
var gold := 0.0
var done := false
var last_gap := INF
var combo := 0.0


func _init(track:int) -> void:
	id=clampi(track,0,OFFERS.size()-1)
	var item:Array=OFFERS[id]
	motor=item[3]
	wheel=id>=6
	gold=item[7]
	var z0:float=item[4]
	var z1:float=item[5]
	direction=1 if z1>z0 else -1
	var x:float=(7.12 if direction==1 else 11.05) if motor else 2.42
	if wheel:
		x=52.+(id-6)*8.
	start=Vector3(x,.03,z0)
	var chart:=str(item[6])+"F"
	for i in chart.length():
		var z:=lerpf(z0,z1,float(i+1)/chart.length())
		if wheel:
			var locations:Array=[[197.0,185.92,176.1,168.50],[197.,185.44,177.80,168.50],[192.,184.7,177.78,168.90,167.12]][id-6]
			z=locations[i]
		var dx:=0.0
		if i<chart.length()-1:
			if motor:
				dx=sin(i*1.67)*(.87 if id==4 else 1.54)
			elif id==2 or id==3:
				dx=sin(i*1.2)*.60
		if id==3 and z<48.0:
			dx= -1.55 # bend left of the bus shelter and its bench
		points.append(Vector3(x+dx,.015,z))
		types.append(chart[i])


func elapsed() -> float:
	return time+penalty


func medal() -> int:
	if not done:
		return 0
	return 3 if elapsed()<=gold and misses==0 else (2 if elapsed()<=gold*1.28 and misses<=2 else 1)


func step(dt:float, here:Vector3, height:float, low:bool, speed_kmh:float) -> int:
	if done:
		return 0
	time+=dt
	combo=move_toward(combo,0,dt*.34)
	var gate:=points[index]
	var kind:=types[index]
	var gap:float=(gate.z-here.z)*direction
	var radius:=1.97 if motor else 1.29
	var dx:=absf(here.x-gate.x)
	last_gap=gap
	if gap>0.0 and not (kind=="F" and gap<.4):
		return 0
	var hit:=dx<=radius
	if kind=="J":
		hit=hit and height>.34
	elif kind=="L":
		hit=hit and low
	elif kind=="H":
		hit=hit and height>(1.1 if id==6 else 1.43)
	elif kind=="K":
		hit=hit and spins>0
		spins=0
	elif kind=="B":
		hit=hit and speed_kmh<=32.5
	if kind=="F" and (not hit or absf(gap)>1.45):
		# A missed finish can be crossed from either side without restarting.
		return 0
	if hit:
		chain+=1
		hits+=1
		longest=maxi(longest,chain)
		combo=minf(1.0,combo+.78)
	else:
		misses+=1
		penalty+=2.5 if motor else 2.0
		chain=0
		combo=0
	index+=1
	if index>=points.size():
		done=true
	return 1 if hit else -1


func record(state:Dictionary,ledger) -> Dictionary:
	var rows:Dictionary=state.get_or_add("street_records",{})
	var prior:Dictionary=rows.get(str(id),{})
	var level:=medal()
	if level==0:
		return {}
	var payout:=0
	var offer:Array=OFFERS[id]
	var current:=int(prior.get("medal",0))
	var steps:=[[0,0],[1,2],[3,4],[1,1]]
	var prize:int=offer[8]
	var paid:=int(prior.get("paid",0))
	var top:=maxi(level,current)
	var amount:=int(prize*float(steps[top][0])/maxi(1,int(steps[top][1])))
	if amount>paid and ledger.transfer("jobs","hero",amount-paid,"brod_race"):
		payout=amount-paid
	best=minf(elapsed(),float(prior.get("best",INF)))
	rows[str(id)]={"best":best,"medal":top,"chain":maxi(longest,int(prior.get("chain",0))),"paid":paid+payout,"runs":int(prior.get("runs",0))+1}
	var extra:int=ledger.tip(payout,"brod_race") if payout>0 else 0
	return {"tip":extra,"medal":level,"best":best,"payout":payout+extra,"pb":elapsed()<float(prior.get("best",INF))}

