extends Node3D

## The vehicle is the reference frame. Repeating, metre-wide sections of the
## boulevard move as rigid bodies at wheel speed, never against the sky.
const Stops:=preload("stops.gd")
const Cabin:=preload("cabin.gd")
const B:=Cabin.B
const Ride:=Cabin.Ride
const SEGMENT:=38.4
const Z:=Vector3.BACK
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const WALL:=[Color("#ffe6b0"),Color("#c78159"),Color("#98c9be"),Color("#f4aca1"),Color("#ede9ca"),Color("#f3ac60")]
const ROOF:=[Color("#ad5137"),Color("#167572"),Color("#425276"),Color("#ab4a44")]
var tower:Node3D
var target:Node3D
var dials:Array[Node3D]=[]
var blocks:Array[Node3D]=[]
var speed:=.0
var travel:=.0
var paint:Material
var banners:Node3D
var _clock:=.0
var _quiet:=false
var _color:=0
var stops:Stops


func build(material:Material,r:Ride)->void:
	name="WindowView"
	paint=material
	position.y=Cabin.ASPHALT
	_quiet=r.reduced
	_color=posmod(r.party.source.hash()+r.party.destination.hash()+r.party.token,6)
	var b:=B.new()
	b.piece(.0,-.107,.0,10.81,.214,189.,Color("#566170"),B.METAL)
	for side:float in [-1.,1.]:
		b.piece(side*5.27,.061,.0,.214,.126,185.,B.CREAM)
		b.piece(side*6.57,.056,.0,2.4,.106,179.,Color("#e2bb94"))
		b.piece(side*14.6,.036,.0,14.174,.071,179.,Color("#8bb661"))
		b.piece(side*4.995,.003,.0,.096,.003,181.,B.CREAM)
	b.bake(self,paint,"Road")
	for i in 4:
		var district:=B.node(self,"Quarter"+str(i))
		blocks.append(district)
		if i==3:
			for child in blocks[0].get_children():
				district.add_child(child.duplicate())
		else:
			_stretch(district,i)
	stops=Stops.new(self,material,r)
	_clocktower(r)
	_bunting()


func _stretch(root:Node3D,part:int)->void:
	var b:=B.new()
	for j in 8:
		var z:=j*4.8
		b.piece(-2.169,.003,z,.147,.005,2.31,B.CREAM)
		for s:float in [-1.,1.]:
			if (j+part)%2==0:
				var pole:=Vector3(s*6.49,.114,z)
				b.line(pole,pole+UP*4.32,.061,B.DEPTH)
				b.line(pole,pole+UP*.54,.141,B.DEPTH)
				b.line(pole+UP*4.317,pole+UP*4.976-X*s*1.098,.042,B.DEPTH)
				b.ball(s*5.397,5.01,z,.369,.094,.139,B.MILK,B.BULB)
			else:
				_tree(b,Vector3(s*7.18,.106,z+1.11),1.+.20*sin(part*7.+j),part+j+int(s))
	for side:float in [-1.,1.]:
		for j in 4:
			var index:=part*4+j+int(side)+_color
			var z:=j*9.6+4.8
			var facing:=-side*PI*.5
			b.frame(Vector3(side*9.324,.085,z),facing)
			if (index+2)%5==1:
				_garden(b,index)
			else:
				_house(b,index)
			b.frame(Vector3.ZERO)
			# A set of close posts gives the windows an unmistakable parallax.
			b.piece(side*7.861,.395,z,.072,.073,9.6,B.CREAM)
			b.piece(side*7.861,.593,z,.072,.046,9.6,B.CREAM)
			for k in 7:
				b.piece(side*7.859,.394,z-4.407+k*1.39,.102,.661,.098,B.MOSS)
	if part==2:
		for j in 9:
			b.piece(-4.55+j*1.12,.008,23.98,.597,.009,1.8,B.CREAM)
		for side:float in [-1.,1.]:
			b.piece(7.97*side,1.034,26.17,.164,2.003,.148,B.DEPTH)
			b.bevel(Vector3(7.963*side,2.226,26.17),Vector3(.15,.613,.653),.033,B.BLUE)
			b.rod(Vector3(7.86*side,2.23,26.17),Vector3(8.065*side,2.23,26.17),.228,B.CREAM,B.SOLID,10)
	b.bake(root,paint,"Shopfronts",true)


func _house(b:B,i:int)->void:
	var floors:=1+posmod(i,3)
	var h:=2.529*floors+.17
	var tint:Color=WALL[posmod(i,6)]
	var roof:Color=ROOF[posmod(i+1,4)]
	b.piece(.0,h*.5,-1.627,7.519,h,3.34,tint,B.PLASTER)
	b.piece(.0,.191,.044,7.539,.314,.093,roof)
	b.piece(.0,h-.07,.073,7.719,.153,.251,B.CREAM)
	b.piece(.0,h+.154,-1.572,7.739,.281,3.809,roof)
	b.piece(2.71,h+.41,-1.83,.659,.91,.62,B.BRASS,B.BRICK)
	b.piece(2.71,h+.877,-1.83,.773,.134,.742,roof)
	for storey in floors:
		var y:=storey*2.514+1.24
		for window in 4:
			var x:=(window-1.5)*1.78
			if storey==0 and window==2:
				b.piece(x,1.023,.098,1.381,2.042,.137,roof)
				b.piece(x,1.33,.176,1.16,1.26,.024,B.DEPTH)
				b.piece(x,.164,.322,1.446,.288,.548,B.ALLOY)
				b.piece(x,1.311,.226,.036,1.932,.084,B.GOLD)
				continue
			b.piece(x,y,.069,1.346,1.516,.152,B.MILK)
			b.piece(x,y,.158,1.182,1.323,.031,B.BLUE if (i+storey+window)%3!=0 else B.DEPTH)
			b.piece(x,y,.184,.076,1.345,.032,B.MILK)
			b.piece(x,y+.232,.196,1.251,.045,.047,B.MILK)
			b.piece(x,y-.754,.179,1.457,.083,.348,B.CREAM)
		if storey==0:
			for k in 11:
				var x:=float(k-5)*.658
				var color:Color=roof if k%2 else B.MILK
				b.beam(Vector3(x,2.431,.03),Vector3(x,2.179,.815),.664,color,.082,B.CLOTH)
				b.piece(x,2.127,.819,.652,.13,.065,color,B.CLOTH)


func _tree(b:B,at:Vector3,k:float,index:int)->void:
	var crown:Color=[B.MOSS,Color("#95c260"),Color("#5e9d50"),Color("#99b83c"),B.SPRING][posmod(index,5)]
	b.rod(at,at+UP*2.36*k,.119,B.RUSSET,B.TIMBER,7,.078)
	for j in 3:
		var s:=float(j-1)
		var tip:=at+Vector3(.731*sin(index*5.+j),2.826+.561*(1.-absf(s)),.86*s)*k
		b.line(at+UP*1.763*k,tip,.078,B.WOOD)
		b.oval(tip,Vector3(1.018,1.191,1.073)*k,crown.lightened(.084*j),B.FOLIAGE,6)
	for i in 3:
		b.oval(at+Vector3(.096,.31,.581*(i-1)),Vector3(.314,.46,.524),B.MOSS,B.FOLIAGE,5)


func _garden(b:B,i:int)->void:
	for j in 3:
		_tree(b,Vector3(2.87*(j-1),.0,-.21-2.616*(j%2)),.84+j*.16,i+j)
	for j in 9:
		b.ball(.81*(j-4),.317,.731,.56,.437,.71,B.SPRING,B.FOLIAGE,6)
		b.ball(.81*(j-4),.758,.731,.231,.263,.31,B.GOLD if j%2 else B.PINK,B.BLOOM,5)
	b.piece(.0,.281,-4.821,8.211,.507,1.378,B.ICE)
	b.line(Vector3(.0,.0,-4.716),Vector3(.0,5.194,-4.716),.169,B.DEPTH)
	b.rod(Vector3(.0,4.369,-4.697),Vector3(0.,5.736,-4.697),2.986,B.TANGERINE,B.CLOTH,12,.246)


func _clocktower(r:Ride)->void:
	# This is a real stop marker at the end of a long boulevard. For the
	# picture the bus pauses and the hero pans the view, never the tower.
	tower=B.node(self,"TownClock",Vector3(2.667,.0,-29.08))
	var b:=B.new()
	b.piece(.0,3.348,.0,5.546,6.72,3.155,B.CREAM,B.PLASTER)
	b.piece(.0,6.583,.0,5.778,.224,3.837,B.SEA)
	for s:float in [-1.,1.]:
		b.piece(s*2.581,3.327,1.627,.309,6.631,.179,B.BRASS)
		b.piece(s*1.849,1.677,1.611,.896,2.276,.097,B.DEPTH)
		b.piece(s*1.849,1.677,1.685,.076,2.276,.048,B.CREAM)
		b.piece(s*1.849,2.049,1.685,.896,.067,.048,B.CREAM)
	b.rod(Vector3(.0,6.59,.0),Vector3(.0,9.07,.0),3.457,B.SEA,B.METAL,8,.052)
	b.line(Vector3(.0,8.74,.0),Vector3(.0,9.813,.0),.047,B.DEPTH)
	b.ball(.0,9.648,.0,.207,.207,.207,B.GOLD)
	b.piece(.0,9.188,.03,1.703,.498,.051,B.RED,B.CLOTH)
	b.piece(.0,1.343,1.682,1.855,2.623,.421,B.RED)
	b.piece(.0,3.127,1.723,5.277,.806,.272,B.DEPTH)
	B.plate(tower,"Name",r.party.stop,Vector3(.0,3.127,1.887),.0,.517,4.947,B.CREAM)
	target=B.node(tower,"ClockFace",Vector3(.0,4.991,1.804))
	b.rod(Vector3(.0,4.991,1.68),Vector3(.0,4.991,1.867),1.267,B.DEPTH,B.METAL,28)
	b.rod(Vector3(.0,4.991,1.869),Vector3(.0,4.991,1.907),1.129,B.CREAM,B.METAL,28)
	for i in 12:
		b.ball(.973*cos(i*TAU/12.),4.991+.973*sin(i*TAU/12.),1.924,.057,.057,.059,B.RUSSET)
	for d:float in [-1.,1.]:
		b.piece(d*4.723,.105,.683,4.32,.211,2.873,B.CREAM)
		b.piece(d*4.523,2.738,.141,3.421,.19,2.163,B.DEPTH)
		for pos in [3.83,5.44]:
			b.line(Vector3(d*pos,.194,.627),Vector3(d*pos,2.757,.627),.079,B.DEPTH)
		b.piece(d*4.511,.719,.426,2.553,.11,.435,B.BRASS)
		b.piece(d*4.511,1.132,.261,2.417,.662,.124,B.SEA)
	b.piece(.0,.056,2.026,6.591,.131,1.272,B.CREAM)
	b.piece(.0,.141,1.948,4.51,.139,.782,B.BRASS)
	b.bake(tower,paint,"Belfry",true)
	for j in 2:
		var pointer:=B.node(target,"Hand"+str(j),Vector3(.0,.0,.191+j*.054))
		b.beam(Vector3(.0,-.091,.0),Vector3(.0,.793-j*.181,.0),.096,B.RED if j==0 else B.DEPTH)
		b.bake(pointer,paint,"Minute")
		dials.append(pointer)


func _bunting()->void:
	banners=B.node(self,"Pennants")
	var b:=B.new()
	for i in 3:
		var z:=-8.79 if i==0 else -30.5-5.1*i
		for s:float in [-1.,1.]:
			b.line(Vector3(5.56*s,.1,z),Vector3(5.56*s,5.149,z),.047,B.SEA)
		for j in 14:
			var x:=-5.56+11.12*j/14.
			var next:=x+11.12/14.
			var y:=4.32+.03*x*x
			var goal:=4.32+.03*next*next
			var a:=Vector3(x,y,z)
			var c:=Vector3(next,goal,z)
			b.line(a,c,.018,B.INK)
			var center:=a.lerp(c,.5)-UP*.435
			b.quad(a.lerp(c,.07),a.lerp(c,.93),center+X*.01,center-X*.01,Z,B.CLOTH,Vector2.ONE,
				[B.RED,B.GOLD,B.ICE,B.MILK][(j+i)%4])
	b.bake(banners,paint,"StreetFair")


func update_scene(r:Ride,dt:float)->void:
	_clock+=dt
	var photo:=(r.view!=null and r.view.kind=="photo") or r.party.helped.size()==5
	var halted:=r.mode in ["exit","slip"] or photo
	var cruise:=2.34 if _quiet else 5.64
	if r.mode=="intro":
		cruise*=smoothstep(1.281,2.162,r.age/(.438 if r.reduced else 1.))
	speed=move_toward(speed,.0 if halted else cruise,dt*(9.418 if halted else 4.483))
	travel+=speed*dt
	stops.move(r,travel,speed,halted)
	var offset:=fposmod(travel,SEGMENT*4.)
	for j in blocks.size():
		blocks[j].position.z=fposmod(offset+SEGMENT*j+SEGMENT*2.475,SEGMENT*4.)-SEGMENT*2.475
	tower.visible=photo or r.mode in ["exit","slip"] and r.outcome=="arrived"
	banners.visible=tower.visible
	dials[0].rotation.z=-.43-_clock*.073
	dials[1].rotation.z=-2.5-_clock*.007
