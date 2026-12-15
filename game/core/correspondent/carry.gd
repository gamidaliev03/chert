extends Node3D

## Child of the ordinary HeldProp socket. Changing clothes, putting money in
## hand, starting another errand and loading a slot all use Actor.hold().
## That routine also frees this attachment when the grip changes.
const Parcel := preload("res://core/correspondent/parcel.gd")
var actor: Node3D
var item: Node3D
var town := ""
var _socket: Node3D
var _offset := Vector3.ZERO
var _rotation := Vector3.ZERO
var _previous := Vector3.INF
var _velocity := Vector3.ZERO
var _tilt := Vector2.ZERO
var _spring := Vector2.ZERO
var _still := false
var _weight := .0


func install(person: Node3D, grip: Node3D, id: String, reduced: bool) -> void:
	name = "ReporterLoan"
	actor = person
	_socket = grip
	town = id
	_still = reduced
	_offset = Parcel.grip(town,-1.)
	_rotation = Vector3(-.41,.55,-.13)
	_weight = .43
	match str(Parcel.MODES[town]):
		"bag","cooler","pan":
			_rotation = Vector3(-.04,.96,.0)
			_weight = .7
		"keys","badge":
			_rotation = Vector3(.0,.32,.0)
			_weight = 1.
		"magnet":
			_rotation = Vector3(-.09,.57,.57)
			_weight = .69
		"disc","cd":
			_rotation = Vector3(-.32,.82,.0)
			_weight = .34
	process_priority = 40
	grip.add_child(self)
	item = Parcel.make(self,town)
	_process(.0)


func _process(delta: float) -> void:
	if not is_inside_tree() or not is_instance_valid(item) or not is_visible_in_tree():
		_previous = Vector3.INF
		return
	var frame := actor.global_basis.orthonormalized()
	var contact := _socket.global_position
	if _still or not _previous.is_finite() or _previous.distance_squared_to(contact)>2.25:
		_tilt = Vector2.ZERO
		_spring = Vector2.ZERO
		_velocity = Vector3.ZERO
	elif delta>.001:
		var dt := minf(delta,.05)
		var velocity := frame.inverse()*(contact-_previous)/delta
		var jerk := (velocity-_velocity).limit_length(7.)
		_velocity = velocity
		# Counter-swing from the actual acceleration of the walking hand.
		_spring += (Vector2(jerk.z,-jerk.x)*.7)*_weight
		_spring -= (_tilt*51.+_spring*6.8)*dt
		_tilt = (_tilt+_spring*dt).limit_length(.51)
	_previous = contact
	var pose := frame*Basis.from_euler(_rotation+Vector3(_tilt.x,.0,_tilt.y))
	item.global_transform = Transform3D(pose,contact-pose*_offset)
