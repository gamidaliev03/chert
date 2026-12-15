extends RefCounted

## One continuous ribbon for the whole descent. s and x in the first UV map
## are the very same metre coordinates used by the wheels on the simulation.
const Road := preload("res://sim/market_road.gd")
const Strip := preload("res://world/brod/block_mesh.gd")
const TERRACE := 11.35
const WALK := .148
const SEA_LEVEL := -.44
const EDGE := .286
const KERB := .294

var road: Road
var b := Strip.new()


func build(parent:Node3D, route:Road, paint:Material) -> void:
	road = route
	var origin := road.center(-23.)
	var axis := road.frame(-23.)
	for j in range(-22,int(road.length)+41):
		var s := float(j)
		var next := road.center(s)
		var turn := road.frame(s)
		var norm := (axis.y+turn.y).normalized()
		# Side and centre lines share endpoints even on the two braking aprons.
		_join(origin-axis.x*road.span, origin+axis.x*road.span,
			next+turn.x*road.span,next-turn.x*road.span, norm,0,s,-road.span,road.span)
		var end := b.vertices.size()
		b.normals[end-4] = axis.y
		b.normals[end-3] = axis.y
		b.normals[end-2] = turn.y
		b.normals[end-1] = turn.y
		origin = next
		axis = turn
	b.flush_draw(parent,paint,"RunningSurface",false)
	for sign_side:int in [-1,1]:
		var side := float(sign_side)
		origin = road.center(-23.)
		axis = road.frame(-23.)
		for j in range(-22,int(road.length)+41):
			var s := float(j)
			var next := road.center(s)
			var turn := road.frame(s)
			var ox := axis.x*side
			var dx := turn.x*side
			var norm := (axis.y+turn.y).normalized()
			var bank := (ox+dx).normalized()
			var lower := origin+ox*road.span
			var toe := next+dx*road.span
			var upper := lower+axis.y*KERB
			var lip := toe+turn.y*KERB
			_join(lower,upper,lip,toe,-bank,1,s,.0,KERB)
			_join(upper,upper+ox*EDGE,lip+dx*EDGE,lip,norm,1,s,KERB,KERB+EDGE)
			_join(upper+ox*EDGE,upper+ox*EDGE-axis.y*(KERB-WALK),
				lip+dx*EDGE-turn.y*(KERB-WALK),lip+dx*EDGE,bank,1,s,KERB+EDGE,KERB)
			var inner := lower+ox*EDGE+axis.y*WALK
			var inner2 := toe+dx*EDGE+turn.y*WALK
			var outer := origin+ox*TERRACE+axis.y*WALK
			var outer2 := next+dx*TERRACE+turn.y*WALK
			var on_wharf := s>road.length-45.
			_join(inner,outer,outer2,inner2,norm,6 if on_wharf else 2,s,
				side*(road.span+EDGE),side*TERRACE,Color("#bd865d") if on_wharf else Color.WHITE)
			_join(outer,outer-Vector3.UP*(outer.y+3.2),outer2-Vector3.UP*(outer2.y+3.2),
				outer2,bank,4,s,.0,outer.y+3.2,Color("#e0cfb0"))
			origin = next
			axis = turn
		b.flush_draw(parent,paint,"QuayL" if side<.0 else "QuayR",false)
		_meadow(side)
		b.flush_draw(parent,paint,"OrchardsL" if side<.0 else "OrchardsR",false)
	b.finish(parent,paint)


# Land is lofted along horizontal X rather than along course normals outside
# the terrace. Extending bank coordinates too far would fold the land inwards
# at tight bends. Both planting and ground sample this same height function.
static func land(route:Road, s:float, side:float, distance:float) -> Vector3:
	var edge := route.pos(s,side*TERRACE,WALK)
	var p := edge+Vector3(side*distance,-.012,0)
	var shore := route.length-s
	var extent := 67.+23.*sin(s*.026+side*2.8)+s*.007
	if route.id==0:
		extent = 133.+56.*sin(s*.023+.4*side)
		if side<.0:
			extent = 45.+35.*sin(s*.052)
	elif route.id==2:
		extent = 2.5+31.*smoothstep(32.,67.,s)*(1.-smoothstep(134.,193.,s))
		if side>.0:
			extent = 120.-117.*smoothstep(166.,338.,s)
	extent *= smoothstep(45.,111.,shore)
	var drop := smoothstep(extent,extent+maxf(6.,extent*.43),distance)
	var garden := smoothstep(.0,37.,distance)
	var swell := (sin(p.z*.078+p.x*.042)+.86*sin(.063*p.x-.136*p.z)) * 3.63
	p.y += garden*(swell+4.65*side)
	p.y = lerpf(p.y,SEA_LEVEL-5.,drop)
	return p


func _meadow(side:float) -> void:
	var widths := [.0,2.5,6.,10.,15.,23.,32.,43.,55.,69.,85.,106.,138.,176.,221.,302.]
	var start := -23.
	var previous := PackedVector3Array()
	while start<=road.length+40.:
		var row := PackedVector3Array()
		for w:float in widths:
			row.append(land(road,start,side,w))
		if not previous.is_empty():
			for i in row.size()-1:
				if maxf(maxf(row[i].y,row[i+1].y),maxf(previous[i].y,previous[i+1].y))<-1.4:
					continue
				var norm := ((row[i+1]-previous[i]).cross(row[i]-previous[i+1])).normalized()
				if norm.y<.0:
					norm = -norm
				var tint := Color("#a9ae92") if norm.y<.63 else Color("#deefb4")
				var tile := 4 if norm.y<.53 else 3
				_join(previous[i],previous[i+1],row[i+1],row[i],norm,tile,start,widths[i],widths[i+1],tint)
				var end := b.vertices.size()
				for j in range(end-4,end):
					var p := b.vertices[j]
					b.uv[j] = Vector2(p.x,p.z-p.y*.42)
		previous = row
		start += 1. if start<road.length-40. else 4.


func _join(a:Vector3,c:Vector3,d:Vector3,e:Vector3,n:Vector3,
		tile:int,s:float,x0:float,x1:float,tint:=Color.WHITE) -> void:
	var start := b.vertices.size()
	b.quad(a,c,d,e,n,tile,Vector2.ONE,tint)
	b.uv[start] = Vector2(x0,s-1.)
	b.uv[start+1] = Vector2(x1,s-1.)
	b.uv[start+2] = Vector2(x1,s)
	b.uv[start+3] = Vector2(x0,s)

