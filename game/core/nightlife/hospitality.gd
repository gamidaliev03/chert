extends "marquee.gd"
## Furniture and tableware for the restaurant, lounge and guest room.
const HONEY:=Color("#e59436")
const CERAMIC:=Color("#fff0cd")
const INK_BLUE:=Color("#355d9e")
const LEMON:=Color("#ffc934")
const RED_CLOTH:=Color("#b92c43")
const OCEAN:=Color("#147467")
const FERN:=Color("#659140")
const STOVE:=Color("#283039")
const CRUST:=Color("#c17331")
const LINEN:=Color("#efe0b8")
const CLOUD:=Color("#ffe2b6")
const JAM:=Color("#9e222f")
const CHEESE:=Color("#e9c176")
const GRAPE:=Color("#5d3558")


func planks(z:float,tint:=OAK) -> void:
	box(Vector3(.0,1.516,z-.066),Vector3(10.,3.27,.107),CLOTH,WALNUT)
	for k in 20:
		var p:=Vector3(.0,(k+.5)*.154,z)
		box(p,Vector3(10.,.15,.067),TIMBER,tint.lightened(.089*(.5+.5*cos(k*5.37))))
		for side:float in [-1.,1.]:
			disc(p+Vector3(.0,.0,-.017),.011,.06,GOLD,METAL,6)
	for k in 7:
		var p:=Vector3((k-3)*1.247,1.46,z+.033)
		box(p,Vector3(.061,3.02,.126),TIMBER,WALNUT)
		for j in 5:
			badge(p+Vector3(.0,(j-2)*.53,.073),.013,.015,GOLD,METAL,8)


func curls(p:Vector3,width:float,tint:Color) -> void:
	var n:=ceili(width/.147)
	for i in n:
		var x:=p+Vector3((i-.5*(n-1))*width/n,.0,.0)
		star(x,.065,tint,4,true,.0,CLOTH,.562)
		star(x+Vector3.BACK*.002,.028,IVORY,4,true,.0,PAGE,.731)


func jug(p:Vector3,s:float,tint:Color) -> void:
	disc(p+Vector3.UP*.034*s,.093*s,.068*s,tint,GLAZE,16,.115*s)
	disc(p+Vector3.UP*.144*s,.116*s,.158*s,tint,GLAZE,20,.082*s)
	disc(p+Vector3.UP*.227*s,.084*s,.033*s,GOLD,METAL,20)
	for i in 10:
		var a:=TAU*i/10.
		var q:=p+Vector3(sin(a)*.104,.126,cos(a)*.104)*s
		oval(q,Vector3.ONE*.016*s,STRAW,GLAZE,8)


func flowers(p:Vector3,s:=1.) -> void:
	jug(p,s,INK_BLUE)
	for i in 11:
		var a:=i*2.18
		var tip:=p+Vector3(.187*sin(a),.51+.121*sin(i*6.837),.11*cos(a))*s
		rod(p+Vector3.UP*.172*s,tip,.006*s,FERN,FOLIAGE,6)
		var tint:Color=[LEMON,CORAL,IVORY,MAGENTA][i%4]
		_flower(tip,.066*s,a,tint)


func ringbread(p:Vector3,r:float,tint:=CRUST,plain:=false) -> void:
	for i in 20:
		var a:=TAU*i/20.
		var b:=TAU*(i+1)/20.
		var v:=Vector3(cos(a),.0,sin(a))*r
		var w:=Vector3(cos(b),.0,sin(b))*r
		var col:=tint.lightened(.026*(i%3))
		rod(p+v*.718,p+w*.718,r*.28,col,SOLID,8,-1.,false)
		if not plain and i%3==0:
			oval(p+v*.718+Vector3.UP*.264*r,Vector3(.069,.034,.056)*r,IVORY,SOLID,6)


func saucer(p:Vector3,r:float,tint:=INK_BLUE) -> void:
	disc(p+Vector3.UP*(r*.083),r*.753,.147*r,CERAMIC,GLAZE,24,r)
	rim(p+Vector3.UP*.158*r,r*.913,r*.044,tint,GLAZE,false,24)
	rim(p+Vector3.UP*.159*r,r*.702,r*.027,GOLD,METAL,false,24)


func teacup(p:Vector3,s:=1.,tint:=INK_BLUE,lemon:=false) -> void:
	disc(p+Vector3.UP*.056*s,.059*s,.109*s,CERAMIC,GLAZE,20,.081*s)
	disc(p+Vector3.UP*.11*s,.071*s,.003*s,Color("#773524"),GLAZE,20)
	rim(p+Vector3.UP*.111*s,.077*s,.006*s,GOLD,METAL,false,20)
	disc(p+Vector3.UP*.081*s,.076*s,.011*s,tint,GLAZE,20)
	for i in 6:
		var a:=TAU*i/6.
		var q:=p+Vector3(sin(a)*.067,.044,cos(a)*.067)*s
		oval(q,Vector3(.012,.017,.011)*s,tint,GLAZE,6)
	for j in 10:
		var a:=PI*(j/10.-.5)
		var b:=a+.1*PI
		rod(p+Vector3(.068+.041*cos(a),.061+.034*sin(a),.0)*s,
			p+Vector3(.068+.041*cos(b),.061+.034*sin(b),.0)*s,.009*s,CERAMIC,GLAZE,6)
	if lemon:
		badge(p+Vector3(-.038,.126,.063)*s,.039*s,.012*s,LEMON,SOLID,16)
		star(p+Vector3(-.038,.126,.07)*s,.036*s,IVORY,6,true,.0,PAGE,.27)


func kettle(p:Vector3,s:=1.) -> void:
	for i in 3:
		var a:=i*TAU/3.
		var q:=p+Vector3(sin(a)*.146,.0,cos(a)*.146)*s
		rod(q,q+Vector3.UP*.081*s,.027*s,GOLD,METAL,10,.023*s)
	disc(p+Vector3.UP*.09*s,.236*s,.048*s,GOLD,METAL,20,.188*s)
	disc(p+Vector3.UP*.175*s,.153*s,.131*s,COPPER,METAL,20,.174*s)
	oval(p+Vector3.UP*.388*s,Vector3(.263,.245,.263)*s,BRASS,METAL,20)
	for i in 8:
		var t:=TAU*i/8.
		var axis:=Vector3(sin(t),.0,cos(t))
		var q:=p+axis*.244*s+Vector3.UP*.388*s
		oval(q,Vector3(.019,.091,.019)*s,GOLD,METAL,8)
	disc(p+Vector3.UP*.582*s,.207*s,.055*s,BRASS,METAL,24,.231*s)
	disc(p+Vector3.UP*.623*s,.199*s,.046*s,GOLD,METAL,22,.119*s)
	disc(p+Vector3.UP*.705*s,.087*s,.13*s,COPPER,METAL,18)
	for j in 2:
		var q:=p+Vector3.UP*(.665+j*.096)*s
		disc(q,.1*s,.021*s,BRASS,METAL,20)
	for side:float in [-1.,1.]:
		var spot:=p+Vector3(side*.184,.46,.0)*s
		for j:float in [-1.,1.]:
			var q:=spot+Vector3.UP*j*.077*s
			rod(q,q+Vector3.RIGHT*.157*s*side,.019*s,GOLD,METAL,8)
		var q:=spot+Vector3.RIGHT*.346*s*side*.986-Vector3.RIGHT*.184*s*side
		rod(q-Vector3.UP*.091*s,q+Vector3.UP*.091*s,.027*s,DARK,TIMBER,10)
	var spout:=p+Vector3(.0,.304,.231)*s
	rod(spout,spout+Vector3.BACK*.124*s,.027*s,GOLD,METAL,12)
	rod(spout+Vector3.BACK*.124*s,spout+Vector3(.0,-.076,.124)*s,.028*s,COPPER,METAL,12)
	rod(spout+Vector3(.0,.0,.092)*s,spout+Vector3(.0,.067,.092)*s,.012*s,GOLD,METAL,8)
	rod(spout+Vector3(-.053,.063,.092)*s,spout+Vector3(.053,.063,.092)*s,.019*s,DARK,TIMBER,10)


func chair(p:Vector3,tint:Color) -> void:
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var q:=p+Vector3(.204*x,.0,.181*z)
			rod(q,q+Vector3.UP*.512,.028,WALNUT,TIMBER,8)
	box(p+Vector3.UP*.439,Vector3(.528,.113,.536),CLOTH,tint)
	box(p+Vector3(.0,.748,-.224),Vector3(.487,.586,.099),TIMBER,WALNUT)
	box(p+Vector3(.0,.77,-.167),Vector3(.413,.402,.068),CLOTH,tint)
	for i in 4:
		badge(p+Vector3((i-1.5)*.083,.878,-.131),.014,.019,STRAW,METAL,8)


func bench_seat(p:Vector3,w:float,soft:=false) -> void:
	if soft:
		box(p+Vector3.UP*.229,Vector3(w,.391,.861),CLOTH,OCEAN)
		box(p+Vector3(.0,.724,-.392),Vector3(w,.822,.176),CLOTH,OCEAN)
		for i in 3:
			var q:=p+Vector3((i-1)*w*.328,.423,.0)
			box(q,Vector3(w*.317,.091,.827),CLOTH,OCEAN.lightened(.063))
			box(q+Vector3(.0,.348,-.281),Vector3(w*.318,.651,.146),CLOTH,OCEAN.lightened(.119))
			for n in 4:
				badge(q+Vector3((n-1.5)*.161,.477,-.199),.022,.017,GOLD,METAL,10)
		for side:float in [-1.,1.]:
			var arm:=p+Vector3(side*w*.5,.517,.008)
			box(arm,Vector3(.211,.529,.86),CLOTH,OCEAN)
			rod(arm+Vector3(.0,.263,-.39),arm+Vector3(.0,.263,.401),.113,OCEAN.lightened(.118),CLOTH,14)
		return
	for i in 5:
		box(p+Vector3(.0,.431,(i-2.)*.124),Vector3(w,.067,.118),TIMBER,OAK.lightened(i*.015))
	for i in 4:
		box(p+Vector3(.0,.58+.141*i,-.298),Vector3(w,.123,.087),TIMBER,OAK)
	for i in 4:
		var q:=p+Vector3((i-1.5)*w*.284,.0,.0)
		box(q+Vector3(.0,.239,.212),Vector3(.093,.479,.114),TIMBER,WALNUT)
		box(q+Vector3(.0,.526,-.312),Vector3(.094,1.049,.121),TIMBER,WALNUT)


func table(p:Vector3,w:float,d:float,tint:=RED_CLOTH) -> void:
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var q:=p+Vector3(x*(w*.5-.163),.0,z*(d*.5-.117))
			rod(q,q+Vector3.UP*.688,.042,WALNUT,TIMBER,12,.066)
	box(p+Vector3.UP*.654,Vector3(w,.135,d),TIMBER,WALNUT)
	box(p+Vector3.UP*.733,Vector3(w+.022,.026,d+.022),CLOTH,tint)
	box(p+Vector3(.0,.658,d*.5+.014),Vector3(w+.04,.186,.019),CLOTH,tint)
	curls(p+Vector3(.0,.642,d*.5+.031),w-.08,CERAMIC)


func cushion(tint:Color) -> void:
	box(Vector3.ZERO,Vector3(.424,.132,.374),CLOTH,tint)
	oval(Vector3.UP*.049,Vector3(.247,.094,.203),tint.lightened(.055),CLOTH,16)
	for i in 4:
		var a:=TAU*i/4.+PI*.25
		var p:=Vector3(sin(a)*.273,.013,cos(a)*.246)
		oval(p,Vector3(.047,.071,.049),tint,CLOTH,10)
		oval(p*1.136,Vector3.ONE*.025,GOLD,METAL,8)
	star(Vector3.UP*.146,.117,CERAMIC,8,false,.0,CLOTH,.734)
	star(Vector3.UP*.15,.061,tint,5,false,.0,PAGE,.515)

