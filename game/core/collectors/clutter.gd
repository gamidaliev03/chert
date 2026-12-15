extends RefCounted

# Loose props roll after a bump. A courier's chair or post trolley can
# interrupt any cast member. Boxes fold up and spill a copy of the bill.
var kind: String
var index: int
var p: Vector2
var velocity := Vector2.ZERO
var radius := .41
var yaw := .0
var spin := .0
var wheel := .0
var spring := .0
var return_in := .0
var lock := .0
var folded := false
var lane := .0
var heading := 1.


func _init(label: String, at: Vector2, angle: float, id: int) -> void:
	kind = label
	index = id
	p = at
	yaw = angle
	lane = p.x
	if kind == "cart":
		radius = .59
		return_in = .84
	elif kind == "mascot":
		radius = .48
	elif kind == "box":
		radius = .46
	elif kind == "chair":
		radius = .46


func roll(dt: float, bounds: Rect2) -> void:
	spring = maxf(0.,spring-dt)
	lock = maxf(.0,lock-dt)
	if folded:
		return
	if kind == "cart":
		return_in = maxf(.0,return_in-dt)
		if return_in<=.0:
			velocity.y = move_toward(velocity.y,heading*4.25,dt*8.)
		else:
			velocity.y = move_toward(velocity.y,.0,dt*21.)
		velocity.x = move_toward(velocity.x,clampf((lane-p.x)*1.15,-1.7,1.7),dt*6.)
	else:
		velocity = velocity.move_toward(Vector2.ZERO,(2.7 if kind=="chair" else 6.2)*dt)
	p += velocity*dt
	wheel += velocity.length()*dt/.127
	yaw += spin*dt
	spin *= exp(-3.9*dt)
	var area := bounds.grow(-.15)
	if kind == "cart" and ((heading>0. and p.y>=area.end.y) or (heading<0. and p.y<=area.position.y)):
		heading = -heading
		return_in = 1.35
		velocity.y = .0
	if p.x<area.position.x or p.x>area.end.x:
		velocity.x *= -.42
	if p.y<area.position.y or p.y>area.end.y:
		velocity.y *= -.42
	p = p.clamp(area.position,area.end)
