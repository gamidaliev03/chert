extends RefCounted

## Shifts are checked at arrival, including overnight and seasonal shifts.
## A change of plans never buys a ticket or erases the selected story.
const MARKS:=["leisure_brod_polnoch","kunis_night_mednyy_krug","kunis_night_seryy_barkhat","leisure_brod_ekran","leisure_brod_siren"]
const LABELS:=["Полночь  ·  танцы и бар","Медный круг  ·  казино","Серый бархат  ·  кабаре","Экран над гаражами  ·  кино","Сиреневый пар  ·  баня"]
const PAGE:=6
const DAY:=1440
var game
var _entries:=[]
var _page:=-1


func _init(host) -> void:
	game=host


func saturday() -> bool:
	# A fresh, separate Saturday slot. Reuse the introductory transaction
	# and actual debt ledger so the week can still be played from here.
	var f=game.friday
	if f==null or not f.active or f.region!=null or f.campaign.progress.intro!="active" or not f.room.is_empty() or not f.campaign.progress.employed:
		return false
	f.started=true
	f.absolute_minute=535.
	f._step_clock()
	f._quit("fuel")
	f._set_mother("help",false)
	f.intro_shown=true
	f.absolute_minute=float(f.campaign.FIRST_DEADLINE)
	f._step_clock()
	if f.campaign.progress.intro!="passed":
		f.intro_shown=false
		return false
	for action:String in ["brush","clothes","shower"]:
		f.hygiene.apply(action)
	f.hygiene.hydrate()
	f._start_region()
	f.absolute_minute+=730.
	f.advance(0.)
	f.hygiene.hydrate()
	f._sync_world()
	var trips=game.trips
	trips.cabin=false
	trips.offer={"club":trips.LOCAL.club}
	game.panel="city_link"
	trips.go("club",0)
	game.resume_notice="Суббота. Толе должен 700 ₽. За дверью Оля. "+("Афиша на карте остановок." if game.hud.touch else "H → N  ·  афиша.")
	return true


func _valid() -> bool:
	return game.mode=="modal" and game.panel in ["city_link","afisha"] and game.trips.reason().is_empty()


func _clock(m:int) -> String:
	return "%02d:%02d"%[floori(float(posmod(m,DAY))/60.),posmod(m,60)]


func _towns() -> bool:
	return game.friday.region!=null and game.friday.campaign.progress.intro!="active"


func _quote(id:String) -> Dictionary:
	var now:=int(game.friday.absolute_minute)
	if id==MARKS[0]:
		return {"id":id,"name":"Полночь","wait":0,"travel":0,"when":now,"title":"Оля · Солнечный Брод",
			"doors":"Оля на месте","due":"браслет на руке" if game.nights.paid() else "300 ₽","held":false}
	var v=game.friday.region.venues
	var rec:Dictionary=v.records[id]
	var at:Vector3=v.address(id)
	if not at.is_finite():
		return {}
	var minutes:int=game.trips.travel_minutes(at,false)
	var arrival:=now+minutes
	var hours:Dictionary=v.schedule.description(id,arrival)
	var ticket:bool=not v._without_ticket(id)
	var until:=arrival
	if not ticket and (not hours.open or not v.schedule.is_open(id,arrival+3)):
		until=arrival+posmod(int(rec.schedule.opens_minute)-arrival,DAY)
		for day in 42:
			if v.schedule.is_open(id,until):
				break
			until+=DAY
	var due:="билет на руках" if ticket else "%d ₽"%int(v.schedule.quote(id,"entry",until).price)
	var hold:bool=not ticket and (v.barred(id) or not v.schedule.ledger.credit.unpaid(id).is_empty())
	if hold:
		due="не пускают" if v.barred(id) else "есть долг"
	var activity:String=game.nights.KINDS[rec.kind][0]
	var town:String=game.friday.population.records[rec.settlement_id].name
	return {"id":id,"name":str(rec.name),"wait":until-arrival,"travel":minutes,"when":until,
		"doors":str(hours.hours),"due":due,"held":hold,"title":town+"  ·  "+activity}


func _suffix(row:Dictionary) -> String:
	if row.held or row.wait==0:
		return str(row.due)
	if row.wait>=DAY:
		return "закрыто"
	return "с "+_clock(row.when)


func open() -> void:
	if not _valid():
		return
	_page=-1
	_entries.clear()
	var rows:=[]
	for i in (MARKS.size() if _towns() else 1):
		var row:=_quote(MARKS[i])
		if row:
			rows.append([LABELS[i]+"  ·  "+_suffix(row),_select.bind(row.id)])
	var body:="Санёк довезёт до двери. Билет бери на месте."
	if _towns():
		rows.append(["Ещё адреса  ·  по времени открытия",listings.bind(0)])
	else:
		body="Оля уже в клубе. У двери нажми E, подойди к сцене и выбери зал.\nПосле пролога откроются вечерние рейсы в другие города."
	rows.append(["К остановкам",game.trips.menu.bind(0)])
	game._open("afisha","АФИША   /   "+_clock(int(game.friday.absolute_minute)),"Куда сегодня?",body,rows)


func listings(page:int) -> void:
	if not _valid() or not _towns():
		return
	if _entries.is_empty():
		var v=game.friday.region.venues
		for id:String in v.records:
			if game.nights.KINDS.has(v.records[id].kind):
				var row:=_quote(id)
				if row:
					_entries.append(row)
		_entries.sort_custom(_earlier)
	var pages:=maxi(1,ceili(float(_entries.size())/PAGE))
	_page=posmod(page,pages)
	var rows:=[]
	for i in range(_page*PAGE,mini(_page*PAGE+PAGE,_entries.size())):
		var row:Dictionary=_entries[i]
		rows.append([row.name+"  ·  "+_suffix(row),_select.bind(row.id)])
	rows.append(["Дальше  ·  %d/%d"%[_page+1,pages],listings.bind(_page+1)])
	rows.append(["К главной афише",open])
	game._open("afisha","АФИША   /   "+_clock(int(game.friday.absolute_minute)),"Все залы  ·  %d"%_entries.size(),
		"Сначала открытые места. Учитываю, сколько ехать.",rows)


func _earlier(a:Dictionary,b:Dictionary) -> bool:
	if a.held!=b.held:
		return bool(b.held)
	return int(a.when)<int(b.when) if a.when!=b.when else str(a.name)<str(b.name)


func _select(id:String) -> void:
	if not _valid() or (id!=MARKS[0] and not _towns()):
		return
	var row:=_quote(id)
	if row.is_empty():
		return
	if id==MARKS[0]:
		_ride(id,0)
		return
	var rows:=[]
	var body:="%s   ·   %s\nВ пути %d мин. За вход платишь у двери."%[row.doors,row.due,row.travel]
	if row.wait>0 and row.wait<=720 and not row.held:
		body+="\nМожно дождаться открытия. Сроки по делам и долгам идут."
		rows.append(["Приехать к открытию  ·  "+_clock(row.when)+"  (+%d мин)"%(row.travel+row.wait),_ride.bind(id,row.travel+row.wait)])
	rows.append(["Ехать сейчас"+("  ·  будет закрыто" if row.wait>0 else ""),_ride.bind(id,row.travel)])
	if _page>=0:
		rows.append(["Все залы",listings.bind(_page)])
	rows.append(["К афише",open])
	game._open("afisha",str(row.title).to_upper(),str(row.name),body,rows)


func _ride(id:String,minutes:int) -> void:
	if not _valid() or game.panel!="afisha":
		return
	var t=game.trips
	t.cabin=false
	t.offer.clear()
	var key:=id
	if id==MARKS[0]:
		t.offer.club=t.LOCAL.club
		key="club"
	else:
		if not _towns():
			return
		var v=game.friday.region.venues
		var lot:Dictionary=v.anchors.entry(id)
		if lot.is_empty():
			return
		t.offer[id]=[str(v.records[id].name),lot.point,float(lot.yaw)]
	game.panel="city_link"
	t.go(key,minutes)

