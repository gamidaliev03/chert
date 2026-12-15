extends SceneTree

const Archive := preload("res://core/portable.gd")
const Dinner := preload("res://sim/dinner.gd")
const Wallet := preload("res://sim/ledger.gd")
const Slot := preload("res://core/slot.gd")
var faults:=0
var checks:=0


func check(ok:bool,condition:String) -> void:
	checks+=1
	if not ok:
		push_error(condition)
		faults+=1


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var food:=Dinner.new()
	food.state.run_id="test-10"
	var ledger:=Wallet.new(food.state)
	var data:={"dinner":food.state,"hero":[1.,.03,2.],"minutes":1080.,"car":[8.,.0,13.],"heading":.0,"friday":{"campaign_mode":false}}
	var encoded:=Archive.archive(data)
	check(not Archive.unpack(encoded).is_empty(),"Локальный перенос старого ужина")
	check(Archive.unpack(encoded.left(418)).is_empty(),"Обрезанный файл")
	check(Archive.unpack(encoded.replace("test-10","test-11")).is_empty(),"Изменение без пересчёта контрольной суммы")
	check(Archive.unpack(encoded.replace("brod-1","brod-3")).is_empty(),"Несовместимый формат")
	check(Archive.unpack("Пустой файл").is_empty(),"Постороннее содержимое")
	for fields:Array in [["hero",[]],["car",["a",3.,1.]],["hero",[10000000.,.0,3.]],["heading",null],["minutes","полдень"],["driving", "нет"],["friday",0],["fleet",[]],["car_state",""]]:
		var damaged:=data.duplicate(true)
		damaged[fields[0]]=fields[1]
		check(Archive.unpack(Archive.archive(damaged)).is_empty(),"Проверка поля "+fields[0])
	for fields:Array in [["day",0],["card",[]],["cash",-1],["memories",{}],["relations",null],["events",12],["inside",0],["postcards",{"free":{}}],["observation",{"ticket":1}],["race_tapes",[]],["race_tapes",{"2":{"version":1,"splits":"вчера"}}],["race_rival","вкл"],["street_records",{"1":{"medal":21}}],["street_records",{"10":{}}],["photo_fee","да"],["postcards",{"wrong":{"image":"/9j/"}}]]:
		var damaged:=data.duplicate(true)
		damaged.dinner[fields[0]]=fields[1]
		check(Archive.unpack(Archive.archive(damaged)).is_empty(),"Проверка поля ужина "+fields[0])
	var wrong:=data.duplicate(true)
	wrong.friday.campaign_mode=true
	check(Archive.unpack(Archive.archive(wrong)).is_empty(),"Кампания требует собственных данных")
	var writer:=Slot.new()
	var tab:=Slot.new()
	var file:="user://transfer_case_%s_"%Crypto.new().generate_random_bytes(8).hex_encode()
	writer.file_prefix=file
	tab.file_prefix=file
	writer.allow_replacement()
	check(writer.write(data),"Первая запись")
	var outdated:=tab.load_latest()
	check(ledger.transfer("hero","jobs",60,"ice_cream"),"Покупка")
	check(writer.write(data),"Вторая запись")
	check(not tab.write(outdated),"Устаревшая вкладка не затирает покупку")
	check(tab.load_latest().dinner.cash==2940,"У второго читателя актуальная запись")
	var corrupt:=FileAccess.open(file+str(writer.slot_index)+".json",FileAccess.WRITE)
	corrupt.store_string("{}")
	corrupt.close()
	check(tab.load_latest().dinner.cash==3000,"Восстановление обычного снимка из резерва")
	for id:String in ["0","1","guard"]:
		DirAccess.remove_absolute(file+id+".json")
	print("PORTABLE ",checks," проверок, ошибок ",faults)
	quit(int(faults>0))
