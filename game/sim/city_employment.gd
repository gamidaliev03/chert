extends RefCounted

const Ledger := preload("res://sim/ledger.gd")

const DATA := {
	"brod": {"title":"Бродский авторемонт", "sign":"АВТОРЕМОНТ", "job":"ремонтный узел",
		"start":420, "end":900, "pay":320, "offset":Vector2(-310,274.45), "color":Color("#984e37"),
		"pickup":"Поднять ящик втулок", "drop":"Поставить на стенд", "cargo":"ящик втулок", "from":"ЗИП", "to":"СТЕНД",
		"line":"Втулки у стеллажа ЗИП. Отнеси на стенд, а то автобус у нас до весны пропишется."},
	"yar": {"title":"Рыбартель «Подлёдная»", "sign":"РЫБАРТЕЛЬ", "job":"холодный склад артели",
		"start":360, "end":840, "pay":360, "offset":Vector2(-55,9), "color":Color("#427e81"),
		"pickup":"Взять лоток утреннего улова", "drop":"Сдать лоток в ледник", "cargo":"лоток улова", "from":"УЛОВ", "to":"ЛЕДНИК",
		"line":"Утренний улов налево, ледник направо. Смотри, чайки уже считают себя пайщиками."},
	"plyos": {"title":"Перевальное ДРСУ", "sign":"ДРСУ · ПЕРЕВАЛ", "job":"пост дорожного хозяйства",
		"start":420, "end":960, "pay":350, "offset":Vector2(55,9), "color":Color("#ad672f"),
		"pickup":"Забрать сигнальный фонарь", "drop":"Установить у конусов", "cargo":"дорожный фонарь", "from":"ВЫДАЧА", "to":"ОБЪЕЗД",
		"line":"Возьми фонарь у выдачи и поставь к конусам. Табличку «объезд» уже третий раз объехали вместе со столбом."},
	"tumannyi_log": {"title":"Торфобаза «Малая колея»", "sign":"МАЛАЯ КОЛЕЯ", "job":"весовая торфобазы",
		"start":480, "end":960, "pay":330, "offset":Vector2(-65,9), "color":Color("#6f754d"),
		"pickup":"Забрать контрольную пробу", "drop":"Положить пробу на весы", "cargo":"контрольная проба", "from":"ПРОБЫ", "to":"ВЕСОВАЯ",
		"line":"Проба в жестянке у вагонетки. На весовую её. Пустую тару потом вычтут сами."},
	"bereg": {"title":"Портовое снабжение Куниса", "sign":"КУНИС · ПОРТСНАБ", "job":"портовое снабжение",
		"start":480, "end":1020, "pay":390, "offset":Vector2(70,9), "color":Color("#315c7a"),
		"pickup":"Взять корзину посуды", "drop":"Передать корзину на кухню", "cargo":"корзина посуды", "from":"ПРИЧАЛ", "to":"КУХНЯ",
		"line":"Посуда с причала нужна на кухне до обеда. Парусники на тарелках считай после смены."},
}

var state: Dictionary
var ledger: Ledger


func _init(shared: Dictionary) -> void:
	state = shared.get_or_add("city_employment", {"order": {}, "completed": {}})
	ledger = Ledger.new(shared)


static func is_open(town: String, minute: int) -> bool:
	if not DATA.has(town):
		return false
	var day := floori(float(minute) / 1440.0)
	var hour := posmod(minute, 1440)
	return posmod(day + 4, 7) < 5 and hour >= int(DATA[town].start) and hour < int(DATA[town].end)


static func hours(town: String) -> String:
	return "ПН–ПТ  %02d:00–%02d:00" % [int(DATA[town].start)/60, int(DATA[town].end)/60]


func update(minute: int) -> bool:
	var order: Dictionary = state.order
	if not order.is_empty() and (int(order.day) != floori(float(minute)/1440.0) or not is_open(order.town, minute)):
		state.order = {}
		return true
	return false


func advance(town: String, stage: String, minute: int) -> bool:
	update(minute)
	if not is_open(town, minute):
		return false
	var day := floori(float(minute)/1440.0)
	var order: Dictionary = state.order
	if stage == "take":
		if not order.is_empty() or int(state.completed.get(town, -1)) == day:
			return false
		state.order = {"town":town, "day":day, "stage":"pickup"}
		return true
	if order.get("town") != town or order.get("stage") != stage:
		return false
	if stage == "pickup":
		order.stage = "drop"
	elif stage == "drop":
		order.stage = "pay"
	elif stage == "pay":
		if not ledger.transfer("jobs", "hero", int(DATA[town].pay), "city_shift_%s_%d" % [town,day]):
			return false
		ledger.tip(int(DATA[town].pay),"city_shift_"+town)
		state.completed[town] = day
		state.order = {}
	else:
		return false
	return true
