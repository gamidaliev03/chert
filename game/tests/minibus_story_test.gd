extends SceneTree
const Ride:=preload("res://sim/minibus/ride.gd")
const Driver:=preload("res://tests/minibus_motion_test.gd")
const Options:={"route":"34","from":"sad","to":"brod","to_name":"Центральный рынок","visit":2,
	"seed":16, "minutes":33,"passengers":[
		{"id":"v","name":"Нина Мартынова","role":"granny","cash":0},
		{"id":"r","name":"Рита","role":"inspector","cash":327},
		{"id":"t","name":"Тимур","role":"comic","cash":5200,"remember":"Верни ноты!"},
		{"id":"a","role":"musician","cash":100}, "s"],"names":{"a":"Аркадий","s":"Соня"}}
var failures:=0
var iterations:=0
var frames:=0
var finals:={}
var rotas:=0


func check(yes:bool,description:String)->void:
	if yes:
		return
	failures+=1
	if failures<14:
		push_error(description)


func _step(r:Ride,frames_to_run:int=1,action:=false) -> void:
	for i in frames_to_run:
		var axis:=0
		var task:=r.view
		if action and r.mode=="play" and task:
			axis=Driver.axis(task)
			var code:=Driver.key(task)
			if code=="hold":
				r.command("act")
			elif not code.is_empty():
				r.command(code)
				r.command(code,false)
		r.step(1./31.,axis)
		frames+=1


func _to(r:Ride,target:String,action:=false)->void:
	for i in 570:
		if r.mode==target:
			return
		_step(r,1,action)
	check(false,"Не дождались "+target+" · "+str(r.report()))


func _finish(r:Ride,ending:String)->Dictionary:
	_to(r,"slip")
	_step(r,10)
	r.command("act")
	r.command("act")
	var count:=0
	for event:Dictionary in r.events:
		if event.event=="finish":
			count+=1
	check(count==1,"Повторный итог")
	check(r.receipt.outcome==ending,"Результат "+str(r.receipt))
	finals[ending]=int(finals.get(ending,0))+1
	return r.receipt


func _good(visit:int) -> void:
	var cfg:=Options.duplicate(true)
	cfg.visit=visit
	var began:=JSON.stringify(cfg)
	var ride:=Ride.new(cfg)
	ride.command("act")
	for i in 5:
		check(ride.selected==i,"Соседнее место")
		check(ride.party.people[i].role==Ride.Party.ROLES[i],"Порядок гостей")
		ride.command("act")
		check(ride.mode==("give" if i else "play"),"Сначала передать предмет")
		if i:
			check(ride.parcel==["pie","ticket","score","film"][i-1],"Посылка не потерялась")
		_step(ride,4)
		var t:=ride.view.clock
		ride.pause(true)
		_step(ride,90)
		check(ride.view.clock==t,"Таймер на паузе")
		ride.pause(false)
		_to(ride,"aisle",true)
		check(ride.party.helped.size()==i+1,"Следующий пассажир")
	iterations+=1
	ride.command("act")
	var receipt:=_finish(ride,"arrived")
	check(receipt.helped==["v","r","t","a","s"],"Связанные дела")
	check(receipt.stars==3 and receipt.honest and receipt.loot==0 and receipt.bonus==560,"Помощь целиком")
	check(receipt.invitation=={"id":"s","name":"Соня","kind":"concert","to":"brod"},"Встреча в следующем городе")
	check(JSON.stringify(cfg)==began,"Параметры поездки остались прежними")


func _risk(seat:int,how:int,variation:int)->void:
	var cfg:=Options.duplicate(true)
	cfg.seed=variation
	var ride:=Ride.new(cfg)
	ride.command("act")
	ride.command("seat"+str(seat))
	_to(ride,"aisle")
	ride.command("risk")
	ride.command("back")
	check(ride.can_leave() and ride.party.deeds.is_empty(),"Предупреждение")
	ride.command("risk")
	ride.command("act")
	var cash:=int(ride.party.people[seat].cash)
	ride.command("pause")
	ride.command("leave")
	check(ride.mode=="play" and not ride.can_leave() and ride.committed(),"Стоп не обходит последствия")
	if ride.paused:
		ride.pause(false)
	var ending:="arrived"
	var got:=false
	var scrap:="none"
	if how==0:
		_to(ride,"aisle",true)
		got=true
	else:
		_to(ride,"caught")
		if ride.delivery=="reported":
			ending="reported"
		else:
			_to(ride,"play")
			if how==1:
				_to(ride,"aisle",true)
				got=true
				scrap="won"
			else:
				ending="jailed"
				scrap="lost"
	if ending=="arrived":
		ride.command("risk")
		check(ride.mode=="aisle","Не выдают повторно")
		ride.command("exit")
	var receipt:=_finish(ride,ending)
	check(receipt.attempts.size()==1 and not receipt.honest,"Проступок")
	check(receipt.fight==scrap and receipt.attempts[0].kept==got,"Стычка "+str(receipt))
	check(receipt.loot==(cash if got else 0),"Бумажник")
	check(receipt.witnesses.size()==(3 if how!=0 else 0),"Свидетели")
	if scrap=="won":
		check(receipt.invitation.kind=="rematch" and receipt.invitation.id==receipt.victim,"Реванш")
	iterations+=1


func _guests()->void:
	var atlas:Array=Ride.Party.Census.ATLAS
	var roster:=["galya","lida","lekha","timur","rita"]
	for i in atlas.size():
		for v in 3:
			var start:Array=atlas[i]
			var arrival:Array=atlas[(i+3+v)%atlas.size()]
			var opts:={"from":start[0],"to":arrival[0],"visit":v,"passengers":roster}
			var ride:=Ride.new(opts)
			var party:=ride.party
			check(party.origin==start[1] and party.stop==arrival[1],"Настоящие названия остановок")
			check(party.people[0].name=="Галина Клёнова" and party.people[0].age==67,"Бабушка из реестра")
			check(party.people[3].name=="Тимур Галин","Знакомый музыкант")
			check(party.people[4].woman and party.people[2].id=="lekha","Роли поездки")
			var snapshot:=JSON.stringify(opts)
			for j in 5:
				party.assist(j,95)
				party.assist(j,95)
				check(party.stories[j].from==roster[j] and party.stories[j].to==roster[(j+1)%5],"Адресат пересказа")
			var recipient:=(i+v)%4
			party.present(recipient)
			party.present((recipient+1)%4)
			var receipt:=party.result("arrived")
			check(receipt.souvenir==roster[recipient] and receipt.stories.size()==6,"Один получатель")
			check(receipt.invitation.to==arrival[0] and receipt.invitation.id==roster[recipient],"Адрес после рейса")
			check(receipt.bonus==560 and receipt.score==875,"Повторные подарки не добавляют деньги или очки")
			receipt.stories.clear()
			check(party.stories.size()==6 and JSON.stringify(opts)==snapshot,"Чужая запись не меняет мир")
			rotas+=1
	var real:=Ride.new({"to":"bereg","passengers":[{"id":"sanya","role":"neighbor","remember":"  Где  моя\nвишня?"}]})
	check(real.party.people[4].name=="Александр Куликов" and not real.party.people[4].woman,"Саня вместо Риты")
	check(real.party.people[4].remember=="Где  моя вишня?" and real.party.stop=="Кунис","Остановка и память")
	real.command("act")
	real.command("seat4")
	_to(real,"aisle")
	check(real.report().remember=="Где  моя вишня?","Первая встреча напомнила о долге")
	real.command("risk")
	real.command("back")
	check(real.report().remember=="","Воспоминание не повторяется на каждом шаге")
	var inactive:=Ride.new({"reason":"practice","seed":17,"visit":3,"passengers":roster})
	inactive.command("act")
	for i in 5:
		inactive.command("risk")
		inactive.command("act")
		_to(inactive,"aisle",true)
		inactive.command("risk")
		check(inactive.mode=="aisle","Квакушка не возвращается на то же место")
		inactive.command("right")
		_to(inactive,"aisle")
	inactive.command("exit")
	var full:=_finish(inactive,"arrived")
	var sum:=0
	for row:Dictionary in full.attempts:
		sum+=row.amount
	check(full.practice and full.attempts.size()==5 and full.loot==sum and not full.honest,"Один журнал всех пяти попыток")
	var mixed:=Ride.new({"seed":41,"passengers":roster})
	mixed.command("act")
	mixed.command("risk")
	mixed.command("act")
	_to(mixed,"caught")
	_to(mixed,"play")
	_to(mixed,"aisle",true)
	check(mixed.party.fight=="won" and mixed.party.result("arrived").invitation.kind=="rematch","Приоритет до вручения снимка")
	for i in 5:
		mixed.command("act")
		_to(mixed,"aisle",true)
	check(not mixed.party.can_present(0),"Обидевшемуся нельзя вручить снимок")
	mixed.command("seat2")
	_to(mixed,"aisle")
	mixed.command("act")
	_to(mixed,"aisle")
	mixed.command("exit")
	var result:=_finish(mixed,"arrived")
	check(result.invitation.kind=="concert" and result.invitation.id=="lekha" and result.fight=="won","Получатель снимка приглашает сам")
	check(result.stories.size()==7 and result.witnesses.size()==3,"История хранит и потасовку, и помощь")
	var pause:=Ride.new({"seed":28})
	pause.command("act")
	pause.command("act")
	_to(pause,"aisle",true)
	pause.command("act")
	_step(pause,5)
	pause.command("back")
	check(pause.mode=="aisle" and pause.parcel=="pie","Предмет остаётся после отмены")
	pause.command("act")
	_to(pause,"play")
	check(pause.parcel.is_empty(),"Место приняло посылку")
	pause.command("back")
	pause.command("act")
	check(pause.mode=="play","Переподготовка без второй передачи")
	pause.command("pause")
	pause.command("leave")
	var once:=_finish(pause,"arrived")
	check(once.bonus==60 and once.invitation.kind=="tea","Частичная награда после досрочной поездки")


func _locks()->void:
	var names:={}
	var unavailable:=["galya","sanya","timur","olya","rita","lekha","valentina","zhenya","mikhailych","petrovich"]
	var residents:={
		"n1":{"age":29,"name":"Алёна Сонина","settlement":"brod"},
		"n2":{"age":30,"name":"Алёна Сонина","settlement":"sad"},
		"n3":{"age":39,"name":"Алексей Седов","settlement":"sad"}
	}
	var cfg:={"passengers":[" hero ",{"id":"LIDA "},{"id":"lida"},{"id":"hero2","name":"Артем Зуев"},
		"driver_kostya","timur","rita",{"id":"fake","name":"Лидия Седых"}],"exclude":unavailable}
	var first:=Ride.new(cfg,residents)
	var again:=Ride.new(cfg,residents)
	check(first.party.people.size()==5 and first.party.people==again.party.people,"Заполнение свободных мест воспроизводимо")
	for slot:Dictionary in first.party.people:
		check(not slot.id in unavailable and not slot.id in ["hero","driver_kostya","hero2","fake"],"Не затронуты сюжетные исключения")
		check(not names.has(slot.name),"Имена различаются")
		names[slot.name]=true
	check(names.has("Лидия Седых") and names.has("Алёна Сонина"),"Приоритет запрошенных и местных")
	var excluded:=PackedStringArray()
	for city:Array in Ride.Party.Census.CAST.values():
		for entry:Array in city:
			excluded.append(entry[0])
	for entry:Array in Ride.Party.Census.FOREST:
		excluded.append(entry[0])
	var empty:=Ride.new({"exclude":excluded})
	empty.command("act")
	check(empty.mode=="unavailable" and not empty.report().active,"Запреты сюжета сильнее приглашения к поездке")


func _initialize()->void:
	_locks()
	_guests()
	for visit in 6:
		_good(visit)
	for variation in 3:
		for seat in 5:
			for style in 3:
				_risk(seat,style,variation)
	var ride:=Ride.new(Options)
	ride.pause(true)
	ride.command("leave")
	check(ride.receipt.left and not ride.receipt.arrived and ride.receipt.bonus==0,"Отказ до поступка")
	ride=Ride.new({"passengers":["hero","driver_kostya",null,"oleg","oleg",{"id":"mother","role":"granny"}]},
		{"brod.301":{"settlement":"brod","age":44,"name":"Светлана Петрова"}})
	check(ride.party.people.size()==5 and ride.party.people[0].id=="mother","Неполные данные")
	check(ride.party.people[2].id=="brod.301","Настоящие жители")
	ride.command("exit")
	var fast:=_finish(ride,"arrived")
	check(fast.bonus==0 and fast.stars==0 and fast.deeds.is_empty(),"Просто проехать")
	print("Поездки · ",iterations," · кадров ",frames," · итоги ",finals," · маршруты ",rotas)
	quit(failures)
