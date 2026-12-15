extends Node3D

## A visual rival contains no physics bodies with a collision mask. Race time is
## simulation time, so pauses, rendering frame rate and taking a photo cannot
## advance the rival. Run snapshots use 16 bytes at 20 Hz instead of JSON poses.
const Ghost := preload("res://core/afterimage.gdshader")
const Person := preload("res://characters/actor.gd")
const Race := preload("res://sim/street_race.gd")
const SEDAN := preload("res://vehicles/sedan.glb")
const VAN := preload("res://vehicles/ambulance.glb")
const PERIOD := .05
const STRIDE := 16
const END_LIMIT := 38560
const DEGREE := 1000.
var game
var race:Race
var recorded:=PackedByteArray()
var rival:=PackedByteArray()
var splits: Array[float]=[]
var previous: Array=[]
var elapsed:=.0
var delta:=INF
var on_track:=false
var model:Node3D
var hero:Person
var wheels:Array[Node3D]=[]
var paint:=ShaderMaterial.new()
var at:=Vector3.ZERO
var sample_index:=0
var _profile:=""
var _view:=true


static func decode(row:Variant,track:Race) -> PackedByteArray:
	if not row is Dictionary or row.get("version",0)!=1:
		return PackedByteArray()
	if not row.get("splits") is Array or row.splits.size()!=track.points.size() or not row.get("data") is String:
		return PackedByteArray()
	if (track.motor and not row.get("profile") in ["sedan","ambulance"]) or (not track.motor and row.get("profile")!="hero"):
		return PackedByteArray()
	var last:=.0
	for split:Variant in row.splits:
		if not (split is int or split is float) or not is_finite(split) or split<=last or split>190.:
			return PackedByteArray()
		last=float(split)
	var raw:String=row.data
	if raw.length()<44 or raw.length()>52000 or raw.length()%4!=0:
		return PackedByteArray()
	var binary:=Marshalls.base64_to_raw(raw)
	if binary.size()<2*STRIDE or binary.size()%STRIDE!=0 or binary.size()>END_LIMIT:
		return PackedByteArray()
	return binary


func begin(owner_game,challenge:Race) -> void:
	game=owner_game
	race=challenge
	_profile=game.car.profile if race.motor else "hero"
	_view=bool(game.dinner.state.get("race_rival",true))
	var record:Variant=game.dinner.state.get("race_tapes",{}).get(str(race.id),{})
	if _view:
		rival=decode(record,race)
		if not rival.is_empty():
			previous=record.splits
			on_track=true
			if DisplayServer.get_name()!="headless":
				_build(record.profile)
	_capture()


func _build(profile:String) -> void:
	if race.motor:
		model=(VAN if profile=="ambulance" else SEDAN).instantiate() as Node3D
		add_child(model)
		for id:String in ["Wheel_LF","Wheel_RF","Wheel_LR","Wheel_RR"]:
			wheels.append(model.find_child(id,true,false) as Node3D)
	else:
		hero=Person.new()
		model=hero
		add_child(hero)
		hero.setup("hero")
		hero.set_person_solid(false)
		if race.wheel:
			hero.scoot_pose(1.,.0,.0,.0,.0,.0,.0)
	paint.shader=Ghost
	for part:GeometryInstance3D in model.find_children("*","GeometryInstance3D",true,false):
		part.material_override=paint
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in (part.get_surface_override_material_count() if part is MeshInstance3D else 0):
			part.set_surface_override_material(surface,null)
	model.hide()


func _capture() -> void:
	if recorded.size()+STRIDE>END_LIMIT:
		return
	var pos:Vector3=game.car.position if race.motor else game.player.position
	var heading:float=game.car.rotation.y if race.motor else game.player.visual.rotation.y
	var speed:float=game.car.speed if race.motor else (game.scooter.speed if race.wheel else game.player.previous_pace)
	var cursor:=recorded.size()
	recorded.resize(cursor+STRIDE)
	recorded.encode_s16(cursor,clampi(roundi(pos.x*100.),-32768,32767))
	recorded.encode_s16(cursor+2,clampi(roundi(pos.y*100.),-32768,32767))
	recorded.encode_s16(cursor+4,clampi(roundi(pos.z*100.),-32768,32767))
	recorded.encode_s16(cursor+6,roundi(wrapf(heading,-PI,PI)*DEGREE))
	recorded.encode_s16(cursor+8,clampi(roundi(speed*100.),-32768,32767))
	if race.motor:
		recorded.encode_s16(cursor+10,roundi(game.car._wheel_spin*DEGREE))
		recorded.encode_s16(cursor+12,roundi(game.car._steering*DEGREE))
		recorded.encode_s8(cursor+14,clampi(roundi(game.car._model.rotation.x*180),-127,127))
		recorded.encode_s8(cursor+15,clampi(roundi(game.car._model.rotation.z*180),-127,127))
	else:
		var p=game.player
		recorded.encode_s16(cursor+10,clampi(roundi(p.velocity.y*100.),-32768,32767))
		if race.wheel:
			var scooter=game.scooter
			recorded[cursor+12]=clampi(roundi(scooter.spin*255.),0,255)
			recorded[cursor+13]=clampi(roundi(scooter.push*255.),0,255)
			recorded.encode_s8(cursor+14,clampi(roundi(scooter.turn_impulse*127.),-127,127))
			recorded[cursor+15]=clampi(roundi(scooter.air*255.),0,255)
		else:
			recorded[cursor+12]=int(p.crouched)
			recorded[cursor+13]=int(p.is_on_floor())
			recorded[cursor+14]=clampi(roundi(p.slide_weight*255.),0,255)
	sample_index+=1


func _point(i:int) -> Vector3:
	return Vector3(rival.decode_s16(i),rival.decode_s16(i+2),rival.decode_s16(i+4))*.01


func _interp(a:int,b:int,id:int,k:float) -> float:
	return lerpf(rival.decode_s16(a+id),rival.decode_s16(b+id),k)


func _angle(a:int,b:int,id:int,k:float) -> float:
	return lerp_angle(rival.decode_s16(a+id)/DEGREE,rival.decode_s16(b+id)/DEGREE,k)


func advance(dt:float,where:Vector3,passed:bool) -> void:
	elapsed+=dt
	if elapsed+.000001>=sample_index*PERIOD:
		_capture()
	if passed:
		splits.append(snappedf(race.elapsed(),.001))
		if on_track and previous.size()>=splits.size():
			delta=race.elapsed()-float(previous[splits.size()-1])
	if not on_track:
		return
	var u:=elapsed/PERIOD
	var a:=floori(u)*STRIDE
	if a+2*STRIDE>rival.size():
		if model!=null:
			model.hide()
		return
	var b:=a+STRIDE
	var k:=fposmod(u,1.)
	at=_point(a).lerp(_point(b),k)
	if model==null:
		return
	# Don't hide the road or the player when both runs coincide.
	var lead:float=(at.z-where.z)*race.direction
	var strength:=smoothstep(.16,1.35,at.distance_to(where))
	if lead<.0:
		strength*=1.-smoothstep(1.,5.,-lead)
	model.visible=strength>.02 and at.distance_squared_to(where)<55.*55.
	if not model.visible:
		return
	global_position=at
	rotation.y=_angle(a,b,6,k)
	paint.set_shader_parameter("strength",strength*.67)
	paint.set_shader_parameter("moment",elapsed)
	var speed:=_interp(a,b,8,k)*.01
	if race.motor:
		var axle:=_angle(a,b,10,k)
		var steer:=_angle(a,b,12,k)
		model.rotation=Vector3(rival.decode_s8(a+14)/180.,.0,rival.decode_s8(a+15)/180.)
		for i in wheels.size():
			if is_instance_valid(wheels[i]):
				wheels[i].basis=Basis(Vector3.UP,-steer if i<2 else .0)*Basis(Vector3.RIGHT,axle)
	else:
		var rise:=_interp(a,b,10,k)*.01
		if race.wheel:
			var turn:=rival.decode_s8(a+14)/127.
			var kick:=lerpf(rival[a+13],rival[b+13],k)/255.
			var spin:=lerpf(rival[a+12],rival[b+12],k)/255. if rival[b+12]>=rival[a+12] else rival[a+12]/255.
			var lift:=lerpf(rival[a+15],rival[b+15],k)/255.
			hero.scoot_pose(1.,speed,turn,kick,.0,lift,spin)
			hero.locomotion(rise,lift<.01,-turn,.0)
		else:
			hero.crouch(rival[a+12]==1)
			hero.slide_pose(lerpf(rival[a+14],rival[b+14],k)/255.)
			hero.locomotion(rise,rival[a+13]==1,.0,.0)
		hero.pose(.0 if race.wheel else speed,false,dt)


func save_personal_best() -> void:
	if splits.size()!=race.points.size() or recorded.size()<2*STRIDE:
		return
	var db:Dictionary=game.dinner.state.get_or_add("race_tapes",{})
	db[str(race.id)]={"version":1,"profile":_profile,"splits":splits.duplicate(),"data":Marshalls.raw_to_base64(recorded)}


func comparison() -> String:
	if not on_track:
		return ""
	if not is_finite(delta):
		return "Свой рекорд"
	if absf(delta)<.005:
		return "Вровень с рекордом"
	return ("Впереди на %.2f с" if delta<.0 else "Отставание %.2f с")%absf(delta)
