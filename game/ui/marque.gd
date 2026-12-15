extends Control

# Наклонный леттеринг «ЧЁРТ». Размер задаётся родительским контейнером.
const LETTERS := [
	[0,19,22,19,22,48,25,53,40,53,40,19,63,19,63,101,40,101,40,73,14,73,4,67,0,58],
	[71,19,127,19,127,38,94,38,94,50,122,50,122,68,94,68,94,81,128,81,128,101,71,101],
	[136,19,178,19,192,24,199,35,199,59,191,70,177,74,159,74,159,101,136,101],
	[202,19,267,19,267,40,246,40,246,101,223,101,223,40,202,40],
	[78,-4,96,0,96,13,81,13,77,6],
	[105,0,124,-4,125,6,120,13,105,13],
]
const BOWL := [159,38,173,38,177,42,177,52,173,56,159,56]

func _poly(row: Array, offset: Vector2, color: Color) -> void:
	var verts := PackedVector2Array()
	for i in range(0,row.size(),2):
		verts.append(Vector2(row[i] + (100.0-row[i+1])*.112,row[i+1]-row[i]*.043)+offset)
	draw_colored_polygon(verts,color)

func _draw() -> void:
	var s := minf(size.x / 280.0, size.y / 128.0)
	draw_set_transform(Vector2(0, 13.0*s),0,Vector2.ONE*s)
	for offset in [Vector2(-2,8),Vector2(-1.4,5),Vector2.ZERO]:
		for row in LETTERS:
			_poly(row,offset,Color("#101b24") if offset.y>6 else (Color("#ee5838") if offset.y>0 else Color("#fff0c6")))
	_poly(BOWL,Vector2.ZERO,Color("#0d282e"))

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
