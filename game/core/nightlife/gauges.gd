extends "cards.gd"
const Rally:=preload("commotion.gd")
const Rhythm:=preload("rhythm.gd")
const Pool:=preload("billiards.gd")
const Vinyl:=preload("vinyl.gd")
const After:=preload("after.gd")
const Meal:=preload("meal.gd")
const House:=preload("house.gd")
const Bar:=preload("bar.gd")
const Film:=preload("cinema.gd")


func _rhythm(r:Rhythm) -> void:
	var side:=button_h*(1.124 if fingers else 1.178)
	var y:=dock_y
	var left_edge:=m+2.*side+23.
	var track:=Rect2(left_edge,y,w-left_edge*2.,button_h)
	if narrow:
		side=(w-2.*m-3.*13.)*.25
		track=Rect2(m,y-96.,w-2.*m,77.)
	for i in 4:
		var start:=m+i*(side+13.) if i<2 or narrow else w-m-(4-i)*side-(3-i)*13.
		var p:=Vector2(start,y)
		var tone:Color=TRACKS[i]
		if r.time-r.tap_times[i]<.133:
			tone=CHALK
		_button(Rhythm.LANES[i],Rect2(p.x,p.y,side,button_h),"",true,tone)
	_box_for("accept",track)
	_plate(track,MAT,EDGE,18)
	var ring_x:=track.position.x+64.
	var center:=Vector2(ring_x,track.get_center().y)
	var line_r:=track.end.x-28.
	var scale_time:=(line_r-ring_x)/4.14
	var pulse:=.5+.5*cos(TAU*r.playing)
	draw_line(center,Vector2(line_r,center.y),EDGE,4.,true)
	for i in 5:
		var beat_at:=floorf(r.playing)+1.+i-r.playing
		if beat_at>4.14:break
		var spot:=center+Vector2.RIGHT*(scale_time*beat_at)
		draw_circle(spot,3.2,Color(SOFT,.631),true,-1.,true)
	var ring_color:=AQUA if r.held_lane>=0 else WARM
	ring(center,24.+2.*pulse,ring_color,3.)
	draw_circle(center,20.,Color(ring_color,.193),true,-1.,true)
	if r.held_lane>=0:
		var tail:=minf(line_r,ring_x+scale_time*(r.hold_end-r.playing))
		draw_line(center,Vector2(tail,center.y),TRACKS[r.held_lane],14.,true)
		_arrow(Rhythm.LANES[r.held_lane],center,15.,CHALK)
	for j in range(r.next,r.chart.size()):
		var note:Dictionary=r.chart[j]
		if note.result!=0:
			continue
		var x:=ring_x+(float(note.t)-r.playing)*scale_time
		if x>line_r:
			break
		if x<track.position.x+15. or (r.hidden and x>ring_x+scale_time*.77):
			continue
		var at:=Vector2(x,center.y)
		var tone:Color=TRACKS[note.lane]
		var tail:=minf(line_r,x+scale_time*float(note.length))
		if tail>x:
			draw_line(at,Vector2(tail,at.y),tone,12.,true)
			draw_circle(Vector2(tail,at.y),6.1,tone,true,-1.,true)
		if note.friend:
			draw_circle(at,13.,PALE,true,-1.,true)
			_star(at,10.,WARM)
			continue
		var hit:=absf(float(note.t)-r.playing)*60./r.bpm<=.146
		draw_circle(at,20. if hit else 18.5,tone,true,-1.,true)
		_arrow(Rhythm.LANES[note.lane],at,13.4 if hit else 12.2,DEEP)
	if r.playing<-.166:
		var cue:="Нажми, когда стрелка в кольце" if not fingers else "В такт   ·   нажми стрелку или дорожку"
		if not fingers and not inputs.pad:
			cue="Стрелки или пробел  ·  в кольце"
		if inputs.pad:
			cue="Крестовина или A  ·  в кольце"
		_pill(cue,Vector2(w*.5,track.position.y-28.),track.size.x,CHALK,MAT,19)
	elif r.held_lane>=0:
		_pill("Держи",Vector2(ring_x+41.,track.position.y-31.),162.,DEEP,AQUA,20)
	elif r.partner and r.playing-r.friend_at<=.607:
		_pill("Партия друга",Vector2(w*.5,track.position.y-29.),261.,WARM,MAT,18)
	elif r.streak>=3 and r.flash<=.0:
		_pill("Серия  × %d"%r.streak,Vector2(w*.5,track.position.y-29.),235.,WARM,MAT,20)


func _wheel(r:House) -> void:
	var width:=clampf(w*.313,357.,473.)
	var x:=w-m-width-52.
	if vertical:
		width=w-2.*m
		x=m
	var height:=64. if fingers else 57.
	var y:=minf(dock_y-93.-4.*height,h*.342)
	if vertical:
		y=dock_y-90.-4.*height
	if r.lens:
		var columns:=6
		var ch:=minf(56.,(dock_y-175.)/7.)
		y=dock_y-65.-7.*ch
		var cw:=width/columns
		_field("num_0",Rect2(x,y,cw*3.-5.,ch-5.),"0  ×36",Color("#126a55"),r.number==0)
		_field("field_0",Rect2(x+cw*3.,y,cw*3.-5.,ch-5.),"Все поля",PALE,false)
		for n in 36:
			var rect:=Rect2(x+(n%columns)*cw,y+(1+n/columns)*ch,cw-5.,ch-5.)
			var tone:=TEA if n+1 in House.RED else MAT
			_field("num_"+str(n+1),rect,str(n+1),tone,r.number==n+1)
	else:
		for i in 8:
			var rect:=Rect2(x+(i%2)*width*.5,y+floori(i*.5)*height,width*.5-8.,height-7.)
			var label:String=House.FIELDS[i]
			if i==7 and r.field==7:
				label="№ %d"%r.number
			var tone:=TEA if i==0 else DEEP if i==1 else PLATE
			_field("field_"+str(i),rect,"%s   ×%d"%[label,House.FACTORS[i]],tone,r.field==i)


func _field(key:String,area:Rect2,caption:String,color:Color,selected:bool) -> void:
	_box_for(key,area)
	var hot:=area.has_point(inputs.pointer/zoom)
	_plate(area,WARM if selected else color,CHALK if hot else WARM if selected else EDGE,11)
	type(caption,area.get_center(),22 if area.size.x<101 else 20,DEEP if selected else CHALK,2,1,area.size.x-12.)


func _pool(r:Pool) -> void:
	if r.rival or r.table.moving or r.striking>.0:
		return
	var actions:=r.actions()
	var p_width:=minf(259.,w*.223)
	var left_start:=m
	var right_end:=w-m
	var y:=dock_y
	if narrow:
		y=dock_y-button_h-12.
		p_width=w*.408
	_rail([["left","",false],["right","",false]],left_start,left_start+button_h*2.45,y,button_h)
	if r.placement:
		_rail([["up","",false],["down","",false]],right_end-button_h*2.45,right_end,y,button_h)
	else:
		var rect:=Rect2(right_end-p_width,y,p_width,button_h)
		_plate(rect,MAT)
		_box_for("power",rect)
		var text:="Сила  %d%%"%roundi(r.power*100.)
		if not fingers:
			text+="  ·  " + ("↑ ↓" if not inputs.pad else "Стик")
		type(text,rect.get_center()-Vector2.UP*(-11.),19,CHALK,1,1,p_width-22.)
		var channel:=Rect2(rect.position.x+18.,rect.end.y-24.,rect.size.x-36.,8.)
		_strip(channel,r.power,WARM)
		draw_circle(channel.position+Vector2(channel.size.x*r.power,4.),9.,CHALK,true,-1.,true)
	if narrow:
		_rail(actions,m,w-m,dock_y,button_h)
	else:
		_rail(actions,m+button_h*2.45+16.,w-m-p_width-16.,dock_y,button_h)


func _bar_meter(text:String,value:float,mark:float,ok:float,ink:Color=AQUA,at:float=-1.) -> void:
	var width:=clampf(w*.377,432.,628.)
	var area:=Rect2((w-width)*.5,(hint_y if at<.0 else at)-29.,width,51.)
	_plate(area,MAT,EDGE,14)
	var tw:=minf(177.,maxf(111.,_width(text,18)+21.))
	type(text,Vector2(area.position.x+17.,area.get_center().y),18,CHALK,1,0,tw-18.)
	var channel:=Rect2(area.position.x+tw+8.,area.position.y+20.,width-tw-31.,11.)
	box(channel,EDGE,6)
	var lo:=clampf(mark-ok,.0,1.)
	var hi:=clampf(mark+ok,.0,1.)
	var length:=(hi-lo)*channel.size.x
	var pad:=Rect2(channel.position.x+lo*channel.size.x,area.position.y+14.,length,23.)
	box(pad,ink,7)
	var p:=channel.position+Vector2(channel.size.x*clampf(value,.0,1.),channel.size.y*.5)
	draw_line(p-Vector2.UP*13.,p+Vector2.UP*13.,DEEP,8.,true)
	draw_line(p-Vector2.UP*14.,p+Vector2.UP*14.,CHALK,5.,true)


func _scrap(r:Rally) -> void:
	var playing:=r.mode in ["air","windup"]
	var available:=r.game==Rally.Event.SHOW
	var hit:="Поймай!" if r.segment==Rally.CATCH else "В сторону!" if r.segment==Rally.AVOID else "Прыжок!" if r.segment==Rally.BOUNCE else "Отбей!"
	var at_y:=head_y+43.
	var area:=Rect2(m,at_y-31.,216.,61.)
	_plate(area,MAT,EDGE,16)
	for i in 3:
		_star(Vector2(m+28.+i*31.,at_y),14.,WARM if r.remaining>i else EDGE)
	var damage:=int(r.book.disturbance.damage)
	type("%d ₽"%damage,Vector2(m+195.,at_y),21,ALERT if damage else CHALK,2,2,85.)
	if playing and not r.passed:
		var arrival:=r.launch-r.air+(r.charge if r.mode=="windup" else .0)
		var go:=arrival<=.293 and arrival>.0
		var incoming:String="По дуге" if r.segment==Rally.BOUNCE else ["Слева","По центру","Справа"][r.aim]
		if r.game==Rally.Event.TRAY or r.game==Rally.Event.RETURN:
			incoming=["Налево","В центр","Направо"][r.aim]
		var label:String=hit if go else "Шаг вбок" if available and r.segment==Rally.THROW else incoming
		if r.segment==Rally.AVOID:
			label="Шаг вбок"
		var rect:=Rect2(w-m-227.,at_y-31.,227.,66.)
		_plate(rect,WARM if go else MAT,AQUA if go else EDGE,16)
		type(label,rect.get_center()-Vector2.DOWN*6.,23,DEEP if go else CHALK,2,1,203.)
		_strip(Rect2(rect.position.x+18.,rect.end.y-18.,191.,6.),1.-arrival/2.,DEEP if go else AQUA)
	_rail(r.actions(),m,w-m,dock_y,button_h)
	if r.mode=="pop":
		_pill("Спасай посуду! Шаг вбок и лови",Vector2(w*.5,hint_y),w-2.*m,WARM,MAT,20)
	elif playing and r.time<9.2:
		_pill(r.instruction,Vector2(w*.5,hint_y),w-2.*m,CHALK,MAT,18)


func _dining(r:Meal) -> void:
	match r.id:
		"canteen":
			if r.course<2:
				_pill("Веди тарелку к кольцу",Vector2(w*.5,hint_y),w-2.*m)
		"dinner":
			_pill("%s   ·   %s"%[r.guest,r.call],Vector2(w*.5,hint_y),w-m*2.,WARM)
		"wine":
			if r.mode in ["drip","pour"]:
				_bar_meter("Уровень",r.height,r.goal,(r.maximum-r.minimum)*.5)
			elif r.mode=="serve":
				_pill("Выбери    № %d"%r.bottles[r.order],Vector2(w*.5,hint_y),w-m*2.,WARM)


func _after(r:After) -> void:
	match r.id:
		"sauna":
			var left:=maxf(.0,2.31-r.comfort)
			_bar_meter("Держи  %.1f с"%left,r.warmth,r.goal,r.margin)
		"lounge":
			if r.mode=="aim":
				_pill("В кольцо у %s"%r._dative(r.guest),Vector2(w*.5,hint_y),w-2.*m)
		"sleepover":
			if r.mode in ["peek","search","inspect"]:
				_pill("Ключи  ·  Билет  ·  Сумка",Vector2(w*.5,hint_y),w-2.*m,WARM)


func _mix(r:Vinyl) -> void:
	if r.mode=="seek":
		var side:="Левая" if r.side==0 else "Правая"
		_pill("%s   ·   дорожка %d / 4"%( [side,r.cursor+1] ),Vector2(w*.5,hint_y),w-m*2.,AQUA if r.cursor==r.target else CHALK)
	elif r.mode=="mix":
		_bar_meter("Своди!" if absf(r.phase_error)<r.LOCK else "В центр",.5+.5*r.phase_error/PI,.5,.5*r.LOCK/PI)


# Put the best five side by side with their owner and mark the leading hand.
# Keeping the middle clear preserves the three rows of physical cards.
func _showdown(r:House) -> void:
	var side:=minf(337.,w*.276) if not narrow else (w-2.*m-15.)*.5
	var height:=129.
	var top:=dock_y-height-16.
	var hand:=r.cards
	for person in 2:
		var x:=m if person==0 else w-m-side
		var rect:=Rect2(x,top,side,height)
		var hero:=person==0
		var folded:=r.folded if hero else r.rival_folded
		var winner:=r.win if hero else not r.win
		var name:="Артём" if hero else "Тимур"
		var tint:=WARM if r.split else AQUA if winner else SOFT
		var summary:Dictionary=hand.evaluation if hero else hand.rival_evaluation
		var caption:=str(summary.name)
		if folded:
			caption="Пас"
		elif not hand.revealed and not hero:
			caption="Карты закрыты"
		var x1:=x+22.
		_plate(rect,MAT,tint if winner or r.split else EDGE,16)
		if winner and not r.split:
			_star(Vector2(x1+11.,top+28.),13.,tint)
			x1+=33.
		type(name,Vector2(x1,top+28.),22,tint,2,0,side*.54-38.)
		var mark:=("Ничья" if r.split else "Выиграл" if winner else "Пас" if folded else "")
		if hero:
			mark="Касса закрыта" if r._data.has("unpaid") else "%+d ₽"%r.net if r.bet else "Проба"
		type(mark,Vector2(rect.end.x-18.,top+28.),21,ALERT if hero and r.net<0 else tint,2,2,side*.394)
		var at:=rect.get_center().x
		if folded or (not hero and not hand.revealed):
			type(caption,Vector2(at,top+83.),22,SOFT,1,1,side-32.)
			continue
		type(caption,Vector2(at,top+59.),22,CHALK,1,1,side-32.)
		var values:Array=summary.cards.duplicate()
		values.sort_custom(_high_card)
		var unit:=minf(58.,(side-27.)*.2)
		for i in values.size():
			var card:int=values[i]
			var pos:=Vector2(at+(i-.5*(values.size()-1))*unit,top+96.)
			_rank(pos,unit-5.,card,card in hand.board)


func _high_card(a:int,b:int) -> bool:
	return a>b


func _rank(c:Vector2,width:float,value:int,common:bool) -> void:
	var card:=Rect2(c.x-width*.5,c.y-17.,width,34.)
	var k:=value%4
	var tint:=Color("#bf2342") if k in [1,2] else DEEP
	box(card,CHALK if common else WARM,5)
	type(House.Poker.label(value),c-Vector2.RIGHT*8.,19,tint,2,1,width*.52)
	var v:=c+Vector2.RIGHT*(width*.248)
	var dx:=Vector2.RIGHT*minf(8.4,width*.176)
	var dy:=Vector2.DOWN*9.2
	if k==1:
		draw_colored_polygon(PackedVector2Array([v-dy,v+dx*.822,v+dy,v-dx*.822]),tint)
		return
	if k in [0,3]:
		draw_colored_polygon(PackedVector2Array([v-dx*.382+dy,v+dx*.382+dy,v]),tint)
	if k==0:
		for offset in [-dy*.51,-dx*.48+dy*.025,dx*.48+dy*.025]:
			draw_circle(v+offset,3.731,tint,true,-1.,true)
		return
	if k==3:
		dy=-dy
	for s in [-1.,1.]:
		draw_circle(v+dx*.402*s-dy*.298,3.723,tint,true,-1.,true)
	draw_colored_polygon(PackedVector2Array([v-dx*.823,v-dy*.54,v+dx*.823,v+dy*.831]),tint)


func _gambling(r:House) -> void:
	if r.id=="poker":
		_showdown(r)
		return
	var tint:=AQUA if r.status=="won" else ALERT if r.status=="lost" else WARM
	var x:=w*.5
	var y:=hint_y-1.
	var width:=w*.73
	if r.id=="roulette":
		if vertical:
			y=head_y+152.
		else:
			x=w*.693
			width=w*.514
	var title:="Выигрыш" if r.status=="won" else "Без выигрыша"
	if r.bet==0:
		title="Проба"
	var result:=r.response.trim_suffix("   ·   Проба")
	_pill(title+"    ·    "+result,Vector2(x,y),width,tint,MAT,23 if fingers else 21)

