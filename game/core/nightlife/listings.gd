extends RefCounted
## A venue can host a few tables. Activities share one bill and one trip home.
const TABLES := ["roulette", "slots", "poker"]
const SHOWS := ["club", "karaoke", "cabaret"]
const MEALS := ["canteen", "dinner", "wine"]
const POSTERS := {
	"bar":["Шаткий стол","Тимур","Спор","blues",84],
	"sauna":["Сиреневый пар","Ника","Парная","supper",108],
	"lounge":["У самовара","Ася","Ожидание","bossa",90],
	"sleepover":["До первого автобуса","Майя","Утро","film",120],
	"club":["Градусы","Лида","Танцы","disco",118],
	"karaoke":["На молу","Надя","Караоке","soul",96],
	"cabaret":["Серый бархат","Маргарита","Кабаре","swing",112],
	"vinyl":["Винил и пальмы","Дядя Лёша","Пластинки","funk",104],
	"billiards":["Лампа над сукном","Костя","Бильярд","bossa",90],
	"canteen":["Первая ложка","Валя","Обед","supper",108],
	"dinner":["Под абрикосом","Оля","Ужин","bossa",90],
	"wine":["Тёплый склон","Павел","У стойки","bossa",90],
	"cinema":["Экран над гаражами","Женя","Кино","film",120],
	"roulette":["Медный круг","Инна","Рулетка","blues",84],
	"slots":["Медный круг","Инна","Автомат","funk",104],
	"poker":["Медный круг","Тимур","Покер","blues",84],
}
const ALIASES := {
	"nightclub":"club","gradusy":"club","dance":"club","adult_cabaret":"cabaret",
	"wine_stand":"wine","bath":"sauna","night_bus":"sleepover","listening":"vinyl","pour_house":"wine","wine_bar":"wine","restaurant":"dinner",
	"tavern":"dinner","cafe":"dinner","food":"canteen","pool":"billiards",
	"casino":"roulette","film":"cinema","bar_challenge":"bar"
}


static func first(kind:String, venue:String, title:String) -> String:
	if kind in ["bar","bar_challenge"]:
		return "bar"
	if kind in ["nightclub","club","listening","vinyl"] and (venue.ends_with("_sad_vinil") or title.to_lower().contains("винил")):
		return "vinyl"
	if kind in ["wine_stand","wine","pour_house","bar"] and venue.ends_with("_teplyy_sklon"):
		return "wine"
	var key := str(ALIASES.get(kind,kind))
	return key if key in POSTERS else "club"


static func zone(activity:String) -> String:
	if activity in ["sauna","lounge","sleepover"]:
		return "company"
	if activity in SHOWS:
		return "show"
	if activity in MEALS:
		return "food"
	if activity in TABLES:
		return "casino"
	return activity


static func neighbours(first_game:String, kind:String, venue:String) -> Array:
	if first_game=="bar":
		return ["bar","vinyl","wine"]
	if first_game in TABLES:
		return TABLES.duplicate()
	if first_game in MEALS:
		return [first_game] if first_game=="canteen" else [first_game,"dinner" if first_game=="wine" else "wine"]
	if first_game=="club":
		return ["club"] if kind=="dance" else ["club","karaoke","vinyl","billiards"]
	if first_game=="vinyl" and (kind=="nightclub" or venue.ends_with("_sad_vinil")):
		return ["vinyl","club","billiards"]
	if first_game=="cabaret":
		return ["cabaret","dinner"]
	return [first_game]


static func billboard(title:String, activity:String) -> String:
	var cut := title.strip_edges()
	if cut.contains("«") and cut.contains("»"):
		cut=cut.get_slice("«",1).get_slice("»",0)
	return str(POSTERS[activity][0]) if cut=="" else cut.left(36)


static func flavour(venue:String) -> int:
	return posmod(venue.hash(),5) if not venue.is_empty() else 0


static func guest(name:String) -> String:
	return name.strip_edges().get_slice(" ",0).left(16)

