extends "hospitality.gd"
## A tiled bar, a seaside courtyard, a kitchen pass and a vineyard.
const WALL:=Color("#e7b576")
const TWILIGHT:=Color("#4e477c")
const MOON:=Color("#ffb982")
const INK_GREEN:=Color("#194943")
const TILE:=Color("#2a6970")
const WATER:=Color("#16618c")
const SAGE:=Color("#69a463")
const LIME:=Color("#b6da46")
const BEET:=Color("#d6354c")


func pub(parent:Node3D,paint:Material,title:String,flavor:int) -> void:
	var accent:Color=[OCEAN,SEA,RED_CLOTH,INDIGO,GRAPE][flavor]
	box(Vector3(.0,1.471,-2.114),Vector3(9.621,3.481,.231),CLOTH,INK_GREEN)
	for i in 14:
		for j in 6:
			var p:=Vector3((i-6.5)*.58,.236+j*.456,-1.991)
			box(p,Vector3(.569,.445,.068),GLAZE,accent.lightened(.023*((i*3+j)%4)))
			var k:=p+Vector3.BACK*.037
			star(k,.147,OCEAN if i%2 else SAGE,8,true,.0,CLOTH,.66)
			star(k+Vector3.BACK*.002,.106,INK_GREEN,4)
	box(Vector3(.0,.431,-1.522),Vector3(7.882,.862,.574),TIMBER,WALNUT)
	box(Vector3(.0,.889,-1.519),Vector3(8.,.087,.64),TIMBER,OAK)
	box(Vector3(.0,.889,-1.18),Vector3(8.,.031,.026),METAL,GOLD)
	for side:float in [-1.,1.]:
		shelf(Vector3(side*2.112,1.008,-1.785),1.663,4)
		for i in 5:
			var p:=Vector3(side*(.487+i*.154),.935,-1.515)
			bottle(p,.838+sin(i*3.75)*.24,[OCEAN,RED_VELVET,GOLD][i%3])
		for j in 2:
			var p:=Vector3(side*(2.08+.499*j),2.394,-.921)
			rod(p,p+Vector3.UP*1.183,.014,INDIGO,METAL,8)
			disc(p,.203,.239,accent,METAL,20,.077)
			rim(p-Vector3.UP*.099,.194,.015,BRASS,METAL,false,18)
			oval(p-Vector3.UP*.116,Vector3(.114,.091,.114),STRAW,BULB,14)
			bloom(parent,p-Vector3.UP*.17,.764,1.137,Color(STRAW,.413))
	var p:=Vector3(.0,2.539,-1.684)
	box(p,Vector3(2.578,.381,.167),CLOTH,INDIGO)
	outline(p+Vector3.BACK*.096,Vector2(2.537,.326),.028,.023,BRASS)
	text(parent,p+Vector3.BACK*.114,title.to_upper(),.198,2.268,STRAW)
	for s:float in [-1.,1.]:
		star(p+Vector3(s*1.448,.0,.123),.125,STRAW,5)
		star(p+Vector3(s*1.448,.0,.126),.069,MAGENTA,5)
	var tap:=Vector3(.0,.935,-1.399)
	for i in 3:
		var q:=tap+Vector3.RIGHT*(i-1)*.221
		disc(q+Vector3.UP*.081,.042,.163,BRASS,METAL,14)
		rod(q+Vector3.UP*.133,q+Vector3(.0,.133,.082),.026,BRASS,METAL,12)
		badge(q+Vector3.UP*.186,.058,.046,[CORAL,CYAN,STRAW][i],GLAZE,18)
		star(q+Vector3(.0,.186,.026),.042,IVORY,5)
	bake(parent,paint,"TiledCounter")


func mug(style:int) -> void:
	var tint:Color=[HONEY,BEET,OCEAN,SEA,CRUST][style%5]
	disc(Vector3.UP*.074,.078,.148,tint,GLAZE,18,.091)
	disc(Vector3.UP*.018,.082,.028,STRAW,METAL,18)
	rim(Vector3.UP*.137,.089,.006,STRAW,METAL,false,18)
	rim(Vector3(.09,.082,.0),.052,.013,STRAW,GLAZE,true,14)
	badge(Vector3(.0,.079,.079),.049,.016,CERAMIC,GLAZE,16)
	star(Vector3(.0,.078,.089),.039,tint,5,true,.0,CLOTH)
	disc(Vector3.UP*.151,.089,.021,CERAMIC,CLOTH,18)
	for i in 6:
		var a:=TAU*i/6.
		oval(Vector3(.069*sin(a),.153,.066*cos(a)),Vector3(.036,.028,.038),IVORY,CLOTH,8)


func bow(p:Vector3,scale:float) -> void:
	for s:float in [-1.,1.]:
		rod(p,p+Vector3.RIGHT*.087*scale*s,.019*scale,CORAL,CLOTH,8,.053*scale)
	oval(p+Vector3.BACK*.023,Vector3.ONE*.032*scale,STRAW,METAL,10)



func dill(p:Vector3,s:=1.) -> void:
	for i in 7:
		var a:=i*2.392
		var d:=Vector3(.121*sin(a),.247+.041*sin(i*6.826),.11*cos(a))*s
		var end:=p+d
		rod(p,end,.005*s,FERN,FOLIAGE,6)
		for j in 5:
			var t:=(.437+j*.123)
			var side:=(j%2)*2.-1.
			var tip:=p+d*t+Vector3(.059*cos(a)*side,.027,-.052*sin(a)*side)*s
			rod(p+d*t,tip,.011*s,SAGE if j%2 else FERN,FOLIAGE,6,.001*s)
		oval(end,Vector3.ONE*.014*s,LIME,FOLIAGE,6)


func food(i:int,p:Vector3,s:=1.) -> void:
	match i:
		0:
			oval(p,Vector3(.134,.061,.086)*s,CLOUD,SOLID,16)
			for k in 11:
				var a:=k*PI/10.
				var q:=p+Vector3(.135*cos(a),.023,.092*sin(a))*s
				oval(q,Vector3(.024,.018,.022)*s,LINEN,SOLID,6)
			for k in 3:
				var q:=p+Vector3((k-1.)*.035,.053+.014*sin(k*3.65),-.012)*s
				oval(q,Vector3.ONE*.026*s,JAM if k%2 else BEET,GLAZE,8)
		1:
			oval(p,Vector3(.152,.072,.089)*s,CRUST,GLAZE,16)
			for k in 8:
				var a:=k*PI/7.
				var q:=p+Vector3(.134*cos(a),.055*sin(a),.0)*s
				oval(q,Vector3(.031,.028,.027)*s,HONEY,GLAZE,8)
		2:
			disc(p,.127*s,.095*s,HONEY,SOLID,20,.121*s)
			disc(p+Vector3.UP*.051*s,.112*s,.014*s,CRUST,GLAZE,20)
			oval(p+Vector3.UP*.069*s,Vector3(.092,.031,.079)*s,IVORY,GLAZE,14)
			for k in 4:
				var q:=p+Vector3(.036*sin(k*2.14),.101,.046*cos(k*2.14))*s
				oval(q,Vector3.ONE*.019*s,BEET if k%2 else GRAPE,GLAZE,8)
		3:
			oval(p,Vector3(.113,.069,.111)*s,LINEN,SOLID,14)
			for k in 10:
				var q:=p+Vector3(.094*sin(k*TAU/10.),.015,.094*cos(k*TAU/10.))*s
				rod(q,p+Vector3.UP*.138*s,.027*s,CLOUD,SOLID,8,.02*s)
			disc(p+Vector3.UP*.139*s,.037*s,.064*s,LINEN,SOLID,12,.046*s)
		4:
			for k in 12:
				var a:=k*PI/11.
				var q:=p+Vector3(.149*cos(a),.013,.112*sin(a))*s
				rod(p,q,.042*s,HONEY,SOLID,9,.019*s)
				oval(q,Vector3(.034,.017,.021)*s,CRUST,SOLID,8)
				var v:=q.lerp(p,.296+.22*(k%2))+Vector3.UP*.028*s
				oval(v,Vector3.ONE*.013*s,CRUST,SOLID,6)
		5:
			oval(p,Vector3(.121,.069,.076)*s,WATER,GLAZE,16)
			rod(p+Vector3(-.081,.0,.0)*s,p+Vector3(-.153,.0,.0)*s,.018*s,EMBER,SOLID,7,.041*s)
			oval(p+Vector3(.076,.034,.043)*s,Vector3.ONE*.022*s,CERAMIC,GLAZE,8)
			oval(p+Vector3(.079,.042,.056)*s,Vector3.ONE*.013*s,DARK,GLAZE,8)
			disc(p+Vector3(-.032,.063,.039)*s,.056*s,.019*s,LEMON,GLAZE,16)
			star(p+Vector3(-.032,.074,.039)*s,.052*s,IVORY,6,false,.0,CLOTH,.36)
		6:
			for j in 5:
				disc(p+Vector3.UP*(j*.027-.032)*s,.111*s,.026*s,JAM if j%2 else CHEESE,GLAZE,20)
			disc(p+Vector3.UP*.09*s,.112*s,.012*s,CERAMIC,GLAZE,20)
			for k in 7:
				var q:=p+Vector3(.081*sin(k*TAU/7.),.112,.081*cos(k*TAU/7.))*s
				oval(q,Vector3.ONE*.026*s,CORAL,GLAZE,8)
		7:
			oval(p,Vector3(.149,.032,.11)*s,IVORY,GLAZE,18)
			for k in 2:
				var q:=p+Vector3((k*2.-1.)*.061,.034,.0)*s
				oval(q,Vector3(.047,.031,.048)*s,LEMON,GLAZE,12)
			for k in 8:
				var q:=p+Vector3(.126*sin(k*2.114),.031,.074*cos(k*2.114))*s
				rod(q,q+Vector3(.015,.001,.009)*s,.006*s,FERN,SOLID,6)
		8:
			oval(p,Vector3(.089,.076,.089)*s,LEMON,GLAZE,18)
			oval(p+Vector3.UP*.061*s,Vector3(.054,.087,.055)*s,LEMON,GLAZE,16)
			rod(p+Vector3.UP*.12*s,p+Vector3(.027,.186,.0)*s,.009*s,OAK,TIMBER,8)
			oval(p+Vector3(.066,.169,.0)*s,Vector3(.052,.017,.035)*s,FERN,FOLIAGE,8)


func porch(parent:Node3D,paint:Material,late:bool) -> void:
	var horizon:=Vector3(.0,1.361,-5.574)
	var sky:=TWILIGHT if late else Color("#ee8567")
	var amber:=MAGENTA if late else MOON
	var dusk:=Color("#332952") if late else Color("#d16660")
	for i in 9:
		var p:=horizon+Vector3.UP*(i*.352)
		box(p,Vector3(16.745,.367,.112),PAGE,sky.lerp(dusk,i*.125))
	# Distant sky and overhead vines continue beyond the 16:9 crop.
	for j in 7:
		box(horizon+Vector3(.0,3.302+j*.838,.0),Vector3(23.,.862,.107),PAGE,dusk.darkened(j*.086))
	if late:
		for j in 54:
			var at:=horizon+Vector3(5.982*sin(j*1.971),2.286+4.219*absf(sin(j*6.13)),.099)
			star(at,.014+.011*(j%3),SKY if j%3 else STRAW,4,true,.19,BULB,.389)
	else:
		for row in 4:
			for k in 3:
				var start:=horizon+Vector3(sin(row*3.941)*3.241+(k-1.)*.391,3.183+row*.912,.084)
				oval(start,Vector3(.433,.116+.112*float(k==1),.058),Color("#faad7a").darkened(row*.083),PAGE,12)
	box(Vector3(.0,2.915,-1.544),Vector3(7.287,.166,.162),TIMBER,WALNUT)
	for i in range(-3,4):
		var p:=Vector3(i*.783,3.062,-1.666)
		box(p+Vector3.BACK*2.742,Vector3(.123,.159,5.704),TIMBER,WALNUT)
		box(p+Vector3.BACK*2.742-Vector3.UP*.071,Vector3(.134,.028,5.714),TIMBER,OAK)
	for j in 3:
		var p:=Vector3(.0,3.156,-.751+j*1.842)
		box(p,Vector3(5.727,.154,.148),TIMBER,WALNUT)
		for i in 11:
			var leaf:=p+Vector3((i-5)*.493,-.097+.091*sin(i*6.551),.177*cos(i*2.328))
			oval(leaf,Vector3(.331,.119,.154),FERN.darkened(.038*(i%3)),FOLIAGE,8)
	var sun:=horizon+Vector3(1.862,.783,.111)
	badge(sun,.367,.063,CERAMIC,BULB,36)
	bloom(parent,sun+Vector3.BACK*.152,2.711,2.764,Color(amber,.519))
	for i in 43:
		var x:=(i-21)*.265
		var height:=.234+.409*(1.+sin(i*5.847))*.5
		var q:=horizon+Vector3(x,height*.5,.336)
		box(q,Vector3(.263,height,.121),CLOTH,SEA if i%3==1 else TWILIGHT)
		for j in 6:
			if (i*3+j)%4==0:
				continue
			var v:=q+Vector3(((j%2)*2.-1.)*.069,height*.22-(j/2)*.071,.069)
			box(v,Vector3(.041,.042,.027),BULB,STRAW)
	box(horizon+Vector3(.0,-.648,.46),Vector3(12.967,1.331,.081),PAGE,WATER)
	for i in 33:
		var q:=horizon+Vector3(sin(i*9.38)*4.965,-.047-.061*(i%9),.539)
		box(q,Vector3(.324,.021,.025),PAGE,amber if i%2==0 else GLASS_BLUE)
	for i in 21:
		var x:=(i-10.)*.359
		var p:=Vector3(x,.0,-1.868)
		rod(p,p+Vector3.UP*1.157,.027,DARK,METAL,8)
		oval(p+Vector3.UP*.796,Vector3(.032,.071,.031),BRASS,METAL,8)
	box(Vector3(.0,1.167,-1.878),Vector3(7.978,.079,.11),TIMBER,OAK)
	for s:float in [-1.,1.]:
		var p:=Vector3(s*2.348,.0,-1.554)
		rod(p,p+Vector3.UP*3.044,.104,WALNUT,TIMBER,14)
		palms(Vector3(s*2.941,.0,-1.474),1.633,FERN)
		for k in 9:
			var q:=p+Vector3(.146*sin(k*3.874),1.111+k*.176,.142*cos(k*3.874))
			oval(q,Vector3(.184,.11,.084),FERN.lightened(k*.021),FOLIAGE,8)
		flower_box(Vector3(s*1.671,.773,-1.556),.758,OCEAN,CORAL)
	for k in 51:
		var q:=Vector3((k-25.)*.114,2.612+.083*cos(k*.633),-1.337+.236*sin(k*4.41))
		oval(q,Vector3(.228,.182,.242),FERN.darkened(.066*(k%5)),FOLIAGE,10)
		if k%4==2:
			for j in 11:
				var z:=q+Vector3(.098*sin(j*2.349),-.16-j*.018,.094*cos(j*2.349))
				oval(z,Vector3.ONE*.056,GRAPE.lightened(.063*(j%4)),GLAZE,8)
	string_lights(Vector3(-2.837,2.495,-1.123),Vector3(2.837,2.495,-1.123),.326,17,true)
	bake(parent,paint,"Arbor")


func cafeteria(parent:Node3D,paint:Material,title:String) -> void:
	box(Vector3(.0,1.54,-1.989),Vector3(9.14,3.332,.14),CLOTH,CERAMIC)
	for k in 24:
		for i in 10:
			var q:=Vector3((k-11.5)*.284,(i+.5)*.284,-1.91)
			var tint:=TILE if i<5 else SEA if i==5 else CERAMIC
			box(q,Vector3(.277,.277,.048),GLAZE,tint.lightened(.061*((k+i)%3)))
			if i==5:
				star(q+Vector3.BACK*.027,.109,STRAW,6)
				star(q+Vector3.BACK*.031,.066,IVORY,6)
	for s:float in [-1.,1.]:
		var p:=Vector3(s*2.043,.0,-1.327)
		box(p+Vector3.UP*.463,Vector3(1.091,.927,.713),TIMBER,TILE)
		box(p+Vector3.UP*.943,Vector3(1.149,.061,.743),METAL,PLATINUM)
		if s<0.:
			kettle(p+Vector3.UP*.977)
		else:
			for j in 8:
				saucer(p+Vector3.UP*(.974+j*.021),.261,RED_CLOTH)
			jug(p+Vector3(.321,.971,.0),.873,INK_BLUE)
		for j in 5:
			var x:=p.x+(j-2.)*.179
			box(Vector3(x,1.867,-1.196),Vector3(.16,.189,.237),TIMBER,RED_CLOTH if j%2 else CLOUD)
			rod(Vector3(x,1.778,-1.189),Vector3(x,1.778,-1.125),.077,RED_CLOTH if j%2 else CLOUD,GLAZE,12)
	var p:=Vector3(.0,2.164,-1.706)
	box(p,Vector3(2.917,.559,.191),CLOTH,RED_CLOTH)
	outline(p+Vector3.BACK*.103,Vector2(2.866,.496),.039,.039,STRAW)
	text(parent,p+Vector3.BACK*.127,title.to_upper(),.26,2.667,CERAMIC)
	bake(parent,paint,"DiningHall")

