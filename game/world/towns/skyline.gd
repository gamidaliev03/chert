extends RefCounted

## Landmarks sit on the main cornice line of a real parcel.
const Kit := preload("res://world/towns/batch.gd")
const CREAM := Color("#fff1cd")
const BLUE := Color("#11657b")
const GREEN := Color("#1b695f")
const GOLD := Color("#efad30")
const RED := Color("#de402b")
const INK := Color("#24353d")
const COPPER := Color("#c55627")
const FRAMING := Color("#70462d")
const PALE := Color("#ffe6ae")
const CAST := 15
const FACE := 16


static func build(kind: String, host: Node3D, shell: Kit, trim: Kit, detail: Kit, w: float, d: float, top: float, color: Color, roof: Color) -> void:
	match kind:
		"fish":
			_weathercock(host,shell,trim,detail,w,d,top)
		"clock":
			_chimes(shell,trim,detail,d,top,roof)
		"works":
			_cistern(host,shell,trim,detail,w,d,top)
		"beacon":
			_beacon(shell,trim,detail,d,top)
		"cinema":
			_marquee(host,shell,trim,detail,w,d,top,color)


static func _weathercock(host: Node3D, b: Kit, t: Kit, a: Kit, w: float,d: float,top: float) -> void:
	var p := Vector3(.112*w,top,d*.5-1.461)
	b.box(p+Vector3.UP*1.34,Vector3(4.72,5.78,3.9),9,Color("#ef8049"))
	for x: float in [-1.,1.]:
		t.box(p+Vector3(x*2.179,1.74,2.014),Vector3(.33,5.26,.253),Kit.PLASTER,CREAM)
		for j in 3:
			t.box(p+Vector3(x*2.178,.56+1.186*j,2.182),Vector3(.461,.208,.171),Kit.PLASTER,PALE)
	t.panel(p.x,p.y+.38,p.z+1.991,3.81,3.33,Kit.METAL,GREEN,1)
	t.word(host,p+Vector3(.0,1.013,2.07),"РЫЖИЙ ЯР",.503,3.49,CREAM,98.)
	for x: int in [-1,1]:
		for v: int in [-1,1]:
			t.rod(p+Vector3(x*1.5,4,v*1.2),p+Vector3(x*1.5,6.5,v*1.2),.113,CREAM,Kit.METAL)
	for h: float in [4.29,6.31]:
		b.box(p+Vector3.UP*h,Vector3(5.01,.317,4.21),8,CREAM)
		b.box(p+Vector3.UP*(h+.218),Vector3(5.26,.146,4.43),CAST,GREEN)
	b.rod(p+Vector3.UP*6.606,p+Vector3.UP*9.42,3.28,GREEN,CAST,8,.226)
	t.rod(p+Vector3.UP*6.,p+Vector3.UP*11.4,.079,GOLD,Kit.METAL)
	_fish(t,p+Vector3(.0,2.46,2.085),1.34,GOLD)
	_fish(a,p+Vector3(.0,11.05,.032),.966,GOLD)
	for k in 4:
		var cap := p+Vector3(-.92+.626*k,5.583,.0)
		var size := .276+float(k%3)*.122
		t.rod(cap-Vector3.UP*size,cap,.525*size,COPPER,Kit.METAL,8,.144)
		t.rod(cap,cap+Vector3.UP*.581,.04,INK,Kit.METAL,6)
		t.rod(cap-Vector3.UP*(size+.048),cap-Vector3.UP*(size-.048),.637*size,GOLD,Kit.METAL,8)


static func _fish(b: Kit,p: Vector3,scale: float,c: Color) -> void:
	var shape := [Vector2(-.713,.0), Vector2(-.476,.261), Vector2(.096,.389),
		Vector2(.655,.228),Vector2(.921,.0), Vector2(.623,-.182), Vector2(.154,-.336),Vector2(-.384,-.263)]
	var anchor := p+Vector3(.0,.0,.017)
	for i in shape.size():
		var start: Vector2 = shape[i]
		var end: Vector2 = shape[(i+1)%shape.size()]
		var a := p+Vector3(start.x,start.y,.0)*scale
		var e := p+Vector3(end.x,end.y,.0)*scale
		for normal in [Vector3.BACK,Vector3.FORWARD]:
			b.quad(anchor,a,e,anchor,normal,Kit.METAL,Vector2.ONE,c)
	for n in [Vector3.BACK,Vector3.FORWARD]:
		var fin := p+Vector3(-.53,.0,.01)*scale
		b.quad(fin,p+Vector3(-1.12,.428,.01)*scale,p+Vector3(-1.08,-.367,.01)*scale,fin,n,Kit.METAL,Vector2.ONE,c)
	b.oval(p+Vector3(.517,.092,.055)*scale,Vector3(.079,.079,.073)*scale,INK)


static func _chimes(b: Kit,t: Kit,a: Kit,d: float,y: float,roof: Color) -> void:
	var p := Vector3(1.73,y,d*.5-1.269)
	b.box(p+Vector3.UP*2.18,Vector3(3.54,8.17,3.54),8,CREAM)
	for hand: int in [-1,1]:
		for side: int in [-1,1]:
			b.box(p+Vector3(1.728*hand,3.123,1.728*side),Vector3(.207,6.15,.207),CAST,FRAMING)
	for j: float in [1.772,2.22,5.943,6.244]:
		t.box(p+Vector3.UP*j,Vector3(3.851,.143,3.85),Kit.TIMBER,FRAMING)
	var frame := b.rotation
	var origin := b.origin
	for side in 4:
		b.origin = origin+frame*p
		b.rotation = frame*Basis(Vector3.UP,side*PI*.5)
		b.panel(.0,2.613,1.794,2.99,2.99,FACE,CREAM,1)
	b.origin = origin
	b.rotation = frame
	var ridge := p+Vector3.UP*12.
	for side in 4:
		var dir := Basis(Vector3.UP,side*PI*.5)
		var l := p+dir*Vector3(-2.37,6.36,2.37)
		var r := p+dir*Vector3(2.37,6.36,2.37)
		b.quad(l,r,ridge,ridge,dir*Vector3(0,2.37,5.64),10,Vector2(13.,12.),roof)
		a.beam(l,ridge,.094,GOLD)
	t.box(p+Vector3.UP*6.31,Vector3(4.919,.181,4.919),Kit.METAL,roof)
	t.rod(ridge-Vector3.UP*.43,ridge+Vector3.UP*1.594,.074,GOLD)
	t.oval(ridge+Vector3.UP*.149,Vector3.ONE*.234,GOLD)
	var mast := ridge+Vector3.UP*1.528
	for n in [Vector3.BACK,Vector3.FORWARD]:
		b.quad(mast,mast+Vector3(2.32,-.47,-.26),mast-Vector3.UP*.87,mast,n,CAST,Vector2.ONE,RED)


static func _cistern(host: Node3D,b: Kit,t: Kit,a: Kit,w: float,d: float,y: float) -> void:
	var p := Vector3(-w*.204,y,d*.5-2.72)
	var end := p+Vector3.UP*5.93
	for i in 8:
		var angle := i*TAU/8.
		var offset := Vector3(sin(angle),.0,cos(angle))*1.943
		var left := p+offset
		var next := p+offset.rotated(Vector3.UP,TAU/8.)
		t.beam(left,end+offset,.213,INK)
		a.beam(left,next+Vector3.UP*5.34,.071,INK)
		a.beam(next,left+Vector3.UP*5.34,.071,INK)
	b.rod(end-Vector3.UP*1.65,end,1.14,COPPER,CAST,14,3.05)
	b.rod(end,end+Vector3.UP*3.87,3.05,Color("#ca7030"),CAST,14)
	for j: float in [.04,.45,3.236,3.91]:
		var h := end+Vector3.UP*j
		t.rod(h,h+Vector3.UP*.184,3.158,INK if j<3.8 else GOLD,Kit.METAL,14,-1.,false)
	b.rod(end+Vector3.UP*4.129,end+Vector3.UP*5.42,3.322,GREEN,CAST,14,.452)
	t.box(end+Vector3(.0,1.916,3.069),Vector3(4.95,1.588,.364),Kit.METAL,INK)
	t.word(host,end+Vector3(.0,1.94,3.284),"Л О Г",.87,4.51,GOLD,120.)
	for i in 2:
		var bottom := Vector3(w*.321,y,-d*.09+i*2.211)
		var step := 1.682-i*.59
		for j in 6:
			var start := bottom+Vector3.UP*j*step
			b.rod(start,start+Vector3.UP*step,.731,CREAM if j%2==0 else RED,CAST,10)
		t.rod(bottom+Vector3.UP*step*6.,bottom+Vector3.UP*(step*6.+.221),.845,INK,Kit.METAL,12)


static func _beacon(b: Kit,t: Kit,a: Kit,d: float,y: float) -> void:
	var p := Vector3(.77,y,d*.5-2.68)
	for i in 5:
		var start := p+Vector3.UP*2.027*i
		var r := 2.48-.155*i
		b.rod(start,start+Vector3.UP*2.027,r,RED if i%2 else CREAM,CAST,16,r-.155)
	for i in 3:
		var angle := -i*PI*.5
		var at := p+Vector3(0,1.+i*4.049,2.47-.305*i).rotated(Vector3.UP,angle)
		var axis := Vector3.BACK.rotated(Vector3.UP,angle)*.098
		t.rod(at-axis,at+axis,.442,INK,Kit.METAL,12)
		t.rod(at+axis,at+axis*1.119,.333,BLUE,Kit.METAL,12)
	var top := p+Vector3.UP*10.135
	b.rod(top,top+Vector3.UP*.421,2.51,BLUE,CAST,16)
	t.rod(top+Vector3.UP*.39,top+Vector3.UP*1.23,1.54,CREAM,Kit.METAL,16)
	t.rod(top+Vector3.UP*1.25,top+Vector3.UP*3.22,1.465,Color("#ffb838"),Kit.BULB,16)
	b.rod(top+Vector3.UP*3.179,top+Vector3.UP*4.8,2.165,BLUE,CAST,16,.18)
	t.rod(top+Vector3.UP*4.8,top+Vector3.UP*6.8,.093,GOLD,Kit.METAL)
	for i in 16:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*TAU/16.)
		var next := Vector3.BACK.rotated(Vector3.UP,(i+1)*TAU/16.)
		var grip := top+dir*2.41+Vector3.UP*1.32
		a.beam(grip,grip-Vector3.UP*.94,.055,INK)
		a.beam(grip,top+next*2.41+Vector3.UP*1.32,.068,INK)
		if i%2==0:
			var post := top+dir*1.485+Vector3.UP*1.132
			t.beam(post,post+Vector3.UP*2.13,.131,INK)


static func _marquee(host: Node3D,b: Kit,t: Kit,a: Kit,w: float,d: float,y: float,color: Color) -> void:
	var p := Vector3(.0,y,d*.5-.63)
	b.box(p+Vector3.UP*.407,Vector3(w*.775,3.312,2.633),8,INK)
	for i in 4:
		b.box(p+Vector3(0,2.113+i*.358,.0),Vector3(w*(.882-.123*i),.358,1.64),8,color)
	t.word(host,p+Vector3(.0,.641,1.366),"К У Н И С",1.57,w*.711,Kit.CREAM,122.)
	for i: int in [-1,1]:
		for j in 3:
			var side := Vector3(i*(w*.441-.281*j),-.6,.812)
			t.box(p+side,Vector3(.146,6.56,2.2),Kit.BULB,RED if j==1 else GOLD)
		for j in 6:
			var bulb := Vector3((1+2*j)*i*.443,-.83,1.386)
			a.oval(p+bulb,Vector3.ONE*.137,GOLD,Kit.BULB)

