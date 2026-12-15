extends RefCounted

const Plan := preload("res://world/north/survey.gd")
const Kit := preload("res://world/north/batch.gd")
const BX := Plan.BRIDGE_X
const SIDE := Plan.HALF_SPAN
const STRAIGHT := [
	# x, z, x end, z end. Leave the full railway curve free on the east side.
	[-163.,-109.,23.,-100.,0], [-162.,-135.,1.75,-129.,1],
	[-148.,-129.,-144.,-109.,2], [-115.,-129.,-110.,-109.,2],
	[-74.,-129.,-70.,-109.,2], [-48.,-129.,-42.,-109.,2],
	[-12.,-129.,-8.,-109.,2], [-48.,-163.,-42.,-135.,2],
	[-115.,-161.,-110.,-135.,2], [-12.,-162.,-8.,-135.,2],
	[-116.,-100.,-74.,-89.,4],
	[53.,-109.,145.,-100.,0], [53.,-135.,145.,-129.,1],
	[74.,-129.,78.,-109.,2], [105.,-129.,110.,-109.,2], [133.,-129.,137.,-109.,2],
	[105.,-162.,110.,-135.,2],
	[-33.,-84.,22.,-78.,1], [-14.,-100.,-9.,-84.,2],
	[55.,-78.,143.,-72.,1], [74.,-100.,78.,-78.,2], [133.,-100.,137.,-78.,2],
	[-161.,-94.,-121.,-89.,1], [-142.,-100.,-138.,-94.,2],
	[-129.,-89.,-125.,-65.5,2], [-57.,-100.,-53.,-65.5,2],
	[-130.,-65.5,-51.,-59.,1], [-94.5,-129.,-90.5,-109.,2],
	[-97.,-59.,-93.,-44.,2],
	[-53.,-89.,-48.,-85.,1],
]

var ground
var host:Node3D
var paths:Array[Dictionary]
var paving:ShaderMaterial
var finish:ShaderMaterial
var halo:ShaderMaterial


func build(parent:Node3D,regions,records:Array[Dictionary],paint:ShaderMaterial,
		surface:ShaderMaterial,lights:ShaderMaterial) -> void:
	ground = regions
	host = parent
	paths = records
	paving = surface
	finish = paint
	halo = lights
	var b := Kit.new()
	for spec:Array in STRAIGHT:
		_strip(b,spec)
	_approach(b)
	_bridge(b)
	_viaduct(b)
	b.publish(host,"SunsetPaving",paving,415.,false)
	_structure()


func _point(x:float,z:float) -> Vector3:
	return Vector3(x,Plan.walk_height(ground,x,z),z)


func _line(a:Vector2,b:Vector2,width:float) -> void:
	paths.append({"kind":"pavement","start":a,"end":b,"width":width})


func _strip(b:Kit,spec:Array) -> void:
	var start := Vector2(spec[0],spec[1])
	var end := Vector2(spec[2],spec[3])
	var size := end-start
	var mid := (end+start)*.5
	var kind:int = spec[4]
	if kind!=2:
		_line(Vector2(start.x,mid.y),Vector2(end.x,mid.y),size.y)
	else:
		_line(Vector2(mid.x,start.y),Vector2(mid.x,end.y),size.x)
	# Clip the bank's actual triangles to the street boundary. An unrelated
	# paving grid used to cut through the convex crests of narrow alleys.
	var bank := Plan.River._bank_grid(true)
	var rows:Array[PackedVector3Array] = bank.rows
	var columns:int = bank.columns
	var width:float = bank.width
	var x0 := maxi(0,floori((start.x+width)*columns/(2.*width))-1)
	var x1 := mini(columns,ceili((end.x+width)*columns/(2.*width))+1)
	var area := Rect2(start,size)
	var terrace := kind==4 or start.x in [-129.,-57.,-53.] or start.y in [-65.5,-59.]
	for j in rows.size()-1:
		var row := rows[j]
		var below := rows[j+1]
		for i in range(x0,x1):
			if maxf(row[i].z,row[i+1].z)<=start.y or minf(below[i].z,below[i+1].z)>=end.y:
				continue
			_face(b,row[i],below[i],row[i+1],area,kind,terrace)
			_face(b,below[i],below[i+1],row[i+1],area,kind,terrace)


func _face(b:Kit,a:Vector3,c:Vector3,d:Vector3,area:Rect2,kind:int,terrace:bool) -> void:
	var poly := PackedVector3Array([a,c,d])
	poly = _clip(poly,0,area.position.x,1.)
	poly = _clip(poly,0,area.end.x,-1.)
	poly = _clip(poly,2,area.position.y,1.)
	poly = _clip(poly,2,area.end.y,-1.)
	if poly.size()<3:
		return
	if terrace:
		# The two raised promenades also follow a designed grade, so split
		# long faces before fitting the raised surface. Subdivisions always
		# use common cut lines on both sides of a triangle edge.
		_split(b,poly,area,kind,0)
	else:
		_pave(b,poly,area,kind,false)


func _clip(poly:PackedVector3Array,axis:int,limit:float,sign_side:float) -> PackedVector3Array:
	var result := PackedVector3Array()
	if poly.size()<3:
		return result
	var prev := poly[-1]
	var back := (prev[axis]-limit)*sign_side
	for p in poly:
		var side := (p[axis]-limit)*sign_side
		if side*back<.0:
			var edge := prev.lerp(p,back/(back-side))
			edge[axis] = limit
			result.append(edge)
		if side>=.0:
			result.append(p)
		prev = p
		back = side
	return result


func _split(b:Kit,poly:PackedVector3Array,area:Rect2,kind:int,axis:int) -> void:
	var lo := INF
	var hi := -INF
	for p in poly:
		lo = minf(lo,p[axis])
		hi = maxf(hi,p[axis])
	var cut := 1.5*(floorf((lo+.001)/1.5)+1.)
	while cut<hi-.001:
		var section := _clip(poly,axis,cut,-1.)
		if section.size()>=3:
			if axis==0:
				_split(b,section,area,kind,2)
			else:
				_pave(b,section,area,kind,true)
		poly = _clip(poly,axis,cut,1.)
		cut += 1.5
	if poly.size()>=3:
		if axis==0:
			_split(b,poly,area,kind,2)
		else:
			_pave(b,poly,area,kind,true)


func _pave(b:Kit,poly:PackedVector3Array,area:Rect2,kind:int,terrace:bool) -> void:
	var first := b.vertices.size()
	for i in poly.size():
		var p := poly[i]
		p.y = Plan.walk_height(ground,p.x,p.z) if terrace else p.y+Plan.DECK_LIFT
		poly[i] = p
	var normal := (poly[1]-poly[0]).cross(poly[-1]-poly[0]).normalized()
	if normal.y<.0:
		normal = -normal
	b.ground(poly,kind,Color.WHITE,true,Vector2.ZERO,Vector2.ONE)
	for i in poly.size():
		var p := poly[i]
		var lane := (p.x-area.position.x)/area.size.x if kind==2 else (p.z-area.position.y)/area.size.y
		b.uv2[first+i] = Vector2(kind,2.*lane-1.)
		b.normals[first+i] = normal
		var q := poly[i-1]
		var side := Vector3.ZERO
		if q.x==p.x:
			if p.x==area.position.x:
				side = Vector3.LEFT
			elif p.x==area.end.x:
				side = Vector3.RIGHT
		if q.z==p.z:
			if p.z==area.position.y:
				side = Vector3.FORWARD
			elif p.z==area.end.y:
				side = Vector3.BACK
		if side!=Vector3.ZERO:
			_skirt(b,q,p,side,6. if terrace else .32)


func _patch(b:Kit,a:Vector3,c:Vector3,d:Vector3,e:Vector3,kind:int,l:float,r:float) -> void:
	var norm := (d-a).cross(e-c)
	if norm.y<0.:
		norm = -norm
	b.quad(a,c,d,e,norm,kind,Vector2.ONE,Color.WHITE,l,true)
	b.uv2[-3] = Vector2(kind,r)
	b.uv2[-2] = Vector2(kind,r)


func _skirt(b:Kit,a:Vector3,c:Vector3,n:Vector3,depth:=.32) -> void:
	var drop := Vector3.DOWN*depth
	b.quad(a,c,c+drop,a+drop,n,5,Vector2(1.,depth),Color.WHITE,depth)


func _approach(b:Kit) -> void:
	var prev := PackedVector3Array()
	for j in 53:
		var z := Plan.TOE+j
		var mid := BX-3.*smoothstep(20.,38.,z)
		var row := PackedVector3Array()
		for i in 6:
			var x := mid+SIDE*(i*.4-1.)
			row.append(_point(x,z))
			if i>0 and j>0:
				_patch(b,prev[i-1],prev[i],row[i],row[i-1],3,(i-1)*.4-1.,i*.4-1.)
		if j>0:
			_skirt(b,prev[0],row[0],Vector3.LEFT)
			_skirt(b,prev[-1],row[-1],Vector3.RIGHT)
		prev = row
	_line(Vector2(BX,Plan.TOE),Vector2(BX,20.),SIDE*2.)
	_line(Vector2(BX,20.),Vector2(-48.,38.),SIDE*2.)


func _bridge(b:Kit) -> void:
	var prev := PackedVector3Array()
	for z:float in [-100.,-97.,-94.,-91.,-88.,-85.,-82.,-80.,-78.,-74.,-66.,-58.,-50.,-42.,-34.,-26.,-20.,-17.,-14.]:
		var row := PackedVector3Array()
		for i in 6:
			var x := BX+SIDE*(i*.4-1.)
			row.append(_point(x,z))
			if i>0 and not prev.is_empty():
				_patch(b,prev[i-1],prev[i],row[i],row[i-1],3,(i-1)*.4-1.,i*.4-1.)
		prev = row
	_line(Vector2(BX,Plan.TOP),Vector2(BX,Plan.TOE),SIDE*2.)


func _structure() -> void:
	var b := Kit.new()
	var close := Kit.new()
	for hand:int in [-1,1]:
		var x := BX+hand*(SIDE-.10)
		var outer := Vector3.RIGHT*hand
		var prev:Vector3
		for j in 41:
			var z := -98.+j*2.
			var at := _point(x,z)
			var other := _point(2.*BX-x,z)
			var high := j%8==0 and j>0 and j<40
			var foot := at+Vector3.DOWN*.45
			var tip := at+Vector3.UP*1.085
			b.beam(foot,tip,.101,Kit.INK)
			close.box(tip,Vector3(.179,.165,.179),Kit.METAL,Kit.BRASS)
			if j:
				var last := prev+Vector3.UP*1.045
				b.beam(last,tip-Vector3.UP*.04,.11,Kit.LAGOON)
				b.beam(prev-Vector3.UP*.286,at-Vector3.UP*.286,.35,Kit.LAGOON,.54)
				b.quad(prev,at,foot,prev+Vector3.DOWN*.45,outer,Kit.METAL,Vector2.ONE,Kit.INK)
				if hand>0:
					var left := _point(2.*BX-x,z-2.)
					var drop := Vector3.DOWN*.342
					b.quad(prev+drop,at+drop,other+drop,left+drop,Vector3.DOWN,Kit.PLASTER,Vector2.ONE,Kit.BONE)
				close.beam(prev+Vector3.UP*.221,at+Vector3.UP*.221,.058,Kit.INK)
				close.beam(prev+Vector3.UP*.271,at+Vector3.UP*.933,.046,Kit.INK)
				close.beam(prev+Vector3.UP*.933,at+Vector3.UP*.271,.046,Kit.INK)
				b.barrier(prev,at,1.09,.17)
			if high:
				_lamp(b,at,hand)
			prev = at
		_arch(b,x,-60.,-28.,7.2)
		_arch(b,x,-80.,-60.,4.35)
	for z:float in [-80.,-70.,-60.,-28.,-22.]:
		var top := _point(BX,z)
		b.box(top+Vector3.DOWN*.679,Vector3(5.474,.656,1.071),Kit.PLASTER,Kit.BONE)
		b.box(top+Vector3.DOWN*.993,Vector3(5.165,.145,.911),Kit.METAL,Kit.BRASS)
		for hand:int in [-1,1]:
			var x := BX+1.76*hand
			var foot := Vector3(x,Plan.pier_bottom(ground,x,z),z)
			var cap := top+Vector3(1.76*hand,-.971,0.)
			if foot.y>=cap.y:
				continue
			b.box((foot+cap)*.5,Vector3(.67,cap.y-foot.y,.74),Kit.PLASTER,Kit.BONE,2.,true)
			b.box(foot+Vector3.UP*.554,Vector3(.939,1.11,1.17),Kit.BRICK,Kit.CREAM,2.,true)
			b.beam(cap-Vector3.UP*.956,cap+Vector3.RIGHT*.704*hand,.433,Kit.LAGOON)
	Kit.haloes(host,b.bulbs,1.54,halo)
	b.publish(host,"SunnyBridge",finish,415.)
	close.publish(host,"WroughtIron",finish,72.,false)


func _lamp(b:Kit,at:Vector3,hand:int) -> void:
	var upper := at+Vector3.UP*3.562
	b.rod(at+Vector3.UP*1.03,upper,.068,Kit.INK,Kit.METAL,6,.048)
	var hook := upper-Vector3.RIGHT*.732*hand
	b.beam(upper+Vector3.DOWN*.341,hook,.052,Kit.INK)
	b.beam(upper,hook,.081,Kit.INK)
	b.rod(hook+Vector3.DOWN*.191,hook,.238,Kit.LAGOON,Kit.METAL,6,.07)
	b.oval(hook+Vector3.DOWN*.24,Vector3(.186,.20,.186),Kit.BRASS,Kit.BULB)


func _arch(b:Kit,x:float,from:float,to:float,rise:float) -> void:
	var n := roundi((to-from)/2.)
	var prev := _point(x,from)
	for j in range(1,n+1):
		var t := float(j)/n
		var base := _point(x,lerpf(from,to,t))
		var apex := base+Vector3.UP*(4.*t*(1.-t)*rise)
		b.beam(prev,apex,.301,Kit.SCARLET,.263)
		b.beam(prev+Vector3.UP*.128,apex+Vector3.UP*.128,.322,Kit.BRASS,.079)
		if j<n:
			b.beam(base+Vector3.UP*.94,apex,.058,Kit.INK)
		prev = apex



func _viaduct(deck:Kit) -> void:
	var b := Kit.new()
	var trim := Kit.new()
	var prev := PackedVector3Array()
	var blue := Color("#26517c")
	var base := Plan.CROSSING
	_line(Vector2(base.position.x,-132.),Vector2(base.end.x,-132.),base.size.y)
	# Single unobstructed span between the two blue frames. The approaches
	# use the same surveyed triangles as the connecting east and west lanes.
	for x:float in [1.75,3.,5.,7.,9.,11.,13.,15.,17.,19.3,21.6,23.9,26.2,
			28.5,30.8,33.1,35.4,37.7,40.,42.,44.,46.,48.,50.,52.,53.]:
		var row := PackedVector3Array()
		for j in 7:
			var p := _point(x,base.position.y+base.size.y*j/6.)
			row.append(p)
			if j>0 and not prev.is_empty():
				_patch(deck,prev[j-1],prev[j],p,row[j-1],3,(j-1)/3.-1.,j/3.-1.)
		if not prev.is_empty():
			var drop := Vector3.DOWN*.335
			b.quad(prev[0]+drop,row[0]+drop,row[-1]+drop,prev[-1]+drop,Vector3.DOWN,
				Kit.PLASTER,Vector2.ONE,Kit.BONE)
			for side:int in [-1,1]:
				var idx := 0 if side<0 else -1
				var a := prev[idx]
				var c := row[idx]
				var up := Vector3.UP
				b.beam(a-up*.22,c-up*.22,.47,blue,.39)
				b.beam(a-up*.411,c-up*.411,.269,Kit.BRASS,.474)
				b.beam(a+up*1.04,c+up*1.04,.116,Kit.BRASS)
				b.beam(c-up*.412,c+up*1.084,.114,blue)
				b.barrier(a,c,1.065,.164)
				trim.beam(a+up*.218,c+up*.218,.067,blue)
				for k in 3:
					var picket := a.lerp(c,(k+1)*.25)
					trim.beam(picket+up*.212,picket+up*1.01,.049,blue)
		prev = row
	for x:float in [7.,14.,43.,49.]:
		var top := _point(x,-132.)-Vector3.UP*.736
		var rear := _point(x,-134.48)-Vector3.UP*.736
		var front := _point(x,-129.52)-Vector3.UP*.736
		b.beam(rear,front,.786,Kit.BONE,.521,Kit.PLASTER)
		for side:int in [-1,1]:
			var z := -132.+side*1.787
			var foot := Vector3(x,Plan.earth(ground,x,z)-.26,z)
			var cap := _point(x,z)-Vector3.UP*.738
			b.box((foot+cap)*.5,Vector3(.751,cap.y-foot.y,.751),Kit.PLASTER,Kit.BONE,2.,true)
			b.box(foot+Vector3.UP*.492,Vector3(.998,1.037,.988),Kit.BRICK,Kit.CREAM)
			b.beam(cap-Vector3.UP*1.74,top,.36,blue)
			b.box(cap-Vector3.UP*.791,Vector3(.796,.159,.797),Kit.METAL,blue)
	for i in 6:
		_arcade(b,Vector3(17.+i*4.6,Plan.CROWN,-132.),blue)
	for side:int in [-1,1]:
		b.box(Vector3(28.5,Plan.CROWN+2.694,-132.+2.365*side),Vector3(23.2,.082,.168),Kit.METAL,blue)
		b.box(Vector3(28.5,Plan.CROWN+2.742,-132.+2.365*side),Vector3(23.2,.046,.186),Kit.METAL,Kit.BRASS)
	Kit.haloes(host,b.bulbs,1.65,halo)
	b.publish(host,"EastFootbridge",finish,339.)
	trim.publish(host,"EastFootbridgeIron",finish,88.,false)


func _arcade(b:Kit,at:Vector3,blue:Color) -> void:
	var peak := at+Vector3.UP*4.358
	for s:int in [-1,1]:
		var q := at+Vector3.BACK*2.365*s
		b.rod(q,q+Vector3.UP*2.643,.108,blue,Kit.METAL,6,.085)
		b.rod(q+Vector3.UP*2.461,q+Vector3.UP*2.724,.099,Kit.BRASS,Kit.METAL,8,.168)
		var prev := q+Vector3.UP*2.687
		for j in range(1,7):
			var theta := PI*.5*j/6.
			var end := at+Vector3(.0,2.687+1.671*sin(theta),2.365*cos(theta)*s)
			var along := prev.direction_to(end)*.019
			b.beam(prev-along,end+along,.139,blue)
			prev = end
		b.beam(q+Vector3.UP*2.339,peak-Vector3.UP*.251,.054,Kit.BRASS)
	b.beam(peak,peak-Vector3.UP*.461,.068,Kit.INK)
	b.rod(peak-Vector3.UP*.531,peak-Vector3.UP*.357,.267,blue,Kit.METAL,8,.056)
	b.oval(peak-Vector3.UP*.61,Vector3(.171,.221,.171),Kit.BRASS,Kit.BULB,8)
