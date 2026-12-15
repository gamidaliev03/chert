extends Control

# Short, pausable games on the objects themselves. A caller can always back
# out to the conversation and choose a favour or a dishonest deal instead.
const FONT := preload("res://ui/fonts/GolosText.ttf")
const IVORY := Color("#f6e5ba")
const RUST := Color("#d84929")
const INK := Color("#182c34")
const CYAN := Color("#58ceb4")
const GOLD := Color("#ffb54c")
const MUTED := Color("#466069")
const SPEEDS := [1.0, 1.22, .88, 1.07]
const NOTES := [1.1, 1.85, 2.60, 3.15, 4.03]
const TITLES := {"crane": "Старая звезда", "print": "Двойной оттиск",
	"music": "Белая сторона", "fish": "Полный котелок"}
const BODY := {
	"crane": "Опусти магнит над красной звездой. Две соседние игрушки в счёт не идут.",
	"print": "Найди корешок с теми же отверстиями, что и на верхнем билете.",
	"music": "Нажимай в такт, когда нота в рамке. Хватит трёх из пяти.",
	"fish": "Подматывай, пока поплавок в светлой воде. Слишком частые рывки отпугнут рыбу.",
}
const HIT := {"crane": "Опустить магнит", "music": "В такт", "fish": "Подмотать"}
const GRID := [[0, 3, 5, 6, 10, 13], [1, 3, 6, 7, 8, 13], [1, 3, 6, 7, 10, 13]]
var mode := ""
var clock := 0.0
var flash := 0.0
var notice := ""
var picked: Array = []
var catches := 0
var tries := 0
var sound
var targets := [2, 0, 1]
var correct := 0
var latch := false
var solved := false
var drop := -1.0
var drop_x := 0.0
var _old_tick := -1
var _finish: Callable
var _goal := 0


func setup(kind: String, end: Callable, audio, serial: int) -> void:
	mode = kind
	_finish = end
	sound = audio
	custom_minimum_size = Vector2(280, 185)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_goal = posmod(serial + 2, 3)
	correct = targets.find(_goal)
	focus_mode = Control.FOCUS_NONE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if mode == "print" and event.position.y > 79:
			submit(clampi(floori(event.position.x / maxf(1, size.x) * 3), 0, 2))
		elif mode != "print":
			submit()
		accept_event()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if flash > 0.0:
		flash = maxf(0, flash - delta)
		if solved and flash <= 0.0 and _finish.is_valid():
			set_process(false)
			_finish.call()
			return
	if drop >= 0.0:
		drop += delta
		if drop > .42:
			drop = -1
			if absf(drop_x - .67) <= minf(.17, .103 + tries * .015):
				_done("Звезда твоя")
			else:
				_fail("Мимо. Магнит вернулся")
	elif not solved:
		clock += delta
		if mode == "music":
			for k in NOTES.size():
				if k > _old_tick and clock >= float(NOTES[k]):
					_old_tick = k
					sound.effect("brod_tick")
			if clock >= 4.75:
				clock = 0
				_old_tick = -1
				picked.clear()
				_fail("Ещё разок. Слушай щелчки")
		elif mode == "fish" and absf(_fish() - .50) > .24:
			latch = false
	queue_redraw()


func _arm() -> float:
	return .50 + .40 * sin(1.72 * clock - 1.09)


func _fish() -> float:
	return .50 + .38 * cos((clock + .04) * 2.97)


func submit(index := 0) -> void:
	if solved or not is_visible_in_tree() or drop >= 0.0:
		return
	match mode:
		"print":
			if index == correct:
				_done("Оттиски сошлись")
			else:
				if index not in picked:
					picked.append(index)
				_fail("Другой компостер")
		"crane":
			drop_x = _arm()
			drop = 0.0
			sound.effect("brod_flip")
		"fish":
			if latch:
				return
			if absf(_fish() - .50) <= minf(.23, .156 + tries * .018):
				latch = true
				catches += 1
				flash = .45
				notice = "Есть! Ещё один рывок"
				if catches >= 2:
					_done("Михалыч одобряет")
				else:
					sound.effect("brod_wet1")
			else:
				_fail("Подожди, пока войдёт в свет")
		"music":
			for k in NOTES.size():
				if absf(float(NOTES[k]) - clock) <= minf(.30, .198 + .015 * tries) and k not in picked:
					picked.append(k)
					if picked.size() >= 3:
						_done("Запись пошла в зал")
					else:
						flash = .31
						notice = "В такт"
						sound.effect("brod_choose")
					return
			flash = .22
			notice = "Мимо доли"


func _fail(text: String) -> void:
	tries += 1
	flash = .75
	notice = text
	sound.effect("brod_flip")


func _done(text: String) -> void:
	solved = true
	flash = .68
	notice = text
	sound.effect("brod_earn")


func _draw() -> void:
	var w := size.x
	if w < 10:
		return
	draw_rect(Rect2(0, 0, w, 181), INK)
	draw_rect(Rect2(1, 1, w-2, 179), MUTED, false, 1.0)
	for x: float in [9.,w-9.]:
		for y: float in [9.,172.]:
			draw_circle(Vector2(x,y), 2., MUTED)
	match mode:
		"crane": _machine(w)
		"print": _tickets(w)
		"fish": _river(w)
		"music": _record(w)
	if flash > 0.0:
		draw_rect(Rect2(16, 146, w-32, 27), INK)
		_caption(notice, 165, CYAN if solved else GOLD)
	elif mode != "print":
		var text := "Забросов · %d" % tries
		if mode == "music":
			text = "Попадания · %d из 3" % picked.size()
		elif mode == "fish":
			text = "Рывки · %d из 2" % catches
		_caption(text, 164, IVORY)


func _caption(text: String, y: float, shade: Color) -> void:
	draw_string(FONT, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, shade)


func _machine(w: float) -> void:
	var x := w * (drop_x if drop >= 0.0 else _arm())
	var progress := sin(PI * drop / .42) if drop >= 0.0 else 0.0
	var y := 53 + progress * 47
	draw_rect(Rect2(18, 19, w-36, 5), MUTED)
	for n in 16:
		draw_rect(Rect2(20+(w-40)*n/16., 22, 2, 7), GOLD if n%2 else IVORY)
	draw_line(Vector2(x, 21), Vector2(x, y), IVORY, 2.)
	draw_rect(Rect2(x-14, 15, 28, 12), GOLD)
	draw_rect(Rect2(x-16, y-6, 32, 12), CYAN)
	draw_rect(Rect2(x-14, y+6, 9, 4), IVORY)
	draw_rect(Rect2(x+5, y+6, 9, 4), IVORY)
	draw_rect(Rect2(18, 137, w-36, 4), MUTED)
	for i in [0.20, .44, .86]:
		draw_circle(Vector2(w*i, 121), 15, Color("#406779"))
		draw_arc(Vector2(w*i,121), 10, PI, 1.65*PI, 14, IVORY, 1.5)
	var star := PackedVector2Array()
	for i in 10:
		star.append(Vector2(w*.67, 119) + Vector2.UP.rotated(TAU*i/10.)*(20 if i%2 == 0 else 10))
	draw_colored_polygon(star, RUST)
	draw_circle(Vector2(w*.67,119), 4, GOLD)


func _tickets(w: float) -> void:
	_ticket(Vector2(w/2, 43), _goal, IVORY)
	for i: int in 3:
		var x := w * (i + .5) / 3.
		_ticket(Vector2(x, 112), int(targets[i]), MUTED if i in picked else CYAN)
		draw_string(FONT, Vector2(x-15,160), str(i+1), HORIZONTAL_ALIGNMENT_CENTER, 30, 15, IVORY)


func _ticket(at: Vector2, pattern: int, tint: Color) -> void:
	draw_rect(Rect2(at.x - 43, at.y - 26, 86, 52), tint)
	for i in 14:
		var p := at + Vector2((i%7-3)*10., 8. if i >= 7 else -8.)
		draw_circle(p, 3.2 if i in GRID[pattern] else 1., INK)
	for j in [-1,1]:
		draw_circle(at + Vector2(43*j,0), 4.5, INK)


func _river(w: float) -> void:
	draw_rect(Rect2(17, 28, w-34, 106), Color("#264553"))
	draw_rect(Rect2(w*.344, 28, w*.312, 106), Color("#508c85"))
	for i in 9:
		for j in 6:
			var x := 20 + (w-65) * (j + .32 + .28*sin(clock+float(i))) / 5.8
			draw_line(Vector2(x, 35 + 11*i), Vector2(x+16,35+11*i), Color(1,1,1,.27), 1.)
	var at := Vector2(_fish()*w, 85+5*sin(clock*6))
	draw_line(Vector2(w*.6, 7), at, IVORY, 1)
	draw_arc(at, 15+3*sin(6.*clock), 0, TAU, 30, Color(1,1,1,.55), 1)
	draw_rect(Rect2(at.x-4, at.y-28, 8, 29), IVORY)
	draw_rect(Rect2(at.x-4, at.y-28, 8, 12), RUST)
	draw_circle(at, 7, GOLD)


func _record(w: float) -> void:
	var center := Vector2(67, 76)
	draw_circle(center, 46, Color("#0e181c"))
	for i in 5:
		draw_arc(center, 21 + 5*i, .2, TAU, 48, MUTED, .8)
	draw_circle(center, 16, IVORY)
	draw_circle(center + Vector2.RIGHT.rotated(3.*clock)*8, 3, RUST)
	draw_circle(center, 2, INK)
	draw_line(Vector2(122, 76), Vector2(w-12,76), MUTED, 4)
	var goal := 151.
	draw_rect(Rect2(goal-15,54,30,44), GOLD, false, 2.)
	for k in NOTES.size():
		if k in picked:
			continue
		var x := goal + (float(NOTES[k])-clock) * 80
		if x > 118 and x < w-13:
			draw_circle(Vector2(x,76), 9., CYAN)
			draw_line(Vector2(x+8,76), Vector2(x+8,53), CYAN, 2.)
	draw_rect(Rect2(115,122,w-137,3), MUTED)
	draw_rect(Rect2(115,122,(w-137)*clampf(clock/4.75,0.,1.),3), IVORY)
