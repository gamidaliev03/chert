extends RefCounted
const Plan:=preload("plan.gd")
const Rally:=preload("rally.gd")
const NOTES:=[.0,1.,2.,3., 4.5,5.,6.,7., 8.,9.,9.5,11., 12.,13.,14.,14.5,15.]
const PAIR_NAMES:=["Гранат","Волна","Цыплёнок","Сирень"]
const SECONDS:=.6185567 # 97 bpm
var kind:=""
var level:=0
var clock:=.0
var rating:=-1
var events:Array[String]=[]
var game:Rally
var liquid:=1.
var bowls:=0
var slosh:=Vector2.ZERO
var swing:=Vector2.ZERO
var _last_speed:=Vector2.ZERO
var splash:=.0
var place:=.0
var served:=.0
var socks:Array=[]
var picked:=[]
var paired:=[]
var index:=0
var wrong:=0
var allowance:=5
var peek:=.0
var flip:=.0
var hits:=0
var streak:=0
var longest:=0
var status:=""
var pulse:=.0
var miss:=.0
var stamp_x:=.0
var stamp_spot:=.0
var stamp_w:=.207
var ink:=[]
var press:=.0
var taps:=0
var note_id:=0
var limit:=.148
var beat:=.0
var _rest:=.0


func begin(task:String,difficulty:int,attempt:int,saved:Dictionary={}) -> void:
	kind=task
	level=difficulty
	match kind:
		"table","crown":
			game=Rally.new(level,kind=="crown",saved)
			rating=game.rating
		"pairs":
			var rng:=RandomNumberGenerator.new()
			rng.seed=7001+attempt*971
			socks=[0,1,2,3,0,1,2,3]
			for n in range(7,0,-1):
				var swap:=rng.randi_range(0,n)
				var old:Variant=socks[n]
				socks[n]=socks[swap]
				socks[swap]=old
			allowance=clampi(5-level*2,3,9)
			peek=clampf(3.05-.692*level,2.27,4.66)
			for value:Variant in saved.get("paired",[]):
				if value is int or value is float:
					var number:=int(value)
					if number in range(8) and not number in paired:
						paired.append(number)
			wrong=clampi(int(saved.get("wrong",0)),0,allowance)
			if paired.size()==8 or wrong==allowance:
				_score_pairs()
		"tray":
			bowls=clampi(int(saved.get("bowls",0)),0,3)
			liquid=clampf(float(saved.get("liquid",1.)),.0,1.)
			clock=clampf(float(saved.get("clock",.0)),.0,3600.)
			if bowls==3 or liquid<=.0:
				_score_tray()
		"beat":
			limit=.154-.024*level
			note_id=clampi(int(saved.get("note_id",0)),0,NOTES.size())
			hits=clampi(int(saved.get("hits",0)),0,note_id)
			longest=clampi(int(saved.get("longest",0)),0,hits)
			streak=clampi(int(saved.get("streak",0)),0,longest)
			if note_id==NOTES.size():
				_score_beat()
			else:
				clock=float(NOTES[note_id])*SECONDS
				beat=clock/SECONDS-4.
		"stamp":
			stamp_w=.223-.042*level
			allowance=5-level
			for mark:Variant in saved.get("ink",[]):
				if (mark is int or mark is float) and ink.size()<allowance:
					ink.append(clampf(float(mark),-1.,1.))
			hits=clampi(int(saved.get("hits",0)),0,mini(3,ink.size()))
			if hits==3 or ink.size()>=allowance:
				rating=hits
			_target()


func snapshot() -> Dictionary:
	match kind:
		"table","crown":
			return game.state()
		"tray":
			return {"bowls":bowls,"liquid":liquid,"clock":clock}
		"pairs":
			return {"paired":paired.duplicate(),"wrong":wrong}
		"beat":
			return {"note_id":note_id,"hits":hits,"longest":longest,"streak":streak}
		"stamp":
			return {"ink":ink.duplicate(),"hits":hits}
	return {}


func summary() -> String:
	match kind:
		"table","crown":
			return "Счёт %d – %d. Лучший розыгрыш — %d."%[game.won,game.lost,game.best]
		"tray":
			return "На столах %d из 3. Осталось %d%% супа."%[bowls,roundi(liquid*100.)]
		"pairs":
			return "Пар собрано %d из 4. Ошибок %d."%[paired.size()/2,wrong]
		"beat":
			return "В ритм %d из %d. Подряд %d."%[hits,NOTES.size(),longest]
		"stamp":
			return "Принято печатей %d из 3."%hits
	return ""


func tick(dt:float,axis:float=.0) -> void:
	if rating>=0:
		return
	clock+=dt
	pulse=maxf(.0,pulse-dt)
	miss=maxf(.0,miss-dt)
	_rest=maxf(.0,_rest-dt)
	match kind:
		"table","crown":
			game.step(dt,axis)
			if game.event!="":
				events.push_back(game.event)
				if game.event in ["point","drop"]:
					events.push_back("save")
			rating=game.rating
		"tray":
			splash=maxf(.0,splash-dt)
			served=maxf(.0,served-dt)
		"pairs":
			peek=maxf(.0,peek-dt)
			if flip>.0:
				flip=maxf(.0,flip-dt)
				if flip<=.0:
					picked.clear()
					if wrong>=allowance:
						_score_pairs()
		"beat":
			_rhythm()
		"stamp":
			press=maxf(.0,press-dt)
			if press<=.0:
				if hits>=3 or ink.size()>=allowance:
					rating=hits
				else:
					stamp_x=sin(clock*(2.32+.32*level)+.17*hits)


func _target() -> void:
	stamp_spot=[.38,-.54,.07][mini(hits,2)]


func _stamp() -> void:
	if press>.0:
		return
	press=.487
	ink.append(stamp_x)
	events.push_back("seal")
	if absf(stamp_x-stamp_spot)<=stamp_w:
		hits+=1
		_target()
		pulse=.47
		status="Принято"
	else:
		miss=.36
		status="Мимо поля"
	events.push_back("save")


func _rhythm() -> void:
	var last:=beat
	beat=clock/SECONDS-4.
	if floori(beat)>floori(last):
		events.push_back("tick" if beat<.0 else "brush")
	while note_id<NOTES.size() and (beat-float(NOTES[note_id]))*SECONDS>limit:
		note_id+=1
		streak=0
		miss=.22
		status="Мимо"
		if note_id%4==0:
			events.push_back("save")
	if note_id>=NOTES.size() and beat>NOTES[-1]+1.25:
		_score_beat()


func _tap() -> void:
	if _rest>.0 or note_id>=NOTES.size():
		return
	_rest=.165
	taps+=1
	events.push_back("spoon")
	var error:=absf(beat-float(NOTES[note_id]))*SECONDS
	if error<=limit:
		note_id+=1
		hits+=1
		streak+=1
		longest=maxi(streak,longest)
		status="Точно!" if error<.075 else "В ритм"
		pulse=.215
		if note_id%4==0:
			events.push_back("save")
	else:
		miss=.18
		_rest=.223
		streak=0
		status="Рано"


func _score_beat() -> void:
	rating=3 if hits>=15 else 2 if hits>=10 else 1 if hits>=6 else 0


func _score_pairs() -> void:
	rating=3 if paired.size()>=8 and wrong<=2 else 2 if paired.size()>=8 else 1 if paired.size()>=4 else 0


func point(i:int) -> void:
	if peek>.0 or flip>.0 or i in paired or i in picked or i<0 or i>7:
		return
	index=i
	picked.append(i)
	events.push_back("clip")
	if picked.size()==2:
		if socks[picked[0]]==socks[picked[1]]:
			paired.append_array(picked)
			picked.clear()
			pulse=.405
			events.push_back("pair")
			events.push_back("save")
			if paired.size()>=8:
				_score_pairs()
		else:
			wrong+=1
			flip=.79
			miss=.463
			events.push_back("rustle")
			events.push_back("save")


func choose(command:String) -> void:
	if rating>=0:
		return
	if kind in ["table","crown"] and command=="accept":
		game.tap()
		if game.event!="":
			events.push_back(game.event)
			game.event=""
	elif kind=="pairs":
		if command.begins_with("sock_"):
			point(int(command.trim_prefix("sock_")))
		elif command=="accept":
			point(index)
		elif command in ["up","down"]:
			index=(index+4)%8
		elif command in ["left","right","next"]:
			var d:=1 if command!="left" else -1
			index=posmod(index+d,8)
	elif command=="accept" and kind=="beat":
		_tap()
	elif command=="accept" and kind=="stamp":
		_stamp()


func _score_tray() -> void:
	rating=3 if bowls==3 and liquid>=.795 and clock<21. else 2 if bowls==3 else 1 if bowls>=2 else 0


func carry(dt:float,at:Vector2,speed:Vector2,steady:bool) -> void:
	if rating>=0 or bowls>=3 or dt<=.0:
		return
	# Inertial soup, a damped oscillator accelerated by the hands, not by
	# camera motion. Smooth starts, coasting and taking wider turns help.
	var dv:=speed-_last_speed
	_last_speed=speed
	var care:=.48 if steady else 1.+smoothstep(2.93,4.28,maxf(speed.length(),(speed-dv).length()))*.75
	swing-=(2.22+.23*level)*dv*care
	swing-=dt*(37.5*slosh+(6.36 if not steady else 9.7)*swing)
	slosh=(slosh+swing*dt).limit_length(1.63)
	var spill:=slosh.length()-(.715-.051*level)
	if spill>.0:
		liquid=maxf(.0,liquid-dt*spill*1.16)
		if splash<=.0:
			events.push_back("spill")
			splash=.375
	if at.distance_to(Plan.STOPS[bowls])<.928 and speed.length()<1.54:
		place+=dt
		if place>.287:
			bowls+=1
			served=.68
			place=.0
			events.push_back("dish")
			events.push_back("save")
	else:
		place=.0
	if liquid<=.0 or bowls==3:
		_score_tray()

