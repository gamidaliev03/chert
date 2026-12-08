extends SceneTree
const Routine := preload("res://sim/routine.gd")

func _initialize() -> void:
	var old_save := {"routine":{"minute":480,"skin":0.0,"clothes":0.0,"alcohol":0.0,"mouth":0.0,"visit":{},"visits":[]}}
	var person := Routine.new(old_save)
	person.advance_vitals(8400,100.,0.)
	assert(person.body.hp == 100. and person.body.water == person.FULL_WATER)
	person.advance_vitals(8440,100.,0.)
	assert(person.body.hp == 100. and person.body.water == 2840.)
	person.body.water = 9.0
	person.advance_vitals(8476,18.,0.)
	assert(is_equal_approx(person.body.hp,98.0))
	person.hydrate()
	var resumed := Routine.new(JSON.parse_string(JSON.stringify(old_save)))
	resumed.advance_vitals(8476,0.,0.)
	assert(resumed.body.water==960. and resumed.body.hp==98.)
	resumed.hurt(102.)
	assert(resumed.body.hp==0.)
	resumed.stabilize()
	assert(resumed.body.hp==65. and resumed.body.water==1440.)
	print("VITALS PASS: migration, fractional damage, loaded clock, recovery")
	quit()
