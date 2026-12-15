extends RefCounted

# Ground-plane positions use X and Z. A jump, spring or theatrical tumble
# has its own height and vertical momentum, independent of frame rate.
var number: int
var role: String
var title: String
var p: Vector2
var velocity := Vector2.ZERO
var recoil := Vector2.ZERO
var face := Vector2.RIGHT
var dir := Vector2.RIGHT
var speed := .0
var y := .0
var vy := .0
var mass := 1.
var radius := .345
var max_hp: int
var hp: int
var move := "idle"
var age := .0
var duration := 1.
var contact := false
var counter := 0
var pain := .0
var safe := .0
var alert := .0
var wait := .0
var tired := .0
var block := .0
var upset := .0
var next_step := .0
var attempts := 0
var skirt := 1.
var grit := .0
var entry := Vector2.ZERO
var yaw := .0


func _init(id: int, job: String, label: String, start: Vector2, courage: int) -> void:
	number = id
	role = job
	title = label
	p = start
	entry = start
	max_hp = courage
	hp = courage
	if role == "director":
		mass = 2.25
		radius = .565
	elif role == "porter":
		mass = 1.38
		radius = .41
	elif role == "runner":
		mass = .86
	skirt = 1. if number%2 else -1.
	if id > 0:
		face = Vector2.LEFT
	dir = face
	yaw = atan2(-face.x,-face.y)


func act(kind: String, seconds: float = 1., towards: Vector2 = Vector2.ZERO) -> void:
	move = kind
	age = .0
	duration = maxf(.0001,seconds)
	contact = false
	if towards.length_squared()>.0001:
		dir = towards.normalized()
		face = dir
	else:
		dir = face


func remain() -> float:
	return maxf(.0,duration-age)


func progress() -> float:
	return clampf(age/duration,.0,1.)


func turn(target: Vector2) -> void:
	if target.length_squared()>.00001:
		face = target.normalized()


func grounded() -> bool:
	return y<.035 and vy<=.0


func ground(dt: float, desired: Vector2, bounds: Rect2, fast := false) -> void:
	velocity = velocity.move_toward(desired,(175. if fast else 37.)*dt)
	p += (velocity + recoil)*dt
	recoil *= exp(-6.25*dt)
	speed = velocity.length()
	var clamped := p.clamp(bounds.position,bounds.end)
	if clamped.x!=p.x:
		recoil.x *= -.29
		velocity.x = .0
	if clamped.y!=p.y:
		recoil.y *= -.29
		velocity.y = .0
	p = clamped
	if y>.0 or vy>.0:
		vy -= 19.2*dt
		y = maxf(.0,y+vy*dt)
		if y<=.0:
			vy = .0


func wind(dt: float) -> void:
	age += dt
	pain = maxf(.0,pain-dt)
	safe = maxf(.0,safe-dt)
	wait = maxf(.0,wait-dt)
	tired = maxf(.0,tired-dt)
	grit = maxf(.0,grit-dt)
	upset = maxf(.0,upset-dt)
	alert = maxf(.0,alert-dt)
	next_step = maxf(.0,next_step-dt)


func lift(amount: float) -> void:
	vy = maxf(vy,amount)


func location() -> Vector3:
	return Vector3(p.x,y,p.y)


func print_state() -> Dictionary:
	return {"id":number,"role":role,"x":snappedf(p.x,.01),"z":snappedf(p.y,.01),
		"hp":hp,"move":move,"age":snappedf(age,.01),"alert":snappedf(alert,.01)}
