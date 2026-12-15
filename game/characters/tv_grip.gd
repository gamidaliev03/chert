extends RefCounted
## The cabinet has one inertial frame. Each palm follows its side of the
## lower lip. Both elbows can turn out when the shoulders counter-rotate.
const Reach:=preload("res://characters/street_reach.gd")
const SetProp:=preload("res://world/neighbors/television.gd")
const PALMS:=[Vector3(-.011,-.305,-.046),Vector3(.011,-.305,-.046)]


static func put(actor,prop:Node3D,kind:String) -> void:
	var parts:=kind.split("/")
	var obj:=SetProp.make(int(parts[1]),int(parts[2]))
	prop.add_child(obj)
	if actor.is_inside_tree():
		apply(actor,.0)


static func apply(actor,cycle:float) -> void:
	var prop:Node3D=actor._prop.get_child(0)
	var motion:=float(actor._motion)
	var buck:=float(actor.get_meta("load_bump",.0))
	var bend:=float(actor.get_meta("load_lower",.0))
	var swing:=sin(cycle)*motion
	actor._hips.position.z+=.018
	actor._chest.rotation.x+=.087+motion*.023-bend*.32
	actor._head.rotation.x-=.032+.06*motion
	actor._chest.rotation.y*=.55
	var angle:=Vector3(-.038+.015*sin(cycle*2.)*motion+.09*buck,PI+.027*swing,-.017*swing)
	var tr:Basis=actor.global_basis.orthonormalized()
	var box:=Transform3D(tr*Basis.from_euler(angle),actor.to_global(Vector3(.013*swing,
		.887+.017*sin(2.*cycle-.4)*motion-.034*buck-.16*bend,-.411-.015*bend)))
	for j in 2:
		var wing:=1. if j else -1.
		var position:Vector3=box*Vector3(-wing*.363,.110,-.093)
		Reach._aim(actor._arms[j],actor._elbows[j],PALMS[j],position,tr*Vector3(wing*.93,-.67,.82),1.)
	# The prop inherits the right forearm. Rebase it once both elbow
	# transforms have settled, otherwise the cabinet follows the wrist twice.
	prop.global_transform=box

