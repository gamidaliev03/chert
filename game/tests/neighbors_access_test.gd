extends SceneTree

## Validate authored door positions with real terrain, venue obstacles,
## a standing capsule, wall occlusion and both day/night facade updates.
## A sector or ID after -- selects a particular district for a short run.
const Facades := preload("res://world/neighbors/facades.gd")
const Hill := preload("res://world/neighbors/hill.gd")

const Regions:=preload("res://world/regions.gd")
const Neighborhood:=preload("res://world/neighborhood.gd")
const Catalog:=preload("res://world/neighbors/directory.gd")
const Terrain:=preload("res://world/region_terrain.gd")
const Fronts:=preload("res://world/venue_anchors.gd")
var map=Catalog.new()
var cap=CapsuleShape3D.new()
var passed=0
var windows := Facades.new()
var hard=0
var failed=[]
var space:World3D
var land=Regions.new()


func _initialize():
	call_deferred("_run")


func _run():
	var start=Time.get_ticks_msec()
	var city=Neighborhood.new()
	root.add_child(city)
	root.add_child(land)
	var fronts=Fronts.new()
	root.add_child(fronts)
	var places := []
	for source: String in ["author_leisure_places","kunis_night_places"]:
		var path := "res://world/data/"+source+".json"
		places.append_array(JSON.parse_string(FileAccess.get_file_as_string(path)).places)
	fronts.configure(land,places)
	map.ensure(land)
	land.add_child(windows)
	for id in land._population.homes:
		if not map.houses.has(id):
			failed.append(id)
			push_error("Missing household "+id)
	cap.radius=.300
	cap.height=1.69
	space=land.get_world_3d()
	var bytile={}
	var options=OS.get_cmdline_user_args()
	for entry in map.doors:
		if not options.is_empty() and not options.has(entry.sector) and not options.has(entry.id):continue
		var group=bytile.get_or_add(Terrain.cell(Vector2(entry.at.x,entry.at.z)),[])
		group.append(entry)
	for key in bytile:
		var rows=bytile[key]
		var where=rows[0].at
		land.follow(where,true)
		if land._cells.has(key) and not land._detail_at.has(key):land._build_detail(key,land._cells[key])
		await physics_frame
		await physics_frame
		for row in rows:
			check(row)
	if options.is_empty() or "hill" in options:
		_hills()
	print("passed ",passed," hard ",hard," failed ",failed.size()," ms ",Time.get_ticks_msec()-start)
	city.queue_free()
	fronts.queue_free()
	land.queue_free()
	await process_frame
	await process_frame
	for failure in failed:
		push_error("Unreachable "+failure)
	quit(0 if failed.is_empty() else 1)


func _hills() -> void:
	var n := 0
	var hill := Hill.new()
	root.add_child(hill)
	hill.prepare(1377)
	for i in 3:
		hill.set_course(i,map.hills(i),Vector2.INF,1.)
		for door: Dictionary in hill.entries:
			hill.spot = Vector2(.0,maxf(-18.,door.meters-5.))
			hill._velocity = Vector2.ZERO
			hill.chosen = {}
			hill.simulate(.0,Vector2.ZERO,false)
			hill.travel(door)
			for tick in 67:
				hill.simulate(.074,Vector2.ZERO,false)
				if not hill.chosen.is_empty():
					break
			if hill.chosen.get("id","")!=door.id or hill.hero.position.distance_to(door.at)>2.39:
				failed.append(door.id)
			else:
				n += 1
	print("terrace entrances ",n)
	if n!=139:
		failed.append("hill_count")
	hill.queue_free()


func find(start):
	var ray=PhysicsRayQueryParameters3D.create(start+Vector3.UP*1.47,start-Vector3.UP*1.67,1)
	var hit=space.direct_space_state.intersect_ray(ray)
	if hit.is_empty():return ""
	if hit.normal.y<.67:return "slope"
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=cap
	query.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*(.867+.300*(1./hit.normal.y-1.)))
	query.collision_mask=1
	var stuck=space.direct_space_state.intersect_shape(query,1)
	if not stuck.is_empty():return "stuck:"+str(stuck[0].collider.name)
	var near=map.nearest(hit.position,space)
	return "blocked" if near.is_empty() else near.id


func check(row):
	for clock in [632,1273]:
		windows.street(land,map,row.at+row.normal*2.7,clock,null)
		if windows.blocks.size()>Facades.CAP:
			failed.append("windows cap")

	var right=row.normal.cross(Vector3.UP)
	var count=0
	var common=0
	var why={}
	for d in [.58,1.17,1.61,1.92,.182,-.23]:
		for a in [.0,-.62,.62,-1.25,1.25,-1.85,1.85]:
			if d*d+a*a>=Catalog.RADIUS*Catalog.RADIUS:continue
			var point=row.at+row.normal*d+right*a
			var found=find(point)
			if found==row.id:
				count+=1
				if absf(a)<1. and d>0.:common+=1
				if common>=3:break
			else:why[found]=why.get(found,0)+1
		if common>=3:break
	if count==0:
		failed.append(row.id)
		print("FAIL ",row.id," ",row.at," ",why)
	elif common<3:
		hard+=1
		print("HARD ",row.id," ",row.at," ",count," ",why)
	else:passed+=1
