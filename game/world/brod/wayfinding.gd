extends RefCounted

## Letters always face the reader. Arrows are geometry, including on the back
## of a panel, so routing does not depend on a font's symbol coverage.
const Kit := preload("res://world/brod/urban_mesh.gd")
const FRAME := Color("#23404a")
const PAPER := Color("#fff2d4")
const GOLD := Color("#ffbb50")
const RED := Color("#b03c2b")
const GREEN := Color("#10685d")
const BLUE := Color("#205e94")
const WARM := Color("#a35128")


class SignPanel extends Node3D:
	# Check the actual board, including its two ends. The pole still collides
	# when close. Never drop the name while leaving its arrow in mid-air.
	var half_width := 1.54
	var cap := 3.5
	var facing := 0

	func _init(parent: Node3D,at: Vector3,yaw: float,w: float,top: float) -> void:
		name = "Wayfinding"
		transform = Transform3D(Basis(Vector3.UP,yaw),at)
		half_width = w
		cap = top
		parent.add_child(self)
		set_process(DisplayServer.get_name()!="headless")

	func _process(_delta: float) -> void:
		var lens := get_viewport().get_camera_3d()
		if not lens:
			return
		var point := to_local(lens.global_position)
		var dx := maxf(.0,absf(point.x)-half_width)
		var dy := point.y-clampf(point.y,2.05,cap)
		var distance_sq := dx*dx+dy*dy+point.z*point.z
		var hide_radius := 1.55 if visible else 1.68
		if distance_sq < hide_radius*hide_radius:
			if visible:
				hide()
			return
		if not visible:
			show()
		var side := 1 if point.z >= .0 else -1
		if facing != side:
			facing = side
			for node in get_children():
				if node is Label3D:
					node.visible = node.position.z*side > .0


static func sadovaya(b: Kit,parent: Node3D,paint: Material) -> void:
	_guide(b,parent,paint,Vector3(3.918,0.,208.292),-PI*.5,[
		["ПОДСТАНЦИЯ",-1,RED],["РЫНОК",-1,GREEN],["ЯРМАРКА",1,WARM]])
	_guide(b,parent,paint,Vector3(3.918,0.,199.4),.0,[
		["САМОКАТЫ",1,GREEN],["АВТОБУС",0,BLUE,"САДОВАЯ, 12"]])
	_guide(b,parent,paint,Vector3(3.918,0.,148.84),.0,[
		["ПОДСТАНЦИЯ",-1,RED],["ЛОМБАРД",-1,WARM],["ЭЛЕКТРИЧКА",0,BLUE,"САДОВАЯ, 12"]])
	_guide(b,parent,paint,Vector3(3.918,0.,120.944),PI,[
		["ЭЛЕКТРИЧКА",-1,BLUE],["ПОДСТАНЦИЯ",0,RED,"ПОЛНОЧЬ"]])
	_guide(b,parent,paint,Vector3(3.918,0.,86.813),.0,[
		["ПОЛНОЧЬ",-1,GREEN],["РЫНОК",0,WARM,"ПОДСТАНЦИЯ"]])
	_guide(b,parent,paint,Vector3(3.918,0.,64.477),.0,[
		["ТАКСИ",1,BLUE],["ПРОДУКТЫ",-1,GREEN],["АВТОСТАНЦИЯ",0,BLUE,"ПЛАТФОРМА"]])
	_guide(b,parent,paint,Vector3(3.26,0.,19.98),.0,[
		["К РЕКЕ",0,GREEN,"АВТОСТАНЦИЯ"]])
	_guide(b,parent,paint,Vector3(18.817,0.,127.32),-PI*.5,[
		["ЭЛЕКТРИЧКА",0,BLUE,"САДОВАЯ"],["ТОРГОВЫЙ ЦЕНТР",2,GREEN,"ДОМ БЫТА"]])
	_guide(b,parent,paint,Vector3(17.842,0.,99.192),.0,[
		["УЧАСТОК",1,RED],["РЫНОК",0,GREEN,"ПЛАТФОРМА"]])
	_guide(b,parent,paint,Vector3(17.953,0.,89.38),PI,[
		["УЧАСТОК",-1,RED],["ПЛАТФОРМА",0,BLUE,"РЫНОК"]])
	_guide(b,parent,paint,Vector3(17.927,0.,218.9),PI,[
		["ЯРМАРКА",0,WARM,"АВТОБУС"],["ПАСТБИЩЕ",0,GREEN,"ЦЕНТР"]])
	bus(b,parent,paint,Vector3(3.376,0.,37.457),"АВТОСТАНЦИЯ",.0)
	bus(b,parent,paint,Vector3(18.403,0.,165.913),"САДОВАЯ",-.581)
	bus(b,parent,paint,Vector3(15.076,.0,56.898),"РЫНОК",.0)
	bus(b,parent,paint,Vector3(36.721,-.11,128.513),"ПЛАТФОРМА",-PI*.5,true)
	b.frame(Vector3.ZERO)


static func _guide(support: Kit,host: Node3D,paint: Material,at: Vector3,yaw: float,rows: Array) -> void:
	support.frame(at,yaw)
	var cap := 2.206+rows.size()*.416
	var parent := SignPanel.new(host,at,yaw,1.54,cap)
	var b := Kit.new()
	support.rod(Vector3.ZERO,Vector3.UP*cap,.052,FRAME,Kit.METAL)
	support.rod(Vector3.ZERO,Vector3.UP*.321,.104,FRAME,Kit.METAL,8,.072)
	support.rod(Vector3.UP*.316,Vector3.UP*.391,.076,GOLD)
	support.collider(Vector3.UP*1.08,Vector3(.112,2.161,.112))
	support.collider(Vector3.UP*((2.16+cap)*.5),Vector3(3.08,cap-2.16,.21))
	for i in rows.size():
		var data: Array = rows[i]
		var y := cap-.273-i*.416
		var x := -.041*signi(int(data[1]))
		b.box(Vector3(x,y,.0),Vector3(3.019,.398,.116),Kit.METAL,FRAME)
		b.box(Vector3(x,y,.0),Vector3(2.965,.354,.13),Kit.METAL,PAPER)
		b.box(Vector3(x,y,.0),Vector3(2.913,.301,.141),Kit.METAL,data[2])
		var side: int = data[1]
		var right := 1 if side>0 else -1
		for face: int in [-1,1]:
			var rear:=face<0 and absi(side)!=1
			if rear and data.size()<4:
				b.box(Vector3(x,y,-.081),Vector3(2.92,.319,.021),Kit.METAL,FRAME)
				continue
			var text := str(data[3] if rear else data[0])
			var h := minf(.181,2.276/maxf(1.,.935*text.length()))
			var place := Vector3(x-right*.138,y+.008,face*.084)
			var label := b.sign_text(parent,place,text,h,PAPER,.0 if face>0 else PI)
			label.visibility_range_end=41.
			var center := Vector3(x+1.266*right,y,.081*face)
			var direction := Vector3.UP if side==0 or rear else Vector3.RIGHT*signi(side)
			if abs(side)==2 and not rear:
				direction = (direction+Vector3.UP).normalized()
			var n := direction.cross(Vector3.BACK)
			b.beam(center-direction*.096,center+direction*.093,.032,PAPER)
			for wing: int in [-1,1]:
				b.beam(center+direction*.117,center+n*.082*wing,.031,PAPER)
	b.box(Vector3(.0,cap-.046,.0),Vector3(3.08,.091,.217),Kit.METAL,FRAME)
	b.box(Vector3(.0,cap-.099,.088),Vector3(2.849,.026,.044),Kit.BULB,GOLD)
	b.finish(parent,paint)


static func bus(support: Kit,host: Node3D,paint: Material,at: Vector3,title: String,yaw: float,rail := false) -> void:
	support.frame(at,yaw)
	var parent := SignPanel.new(host,at,yaw,1.12,3.59)
	var b := Kit.new()
	var bg := RED if rail else BLUE
	support.rod(Vector3.ZERO,Vector3.UP*3.445,.054,FRAME,Kit.METAL)
	support.rod(Vector3.ZERO,Vector3.UP*.31,.107,FRAME,Kit.METAL,8,.076)
	support.rod(Vector3.UP*.324,Vector3.UP*.386,.084,GOLD)
	support.collider(Vector3.UP*1.092,Vector3(.117,2.184,.117))
	support.collider(Vector3.UP*2.183,Vector3(2.238,.372,.176))
	support.collider(Vector3.UP*2.965,Vector3(1.167,1.161,.24))
	b.box(Vector3(0.,2.965,.0),Vector3(1.133,1.115,.152),Kit.METAL,bg)
	b.box(Vector3(0.,2.966,.0),Vector3(.976,.977,.162),Kit.SOLID,PAPER)
	b.box(Vector3(0.,2.183,.0),Vector3(2.238,.372,.159),Kit.METAL,bg)
	b.box(Vector3(0.,3.553,.0),Vector3(1.21,.074,.231),Kit.METAL,FRAME)
	for side: int in [-1,1]:
		b.sign_text(parent,Vector3(0.,2.197,.094*side),title,.161,PAPER,.0 if side>0 else PI)
		var z := .108*side
		b.box(Vector3(.0,2.985,z),Vector3(.691,.561,.048),Kit.METAL,FRAME)
		b.box(Vector3(.0,3.057,z+.033*side),Vector3(.531,.217,.035),Kit.SOLID,PAPER)
		b.box(Vector3(.0,3.209,z+.033*side),Vector3(.233,.04,.032),Kit.BULB,GOLD)
		for x: float in [-.217,.217]:
			b.box(Vector3(x,2.693,z),Vector3(.098,.172,.041),Kit.METAL,FRAME)
			b.box(Vector3(x,2.807,z+.031*side),Vector3(.098,.077,.04),Kit.BULB,PAPER)
			if rail:
				b.beam(Vector3(x,2.716,z),Vector3(x*1.47,2.562,z),.049,FRAME)
		if rail:
			b.beam(Vector3(-.31,3.324,z),Vector3(.31,3.324,z),.045,FRAME)
			b.beam(Vector3(.0,3.262,z),Vector3(.0,3.324,z),.051,FRAME)
	b.finish(parent,paint)
	support.frame(Vector3.ZERO)
