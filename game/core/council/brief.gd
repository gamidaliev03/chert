extends RefCounted

const Session := preload("res://sim/council/session.gd")
const Journal := Session.Journal
const TOOL := {
	"push":"Толкать","jump":"Прыжок","camera":"Снять","drop":"Сброс",
	"brake":"Тормоз","pause":"Медленно","boost":"Рывок","stamp":"Печать",
	"mic":"Говорить","key":"Решить","hand":"Взять"
}
const MISSION := {
	"chair":"Лови ленты. Слева финиш у людей, справа конверт.",
	"roofs":"Веди кольцо. Сверху дома, снизу палатки зама.",
	"flash":"Сними зама или подставь своего. Шар мешает.",
	"race":"Обойди дверь. Перепрыгни папки. Выиграй кресло.",
	"shift":"Поверни мост к парному знаку. Корона — твой парад."
}
const SQUARE := [
	"Догони лодочку на своей стороне и ставь печать.",
	"Поверни кресло к голосу и держи микрофон.",
	"Подбеги под ключ и прыгни. Берегись ленты.",
	"Слева отдай ключ. Справа оставь себе. Удерживай."
]
const LOCATION := {
	"chair":"ЯРМАРКА","roofs":"СТАРЫЕ ДВОРЫ","flash":"У СТОЯНКИ ТАКСИ","race":"МЭРИЯ КУНИСА",
	"shift":"МЭРИЯ БРОДА","square":"КРУГЛАЯ ПЛОЩАДЬ"
}
const CAST := {
	"smetanin":"Аркадий Палыч","hero":"Артём","olya":"Оля","valentina":"Мама","sanya":"Санёк"
}


static func who(run: Session, actor: String) -> String:
	if actor=="":
		return "Голос из толпы"
	return str(CAST.get(actor,run.plan.crew.get(actor,{}).get("name","Площадь")))


static func caption(run: Session) -> String:
	if run.key=="square":
		return str(SQUARE[run.act.wave])
	return str(MISSION[run.key])


static func move(run: Session) -> String:
	match run.key:
		"chair","race": return "Руль"
		"roofs": return "Кран"
		"flash": return "Объектив"
		"shift": return "Мост"
		"square": return "Поворот" if run.act.wave==1 else "Ход"
	return "Ход"


static func action(run: Session, lead: bool) -> String:
	if run.key=="shift" and lead:
		return "Дать ход"
	if run.key=="square" and run.act.wave==1 and not lead:
		return "Навести"
	return TOOL.get(run.act.tool if lead else run.act.other,"Держи")


static func prompt(run: Session, button: String) -> String:
	var a := run.act
	var hold := "Держи "+button
	if not a.started:
		match run.key:
			"roofs": return "Направь кран"
			"flash": return "Веди объектив"
			"shift": return "Поверни мост"
			"square": return "К лодочке"
			_: return hold
	match run.key:
		"chair":
			if a.gates>=6: return "Выбери выход"
			return "Вперёд" if a.primary or a.stick.y<-.18 else hold
		"race":
			if a.distance>=125.: return "Выбери выход"
			if a.incoming<3.68: return "Прыгай!"
			if a.gate<7.6: return "Обойди дверь!"
			return "Догони!" if a.margin<.0 else "Удержи отрыв"
		"flash":
			if a.hidden: return "Мешает шар"
			return "Снимай!" if a.ready() else "Лови лицо"
		"roofs":
			if a.falling: return "Крыша летит"
			if a.ready(): return "Сбрасывай!"
			return "Веди кольцо"
		"shift":
			if a.locked: return "Поехали!"
			if a.focus==a.at: return "Пускай!"
			if a.focus==2: return "На свой парад?"
			return "Поверни мост"
		"square":
			if a.pause>.0: return "Принято!"
			match a.wave:
				0: return "Ставь печать!" if a.ready() else "К лодочке"
				1: return hold if a.ready() else "Повернись"
				2: return "Прыгай!" if a.ready() else "Под ключ"
				3: return "Кому ключ?" if a.podium=="" else hold
	return a.line


static func trigger(run: Session) -> bool:
	var a := run.act
	if not a.started:
		return run.key in ["chair","race"]
	if run.key=="race":
		return a.incoming<a.velocity*.462+.43 and a.incoming>.19 and a.ready()
	if run.key=="shift":
		return a.ready() and a.focus in [a.at,2]
	return a.ready()


static func conclusion(run: Session) -> String:
	var a := run.act
	match run.key:
		"chair": return "Конверт у Артёма" if a.keep else "Сметанин обещал крыши"
		"roofs": return "Домам %d     Сметанину %d"%[a.good,a.greedy]
		"flash": return "В кадре свои  ·  %d"%a.greedy if a.greedy else "Три снимка зама"
		"race": return "Доля мэра у тебя" if a.keep else "Ты управляешь Бродом"
		"shift": return "Для людей %d     На парад %d"%[a.good,a.greedy]
		"square": return str(Journal.FINALS[a.verdict][0])
	return run.title

