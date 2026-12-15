extends RefCounted
## The caller owns the world ledger. During play only confirmed transfers
## affect either side. The end-of-visit receipt is informational if on_money
## was supplied. No session data or Callable is written into the save.
const Population:=preload("res://sim/population.gd")
const HOST_ROLES:=["lida","mikhail","rita","olya","sanya","timur","lekha","valentina","driver_kostya","boss","petrovich","retired","zhenya","foreman","neighbour"]
const HOST_TINT:=[Color("#276e7b"),Color("#b72e4d"),Color("#215d58"),Color("#70439e"),Color("#415dab"),Color("#993e52")]
const Company:=preload("company.gd")
var company:Company
const Listings := preload("listings.gd")
var place:String
var venue:String
var kind:String
var title:String
var host:String
var companion:String
var rooms:Array
var first:String
var highest:int
var visits:int
var balance:int
var bank:int
var spent:=0
var payout:=0
var minutes:=0
var rounds:=0
var best:=0
var last:Dictionary={}
var history:Array[Dictionary]=[]
var performance:Dictionary={}
var rng:=RandomNumberGenerator.new()
var pending:Array[Dictionary]=[]
var memory:Dictionary={}
var _transfer:=Callable()
var _writing:=false
var intoxication:=.0
const Consequences:=preload("aftermath.gd")
var disturbance:=Consequences.blank()
var witnesses:Array[String]=[]
var host_id:=""
var host_model:=""
var host_tone:=Color.WHITE
var host_age:=0
var host_key:=""
var bar:={"played":false,"wobble":.0,"trouble":0,"rally":0,"home":false,"witnesses":[]}


func _init(options:Dictionary) -> void:
	company=Company.new(options)
	witnesses=Consequences.witnesses(options)
	host_id=str(options.get("host_id",""))
	intoxication=clampf(float(options.get("intoxication",.0)),.0,1.)
	bar.wobble=intoxication
	kind=str(options.get("kind","club"))
	place=str(options.get("place",""))
	venue=str(options.get("venue",""))
	title=str(options.get("title",""))
	first=Listings.first(kind,venue,title)
	title=Listings.billboard(title,first)
	rooms=Listings.neighbours(first,kind,venue)
	host=Listings.guest(str(options.get("host","")))
	if host=="":
		host=Listings.POSTERS[first][1]
	_choose_host(options)
	companion=company.main
	highest=clampi(int(options.get("highest",0)),0,100)
	visits=maxi(0,int(options.get("visits",0)))
	balance=maxi(0,int(options.get("balance",0)))
	bank=maxi(0,int(options.get("bank",999999999)))
	if options.get("on_money") is Callable:
		_transfer=options.on_money
	if options.has("seed"):
		rng.seed=int(options.seed)
	else:
		rng.randomize()


func flavour() -> int:
	return Listings.flavour(venue if not venue.is_empty() else place)


func _choose_host(options:Dictionary) -> void:
	host_model=str(options.get("host_model",""))
	host_key="venue/"+(host_id if host_id!="" else venue+"/"+host)
	host_tone=HOST_TINT[posmod(host_key.hash(),HOST_TINT.size())]
	host_age=clampi(int(options.get("host_age",31+posmod((host_key+"/age").hash(),21))),21,90)
	if host_model in HOST_ROLES:
		return
	var role:=str(options.get("host_role",""))
	var lady:=host in Population.FEMALE or role.ends_with("а")
	if role=="":
		lady=page_guest(host,lady)
	host_model="lida" if lady else "mikhail"


static func page_guest(name:String,known:bool) -> bool:
	return known or name in ["Тамара","Алла","Майя","Ника","Ася","Надя","Оля","Валя","Маргарита","Лида"]


func pay(delta:int,activity:String) -> bool:
	if _writing or balance+delta<0 or bank-delta<0 or activity not in Listings.TABLES:
		return false
	if delta==0:
		return true
	if _transfer.is_valid():
		_writing=true
		var ok:bool=_transfer.call(delta,activity)==true
		_writing=false
		if not ok:
			return false
	elif not _transfer.is_null():
		return false
	balance+=delta
	bank-=delta
	payout+=maxi(0,delta)
	spent+=maxi(0,-delta)
	return true


func cue(key:String,pitch:=1.,gain:=1.) -> void:
	pending.append({"type":"cue","key":key,"pitch":pitch,"gain":gain})


func music(key:String,bpm:int,reset:=false) -> void:
	pending.append({"type":"music","key":key,"bpm":bpm,"reset":reset})


func emit(key:String,value:String="") -> void:
	pending.append({"type":key,"key":value})


func record(activity:String,outcome:String,score:int,event:String,line:String,duration:int,extra:Dictionary={}) -> void:
	rounds+=1
	minutes+=duration
	score=clampi(score,0,100)
	best=maxi(best,score)
	last={"activity":activity,"outcome":outcome,"score":score,"event":event,"line":line,
		"minutes":duration,"details":extra.duplicate(true)}
	if event=="song":
		performance=extra.duplicate(true)
	company.after(activity,outcome,extra)
	history.append(last)
	if history.size()>12:
		history.pop_front()


func receipt(activity:String) -> Dictionary:
	var delta:=payout-spent
	var outcome:=str(last.get("outcome","left"))
	if last.get("activity","") in Listings.TABLES and spent>0 and not disturbance.started:
		outcome="won" if delta>0 else "lost" if delta<0 else "draw"
	var result:={"place":place,"venue":venue,"kind":kind,"title":title,"host":host,
		"activity":str(last.get("activity",activity)),"state":outcome,"outcome":outcome,
		"won":outcome=="won","score":best,"last_score":int(last.get("score",0)),
		"rounds":rounds,"money":delta,"spent":spent,"payout":payout,"balance":balance,
		"minutes":minutes,"event":str(last.get("event","visit")),"line":str(last.get("line","")),
		"performance":performance.duplicate(true),"events":history.duplicate(true),"active":false}
	result.disturbance=disturbance.duplicate(true)
	result.bar=bar.duplicate(true)
	if result.bar.played:
		result.bar.home=true
		if disturbance.started:
			result.bar.trouble=maxi(result.bar.trouble,2 if disturbance.peaceful else 3)
		result.bar.witnesses=witnesses.duplicate()
	result.merge(company.receipt())
	return result

