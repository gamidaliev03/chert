extends Node3D

# The visible machine follows the input clock of the accessible crane widget.
# Its small view and its full scene never resolve a catch independently.
const Builder := preload("res://world/brod/urban_mesh.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Trial := preload("res://core/serial_trial.gd")
const Star := preload("res://characters/meshes/star.glb")
const RED := Color("#d7361e")
const GOLD := Color("#ffb735")
const WHITE := Color("#fff5d5")
const INK := Color("#122f3b")
const DARK := Color("#263047")
const TURQUOISE := Color("#25a89b")
const SIDE := 1.47
const DECK := 1.04
const PRIZE_X := -.4216
const LENGTH := 2.48

var game
var rules
var body: ShaderMaterial
var claw: Node3D
var rope: Node3D
var star: Node3D
var eye: Camera3D
var trial: Trial
var ambient := .0
var old_visible := true
var near := false


func setup(region, serial) -> void:
	game = region.game
	rules = serial.rules
	var center: Vector3 = region.point("fairground") + Vector3(.85,0.,1.53)
	center.y = region.regions.height_at(center.x, center.z)
	region.regions.add_child(self)
	name = "StarBooth"
	position = center
	hide()
	set_process(false)


func update() -> void:
	var close: bool = game.friday.room.is_empty() and game.player.position.distance_squared_to(position) < 100.*100.
	if close != near:
		near = close
		visible = close
		set_process(close)
		if close and not is_instance_valid(eye):
			_construct()
	if close:
		body.set_shader_parameter("night",1. - smoothstep(.09,.7,Finishes.daylight(float(game.minutes)/60.)))


func _construct() -> void:
	body = Finishes.frontage()
	var desk := Builder.new()
	desk.box(Vector3(0.,.51,.0), Vector3(2.98,1.02,1.17),Builder.METAL,RED,1.,true)
	desk.box(Vector3(0.,.19,-.012),Vector3(3.04,.24,1.21),Builder.TIMBER,INK)
	desk.box(Vector3(0.,.8,-.03),Vector3(3.08,.076,1.22),Builder.METAL,GOLD)
	desk.box(Vector3(0.,1.,0.),Vector3(3.13,.13,1.31),Builder.METAL,WHITE)
	desk.box(Vector3(0.,1.69,.53),Vector3(2.94,1.39,.07),Builder.METAL,INK)
	desk.box(Vector3(0.,1.75,.473),Vector3(2.82,1.09,.05),Builder.METAL,TURQUOISE)
	desk.collider(Vector3(0.,1.64,0.),Vector3(2.96,1.28,1.13))
	desk.box(Vector3(0.,.54,-.594),Vector3(1.5,.36,.05),Builder.METAL,INK)
	desk.box(Vector3(0.,.43,-.62),Vector3(1.42,.035,.1),Builder.METAL,GOLD)
	desk.sign_text(self, Vector3(.0,.604,-.628), "ВЫДАЧА ПРИЗА", .105,WHITE,PI)
	desk.box(Vector3(1.06,.504,-.616),Vector3(.41,.35,.062),Builder.METAL,WHITE)
	desk.rod(Vector3(1.06,.516,-.66),Vector3(1.06,.516,-.703),.11,INK,Builder.METAL,16)
	desk.box(Vector3(1.06,.516,-.717),Vector3(.03,.161,.029),Builder.METAL,GOLD)
	desk.box(Vector3(-1.085,.55,-.615),Vector3(.46,.33,.065),Builder.SOLID,GOLD)
	desk.sign_text(self, Vector3(-1.085,.558,-.654), "УДАЧИ", .076, INK, PI)
	for x in [-SIDE, SIDE]:
		for z in [-.505, .475]:
			desk.rod(Vector3(x,1.02,z),Vector3(x,2.37,z),.057,RED,Builder.METAL,10)
			for h in [1.08,2.26]:
				desk.rod(Vector3(x,h,z),Vector3(x,h+.08,z),.072,WHITE,Builder.METAL,10)
	desk.box(Vector3(0.,2.602,.0), Vector3(3.12,.526,1.28),Builder.METAL,RED)
	desk.box(Vector3(0.,2.602,-.655), Vector3(2.6,.36,.047),Builder.METAL,INK)
	desk.sign_text(self,Vector3(0.,2.628,-.688),"ХВАТАЙ ЗВЕЗДУ",.208,WHITE,PI)
	desk.box(Vector3(0.,2.87,.0),Vector3(3.23,.074,1.32),Builder.METAL,GOLD)
	desk.box(Vector3(0.,2.34,.0),Vector3(3.20,.092,1.3),Builder.METAL,GOLD)
	for i in 17:
		for h in [2.39,2.812]:
			desk.oval(Vector3(-1.396+i*.1745,h,-.65),Vector3.ONE*.032,WHITE if i%2==0 else GOLD,Builder.BULB,8)
	for x in [-1.407, 1.407]:
		desk.oval(Vector3(x,2.60,-.65),Vector3.ONE*.086,WHITE, Builder.BULB,10)
	desk.box(Vector3(0.,2.19,0.), Vector3(2.92,.057,.085),Builder.METAL,INK)
	for i in 21:
		desk.box(Vector3(-1.2 + i*.12,2.15,-.05),Vector3(.012,.04 if i%2 else .08,.014),
			Builder.METAL, WHITE if i%2 else GOLD)
	# Prize capsules are positioned exactly where the player sees them on
	# the machine's printed diagram (mirror in local X, as the eye faces +Z).
	for u in [.19,.40,.85]:
		var x: float = (.5-u)*LENGTH
		desk.oval(Vector3(x,1.195,.0),Vector3.ONE*.144,DARK,Builder.SOLID,16)
		desk.rod(Vector3(x,1.16,.0),Vector3(x,1.193,.0),.148,GOLD,Builder.SOLID,16)
		desk.oval(Vector3(x+.075,1.266,-.103),Vector3.ONE*.031,WHITE,Builder.BULB,8)
	for j in 13:
		var p := Vector3(-1.31+j*.218,1.121,.328)
		desk.oval(p,Vector3.ONE*.09,[WHITE,GOLD,RED][j%3],Builder.SOLID,10)
	# Shallow glass reflections stay behind the labels and controls.
	var glass := MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(2.85,1.23,.014)
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color = Color(.59,.88,.96,.087)
	tint.roughness = .14
	pane.material = tint
	glass.mesh = pane
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = Vector3(0.,1.69,-.537)
	add_child(glass)
	desk.rod(Vector3(.52,1.03,-.556),Vector3(.52,1.22,-.642),.021,INK,Builder.METAL)
	desk.oval(Vector3(.52,1.22,-.642),Vector3.ONE*.069,RED,Builder.SOLID,12)
	desk.rod(Vector3(-.43,1.055,-.574),Vector3(-.43,1.101,-.574),.071,RED,Builder.METAL,14)
	desk.finish(self,body)
	star = Star.instantiate()
	add_child(star)
	star.rotation.y = PI
	star.scale = Vector3.ONE*1.26
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = RED
	enamel.metallic = .25
	enamel.roughness = .38
	enamel.emission_enabled = true
	enamel.emission = Color("#fb411b")
	enamel.emission_energy_multiplier = .68
	for part: MeshInstance3D in star.find_children("*", "MeshInstance3D", true, false):
		part.material_override = enamel
	var pin := Builder.new()
	pin.oval(Vector3(.0,.054,.03),Vector3.ONE*.026,GOLD, Builder.BULB,12)
	pin.finish(star,body)
	claw = Node3D.new()
	add_child(claw)
	var carriage := Builder.new()
	carriage.rod(Vector3.ZERO,Vector3.UP*.1,.117,INK,Builder.METAL,16)
	carriage.rod(Vector3.UP*.05,Vector3.UP*.13,.126,GOLD,Builder.METAL,16)
	for side in [-1.,1.]:
		carriage.beam(Vector3(side*.07,.07,0),Vector3(side*.154,-.055,0),.027,WHITE)
		carriage.beam(Vector3(side*.154,-.055,0),Vector3(side*.098,-.098,0),.027,WHITE)
	carriage.finish(claw,body)
	rope = Node3D.new()
	add_child(rope)
	var cable := Builder.new()
	cable.rod(Vector3.ZERO,Vector3.DOWN,.016,DARK,Builder.METAL)
	cable.finish(rope,body)
	eye = Camera3D.new()
	add_child(eye)
	eye.position = Vector3(1.4,1.88,-5.46)
	eye.fov = 40.5
	# Crop at the front of the cabinet. Pedestrians and neighbouring
	# stalls must not obscure a timed catch when the camera cuts in.
	eye.near = 4.33
	eye.look_at(to_global(Vector3(1.4,1.61,0.)))
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = Vector3(.25,1.81,-.73)
	lamp.light_color = Color("#ffedbe")
	lamp.light_energy = 1.12
	lamp.omni_range = 2.75
	_process(0.)


func show_trial(widget: Trial) -> void:
	update()
	if not is_instance_valid(eye):
		return
	trial = widget
	old_visible = game.player.visual.visible
	game.player.visual.hide()
	eye.make_current()
	trial.tree_exiting.connect(_end_trial, CONNECT_ONE_SHOT)


func _end_trial() -> void:
	trial = null
	if not is_instance_valid(game):
		return
	if is_instance_valid(game.player.visual):
		game.player.visual.visible = old_visible
	if is_instance_valid(game.camera) and game.camera.is_inside_tree():
		game.camera.make_current()
		game.reset_camera = true


func _process(delta: float) -> void:
	ambient += delta
	var fraction := .5 + .38*sin(ambient*1.3)
	var depth := .02
	var rise := .0
	if is_instance_valid(trial):
		fraction = trial._arm()
		if trial.drop >= 0.:
			fraction = trial.drop_x
			depth = smoothstep(.0,.4,trial.drop)
		if trial.solved:
			fraction = trial.drop_x
			rise = smoothstep(.0,.62,.68-trial.flash)
			depth = 1. - rise
	var x := (.5-fraction)*LENGTH
	var y := lerpf(1.934,1.35,depth)
	claw.position = Vector3(x,y,.0)
	rope.position = Vector3(x,2.19,.0)
	rope.scale.y = 2.19-y
	star.visible = rules.week.state.items.magnet.holder == "fairground" or rise > 0.
	star.position = Vector3(lerpf(PRIZE_X,x,rise),1.25+.58*rise,.0)

