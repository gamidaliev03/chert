extends "res://tests/serial_walk.gd"

# Independent starts, including both sides of the bus co-ordination point,
# the corner inside the covered market, the shopping centre, and the precinct.
# godot --headless --fixed-fps 60 --path game --script res://tests/serial_corners.gd
const STARTS := {
	"reveal": [
		Vector3(2.23, .15, 36.), Vector3(1.72, .01, 36.2),
		Vector3(2.55, .02, 32.83), Vector3(4.72, .01, 33.07),
		Vector3(15.2, .08, 36.1), Vector3(28.77, .01, 59.46),
		Vector3(15.7, .10, 63.5), Vector3(2.42, .12, 62.2),
		Vector3(1.5, .12, 35.25), Vector3(36., .14, 126.),
	],
	"report": [Vector3(36.2, .06, 125.8), Vector3(27.5, .07, 63.4)],
	"home": [Vector3(25.4, .02, 96.2)],
	"pickup": [Vector3(27.6, .02, 63.1)],
}


func _run_episode() -> void:
	for phase: String in STARTS:
		serial.rules.data.phase = phase
		serial.rules.data.revision += 1
		for start: Vector3 in STARTS[phase]:
			print("Выход · ", start, " → ", serial._scene().site)
			game.player.global_position = start
			world.regions.follow(start, true)
			game.player.stop()
			game.footpath.reset()
			await physics_frame
			await physics_frame
			await _go(phase)
			await physics_frame
	print("Брод · %d кадров, %d тупиков" % [frames, failures])
