extends SceneTree

const Witnesses := preload("res://sim/street_witnesses.gd")
const Senses := preload("res://sim/street_senses.gd")
var failures := 0


func _initialize() -> void:
	var save := {}
	var memory := Witnesses.new(save)
	_check(Witnesses.valid({}) and not Witnesses.valid([]), "Старая запись без наблюдений")
	_check(memory.remember("rita", "theft", "lekha", 540, true), "Первое свидетельство")
	_check(not memory.remember("rita", "theft", "lekha", 540, true), "Дубль события")
	_check(memory.tell("rita", "sanya", 545), "Передача знакомому")
	_check(memory.recall("sanya", 550).get("source") == "rita", "Источник слуха")
	_check(not memory.tell("sanya", "timur", 555), "Слух из третьих рук")
	memory.remember("rita", "return", "sanya", 550, true)
	_check(memory.recall("rita", 555).get("kind") == "theft", "Вещь вернули другому")
	memory.remember("rita", "return", "lekha", 560, true)
	_check(memory.recall("rita", 563).get("kind") == "return", "Возврат законному владельцу")
	_check(memory.tell("rita", "sanya", 565), "Сосед узнаёт о возврате")
	_check(memory.recall("sanya", 570).get("kind") == "return", "Слух об исправлении")
	memory.remember("timur", "car_theft", "sanya", 600, true)
	memory.remember("timur", "return", "sanya", 600, true)
	_check(memory.recall("timur", 600).get("kind") == "return", "Возврат в ту же минуту")
	memory.remember("timur", "car_theft", "sanya", 600, true)
	_check(memory.recall("timur", 600).get("kind") == "car_theft", "Повторная пропажа в ту же минуту")
	_check(memory.recall("timur", 600 + 3 * 1440).is_empty(), "Угасание неприятной памяти")
	memory.remember("lekha", "car_theft", "rita", 610, false)
	_check(not memory.tell("lekha", "sanya", 620), "Не узнал человека и не обвиняет его")
	memory.remember("olya", "near_miss", "", 800, true)
	_check(memory.recall("olya", 981).is_empty(), "Короткая обида после опасного манёвра")
	for n in 7:
		memory.remember("boss", "theft", "name.%s" % n, n, true)
	_check(memory.records.boss.notes.size() == Witnesses.LIMIT, "Память ограничена")
	_check(memory.received("olya", 920) == 1 and memory.received("olya", 921) == 2, "Две передачи")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(save))
	_check(Witnesses.valid(restored.street_witnesses), "Запись после JSON")
	_check(Witnesses.new(restored).passes("olya") == 2, "Продолжение игры")
	for invalid in ["пусто", -1, 1.5, 10000, INF, NAN]:
		restored.street_witnesses.olya.passes = invalid
		_check(not Witnesses.valid(restored.street_witnesses), "Неверное число передач")
	restored.street_witnesses.olya.passes = 2
	for field in ["minute", "kind", "source", "known", "owner"]:
		var bad := restored.duplicate(true)
		bad.street_witnesses.olya.notes[0][field] = []
		_check(not Witnesses.valid(bad.street_witnesses), "Испорченное поле %s" % field)
	var ahead := Vector3.FORWARD * 10.
	_check(Senses.vision(ahead, Vector3.FORWARD, Senses.daylight(720, false), 1., false), "Полдень")
	_check(not Senses.vision(ahead, Vector3.FORWARD, Senses.daylight(30, false), 1., false), "Темнота")
	_check(not Senses.vision(ahead, Vector3.BACK, 1., 1., false), "За спиной")
	_check(Senses.resolve("rita", {}, "rita", false) == 1., "Владелец защищает своё")
	if failures == 0:
		print("Свидетели · поле зрения, память, один пересказ, возврат, угасание и сериализация.")
	quit(int(failures > 0))


func _check(ok: bool, detail: String) -> void:
	if not ok:
		push_error(detail)
		failures += 1
