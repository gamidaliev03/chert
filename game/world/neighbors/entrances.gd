extends Node3D

## Secondary entrances are real parts of the street. Two return walls on
## Sadovaya meet another building. The steepest cabins need a porch above
## the rock; fit its height to the actual terrain seed.
const Kit := preload("res://world/towns/batch.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Plan := preload("res://world/north/survey.gd")
const GREEN := Color("#165358")
const CREAM := Color("#f7deac")
const CLAY := Color("#ab4a2e")
const OAK := Color("#9e5737")
const GOLD := Color("#fbb547")
const INK := Color("#2a3443")

var _coat: ShaderMaterial


func build(land, book) -> void:
	_coat = Finishes.frontage()
	_coat.set_shader_parameter("night",.26)
	_gate(book.MARKET)
	for id: String in ["garden_12","garden_16"]:
		var origin: Dictionary = book.houses[id]
		var norm: Vector3 = -origin.normal
		var pos: Vector3 = origin.at+norm*7.78
		_alt(book,origin,pos,norm,false)
	_promenade(land,book.houses["quay_0_10"])
	for id: String in land._homes:
		if id.begins_with("forest."):
			_cabin(land,book,book.houses[id])


func _show(b: Kit, label: String) -> void:
	b.flush_draw(self,_coat,label)
	if get_child_count():
		var draw := get_child(-1) as MeshInstance3D
		if is_instance_valid(draw):
			draw.visibility_range_end = 122.
	b.finish(self,_coat)


func _gate(pos: Vector3) -> void:
	var b := Kit.new()
	b.frame(pos+Vector3(.0,.0,-.57))
	var iron := Color("#30424c")
	for side: int in [-1,1]:
		b.rod(Vector3(.89*side,-.34,.0),Vector3(.89*side,2.14,.0),.051,iron,Kit.METAL)
		b.oval(Vector3(.89*side,2.14,.0),Vector3.ONE*.076,GOLD,Kit.METAL)
	b.box(Vector3(.0,1.68,.0),Vector3(1.99,.84,.097),Kit.METAL,GREEN)
	b.box(Vector3(.0,1.681,.062),Vector3(1.937,.79,.021),Kit.METAL,CREAM)
	b.box(Vector3(.0,1.679,.081),Vector3(1.875,.725,.026),Kit.METAL,GREEN)
	b.word(self,Vector3(.0,1.858,.117),"НА ХОЛМЫ",.227,1.69,CREAM,28.)
	b.word(self,Vector3(.0,1.507,.117),"ПЕШКОМ",.18,1.61,GOLD,24.)
	b.box(Vector3(.0,1.028,.0),Vector3(1.44,.302,.09),Kit.METAL,CLAY)
	for sign_: int in [-1,1]:
		b.beam(Vector3(-.618*sign_,1.03,.054),Vector3(.622*sign_,1.03,.054),.04,CREAM)
		b.beam(Vector3(.298*sign_,.947,.057),Vector3(.404*sign_,1.042,.057),.04,CREAM)
		b.beam(Vector3(.294*sign_,1.124,.057),Vector3(.404*sign_,1.024,.057),.04,CREAM)
	b.frame(pos+Vector3(.0,.0,-.57),PI)
	b.word(self,Vector3(.0,1.707,.089),"НА ХОЛМЫ",.217,1.79,CREAM,28.)
	_show(b,"HillSign")


func _alt(book, entry: Dictionary,pos: Vector3,norm: Vector3,wood: bool) -> void:
	var old: Vector3 = entry.at
	var side: Vector3 = entry.normal
	var front: Dictionary = book._door(entry.id,pos,norm,entry.floors,entry.address,entry.sector,
		entry.settlement,entry.home_id)
	if old.distance_to(pos)>.5 or side!=norm:
		book.houses[entry.id] = front
	var b := Kit.new()
	b.frame(pos-norm*.31,atan2(norm.x,norm.z))
	var tint := OAK if wood else GREEN
	var w := 1.46 if wood else 1.92
	var h := 2.02 if wood else 2.31
	b.box(Vector3(.0,h*.5-.17,.04),Vector3(w,h+.38,.14),Kit.TIMBER if wood else Kit.PLASTER,CREAM)
	b.box(Vector3(.0,h*.5,.128),Vector3(w-.16,h,.065),Kit.TIMBER,tint.darkened(.23))
	b.box(Vector3(.0,h*.5,.17),Vector3(w-.31,h-.102,.032),Kit.TIMBER,tint)
	for row: int in [0,1]:
		var p := Vector3(.0,h*(.28+row*.46),.199)
		b.box(p,Vector3(w-.48,h*.389,.035),Kit.TIMBER,tint.lightened(.18))
		b.box(p+Vector3.BACK*.013,Vector3(w-.555,h*.344,.047),Kit.TIMBER if not row else Kit.METAL,tint.darkened(.11) if not row else INK)
		if row:
			b.box(p+Vector3.BACK*.05,Vector3(.042,h*.367,.041),Kit.TIMBER,tint)
			b.box(p+Vector3.BACK*.05,Vector3(w-.47,.04,.041),Kit.TIMBER,tint)
	b.rod(Vector3(.5*w-.242,.81,.277),Vector3(.5*w-.242,1.08,.277),.029,GOLD,Kit.METAL)
	b.box(Vector3(.0,.014,.177),Vector3(w+.146,.12,.492),Kit.PLASTER,CREAM)
	b.open_box(Vector3(.0,h+.116,.223),Vector3(w+.28,.108,.575),Kit.METAL,CLAY)
	if not wood:
		b.box(Vector3(.0,h+.291,.167),Vector3(1.811,.33,.135),Kit.METAL,GREEN)
		b.word(self,Vector3(.0,h+.298,.241),"ПОДЪЕЗД",.186,1.594,CREAM,24.)
	_show(b,"CourtyardDoor")


func _promenade(land,entry: Dictionary) -> void:
	var b := Kit.new()
	var p: Vector3 = entry.at
	var high := Plan.earth(land,p.x+2.45,p.z+.37)
	var h := p.y+.075
	b.frame(Vector3(p.x,h,p.z+.51))
	b.box(Vector3(.0,-.096,.0),Vector3(2.52,.194,1.87),Kit.PLASTER,CREAM,1.,true)
	var a := Vector3(1.26,.0,.0)
	var end := Vector3(2.87,maxf(.0,high-h+.14),.0)
	_boards(b,a,end,1.87,false)
	for x: float in [-1.18,.0,1.23,2.84]:
		var y := end.y*clampf((x-a.x)/(end.x-a.x),.0,1.)
		var post := Vector3(x,y,.87)
		b.rod(post-Vector3.UP*2.85,post+Vector3.UP*.85,.05,INK,Kit.METAL)
	b.beam(Vector3(-1.19,.887,.87),Vector3(1.26,.887,.87),.072,INK)
	b.beam(a+Vector3(.0,.887,.87),end+Vector3(.0,.887,.87),.072,INK)
	_show(b,"QuayLanding")


func _cabin(land,book,entry: Dictionary) -> void:
	var door: Vector3 = entry.at
	var mid := door-Vector3.BACK*3.05
	mid.y = land.height_at(mid.x,mid.z)+.092
	if absf(door.y-mid.y)<.7 and _incline(land,door)<.94:
		return
	var cost := INF
	var best := Vector3.ZERO
	var normal := Vector3.ZERO
	for direction: Vector3 in [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]:
		for across: float in [.0,-.98,.98]:
			var offset := direction*(2.84 if direction.z else 2.69)
			var p := mid+offset+direction.cross(Vector3.UP)*across
			var uneven := _incline(land,p)
			var height: float = land.height_at(p.x,p.z)
			var score := absf(mid.y-height)+uneven*.51+absf(across)*.09
			if score>=cost or uneven>.95 or absf(height-mid.y)>.68:
				continue
			cost = score
			best = p
			best.y = height+.036
			normal = direction
	if is_finite(cost):
		_alt(book,entry,best,normal,true)
		return
	# Route around the downhill side and join the first walkable contour,
	# keeping the house door and roof clear. The gradient of every walking
	# strip is limited. On a level world seed no extra deck is needed.
	var side := 1. if land.height_at(mid.x+3.7,mid.z)<land.height_at(mid.x-3.7,mid.z) else -1.
	var end := Vector3(3.69*side,.0,-10.)
	for k in range(6,32):
		var probe := Vector3(3.69*side,.0,-float(k))
		var y: float = land.height_at(mid.x+probe.x,mid.z+probe.z)
		if _incline(land,mid+probe)<1. and absf(y-mid.y)<(k+2.)*.59:
			end = probe
			end.y = y+.062-mid.y
			break
	var b := Kit.new()
	b.frame(mid)
	b.box(Vector3(1.85*side,-.066,3.846),Vector3(5.62,.132,1.85),Kit.TIMBER,OAK,1.,true)
	var a := Vector3(3.69*side,.0,2.923)
	_boards(b,a,end,1.82,true)
	for x: float in [-.864,.67,2.16,3.41,4.5]:
		var post := Vector3(x*side,.0,4.702)
		b.rod(post+Vector3.DOWN*7.,post+Vector3.UP*.86,.059,OAK,Kit.TIMBER)
	for y: float in [.28,.88]:
		b.beam(Vector3(-.861*side,y,4.702),Vector3(4.544*side,y,4.702),.081,CREAM)
	_show(b,"ForestFootwalk")
	var porch := mid+Vector3.BACK*3.42
	book.houses[entry.id] = book._door(entry.id,porch,Vector3.BACK,1,entry.address,
		entry.sector,entry.settlement,entry.home_id)


static func _incline(land,p: Vector3) -> float:
	return Vector2(land.height_at(p.x+.5,p.z)-land.height_at(p.x-.5,p.z),
		land.height_at(p.x,p.z+.5)-land.height_at(p.x,p.z-.5)).length()


func _boards(b: Kit, start: Vector3, end: Vector3, w: float, rails: bool) -> void:
	var axis := (end-start).normalized()
	var yaw := atan2(axis.x,axis.z)
	var pitch := -asin(axis.y)
	var save := b.rotation
	b.rotation *= Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	var length := start.distance_to(end)
	var q := b.rotation.inverse()*save*start
	b.collider(q+Vector3(.0,-.065,length*.5),Vector3(w,.13,length))
	var n := maxi(3,ceili(length/.29))
	var pitch_z := length/n
	for i in n:
		b.box(q+Vector3(.0,-.065,(i+.5)*pitch_z),Vector3(w,.13,pitch_z-.009),
			Kit.TIMBER,OAK.lightened(.053*(i%3)))
	if rails:
		for s: int in [-1,1]:
			var p := q+Vector3.RIGHT*s*(w*.5-.052)
			for y: float in [.24,.859]:
				b.beam(p+Vector3.UP*y,p+Vector3.UP*y+Vector3.BACK*length,.072,CREAM)
			for i in range(0,n,5):
				b.rod(p+Vector3.BACK*(pitch_z*i)+Vector3.DOWN*.174,
					p+Vector3.BACK*(pitch_z*i)+Vector3.UP*.86,.054,OAK,Kit.TIMBER)
			b.collider(p+Vector3(.0,.34,length*.5),Vector3(.064,.69,length))
	b.rotation = save

