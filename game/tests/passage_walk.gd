extends "res://tests/throughline_walk.gd"

# Slow integration test. Add -- surprise / together / alone / picnic / skim.
# The same title, Friday, checkpoints, walking, regular buses and endings as
# throughline_walk, driven by gestures rather than the conversation buttons.
const Controls := preload("res://tests/passage_controls.gd")
var controls := Controls.new(self)
var route_pending := ""


func _act(id: String) -> bool:
	if game.panel!="serial_talk":
		_check(false,"Ожидалась живая сцена "+id)
		return false
	if not controls.play(id,false):
		return false
	_check(serial.rules.data.get("hands",{}).has(id),"Записан результат "+id)
	return true


func _choose(caption: String) -> bool:
	if game.panel=="serial_routes" and game.mode=="passage":
		for id: String in serial.rules.route_ids():
			if str(serial.rules.Story.ROUTES[id][0])==caption:
				if not controls.play(id,true):
					return false
				route_pending=id
				return true
	if caption=="Проложить маршрут" and not route_pending.is_empty():
		var selected: bool = serial.rules.data.selected==route_pending and game.mode=="play"
		_check(selected,"Метка на карте "+route_pending)
		route_pending=""
		return selected
	return super._choose(caption)


func _run_episode() -> void:
	await super._run_episode()
	if failures:
		return
	_check(controls.moves>15,"Больше 15 игровых решений")
	_check(serial.rules.data.hands.has("horn" if ending not in ["skim","picnic"] else ending),"Запись финала")
	print(controls.summary())
