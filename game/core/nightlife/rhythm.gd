extends "turn.gd"
const Karaoke:=preload("res://sim/karaoke_book.gd")
const LANES:=["left","down","up","right"]
const SIGNS:=["Влево","Вниз","Вверх","Вправо"]
const HOOKS:={
	"kunis_night_mol":"Три стука — и твой куплет",
	"kunis_night_smena":"Передай микрофон напарнику",
	"kunis_night_siniy_prichal":"Синий огонь даёт вступление",
	"kunis_night_sedmoy_takt":"В середине слушай барабан",
	"kunis_night_gruzovoy":"Не спеши под грохот ящиков",
	"kunis_night_lenta":"Переверни кассету на припеве",
	"kunis_night_golos":"Отзовись соседу с балкона",
	"kunis_night_kamni":"Удержи длинную ноту",
	"kunis_night_na_vynos":"Запиши припев на открытку",
	"kunis_night_kvartet":"Три голоса помогут с припевом",
	"kunis_night_estrada":"Запасная колонка на восьмой доле",
	"kunis_night_posledniy":"Поделись последним куплетом",
	"leisure_brod_shalman":"Таксист подхватит вторую строку",
	"leisure_olkhovka_pesnya":"Вступай с басом гаражного хора",
	"leisure_brod_polnoch":"Один медленный танец до полуночи",
	"leisure_brod_elochka":"Смени шаг вместе с музыкой",
	"leisure_bereg_shag":"Поворот — и смена партнёра",
	"leisure_yar_sapog":"Повтори притоп за ведущей парой",
	"leisure_kamyshi_trska":"Дробь на настиле причала",
	"leisure_bereg_vecher":"Вечер у маленькой сцены"
}
const SONGS:=[
	["Последнее маршрутное",96,"Во дворе звенят ключи / На углу горит окно. / Ты, маршрутка, не спеши. / Нам с тобой по пути давно."],
	["Август в кармане",104,"Пахнет августом и сливой, / и дрожит у ног причал. / Ты сказала, я красивый. / Я от радости молчал."],
	["Море у калитки",88,"Снова вишни мимо рта, / снова чай в большой пиале. / Море плещет у плетня, / а мы лодку не забрали."],
	["За гаражами",112,"Жарко даже в гараже, / два аккорда на душе. / Где-то клинит колесо. / Запевай, пока светло!"]
]
const PATTERN:=[
	[0,1,2,3,2,1,0,3,1,1,2,3,0],
	[3,0,1,2,1,0,1,3,0,2,2,1,0],
	[1,3,2,1,0,1,3,2,1,0,3,1,0]
]
const STEPS:=[0.,1.,2.,3.,4.,5.,6.,7.5,8.,10.,11.,12.,14.]
const DANCES:=["Лёд тронулся","Южный свинг","Жара до утра"]
const TRICKS:=["Шляпа по кругу","Трость маэстро","Зонт на бис"]
const TONES:=[0,3,7,10]
const TRAIL:=4.
var chart:Array[Dictionary]=[]
var lines:=PackedStringArray()
var banner:=""
var lyric:=""
var part:=0
var playing:=-4.
var ending:=16.
var next:=0
var note_good:=0
var helped:=0
var missed_notes:=0
var mistakes:=0
var total:=0
var tricks:=0
var partner:=false
var held_lane:=-1
var held_key:=""
var hold_end:=.0
var tap_times:=[-.5,-.5,-.5,-.5]
var partner_lane:=-1
var last_lane:=-1
var beat_at:=-3.
var friend_at:=-4.
var trick_at:=-8.
var turn_at:=-8.
var sound_mix:=1.
var last_bad:=false
var hidden:=false
var exchanging:=false
var pressable:=true
var ending_choice:=""
var _block:=-9.
var _beat:=-5
var _last_line:=-1
var _held_note:=-1
var _mirror:=false
var _offset:=0
var _rejoin:=.0


func preview() -> void:
	chart.clear()
	lines.clear()
	partner=book.company.following or book.venue in ["kunis_night_smena","kunis_night_golos","kunis_night_kvartet","kunis_night_posledniy","leisure_brod_shalman","leisure_olkhovka_pesnya"]
	if id=="karaoke":
		_vocal()
	else:
		_stage()
	banner=HOOKS.get(book.venue,"")
	if variant!=0 or banner=="":
		banner="Шагай в такт" if id=="club" else "Лови реквизит в такт" if id=="cabaret" else "Вступай, когда нота в кольце"
	instruction=banner
	badge="%d уд/мин"%bpm
	book.music(theme,bpm)
	_count()


func _vocal() -> void:
	var canonical:Dictionary=Karaoke.SONGS.get(book.venue,{})
	var local:=variant==0 and not canonical.is_empty()
	var keys:Array=PATTERN[variant]
	var steps:Array=STEPS
	var pitch:Array=[57,60,64,67]
	var words:=""
	if local:
		heading=canonical.title
		bpm=canonical.bpm
		words=canonical.line
		keys=canonical["keys"]
		steps=canonical.steps
		pitch=canonical.pitches
	else:
		var slot:=posmod(variant+book.flavour(),SONGS.size())
		var song:Array=SONGS[slot]
		heading=song[0]
		bpm=song[1]
		words=song[2]
		if book.venue=="leisure_olkhovka_pesnya" and variant==0:
			heading=SONGS[3][0]
			words=SONGS[3][2]
			pitch=[48,52,55,60]
	theme="soul"
	lines=words.split(" / ")
	ending=maxf(16.,float(steps[-1])+1.67)
	partner=partner or variant==1
	_offset=_backing_offset(pitch,keys,steps)
	for i in steps.size():
		var t:=float(steps[i])
		var lane:=int(keys[i])
		var friend:=partner and (i%5==3 or (book.company.assistance and i%6==2))
		if variant==0:
			match book.venue:
				"kunis_night_kvartet": friend=i%4 in [1,2]
				"kunis_night_posledniy": friend=i>=steps.size()-3 and ending_choice=="friend"
				"kunis_night_golos","leisure_brod_shalman":friend=t>=4. and t<7.
		var length:=.0
		var space:=float(steps[i+1])-t if i+1<steps.size() else ending-t
		if not friend and not (variant==2 and i in [1,6,9]) and space>=1.48 and (book.venue=="kunis_night_kamni" or variant==2 or i==steps.size()-1):
			length=minf(1.21,space-.44)
		_add(t,lane,pitch[lane],friend,length)
		if variant==2 and i in [1,6,9]:
			_add(t+.5,3-lane,pitch[3-lane],false,.0)


# The four-count intro leaves Fmaj7, C, G, Am and Dm under the singer.
# Pick one transposition for the whole phrase. No note changes independently.
func _backing_offset(pitches:Array,keys:Array,steps:Array) -> int:
	var best:=0
	var cost:=INF
	var harmonies:=[[5,9,0,4],[0,4,7,11],[7,11,2,9],[9,0,4,7],[2,5,9,0],[5,9,0,4]]
	for amount in range(-12,13):
		var trial:=.0
		for i in steps.size():
			var n:=int(pitches[keys[i]])+amount
			var pitch:=posmod(n,12)
			var chord:Array=harmonies[clampi(floori(float(steps[i])/4.),0,5)]
			var stress:=1.74 if is_zero_approx(fposmod(float(steps[i]),4.)) else 1.
			trial+=.018*absf(n-61.)
			if n<53 or n>72:
				trial+=3.
			if pitch not in [0,2,4,5,7,9,11]:
				trial+=3.13*stress
			elif pitch not in chord:
				trial+=.818*stress
		if trial<cost:
			cost=trial
			best=amount
	return best


func _add(t:float,lane:int,pitch:int,friend:bool,length:float) -> void:
	chart.append({"t":t,"lane":lane,"pitch":pitch,"friend":friend,"length":length,"result":0})


func _stage() -> void:
	var offset:=book.flavour()
	heading=DANCES[variant] if id=="club" else TRICKS[variant]
	bpm=([118,106,128] if id=="club" else [112,124,96])[variant]
	theme=(["disco","funk","disco"] if id=="club" else ["swing","swing","bossa"])[variant]
	if variant==0:
		match book.venue:
			"leisure_brod_polnoch":
				bpm=88
				theme="soul"
				heading="Последний медленный"
			"leisure_brod_elochka": heading="Ёлочка"
			"leisure_yar_sapog":
				theme="supper"
				heading="Гармошка"
			"leisure_kamyshi_trska": heading="Два причала"
			"leisure_bereg_shag":
				theme="swing"
				heading="Три шага"
			"kunis_night_seryy_barkhat":
				heading="Дорога под фонарями"
				bpm=106
			"leisure_bereg_vecher":
				heading="Позднее окно"
				bpm=92
	ending=24. if variant==2 else 20.
	for j in int(ending)-1:
		if j%8==7 and variant==0:
			continue
		var lane:int=PATTERN[variant][posmod(j+offset,13)]
		if j>=8 and book.venue=="leisure_brod_elochka":
			lane=3-lane
		var friend:=book.venue=="leisure_yar_sapog" and j%4==1
		var hold:=.91 if (j%8==6 and variant==0 and id=="club") else .0
		_add(float(j),lane,57+TONES[lane],friend,hold)
		if variant==2 and j%4==1:
			_add(j+.5,3-lane,57+TONES[3-lane],false,.0)


func _count() -> void:
	total=0
	for cue:Dictionary in chart:
		if not cue.friend:
			total+=1


func begin() -> void:
	playing=-TRAIL
	_beat=-5
	last_bad=false
	note_good=0
	mistakes=0
	missed_notes=0
	next=0
	helped=0
	tricks=0
	last_lane=-1
	partner_lane=-1
	beat_at=-8.
	friend_at=-8.
	turn_at=-8.
	trick_at=-8.
	held_lane=-1
	_held_note=-1
	_rejoin=.0
	held_key=""
	lyric=""
	_last_line=-1
	hidden=false
	_block=-.6
	_mirror=bool(book.memory.get("mirror",false))
	for cue:Dictionary in chart:
		cue.result=0
	if _mirror:
		for cue:Dictionary in chart:
			cue.lane=3-int(cue.lane)
	book.music(theme,bpm,true)
	badge="0 / %d"%total
	instruction="Жми стрелки в кольце"


func _sing(cue:Dictionary,guest:bool) -> void:
	var pitch:=int(cue.pitch)
	var voice:="vox" if id=="karaoke" else "arp" if id=="club" else "brass"
	if id=="karaoke":
		if guest:
			voice="choir"
		elif float(cue.length)>.0:
			voice="hum"
		elif floori(float(cue.t))%3==1:
			voice="la"
		pitch+=_offset
		while pitch<49:
			pitch+=12
		while pitch>74:
			pitch-=12
	var shift:=float(bpm)/float({"disco":118,"funk":104,"swing":112,"soul":96,"supper":108,"bossa":90}[theme])
	book.cue(voice,pow(2.,(pitch-60.)/12.)*shift,.573 if guest else .91)


func _strike(index:int,key:String) -> void:
	var cue:Dictionary=chart[index]
	var lane:int=cue.lane
	var clean:=absf(float(cue.t)-playing)<.085*bpm/60.
	cue.result=2 if clean else 1
	if key=="accept":
		helped+=1
	last_lane=lane
	last_bad=false
	beat_at=playing
	_sing(cue,false)
	if float(cue.length)>.0:
		held_lane=lane
		held_key=key
		hold_end=float(cue.t)+float(cue.length)
		_held_note=index
		say("Держи",false,.88)
		return
	_hit(clean)


func _hit(clean:bool) -> void:
	get_point(clean)
	note_good+=1
	if streak>0 and streak%4==0:
		tricks+=1
		trick_at=playing
		book.cue("clap",1.,.667)
		book.emit("trick")
		say("Серия × %d"%streak,false,.587)
	else:
		say("В точку" if clean else "В такт",false,.326)
	badge="%d / %d"%[note_good,total]


func _miss(cue:Dictionary) -> void:
	cue.result=-1
	missed_notes+=1
	last_bad=true
	streak=0
	say("Чуть мимо",true,.366)


func action(key:String) -> void:
	var lane:=LANES.find(key)
	if key!="accept" and lane<0:
		return
	if lane>=0:
		tap_times[lane]=time
	if _held_note>=0:
		return
	var previous:=0
	while previous<chart.size() and (chart[previous].friend or int(chart[previous].result)!=0):
		previous+=1
	if previous>=chart.size():
		return
	var cue:Dictionary=chart[previous]
	var diff:=(playing-float(cue.t))*60./bpm
	if key=="accept":
		lane=cue.lane
		tap_times[lane]=time
	var same:=int(cue.lane)==lane
	if diff>=-.179 and diff<.198 and same:
		_strike(previous,key)
		return
	if playing<-.39*bpm/60.:
		return
	if time-_block>.129:
		_block=time
		streak=0
		mistakes+=1
		say("Рано" if same and diff<.0 else "Другая стрелка" if not same else "Поздно",true,.38)
		book.cue("rim",.85,.49)


func rejoin() -> void:
	if held_lane>=0:
		_rejoin=time+.246


func tick(_dt:float,_motion:Vector2,held:Dictionary) -> void:
	playing=time*bpm/60.-TRAIL
	progress=clampf((playing+TRAIL)/(ending+TRAIL),.0,1.)
	var beat:=floori(playing)
	hidden=book.venue=="kunis_night_sedmoy_takt" and playing>=6. and playing<9.
	exchanging=book.venue in ["kunis_night_smena","kunis_night_lenta","leisure_bereg_shag"] and playing>7.25 and playing<9.
	sound_mix=.245 if book.venue=="kunis_night_estrada" and playing>7.2 and playing<9.1 else 1.
	if _beat!=beat:
		_beat=beat
		_accent(beat)
	if _held_note>=0:
		var current:Dictionary=chart[_held_note]
		if playing>=hold_end-.125*bpm/60.:
			_hit(int(current.result)==2)
			_held_note=-1
			held_lane=-1
		elif held.has(held_key):
			_rejoin=.0
		elif _rejoin<=time:
			_miss(current)
			_held_note=-1
			held_lane=-1
	while next<chart.size():
		var cue:Dictionary=chart[next]
		if int(cue.result)!=0:
			next+=1
			continue
		if cue.friend and playing>=float(cue.t):
			cue.result=3
			partner_lane=cue.lane
			friend_at=playing
			_sing(cue,true)
			next+=1
			continue
		if playing-float(cue.t)>.198*bpm/60.:
			_miss(cue)
			next+=1
			continue
		break
	if playing>=ending:
		_complete()


func _accent(beat:int) -> void:
	if beat<0:
		if beat>=-3:
			book.cue("tap" if book.venue=="kunis_night_mol" else "rim",1.+.04*beat,.806)
		if beat==-4 and book.venue=="kunis_night_gruzovoy":
			book.cue("bump",.81,.82)
	if beat>=0 and id=="karaoke":
		var row:=clampi(floori(beat*lines.size()/ending),0,lines.size()-1)
		if row!=_last_line:
			_last_line=row
			lyric=lines[row].strip_edges()
	if hidden:
		book.cue("snare",1.,1.)
	if beat>=0 and posmod(beat,8)==7:
		turn_at=playing
	if beat==8 and book.venue=="kunis_night_lenta":
		book.cue("scratch",.77,.712)
	if beat==8 and book.venue=="kunis_night_estrada":
		book.cue("hiss",1.,.573)
	if beat>=0 and id=="cabaret" and beat%4==3:
		book.cue("swish",1.,.771)


func _complete() -> void:
	var raw:=roundi(100.*note_good/maxi(1,total))
	var points:=clampi(raw-mistakes*3-roundi(24.*helped/maxi(1,total)),0,100)
	var ok:=points>=64
	var event:="song" if id=="karaoke" else "show" if id=="cabaret" else "dance"
	var data:={"title":heading,"hit_count":note_good,"total":total,"accuracy":raw,"chain":chain,
		"perfect":perfect,"tricks":tricks,"guest":artist,"helped_friend":partner and ok,"helped":helped,"gift":ending_choice}
	var line:="«%s»  ·  %d/%d  ·  %d%%"%[heading,note_good,total,points]
	if ok and tricks>=2:
		line="Бис!  "+line
	book.memory.mirror=not _mirror
	if _mirror:
		for cue:Dictionary in chart:
			cue.lane=3-int(cue.lane)
	held_lane=-1
	_held_note=-1
	sound_mix=1.
	finish("won" if ok else "lost",points,event,line,7,data)


func extra(key:String) -> void:
	if key!="secondary":
		return
	if book.venue=="kunis_night_posledniy":
		ending_choice="" if ending_choice=="friend" else "friend"
		preview()
		say("Друг споёт финал" if ending_choice!="" else "Финал за тобой")
	elif book.venue=="kunis_night_na_vynos" and phase=="result":
		ending_choice="postcard"
		book.last.details.gift="postcard"
		book.last.line="Открытка «%s» осталась у стойки."%heading
		book.performance.gift="postcard"
		response=book.last.line
		book.cue("chime")


func actions() -> Array:
	if phase=="play":
		return []
	var verb:="Спеть" if id=="karaoke" else "Танцевать" if id=="club" else "На сцену"
	var list:=[button("left",""),button("accept",verb if phase=="ready" else "На бис",true),button("right","")]
	if book.venue=="kunis_night_posledniy":
		list.append(button("secondary","Отдать финал" if ending_choice=="" else "Спеть соло"))
	elif book.venue=="kunis_night_na_vynos" and phase=="result" and ending_choice=="":
		list.append(button("secondary","Оставить запись"))
	return list


func report() -> Dictionary:
	var data:=super.report()
	data.merge({"beat":playing,"bpm":bpm,"cue":next,"held":held_lane,"hits":note_good,
		"total":total,"tricks":tricks,"line":lyric,"perfect":perfect,"misses":missed_notes})
	if phase=="play" and next<chart.size():
		data.next_lane=LANES[chart[next].lane]
		data.seconds=(float(chart[next].t)-playing)*60./bpm
	return data

