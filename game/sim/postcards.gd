extends RefCounted

## A small local newspaper column. Only one compact JPEG per assignment plus
## one free frame belongs to the save. Original images live until the next shot.
const PAY := 1600
const CARDS := {
	"home":["Начало начал","На кухне у Валентины. Мама просила не снимать посуду.","home","У нас на кухне ещё февральский календарь. Не пиши, какой год."],
	"wheel":["Брод с высоты","Сядь на колесо. Подними камеру, когда кабинка будет наверху.","ferris","Вот за тем домом — роддом. Видишь, откуда ноги растут?"],
	"flight":["Без опоры","Любой прыжок на самокате. Поймай момент до приземления.","kickpark","А помнишь, как ты боялся с бордюра съехать? Мне до сих пор страшно."],
	"market":["Всё своё","Зайди на рынок у торгового центра или поднимись на террасу.","brod_market","У Нины бери помидоры с нижней полки. Верхние она для фото кладёт."],
	"bus":["Куда глаза глядят","Сними площадку у автостанции или вид из окна в пути.","brod_station","Денег на обратный хватит, путешественник?"],
	"pier":["На том берегу","Найди южный причал. Быстрее всего доберёшься на автобусе.","brod_pier","А тут я тебя плавать учила. Вырос, целый пароход понадобился."],
}


static func subject(game,ride:=false) -> String:
	if ride:
		return "wheel" if game.wheel.high else "free"
	if game.friday.room=="home":
		return "home"
	if not game.friday.room.is_empty():
		return "free"
	if game.scooter.active and not game.player.is_on_floor() and game.scooter.in_air>.03:
		return "flight"
	if game.friday.region!=null and game.friday.region.in_transit():
		return "bus"
	var at:Vector3=game.player.position
	if at.x>16. and at.x<49. and at.z>49. and at.z<74.:
		return "market"
	if game._flat_distance(at,Vector3(1.3,.0,35.))<11.:
		return "bus"
	var pier:Vector3=game.friday._street_point("brod_pier")
	if pier.is_finite() and game._flat_distance(at,pier)<62.:
		return "pier"
	return "free"


static func total(state:Dictionary) -> int:
	var cards:Dictionary=state.get("postcards",{})
	var value:=0
	for name:String in CARDS:
		if cards.has(name):
			value+=1
	return value


static func submit(state:Dictionary,ledger,key:String,thumbnail:PackedByteArray) -> bool:
	if (not key in CARDS and key!="free") or thumbnail.is_empty() or thumbnail.size()>39000:
		return false
	var cards:Dictionary=state.get_or_add("postcards",{})
	cards[key]={"image":Marshalls.raw_to_base64(thumbnail),"day":int(state.day),"minute":int(state.minute)%1440}
	if total(state)<CARDS.size() or bool(state.get("photo_fee",false)):
		return false
	if ledger.transfer("jobs","hero",PAY,"photo_fee",true):
		state.photo_fee=true
		return true
	return false
