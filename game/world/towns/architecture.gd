extends RefCounted

## Four local building traditions share a window atlas and the same physical
## storey heights. The plinth alone changes height as the street climbs.
const Kit := preload("res://world/towns/batch.gd")
const STORY := 3.04
const STUCCO := 8
const CLINKER := 9
const ZINC := 10
const TILES := 11
const GLASS := 12
const TIMBER := 13
const ENAMEL := 14
const CAST := 15
const PAINT := [
	["c87749","eea46c","d67c51","efbf84","cb623e","e89350","d88351","f6d293"],
	["ebc68c","bee0dd","fff2d2","efae7c","cdf1e6","f9daac","dba671","a8d1da"],
	["cd825a","dfa662","cda377","e09053","87b3a4","c17c4e","afa882","e1b983"],
	["f6ddae","b4e5e1","f4a594","ffeccb","ffd593","a1d7df","ffd9c5","f0c585"],
]
const ACCENT := [
	["156a64","205477","98332a","245653","a74c24","265369"],
	["963023","20604f","376384","304d65","b74933","1b6b72"],
	["445943","446368","205945","8d4328","4d5b66","605b51"],
	["127387","166896","208e99","dd5348","1d5b8a","109291"],
]
const ROOF := [
	["25726c","9b4234","487077","ba4e29","21665a","9e3e23"],
	["305268","9d3c2e","246964","3d6771","9a442b","356387"],
	["475759","596055","576168","75473a","2e6257","9c4e32"],
	["429e9d","37748b","649da5","46728a","217e8e","3f717e"],
]
const BEAM := Color("#68361e")
const EDGE := Color("#f1d8ab")
const RUST := Color("#b73c27")
const NIGHT := [Color("#ff7181"),Color("#6eedff"),Color("#ffd75c"),Color("#ec69cf")]
const WHITE := Color("#fff5da")
const SILL := Color("#f3d7a8")
const IRON := Color("#344b50")
const METAL := Color("#31404b")
const FRAME := Color("#30585b")
const OAK := Color("#9f5330")

var shell := Kit.new()
var trim := Kit.new()
var accent := Kit.new()
var town: int
var host: Node3D
var ground
var draw := DisplayServer.get_name() != "headless"


func _init(where: Node3D, regions, style: int) -> void:
	host = where
	town = style
	ground = regions


func _grade(pos: Vector3) -> float:
	return ground.height_at(pos.x,pos.z)


func _frame(at: Vector3, angle: float) -> void:
	shell.frame(at,angle)
	trim.frame(at,angle)
	accent.frame(at,angle)


func build(p: Array, center: Vector2) -> void:
	var face := int(p[5])
	var angle := face * PI * .5
	var w := float(p[2 if face%2==0 else 3])
	var d := float(p[3 if face%2==0 else 2])
	var floors := int(p[4])
	var label := str(p[6]) if p.size()>6 else ""
	var special := str(p[7]) if p.size()>7 else ""
	var arcade := special in ["arcade","casino","night"]
	var addition := special in ["municipal","corner","hotel","studio"]
	var commercial := arcade or addition or special=="kiosk"
	var headline := not label.is_empty()
	var inner := absf(p[1])<36. and absf(p[0])<100.
	var seed := posmod(roundi(float(p[0])*8.33 + float(p[1])*12.678) + town*37,4783)
	var wall := Color(PAINT[town][seed%8])
	var roof := Color(ROOF[town][(seed/2)%6])
	var shade := Color(ACCENT[town][(seed/3)%6])
	var kind := town+4*((seed/5)%2)
	var pos := Vector3(center.x,.0,center.y)
	var span := Basis(Vector3.UP,angle)
	var low := INF
	var high := -INF
	for z: float in [-d*.5,.0,d*.5]:
		for x: float in [-w*.5,.0,w*.5]:
			var y := _grade(pos+span*Vector3(x,.0,z))
			low = minf(low,y)
			high = maxf(high,y)
	var entrance := _grade(pos+span*Vector3(.0,.0,d*.5))
	var deck := minf(high+.065, entrance+.64)
	if addition or special=="kiosk":
		var offset := 4.55 if special=="municipal" else (5.92 if special=="corner" else .0)
		deck = _grade(pos+Vector3.BACK*offset)
	if arcade:
		# These bearings match the grades at the door, centre and rear of
		# VenueAnchors._frontage_plot, including the upper terraces of the Log.
		deck = -INF
		for x: float in [-3.,.0,3.]:
			for z: float in [2.86,.16,-2.69]:
				deck = maxf(deck,_grade(pos+span*Vector3(x,.0,z)))
	pos.y = deck
	var ground_floor := (4.94 if special=="casino" else 3.30) if commercial else (3.82 if headline else 3.11)
	if addition:
		ground_floor = 3.668 if special=="municipal" else (2.637 if special=="corner" else 3.538)
	var top := ground_floor+(floors-1)*STORY
	var base := minf(low-.64,deck-.77)-deck
	_frame(pos,angle)
	if commercial:
		shell.collider(Vector3(0,(top+ground_floor)*.5,0),Vector3(w,top-ground_floor,d))
		if arcade:
			_portico(w,d,base,ground_floor,shade)
	else:
		shell.collider(Vector3(0,(top+base)*.5,0),Vector3(w,top-base,d))
	if not draw:
		return
	_roof(w,d,top,wall,roof,seed,inner or commercial or headline)
	if addition:
		_restore(special,w,d,ground_floor,top,shade,label)
	if special=="kiosk":
		_kiosk(w,d,shade)
	if special in ["night","casino"]:
		_neon(w,d,top,ground_floor,seed)
	for i in 4:
		var width := w if i%2==0 else d
		var reach := d if i%2==0 else w
		var yaw := angle+i*PI*.5
		var at := pos+Vector3.BACK.rotated(Vector3.UP,yaw)*reach*.5
		_frame(at,yaw)
		var bays := maxi(2,roundi(width / (3.52 if town==2 else 2.89)))
		var surface := kind
		if town==1:
			surface = 1 if i==0 or seed%3 else 5
		_wall(width,ground_floor,top,bays,floors-1,surface,wall,seed+i*19)
		if not commercial:
			var plinth := minf(-.087,ground_floor-STORY)
			_panel(.0,base,.0,width,plinth-base,CLINKER if town in [0,2] else STUCCO,wall.darkened(.31))
			if i==0 and headline:
				_panel(.0,plinth,.0,width,ground_floor-plinth,STUCCO,wall.darkened(.09))
				_shop(width,entrance-deck,ground_floor,label,shade,seed)
			else:
				_wall(width,plinth,ground_floor,bays,1,kind,wall.darkened(.143),seed+i*3+10)
				if i==0:
					_door(width,bays,entrance-deck,shade,seed)
		if not (inner or commercial or headline):
			continue
		if i==0 or (i%2==1 and inner and not arcade and width>6.1):
			_relief(width,ground_floor,top,bays,floors,shade,seed+i*17,i==0)
	if special in ["fish","works","beacon","clock","cinema"]:
		_frame(pos,angle)
		preload("res://world/towns/skyline.gd").build(special,host,shell,trim,accent,w,d,top,shade,roof)


func _restore(kind: String,w: float,d: float,y: float,top: float,shade: Color,label: String) -> void:
	var wall := w/2.-.52
	var reach := d/2.-.39
	var pos := shell.origin
	var color := BEAM if town==1 else shade
	shell.open_box(Vector3(.0,y-.048,.0),Vector3(w+.12,.21,d+.12),ENAMEL,color)
	trim.box(Vector3(.0,y-.153,.0),Vector3(w+.057,.091,d+.057),Kit.METAL,SILL)
	# The old cabins had blank ends. Dress the public-facing walls as
	# shop windows. No collision changes below the existing eaves.
	for side: int in [-1,1]:
		var x := wall*side
		trim.box(Vector3(x,1.16,reach),Vector3(.193,2.94,.237),Kit.TIMBER,color)
		_frame(pos+Vector3.RIGHT*x,side*PI*.5)
		for j in 3:
			var a := (j-1)*1.966
			trim.box(Vector3(a,1.52,.053),Vector3(1.551,1.535,.117),Kit.PLASTER,SILL)
			trim.panel(a,.845,.124,1.369,1.326,Kit.FLAT,WHITE,1,.694)
			trim.box(Vector3(a,.736,.118),Vector3(1.696,.1,.24),Kit.METAL,color)
			trim.box(Vector3(a,1.918,.157),Vector3(1.373,.064,.083),Kit.TIMBER,color)
		_frame(pos,.0)
	var municipal := kind=="municipal"
	for side: int in [-1,1]:
		if (kind in ["hotel","studio"] and side>0) or (side<0 and kind!="studio"):
			continue
		_frame(pos+Vector3.BACK*reach*side,.0 if side>0 else PI)
		var caption := label
		if municipal:
			caption = ["","АВТОВОКЗАЛ","РЫНОК ЗАПЧАСТЕЙ","НАБЕРЕЖНАЯ"][town]
		elif kind=="corner":
			caption = ["БУЛОЧНАЯ","ПРОДУКТЫ","ПРОДУКТЫ","БАКАЛЕЯ"][town]
		if side<0:
			for hand: int in [-1,1]:
				var x := w*.233*hand
				trim.panel(x,.433,.071,w*.368,2.274,Kit.SHOP,WHITE,1,.587)
				trim.box(Vector3(x,2.203,.112),Vector3(w*.379,.092,.109),Kit.TIMBER,color)
				trim.box(Vector3(x,.406,.133),Vector3(w*.38,.114,.307),Kit.PLASTER,SILL)
		if caption.is_empty():
			continue
		var width := w*(.639 if municipal else .779)
		var mid := y-.411
		var height := .557 if kind=="corner" else .682
		shell.open_box(Vector3(.0,mid,.348),Vector3(width,height,.251),ENAMEL,color)
		for hand: int in [-1,1]:
			trim.box(Vector3(.0,mid+hand*height*.5,.422),Vector3(width+.103,.057,.191),Kit.METAL,SILL)
		trim.word(host,Vector3(.0,mid,.509),caption,height*.59,width-.248,WHITE,52.)
		if municipal or side<0:
			trim.open_box(Vector3(.0,mid-.39,.646),Vector3(width+.34,.138,1.393),Kit.METAL,color)
			trim.box(Vector3(.0,mid-.415,1.356),Vector3(width+.28,.066,.075),Kit.BULB,Kit.OCHRE)
	_frame(pos,.0)
	if kind=="hotel":
		trim.box(Vector3(.0,top+.994,d*.43),Vector3(7.13,1.644,.273),Kit.METAL,shade)
		trim.word(host,Vector3(.0,top+1.021,d*.43+.162),"О Т Е Л Ь",1.12,6.451,WHITE,104.)
		for i in 14:
			accent.oval(Vector3(-3.27+i*.503,top+.263,d*.43+.161),Vector3.ONE*.053,Kit.OCHRE,Kit.BULB)


func _kiosk(w: float, d: float, shade: Color) -> void:
	var pos := shell.origin
	trim.box(Vector3(.0,3.226,.0),Vector3(w+.649,.241,d+.849),Kit.METAL,shade)
	for side: int in [-1,1]:
		_frame(pos+Vector3.RIGHT*side*(w*.5+.119),side*PI*.5)
		trim.box(Vector3(.0,1.724,.0),Vector3(4.136,2.198,.118),Kit.METAL,IRON)
		shell.panel(.0,.729,.073,3.962,1.984,17,Kit.RED,1,float(town))
		var poster: String = ["РЫЖИЙ ЯР","СНЕЖНЫЙ ПЛЁС","","КУНИС"][town]
		trim.word(host,Vector3(.0,2.418,.125),poster,.364,3.39,WHITE,38.)
	_frame(pos,.0)


func _panel(x: float, y: float, z: float, w: float, h: float, kind: int, tint: Color) -> void:
	shell.panel(x,y,z,w,h,kind,tint,1)


func _wall(w: float, lo: float, hi: float, bays: int, floors: int, kind: int, color: Color, seed: int) -> void:
	var a := w*.5
	shell.quad(Vector3(-a,lo,0),Vector3(a,lo,0),Vector3(a,hi,0),Vector3(-a,hi,0),
		Vector3.BACK,kind,Vector2(bays,floors),color,float(seed%257))


func _portico(w: float,d: float,low: float,h: float,color: Color) -> void:
	# A courtyard colonnade always stands on four real feet, even before
	# the individual activity rooms stream in. No solid across the threshold.
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			var x := (w*.5-.122)*side
			var z := (d*.5-.157)*end
			shell.collider(Vector3(x,(low+h)*.5,z),Vector3(.212,h-low,.228))
			if draw:
				shell.box(Vector3(x,(low+h)*.5,z),Vector3(.222,h-low,.238),ENAMEL,color)
				trim.box(Vector3(x,.106,z),Vector3(.29,.37,.29),Kit.PLASTER,EDGE)
				trim.box(Vector3(x,h-.19,z),Vector3(.287,.244,.29),Kit.METAL,EDGE)
	if draw:
		shell.open_box(Vector3(.0,h-.07,.0),Vector3(w+.07,.161,d+.14),STUCCO,WHITE)


func _door(w: float,bays: int,y: float,color: Color,seed: int) -> void:
	var bay := w/bays
	var x := -w*.5 + (float(bays/2)+.5)*bay
	var wide := minf(2.02,bay*.895)
	trim.panel(x,y-.32,.043,wide,2.96,Kit.PLASTER,EDGE,1)
	trim.panel(x,y-.28,.063,wide-.203,2.7,9,color.lightened(.23),1)
	trim.box(Vector3(x,y+2.472,.345),Vector3(wide+.17,.124,.843),Kit.METAL,color)
	if seed%3==0:
		trim.panel(x-wide*.39,y+1.53,.083,.29,.347,Kit.METAL,IRON,1)


func _relief(w: float,lo: float,top: float,bays: int,floors: int,color: Color,seed: int,principal: bool) -> void:
	var pitch := w/bays
	var corner := BEAM if town==1 else (IRON if town==2 else EDGE)
	var start := lo if not principal else lo-.111
	for hand: int in [-1,1]:
		var x: float = hand*(w*.5-.129)
		trim.box(Vector3(x,(top+start)*.5,.037),Vector3(.235,top-start,.17),Kit.PLASTER,corner)
		if town==0 and principal:
			for k in floors-1:
				trim.box(Vector3(x,start+1.71+k*STORY,.152),Vector3(.417,.214,.223),Kit.PLASTER,WHITE)
	if not principal:
		return
	trim.box(Vector3(.0,lo+.038,.102),Vector3(w+.142,.18,.251),Kit.PLASTER,corner)
	var n := maxi(1,floors-1)
	if town==1:
		for k in n:
			var y := lo+STORY*k+.103
			trim.box(Vector3(.0,y,.083),Vector3(w+.194,.17,.264),Kit.TIMBER,BEAM)
			if k==0 or k==n-1 and k>1:
				_balcony(.0,y,w-.526,color,true)
		for j in range(1,bays):
			var p := Vector3(-w*.5+pitch*j, (lo+top)*.5,.065)
			trim.box(p,Vector3(.116,top-lo,.164),Kit.TIMBER,BEAM)
	elif town==3:
		for k in n:
			var y := lo+k*STORY+.179
			var reach := .772 if (k+seed)%2 else .577
			_balcony((1.-reach)*w*.32*(1 if seed%2 else -1),y,w*reach,color,false)
	elif town==0:
		for i in bays:
			var center := -w*.5+pitch*(i+.5)
			for k in n:
				var y := lo+STORY*k
				trim.box(Vector3(center,y+.491,.123),Vector3(pitch*.671,.112,.351),Kit.PLASTER,WHITE)
				if (seed+i*7+k*3)%6==1:
					_balcony(center,y+.096,pitch*.864,color,false)
	elif town==2:
		for i in range(1,bays,2):
			var x := -w*.5+pitch*i
			trim.box(Vector3(x,(lo+top)*.5,.095),Vector3(.346,top-lo,.281),Kit.PLASTER,color)
			trim.box(Vector3(x,top-.574,.179),Vector3(.429,.17,.364),Kit.METAL,Kit.OCHRE)
		for k in range(0,n,2):
			var y := lo+k*STORY+.393
			trim.box(Vector3(.0,y,.179),Vector3(w-.451,.115,.428),Kit.METAL,IRON)


func _balcony(x: float,y: float,w: float,color: Color,alpine: bool) -> void:
	var line := BEAM if alpine else IRON
	var face := OAK if alpine else color
	var rail := Kit.TIMBER if alpine else Kit.METAL
	var slab := BEAM if alpine else WHITE
	trim.open_box(Vector3(x,y,.467),Vector3(w+.142,.162,1.061),rail,slab)
	trim.box(Vector3(x,y+.919,.952),Vector3(w+.076,.074,.094),rail,line)
	trim.box(Vector3(x,y+.252,.953),Vector3(w,.34,.075),rail,face)
	for side: int in [-1,1]:
		var edge := x+side*(w*.5-.02)
		trim.box(Vector3(edge,y+.478,.482),Vector3(.077,.84,.941),rail,face)
		trim.box(Vector3(edge,y+.918,.47),Vector3(.093,.069,.969),rail,line)
	var slots := maxi(3,roundi(w/(.62 if alpine else .396)))
	for j in slots:
		var left := x-w*.5+j*w/slots
		var right := left+w/slots
		if alpine:
			var a := Vector3(left,y+.35,.956)
			var b := Vector3(right,y+.875,.956)
			accent.beam(a,b,.054,BEAM)
			accent.beam(a+Vector3.UP*.53,b-Vector3.UP*.53,.054,BEAM)
		else:
			accent.box(Vector3((left+right)*.5,y+.642,.939),Vector3(.042,.51,.042),rail,line)


func _shop(width: float,y: float,cap: float,label: String,tint: Color,seed: int) -> void:
	var w := minf(width-.68,9.25)
	var low := minf(-.36,y-.275)
	var left := -w*.5
	var style := BEAM if town==1 else tint
	var mid := cap-.54
	var bright := WHITE if town!=2 else Kit.OCHRE
	trim.panel(.0,low,.048,w+.236,cap-low,Kit.TIMBER,style.darkened(.33),1)
	var split := w>5.7
	var count := 3 if split else 2
	var gap := 1.24
	var bay := (w-gap)/float(count-1)
	var door := .0 if split else left+gap*.5
	var trace := -w*.5
	for i in count:
		var entry := i==(1 if split else 0)
		var span := gap if entry else bay
		var x := trace+span*.5
		trace += span
		if entry:
			trim.panel(x,low,.074,span-.035,2.768-low,9,style.lightened(.16),1)
			trim.panel(x,y+1.051,.089,span*.694,1.082,Kit.FLAT,Color("#a0bbc4"),1,.639)
			accent.box(Vector3(door-.367,y+.918,.135),Vector3(.046,.283,.088),Kit.METAL,Kit.OCHRE)
		else:
			trim.panel(x,.323,.078,span-.122,2.217,Kit.SHOP,WHITE,1,.781)
			trim.box(Vector3(x,.325,.177),Vector3(span,.126,.38),Kit.PLASTER,EDGE)
			trim.box(Vector3(x,2.123,.123),Vector3(span,.073,.081),Kit.TIMBER,style)
			if span>2.99:
				trim.box(Vector3(x,1.472,.113),Vector3(.087,2.216,.086),Kit.TIMBER,style)
		trim.box(Vector3(x-span*.5,1.13,.119),Vector3(.114,3.27,.139),Kit.TIMBER,style)
	trim.box(Vector3(w*.5,1.13,.119),Vector3(.114,3.27,.139),Kit.TIMBER,style)
	trim.box(Vector3(.0,mid,.261),Vector3(w+.29,.854,.265),Kit.METAL,style)
	for side: int in [-1,1]:
		trim.box(Vector3(.0,mid+side*.416,.315),Vector3(w+.36,.063,.314),Kit.METAL,bright)
	trim.word(host,Vector3(.0,mid,.421),label,.472,w-.211,Kit.PALE,52.)
	if town==2 or seed%4==0:
		trim.open_box(Vector3(.0,2.735,.645),Vector3(w+.322,.122,1.362),Kit.METAL,style)
		trim.box(Vector3(.0,2.718,1.331),Vector3(w+.321,.098,.03),Kit.BULB,Kit.OCHRE)
	else:
		_awning(w+.31,style if town!=1 else RUST)
	for hand: int in [-1,1]:
		var x: float = hand*(w*.5-.103)
		accent.box(Vector3(x,2.472,.224),Vector3(.146,.303,.182),Kit.BULB,Kit.OCHRE)


func _awning(w: float,tint: Color) -> void:
	var n := ceili(w/.417)
	if n%2==0:
		n += 1
	var span := w/n
	var point := Vector3(-w*.5,2.828,.246)
	var edge := Vector3(.0,-.406,1.11)
	var side := Vector3.RIGHT*span
	var drop := Vector3.DOWN*.156
	for i in n:
		var shade := tint if i%2==0 else WHITE
		var end := point+side
		trim.quad(point,end,end+edge,point+edge,Vector3(0,1.,.37),Kit.SOLID,Vector2.ONE,shade)
		trim.quad(point,end,end+edge,point+edge,Vector3(0,-1.,-.37),Kit.SOLID,Vector2.ONE,shade.darkened(.211))
		trim.quad(point+edge,end+edge,end+edge+drop,point+edge+drop,Vector3.BACK,Kit.SOLID,Vector2.ONE,shade)
		point = end
	for hand: int in [-1,1]:
		var end := Vector3(hand*w*.49,2.423,1.353)
		accent.beam(end,end+Vector3(0,-.287,-1.174),.043,IRON)


func _roof(w: float,d: float,y: float,wall: Color,roof: Color,seed: int,dressed: bool) -> void:
	var rim := EDGE if town in [0,3] else (BEAM if town==1 else METAL)
	shell.open_box(Vector3(.0,y-.036,.0),Vector3(w+.39,.241,d+.43),STUCCO,rim)
	if town==1 or (town==0 and seed%4==1):
		_gables(w,d,y,roof,wall,seed,dressed)
	elif town==0:
		_hip(w,d,y,roof,seed)
	elif town==2 and seed%3!=1:
		_saw(w,d,y,roof,wall)
	else:
		shell.box(Vector3(.0,y+.205,.0),Vector3(w+.29,.22,d+.31),ZINC,roof)
		var setback := Vector3(w*.21,y+.973,-d*.13)
		var penthouse := Vector3(w*.375,1.322,d*.476)
		shell.box(setback,penthouse,STUCCO,wall)
		shell.box(setback+Vector3.UP*.734,penthouse*Vector3(1.086,.136,1.128),STUCCO,rim)
		if town==3:
			trim.box(Vector3(.0,y-.348,.0),Vector3(w+.094,.126,d+.122),Kit.METAL,roof)
			if dressed:
				for hand: int in [-1,1]:
					trim.box(Vector3(w*-.281,y+.723,hand*d*.364),Vector3(.105,.91,.128),Kit.METAL,IRON)
				for i: int in [0,1]:
					trim.box(Vector3(w*-.281,y+.862+i*.284,.0),Vector3(.098,.083,d*.754),Kit.METAL,WHITE)
		elif dressed:
			trim.box(Vector3(-w*.216,y+.631,.0),Vector3(1.52,.795,1.32),Kit.METAL,IRON)
			for i in 6:
				accent.box(Vector3(-w*.216,y+.354+i*.096,.683),Vector3(1.4,.049,.065),Kit.METAL,SILL)


func _hip(w: float,d: float,y: float,roof: Color,seed: int) -> void:
	var a := w*.5+.283
	var b := d*.5+.291
	var e := a-minf(a*.671,b*.783)
	var rise := clampf(minf(w,d)*.26,1.36,2.552)
	var kind := TILES if seed%3 else ZINC
	var t := y+.095
	var end := t+rise
	for s: int in [-1,1]:
		var z: float = s*b
		shell.quad(Vector3(-a,t,z),Vector3(a,t,z),Vector3(e,end,0),Vector3(-e,end,0),
			Vector3(0,b,s*rise),kind,Vector2(2.*a*3.4,b*2.98),roof)
		var apex := Vector3(e*s,end,.0)
		shell.quad(Vector3(a*s,t,-b),Vector3(a*s,t,b),apex,apex,
			Vector3(s*rise,a-e,.0),kind,Vector2(2.*b*3.4,(a-e)*3.),roof)
	shell.box(Vector3(.0,end,.0),Vector3(e*2.+.22,.117,.154),CAST,roof.lightened(.23))
	_stack(Vector3(w*.296,end,.0),.67)


func _stack(center: Vector3,w: float) -> void:
	shell.box(center+Vector3.DOWN*.57,Vector3(w,2.81,w*1.18),CLINKER,Color("#bb7554"))
	shell.box(center+Vector3.UP*.839,Vector3(w+.116,.179,w*1.34),STUCCO,WHITE)


func _gables(w: float,d: float,y: float,roof: Color,wall: Color,seed: int,extra: bool) -> void:
	var a := w*.5+.412
	var b := d*.5+.408
	var rise := clampf(w*.317,2.07,4.48) if town==1 else clampf(w*.241,1.62,2.64)
	var ridge := y+rise
	var peak := Vector3(.0,ridge,b)
	var tint := BEAM if town==1 else WHITE
	for s: int in [-1,1]:
		var e := Vector3(a*s,y-.114,b)
		var v := Vector3(.0,.0,-2.*b)
		var kind := ZINC if seed%4 or town==1 else TILES
		var tile := Vector2(b*4.97,a*3.01)
		shell.quad(e,e+v,peak+v,peak,Vector3(s*rise,a,0),kind,tile,roof)
		shell.quad(e,e+v,peak+v,peak,Vector3(-s*rise,-a,0),CAST,Vector2.ONE,tint.darkened(.34))
		var z: float = s*d*.5
		var apex := Vector3(.0,ridge,z)
		shell.quad(Vector3(-w*.5,y,z),Vector3(w*.5,y,z),apex,apex,Vector3(0,0,s),
			STUCCO if town==1 else CLINKER,Vector2.ONE,wall.lightened(.11))
		if extra:
			for side: int in [-1,1]:
				trim.beam(Vector3(side*a,y-.115,s*b),Vector3(.0,ridge,s*b),.204,tint,.224)
		if extra and s==1:
			for i: int in [-2,-1,0,1,2]:
				var factor := float(i)*.291
				var x := a*factor
				var high := (rise-.097)*(1.-absf(factor))
				trim.box(Vector3(x,y+high*.5,z+.126),Vector3(.15,high,.225),Kit.TIMBER,tint)
			for j in range(-2,2):
				var x := (j+.5)*.291*a
				var high := y+(.264 if absi(j)==2 or j==1 else .461)*rise
				trim.beam(Vector3(x-.137*a,y+.088,z+.143),Vector3(x+.137*a,high,z+.143),.122,tint)
				trim.beam(Vector3(x+.137*a,y+.088,z+.143),Vector3(x-.137*a,high,z+.143),.122,tint)
	shell.box(Vector3(0,ridge,.0),Vector3(.198,.153,b*2.+.048),CAST,roof.lightened(.22))
	_stack(Vector3(.136*w,ridge-.21,-d*.296),.731)


func _saw(w: float,d: float,y: float,roof: Color,wall: Color) -> void:
	var cycles := clampi(roundi(w/5.22),2,4)
	var pitch := w/cycles
	var top := y+1.95
	var bottom := y+.10
	for i in cycles:
		var a := -w*.5+pitch*i
		var b := a+pitch
		var rise := top-bottom
		var z := d*.5
		shell.quad(Vector3(a,bottom,z),Vector3(b,top,z),Vector3(b,top,-z),Vector3(a,bottom,-z),
			Vector3(-rise,pitch,0),ZINC,Vector2(pitch*3.2,d*1.93),roof)
		shell.quad(Vector3(b,bottom,z),Vector3(b,bottom,-z),Vector3(b,top,-z),Vector3(b,top,z),
			Vector3.RIGHT,GLASS,Vector2(d*.84,2.),Color("#658793"))
		for hand: int in [-1,1]:
			var side: float = hand*z
			var apex := Vector3(b,top,side)
			shell.quad(Vector3(a,bottom,side),Vector3(b,bottom,side),apex,apex,
				Vector3(0,0,hand),CLINKER,Vector2.ONE,wall)
		trim.box(Vector3(b,top,0),Vector3(.173,.109,d+.167),Kit.METAL,Kit.OCHRE)


func _neon(w: float,d: float,y: float,base: float,seed: int) -> void:
	var color: Color = NIGHT[seed%4]
	for end: int in [-1,1]:
		var x := end*(w*.5-.33)
		var h := y-base+.25
		trim.box(Vector3(x,base+h*.5,d*.5+.16),Vector3(.332,h,.221),Kit.METAL,IRON)
		trim.box(Vector3(x,base+h*.5,d*.5+.281),Vector3(.117,h-.222,.056),Kit.BULB,color)
	trim.box(Vector3(.0,y+.016,d*.5+.229),Vector3(w,.139,.133),Kit.BULB,color)
	trim.box(Vector3(.0,base+.071,d*.5+.245),Vector3(w,.107,.124),Kit.BULB,color)


func publish(paint: ShaderMaterial, details: ShaderMaterial, label: String) -> void:
	shell.publish(host,label+"Roofs",paint,486.)
	trim.publish(host,label+"Shops",details,119.)
	accent.publish(host,label+"Tracery",details,77.,false)

