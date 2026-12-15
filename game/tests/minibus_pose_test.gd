extends SceneTree

## The hands and shoes on these probes are the imported character joints.
## Coordinates are in metres. No decorative silhouette is used for checks.
const Stage:=preload("res://core/minibus/stage.gd")
const Ride:=Stage.Ride
const Motion:=preload("res://tests/minibus_motion_test.gd")
const Contract:=preload("res://tests/minibus_story_test.gd")
const DT:=1./38.
const Lines:=preload("res://core/minibus/lines.gd")
const CREW:=[
	{"id":"galya","name":"Галина Клёнова","role":"granny","cash":960},
	{"id":"lida","name":"Лидия Седых","role":"inspector","cash":0},
	{"id":"lekha","name":"Алексей Белов","role":"comic","cash":3300},
	{"id":"timur","name":"Тимур Галин","role":"musician","cash":2100},
	{"id":"rita","name":"Рита Шестакова","role":"neighbor","cash":1200}
]
var failures:=0
var total:=0
var frames:=0
var worst:={}
var when:={}
var seats:={}
var road:Stage
var trip:Ride
var hands:={}
var contacts:=0
var move_override:=0.
var view_checks:=0
var film_checks:=0


func _initialize()->void:
	call_deferred("_run")


func check(ok:bool,where:String)->void:
	if not ok:
		failures+=1
		if failures<14:
			push_error(where)


func _watch(key:String,val:float)->void:
	if not is_finite(val):
		check(false,"Бесконечное расстояние "+key)
	if not worst.has(key) or float(worst[key])<val:
		worst[key]=val
		when[key]="%s %.3f, место %d, %s"%[trip.mode,trip.age,trip.selected+1,trip.view.kind if trip.view else ""]


func _frame(solve:=true)->void:
	var move:=move_override
	if trip.mode=="play" and solve:
		var task:=trip.view
		move=Motion.axis(task)
		var key:=Motion.key(task)
		if key=="hold":
			trip.command("act")
		elif not key.is_empty():
			trip.command(key)
			trip.command(key,false)
	trip.step(DT,move)
	for event:Dictionary in trip.events:
		if event.event=="cue":
			road.react(event.value)
	trip.events.clear()
	road.pose(trip,DT)
	frames+=1
	contacts+=road.cast.pinned+14
	var cast:=road.cast
	_watch("feet",cast.foot_gap)
	_watch("balance",cast.balance)
	_watch("floor",-cast.foot_y)
	_watch("hips",cast.hip_gap)
	_watch("wheel",cast.driver_gap)
	_watch("hands",cast.pin_gap)
	var category:=trip.mode+" "+(trip.view.kind if trip.view else "")
	var error:=cast.pin_gap
	if error>float(hands.get(category,{}).get("gap",.00001)):
		var owner:=""
		for joint in cast._last_hands:
			if is_equal_approx(float(cast._last_hands[joint]),error):
				owner=str(joint)
		hands[category]={"gap":error,"owner":owner,"t":snappedf(trip.age,.001)}
	if trip.mode=="walk" and not trip.parcel.is_empty() and trip.selected==trip.party.helped.size():
		var gift:=Lines.exchange(trip)
		check(gift.begins_with(Lines.AFTER[trip.selected-1]),"Показан отправленный предмет")
		check(gift.ends_with("№ "+str(trip.selected+1)),"Номер получателя")
	if trip.mode=="play":
		var picture:=road.photo_anchor if trip.view.kind=="photo" else road.aim
		check(picture.is_finite(),"Ракурс")
		if trip.view.kind=="photo":
			_lens()
	if trip.mode=="offer":
		var dot:=road.point(road.tools.cue_target)/root.get_visible_rect().size
		check(dot.x>.09 and dot.x<.911 and dot.y>.085 and dot.y<.666,"Игрушка вне кадра "+str(dot))
		view_checks+=1
	for hub in road.cabin.axle:
		check(absf(hub.position.y-road.cabin.TIRE-road.cabin.ASPHALT)<.0001,"Колесо на земле")
		if hub.position.x>.0 and hub.position.z<.0:
			check(hub.position.z-.464>-2.643,"Арку колеса вынесли за дверной проём")
	var steps:=road.cabin.stairs
	var edge:=road.road.stops.EDGE
	check(steps.position.x+.316<edge,"Ступени не задевают бордюр")
	if trip.mode=="slip":
		check(road.road.speed<.01 and steps.position.x>1.26,"На выходе ступени стоят у платформы")
		check(absf(road.road.stops.destination.position.z)<.001,"Остановка под дверью")


func _lens()->void:
	# At the front plane of the bus the sightline must go through glass,
	# even when the player pans the camera hard against its stop.
	var eye:=road.camera.position
	var center:=road.to_local(road.road.target.global_position)
	var sight:=eye.lerp(center,(-4.09-eye.z)/(center.z-eye.z))
	check(absf(sight.x)<.953 and sight.y>.88 and sight.y<1.73,"Стойка кузова скрыла часы")
	if trip.view.aligned():
		var focus:=road.photo_anchor/root.get_visible_rect().size
		check(absf(focus.x-.5)<.128 and absf(focus.y-.485)<.075,"Циферблат на рамке "+str(focus))
		view_checks+=1


func _wait(state:String,solve:=true)->bool:
	for i in 840:
		if trip.mode==state:
			return true
		_frame(solve)
	check(false,"Задержка "+state+" · "+str(trip.report()))
	return false


func _station(n:int)->void:
	if trip.mode=="aisle":
		trip.command("seat"+str(n))
		_wait("aisle")
	seats[trip.selected]=true


func _scene(config:Dictionary) -> void:
	if road:
		road.free()
	trip=Ride.new(config)
	road=Stage.new()
	root.add_child(road)
	road.build(trip,true)
	_wait("aisle")


func _extremes()->void:
	# Reuse the same seven actors in several seats. A late attempt can make
	# both pillows move at the same time, unlike a perfect-score route.
	for i in 5:
		var opts:={"passengers":CREW,"seed":(i+1)%2}
		trip=Ride.new(opts)
		trip.command("act")
		_station(i)
		trip.command("risk")
		for j in 42:
			_frame()
		trip.command("act")
		_wait("caught",false)
		_wait("play",false)
		for ticks in 280:
			if trip.mode!="play":
				break
			var m:=trip.view
			if m.ready() and not m.held and m.age>1.091:
				trip.command("act")
			if m.held and m.charge>.64:
				trip.command("act",false)
			_frame(false)
		_wait("slip",false)
		trip=Ride.new({"passengers":CREW,"seed":i%2})
		trip.command("act")
		_station(i)
		trip.command("risk")
		trip.command("act")
		_wait("slip",false)
		check(trip.receipt.get("reported",false),"Звонок пассажира")
	for seat in [0,1,2,4]:
		trip=Ride.new({"passengers":CREW,"seed":41})
		trip.command("act")
		_station(seat)
		for j in seat:
			trip.party.assist(j,88)
		trip.command("act")
		if not _wait("play"):
			return
		for k in 124:
			move_override=-1. if k%83<47 else 1.
			if k%19==16 and seat<3:
				trip.command("act")
				trip.command("act",false)
			_frame(false)
		move_override=.0


func _run()->void:
	_scene({})
	for i in 5:
		_station(i)
		trip.command("act")
		if not _wait("aisle"):
			break
	_station(0)
	for i in range(4,-1,-1):
		_station(i)
		trip.command("risk")
		trip.command("act")
		if not _wait("aisle"):
			break
	trip.command("exit")
	_wait("slip")
	_scene(Contract.Options)
	trip.command("risk")
	trip.command("act")
	_wait("caught",false)
	_wait("slip",false)
	_scene(Contract.Options)
	_station(1)
	trip.command("risk")
	trip.command("act")
	_wait("caught",false)
	_wait("play",false)
	_wait("aisle")
	_station(3)
	trip.command("risk")
	trip.command("act")
	_wait("caught",false)
	_wait("slip",false)
	for visitor in [0,1]:
		var people:=CREW.duplicate(true)
		if visitor:
			people[4]={"id":"sanya","name":"Александр Куликов","role":"neighbor","cash":740}
		_scene({"passengers":people,"visit":visitor})
		for i in 5:
			_station(i)
			trip.command("risk")
			for j in 11:
				_frame()
			trip.command("back")
			trip.command("act")
			if not _wait("aisle"):
				break
		check(road.picture.fired,"Затвор сработал")
		var frame:=road.picture.negative
		for j in 4:
			_station(j)
			trip.command("act")
			check(trip.mode=="present","Вручение снимка")
			_wait("aisle")
			check(trip.party.recipient==j,"Получатель снимка")
			check(frame==road.picture.negative,"Снимок не заменяется на вручении")
			film_checks+=1
			# Each transfer restarts from a fresh photograph in the same cabin.
			if j<3:
				trip.party.recipient=-1
				trip.parcel="print"
		trip.command("exit")
		_wait("slip")
		check(trip.receipt.get("souvenir","")=="timur","Снимок остался у музыканта")
	_scene({"passengers":CREW,"seed":17})
	_extremes()
	print("Ракурсы · ",view_checks," · вручения ",film_checks)
	print("Замеры · ",frames," кадров, ",contacts," контактов · ",worst)
	print("Максимумы · ",when)
	print("Захват · ",hands)
	for key:String in worst:
		check(worst[key]<.002,"Контакт "+key+" "+str(worst[key])+" в "+str(when[key]))
	check(seats.size()==5,"Все места")
	road.free()
	quit(failures)
