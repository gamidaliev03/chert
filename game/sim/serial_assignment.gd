extends RefCounted

# Each edition has two possible physical outcomes. The reporter at the scene
# publishes what the player actually did, including the embarrassing version.
# Rows: mechanics, prop, action at the event, honest target, scam target,
# eyewitness on success, eyewitness on a prank, local course, reversed layout.
const EDITIONS := {
	"brod": ["road", "bus", "Развезти выпускников", "К подъездам", "На смену",
		"— Жена с окна орала «возьми хлеб». Первый раз в жизни я был рад это слышать.",
		"— Диспетчер говорит, давно у него на семь утра не было такой явки.", 0, false],
	"lipki": ["tray", "bath", "Поймать ковши для парилки", "Ковши воды", "Колодки",
		"— Послушали море. Семён даже надел часы, чтобы знать, когда отлив.",
		"— Чайник свистнул. Семён на всякий случай уступил ему место.", 2, true],
	"klyuchi": ["magnet", "bottle", "Разыграть приз водокачки", "Кружка бабушки", "Твой кран",
		"— Я бабушке уже счётчик зачехлил. Она теперь с клумбой разговаривает.",
		"— Позвонили на квартиру в Брод. Там никто не живёт, только капает.", 1, false],
	"zavodskoe": ["road", "bus", "Докатить автобус до трибун", "Почётная стоянка", "Платный круг",
		"— Машина сорок лет ходила мимо дома. Сегодня остановилась. Батя вышел в тапочках.",
		"— Второй круг пошёл лучше. Легче толкать, когда пассажиры тоже снаружи.", 2, true],
	"yar": ["river", "scales", "Доставить улов судье", "На взвешивание", "За термосом",
		"— Судья встал на лыжи, взвесился с рыбой и без. Оказывается, честно можно и так.",
		"— С утра кубок стоит у буфетчицы. Она просит взвесить ещё две котлеты.", 0, false],
	"berezovka": ["tray", "mushroom", "Подхватить грибы у весов", "Лисички", "Пустые вёдра",
		"— Девчонке дали корзину, медаль и разрешили наконец поспать.",
		"— У ведра теперь своя полка. Всё лето экспонат, в сентябре картошку копать.", 1, false],
	"krutoy_log": ["tray", "glass", "Разнести свадебный тост", "Бокалы", "Домофоны",
		"— Вальс кончился, а отец невесты ещё полчаса просил оставить как есть.",
		"— Трубку снял весь первый подъезд. Участковый поздравил и попросил дать поспать.", 3, true],
	"plotina": ["magnet", "badge", "Поработать у лебёдки", "Звезда смены", "Твой пропуск",
		"— Он расправил воротник и первый раз за тридцать лет разрешил себя снять.",
		"— Старик надел твою фотографию на проходной поверх своей. Предложил ночевать вместо него.", 3, true],
	"plyos": ["road", "cabin", "Подвести кабинку к платформе", "На подъём", "Второй спуск",
		"— Собака осталась на станции. У неё сезонный, просто сегодня выходной.",
		"— Туристы нашли внизу ещё один низ. Пишут оттуда открытки.", 1, true],
	"vyselki": ["magnet", "orbit", "Выловить небесное тело", "Красный карлик", "Звезда «Артём»",
		"— Когда погасили свет, у одного мальчишки от восторга загорелась вторая звезда. На кроссовке.",
		"— По ведомости теперь одно созвездие Артёмов. А по небу всё ещё Медведица.", 2, false],
	"gorki": ["magnet", "keys", "Разобрать ключи мастерской", "Ключи от дома", "Ключи от сарая",
		"— Всем подошло с первого раза. Соседи впервые разошлись по своим квартирам.",
		"— В сарае уже выбрали старшего по дому. Хозяина просили не мешать.", 0, true],
	"podnozhye": ["tray", "soup", "Собрать обед для смены", "Рыба", "Кипяток",
		"— Мы уху по вызовам в термосах увезли. На следующий день три термоса вернулись с пирожками.",
		"— Дежурный расписался за обед. Строку для отзыва слегка намочил.", 0, false],
	"tumannyi_log": ["road", "van", "Проверить звук на ходу", "К колонкам", "К телефону",
		"— Радио играет в обе двери. Машину теперь можно продавать по половине.",
		"— У покупателя при левом повороте всё ещё занято.", 4, false],
	"kamyshi": ["river", "ferry", "Провести первый паром", "В первый класс", "В багаж",
		"— Кондуктор вынес рыбе билет в блюдце. До самого берега никто не бубнил про задержку.",
		"— Рыба обратно поплыла сама. Бумагу о возмещении оставила у трапа.", 1, true],
	"torfyanoe": ["road", "rail", "Вернуть тепловоз на перрон", "Третья платформа", "Твой пьедестал",
		"— Успели до обеда. Впервые с тех пор, как тут проложили рельсы.",
		"— Машинист вернулся пешком, чтобы хоть второе место взять.", 3, false],
	"olkhovka": ["road", "van", "Подогнать сцену на колёсах", "К будке сторожа", "К сигнализации",
		"— После верхней ноты стекло в будке наконец встало на место.",
		"— Я теперь будильник не ставлю. К семи сосед открывает машину.", 5, true],
	"bereg": ["tray", "vote", "Разобрать заявки делегатов", "Карточки", "Бутерброды",
		"— Мэр пересчитал людей, я пересчитал колбасу. Результаты совпали.",
		"— Провели повторное голосование. Один избиратель был съеден ещё до подсчёта.", 4, true],
	"sad": ["magnet", "flower", "Поставить цветок на пьедестал", "Живой цветок", "Пальма из пластика",
		"— До закрытия выставки у победителя распустился второй. Отдельный диплом пришлось печатать.",
		"— Её утром полили, а на дне горшка всплыла инструкция по сборке.", 4, false],
	"bukhta": ["river", "camera", "Привезти обед морякам", "К рыбакам", "В фотосалон",
		"— Один загадывал желание, второй резал лимон. Спасибо, что не опоздал ещё на год.",
		"— Фотографию разделили поровну. И никто не спорил, кому голова.", 2, true],
	"kosa": ["river", "paper", "Выйти в последний рейс", "На стоянку", "За газетчиком",
		"— Вовремя забрал нас. Я впервые прочёл выпуск в день, который написан на обложке.",
		"— Четвёртый круг записали как выездную подписку. На пятый с собой берём хлеб.", 3, false],
}

const ROAD := "road"
const RIVER := "river"
const MAGNET := "magnet"
const TRAY := "tray"
const STEP := 1. / 120.
const BANK := 9.2
const RUNWAY := 9.5
const HAND := 7.2
const CABLE := 2.75
const FEE := 450
const BONUS := 200
const POOL := "editor_photos"

var id: String
var issue: int
var mode: String
var prop: String
var course: int
var mirror: bool
var title: String
var targets: Array[String] = []
var stage := "ready"
var elapsed := 0.
var result := -1
var x := 0.
var speed := 0.
var rotation := 0.
var brake := false
var timer := 0.
var score := [0, 0]
var event := 0
var note := ""
var note_left := 0.
var hits := 0
var attempts := 0
var gates := []
var bump := 0.
var progress := 0.
var swing := 0.
var spin := 0.
var drop := 0.
var picked := -1
var fall := 0.
var order := 0
var impact_x := 0.
var _unused := 0.
var _hit_gate := -1
var _start := .0
var _end := .0


func _init(town: String, number := 1) -> void:
	id = town
	issue = number
	var config: Array = EDITIONS[town]
	mode = str(config[0])
	prop = str(config[1])
	title = str(config[2])
	targets.assign([config[3], config[4]])
	course = int(config[7])
	mirror = bool(config[8])
	reset()


func reset() -> void:
	stage = "ready"
	elapsed = 0.
	_unused = 0.
	result = -1
	speed = 0.
	brake = false
	x = -7.75 if mode == ROAD else 0.
	rotation = 0.
	timer = 0.
	event = 0
	note = ""
	note_left = 0.
	hits = 0
	attempts = 0
	bump = 0.
	progress = 0.
	swing = .0
	spin = .0
	drop = 0.
	picked = -1
	_hit_gate = -1
	fall = .0
	order = 0
	impact_x = 0.
	score = [0, 0]
	gates.clear()
	if mode == RIVER:
		# World X and distance downriver, objects have a non-zero radius.
		for i in 3:
			var side := -1. if posmod(course + i, 2) == 0 else 1.
			gates.append(Vector2(side * (1.55 + .27 * posmod(i + course, 3)), 1.55 + 2.35*i))
	if mode == TRAY:
		_throw()


func quote() -> String:
	return "" if result < 0 else str(EDITIONS[id][5 + result])


func target(side: int) -> float:
	var sign_x := 1. if (side == 0) == mirror else -1.
	match mode:
		ROAD:
			return sign_x * (3.48 + .32 * posmod(course + side, 3)) + 1.13
		RIVER:
			return sign_x * (3.35 + .37 * posmod(course + side, 3))
		MAGNET:
			return sign_x * (3.06 + .35 * posmod(course, 3)) + .72 * sin(elapsed * (.78 + course*.092) + side*PI + course)
		TRAY:
			return sign_x * 3.24
	return 0.


func zone(at: float, radius: float) -> int:
	for i in 2:
		if absf(at-target(i)) <= radius:
			return i
	return -1


func action(down: bool) -> void:
	if result >= 0:
		return
	brake = down
	if down:
		if stage == "ready":
			stage = "play"
		if mode == MAGNET and stage == "play":
			stage = "down"
			timer = 0.
			attempts += 1


func tick(delta: float, steer: float) -> void:
	if stage == "ready" and absf(steer) > .1:
		stage = "play"
	if result >= 0 or stage == "ready":
		return
	# Reproduce the same inertia, impacts and captures at 20 and 120 Hz.
	# Don't run a whole lost minute when a browser tab wakes up.
	_unused += clampf(delta, 0., .25)
	while _unused + .00000001 >= STEP and result < 0:
		_unused -= STEP
		elapsed += STEP
		note_left = maxf(0., note_left - STEP)
		bump = maxf(0., bump - STEP)
		var input := clampf(steer, -1., 1.)
		match mode:
			ROAD:
				_road(input)
			RIVER:
				_river(input)
			MAGNET:
				_magnet(input)
			TRAY:
				_tray(input)


func _move(force: float, friction: float, cap: float, edge: float) -> void:
	speed = clampf(speed + force * STEP, -cap, cap)
	speed = move_toward(speed, 0., friction * STEP)
	x += speed * STEP
	if absf(x) > edge:
		x = clampf(x, -edge, edge)
		speed *= -.13
		bump = .28


func _road(input: float) -> void:
	var old := x
	_move(0. if brake else input * 7.2, 18. if brake else 1.6 + absf(speed)*.55, 5.2 + .12*course, BANK-1.35)
	rotation += (x-old) / .335
	var side := zone(x, 1.36)
	if side >= 0 and absf(speed) < .32:
		timer += STEP
		if timer >= .46:
			_land(side)
	else:
		timer = 0.


func flow() -> float:
	return 2.18*sin(.92*elapsed+.74*course) + .73*cos(progress*2.)


func _river(input: float) -> void:
	_move(flow() + 11.3*input - 1.73*speed, 5.9 if brake else .0, 4.85, HAND)
	progress = minf(RUNWAY, progress + STEP * (.48 if brake else 1.6 + .10*course))
	for i in gates.size():
		var gate: Vector2 = gates[i]
		if i != _hit_gate and gate.distance_to(Vector2(x, progress)) < 1.12:
			_hit_gate = i
			speed = -3.55 if x < gate.x else 3.55
			progress = maxf(.0, progress - .85)
			bump = .65
			hits += 1
			_say("Задел буёк. Капитан записал", .72)
	if progress >= RUNWAY:
		var side := zone(x, 1.68)
		if side >= 0 and absf(speed) < 1.25:
			timer += STEP
			if timer > .32:
				_land(side)
		else:
			timer = 0.
			if note_left <= 0.:
				_say("Выбери причал и притормози", 1.4)


func magnet_head() -> float:
	return x + CABLE * sin(swing)


func reach() -> float:
	return minf(1.47, .91 + .10 * maxi(0, attempts-1))


func _magnet(input: float) -> void:
	var old := speed
	var active := stage == "play"
	_move(8.8 * input if active else 0., 2.0 + absf(speed)*1.20 if active else 16., 4.4, HAND)
	var acceleration := (speed - old)/STEP
	var torque := (-17.4 * sin(swing) - acceleration * cos(swing)) / CABLE
	spin += (torque - (1.85 if active else 2.56) * spin) * STEP
	swing = clampf(swing + spin*STEP, -.62, .62)
	if stage == "down":
		timer = minf(1., timer + STEP/.53)
		drop = smoothstep(0., 1., timer)
		if timer >= 1.:
			picked = zone(magnet_head(), reach())
			stage = "up"
			if picked < 0:
				_say("Мимо. Магнит стал сильнее", 1.2)
	elif stage == "up":
		timer = maxf(0., timer - STEP/.63)
		drop = smoothstep(0., 1., timer)
		if timer <= 0.:
			if picked >= 0:
				_land(picked)
			else:
				stage = "play"


func parcel() -> int:
	return posmod(order + course, 2)


func flight_time() -> float:
	return 1.45 - .065*course


func _throw() -> void:
	var i := parcel()
	_start = target(i) + .98 * sin(1.4 * order + course)
	_end = target(i) + 1.20 * cos(.89 * order + course*2.)
	fall = -.28


func item_x() -> float:
	return lerpf(_start, _end, clampf(fall/flight_time(), 0., 1.))


func item_height() -> float:
	var t := clampf(fall/flight_time(), 0., 1.)
	return 4.8 + 1.1*t - 5.9*t*t


func _tray(input: float) -> void:
	_move(0. if brake else 24. * input, 32. if brake else 8.4 + absf(speed)*.78, 8.05, HAND)
	fall += STEP
	if fall >= flight_time():
		impact_x = _end
		attempts += 1
		var i := parcel()
		if absf(x - _end) <= minf(2.26, 1.57 + .14 * (attempts-hits)):
			score[i] += 1
			bump = .23
			hits += 1
			_say("Поймал · " + targets[i], .96)
			if score[i] >= 2:
				_land(i)
				return
		else:
			_say("Пролетело. Смотри на тень", .85)
		order += 1
		_throw()


func _say(line: String, length: float) -> void:
	note = line
	note_left = length
	event += 1


func _land(side: int) -> void:
	result = side
	stage = "done"
	speed = 0.
	brake = false
	_say(targets[side], 1.4)
