extends RefCounted
## All currency is fictitious. The expense estimate is informational and
## intentionally independent from the cashier's confirmed game transfers.
const SHOW:="stage"
const RETURN:="rebound"
const TRAY:="catch"
const ROSTER:={
	"bar":[TRAY,65,90,"Кружки за бортом!","Вот это подача. Счёт у кассы.","Спор окончен. Все на выход.","blues",.143,"Стойка ходуном"],
	"club":[SHOW,65,90,"Подушки на танцпол!","Ковёр спасли. Даже диджей хлопает.","Унесите этот пуф со сцены.","disco",.0,"Лёгкий шаг"],
	"cabaret":[SHOW,65,90,"Месье, ваш последний выход!","Бис! Реквизит верните в гримёрку.","Усадим нашего артиста в партер.","swing",.0,"Выход на бис"],
	"karaoke":[SHOW,65,90,"Припев с подушками!","Второй куплет за тобой.","Микрофон отдадим соседям.","soul",.13,"Ловкий куплет"],
	"cinema":[SHOW,35,60,"Летит большой попкорн!","С тебя титры, с нас попкорн.","Каскадёру сегодня хватит.","film",.21,"Второй дубль"],
	"roulette":[RETURN,80,115,"Отбивай мягкие фишки!","Угадал отскок. Оставь фишки здесь.","Шары на место. Стол закрыт.","blues",.02,"Вертушка"],
	"slots":[RETURN,80,115,"Лимоны на вылет!","Ну и хватка. Лимоны в корзину.","На сегодня автомат отдыхает.","funk",.12,"Шальной лимон"],
	"poker":[RETURN,80,115,"Сначала возврат фишек!","Все фишки на месте. Вот это рука!","Карты сдавай. Чур, без фокусов.","blues",.07,"Ответ крупье"],
	"billiards":[RETURN,55,85,"Лови надувную восьмёрку!","Такой отскок! Уступаю стол.","До свидания. Шар оставь здесь.","bossa",.17,"От борта"],
	"vinyl":[TRAY,60,110,"Спасай пластинки!","Коллекция цела. Ты танцевал?","Игла встала. Доигрались.","funk",.067,"Тираж на лету"],
	"canteen":[TRAY,30,45,"Лови пирожки!","Тебя к нам на раздачу!","Ничего, голуби доедят.","supper",.0,"Горячий обед"],
	"lounge":[TRAY,30,45,"Бублики на поднос!","Мастер! Держи сушку к чаю.","Мак на троих, бублики кончились.","bossa",.037,"Кольца с маком"],
	"dinner":[TRAY,80,125,"Десерт в воздухе!","Торт собрали. С тебя чай.","Торты обижаются. И я тоже.","supper",.11,"Торт на вынос"],
	"wine":[TRAY,80,125,"Виноград рассыпался!","Ни одной ягоды мимо!","В этом году урожая мало.","bossa",.17,"Урожай"],
	"sauna":[TRAY,40,65,"Веники к стенке!","Всё, банный оркестр собран!","За паром ничего не видно.","supper",.056,"Берёзовый дождь"],
	"sleepover":[TRAY,25,55,"Собери подушки!","Возьму тебя в горничные!","Соседи проснулись. Пора идти.","film",.0,"Тихий час"]
}
const SORRY:=["Извинения приняты. Дальше потише.","Мир! Уберём за собой?","Договорились. В другой раз без фокусов."]
const FAREWELL:=["Не забудь у входа про посуду.","Забирай куртку. Дверь справа.","Ушёл. А убирать кто будет?"]


static func blank() -> Dictionary:
	return {"started":false,"confetti":false,"broken":0,"won":false,"escaped":false,
		"guard":false,"recorded":false,"shocked":0,"damage":0,"activity":"","variant":"",
		"witnesses":[],"host":"","host_id":"","host_line":"","peaceful":false,"apologized":false,
		"exit":"","saved":0,"items":[]}


static func witnesses(options:Dictionary) -> Array[String]:
	var result:Array[String]=[]
	var list:Array=[]
	if (options.get("witnesses") is Array) or (options.get("witnesses") is PackedStringArray):
		list.append_array(Array(options.witnesses))
	list.append(options.get("companion_id",""))
	if options.get("friends") is Array:
		for person:Variant in options.friends:
			if person is Dictionary:
				list.append(person.get("id",""))
	for raw:Variant in list:
		if typeof(raw)!=TYPE_STRING and typeof(raw)!=TYPE_STRING_NAME:
			continue
		var key:=str(raw).strip_edges()
		if key.is_empty() or key in result:
			continue
		result.append(key)
		if result.size()==2:
			break
	return result


static func launch(d:Dictionary,id:String,contacts:Array[String],host:String,host_id:String) -> void:
	d.started=true
	d.confetti=true
	d.activity=id
	d.variant=ROSTER[id][0]
	d.host=host
	d.host_id=host_id
	d.host_line=ROSTER[id][3]
	d.shocked=5 if id=="club" else 3
	d.witnesses=contacts.duplicate()


static func damage(d:Dictionary,is_plate:bool,index:int) -> void:
	var price:int=ROSTER[d.activity][2 if is_plate else 1]
	d.items.append({"id":("plate" if is_plate else "cup")+"_"+str(index),"price":price})
	d.broken=d.items.size()
	d.damage+=price


static func ending(d:Dictionary,success:bool,escaped:bool,apology:bool,saved:int,flavor:int) -> void:
	d.won=success
	d.escaped=escaped
	d.peaceful=escaped
	d.apologized=apology
	d.exit="apology" if apology else "leave" if escaped else "won" if success else "out"
	d.saved=saved
	var line:String=ROSTER[d.activity][4 if success else 5]
	if escaped:
		line=SORRY[flavor%SORRY.size()] if apology else FAREWELL[flavor%FAREWELL.size()]
		if not apology and d.damage==0:
			line="Успел уйти. На выходе не греми!"
	d.host_line=line

