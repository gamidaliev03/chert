extends RefCounted
const Ride:=preload("res://sim/minibus/ride.gd")
const TITLE:=["Пироги к концерту","Билет с секретом","Номер без нот","Дуэт на ходу","Фото для афиши"]
const TOOLS:=["tray","punch","hat","notes","photo"]
const WHAT:=["Держи поднос","Пробей билеты","Лови в кепку","Сыграй вместе","Сними часы"]
const AFTER:=["Пирог","Билет","Ноты","Плёнка","Афиша"]
const RECEIVING:=["","Ещё тёплый! Давай сюда.","А на обороте что? Да это же ноты!","Вот так сюрприз. Нашлась мелодия!","Плёнка на один снимок. Камера твоя."]
const BONUS:={
	"arrived":"Все на месте","reported":"Подано заявление","jailed":"Поездка в отдел","left":"На остановке"
}


static func first(r:Ride,i:int)->String:
	return str(r.party.people[i].name).get_slice(" ",0)


static func job(r:Ride)->String:
	if r.mode=="offer":
		return "Чужой кошелёк"
	if r.view:
		match r.view.kind:
			"wallet":return "Квакушка на пружине"
			"fight":return "Бой подушками"
	if r.selected==4 and r.party.helped.size()>=5:
		return "До самой площади"
	return TITLE[r.selected]


static func suggestion(r:Ride)->String:
	if r.party.can_present(r.selected):
		return "Подарить снимок"
	if r.party.helped.size()>=5:
		return "На выход"
	if r.selected==r.party.helped.size():
		return WHAT[r.selected]
	return "К месту "+str(r.party.helped.size()+1)


static func opening(r:Ride)->String:
	if not r.memory.is_empty() and r.age<4.:
		return r.memory
	if r.party.helped.size()>=5:
		if r.party.recipient>=0:
			return "Снимок уже у меня. До встречи!" if r.selected==r.party.recipient else "Увидимся у часов!"
		return "Можно мне эту карточку?" if r.party.can_present(r.selected) else "Выбери, кому оставить снимок."
	if r.selected<r.party.helped.size():
		return ["Два с вишней. Остальные с сюрпризом!", "Чек есть, совесть на проверке.", "Да я одним глазом отдыхал!", "Без тебя эту песню не сыграть.", "За снимком заходи на площадь."][r.selected]
	match r.selected:
		0:
			return "На бис испекли ещё один поднос!" if r.party.visit else "Везу пироги на концерт. Подержишь?"
		1:
			return "Билет на концерт за пирожок!" if r.party.helped.size()>=1 else "Где у нас пекарня на колёсах?"
		2:
			return "В билете подсказка. Ноты в шапке!" if r.party.helped.size()>=2 else "Тише. Репетирую поклон."
		3:
			return "Сыграем на два голоса?" if r.party.helped.size()>=3 else "А кто-нибудь видел ноты?"
		_:
			return "Снимем афишу у часов?" if r.party.helped.size()>=4 else "Везём концерт. А где афиша?"


static func exchange(r:Ride)->String:
	if r.delivery=="wallet":
		var amount:=int(r.party.attempts.back().amount)
		return "Пусто. Один фантик!" if amount==0 else "В бумажнике "+money(amount)
	# The seat has already advanced by the time the hero is on his feet.
	var giver:=r.party.helped.size()-1 if r.mode in ["walk","give"] else r.selected
	if giver>=4:
		return "Афиша готова • "+r.party.stop
	if giver<0:
		return ""
	return AFTER[giver]+" → "+first(r,giver+1)+"   ·   № "+str(giver+2)


static func invitation(r:Ride)->String:
	var inv:Dictionary=r.receipt.get("invitation",{})
	if not inv.is_empty():
		var extra:String={"concert":"Билет на концерт","tea":"Талон на чай","rematch":"Пропуск на реванш"}.get(inv.kind,"Встреча")
		return extra+"   ·   "+str(inv.name)
	if r.outcome=="reported":
		return "Пассажир передал заявление."
	if r.outcome=="jailed":
		return "Счёт подушек ушёл в протокол."
	if r.party.attempts.size()>0:
		return "Костя запомнил этот рейс."
	return "Костя высадил у остановки."


static func money(amount:int)->String:
	var digits:=str(maxi(0,amount))
	var i:=digits.length()-3
	while i>0:
		digits=digits.insert(i," ")
		i-=3
	return digits+" ₽"
