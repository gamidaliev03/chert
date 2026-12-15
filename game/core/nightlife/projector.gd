extends "chaos_set.gd"
## A shallow, moving stage fills the cinema screen. The scenery moves at
## three speeds while cast, wheels, props and audience stay in real 3D.
const SKIES:=[Color("#ffad69"),Color("#6ac7e2"),Color("#342f67")]
const HILLS:=[Color("#c76167"),Color("#519373"),Color("#5c5b96")]
const TOWN:=[Color("#984757"),Color("#317878"),Color("#303253")]
const LIGHTS:=[Color("#f9c54e"),Color("#f34e53"),Color("#49e4dd")]
const SEA_TOWN:=Color("#358ca5")
const KIOSK:=Color("#d43334")
const SHADOW:=Color("#11122a")


func auditorium(parent:Node3D,paint:Material,station:bool,wagon:bool) -> void:
	var color:=INDIGO if station else OCEAN if wagon else BURGUNDY
	box(Vector3(.0,-.396,.481),Vector3(10.,.161,7.),CLOTH,PLUM)
	box(Vector3(.0,.193,-.092),Vector3(9.782,1.27,.138),CLOTH,color)
	box(Vector3(.0,.82,-.082),Vector3(9.711,.131,.163),METAL,GOLD)
	box(Vector3(.0,4.277,-.058),Vector3(11.712,2.008,.21),CLOTH,color)
	for s:float in [-1.,1.]:
		box(Vector3(s*4.636,1.818,-.082),Vector3(3.512,3.961,.178),CLOTH,PLUM)
		box(Vector3(s*3.061,1.787,.037),Vector3(.297,4.391,.187),CLOTH,DARK)
		for i in 19:
			var at:=Vector3(s*3.055,.119+.184*i,.146)
			box(at,Vector3(.139,.092,.024),BULB,STRAW if i%2 else CERAMIC)
		if not station:
			curtain(Vector3(3.737*s,-.306,.214),4.172,6)
		else:
			stage_rail(Vector3(s*3.644,.0,.452),1.034,CYAN)
		reel(Vector3(s*3.454,2.517,.403),.381)
		rod(Vector3(3.327*s,.0,.721),Vector3(3.327*s,1.632,.721),.053,GOLD,METAL,12)
		oval(Vector3(3.325*s,1.661,.721),Vector3.ONE*.08,STRAW,BULB,10)
		bloom(parent,Vector3(s*3.357,1.628,.816),1.141,1.688,Color(STRAW,.339))
	var frame_c:=Vector3(.0,2.039,.0)
	outline(frame_c,Vector2(5.849,2.413),.122,.156,DARK)
	outline(frame_c+Vector3.BACK*.091,Vector2(5.883,2.453),.026,.031,STRAW,NEON)
	box(Vector3(.0,.719,.04),Vector3(5.786,.179,.138),CLOTH,DARK)
	for k in 39:
		box(Vector3((k-19)*.146,.714,.121),Vector3(.078,.066,.023),BULB,STRAW)
	for s:float in [-1.,1.]:
		for j in 4:
			var p:=Vector3(s*(2.634+j*.128),.331,.363)
			box(p,Vector3(.092,.789,.134),TIMBER,OAK)
	if wagon:
		for s:float in [-1.,1.]:
			box(Vector3(s*3.889,1.473,1.047),Vector3(.143,3.727,5.487),TIMBER,OAK)
	bake(parent,paint,"Screen")


func seat(p:Vector3,tint:Color) -> void:
	box(p+Vector3.UP*.272,Vector3(.588,.101,.411),CLOTH,tint.lightened(.128))
	box(p+Vector3(.0,.468,.207),Vector3(.607,.58,.132),CLOTH,tint)
	rod(p+Vector3(-.273,.761,.205),p+Vector3(.273,.761,.205),.067,tint.lightened(.146),CLOTH,12)
	for s:float in [-1.,1.]:
		var q:=p+Vector3(s*.282,.0,.0)
		rod(q-Vector3.BACK*.116,q+Vector3.UP*.382,.022,WALNUT,TIMBER)
		rod(q+Vector3.BACK*.189,q+Vector3.UP*.399,.024,WALNUT,TIMBER)
		box(q+Vector3.UP*.44,Vector3(.063,.067,.497),CLOTH,BURGUNDY)


func sky(panel:Node3D,paint:Material,film:int) -> void:
	var tint:Color=SKIES[film]
	for j in 14:
		box(Vector3(.0,.911+j*.224,-2.385),Vector3(11.4,.234,.065),PAGE,tint.lerp(HILLS[film],.537-j*.038))
	var sun:=Vector3(1.858,2.663,-2.312)
	badge(sun,.301,.06,CERAMIC if film==2 else LEMON,BULB,28)
	bloom(panel,sun+Vector3.BACK*.053,1.988,1.871,Color(STRAW,.411))
	for j in 24:
		var p:=Vector3((j-12)*.411,1.459+.353*sin(j*3.91),-2.254)
		oval(p,Vector3(.87,.685,.059),HILLS[film],PAGE,8)
	for j in 22:
		var x:=(j-11)*.377
		var h:=.29+.286*absf(sin(j*5.736))
		var q:=Vector3(x,1.531+h*.5,-2.131)
		box(q,Vector3(.391,h,.076),PAGE,TOWN[film])
		for i in 6:
			if (j+i)%4==0:
				continue
			var a:=q+Vector3(((i%3)-1)*.09,.008+floorf(i/3.)*.093,.042)
			box(a,Vector3(.041,.046,.017),BULB,STRAW if i%2 else IVORY)
	if film==2:
		for j in 26:
			var q:=Vector3(3.612*sin(j*5.138),2.895+.382*cos(j*1.563),-2.227)
			star(q,.018+.019*absf(sin(j*5.112)),IVORY,4)
	else:
		for j in 4:
			var p:=Vector3((j-1.827)*1.68,2.839+.18*sin(j*2.291),-2.249)
			for k in 3:
				oval(p+Vector3((k-1.)*.158,.057*float(k==1),.0),Vector3(.173,.082,.047),CLOUD,PAGE,12)
	box(Vector3(.0,1.243,-2.049),Vector3(9.,.661,.078),PAGE,SEA_TOWN)
	for i in 32:
		var p:=Vector3(3.874*sin(i*3.65),1.421+.118*cos(i*1.77),-1.997)
		box(p,Vector3(.167,.014,.021),PAGE,CLOUD if i%3 else STRAW)
	bake(panel,paint,"FarTown")


func railcar(parent:Node3D,paint:Material,film:int) -> void:
	for j in 13:
		var x:=j*.571
		var at:=Vector3(x,1.068,-1.651)
		rod(at,at+Vector3.UP*.327,.018,IVORY,CLOTH,6)
		rod(at+Vector3.UP*.295,at+Vector3(.581,.295,.0),.018,IVORY,CLOTH,6)
		if j%3==1:
			if film==2:
				var p:=at+Vector3(.0,.321,.034)
				rod(at,p+Vector3.UP*.845,.018,INDIGO,METAL,8)
				badge(p+Vector3.UP*.911,.078,.091,STRAW,BULB,12)
			else:
				palms(at,.564,FERN)
	if film==2:
		box(Vector3(3.861,1.769,-1.792),Vector3(2.754,.537,.198),GLAZE,LEMON)
		for i in 10:
			box(Vector3(2.674+i*.261,1.846,-1.681),Vector3(.219,.217,.041),PAGE,GLASS_BLUE)
			box(Vector3(2.674+i*.261,1.903,-1.65),Vector3(.149,.014,.013),BULB,STRAW)
		for i in 4:
			badge(Vector3(2.862+i*.661,1.453,-1.73),.106,.081,DARK)
	else:
		var p:=Vector3(3.15,1.462,-1.859)
		rod(p,p+Vector3.UP*.652,.012,IVORY,TIMBER,8)
		disc(p,.211,.088,BURGUNDY,CLOTH,14,.271)
		for j in 11:
			box(p+Vector3(.143-j*.01,.197+j*.041,.0),Vector3(.239-j*.021,.044,.023),CLOTH,CERAMIC)
	bake(parent,paint,"Parallax")


func road_markers(parent:Node3D,paint:Material) -> void:
	for k in 16:
		var x:=k*.504
		box(Vector3(x,.988,-.391),Vector3(.486,.141,.094),CLOTH,IVORY if k%2 else RED_CLOTH)
		box(Vector3(x,1.061,-.561),Vector3(.471,.009,.354),CLOTH,FOAM)
		box(Vector3(x,1.062,-1.138),Vector3(.247,.011,.031),BULB,STRAW)
	bake(parent,paint,"Lane")


func citrus_box(p:Vector3) -> void:
	box(p+Vector3.UP*.098,Vector3(.31,.181,.251),TIMBER,CRUST)
	for i in 3:
		box(p+Vector3(.0,.035+i*.061,.128),Vector3(.324,.045,.015),TIMBER,HONEY)
		oval(p+Vector3((i-1.)*.091,.17,.0),Vector3.ONE*.057,LEMON,SOLID,10)
	for s:float in [-1.,1.]:
		box(p+Vector3(s*.143,.094,.14),Vector3(.021,.178,.018),TIMBER,WALNUT)
	badge(p+Vector3(.0,.095,.148),.064,.019,RED_CLOTH,CLOTH,14)
	star(p+Vector3(.0,.095,.161),.057,IVORY,4)


func flag(p:Vector3) -> void:
	rod(p+Vector3(.0,.521,-.177),p+Vector3(.0,1.71,-.182),.016,GOLD,METAL,8)
	box(p+Vector3.UP*.247,Vector3(.378,.496,.286),CLOTH,SEA)
	for i in 5:
		box(p+Vector3(.0,.018+i*.109,.155),Vector3(.394,.031,.033),CLOTH,CYAN)
	rod(p+Vector3(-.213,.507,.0),p+Vector3(.214,.507,.0),.026,STRAW,METAL,8)
	box(p+Vector3(.0,.253,.188),Vector3(.277,.264,.02),CLOTH,INDIGO)
	rod(p+Vector3(.0,.354,.221),p+Vector3(.0,.249,.221),.026,IVORY,BULB,8)
	rod(p+Vector3(.0,.26,.221),p+Vector3(.0,.139,.221),.08,IVORY,BULB,12,.004)


func ticket() -> void:
	box(Vector3.FORWARD*.016,Vector3(.187,.13,.025),CLOTH,INDIGO)
	box(Vector3.ZERO,Vector3(.164,.114,.024),BULB,LEMON)
	star(Vector3.BACK*.019,.049,INDIGO,5,true,.0,CLOTH)
	for s:float in [-1.,1.]:
		for j in 4:
			box(Vector3(s*.057,(j-1.5)*.026,.016),Vector3(.006,.018,.011),CLOTH,CRUST)

