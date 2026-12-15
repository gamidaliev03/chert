extends RefCounted

const Exchange := preload("res://core/correspondent/exchange.gd")


static func open(serial, scene: Dictionary, who: String, line: String, rows: Array) -> bool:
	if not scene.get("tour",false) or scene.get("public",false) or rows.is_empty():
		return false
	var speaker: Node3D = serial.cast.cast.get(scene.speaker)
	if not is_instance_valid(speaker) or not is_instance_valid(serial.game.player.visual):
		return false
	var job: Dictionary = serial.tour.data.jobs[scene.town]
	if job.phase not in ["desk","show","return","credit","deal"]:
		return false
	var exchange := Exchange.new()
	exchange.enter(serial, scene, speaker, who, line, rows)
	return true


static func prop(serial) -> String:
	var old := str(serial.tour.prop())
	if old.is_empty():
		return ""
	var actor := serial.game.player.visual as Node3D
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return old
	var socket := actor.find_child("HeldProp",true,false) as Node3D
	if not socket or not actor.has_method("hold"):
		return old
	var town := str(serial.tour.town())
	var kind := "paper_loan/" + town
	actor.call("hold",kind)
	if not socket.has_node("ReporterLoan"):
		var loan := preload("res://core/correspondent/carry.gd").new()
		loan.install(actor,socket,town,bool(serial.game.hud.reduced))
	return kind
