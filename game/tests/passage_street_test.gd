extends "res://tests/serial_play_test.gd"

# Delivery and three posters. The shopkeeper and the neighbours are the
# actual SerialCast residents. Passing the gate consumes no extra button.
var frames:=0


func _run_episode() -> void:
	for id in ["promise","list","sweep","usual"]:
		if not await _act(id):
			return
	if not await _gate(-1):
		return
	_check(serial.rules.data.phase=="split","Коробку приняли")
	for id in ["fair","walk"]:
		if not await _act(id):
			return
	for j in 3:
		if not await _gate(j):
			return
		_check(serial.rules.data.flags.posted==j+1,"Зарегистрирована афиша")
	_check(serial.rules.data.phase=="chairs","Открыты стулья у Тимура")
	print("Лавка и три афиши · %d кадров" % frames)


func _gate(n: int) -> bool:
	await _visit()
	var mark:Dictionary=serial._scene()
	var name_id:=str(mark.speaker)
	var person:=serial.cast.cast.get(name_id) as Node3D
	if not is_instance_valid(person):
		_check(false,"Нет участника "+name_id)
		return false
	var display:=serial.cast.pennant as Node3D
	_check(is_instance_valid(display) and display.has_node("Target"),"Стенд "+name_id)
	var start:String=serial.rules.stamp()
	if n<0:
		world._run_task()
	serial.update(.1)
	var effect=serial.street
	if effect.status!="flying" or effect.index!=n or effect.actor!=person or effect.root!=display:
		_check(false,"Передача «"+name_id+"» · "+effect.status)
		return false
	var key:String=serial.rules.stamp()
	var cash:int=serial.rules.cash()
	var initial:Vector3=effect.token.position
	_check(key!=start,"Прохождение засчитано сразу "+name_id)
	_check(not serial.cast.cast.has(name_id),"Сосед не раздвоился "+name_id)
	_check(serial.cast.retiring==name_id,"Сосед удержан на сцене "+name_id)
	var seen:={}
	var moved:=false
	for i in 185:
		frames+=1
		serial.update(1./60.)
		seen[effect.status]=true
		if not is_instance_valid(effect.token):
			_check(false,"Пропал предмет "+name_id)
			return false
		var pos:Vector3=effect.token.position
		moved=moved or pos.distance_squared_to(initial)>.03
		_check(pos.is_finite(),"Движение "+name_id)
		_check(serial.rules.stamp()==key and cash==serial.rules.cash(),"Однократная выплата "+name_id)
	_check(moved and seen.has("catch") and seen.has("done"),"Видна передача "+name_id+" "+str(seen))
	if n<0:
		_check(effect.needle.rotation.z<.0 and effect.token.visible,"Стрелка весов и коробка")
	else:
		_check(seen.has("unroll") and effect.cover.visible and not effect.token.visible and effect.cover.scale.y>.985,"Афиша раскрылась")
	game.player.position+=Vector3(69.,.0,.0)
	serial.update(1./60.)
	_check(serial.cast.retiring.is_empty() and effect.status.is_empty(),"Уход без лишнего персонажа")
	await process_frame
	_check(not is_instance_valid(person) and not is_instance_valid(display),"Реквизит освобождён")
	return true
