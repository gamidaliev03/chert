extends RefCounted

const SITE := "mfo_plyos"
const TITLE := "БыстроГрош у Борьки"
const DESK := Vector3(-1.72, .05, .07)
const SHELF := Vector3(-2.56, .05, 1.61)
const DROP := Vector3(-2.63, .05, 3.88)
const BORIS := Vector3(-1.74, .05, -2.05)
const INK := Color("#32484a")
const CREAM := Color("#ebdcaf")
const PLUM := Color("#74393f")
const GOLD := Color("#bf9a4e")


static func build(builder, room: Node3D, label: Callable) -> void:
	builder.box(Vector3(-1.75, .49, -1.10), Vector3(1.81, .98, .67), 3, PLUM, 1.5, true)
	builder.box(Vector3(-1.75, 1.03, -1.10), Vector3(1.93, .1, .79), 3, CREAM)
	builder.box(Vector3(-1.23, 1.20, -1.21), Vector3(.37, .27, .10), 4, INK)
	builder.box(Vector3(-1.23, 1.13, -1.14), Vector3(.44, .055, .27), 4, INK)
	for i in 3:
		builder.box(Vector3(-2.18, 1.10 + i * .02, -1.08), Vector3(.34, .023, .25), 0, CREAM)
	builder.box(Vector3(-1.77, 2.1, -2.94), Vector3(2.63, .66, .07), 4, PLUM)
	label.call(room, "БЫСТРОГРОШ У БОРЬКИ", Vector3(-1.77, 2.12, -2.895), .0041)
	label.call(room, "ПРИЁМ  07–17", Vector3(-1.77, 1.88, -2.895), .0037)
	builder.box(Vector3(-3.22, .47, 1.33), Vector3(.59, .94, 1.52), 3, INK, 1., true)
	for i in 3:
		builder.box(
			Vector3(-3.20, 1.15, .86 + i * .46),
			Vector3(.46, .39, .37),
			3,
			[CREAM, GOLD, PLUM][i],
			1.
		)
		builder.box(Vector3(-2.965, 1.16, .86 + i * .46), Vector3(.012, .09, .15), 0, CREAM)
	builder.box(Vector3(-2.70, 1.35, 3.22), Vector3(.67, .88, .18), 4, PLUM)
	builder.box(Vector3(-2.70, 1.55, 3.32), Vector3(.47, .065, .02), 4, INK)
	builder.box(Vector3(-2.60, 2.28, 3.20), Vector3(1.70, .34, .07), 4, PLUM)
	label.call(room, "БЫСТРОГРОШ  ·  7–17", Vector3(-2.60, 2.28, 3.245), .0035)
	label.call(room, "ИСХОДЯЩИЕ", Vector3(-2.70, 1.34, 3.325), .0029)
