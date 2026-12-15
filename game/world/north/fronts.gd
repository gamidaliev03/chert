extends RefCounted

## South-facing elevations step with the bluff. Each storey closes on a
## continuous horizontal eave. Basements can gain several windows downhill.
const Plan := preload("res://world/north/survey.gd")
const Kit := preload("res://world/north/batch.gd")
const Shopfront := preload("res://world/brod/shopfront.gd")
const STORY := 3.075
const WALLS := [
	Color("#e4a667"),Color("#95c7b1"),Color("#e88968"),Color("#f6ce8a"),
	Color("#98bef0"),Color("#eca086"),Color("#ebc89f"),Color("#74b7b0")
]
const ROOFS := [
	Color("#b83c25"),Color("#176f72"),Color("#cb6336"),Color("#9c3533"),
	Color("#227586"),Color("#d34a25"),Color("#2b625b")
]
# Each block stores [southern frontage, x centre, width, depth, main floors,
# paint key, shop]. Alleys link Panorama to Clock Street and to the towpath.
const BLOCKS := [
	[
		[-109.55,-156.,12.,10.,4,7,"ПЕКАРНЯ"],[-109.35,-134.,13.,9.,4,0,"ЛИМОНАД"],
		[-109.6,-121.5,10.6,11.,3,4,"ЦВЕТЫ"],
		[-136.4,-153.,14.,12.,5,2],[-137.2,-137.,14.,10.,4,3],
		[-136.3,-122.,12.,13.,3,1],[-153.7,-133.,17.,8.,5,5],
		[-94.9,-153.,13.,4.7,2,3],[-94.9,-129.,14.,4.6,2,7],
		[-77.4,-154.,14.,9.,3,0],[-77.4,-139.5,12.,8.,2,2]
	],[
		[-65.06,-118.,10.6,7.,2,6],[-64.95,-105.9,11.6,6.1,2,1],
		[-65.2,-94.,9.8,6.6,2,0],[-65.1,-82.75,10.6,7.,2,5],
		[-64.89,-68.6,13.6,6.4,2,4,"КАФЕ У РЕКИ"],
		[-76.8,-117.2,12.3,6.4,2,7],[-76.6,-104.36,10.8,5.2,1,3],
		[-75.7,-66.,11.8,5.4,2,2],[-95.1,-65.1,11.5,4.7,2,6]
	],[
		[-109.4,-101.7,13.25,11.4,3,5,"ФОТО"],[-109.35,-79.,7.3,10.5,3,3],
		[-109.7,-62.,13.,10.,4,1,"ОТКРЫТКИ"],
		[-136.,-101.,14.,9.,4,0],[-136.35,-85.,14.,10.,5,7,"СЫРЫ"],
		[-136.4,-69.,13.,11.,3,3],[-136.35,-55.,11.,9.,4,2],
		[-152.1,-98.,16.,11.,3,4],[-152.7,-79.,16.,10.,4,5]
	],[
		[-109.6,-33.,14.5,10.,4,2,"КОФЕ"],[-109.8,-19.,11.,9.,3,6],
		[-109.35,.5,14.,11.,3,7,"КНИГИ"],[-109.6,15.,11.,10.,4,0],
		[-136.5,-34.,12.,11.,4,4],[-136.3,-20.,13.,9.,3,1],[-136.4,-.5,12.,8.,4,5],
		[-151.6,-31.,15.,10.,5,3],[-152.4,-17.,11.,9.,4,6],
		[-84.2,-25.,14.,10.,3,7],[-84.35,1.,14.,9.,3,3,"КРЕНДЕЛИ"],
		[-84.3,15.,11.,10.,2,2],[-67.4,-22.,15.,9.,2,0],
		[-67.7,-5.,13.,9.,3,5],[-67.6,10.,13.,8.,2,7]
	],[
		[-109.5,63.,16.,10.,4,3],[-109.4,85.,12.,9.,3,7,"ПАССАЖ"],
		[-109.45,98.,11.,10.,4,5],[-109.45,121.,17.,9.,3,0],
		[-136.5,59.,13.,9.,3,7],[-136.4,74.,13.,11.,4,3],[-136.4,93.,18.,11.,4,2],
		[-136.25,118.,12.,10.,4,1],[-136.6,134.,15.,10.,3,5],
		[-151.7,89.,14.,10.,3,1],[-151.5,124.,15.,10.,5,3],
		[-78.5,64.,14.,10.,2,2],[-78.5,87.,13.,9.,3,6,"ЧАЙНАЯ"],
		[-78.7,102.,14.,10.,2,5],[-78.6,121.,15.,9.,3,7]
	]
]

var ground
var host:Node3D
var paths:Array[Dictionary]
var shell:Kit
var trim:Kit
var features:Kit
var shore:=preload("res://world/north/reflection.gd").new()


func build(parent:Node3D,regions,records:Array[Dictionary],paint:ShaderMaterial,wall:ShaderMaterial) -> void:
	ground = regions
	host = parent
	paths = records
	for block:Array in BLOCKS:
		shell = Kit.new()
		trim = Kit.new()
		features = Kit.new()
		for rec:Array in block:
			_house(rec[1],rec[0],rec[2],rec[3],rec[4],rec[5],str(rec[6]) if rec.size()>6 else "")
		shell.publish(host,"SunsetRoofs",wall,538.)
		trim.publish(host,"Galleries",paint,174.)
		features.publish(host,"StreetLife",paint,86.,false)


func _house(x:float,z:float,w:float,d:float,floors:int,tone:int,shop:String) -> void:
	var left := x-w*.5
	var right := x+w*.5
	var back := z-d
	var by_river := z>=Plan.QUAY.position.y and z<=Plan.QUAY.end.y
	var foot := Plan.walk_height(ground,x,z) if by_river else Plan.earth(ground,x,z)
	var high := foot
	var low := foot
	for a:float in [left,x,right]:
		for c:float in [z,z-d*.5,back]:
			var y := Plan.earth(ground,a,c)
			high = maxf(high,y)
			low = minf(low,y)
	var taller := high-foot
	var top := foot+floors*STORY+1.086+maxi(0,ceili((taller-3.6)/STORY))*STORY
	var base := low-1.45
	var h := top-base
	var seed := absi(roundi(x*5.12-z*7.41))
	var coat:Color = WALLS[tone]
	var roof:Color = ROOFS[(tone+seed%4)%ROOFS.size()]
	shore.house(x,z,w,foot,top,coat,roof)
	var mid := Vector3(x,(top+base)*.5,z-d*.5)
	paths.append({"kind":"building","start":Vector2(left,back),"end":Vector2(right,z)})
	# A single static volume encloses the shell, including its buried plinth.
	shell.frame(mid)
	shell.box(Vector3.ZERO,Vector3(w,h,d),4,Kit.CREAM,1.,true)
	_hip_roof(w,d,h*.5,roof,seed)
	for face in 4:
		var width := w if face%2==0 else d
		var reach := d if face%2==0 else w
		var angle := face*PI*.5
		var origin := Vector3(x,top-.22,z-d*.5)+Vector3.BACK.rotated(Vector3.UP,angle)*reach*.5
		shell.frame(origin,angle)
		trim.frame(origin,angle)
		features.frame(origin,angle)
		var bays := maxi(2,roundi(width/2.71))
		var step := width/bays
		var foundation := .0
		for slot in bays:
			var center := -width*.5+(slot+.5)*step
			var test := shell.world(Vector3(center,.0,.0))
			var level := Plan.earth(ground,test.x,test.z)
			if by_river and face==0:
				level = Plan.walk_height(ground,test.x,test.z)
			var y := level-origin.y
			var shop_bay := face==0 and not shop.is_empty() and absf(center)<3.47
			var door := face==0 and slot==bays/2 and shop.is_empty()
			var reserve := 3.59 if shop_bay else (2.71 if door else .35)
			var count := maxi(1,floori((-y-reserve)/STORY))
			if face==0:
				for storey in count:
					shore.pane(x+center,z,step,origin.y-(storey+.5)*STORY,seed+slot*17+storey*13)
			var height := count*STORY
			var a := center-step*.5
			var e := center+step*.5
			var motif := posmod(tone+face,3)
			shell.quad(Vector3(a,-height,.048),Vector3(e,-height,.048),Vector3(e,.0,.048),Vector3(a,.0,.048),
				Vector3.BACK,motif,Vector2(1.,count),coat,float((seed+face*13+slot)%123))
			# The first occupied level above a sloping storefront has no half windows.
			var pad := -height-(y-.86)
			if shop_bay or door:
				shell.panel(center,y-.86,.05,step,pad,5,coat.darkened(.13),1)
			if door:
				_door(center,y,roof)
			foundation = maxf(foundation,-y)
			var flowered := shop_bay and absf(center)<1.96
			if face==0 and count>1 and (flowered or slot%3==seed%2):
				var level_id := count if flowered else 1+posmod(slot+seed,count-1)
				var clear := 4.91 if shop in ["ЦВЕТЫ","ОТКРЫТКИ","ПЕКАРНЯ","КАФЕ У РЕКИ"] else 3.87
				if not shop.is_empty() and origin.y-STORY*level_id<foot+clear:
					level_id = maxi(1,level_id-1)
				_gallery(center,-STORY*level_id+.07,step*.78,roof,flowered)
		shell.panel(.0,-.10,.06,width,.332,5,Kit.CREAM,1)
		for hand:int in [-1,1]:
			shell.panel(hand*(width*.5-.121),-foundation-.14,.065,.201,foundation+.16,5,Kit.BONE,1)
		if face==0 and not shop.is_empty():
			_shop(foot-origin.y,minf(w-.95,6.48),shop,roof,seed)


func _hip_roof(w:float,d:float,h:float,color:Color,seed:int) -> void:
	var hw := w*.5+.31
	var hd := d*.5+.31
	var peak := 1.45+float(seed%4)*.311
	var flat := hw-minf(hw*.45,hd*.637)
	shell.box(Vector3(0.,h+.028,0.),Vector3(w+.525,.213,d+.525),5,color.darkened(.224))
	for hand:int in [-1,1]:
		var a := Vector3(-hw,h+.12,hand*hd)
		var e := Vector3(hw,h+.12,hand*hd)
		var ridge := Vector3(hand*flat,h+peak,.0)
		shell.quad(a,e,Vector3(flat,h+peak,.0),Vector3(-flat,h+peak,.0),
			Vector3(0.,hd,hand*peak),3,Vector2(w*3.1,hd*2.91),color)
		var b := Vector3(hand*hw,h+.12,-hd)
		var c := Vector3(hand*hw,h+.12,hd)
		shell.quad(b,c,ridge,ridge,Vector3(hand*peak,hw-flat,.0),3,Vector2(d*2.71,6.),color)
	shell.box(Vector3(.0,h+peak,.0),Vector3(flat*2.+.22,.122,.187),5,color.darkened(.15))
	var stack := Vector3(-.257*w,h+peak+.152,-.21*d)
	shell.box(stack+Vector3.DOWN*.382,Vector3(.643,2.218,.719),4,Kit.CREAM)
	shell.box(stack+Vector3.UP*.697,Vector3(.798,.169,.873),5,Kit.BONE)


func _door(x:float,y:float,color:Color) -> void:
	trim.panel(x,y-.41,.076,1.57,2.868,Kit.PLASTER,Kit.CREAM,1)
	trim.panel(x,y-.39,.09,1.334,2.697,9,color.lightened(.23),1)
	trim.box(Vector3(x,y+2.451,.423),Vector3(1.982,.091,.936),Kit.METAL,color)
	features.box(Vector3(x-.476,y+1.135,.114),Vector3(.049,.438,.073),Kit.METAL,Kit.BRASS)


func _gallery(x:float,y:float,w:float,color:Color,planted:bool) -> void:
	var q := Vector3(x,y,.499)
	trim.box(q,Vector3(w+.11,.148,1.076),Kit.PLASTER,Kit.BONE)
	trim.box(q+Vector3(.0,.18,.457),Vector3(w,.219,.065),Kit.METAL,color.darkened(.258))
	trim.box(q+Vector3(.0,.99,.461),Vector3(w+.092,.071,.128),Kit.METAL,Kit.INK)
	for side:int in [-1,1]:
		trim.box(q+Vector3(side*w*.482,.51,.445),Vector3(.065,.913,.068),Kit.METAL,color.darkened(.19))
		trim.box(q+Vector3(side*w*.482,.99,.0),Vector3(.071,.064,.931),Kit.METAL,Kit.INK)
		features.beam(q+Vector3(side*w*.412,-.492,-.398),q+Vector3(side*w*.412,-.052,.294),
			.065,Kit.INK)
	for index in 7:
		features.box(q+Vector3(w*(index-3)*.124,.589,.456),Vector3(.04,.748,.043),Kit.METAL,Kit.INK)
	if planted:
		features.geraniums(q+Vector3(.0,.767,.607),w*.823,Kit.PINK if x<0. else Kit.SCARLET)


func _shop(y:float,w:float,title:String,color:Color,seed:int) -> void:
	var accent := Kit.SCARLET if seed%2 else Kit.LAGOON
	match title:
		"ЛИМОНАД": accent = Kit.LAGOON
		"ЦВЕТЫ": accent = Color("#ae255c")
		"ФОТО": accent = Color("#223c61")
		"КНИГИ": accent = Color("#653148")
		"ОТКРЫТКИ": accent = Color("#b14a24")
	# Keep the uphill end of the canopy above head height on sloping lanes.
	var lo := y-.27
	var raised := y
	for s:int in [-1,1]:
		var sidewalk := trim.world(Vector3(s*w*.5,.0,1.14))
		var height := Plan.walk_height(ground,sidewalk.x,sidewalk.z)-trim.origin.y
		lo = minf(lo,height-.28)
		raised = maxf(raised,height-.29)
	y = raised
	trim.panel(.0,lo,.076,w+.143,y+3.43-lo,Kit.TIMBER,accent.darkened(.378),1)
	if title in ["ФОТО","ОТКРЫТКИ","КНИГИ","ЦВЕТЫ"]:
		var image_id:int = {"ФОТО":6,"ОТКРЫТКИ":7,"КНИГИ":8,"ЦВЕТЫ":9}[title]
		shell.panel(.0,y+.258,.091,w-.16,2.139,image_id,Kit.CREAM,1)
	else:
		trim.panel(.0,y+.258,.09,w-.16,2.139,Kit.SHOP,Kit.CREAM,1,.97)
	trim.box(Vector3(.0,y+3.11,.194),Vector3(w+.231,.751,.244),Kit.METAL,accent)
	trim.box(Vector3(.0,y+3.494,.223),Vector3(w+.355,.063,.333),Kit.METAL,Kit.BRASS)
	trim.word(host,Vector3(.0,y+3.109,.338),title,.462,w-.167,Kit.CREAM,.0,66.)
	for side:int in [-1,1]:
		var x := side*(w*.5-.032)
		trim.box(Vector3(x,(lo+y+2.74)*.5,.13),Vector3(.123,y+2.74-lo,.166),Kit.METAL,Kit.BRASS)
		trim.box(Vector3(x*.408,y+1.29,.113),Vector3(.102,2.271,.165),Kit.TIMBER,accent)
		features.box(Vector3(x*.924,y+3.108,.324),Vector3(.091,.49,.061),Kit.METAL,Kit.BRASS)
	trim.box(Vector3(.0,y+.294,.233),Vector3(w,.109,.453),Kit.TIMBER,accent)
	var shade := Kit.SCARLET if title=="ЛИМОНАД" else (accent if title in ["ЦВЕТЫ","ФОТО"] else color)
	trim.canopy(Vector3(.0,y+2.731,.316),w+.18,1.44,shade,.386)
	if title=="ЦВЕТЫ":
		_florist(y)
	if title in ["ФОТО","ОТКРЫТКИ","КОФЕ","ЧАЙНАЯ","ЛИМОНАД","КАФЕ У РЕКИ"]:
		_perpendicular_sign(Vector3(-w*.5-.51,y+3.01,1.073),title,accent)


func _florist(y:float) -> void:
	for k in 3:
		var start := Vector3(.0,y+.362+.542*k,.346)
		features.box(start,Vector3(5.98,.069,.56),Kit.TIMBER,Kit.BRONZE)
		for i in 3:
			var tint:Color = [Kit.PINK,Kit.BRASS,Kit.SCARLET,Kit.CREAM][(i+k)%4]
			var stem := start+Vector3(1.926*(i-1),.043,.0)
			features.geraniums(stem,1.731,tint,Kit.LAGOON if k%2 else Kit.BONE)


func _perpendicular_sign(center:Vector3,title:String,color:Color) -> void:
	var hook := center+Vector3.UP*.814
	features.beam(hook-Vector3.BACK*1.017,hook+Vector3.BACK*.618,.065,Kit.INK)
	features.beam(hook-Vector3.BACK*.998-Vector3.UP*.53,hook-Vector3.BACK*.241,.052,Kit.INK)
	for s:int in [-1,1]:
		var p := hook+Vector3.BACK*.291*s
		features.beam(p,p-Vector3.UP*.416,.044,Kit.BRASS)
	var root := features.origin
	var mid := features.world(center)
	features.rod(center-Vector3.RIGHT*.061,center+Vector3.RIGHT*.061,.613,Kit.BRASS,Kit.METAL,16)
	for s:int in [-1,1]:
		features.frame(mid,s*PI*.5)
		features.rod(Vector3.BACK*.061,Vector3.BACK*.082,.557,color,Kit.METAL,16)
		if title=="ЛИМОНАД":
			_lemon_sign()
		else:
			Shopfront._emblem(features,"photo" if title in ["ФОТО","ОТКРЫТКИ"] else "tea")
	features.frame(root)


func _lemon_sign() -> void:
	var mid := Vector3(.0,-.041,.096)
	features.rod(mid,mid+Vector3.BACK*.033,.428,Kit.CREAM,Kit.SOLID,16)
	mid += Vector3.BACK*.041
	for i in 8:
		var angle := i*TAU/8.
		var a := Vector3.UP.rotated(Vector3.BACK,angle+.053)
		var b := Vector3.UP.rotated(Vector3.BACK,angle+TAU/8.-.053)
		var q := mid+(a+b)*.034
		var edge := mid+(a+b).normalized()*.392
		features.quad(q,mid+a*.381,edge,mid+b*.381,Vector3.BACK,Kit.BULB,Vector2.ONE,Kit.BRASS)
	var leaf := mid+Vector3(.0,.361,.006)
	features.quad(leaf,leaf+Vector3(.084,.134,.0),leaf+Vector3(.317,.161,0.),
		leaf+Vector3(.226,.005,.0),Vector3.BACK,Kit.FOLIAGE,Vector2.ONE,Kit.CLOVER)
