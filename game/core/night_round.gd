extends RefCounted

## A receipt follows the character out of the hall. The room doesn't own
## a second character, clock or wallet. Invitations are opt-in and expire.
const Account:=preload("res://sim/night_account.gd")
const Company:=preload("res://core/nightlife/company.gd")
const KINDS:={
	"nightclub":["Танцпол и бильярд","club"],"dance":["Пара на паркете","dance"],
	"adult_cabaret":["Номер с оркестром","cabaret"],"karaoke":["Спеть дуэтом","karaoke"],
	"listening":["Сводить пластинки","vinyl"],"casino":["Рулетка · автомат · покер","casino"],
	"billiards":["Удар от борта","billiards"],"cinema":["За кинопроектор","cinema"],
	"wine_stand":["Бокалы и ужин","wine"],"pour_house":["Спор у стойки","bar"],
	"tea":["Чай у окна","lounge"],"sauna":["Банный оркестр","sauna"]}
const CLUB:=Account.CLUB
var game
var bills:Account
const Tray:=preload("res://core/night_walk.gd")
var walk:Tray
var poster:RefCounted
var last:={}
var _location:={}
var _start_day:=0


func _init(owner) -> void:
	game=owner
	walk=Tray.new(owner)
	poster=preload("res://core/night_poster.gd").new(owner)


func reset() -> void:
	walk.clear()
	bills=null
	last={}
	_location={}


func _sync() -> bool:
	if game.infamy==null or not game.friday.active:
		return false
	if bills==null or not is_same(bills.rep,game.infamy):
		reset()
		bills=Account.new(game.infamy)
		# A closed tab cannot be replayed by restoring in the middle of a bet.
		bills.book.erase("open")
	return true


func report() -> Dictionary:
	if bills==null or not is_same(bills.rep,game.infamy):
		return {}
	var b:=bills.book
	return {"receipt":b.diary.front() if b.diary else {},"visits":b.turn,
		"company":b.company,"friends":b.friends,"way":b.way,"wrist":b.wrist,"last":last}


func stamp() -> void:
	if _sync():
		bills.stamp(_now())


func _now() -> int:
	return int(game.friday.absolute_minute)


func _club() -> Dictionary:
	return {"id":CLUB,"kind":"nightclub","title":"Полночь","place":"brod",
		"host":"Оля","staff":"olya","role":"Хозяйка клуба","age":32,"model":"olya"}


func paid() -> bool:
	return _sync() and (bills.badge(_now()) or game.friday.campaign.progress.services.has("club_opening"))


func _block(site:String) -> bool:
	var venues=game.friday.region.venues if game.friday.region!=null else null
	if venues!=null and game.friday.campaign.progress.intro!="active" and venues.barred(site):
		venues.panel(site)
		return true
	var row:Dictionary=bills.rep.ledger.credit.unpaid(site)
	if not row.is_empty():
		var due:=bills.debt(site)
		var rows:=[]
		if bills.rep.ledger.balance("hero")>=due:
			rows.append(["Закрыть счёт · %d ₽"%due,_pay.bind(str(row.id))])
		rows.append(["Уйти",game._close])
		game._open("night_owed","У СТОЙКИ","Мы тебя помним","Остался счёт на %d ₽. Пока не рассчитаешься, на танцпол не пущу."%due,rows)
		return true
	return false


func floor_menu() -> void:
	if not _sync() or game.friday.room!="club" or _block(CLUB):
		return
	var site:=_club()
	var wrist:=paid()
	var price:="" if wrist else " · 300 ₽"
	var rows:=[]
	for item:Array in [["На танцпол","club"],["Караоке","karaoke"],["Спор у стойки","bar"],["Бильярд","billiards"]]:
		rows.append([str(item[0])+price,_dance.bind(site,str(item[1]))])
	rows.append(["До первого автобуса · компания"+price,_dance.bind(site,"cabaret",true)])
	if game.friday.region!=null:
		rows.append(["Микрофон у стены",game.friday.region.leisure.karaoke])
	rows.append(["Отойти от сцены",game._close])
	var text:="Браслет на руке. Выбирай зал." if wrist else "Браслет стоит 300 ₽. Заходи в любой зал, пока он на руке."
	text+="\nПопробуй донести поднос и добраться домой. Или загляни в малый зал, там собирается компания на всю ночь."
	game._open("night_floor","ПОЛНОЧЬ  /  ОЛЯ","Сцена твоя",text,rows)


func _dance(site:Dictionary,kind:String,company:=false) -> void:
	if game.friday.room!="club" or not _sync() or _block(CLUB):
		return
	var wrist:=paid()
	if not wrist:
		if bills.rep.ledger.balance("hero")<300:
			game._close()
			game.hud.message("На браслет нужно 300 ₽.")
			return
	if company:
		_members(site,kind,0 if wrist else 300)
		return
	if not wrist and not _buy_wrist():
		return
	_start(site,kind)


func _buy_wrist() -> bool:
	if paid():
		return true
	if not bills.rep.ledger.transfer("hero","club",300,"club_entry"):
		game._close()
		game.hud.message("У Оли нет сдачи. Нужны 300 ₽.")
		return false
	var f=game.friday
	if f.campaign.progress.intro=="active" and not f._promises().has("club"):
		f._promises().club="paid"
	stamp()
	game._save()
	return true


func add_activities(rows:Array,service,id:String,staff:String) -> void:
	if not _sync() or not service.records.has(id):
		return
	var record:Dictionary=service.records[id]
	var group:=str(record.kind)
	if not KINDS.has(group):
		return
	var person:Dictionary=game.friday.population.people.get(staff,{})
	var site:={"id":id,"kind":group,"place":str(record.settlement_id),"title":str(record.name),"staff":staff,
		"host":str(record.get("host_name",person.get("name",record.host_role))),"role":str(record.host_role),
		"age":int(person.get("age",0)),"model":""}
	var text:=str(KINDS[group][0])
	if id.ends_with("sad_vinil"):
		text="У вертушки · пластинки и танцы"
	rows.append([text,_regional.bind(site,str(KINDS[group][1]))])
	if group=="adult_cabaret":
		rows.append(["До первого автобуса · компания",_regional.bind(site,"cabaret",true)])


func _regional(site:Dictionary,kind:String,company:=false) -> void:
	var d=game.friday.region
	if not _sync() or d==null or not d.venues.sessions.inside(site.id):
		game._close()
		return
	if company:
		_members(site,kind,0)
		return
	_start(site,kind)


func _start(site:Dictionary,kind:String,extra:Dictionary={}) -> bool:
	if game.episodes.active() or not _sync() or not game.mode in ["play","modal"]:
		return false
	var d=game.friday.region
	if d!=null and d.venues.sessions.state.session.get("id","")==site.id:
		d.venues.sessions.leave(false)
	var o:=bills.options(site.id,site.place,kind,site.staff)
	var n:=int(bills.book.turn)
	o.host=site.host
	o.title=site.title
	o.host_role=site.role
	o.host_age=site.age
	o.host_model=site.model
	o.intoxication=clampf(float(game.friday.hygiene.body.intoxication)/100.,0.,1.)
	o.on_money=_post.bind(n)
	o.merge(extra,true)
	_location=site.duplicate()
	_start_day=_now()
	if not game.episodes.open("nightlife",_after.bind(n),o):
		bills.book.erase("open")
		game._close()
		game.hud.message("Свет в зале погас. Оля перезапускает музыку.")
		return false
	return true


func _post(delta:int,activity:String,n:int) -> bool:
	if bills==null or not is_same(bills.rep,game.infamy) or not bills.post(delta,activity,n):
		return false
	game._save()
	return true


func _pay(id:String) -> void:
	if not _sync():
		return
	var paid_out:=bills.settle_one(id)
	game._close()
	game.hud.message("Счёт закрыт · −%d ₽"%paid_out if paid_out>0 else "Выписка изменилась. Проверь счёт в телефоне.")
	game._save()


func _after(data:Dictionary,n:int) -> void:
	if not _sync() or n!=int(bills.book.get("open",{}).get("n",-1)):
		game._close()
		return
	var row:=bills.settle(data,n)
	game._close()
	if row.is_empty():
		game._save()
		return
	last=row
	var f=game.friday
	var b:Dictionary=data.bar
	var term:=maxi(1,int(data.minutes))
	var invitation:Dictionary=_company_after(row,data)
	if not data.morning.is_empty():
		term=maxi(term,360-posmod(_now(),1440)+1440*int(posmod(_now(),1440)>=360))
	f.absolute_minute+=float(term)
	game.minutes=fposmod(f.absolute_minute,1440.)
	f._step_clock()
	var h:Dictionary=f.hygiene.body
	if b.played and data.morning.is_empty():
		h.intoxication=maxf(float(h.intoxication),roundf(100.*float(b.wobble)))
		h.alcohol=maxf(float(h.alcohol),roundf(65.*float(b.wobble)))
	if _location.id!=CLUB and f.region!=null:
		var visit:Dictionary=f.region.venues.own_venues.get(_location.id,{})
		visit.night_line=row.line
		if f.population.people.has(_location.staff):
			f.population.observe("night_stage",_location.id,_now(),[_location.staff],{"game":str(row.activity),"result":int(row.score),"price":int(row.damage)})
	game._save()
	if game.mode!="play":
		return
	var offers:=[]
	var text:=str(row.line)
	var header:=str(Account.FLAGS.get(row.activity,"Вечер"))+" · "+str(row.score)+"/100"
	if row.change!=0:
		text+="\nЗа столом %+d ₽. Осталось %d ₽."%[row.change,bills.rep.ledger.balance("hero")]
	if row.confetti:
		var d:Dictionary=data.disturbance
		header="Охрана у сцены" if d.guard else "Кругом конфетти"
		text+="\nСпасено %d  ·  разбито %d  ·  счёт %d ₽"%[d.saved,d.broken,row.damage]
		if row.damage>0 and bills.rep.ledger.balance("hero")>=int(row.damage):
			offers.append(["За посуду · %d ₽"%row.damage,_pay.bind(row.bill)])
	if b.home and not walk.active() and not game.porch.carried() and not game.street_games.active():
		text+="\nТорт на вынос. Донеси хотя бы одну вишню. Не задевай прохожих."
		offers.append(["До двери · торт маме" if game._in_brod() else "До остановки · торт Костику",_take_walk.bind(row)])
	if invitation:
		text+="\n"+str(invitation.line)
		_next_rows(offers,invitation)
	offers.append(["Оставить счёт и выйти" if row.damage>0 else "На выход",game._close])
	game._open("night_receipt",str(row.title).to_upper()+"  /  %d МИН"%term,header,text,offers)

const FEES:={"karaoke":1750,"club":2400,"dinner":3800,"sauna":6800,"lounge":900,"sleepover":2500}
const PREFS:=[
	["karaoke","club","sauna","sleepover"],
	["club","dinner","sauna","sleepover"],
	["dinner","karaoke","sauna","sleepover"]]
const GOALS:=["Потеряла голос. Помоги вытянуть припев.","Спорим, весь зал повторит наш танец?","У меня четыре голодных коллеги и один чек."]


func _members(site:Dictionary,kind:String,price:int) -> void:
	var rows:=[]
	var active:Dictionary=bills.book.company
	if active.get("id","")==site.id and int(active.get("until",-1))>_now():
		_next_rows(rows,active)
		rows.append(["Разойтись",_part])
		game._open("night_party","МАЛЫЙ ЗАЛ","Компания ещё здесь",str(active.line),rows)
		return
	var body:=""
	for i:int in 3:
		var p:Dictionary=Company.DEFAULTS[i]
		var mood:=int(bills.book.friends.get(p.id,0))
		var note:=" · помнит скандал" if mood<0 else " · тебе рады" if mood>=2 else ""
		rows.append([p.name+note+(" · 300 ₽" if price>0 else ""),_join.bind(site,kind,i)])
		body+="%s   «%s»\n"%[p.name,GOALS[i]]
	rows.append(["Подойти позже",game._close])
	game._open("night_party","ДО ПЕРВОГО АВТОБУСА","С кем в малый зал?",body,rows)


func _part() -> void:
	bills.book.company={}
	game._close()
	game._save()


func _join(site:Dictionary,kind:String,i:int) -> void:
	if site.id==CLUB and not _buy_wrist():
		return
	var p:Dictionary=Company.DEFAULTS[i]
	var chain:={"id":site.id,"site":site.duplicate(),"index":i,"who":p.id,"step":0,"treated":false,
		"until":_now()+180,"line":"","next":kind,"carry":"","first":_now()}
	bills.book.company=chain
	if not _start(site,kind,_crew(chain)):
		bills.book.company={}


func _crew(chain:Dictionary) -> Dictionary:
	var i:=int(chain.index)
	var friend:Dictionary=Company.DEFAULTS[i]
	var roster:=Company.DEFAULTS.duplicate(true)
	for p:Dictionary in roster:
		p.rapport=int(bills.book.friends.get(p.id,0))
	var voucher:=str(chain.carry)
	var tab:=bills.rep.ledger.amount_due(voucher,_now()) if not voucher.is_empty() else 0
	return {"plan":PREFS[i][mini(int(chain.step),3)],"night_step":int(chain.step),"treated":chain.treated,
		"tab":tab,"promise":tab>0,"companion":friend.name,"companion_id":friend.id,"friends":roster,
		"rapport":int(bills.book.friends.get(friend.id,0))}


func _company_after(row:Dictionary,data:Dictionary) -> Dictionary:
	var chain:Dictionary=bills.book.company
	if chain.is_empty() or chain.who!=data.companion_id or chain.id!=row.venue:
		return {}
	var who:=str(chain.who)
	bills.book.friends[who]=clampi(int(bills.book.friends.get(who,0))+int(data.rapport_delta),-5,5)
	chain.step=int(chain.step)+1
	chain.erase("reserved")
	chain.next=str(data.invitation)
	chain.line=str(data.company_line)
	chain.until=_now()+int(data.minutes)+150
	if data.morning:
		bills.book.morning={"caught":data.morning.caught_bus,"claim":data.morning.claim,"name":data.companion}
		if data.morning.claim=="mixup":
			bills.rep.act("coat-check/"+str(row.id),"grab",who,"Перепутал сумки в гардеробе",[_location.staff],0,row.venue,row.town)
		if chain.carry!="" and bills.rep.ledger.amount_due(chain.carry,_now())>0:
			bills.book.friends[who]=maxi(-5,int(bills.book.friends[who])-1)
	if data.bar.played or row.confetti:
		chain.next=""
	if not FEES.has(chain.next):
		bills.book.company={}
		return {"line":chain.line,"next":""}
	return chain


func _next_rows(rows:Array,chain:Dictionary) -> void:
	if not FEES.has(chain.next):
		return
	var label:=str(Account.FLAGS[chain.next])
	if chain.get("reserved","")==chain.next:
		rows.append([label+" · оплачено",_continue_party.bind(chain.next,false)])
		return
	if chain.next=="sleepover":
		label="Диван до 06:00"
	var fee:=int(FEES[chain.next])
	rows.append(["%s · %d ₽ за всех"%[label,fee],_continue_party.bind(chain.next,false)])
	if bills.debt(chain.id)==0 and int(bills.book.friends.get(chain.who,0))>=0:
		rows.append(["Записать на себя · %d ₽"%fee,_continue_party.bind(chain.next,true)])


func _continue_party(kind:String,deferred:bool) -> void:
	if not _sync() or game.episodes.active():
		return
	var chain:Dictionary=bills.book.company
	if not FEES.has(kind) or chain.get("next","")!=kind or int(chain.until)<_now():
		_part()
		return
	# The party stays in the upstairs rooms of the paid venue. The ordinary
	# public door may close. Another guest may not borrow the invitation.
	var site:Dictionary=chain.site
	var amount:=int(FEES[kind])
	var price:=str(chain.get("reserved",""))!=kind
	if price and deferred:
		if bills.debt(site.id)>0:
			return
		var id:=bills.rep.ledger.issue(site.id,"hero","tab",amount,_now(),{"site":site.id})
		if id.is_empty():
			return
		chain.carry=id
		bills.rep.ledger.credit.remember(site.id,site.staff,"tab",_now(),0,id)
		var key:="after-hours/"+id
		bills.rep.act(key,"pot",site.id,"За всю компанию пообещал заплатить потом",[chain.who,site.staff],0,site.id,site.place)
		if bills.rep.has(key):
			bills.rep.book.acts[key].bill=id
	elif price:
		if not bills.rep.ledger.transfer("hero",site.id,amount,"treat/"+kind):
			game.hud.message("На всех не хватает. Компания подождёт у сцены.")
			return
		chain.treated=true
		bills.rep.ledger.credit.remember(site.id,site.staff,"treat",_now(),-amount)
	chain.reserved=kind
	game._save()
	_start(site,kind,_crew(chain))


func resume() -> void:
	if _sync():
		walk.bind(bills)


func _take_walk(row:Dictionary) -> void:
	if not _sync() or not walk.route(bills,row):
		game._close()
		game.hud.message("Сейчас руки заняты. Загляни к стойке ещё раз.")
		return
	game.switch_pin("cake")
	game._close()
	game.hud.message("Шагом мимо прохожих. Береги вишни!" if game.hud.touch else "На поворотах сбавь ход. C на месте · осторожный шаг.")
	game._save()
