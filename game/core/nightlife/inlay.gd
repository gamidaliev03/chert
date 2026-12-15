extends "deco.gd"
## Table inlays, raised pips and track marks. No external suit font is
## needed on platforms where only the city alphabet ships.
const House:=preload("house.gd")
const CRIMSON:=Color("#de2341")
const CHARCOAL:=Color("#192139")
const SUEDE:=Color("#0c6b54")
const CLOVER_INK:=Color("#0e9557")
const CARD:=Vector2(.183,.268)
const FIRE:=Color("#f9a51e")


func wheel(parent:Node3D) -> void:
	disc(Vector3(.0,.01,.0),.397,.034,WALNUT,TIMBER,72,.417)
	disc(Vector3(.0,.034,.0),.254,.027,OAK,TIMBER,64,.239)
	disc(Vector3(.0,.064,.0),.223,.052,WALNUT,TIMBER,60,.148)
	for i in 37:
		var n:int=House.WHEEL[i]
		var color:=CLOVER_INK if not n else CRIMSON if n in House.RED else CHARCOAL
		var angle:=TAU*i/37.
		var a:=angle-PI/37.
		var c:=angle+PI/37.
		band(Vector3.UP*.033,a,c,.252,.343,color.darkened(.27),SOLID)
		band(Vector3.UP*.037,a,c,.34,.412,color,PAGE)
		band(Vector3.UP*.042,a-.004,a+.004,.253,.415,GOLD,METAL)
		rod(Vector3(sin(a)*.249,.04,cos(a)*.249),Vector3(sin(a)*.344,.04,cos(a)*.344),.0038,GOLD,METAL,6)
		var p:=Vector3(sin(angle)*.377,.042,cos(angle)*.377)
		text(parent,p,str(n),.027,.049,IVORY,Vector3(-PI*.5,angle,.0))
	for row in [[.411,.04,.008],[.34,.039,.007],[.251,.052,.014],[.196,.078,.017],[.143,.093,.021],[.084,.102,.011]]:
		rim(Vector3.UP*row[1],row[0],row[2],GOLD,METAL,false,64)
	disc(Vector3.UP*.099,.142,.019,ENAMEL_COLOR,METAL,44,.139)
	star(Vector3.UP*.114,.116,STRAW,8,false,.0,METAL,.648)
	disc(Vector3.UP*.145,.044,.095,GOLD,METAL,18,.024)
	oval(Vector3.UP*.198,Vector3(.035,.032,.035),GOLD,METAL,14)
	for i in 4:
		var p:=Vector3(sin(i*PI*.5)*.137,.162,cos(i*PI*.5)*.137)
		rod(Vector3.UP*.162,p,.0076,GOLD,METAL,8)
		oval(p,Vector3.ONE*.014,GOLD,METAL,10)


const ENAMEL_COLOR:=Color("#164c52")


func dish(p:Vector3) -> void:
	disc(p-Vector3.UP*.012,.564,.059,WALNUT,TIMBER,80,.552)
	disc(p+Vector3.UP*.018,.548,.012,ENAMEL_COLOR,METAL,80)
	rim(p+Vector3.UP*.032,.473,.095,OAK,TIMBER,false,80)
	for i in 80:
		var a:=TAU*i/80.
		var b:=TAU*(i+1)/80.
		var u:=Vector3(sin(a),.0,cos(a))
		var v:=Vector3(sin(b),.0,cos(b))
		var dir:=Vector3.UP*.383-(u+v)*.5
		quad(p+u*.418+Vector3.UP*.021,p+u*.518+Vector3.UP*.091,
			p+v*.518+Vector3.UP*.091,p+v*.418+Vector3.UP*.021,dir,TIMBER,Vector2.ONE,WALNUT.lightened((i%5)*.017))
		quad(p+u*.52+Vector3.UP*.1,p+u*.554+Vector3.UP*.112,
			p+v*.554+Vector3.UP*.112,p+v*.52+Vector3.UP*.1,Vector3.UP,METAL,Vector2.ONE,GOLD)
		quad(p+u*.555+Vector3.UP*.112,p+u*.564,p+v*.564,p+v*.555+Vector3.UP*.112,
			u+v,TIMBER,Vector2.ONE,WALNUT)
	for rad in [.409,.423,.503,.524,.554]:
		rim(p+Vector3.UP*(.035 if rad<.43 else .112),rad,.006,STRAW,METAL,false,80)
	for i in 12:
		var a:=i*TAU/12.
		var v:=Vector3(sin(a),.0,cos(a))
		rod(p+v*.467+Vector3.UP*.071,p+v*.489+Vector3.UP*.09,.007,STRAW,METAL,6)


func chip(p:Vector3,tint:Color,s:=1.) -> void:
	var r:=.041*s
	disc(p,r,.014*s,tint,SOLID,20)
	rim(p+Vector3.UP*.0079*s,r*.655,.003*s,IVORY,SOLID,false,20)
	for i in 6:
		var a:=TAU*i/6.
		band(p+Vector3.UP*.00733*s,a-.156,a+.156,r*.77,r*1.02,IVORY,SOLID)
		var u:=Vector3(sin(a),.0,cos(a))
		rod(p+u*r,p+u*r+Vector3.UP*.003,.0041*s,IVORY,SOLID,6)


func chips(p:Vector3,n:int,tint:Color,s:=1.) -> void:
	for i in n:
		var spot:=p+Vector3(.0019*cos(i*1.16),.0143*(i+.5),.0016*sin(i*2.12))*s
		if i==n-1:
			chip(spot,tint,s)
		else:
			disc(spot,.041*s,.0132*s,tint,SOLID,16)


func suit(p:Vector3,size:float,kind:int,tint:Color) -> void:
	# Diamonds, hearts and spades are cut into a horizontal card face.
	var up:=Vector3.UP
	var x:=Vector3.RIGHT*size
	var z:=Vector3.BACK*size
	if kind==1:
		quad(p-z,p+x*.756,p+z,p-x*.756,up,PAGE,Vector2.ONE,tint)
		return
	if kind==0:
		for shift in [x*.47+z*.038,-x*.47+z*.038,z*-.53]:
			disc(p+shift,size*.416,.00075,tint,PAGE,16)
		quad(p+z*.878-x*.356,p+z*.878+x*.356,p+x*.05,p-x*.05,up,PAGE,Vector2.ONE,tint)
		return
	var dir:=1. if kind==2 else -1.
	var heart:=p-z*dir*.312
	for s:float in [-1.,1.]:
		disc(heart+x*s*.386,.432*size,.00073,tint,PAGE,20)
	quad(p-x*.776,p-z*dir*.493,p+x*.776,p+z*dir*.867,up,PAGE,Vector2.ONE,tint)
	if kind==3:
		quad(p+z*.933-x*.356,p+z*.933+x*.356,p+x*.05,p-x*.05,up,PAGE,Vector2.ONE,tint)


func card(parent:Node3D,value:int) -> void:
	var back:=Color("#263571")
	var suit_index:=value%4
	var face:=CRIMSON if suit_index in [1,2] else CHARCOAL
	var w:=CARD.x
	var h:=CARD.y
	var pad:=Vector3.UP*.0035
	box(Vector3.ZERO,Vector3(w,.006,h),PAGE,IVORY)
	quad(Vector3(-w,-.006,h)*.5,Vector3(w,-.006,h)*.5,Vector3(w,-.006,-h)*.5,Vector3(-w,-.006,-h)*.5,Vector3.DOWN,PAGE,Vector2.ONE,IVORY)
	box(pad,Vector3(w-.009,.00072,h-.009),PAGE,Color("#fffdf7"))
	suit(Vector3.UP*.005,.053,suit_index,face)
	for side:float in [-1.,1.]:
		var p:=Vector3(side*(w*.5-.033),.005,side*(h*.5-.037))
		var yaw:=PI if side>.0 else .0
		text(parent,p,House.Poker.label(value),.036,.049,face,Vector3(-PI*.5,yaw,.0))
		suit(p-Vector3.BACK*.047*side,.015,suit_index,face)
	var previous:=rotation
	rotation*=Basis(Vector3.RIGHT,PI)
	box(Vector3.UP*.0038,Vector3(w-.017,.001,h-.016),SOLID,back)
	for i in 6:
		rim(Vector3.UP*.0048,.018+i*.012,.0022,SKY,SOLID,false,8,TAU,PI/8.)
	star(Vector3.UP*.0052,.039,STRAW,8,false,.0,METAL)
	for s:float in [-1.,1.]:
		star(Vector3(.0,.0053,.097*s),.018,STRAW,4,false,.0,METAL)
	rotation=previous


func symbol(symbol_id:int) -> void:
	var p:=Vector3.BACK*.001
	match symbol_id:
		0:
			badge(p+Vector3(.036,.002,.0),.024,.006,GOLD,METAL,18)
			badge(p+Vector3(.036,.002,.004),.014,.005,IVORY,PAGE,18)
			rod(p+Vector3(-.008,-.031,.004),p+Vector3(-.008,.022,.004),.029,BURGUNDY,SOLID,18,.043)
			rod(p+Vector3(-.008,.017,.004),p+Vector3(-.008,.023,.004),.044,GOLD,METAL,22)
			oval(p+Vector3(-.007,-.031,.008),Vector3(.061,.008,.037),GOLD,METAL,10)
			star(p+Vector3(-.009,-.006,.043),.017,STRAW,4,true)
			for i in 2:
				rod(p+Vector3(-.022+i*.022,.034,.0),p+Vector3(-.018+i*.022,.053,.0),.003,COPPER,SOLID,8)
		1:
			oval(p+Vector3(.009,.0,.0),Vector3(.051,.035,.024),FIRE,METAL,14)
			star(p+Vector3(-.04,.0,.0),.042,BURGUNDY,3,true,-PI*.5,SOLID,.513)
			star(p+Vector3(.006,.026,.0),.022,CORAL,3,true,.0,SOLID,.49)
			badge(p+Vector3(.034,.01,.025),.009,.004,DARK,SOLID,10)
			badge(p+Vector3(.035,.013,.029),.003,.003,IVORY,PAGE,8)
			for k in 3:
				rod(p+Vector3(-.016+.012*k,.014,.025),p+Vector3(-.019+.012*k,-.011,.025),.002,STRAW,SOLID,6)
		2:
			badge(p+Vector3(.0,.036,.0),.013,.006,CORAL,SOLID,12)
			badge(p+Vector3(.0,-.039,.001),.013,.006,WALNUT,SOLID,12)
			rod(p+Vector3(.0,-.028,.009),p+Vector3(.0,.034,.009),.041,GOLD,METAL,16,.021)
			oval(p+Vector3(.0,.017,.009),Vector3(.026,.023,.026),GOLD,METAL,10)
			rod(p+Vector3(.0,-.028,.009),p+Vector3(.0,-.018,.009),.048,FIRE,SOLID,16,.041)
			star(p+Vector3(-.019,.011,.038),.014,IVORY,4)
		3:
			star(p,.062,BURGUNDY,5,true,.0,SOLID,.534)
			star(p+Vector3.BACK*.001,.052,CORAL,5,true,.0,SOLID,.496)
			star(p+Vector3.BACK*.002,.033,STRAW,5,true,.0,METAL,.464)


func drum() -> void:
	var prev:=rotation
	var at:=origin
	var radius:=.249
	for i in 10:
		rotation=prev*Basis(Vector3.RIGHT,TAU*i/10.)
		origin=at+rotation*Vector3.BACK*radius
		box(Vector3(0.,.0,-.014),Vector3(.194,.162,.023),PAGE,IVORY)
		for j:float in [-1.,1.]:
			box(Vector3(.096*j,.0,.0),Vector3(.004,.162,.003),METAL,STRAW)
			box(Vector3(.0,.077*j,.0),Vector3(.181,.003,.002),SOLID,BONE)
		symbol(House.STRIP[i])
	rotation=prev
	origin=at

