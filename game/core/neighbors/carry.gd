extends RefCounted

## A spring on the grip responds to changes in velocity. The liquid and
## the much heavier glass tube share the same motion, with distinct mass,
## settling time and cost of a stumble. Integration uses small fixed steps.
const Plan := preload("res://core/neighbors/plan.gd")
var kind := ""
var origin := -1
var goal := -1
var hold := .0
var tilt := Vector2.ZERO
var spin := Vector2.ZERO
var strain := .0
var stumble := .0
var durability := 100
var receiver: Dictionary = {}
var cat := Vector2(.318,3.36)
var cat_v := Vector2.ZERO
var following := false
var coax := .0
var scared := .0
var arrived := false
var _prev := Vector2.ZERO


func _init(cargo: String, flat: int, target: int, obj: Dictionary = {}) -> void:
	kind = cargo
	origin = flat
	goal = target
	receiver = obj
	durability = int(receiver.get("condition",100))
	cat.x *= -Plan.side(flat)


func speed(fast: bool) -> float:
	match kind:
		"tv": return 3.38 if fast else 1.958
		"jar": return 4.25 if fast else 2.92
		"cat": return 4.61 if fast else 2.36
	return 4.75 if fast else 3.12


func tick(dt: float, feet: Vector2, v: Vector2, fast: bool, stair: bool) -> String:
	hold += dt
	stumble = maxf(.0,stumble-dt)
	var dv := v-_prev
	_prev = v
	if kind=="cat":
		return _cat_tick(dt,feet,v,fast)
	if kind not in ["tv","jar"]:
		return ""
	var heavy := kind=="tv"
	var stretch := 43. if heavy else 69.
	var response := 3.31 if heavy else 3.96
	var damping := 6.92 if heavy else 5.26
	spin -= dv*response
	spin -= (tilt*stretch+spin*damping)*dt
	tilt = (tilt+spin*dt).limit_length(1.53)
	spin = spin.limit_length(15.)
	var stress := maxf(.0,tilt.length()-.827)*.17
	if fast and v.length()>2.8:
		stress += dt*(.893 if heavy else .535)
	elif not stair:
		stress -= dt*.344
	strain = clampf(strain+stress,.0,1.)
	if strain>=1. and stumble<=.0:
		stumble = .53
		spin *= -.30
		strain = .233
		if heavy:
			durability = maxi(1,durability-7)
			receiver.condition = durability
		else:
			durability = maxi(25,durability-12)
		return "stumble"
	return ""


func call_cat() -> void:
	coax = 4.
	scared = 0.


func _cat_tick(dt: float, hero: Vector2, v: Vector2, fast: bool) -> String:
	coax = maxf(.0,coax-dt)
	scared = maxf(.0,scared-dt)
	var event := ""
	var d := hero.distance_to(cat)
	var side := Plan.side(origin)
	var local := hero.x*side
	var c := cat.x*side
	var heading := Vector2.ZERO
	if fast and v.length()>3. and d<1.58 and scared<=0. and c<2.07:
		following = false
		scared = 1.494
		event = "hiss"
	if not following and d<(4.06 if coax>0. else 2.038) and scared<=0. and local<2.36:
		following = true
		event = "purr"
	if following:
		var behind := .819
		var next := hero
		if local>1.897 and c<1.257:
			next = Vector2(1.586*side,Plan.Z)
			behind = .142
		elif local>2.28 and c<3.543:
			next = Vector2(3.77*side,Plan.Z)
			behind = .083
		elif local<1.99 and c>1.73:
			next = Vector2(1.44*side,Plan.Z)
			behind = .2
		elif local>5.616 and c>4.119:
			next = Plan.mirror(Plan.MAT,side)
			behind = .022
			if cat.distance_to(next)<.16:
				arrived = true
		if cat.distance_to(next)>behind:
			heading = cat.direction_to(next)*(3.32 if coax>0. else 2.746)
	elif scared>0.:
		var safe := Vector2(-1.595*side,1.913)
		heading = cat.direction_to(safe)*minf(3.501,cat.distance_to(safe)*4.44)
	else:
		var nest := Vector2(-.192*side,3.204)
		heading = cat.direction_to(nest)*minf(.72,cat.distance_to(nest)*1.26)
	cat_v = cat_v.move_toward(heading,dt*12.25)
	var q := cat+cat_v*dt
	if q.distance_to(hero)<.51 and not arrived:
		var prevent := q-hero
		if prevent.is_zero_approx():
			prevent = Vector2.RIGHT
		q = hero+prevent.normalized()*.51
	# A cat can climb on the rug but cannot pass through a wall. At the
	# throat the player leaves it enough room to follow through the jamb.
	var across := q.x*side
	if across>2.24 and across<3.6:
		q.y = clampf(q.y,Plan.Z-.44,Plan.Z+.44)
	q.x = clampf(q.x*side,-1.838,6.653)*side
	q.y = clampf(q.y,.89,4.33)
	if q.x*side>3.52 and q.y<1.63:
		q.y = 1.63
	if q.x*side>3.45 and q.x*side<5.78:
		q.y = minf(q.y,3.581)
	cat = q
	return event

