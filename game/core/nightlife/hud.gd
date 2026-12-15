extends "gauges.gd"
## Stage captions and all actionable targets share a single painted layer.
## In portrait the larger controls and number grid occupy the extra height.
const OUTCOMES:={"won":"Удача!","lost":"Ещё попытка?","draw":"Ничья","played":"Готово"}


func _draw() -> void:
	if not turn:
		return
	_geometry()
	if paused:
		_pause_panel()
		return
	_top()
	if turn.phase!="play":
		_lobby()
	elif turn is Rally:
		_scrap(turn)
	elif turn is Rhythm:
		_rhythm(turn)
	elif turn is Pool:
		_pool(turn)
	else:
		_live()
	if turn.flash>.0:
		_notice()


func _top() -> void:
	var name_plate:=str(Turn.Listings.POSTERS[turn.id][2])
	var show:=turn.phase=="play"
	var rerun:=turn is Rally
	var chip:=minf(385.,w*.336) if not narrow else w*.465
	var unit:=head_y-m
	var area:=Rect2(m,m,chip,unit)
	if turn is Pool and show:
		area.size.y=55.
		area.position.y=9.
		head_y=area.end.y
	_plate(area,MAT,EDGE,18)
	var zone:=Turn.Listings.zone(turn.id)
	var logo:="confetti" if rerun else str(ICONS.get(zone,"beat"))
	var emblem:=area.position+Vector2(35.,area.size.y*.5)
	draw_circle(emblem,23.,Color(accent,.142),true,-1.,true)
	_symbol(logo,emblem,accent,14.)
	var text_x:=area.position.x+68.
	var first:=turn.heading
	var second:=name_plate+"   ·   "+turn.badge if turn.badge!="" else name_plate
	if rerun:
		first=turn.heading
		second=turn.badge
	elif turn is Pool and show:
		first=turn.badge
		second=turn.heading
	elif turn is Meal and turn.phase=="play" and turn.id=="dinner":
		first=turn.guest
		second=turn.badge.get_slice("·",1).strip_edges()+"  ·  Ужин"
	elif turn is After and show and turn.id=="sleepover":
		first=turn.heading
		second=turn.badge
	elif not show and turn.book.title!=first:
		second=turn.book.title+"   ·   "+name_plate
	var size_y:=area.size.y
	type(second,Vector2(text_x,area.position.y+size_y*.289),16 if not fingers else 18,SOFT,1,0,chip-83.)
	type(first,Vector2(text_x,area.position.y+size_y*.637),23 if size_y<61. else 25,CHALK,2,0,chip-84.)
	if turn.progress>=.0 and show:
		_strip(Rect2(area.position.x+18.,area.end.y-7.,area.size.x-36.,4.),turn.progress,accent)
	var side:=67. if fingers else 53.
	if turn is Pool and show:
		side=minf(55.,side)
	var right:=w-m
	var top:=area.position.y+(area.size.y-side)*.5
	_button("exit",Rect2(right-side,top,side,side),"")
	right-=side+9.
	_button("pause",Rect2(right-side,top,side,side),"")
	right-=side+9.
	if not turn.book.disturbance.started:
		var width:=minf(201. if not fingers else 184.,right-area.end.x-14.)
		_button("confetti",Rect2(right-width,top,width,side),"Хлопушка" if width>=137. else "")
		right-=width+10.
	if not show and turn.book.rooms.size()>1 and not rerun:
		_rooms()
	if turn is House:
		_balance(right,show)
	elif show and turn is Rhythm and not rerun:
		var room_width:=right-area.end.x-20.
		if room_width>204. and turn.time<2.376:
			var caption:="Вступление   ·   %d"%maxi(1,ceili(-turn.playing))
			if turn.playing<.0:
				_pill(caption,Vector2((right+area.end.x)*.5,area.get_center().y),room_width,WARM,MAT,19)


func _balance(end:float,live:bool) -> void:
	var left:=m+(minf(385.,w*.336) if not narrow else w*.465)
	var room:=end-left
	var label:="С собой   %d ₽"%turn.book.balance
	var size:=clampf(41.+_width(label,18),164.,284.)
	var center:=Vector2(end-size*.5,m+36.)
	if room<size+16.:
		center=Vector2(w-m-size*.5,head_y+31.)
	_pill(label,center,size,AQUA,MAT,18)
	if live and turn is House and turn.id=="poker" and turn.waiting and turn.cards.street>0:
		var street:String=House.Poker.STREETS[turn.cards.street]
		_pill(street,Vector2(m+83.,head_y+35.),161.,WARM,MAT,19)


func _rooms() -> void:
	var rooms:=turn.book.rooms
	var index:=rooms.find(turn.id)
	var to:String=rooms[posmod(index+1,rooms.size())]
	var name_to:String=Turn.Listings.POSTERS[to][2]
	var y:=head_y+12.
	var height:=62. if fingers else 47.
	var width:=clampf(_width(name_to,19,2)+111.,166.,263.)
	_button("next",Rect2(m,y,width,height),name_to)
	if turn.id!="bar" and to!="bar" and rooms.has("bar") and (not narrow or width<221.):
		_button("bar",Rect2(m+width+9.,y,117.,height),"Спор")


func _lobby() -> void:
	var result:=turn.phase=="result"
	var bets:=turn is House
	if bets and turn.id=="roulette":
		_wheel(turn)
	var actions:=turn.actions()
	_rail(actions,m,w-m,dock_y,button_h)
	if result and bets:
		_gambling(turn)
	elif result:
		_result()
	else:
		_ready_line()


func _ready_line() -> void:
	var note:=turn.instruction
	var at:=Vector2(w*.5,hint_y)
	var limit:=w-2.*m
	if turn is Rhythm:
		if turn.banner=="":
			note="Нажимай стрелки в такт"
		if not narrow:
			_pill("%d уд/мин"%turn.bpm,Vector2(w-m-92.,hint_y),181.,SOFT,MAT,18)
			limit-=394.
	elif turn is House and turn.id=="roulette":
		note="Выбери поле или число" if fingers else "Поле     ↑ ↓       Ставка     ← →"
	elif turn is Pool and turn.variant==1:
		note=turn.instruction
	elif turn is After and turn.id=="sleepover":
		note="Найди ключи, билет и сумку"
	if note!="":
		_pill(note,at,limit,CHALK,MAT,21 if fingers else 20)


func _result() -> void:
	var width:=minf(w-2.*m,745.)
	var center:=w*.5
	var offense:=turn is Rally
	if turn is House and turn.id=="roulette" and not narrow:
		center=w*.297
		width=minf(w*.53,643.)
	var tall:=turn.book.company.following and turn.book.company.line!="" and not offense
	var height:=139. if tall else 103.
	var region:=Rect2(center-width*.5,dock_y-height-19.,width,height)
	_plate(region,MAT,EDGE,20)
	var tint:=AQUA if turn.status=="won" else ALERT if turn.status=="lost" else WARM
	var headline:=str(OUTCOMES.get(turn.status,"Вечер"))
	if offense:
		headline=turn.heading
	elif turn is House:
		headline="Выигрыш" if turn.status=="won" else "Ничья" if turn.status=="draw" else "Без выигрыша"
	elif turn is After and turn.id=="sleepover":
		headline="Успел!" if turn.status=="won" else "Автобус ушёл"
	var y:=region.position.y+29.
	var x:=region.position.x
	_symbol("check" if turn.status=="won" else "confetti",Vector2(x+34.,y),tint,13.)
	type(headline,Vector2(x+59.,y),25,CHALK,2,0,width*.58-51.)
	var right:="%d / 100"%turn.score
	if turn is House:
		right=("%+d ₽"%turn.net) if turn.bet else "Пробная партия"
	elif offense:
		right="Ущерб   %d ₽"%turn.book.disturbance.damage
	elif turn is Bar:
		right="%d очк."%turn.rally
	elif turn is Film:
		right="Билеты   %d / %d"%[turn.tickets,turn.total]
	elif turn.book.highest>0 and turn.score>turn.book.highest:
		right="Рекорд  ·  %d"%turn.score
	type(right,Vector2(region.end.x-23.,y),22,tint,2,2,width*.406)
	type(turn.response,Vector2(center,y+40.),22,CHALK,1,1,width-36.)
	if tall:
		type(turn.book.company.line,Vector2(center,y+79.),19,SOFT,1,1,width-36.)


func _live() -> void:
	var actions:=turn.actions()
	_rail(actions,m,w-m,dock_y,button_h)
	if turn is After:
		_after(turn)
	elif turn is Meal:
		_dining(turn)
	elif turn is Vinyl:
		_mix(turn)
	elif turn is Bar:
		if turn.mode!="spill":
			_bar_meter("Баланс",turn.meter*.5+.5,.5,.281,WARM)
	elif turn is Film:
		if turn.mode in ["run","frame"] and turn.checkpoint>=0:
			var cue:="Ящик  ·  прыгай" if turn.lane_hint==Film.BAGS else "Флаг  ·  ниже!" if turn.lane_hint==Film.BANNER else "Билет  ·  звонок"
			if turn.stopped:
				cue=turn.instruction
			_pill(cue,Vector2(w*.5,hint_y),w-2.*m,WARM,MAT,19)
	elif turn is House:
		if turn.id=="poker" and turn.waiting:
			_pill(turn.instruction,Vector2(w*.5,hint_y),w-2.*m,CHALK,MAT,20)


func _notice() -> void:
	var tint:=ALERT if turn.missed else AQUA
	var p:=Vector2(w*.5,head_y+32.)
	var width:=minf(w-2.*m,517.)
	if turn is Pool and turn.phase=="play":
		p.y=m+23.
		width=minf(w*.331,w-787.)
	elif turn is Rhythm and not turn is Rally:
		p.y=dock_y-(129. if narrow else 29.)
		if turn.held_lane>=0:
			return
	elif turn is Rally:
		width=w-m*2.-468.
		p.y=head_y+42.
	elif turn is Meal or turn is After or turn is Bar:
		p=Vector2(w*.5,head_y+47.)
	if narrow:
		p.y=head_y+124. if turn is Rally else head_y+91.
		width=w-m*2.
	_pill(turn.notice,p,width,tint,MAT,21)


func _pause_panel() -> void:
	draw_rect(Rect2(.0,.0,w,h),Color(.019,.029,.071,.746))
	var options:=menu()
	var width:=minf(573.,w-2.*m)
	var step:=button_h+12.
	var height:=179.+step*options.size()
	var area:=Rect2((w-width)*.5,(h-height)*.5,width,height)
	_plate(area,MAT,EDGE,27)
	var p:=Vector2(w*.5,area.position.y+44.)
	type("Пауза",p,36,CHALK,2,1)
	var text:=turn.book.title
	if turn is House and turn.phase=="play":
		text="Выход из раздачи считается пасом" if turn.id=="poker" and turn.mode!="show" else "Ставка будет рассчитана"
	elif turn is Rally:
		text="Уйти можно в любую минуту"
	type(text,p+Vector2.DOWN*41.,22,SOFT,1,1,width-52.)
	var names:={"resume":"Продолжить","exit":"Уйти","next":"Сменить зал"}
	for i in options.size():
		var code:String=options[i]
		_button(code,Rect2(area.position.x+27.,area.position.y+119.+i*step,width-54.,button_h),names[code],selection==i,Color.TRANSPARENT,selection==i)
	var help:="Подсказки на кнопках" if fingers else "Esc  ·  вернуться" if not inputs.pad else "Start  ·  вернуться"
	type(help,Vector2(w*.5,area.end.y-31.),17,SOFT,1,1)

