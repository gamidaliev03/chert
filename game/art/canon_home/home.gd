extends Node3D

signal knocked(home_id: String, residents: Array)
signal door_changed(home_id: String, open: bool)

@onready var _hinge: AnimatableBody3D = $DoorHinge
@onready var _pane: MeshInstance3D = $Building/DoorLeaf
@onready var _clearance: Area3D = $DoorClearance
@onready var _porch: OmniLight3D = $PorchLight
@onready var _kitchen: OmniLight3D = $KitchenLight
@onready var _glass: MeshInstance3D = $PorchGlass
@onready var _bulb: MeshInstance3D = $KitchenBulb

var home_id := ""
var residents: Array = []
var _address := {}
var _open := false
var _opened_for_exit := false
var _door_motion: Tween
var _world_minute := 720
var _occupied := false
var _power := true

func _ready() -> void:
    # Move the supplied door onto the rotating collider, preserving the authored hinge.
    _pane.reparent(_hinge, false)
    _pane.transform = Transform3D.IDENTITY
    _apply_address()
    _apply_lights()
    _clearance.body_entered.connect(_on_clearance_entered)
    _clearance.body_exited.connect(_on_clearance_exited)

func _on_clearance_entered(body: Node3D) -> void:
    # A visitor leaving from inside can always open the door.
    if body is CharacterBody3D and not _open and to_local(body.global_position).z < 3.42:
        set_door_open(true)
        _opened_for_exit = true

func _on_clearance_exited(_body: Node3D) -> void:
    if _opened_for_exit and is_inside_tree():
        call_deferred("set_door_open", false)

func configure_home(id: String, address: Dictionary, resident_ids: Array = []) -> void:
    home_id = id
    _address = address.duplicate()
    residents = resident_ids.duplicate()
    if is_node_ready():
        _apply_address()

func _apply_address() -> void:
    var plate: Label3D = $Address
    plate.text = ("%s, %s" % [_address.get("street", ""), _address.get("number", "")]).strip_edges()
    plate.visible = _address.has("number")

func knock() -> void:
    knocked.emit(home_id, residents.duplicate())

func set_world_minute(absolute_minute: int, occupied: bool, has_power := true) -> void:
    _world_minute = posmod(absolute_minute, 1440)
    _occupied = occupied
    _power = has_power
    if is_node_ready():
        _apply_lights()

func _apply_lights() -> void:
    var night := _world_minute < 360 or _world_minute >= 1140
    var awake := _world_minute >= 360 and _world_minute < 1395
    _porch.visible = _power and night and (_occupied or _open)
    _kitchen.visible = _power and night and _occupied and awake
    _glass.visible = _porch.visible
    _bulb.visible = _kitchen.visible

func set_door_open(want_open: bool) -> bool:
    if not is_node_ready():
        return false
    if not want_open:
        for body in _clearance.get_overlapping_bodies():
            if body is CharacterBody3D:
                return false
    _opened_for_exit = false
    if _open == want_open:
        return true
    _open = want_open
    if _door_motion and _door_motion.is_valid():
        _door_motion.kill()
    _door_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
    _door_motion.tween_property(_hinge, "rotation:y", deg_to_rad(98.) if _open else 0., 0.28).set_trans(Tween.TRANS_SINE)
    _apply_lights()
    door_changed.emit(home_id, _open)
    return true

func is_door_open() -> bool:
    return _open

func activity_anchor(activity: StringName) -> Vector3:
    match activity:
        &"sleep": return $BedSpot.global_position
        &"home", &"eat": return $KitchenSpot.global_position
        &"talk": return $EntrySpot.global_position
        _: return $KnockSpot.global_position
