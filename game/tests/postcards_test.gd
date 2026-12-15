extends SceneTree

const Slot := preload("res://core/slot.gd")
const Book := preload("res://sim/postcards.gd")
const Ride := preload("res://core/wheel_ride.gd")
const Archive := preload("res://core/portable.gd")

class Memory extends Slot:
	var record := {}
	func write(data:Dictionary) -> bool:
		record=JSON.parse_string(JSON.stringify(data))
		revision+=1
		return true
	func load_latest() -> Dictionary:
		return record.duplicate(true)

var game
var failed:=0
var count:=0


func _initialize() -> void:
	run.call_deferred()


func check(ok:bool,note:String) -> void:
	count+=1
	if not ok:
		push_error(note)
		failed+=1


func run() -> void:
	var increasing:=true
	var last:=-1.
	var symmetric:=true
	for i in 611:
		var now:=float(i)*Ride.SECONDS/610.
		var part:=Ride.phase(now)
		if part<last or part<.0 or part>1.:
			increasing=false
		last=part
		if absf(part+Ride.phase(Ride.SECONDS-now)-1.)>.0001:
			symmetric=false
	check(increasing and last==1.,"Без отката или скачка у кассы")
	check(symmetric,"Симметричные запуск и торможение")
	var memory:=Memory.new()
	game=preload("res://core/main.tscn").instantiate()
	game.slot=memory
	root.add_child(game)
	game._begin(true)
	await physics_frame
	await process_frame
	check(Book.subject(game)=="home","Первый кадр на кухне")
	var record:=memory.load_latest()
	check(not Archive.unpack(Archive.archive(record)).is_empty(),"Пролог открывается из файла")
	game.album.camera_mode()
	check(paused and game.mode=="photo","Камера останавливает время")
	game.album._do("back")
	check(not paused and game.mode=="play","Возврат из кадра")
	await game.friday._change_room("home",false)
	await process_frame
	game.player.position=Ride.BOOTH
	game.friday.landscape.follow(game.player.position,true)
	await physics_frame
	await physics_frame
	game._refresh_context()
	check(game.context=="ferris","Касса доступна")
	game._act()
	check(game.panel=="ferris_ticket","Диалог кассира")
	var ledger=game.friday.campaign.ledger
	var balance:int=ledger.balance("hero")
	var ride=game.wheel
	ride.board()
	var standing:Vector3=game.player.position
	check(ledger.balance("hero")==balance-Ride.PRICE and game.mode=="ferris","Оплата за один круг")
	if game.mode=="ferris":
		var checkpoint:=memory.load_latest()
		check(checkpoint.dinner.observation.ticket and absf(checkpoint.hero[1]-Ride.BOOTH.y)<1.,"Билет сохраняется у земли")
		for i in 180:
			ride.step(.1)
		check(ride.high and absf(ride.angle-PI)<.025 and ride.cabin.global_position.y>18.5,"Настоящий верхний сектор")
		check(ride.cabin.global_basis.y.dot(Vector3.UP)>.9999,"Кабинка всегда вертикальна")
		check(game.player.position==standing and game.player.visual.global_position.y>16.,"Капсула остаётся в безопасной точке")
		for i in 3:
			ride.switch()
			check(game.camera.global_transform.is_finite(),"Ракурс колеса %d"%i)
		game.album.camera_mode()
		check(game.album.key=="wheel","Кадр с колеса")
		game.album._do("back")
		check(game.mode=="ferris" and not paused,"Продолжение фотографии на высоте")
		for i in 180:
			if game.mode=="ferris":
				ride.step(.1)
		check(game.mode=="play" and not game.dinner.state.observation.ticket,"Возврат на землю")
		check(game.player.position==standing and game.player.visual.position.length()<.2,"Персонаж на месте")
		game.dinner.state.observation.ticket=true
		ride.board()
		check(ledger.balance("hero")==balance-Ride.PRICE,"Возврат по неиспользованному билету без повторной платы")
		ride.leave()
	var image:=Image.create(4,4,false,Image.FORMAT_RGB8)
	image.fill(Color("#41b2ad"))
	var data:=image.save_jpg_to_buffer()
	var state:Dictionary=game.dinner.state
	check(not Book.submit(state,ledger,"free",data) and Book.total(state)==0,"Свободный снимок не заменяет задание")
	var before:int=ledger.balance("hero")
	for id:String in Book.CARDS:
		Book.submit(state,ledger,id,data)
	check(Book.total(state)==6 and ledger.balance("hero")==before+Book.PAY,"Шесть заданий с одним гонораром")
	check(not Book.submit(state,ledger,"pier",data) and ledger.balance("hero")==before+Book.PAY,"Повторный кадр хранится без повторной оплаты")
	game._save()
	record=memory.load_latest()
	var copy:=Archive.unpack(Archive.archive(record))
	check(not copy.is_empty() and Book.total(copy.dinner)==6,"Перенос коллекции вместе с партией")
	game.saved=record
	game._resume()
	check(game.album.count_cards()==6,"Альбом после загрузки")
	game.album.gallery()
	check(game.album.thumbs.size()==7,"Миниатюры всех сюжетов")
	game.album._do("back")
	game._begin(false)
	check(game.friday.region==null and game.friday.week==null and not game.friday.active and game.album.thumbs.is_empty(),"Отдельный ужин не подмешивает состояние кампании")
	check(not Archive.unpack(Archive.archive(memory.load_latest())).is_empty(),"Ужин открывается из файла")
	game.queue_free()
	await process_frame
	await process_frame
	print("POSTCARDS ",count," проверок, ошибок ",failed)
	quit(int(failed>0))
