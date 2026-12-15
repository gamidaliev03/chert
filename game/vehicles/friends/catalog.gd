extends RefCounted
## Authored spaces on the shoulder, never on the racing line. A single car
## owns its suspension, seats, pawn state and a pair of opening doors.
const DRIVERS:={
	"cherry": ["sanya","Санёк","Вишня", Vector3(5.32,.038,202.26),-.054,preload("res://vehicles/friends/cherry.glb"),21.6,7.76,12.87,.61],
	"plum": ["olya","Оля","Полночь", Vector3(-.21,.038,87.47),PI+.215,preload("res://vehicles/friends/plum.glb"),23.1,6.9,11.7,.572],
	"mint": ["lekha","Лёха","Мятный", Vector3(16.83,.038,210.1),.49,preload("res://vehicles/friends/mint.glb"),17.8,7.2,12.7,.69],
	"touring": ["rita","Рита","Волна", Vector3(16.96,.038,119.8),PI-.355,preload("res://vehicles/friends/touring.glb"),18.5,5.6,10.8,.55],
	"taxi": ["driver_kostya","Костя","Жёлтый", Vector3(21.05,.031,58.05),1.13,preload("res://vehicles/friends/taxi.glb"),20.,6.8,12.5,.606],
	"delivery": ["timur","Тимур","Мандарин", Vector3(21.32,.031,68.12),1.80,preload("res://vehicles/friends/delivery.glb"),15.6,5.3,10.25,.52],
}
const PAINT:={"cherry":"#fd5046","plum":"#ce63d7","touring":"#18c2ba","taxi":"#ffc946","mint":"#48e4bf","delivery":"#ff8734"}
const PLATES:={"cherry":"С 333 АН","plum":"О 100 ЛЯ","touring":"Р 008 ТА","taxi":"К 777 СТ","mint":"Л 036 ХА","delivery":"Т 055 МР"}


static func tune(car) -> void:
	var spec:Array=DRIVERS[car.friend_id]
	car._spec=car._spec.duplicate()
	car._spec.forward=spec[6]
	car._spec.accel=spec[7]
	car._spec.brake=spec[8]
	car._spec.steer=spec[9]
	if car.friend_id=="delivery":
		car._spec.roll=.185
		car._spec.spring=66.
		car._spec.hull=Vector3(1.65,1.43,3.64)
		car._spec.hull_center=Vector3(0.,1.,0.)


static func dress(car) -> void:
	var model:Node3D=car._model
	var key:String=car.friend_id
	var color:=Color(PAINT[key])
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=92.
		mesh.visibility_range_end_margin=5.
		mesh.lod_bias=.35
		for index in mesh.mesh.get_surface_count():
			var finish:=mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if finish and finish.resource_name.begins_with("Tint"):
				finish.cull_mode=BaseMaterial3D.CULL_DISABLED
				finish.roughness=.26
				finish.albedo_color=Color(.2,.38,.45,.362)
				finish.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				finish.vertex_color_use_as_albedo=false
			elif finish:
				finish.vertex_color_use_as_albedo=true
				finish.vertex_color_is_srgb=true
				finish.roughness=.588
				finish.metallic=.074
	for z in [-1,1]:
		var plate:=Label3D.new()
		plate.font=preload("res://ui/fonts/GolosText.ttf")
		plate.text=PLATES[key]
		plate.outline_modulate=Color("#fffadf")
		plate.modulate=Color("#152631")
		plate.outline_size=26
		plate.font_size=54
		plate.pixel_size=.00122
		plate.position=Vector3(.0,.552 if z>0 else .543,z*1.876)
		plate.rotation.y=.0 if z>0 else PI
		plate.visibility_range_end=20.
		plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(plate)
	var shadow:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.29,4.81)
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://characters/scooter_shadow.gdshader")
	plane.material=shader
	shadow.mesh=plane
	shadow.position=Vector3(0,.028,0)
	shadow.visibility_range_end=48.
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(shadow)
	var trinket:=Node3D.new()
	model.add_child(trinket)
	trinket.position=Vector3(.01,1.218,-.195)
	car.charm=trinket
	var piece:=BoxMesh.new()
	piece.size=Vector3(.062,.064,.062)
	var tint:=StandardMaterial3D.new()
	tint.albedo_color=color
	tint.emission=color
	tint.emission_enabled=true
	tint.emission_energy_multiplier=.38
	piece.material=tint
	for side:int in [-1,1]:
		var die:=MeshInstance3D.new()
		die.mesh=piece
		die.position=Vector3(.044*side,-.106+.023*side,.0)
		die.rotation=Vector3(.51,.55,side*.48)
		die.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		die.visibility_range_end=20.
		trinket.add_child(die)
