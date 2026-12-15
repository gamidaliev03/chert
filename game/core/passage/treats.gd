extends RefCounted

## Merchandise is made in the same scale and with the same materials as
## the harbour. The bought props also appear at the real quay after a load.
const Supplies := preload("res://sim/serial_supplies.gd")
const B := preload("res://world/brod/urban_mesh.gd")
const Finish := preload("res://world/brod/finishes.gd")
const CREAM := Color("#ffeece")
const PINK := Color("#f48783")
const TART := Color("#dc4144")
const BERRY := Color("#9f2c42")
const YEAST := Color("#cb6928")
const GOLD := Color("#ffbd44")
const MINT := Color("#4ab597")
const BLUE := Color("#32759b")
const INK := Color("#112a3a")
const WINE := Color("#612d56")
const LAMPS:=[PINK,MINT,GOLD,CREAM,TART,BLUE]
var pier: Node3D
var rail: Node3D


static func draw(b: B, id: String) -> void:
	match id:
		"snacks":
			b.rod(Vector3(.0,-.104,.0),Vector3(.0,-.012,.0),.135,YEAST,B.TIMBER,15,.184)
			for j in 3:
				b.rod(Vector3(.0,-.078+j*.038,.0),Vector3(.0,-.068+j*.038,.0),.157+.018*j,GOLD,B.TIMBER,16)
			for i in 4:
				var centre:=Vector3((i%2-.5)*.155,.027+floori(i*.5)*.046,(floori(i*.5)-.5)*.15)
				for j in 3:
					var p:=centre+Vector3(.0,.041,-.034+.034*j)
					b.beam(p+Vector3(-.029,.0,-.009),p+Vector3(.032,.0,.014),.011,YEAST,.008,B.SOLID)
				b.oval(centre,Vector3(.081,.047,.086),Color("#f3ae50"),B.SOLID,12)
			for i in 12:
				var a:=PI*i/12.
				var c:=PI*(i+1)/12.
				b.rod(Vector3(.182*cos(a),.172*sin(a),.0),Vector3(.182*cos(c),.172*sin(c),.0),.012,YEAST,B.TIMBER,7)
		"shawl":
			for j in 15:
				var a:=TAU*j/15.
				var c:=TAU*(j+1)/15.
				for k in 3:
					var y:=.043+k*.032
					b.rod(Vector3(.167*cos(a),y,.149*sin(a)),Vector3(.167*cos(c),y,.149*sin(c)),.024,GOLD if k==1 else TART,B.CLOTH,7)
			for side: float in [-1.,1.]:
				var p:=Vector3(side*.045,.041,.149)
				var q:=p+Vector3(side*.045,-.236 if side<0 else -.151,.046)
				b.beam(p,q,.084,TART,.022,B.CLOTH)
				for k in 4:
					var z:=q+Vector3((k-1.5)*.021,.0,.0)
					b.rod(z,z+Vector3(.0,-.034,.0),.007,GOLD,B.CLOTH,5)
				var stripe:=q.lerp(p,.203)
				b.beam(stripe+Vector3(-.042,.0,.012),stripe+Vector3(.042,.0,.012),.019,CREAM,.013,B.CLOTH)
		"dessert":
			b.rod(Vector3(.0,-.149,.0),Vector3(.0,-.132,.0),.212,GOLD,B.METAL,22)
			for j in 2:
				var base:=-.13+j*.121
				var radius:=.185-.068*j
				b.rod(Vector3(.0,base,.0),Vector3(.0,base+.116,.0),radius,CREAM,B.SOLID,22)
				b.rod(Vector3(.0,base+.042,.0),Vector3(.0,base+.067,.0),radius+.003,PINK,B.SOLID,22)
				for i in 13:
					var a:=TAU*i/13.
					var berry:=Vector3(cos(a)*(radius-.017),base+.12,sin(a)*(radius-.017))
					b.oval(berry,Vector3(.019,.023,.017),TART if i%2 else BERRY,B.SOLID,7)
			for s:float in [-1.,1.]:
				b.rod(Vector3(.038*s,.081,.0),Vector3(.038*s,.19,.0),.008,BLUE,B.SOLID,7)
				b.oval(Vector3(.038*s,.202,.0),Vector3(.012,.021,.011),GOLD,B.BULB,7)
		"speakers":
			for s:float in [-1.,1.]:
				var p:=Vector3(.109*s,.0,.0)
				b.box(p,Vector3(.194,.337,.181),B.TIMBER,WINE)
				b.box(p+Vector3(.0,.0,.094),Vector3(.171,.304,.019),B.METAL,INK)
				for j in 2:
					var h:=p+Vector3(.0,-.055+.144*j,.104)
					var r:=.068 if j==0 else .038
					b.rod(h,h+Vector3.BACK*.017,r,BLUE,B.METAL,17,r*.83)
					b.rod(h+Vector3.BACK*.018,h+Vector3.BACK*.026,r*.45,GOLD,B.BULB,12)
				b.box(p+Vector3(.0,.132,.108),Vector3(.109,.009,.008),B.BULB,MINT)
		"lights":
			_string(b,Vector3(-.23,.197,.0),Vector3(.23,.197,.0),.17,7,.317)
			_string(b,Vector3(-.23,.023,.0),Vector3(.23,.023,.0),.131,6,.342)
		"streamers":
			b.rod(Vector3(.0,-.171,.0),Vector3(.0,.066,.0),.049,TART,B.TIMBER,13,.108)
			for j in 3:
				b.rod(Vector3(.0,-.133+.07*j,.0),Vector3(.0,-.113+.07*j,.0),.067+.018*j,GOLD,B.TIMBER,13,.069+.018*j)
			for j in 16:
				var c:=Vector3(.148*sin(j*2.81),.06+.104*absf(cos(.13+j*1.33)),.084*cos(.19+j*.89))
				b.beam(c,c+Vector3(.047*sin(j*.96),.042,.037*cos(j)),.022,LAMPS[j%6],.011,B.CLOTH)


static func _string(b:B, a:Vector3, end:Vector3, drop:float, n:int, factor:=1.) -> void:
	var prev:=a
	for j in range(1,n+1):
		var t:=float(j)/n
		var corner:=a.lerp(end,t)-Vector3.UP*(4.*drop*t*(1.-t))
		b.rod(prev,corner,.009*factor,INK,B.METAL,6)
		prev=corner
		if j==n:
			continue
		var shade:=LAMPS[j%6] as Color
		if j%2==0:
			b.rod(corner,corner-Vector3.UP*.074*factor,.017*factor,INK,B.METAL,6)
			b.oval(corner-Vector3.UP*.094*factor,Vector3(.057,.068,.057)*factor,shade,B.BULB,9)
		else:
			var edge:=corner-Vector3.UP*.176*factor
			b.rod(corner,edge,.091*factor,shade,B.CLOTH,4,.011*factor)


static func accessory(run, actor: Node3D) -> void:
	if not Supplies.owned(run,"shawl") or not is_instance_valid(actor) or actor.has_meta("party_scarf"):
		return
	var head:=actor.get("_head") as Node3D
	if not is_instance_valid(head):
		return
	var scarf:=Node3D.new()
	scarf.name="PartyScarf"
	head.get_parent_node_3d().add_child(scarf)
	scarf.position=head.position-Vector3.UP*.112
	scarf.rotation.y=PI
	scarf.scale=Vector3(.96,.87,1.04)
	var mesh:=B.new()
	draw(mesh,"shawl")
	mesh.finish(scarf,Finish.frontage())
	actor.set_meta("party_scarf",true)


func set_table(serial) -> void:
	clear()
	var orders:Dictionary=serial.rules.data.get("orders",{})
	if orders.is_empty():
		return
	var regions=serial.world.regions
	var table:Vector3=regions.banquet_point("table")
	if not table.is_finite() or table.is_equal_approx(Vector3.ZERO):
		return
	pier=Node3D.new()
	pier.name="PartyOrders"
	regions.add_child(pier)
	pier.global_position=table+Vector3(.0,.0,1.13)
	for id:String in ["dessert","snacks","speakers"]:
		if not orders.has(id):
			continue
		var present:=Node3D.new()
		pier.add_child(present)
		present.name=id
		present.rotation.y=PI
		match id:
			"dessert":
				present.position=Vector3(.0,1.058,.0)
				present.scale=Vector3.ONE*1.259
			"snacks":
				present.position=Vector3(-.939,.997,.0)
				present.scale=Vector3.ONE*1.137
			"speakers":
				present.position=Vector3(1.029,1.055,.033)
				present.scale=Vector3.ONE*1.12
		var item:=B.new()
		draw(item,id)
		item.finish(present,Finish.frontage())
	if orders.has("lights"):
		var wire:=B.new()
		for s:float in [-1.,1.]:
			var pos:=Vector3(s*1.817,.0,1.377)
			wire.rod(pos,pos+Vector3.UP*3.04,.033,INK,B.METAL,8)
			wire.oval(pos+Vector3.UP*3.041,Vector3.ONE*.067,GOLD,B.BULB,8)
		_string(wire,Vector3(-1.817,2.981,1.377),Vector3(1.817,2.981,1.377),.363,17,1.32)
		wire.finish(pier,Finish.frontage())
	var boat:=regions.get_node_or_null("SouthernQuay/Avans") as Node3D
	if not boat or (not orders.has("streamers") and not orders.has("lights")):
		return
	rail=Node3D.new()
	boat.add_child(rail)
	rail.name="SailingDay"
	var line:=B.new()
	for s:float in [-1.,1.]:
		if orders.has("lights"):
			_string(line,Vector3(1.425*s,1.307,1.338),Vector3(1.425*s,1.395,-3.83),.51,19,1.321)
			line.rod(Vector3(1.425*s,.47,1.338),Vector3(1.425*s,1.325,1.338),.028,INK,B.METAL,8)
			line.rod(Vector3(1.425*s,.47,-3.83),Vector3(1.425*s,1.416,-3.83),.028,INK,B.METAL,8)
		if orders.has("streamers"):
			for j in 3:
				var knot:=Vector3(1.06*s,.956,-3.498)
				var balloon:=knot+Vector3((j-1)*.287,1.476+.186*j,.273*cos(4.*j))
				line.rod(knot,balloon,.007,CREAM,B.CLOTH,5)
				line.oval(balloon,Vector3(.159,.223,.159),LAMPS[(j+(3 if s>0. else 0))%6],B.CLOTH,11)
	line.finish(rail,Finish.frontage())


func clear() -> void:
	for n in [pier,rail]:
		if is_instance_valid(n):
			n.hide()
			n.queue_free()
	pier=null
	rail=null
