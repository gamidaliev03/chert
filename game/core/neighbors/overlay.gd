extends Control

const Run := preload("res://core/neighbors/run.gd")
const Plan := preload("res://core/neighbors/plan.gd")
const Favor := preload("res://core/neighbors/favor.gd")
const Stage := preload("res://world/neighbors/stage.gd")
const Keys := preload("res://core/neighbors/keys.gd")
const G := preload("res://core/neighbors/glyphs.gd")
const Hours := preload("res://core/neighbors/hours.gd")
const FACE := preload("res://ui/fonts/GolosText.ttf")
const MINT := G.MINT
const GOLD := G.GOLD
const RED := G.CORAL
const WHITE := G.IVORY
const NAVY := G.DARK
const TEAL := G.GLASS
const DIM := G.MUTE

var run: Run
var stage: Stage
var keys: Keys
var paused := false
var index := 0
var line_id := ""
var voice := ""
var speech := .0
var hint := ""
var glyph := "star"
var hint_left := .0
var caution := false
var targets: Array[Dictionary] = []
var w := 1280.
var h := 720.
var ui := 1.
var stamp := .0
var dots: Array[Dictionary] = []
var bonus := .0
var guide := .0
var _speaker := ""
var _bold := FontVariation.new()
var _shape := StyleBoxFlat.new()
var _hand := .0
var _tip := .0


func prepare(session: Run, scene: Stage, controls: Keys) -> void:
	name = "Подъезд"
	run = session
	stage = scene
	_attach(controls)


func _attach(controls: Keys) -> void:
	keys = controls
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bold.base_font = FACE
	_bold.variation_opentype = {0x77676874:810.}
	_shape.anti_aliasing = true
	resized.connect(_resize)
	_resize()


func _resize() -> void:
	keys.layout(size)
	ui = keys.ui
	w = size.x/ui
	h = size.y/ui
	queue_redraw()


func step(dt: float) -> void:
	stamp += dt
	guide = maxf(.0,guide-dt)
	hint_left = maxf(.0,hint_left-dt)
	speech = maxf(.0,speech-dt)
	bonus = maxf(.0,bonus-dt)
	_hand = maxf(.0,_hand-dt)
	_tip = maxf(.0,_tip-dt)
	for i in range(dots.size()-1,-1,-1):
		var item: Dictionary = dots[i]
		item.t += dt
		if item.t>.631:
			dots.remove_at(i)
	queue_redraw()


func event(ev: Dictionary) -> void:
	match str(ev.kind):
		"tip":
			hint = ev.text
			glyph = ev.icon
			caution = ev.warning
			hint_left = 2.48
		"tap","bang":
			_hand = .228
		"clear","tuned","cash":
			bonus = .707
		"point":
			guide = 3.21
		"hit","miss":
			_tip = .317
			if ev.kind=="hit" and run.favor:
				var origin := Vector2(w*.5,h*.7)
				if run.favor.kind=="leak":
					origin = _point(run.feet+Vector2.UP*.55,1.08)
				if run.favor.kind=="post":
					origin = _point(Plan.MAIL,Favor.FACE+(ev.lane-1)*Favor.STEP)
				_sparks(origin,Favor.ACCENT[ev.lane])
	if ev.kind in ["clear","tuned","cash"]:
		_sparks(_point(run.feet,1.362),GOLD)


func talk(id: String,flat: int,line: Dictionary) -> void:
	if line.is_empty():
		return
	line_id = id
	voice = str(line.line)
	_speaker = str(run.home.data(flat).name).get_slice(" ",0)
	speech = float(line.seconds)+.502


func _sparks(p: Vector2,tint: Color) -> void:
	if stage.reduced:
		return
	for i in 9:
		dots.append({"at":p,"t":.0,"v":Vector2.from_angle(-PI*.88+.303*i)*(133.+74.*sin(i*4.093)),"tint":tint})


func _point(p: Vector2,up: float) -> Vector2:
	return stage.point(Plan.world(p,run.level,up))/ui


func _pill(rect: Rect2,color: Color,radius := 14.,edge := Color.TRANSPARENT,thick := 0) -> void:
	_shape.bg_color = color
	_shape.set_corner_radius_all(roundi(radius))
	_shape.set_border_width_all(thick)
	_shape.border_color = edge
	draw_style_box(_shape,rect)


func _string_width(words: String,sz: int,bold := false) -> float:
	var font: Font = _bold if bold else FACE
	return font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x


func _text(at: Vector2,words: String,points: int,color: Color,center := false,
		bold := false,span := 0.) -> void:
	if words.is_empty():
		return
	var font: Font = _bold if bold else FACE
	var pixels := points
	var width := _string_width(words,pixels,bold)
	if span>0. and width>span:
		pixels = maxi(11,floori(pixels*span/width))
		width = _string_width(words,pixels,bold)
	var p := at+Vector2(-width*.5 if center else .0,(font.get_ascent(pixels)-font.get_descent(pixels))*.5)
	draw_string(font,p.round(),words,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)


func _top() -> void:
	var compact := w<898.
	var box_w := minf(287.,w*.45)
	var plate := Rect2(21.,19.,box_w,68.)
	_pill(plate,G.SHADE,13.)
	plate.position.y -= 2.
	_pill(plate,TEAL,13.)
	_pill(Rect2(31.,27.,47.,47.),GOLD,11.)
	_text(Vector2(54.5,49.),str(run.level+1),31,NAVY,true,true)
	_text(Vector2(91.,36.),str(run.place.address),18,WHITE,false,true,box_w-76.)
	_text(Vector2(91.,63.),"Этаж %d/%d   ·   %s"%[run.level+1,run.floors,Hours.text(run.now())],
		15,MINT,false,true,box_w-79.)
	var x := w-272. if not compact else w-216.
	var span := 178. if not compact else 133.
	_pill(Rect2(x,17.,span,68.),TEAL,13.)
	_text(Vector2(x+14.,36.),"%d ₽"%run.home.available(),18,WHITE,false,true,span-19.)
	var v := run.noise
	var color := MINT if v<.431 else (GOLD if v<.763 else RED)
	G.symbol(self,Vector2(x+23.,63.),13.,"ear",color)
	var width := (span-56.)/10.
	for i in 10:
		var high := 7.+1.164*i
		var bar := Rect2(x+42.+width*i,63.-high*.5,width-2.7,high)
		_pill(bar,color if v*10.>.031+i else Color("#39545a"),2.)
	var pause: Vector2 = keys.buttons.get("pause",Vector2(w-46.,45.)*ui)/ui
	draw_circle(pause,26.,TEAL)
	G.symbol(self,pause,14.,"pause")
	if run.heavy():
		var cond: int = run.cargo.durability
		_pill(Rect2(x,94.,span,43.),TEAL,11.)
		G.symbol(self,Vector2(x+23.,115.),12.,"tv",MINT)
		_text(Vector2(x+46.,114.),"%d%%"%cond,17,WHITE,false,true)
		G.symbol(self,Vector2(x+span-21.,115.),13.,"eye" if run.caught else "check",RED if run.caught else MINT)
		var y := 139.
		var piece := run.cargo.strain
		_pill(Rect2(x,y,span,6.),NAVY,3.)
		if piece>.041:
			_pill(Rect2(x,y,span*piece,6.),GOLD if piece<.703 else RED,3.)
	elif run.cargo and run.cargo.kind=="jar":
		_pill(Rect2(x,93.,span,39.),TEAL,11.)
		G.symbol(self,Vector2(x+21.,111.),12.,"jar",GOLD)
		_text(Vector2(x+42.,112.),"Кв. %d"%(run.cargo.goal+1),18,WHITE,false,true,span-53.)
		var piece := run.cargo.strain
		_pill(Rect2(x,133.,span,5.),NAVY,3.)
		if piece>.041:
			_pill(Rect2(x,133.,span*piece,5.),MINT if piece<.719 else RED,3.)
	elif run.cargo and run.cargo.kind=="cat":
		_pill(Rect2(x,94.,span,41.),TEAL,11.)
		G.symbol(self,Vector2(x+21.,114.),13.,"paw",GOLD)
		var following: bool = run.cargo.following
		_text(Vector2(x+43.,114.),"За тобой" if following else "Позови",16,MINT if following else WHITE,false,true,span-46.)


func _marker(spot: Dictionary,current: Dictionary) -> void:
	var type := str(spot.kind)
	var p: Vector2 = spot.at
	var up := 1.081
	var flat := int(spot.flat)
	var color := GOLD
	var icon := str(spot.icon)
	match type:
		"empty","pick","knock","enter","leave","deliver":
			up = 1.175
			p.x = (Plan.DOOR-.3)*Plan.side(flat)
			if type in ["pick","empty"]:
				color = Color("#c0c0f8") if type=="pick" else DIM
			elif type in ["enter","deliver"]:
				color = MINT
			if type=="leave":
				up = .916
				color = DIM
		"exit":
			up = .266
			color = MINT if run.heavy() else DIM
		"up","down":
			up = .47
			color = MINT if run.cargo else WHITE
		"mail":
			up = 1.263
			color = MINT
		"tv","return":
			up = 1.638
			color = GOLD if type=="tv" else DIM
		"feed":
			up = .726
			color = MINT if run.cargo.following else GOLD
		_:
			up = 1.487
			color = MINT
	var here: bool = not current.is_empty() and current.kind==spot.kind and current.flat==flat
	var at := _point(p,up)
	var natural := at
	var rad := 25. if here else 21.
	if keys.method=="touch":
		rad += 6.
	at.x = clampf(at.x,rad+23.,w-rad-23.)
	at.y = clampf(at.y,115.,h-131.)
	if type=="exit":
		at.y = minf(h-134.,at.y)
	if keys.method=="touch" and at.y>h-268. and at.x>w-205.:
		at.y = h-281.
	var center := _point(run.feet,1.05)
	# Leave the whole reach of a hand and its parcel visible. Preserve the
	# side of the doorway as the camera pans past the player's shoulder.
	var handoff := type in ["enter","deliver","leave","pick"] and absf(center.x-at.x)<134. and absf(center.y-at.y)<115.
	if handoff:
		var side := signf(at.x-center.x)
		if absf(at.x-center.x) < 12.:
			side = Plan.side(flat)
		at.x = clampf(center.x+side*maxf(97.+rad,absf(at.x-center.x)),rad+23.,w-rad-23.)
		at.y = clampf(minf(at.y,center.y-98.),151.,h-131.)
	elif absf(center.x-at.x)<52. and absf(center.y-at.y)<85.:
		at.x = clampf(center.x+(69. if at.x>center.x else -69.),45.,w-45.)
	if stage.reduced==false:
		at.y += sin(3.157*stamp+flat)*2.18
	if natural.distance_to(at)>36.:
		draw_line(at,natural.lerp(at,.54 if handoff else .265),Color(color,.59),2.,true)
	if here:
		var pulse := (1.+sin(stamp*5.16))*.5
		draw_arc(at,rad+3.+pulse*4.,.0,TAU,35,Color(color,.576-.32*pulse),2.,true)
	draw_circle(at+Vector2(.0,3.),rad+2.,G.SHADE)
	draw_circle(at,rad+2.,color)
	draw_circle(at,rad,TEAL if not here else color)
	G.symbol(self,at,rad*.637,icon,NAVY if here else color)
	if type in ["knock","empty","pick","deliver"] and run.home.debt(flat)>0:
		var extra := at+Vector2(rad*.736,-rad*.874)
		draw_circle(extra,13.,RED)
		G.symbol(self,extra,9.,"cash",NAVY)
	if guide>.0 and type not in ["enter","leave"]:
		var width := _string_width(spot.text,15,true)+23.
		var q := Vector2(clampf(at.x,.5*width+6.,w-.5*width-6.),at.y+rad+19.)
		_pill(Rect2(q-Vector2(width*.5,13.),Vector2(width,26.)),TEAL,9.)
		_text(q,spot.text,15,WHITE,true,true)
	targets.append({"spot":spot,"at":at*ui,"radius":(rad+18.)*ui})


func target_at(point: Vector2) -> Dictionary:
	var hit: Dictionary = {}
	var dist := INF
	for item: Dictionary in targets:
		var d := point.distance_to(item.at)
		if d<item.radius and d<dist:
			dist = d
			hit = item.spot
	return hit


func _button(rect: Rect2,key: String,words: String,icon: String,accent: Color,ratio := .0) -> void:
	_pill(rect,G.SHADE,15.)
	var p := rect.position
	rect.position.y -= 3.
	_pill(rect,TEAL,15.,Color(accent,.62),1)
	if ratio>.014:
		_pill(Rect2(rect.position,Vector2(rect.size.x*ratio,rect.size.y)),Color(accent,.29),11.)
	_pill(Rect2(p+Vector2(8.,6.),Vector2(35.,34.)),accent,9.)
	_text(p+Vector2(25.,22.),key,19,NAVY,true,true)
	G.symbol(self,p+Vector2(64.,22.),12.5,icon,accent)
	_text(p+Vector2(86.,21.),words,18,WHITE,false,true,rect.size.x-103.)


func _controls(first: Dictionary,second: Dictionary) -> void:
	keys.primary_rect = Rect2()
	keys.second_rect = Rect2()
	var y := h-72.
	var goal := first
	if keys.method=="touch":
		_touch(first,second)
		return
	var pad := keys.method=="pad"
	if first.is_empty() and second.is_empty():
		if run.state=="steps":
			return
		if run.state!="walk":
			return
		if run.elapsed<19. or guide>.0:
			var line := "Стик   ·   A" if pad else "W A S D    •    E    •    Tab"
			_pill(Rect2(w*.5-133.,h-58.,266.,39.),TEAL,13.)
			_text(Vector2(w*.5,h-39.),line,16,WHITE,true,true)
		return
	var one := .0
	var two := .0
	if not first.is_empty():
		one = clampf(_string_width(first.text,18,true)+115.,164.,308.)
	if not second.is_empty():
		two = clampf(_string_width(second.text,18,true)+116.,176.,397.)
	var x := (w-one-two-(13. if one>0. and two>0. else .0))*.5
	if one>0.:
		var area := Rect2(x,y,one,51.)
		keys.primary_rect = Rect2(area.position*ui,area.size*ui)
		_button(area,"A" if pad else "E",goal.text,goal.icon,GOLD)
		x += one+13.
	if two>0.:
		var area := Rect2(x,y,two,51.)
		keys.second_rect = Rect2(area.position*ui,area.size*ui)
		var accent := RED if second.kind in ["pocket","credit","angry"] else MINT
		_button(area,"X" if pad else "Q",second.text,second.icon,accent,run.hold)
		var at := area.get_center()+Vector2(.0,-36.)
		_pill(Rect2(at-Vector2(51.,10.),Vector2(102.,19.)),TEAL,8.)
		_text(at,"УДЕРЖИВАТЬ",11,accent,true,true)


func _touch(first: Dictionary,second: Dictionary) -> void:
	var p := keys.center/ui
	if not run or run.state!="favor" or run.favor.kind=="leak":
		draw_circle(p,82.,Color("#0c24339f"))
		draw_arc(p,81.,.0,TAU,40,Color("#f6eed59c"),2.4,true)
		draw_circle(p+keys.drag*57.,32.,Color("#fff6d8b2"))
	for name_: String in ["act","alt","fast"]:
		var point: Vector2 = keys.buttons[name_]/ui
		var radius: float = Keys.RADIUS[name_]
		var icon := "fast"
		var color := MINT
		if name_=="act":
			icon = str(first.get("icon","hand"))
			color = GOLD if not first.is_empty() else DIM
		elif name_=="alt":
			if second.is_empty():
				continue
			icon = str(second.icon)
			color = RED if second.kind in ["angry","pocket","credit"] else MINT
		elif run and (run.state not in ["walk","steps"] or run.room()>=0):
			continue
		draw_circle(point,radius+2.,Color(color,.873))
		draw_circle(point,radius-2.,NAVY if not keys.held(name_) else color)
		G.symbol(self,point,radius*.522,icon,color if not keys.held(name_) else NAVY)
		if run and name_=="alt" and run.hold>.0:
			draw_arc(point,radius+5.,-PI*.5,-PI*.5+TAU*run.hold,32,MINT,5.,true)
		if name_=="alt" and second.kind in ["pocket","credit","repay","peace"]:
			var text_: String = second.text
			var width := minf(218.,_string_width(text_,15,true)+21.)
			var pos := Vector2(w-23.-width*.5,point.y-radius-24.)
			_pill(Rect2(pos-Vector2(width*.5,14.),Vector2(width,28.)),TEAL,11.)
			_text(pos,text_,15,WHITE,true,true,width-11.)



func _meter() -> void:
	var game := run.favor
	var pulse := .5+.5*sin(stamp*6.)
	var tint: Color = Favor.ACCENT[game.lane]
	var base := Vector2(w*.5,57.)
	var cols := game.needed
	var width := 57.+cols*28.
	if w<882.:
		base.y = 122.
	_pill(Rect2(base.x-width*.5,base.y-22.,width,46.),TEAL,15.)
	for k in cols:
		var at := base+Vector2((k-(cols-1)*.5)*28.,.0)
		var done := k<game.count
		draw_circle(at,9.,MINT if done else Color("#42565a"))
		if done:
			G.symbol(self,at,7.,"check",NAVY)
		elif k==game.count:
			draw_arc(at,10.+pulse*2.,.0,TAU,18,tint,2.,true)
	match game.kind:
		"pick","disc":
			var y := h-153.
			var span := minf(523.,w*.565)
			var center := Vector2(w*.5,y)
			var target := center-Vector2(.263*span,.0)
			var rect := Rect2(center-Vector2(.5*span,39.),Vector2(span,78.))
			_pill(rect,TEAL,27.)
			for k in [-1,0,1]:
				draw_line(center+Vector2(-span*.451,15.*k),center+Vector2(span*.451,15.*k),
					Color("#597677"),1.6,true)
			var hot := game.playable()
			var alpha := .0 if game.played else clampf(1.-game.pulse*2.89,.0,1.)
			var ring := tint if hot else DIM
			draw_circle(target,29.,Color(ring,.28 if hot else .145))
			draw_arc(target,28.,.0,TAU,28,ring,3.7,true)
			if hot:
				draw_arc(target,34.,.0,TAU,28,Color(ring,.52),2.,true)
			var cue := target+Vector2(clampf(-game.pulse,-.111,.922)*span*.736,(game.lane-1)*5.)
			if alpha>.034:
				draw_circle(cue,20.,Color(tint,alpha))
				G.symbol(self,cue,14.,"note",Color(NAVY,alpha))
			if game.tap_age<.308:
				var success := MINT if game.good else RED
				draw_circle(target,24.,success)
				G.symbol(self,target,15.,"check" if game.good else "cross",NAVY)
			elif hot and keys.method!="touch":
				var key := "A" if keys.method=="pad" else "E"
				_text(target-Vector2(.0,54.),key,22,WHITE,true,true)
		"post":
			var slot := _point(Plan.MAIL,Favor.FACE+(game.lane-1)*Favor.STEP)
			var cursor := _point(Plan.MAIL,Favor.FACE+(game.cursor-1.)*Favor.STEP)
			_pill(Rect2(slot-Vector2(56.,21.),Vector2(112.,42.)),Color(tint,.197),8.,tint,3)
			if not game.flying:
				var q := cursor-Vector2(81.,.0)
				draw_circle(q,19.,MINT if game.playable() else GOLD)
				G.symbol(self,q,12.,"arrow",NAVY)
				if game.playable():
					draw_arc(q,23.,.0,TAU,24,MINT,2.,true)
		"leak":
			var drop := Vector2(game.marker.x,game.marker.z)
			var q := _point(drop,2.631)
			var bowl := _point(run.feet+Vector2.UP*.47,1.019)
			draw_circle(q,19.,TEAL)
			G.symbol(self,q,13.,"drop",tint)
			if game.drip<.0:
				draw_arc(q,22.,-PI*.5,-PI*.5+TAU*clampf(1.+game.drip,.02,1.),27,tint,3.,true)
			for sign_ in [-1,1]:
				var side := bowl+Vector2(sign_*65.,.0)
				var col := MINT if game.playable() else WHITE
				draw_circle(side,16.,TEAL)
				draw_polyline(PackedVector2Array([side+Vector2(-4.*sign_,-8.),side+Vector2(5.*sign_,.0),
					side+Vector2(-4.*sign_,8.)]),col,3.,true)


func _banner() -> void:
	if hint_left<=.0 and speech<=.0:
		return
	var body := hint if hint_left>0. else voice
	var icon := glyph if hint_left>0. else "speech"
	var color := RED if caution and hint_left>0. else MINT
	if icon=="speech":
		color = GOLD
	var span := minf(482.,w*.695)
	var width := minf(_string_width(body,18,true)+68.,span)
	var center := Vector2(.5*w,114. if w>=892. else 164.)
	if run.favor:
		center.y += 19.
	var rect := Rect2(center-Vector2(width*.5,22.),Vector2(width,44.))
	_pill(rect,TEAL,17.)
	if icon=="speech":
		draw_circle(Vector2(rect.position.x+25.,center.y),10.,color)
		for k in [-1,0,1]:
			draw_circle(Vector2(rect.position.x+25.+4.*k,center.y),1.36,NAVY)
	else:
		G.symbol(self,Vector2(rect.position.x+25.,center.y),13.,icon,color)
	_text(center+Vector2(12.,.0),body,18,WHITE,true,true,width-48.)


func menu() -> Array:
	if paused:
		return ["Продолжить","Выйти без телевизора" if run.heavy() else "Выйти из дома"]
	return []


func _title() -> String:
	return str(run.place.address)


func _pause() -> void:
	draw_rect(Rect2(.0,.0,w,h),Color("#09151fc3"))
	var rect := Rect2(Vector2(w,h)*.5-Vector2(214.,147.),Vector2(428.,294.))
	_pill(rect,TEAL,24.,Color("#426469"),2)
	_text(rect.get_center()-Vector2(.0,98.),"Пауза",27,WHITE,true,true)
	_text(rect.get_center()-Vector2(.0,63.),_title(),17,DIM,true,false,384.)
	var rows := menu()
	for row in rows.size():
		var r := keys.option_rect(row,rows.size())
		r = Rect2(r.position/ui,r.size/ui)
		_pill(r,GOLD if index==row else Color("#33515b"),12.)
		_text(r.get_center(),str(rows[row]),19,NAVY if index==row else WHITE,true,true,r.size.x-16.)


func _draw() -> void:
	if not run or not is_instance_valid(stage) or size.x<1.:
		return
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*ui)
	targets.clear()
	_top()
	var first := run.primary()
	var second := run.secondary()
	if run.state=="walk":
		for spot: Dictionary in run.spots():
			_marker(spot,first)
	if run.favor:
		_meter()
	for item: Dictionary in dots:
		var t: float = item.t
		var p: Vector2 = item.at+item.v*t+Vector2(.0,139.*t*t)
		G.symbol(self,p,9.*(1.-t/.664),"star",item.tint)
	_banner()
	_controls(first,second)
	if paused:
		_pause()

