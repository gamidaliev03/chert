extends RefCounted

## A sparse social record. Financial changes are reservations until the
## caller commits the one result. The area's clock and the ledger never
## advance because somebody opened or paused a stairwell.
const Hours := preload("res://core/neighbors/hours.gd")
const Population := preload("res://sim/population.gd")
const Wardrobe := preload("res://characters/wardrobe.gd")
const TYPES := ["jar","post","cat","disc","leak"]
const VALUE := {"jar":310,"post":330,"cat":420,"disc":360,"leak":480}
const MAX_CLAIMS := 24
const MAX_NOISE := 8
const CREDIT := 600
const PEACE := 120
const RESOLVE_MIN := 60
const NAMES := ["Савельев","Грушин","Васин","Фомин","Павлов","Рощин","Орлов",
	"Федотов","Вишнёв","Калинин","Петров","Волков","Зорин","Назаров","Рыжов",
	"Кузнецов","Марков","Фролов","Яблоков","Цветков","Соловьёв","Грачёв","Бочаров"]

var catalog: Dictionary
var seed_id := 0
var door_set: Array[Dictionary] = []
var minutes := 0
var day := 0
var earned := 0
var spent := 0
var paid := 0
var balance := 0
var claims: Array[Dictionary] = []
var repairs: Array[String] = []
var repayments: Array[Dictionary] = []
var _money
var _history: Dictionary
var _change := {}
var _due := {}
var _acts_count := 0
var _noise_count := 0
var _daily := {}
var _closed := false


func _init(info: Dictionary, economy, population = null, street = null, clock: int = -1) -> void:
	catalog = info
	_money = economy
	seed_id = Hours.seed_for(info.id)
	minutes = clock if clock>=0 else int(economy.now())
	day = floori(minutes/1440.)
	balance = economy.ledger.balance("hero")
	var saved: Variant = economy.book.story.get("neighbors",{})
	_history = saved if saved is Dictionary else {}
	for a: Dictionary in economy.book.acts.values():
		if a.get("kind")=="neighbors":
			_acts_count += 1
			if a.get("bill","")=="":
				_noise_count += 1
	for index in int(info.floors)*2:
		var member := _tenant(index)
		var hours := Hours.status(seed_id,index,minutes)
		member.merge(hours,true)
		if member.special!="":
			member.away = false
			member.return_in = 0
		door_set.append(member)
	if population and not str(info.get("home_id","")).is_empty():
		_family(population,street)
	# Group bills once, only for people who are actually behind a door.
	for face: Dictionary in door_set:
		if face.id in info.get("reserved",[]):
			face.away = true
			face.real = true
			face.return_in = 0
		if not face.away:
			_due[face.id] = []
	for key: String in economy.ledger.state.contracts:
		var bill: Dictionary = economy.ledger.state.contracts[key]
		if bill.borrower!="hero" or not _due.has(bill.lender):
			continue
		var due := int(economy.ledger.amount_due(key,economy.now()))
		if due>0:
			_due[bill.lender].append({"id":key,"amount":due})


func _tenant(index: int) -> Dictionary:
	var role: String = TYPES[(seed_id+index)%5]
	var woman := role in ["jar","cat","leak"]
	var key := "porch.%s.%02d"%[catalog.id,index+1]
	var n := absi((key+"/owner").hash())
	var names := Population.FEMALE if woman else Population.MALE
	var full := "%s %s"%[names[n%names.size()],NAMES[(n/41)%NAMES.size()]+("а" if woman else "")]
	var age := 24+(n/113)%52
	var special := ""
	if catalog.sector=="house" and index==1:
		special = "Соседка" if woman else "Сосед"
	if catalog.sector=="estate":
		# A purchased flat can never acquire procedural tenants. A caretaker
		# and a neighbour can be visited without changing title or keys.
		special = ("Соседка" if woman else "Сосед") if index%2 else "Смотритель"
	if catalog.id=="garden_00" and index==0:
		full = "Нина Савельева"
		age = 58
	return {"id":key,"name":full,"age":age,"woman":woman,"task":role,
		"away":false,"real":false,"special":special,"flat":index,"seed":n}


func _family(population,street) -> void:
	var record: Dictionary = population.homes.get(catalog.home_id,{})
	var family: Array = record.get("residents",record.get("people",[]))
	var available: Array[Dictionary] = []
	for id: String in family:
		if id=="hero" or not population.people.has(id):
			continue
		if street!=null:
			if not street.at_door(id,catalog.home_id):
				continue
		elif population.at(minutes,id).get("activity")!="home":
			continue
		available.append(population.current_profile(id))
	if available.is_empty():
		# The public landing still has its other door. No replacement
		# occupant pretends to be a resident who is out on the street.
		door_set[0].away = true
		door_set[0].name = "Никого дома"
		if not family.is_empty() and population.people.has(family[0]):
			var face: Dictionary = population.current_profile(family[0])
			door_set[0].id = face.id
			door_set[0].name = face.name
			door_set[0].real = true
			door_set[0].return_in = 0
			door_set[0].woman = Wardrobe.is_woman(face)
			door_set[0].age = face.get("age",39)
		return
	# A large household takes turns. Avoid reshuffling between consecutive
	# knocks. Return visits progress through everyone who's at home.
	var cursor := int(_stats("turn:"+catalog.id).get("n",0))%available.size()
	for i in mini(2,available.size()):
		var resident: Dictionary = available[(cursor+i)%available.size()]
		var woman := Wardrobe.is_woman(resident)
		var roles := ["jar","cat","leak"] if woman else ["post","disc"]
		var n := absi(str(resident.id).hash())
		door_set[i] = {"id":resident.id,"name":resident.name,"age":int(resident.get("age",40)),
			"woman":woman,"task":roles[(n+day)%roles.size()],"away":false,"real":true,
			"special":str(resident.get("job","")),"flat":i,"seed":n,
			"asleep":Hours.night(minutes)>.88,"return_in":0}
	if available.size()>2:
		_daily["turn"] = (cursor+2)%available.size()


func _stats(owner: String) -> Dictionary:
	if _change.has(owner):
		return _change[owner]
	var old: Variant = _history.get(owner,{})
	return old if old is Dictionary else {}


func _edit(owner: String) -> Dictionary:
	if not _change.has(owner):
		_change[owner] = _stats(owner).duplicate()
	return _change[owner]


func data(flat: int) -> Dictionary:
	return door_set[flat] if flat>=0 and flat<door_set.size() else {}


func visits(flat: int) -> int:
	return int(_stats(door_set[flat].id).get("n",0))


func rapport(flat: int) -> int:
	return int(_stats(door_set[flat].id).get("r",0))


func noise(flat: int) -> int:
	var row := _stats(door_set[flat].id)
	var delta := maxi(0,minutes-int(row.get("at",minutes)))
	return maxi(0,int(row.get("loud",0))-floori(float(delta)/RESOLVE_MIN))


func paid_today(flat: int) -> bool:
	return int(_stats(door_set[flat].id).get("last",-1))==day


func available() -> int:
	return maxi(0,balance+earned-spent-paid)


func pending_id(flat: int) -> String:
	var owner: String = door_set[flat].id
	var stable := "porch_tab/"+owner
	for charge: Dictionary in claims:
		if charge.key==stable and int(charge.amount)>0:
			return charge.key
	return ""


func debt(flat: int) -> int:
	var owner: String = door_set[flat].id
	var sum := 0
	for row: Dictionary in _due.get(owner,[]):
		sum += int(row.amount)
	for row: Dictionary in claims:
		if row.owner==owner:
			sum += int(row.amount)
	return sum


func _free_key(key: String) -> bool:
	if _acts_count+claims.size()>=MAX_CLAIMS or _money.book.acts.size()+claims.size()>=380:
		return false
	if _money.has(key):
		return false
	for row: Dictionary in claims:
		if row.key==key:
			return false
	return true


func can_charge(flat: int) -> bool:
	var tenant := data(flat)
	return not tenant.away and debt(flat)==0 and _free_key("porch_tab/"+tenant.id)


func can_borrow(flat: int) -> bool:
	return can_charge(flat) and rapport(flat)>0 and noise(flat)==0


func _repair(key: String) -> void:
	if repairs.has(key):
		return
	if _money.has(key):
		if not _money.book.acts[key].get("back",false):
			repairs.append(key)
		return
	for row: Dictionary in claims:
		if row.key==key:
			repairs.append(key)
			return


func knock(flat: int,loud: bool,seen: Array) -> int:
	var face := data(flat)
	if face.away:
		return 0
	var old := noise(flat)
	var row := _edit(face.id)
	row.n = mini(65535,int(row.get("n",0))+1)
	row.at = minutes
	var repeat := int(_daily.get(face.id,0))+1
	_daily[face.id] = repeat
	row.loud = mini(4,old+(1 if loud or repeat>3 else 0))
	if face.real and _daily.has("turn"):
		_edit("turn:"+catalog.id).n = _daily.turn
	if row.loud>=2:
		row.r = mini(-1,int(row.get("r",0)))
		var key: String = "porch_noise/"+face.id
		if _noise_count<MAX_NOISE and _free_key(key):
			claims.append({"key":key,"owner":face.id,
				"caption":"%s • %s. Расшумелся у двери."%[face.name,catalog.address],
				"seen":seen.duplicate(),"amount":0})
			_noise_count += 1
	return int(row.loud)


func settle(flat: int) -> int:
	if noise(flat)<1 or available()<PEACE:
		return 0
	spent += PEACE
	var owner: String = door_set[flat].id
	var row := _edit(owner)
	row.r = maxi(0,int(row.get("r",0)))
	row.loud = 0
	_daily[owner] = 0
	_repair("porch_noise/"+owner)
	return PEACE


func resolve(flat: int) -> int:
	var face := data(flat)
	var tip := 0 if paid_today(flat) else int(VALUE[face.task])
	var row := _edit(face.id)
	if tip>0:
		earned += tip
		row.r = mini(3,maxi(1,int(row.get("r",0))+1))
	row.loud = 0
	row.last = day
	_daily[face.id] = 0
	_repair("porch_noise/"+face.id)
	if debt(flat)==0:
		_repair("porch_tab/"+face.id)
	return tip


func take(flat: int,loan: bool,seen: Array) -> int:
	if (loan and not can_borrow(flat)) or not can_charge(flat):
		return 0
	var face := data(flat)
	var amount := CREDIT if loan else (450 if face.task=="jar" else 520)
	var cash := amount if loan else int(amount*.63)
	var key: String = "porch_tab/"+face.id
	var note := "Одолжил деньги" if loan else ("Продал чужие заготовки" if face.task=="jar" else "Забрал чужой перевод")
	claims.append({"key":key,"owner":face.id,"caption":"%s • %s. %s."%[face.name,catalog.address,note],
		"seen":seen.duplicate(),"amount":amount})
	earned += cash
	var row := _edit(face.id)
	row.note = 1 if loan else 2
	if not loan:
		row.r = -2
		row.loud = 2
		row.at = minutes
	return cash


func repay(flat: int) -> int:
	var face := data(flat)
	var amount := mini(available(),debt(flat))
	var left := amount
	if left<=0:
		return 0
	for row: Dictionary in _due.get(face.id,[]):
		var pay := mini(left,row.amount)
		if pay<=0:
			continue
		repayments.append({"id":row.id,"amount":pay})
		row.amount -= pay
		left -= pay
		paid += pay
	# Returning an advance before leaving the house creates no paper
	# loan. The caller only receives the balance still outstanding.
	for charge: Dictionary in claims.duplicate():
		if charge.owner==face.id and int(charge.amount)>0:
			var pay := mini(left,charge.amount)
			charge.amount -= pay
			left -= pay
			spent += pay
			if charge.amount==0:
				claims.erase(charge)
	if debt(flat)==0:
		_repair("porch_tab/"+face.id)
		var row := _edit(face.id)
		row.note = 0
		row.r = maxi(0,rapport(flat))
		row.loud = 0
		_daily[face.id] = 0
	return amount-left


func location(flat: int) -> String:
	return "%s/%d"%[catalog.id,flat+1]


func receiver(flat: int) -> Dictionary:
	if bool(_stats("tv:"+location(flat)).get("lost",false)):
		return {}
	var n := int(data(flat).seed)
	return {"kind":"tv","owner":data(flat).id,"model":n%4,"condition":73+(n/31)%28}


func record_tv(flat: int) -> void:
	_edit("tv:"+location(flat)).lost = true


func _remember(extra: Dictionary,favors: Array) -> void:
	var ids: Array = []
	for f: Dictionary in favors:
		ids.append(f.owner)
	for row: Dictionary in claims:
		ids.append(row.owner)
		ids.append_array(row.seen)
	if not extra.is_empty():
		ids.append(extra.owner)
		ids.append_array(extra.seen)
	if ids.is_empty():
		return
	var registry: Variant = _history.get("cast",{})
	if not registry is Dictionary:
		registry = {}
	for face: Dictionary in door_set:
		if face.id not in ids:
			continue
		var look := Wardrobe.look(face)
		var work := str(face.special)
		if work.is_empty():
			work = {"jar":"Кулинар","cat":"Ветеринар","leak":"Диспетчер",
				"post":"Почтальон","disc":"Музыкант"}[face.task]
		registry[face.id] = {"id":face.id,"name":face.name,"age":face.age,"job":work,
			"model":look.model,"settlement":catalog.settlement,"home_id":catalog.get("home_id",""),
			"building_id":catalog.id,"flat":int(face.flat)+1,"address":catalog.address}
	_history["cast"] = registry


func result(extra: Dictionary = {},favors: Array = []) -> Dictionary:
	if not _closed:
		_remember(extra,favors)
		if not _change.is_empty() or not extra.is_empty():
			for key: String in _change:
				_history[key] = _change[key]
			_money.book.story["neighbors"] = _history
		_closed = true
	return {"earned":earned,"spent":spent,"claims":claims.duplicate(true),
		"repairs":repairs.duplicate(),"repayments":repayments.duplicate(true)}

