extends "hospitality.gd"
## Change what is at stake at each counter. Props use the same measured
## grip on both sides of the throw and are all soft stage decorations.
const Event:=preload("aftermath.gd")
const FOAM:=Color("#58b9ae")
const CLOVER_BAIZE:=Color("#16473b")


func backdrop(room:Node3D,paint:Material,id:String,title:String) -> void:
	var sport:bool=Event.ROSTER[id][0]==Event.RETURN
	var food:=id in ["bar","wine","canteen","dinner","sauna","lounge","sleepover"]
	var theater:=id=="cinema"
	var accent:=STRAW if sport else CERAMIC if food else CYAN
	var backdrop_color:=CLOVER_BAIZE if sport else WALNUT if food else HAZE
	if food:
		planks(-1.489,OAK if id=="sauna" else WALNUT)
	else:
		box(Vector3(.0,1.795,-1.634),Vector3(10.,4.04,.33),CLOTH,backdrop_color)
	box(Vector3(.0,-.038,-1.13),Vector3(9.191,.09,2.427),TIMBER,WALNUT if food else INDIGO)
	if theater:
		box(Vector3(.0,1.831,-1.307),Vector3(5.849,2.558,.086),PAGE,CLOUD)
		outline(Vector3(.0,1.831,-1.245),Vector2(5.788,2.489),.068,.046,GOLD)
		for side:float in [-1.,1.]:
			curtain(Vector3(side*3.161,.0,-.928),3.356,6)
			reel(Vector3(side*1.991,1.693,-1.061),.663)
		var sign:=Vector3(.0,2.107,-.979)
		text(room,sign,title.to_upper(),.287,2.914,DARK)
	else:
		var center:=Vector3(.0,2.179,-1.228)
		box(center-Vector3.BACK*.085,Vector3(4.152,.739,.169),CLOTH,OCEAN if food else INDIGO)
		outline(center,Vector2(4.121,.673),.039,.044,accent,NEON)
		text(room,center+Vector3.BACK*.03,title.to_upper(),.321,3.854,accent)
		for i in 36:
			var a:=i*TAU/36.
			var p:=center+Vector3(2.512*cos(a),.829*sin(a),-.058)
			badge(p,.033,.058,STRAW if i%2 else MAGENTA,BULB,8)
	if sport:
		_green(id)
	elif food:
		_pantry(id)
	elif id=="vinyl":
		for j in 14:
			var p:=Vector3((j%7-3)*.971,1.387-floorf(j/7.)*.88,-1.323)
			badge(p,.414,.072,DARK,RECORD,20)
			badge(p+Vector3.BACK*.054,.145,.042,BEADS[j%4],GLAZE,18)
			badge(p+Vector3.BACK*.079,.031,.014,IVORY,GLAZE,12)
		for s:float in [-1.,1.]:
			speaker(Vector3(s*2.974,.0,-.879),1.437,CYAN)
	bake(room,paint,"HostCounter")


func _green(id:String) -> void:
	for side:float in [-1.,1.]:
		var p:=Vector3(2.683*side,.0,-.618)
		rod(p+Vector3.UP*2.311,p+Vector3.UP*3.744,.031,GOLD,METAL,8)
		disc(p+Vector3.UP*2.268,.428,.391,OCEAN,METAL,28,.097)
		disc(p+Vector3.UP*2.071,.418,.034,GOLD,METAL,24)
		disc(p+Vector3.UP*2.052,.39,.029,STRAW,BULB,24)
		badge(Vector3(3.369*side,1.487,-1.338),.797,.071,INDIGO,GLAZE,28)
		badge(Vector3(3.369*side,1.487,-1.223),.605,.124,RED_VELVET if id!="billiards" else IVORY,GLAZE,28)
		rim(Vector3(3.369*side,1.487,-1.142),.684,.033,GOLD,METAL,true,26)
		if id=="billiards":
			for i in 2:
				rim(Vector3(3.369*side,1.291+i*.378,-1.111),.185,.062,INDIGO,CLOTH,true,18)
		else:
			star(Vector3(3.369*side,1.491,-1.122),.431,STRAW,5)
		var edge:=Vector3(side*1.956,1.103,1.397)
		rod(edge-Vector3.BACK*.916,edge+Vector3.BACK*.958,.121,FOAM,GLAZE,16)
		for z:float in [-.846,.846]:
			var foot:=edge+Vector3.BACK*z
			rod(foot,foot-Vector3.UP*1.084,.049,GOLD,METAL,10)
			disc(foot-Vector3.UP*1.047,.139,.075,WALNUT,TIMBER,16)
			oval(foot,Vector3.ONE*.149,GOLD,METAL,12)
		for i in 6:
			var ball:=Vector3((i+.5)*.349*side,1.217,-1.144)
			oval(ball,Vector3.ONE*.158,BEADS[(i+1)%4],GLAZE,12)
	box(Vector3(.0,1.033,-1.163),Vector3(4.527,.089,.321),TIMBER,WALNUT)


func _pantry(id:String) -> void:
	if id=="sleepover":
		bench_seat(Vector3(.0,.0,-.719),3.634,true)
		for s:float in [-1.,1.]:
			var p:=Vector3(2.861*s,1.487,-1.38)
			box(p,Vector3(1.389,1.564,.094),PAGE,CLOUD)
			badge(p+Vector3(-.21,.265,.052),.255,.131,STRAW,BULB,22)
			outline(p+Vector3.BACK*.102,Vector2(1.344,1.481),.048,.055,OAK,TIMBER)
		return
	if id in ["sauna","lounge"]:
		bench_seat(Vector3(.0,.0,-.986),3.646)
		curls(Vector3(.0,1.429,-1.369),3.709,RED_CLOTH)
	else:
		table(Vector3(.0,.0,-.915),4.155,.799,OCEAN if id=="bar" else RED_CLOTH)
		for i in 9:
			var p:=Vector3((i-4)*.472,.75,-.979)
			if i%2==0:
				flowers(p,.928)
			elif id in ["wine","bar"]:
				bottle(p,1.1,JAM)
			else:
				saucer(p,.213)
				ringbread(p+Vector3.UP*.079,.18,HONEY,true)
	for s:float in [-1.,1.]:
		var p:=Vector3(s*2.584,.0,-.829)
		disc(p+Vector3.UP*.443,.442,.88,OAK,TIMBER,16)
		for j in 3:
			disc(p+Vector3.UP*(.141+j*.299),.449,.044,COPPER,METAL,18)
		if id in ["sauna","lounge","canteen"]:
			kettle(p+Vector3.UP*.883,1.343)
		else:
			flowers(p+Vector3.UP*.883,1.809)


func reel(at:Vector3,r:float) -> void:
	badge(at,r,.113,INDIGO,METAL,32)
	badge(at+Vector3.BACK*.065,r*.921,.051,STOVE,METAL,28)
	for i in 6:
		var a:=i*TAU/6.
		var p:=at+Vector3(sin(a)*r*.579,cos(a)*r*.59,.112)
		badge(p,r*.204,.036,CLOUD,CLOTH,16)
	badge(at+Vector3.BACK*.112,.176*r,.037,GOLD,METAL,16)


func soft_token(id:String) -> void:
	if id=="billiards":
		oval(Vector3.ZERO,Vector3.ONE*.263,INDIGO,GLAZE,18)
		badge(Vector3.BACK*.223,.143,.083,IVORY,GLAZE,22)
		for s:float in [-1.,1.]:
			rim(Vector3(.0,s*.052,.274),.049,.019,INDIGO,CLOTH,true,14)
	elif id=="slots":
		oval(Vector3.ZERO,Vector3(.281,.206,.212),LEMON,GLAZE,16)
		oval(Vector3(.166,.159,.0),Vector3(.152,.052,.107),FERN,FOLIAGE,12)
		badge(Vector3(.0,.0,.211),.118,.024,IVORY,GLAZE,16)
		star(Vector3(.0,.0,.231),.107,LEMON,7,true,.0,CLOTH,.213)
	else:
		var c:=MAGENTA if id=="roulette" else SEA
		badge(Vector3.ZERO,.294,.171,c,GLAZE,22)
		badge(Vector3.BACK*.093,.212,.026,IVORY,CLOTH,22)
		for i in 10:
			var a:=i*TAU/10.
			var q:=Vector3(.254*sin(a),.254*cos(a),.09)
			badge(q,.024,.023,IVORY,CLOTH,8)
		star(Vector3.BACK*.114,.169,c,5,true,.0,CLOTH)


func soft_food(id:String) -> void:
	match id:
		"cinema":
			disc(Vector3.ZERO,.179,.396,RED_VELVET,GLAZE,16,.242)
			for i in 8:
				var turn:=TAU*i/8.
				var axis:=Vector3(sin(turn),.0,cos(turn))
				rod(axis*.173-Vector3.UP*.198,axis*.232+Vector3.UP*.198,.028,IVORY,CLOTH,8)
			for j in 20:
				oval(Vector3(.188*sin(j*2.315),.211+.045*sin(j*1.268),.173*cos(j*2.315)),Vector3.ONE*.078,CLOUD if j%2 else STRAW,GLAZE,10)
		"vinyl":
			badge(Vector3.ZERO,.286,.083,DARK,RECORD,26)
			badge(Vector3.BACK*.058,.129,.038,MAGENTA,GLAZE,22)
			star(Vector3.BACK*.082,.086,STRAW,4)
		"lounge":
			rotation=Basis(Vector3.RIGHT,PI*.5)
			ringbread(Vector3.ZERO,.28,HONEY)
			frame(Vector3.ZERO)
		"dinner":
			for j in 5:
				disc(Vector3.UP*(j*.057-.122),.218,.056,JAM if j%2 else CLOUD,GLAZE,22)
			for i in 7:
				var p:=Vector3(.163*sin(i*TAU/7.),.142,.163*cos(i*TAU/7.))
				oval(p,Vector3.ONE*.061,CORAL,GLAZE,10)
		"wine":
			for j in 13:
				var h:=j/13.
				var p:=Vector3((1.-h)*.185*sin(j*2.28),.124-.419*h,(1.-h)*.191*cos(j*2.28))
				oval(p,Vector3.ONE*.084,GRAPE.lightened((j%3)*.08),GLAZE,10)
			oval(Vector3(.061,.213,.0),Vector3(.151,.048,.083),FERN,FOLIAGE,10)
		"sauna":
			for j in 9:
				var p:=Vector3(.192*sin(j*2.23),.127+.082*cos(j*1.33),.131*cos(j*2.23))
				rod(Vector3.DOWN*.265,p,.019,OAK,TIMBER,6)
				oval(p,Vector3(.117,.105,.089),FERN.lightened((j%3)*.092),FOLIAGE,10)
			disc(Vector3.DOWN*.164,.064,.071,CORAL,CLOTH,10)
		"bar":
			disc(Vector3.ZERO,.172,.347,LEMON,GLAZE,18)
			oval(Vector3.UP*.179,Vector3(.191,.087,.192),IVORY,CLOTH,14)
			rim(Vector3(.181,.0,.0),.119,.034,GOLD,METAL,true,21)
		"sleepover":
			cushion(HONEY)
		_:
			oval(Vector3.ZERO,Vector3(.273,.158,.168),HONEY,GLAZE,18)
			for j in 8:
				oval(Vector3((j-3.5)*.052,.142,.0),Vector3(.041,.026,.044),CRUST,TIMBER,8)


func tray() -> void:
	disc(Vector3.ZERO,.339,.042,PLATINUM,METAL,26,.386)
	disc(Vector3.UP*.027,.363,.019,OCEAN,GLAZE,26)
	rim(Vector3.UP*.052,.376,.027,GOLD,METAL,false,28)
	for s:float in [-1.,1.]:
		rim(Vector3(s*.343,.014,.0),.094,.014,BRASS,METAL,false,12)

