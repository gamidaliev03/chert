extends SceneTree

const Perception := preload("res://sim/perception.gd")


func _initialize() -> void:
	var front := Vector3(0, 0, -5)
	if Perception.evaluate(Vector3.ZERO, Vector3.FORWARD, front, Vector3.BACK, 1.0, true, false) != "recognized":
		_fail("Знакомого видно в лицо на пяти метрах.")
		return
	if Perception.evaluate(Vector3.ZERO, Vector3.FORWARD, front, Vector3.FORWARD, 1.0, true, false) != "noticed":
		_fail("Фигура со спины замечена, лицо скрыто.")
		return
	if Perception.evaluate(Vector3.ZERO, Vector3.FORWARD, front, Vector3.BACK, 1.0, false, false) != "hidden":
		_fail("Стена должна отсечь обнаружение.")
		return
	if Perception.evaluate(Vector3.ZERO, Vector3.FORWARD, Vector3(10, 0, -0.5), Vector3.BACK, 1.0, true, false) != "hidden":
		_fail("Человек за границей поля зрения.")
		return
	if Perception.evaluate(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -9), Vector3.BACK, 0.2, true, true) != "hidden":
		_fail("Присед в плохом свете меняет дальность.")
		return
	print("Видимость: 5 проверок прошли.")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
