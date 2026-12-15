extends "res://tests/serial_play_test.gd"

## All scene changes use the shipped keyboard and pointer handlers. MemorySlot
## is isolated from both the saved game and editor settings.
const Controls := preload("res://tests/passage_controls.gd")
var controls := Controls.new(self)
var routes := {}


func _run_episode() -> void:
	await super._run_episode()
	_check(routes.size()==7,"Поставлены все семь маршрутных меток")
	_check(controls.touch_rounds>8,"Больше восьми сцен с жестами")
	print(controls.summary())


func _choose_route(id: String) -> void:
	if game.panel!="serial_routes":
		serial._routes()
	if controls.play(id,true):
		routes[id]=true
	_check(serial.rules.data.selected==id and game.mode=="play","Живая метка на карте "+id)


func _act(id: String) -> bool:
	if game.panel!="serial_talk":
		await _visit()
		if not str(game.context).begins_with("serial/"):
			_check(false,"До "+id+" найдено "+game.context)
			return false
		game._act()
	if not controls.play(id,false):
		return false
	_check(serial.rules.data.get("hands",{}).has(id),"Записан результат "+id)
	return true
