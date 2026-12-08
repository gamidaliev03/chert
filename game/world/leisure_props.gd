extends RefCounted

const STEEL := Color("#738782")
const DARK := Color("#2b3939")
const BLUE := Color("#608b9d")
const LEAF := Color("#738957")
const CREAM := Color("#e0d09e")
const RED := Color("#ae6958")
const OCHRE := Color("#b98a4f")
const RUST := Color("#916746")
const GOLD := Color("#d6b96d")

# Physical 3D display models. The same vocabulary supplies the observatory,
# bird hide, model harbour and museum display cases.
static func display(rig, kind:String, at:Vector3, size:float) -> Node3D:
	var model:=Node3D.new()
	rig.add_child(model)
	model.position=at
	model.scale=Vector3.ONE*size
	match kind:
		"bus","lorry","van":
			box(rig,model,[0,.09,0],[.95,.25,.34],BLUE if kind=="bus" else OCHRE)
			if kind=="lorry":
				box(rig,model,[-.12,.27,0],[.64,.22,.36],LEAF)
			else:
				box(rig,model,[0,.25,0],[.86,.16,.33],CREAM)
			for side in [-1,1]:
				for x in [-.32,.32]:
					oval(rig,model,[x,-.035,side*.17],[.10,.10,.04],DARK)
				for x in [-.25,-.05,.15,.32]:
					if kind=="bus" or x>.13:
						box(rig,model,[x,.25,side*.171],[.13,.09,.017],DARK)
		"bird_tall","gull","duck","grebe","hen":
			var long_neck:=kind in ["grebe","bird_tall"]
			var tone:=CREAM if kind in ["gull","grebe"] else (OCHRE if kind=="bird_tall" else DARK)
			oval(rig,model,[-.05,0,0],[.28,.13,.13],tone)
			var head_height:=.31 if long_neck else .16
			var neck:=box(rig,model,[.12,head_height*.54,0],[.08,head_height,.08],tone)
			neck.rotation.z=-.26
			oval(rig,model,[.19,head_height,0],[.105,.085,.085],tone)
			box(rig,model,[.32,head_height,0],[.16,.035,.077],GOLD if kind!="hen" else RED)
			for side in [-1,1]:
				var wing:=oval(rig,model,[-.075,.05,side*(.25 if kind=="gull" else .10)],[.2,.045,.31 if kind=="gull" else .075],STEEL if kind=="gull" else RUST)
				wing.rotation.x=side*.23
				box(rig,model,[-.02,-.15,side*.055],[.022,.11,.023],OCHRE)
		"saturn","moon","star":
			oval(rig,model,[0,.04,0],[.21,.21,.17] if kind!="star" else [.13,.13,.11],GOLD if kind!="moon" else CREAM)
			if kind=="saturn":
				var ring:=oval(rig,model,[0,.04,0],[.41,.037,.19],OCHRE)
				ring.rotation.z=.20
			elif kind=="moon":
				for xy in [[-.07,.08],[.065,-.02],[.025,.12]]:
					oval(rig,model,[xy[0],xy[1],.135],[.04,.03,.018],STEEL)
			else:
				for i in 5:
					var phi:=i*TAU/5
					var ray:=box(rig,model,[sin(phi)*.15,cos(phi)*.15,.02],[.07,.23,.08],GOLD)
					ray.rotation.z=-phi
		"mast","beacon","buoy":
			box(rig,model,[0,-.15,0],[.36,.07,.22],DARK)
			var tall:=.55 if kind!="buoy" else .27
			box(rig,model,[0,tall*.5-.12,0],[.11,tall,.12],CREAM)
			if kind=="mast":
				for y in [.14,.27,.37]:
					box(rig,model,[0,y,0],[.32,.025,.05],STEEL)
			else:
				box(rig,model,[0,tall-.13,0],[.20,.10,.19],RED)
				oval(rig,model,[0,tall-.04,0],[.07,.065,.07],GOLD)
		"launch":
			oval(rig,model,[0,-.045,0],[.52,.12,.18],RED)
			box(rig,model,[-.06,.075,0],[.35,.18,.25],CREAM)
			box(rig,model,[-.06,.19,0],[.39,.05,.28],BLUE)
		"wind_north","wind_south","calm":
			box(rig,model,[0,.14,0],[.045,.64,.045],STEEL)
			var direction:float=-1.0 if kind=="wind_north" else 1.0
			if kind=="calm":
				box(rig,model,[.045,.28,0],[.09,.28,.04],CREAM)
			else:
				box(rig,model,[direction*.18,.40,0],[.35,.10,.045],RED)
				box(rig,model,[direction*.31,.42,0],[.07,.06,.052],CREAM)
		"radio","signal","noise","horn","disc","quiet":
			box(rig,model,[0,.03,0],[.68,.36,.20],RUST)
			box(rig,model,[0,.09,.106],[.54,.13,.015],DARK)
			var wave: Array = [.32,.65,.22,.8,.4,.51,.20] if kind in ["noise","disc"] else [.17,.35,.54,.75,.54,.35,.17]
			if kind=="quiet":wave=[.12,.12,.12,.12,.12,.12,.12]
			for i in wave.size():
				box(rig,model,[(i-3)*.058,.06,.119],[.025,.12*wave[i],.012],GOLD)
			oval(rig,model,[.22,-.07,.11],[.043,.043,.02],CREAM)
		"film","news","credits":
			box(rig,model,[0,.09,0],[.87,.57,.08],DARK)
			if kind=="credits":
				for i in 4:
					box(rig,model,[0,.24-i*.095,.05],[.48-i*.047,.022,.012],CREAM)
			else:
				box(rig,model,[0,.09,.051],[.74,.43,.02],OCHRE if kind=="film" else STEEL)
				box(rig,model,[0,-.01,.072],[.57,.14,.02],DARK)
				oval(rig,model,[.18,.19,.082],[.073,.075,.021],CREAM)
		"birch","pine","birchbark","log":
			var piece:=oval(rig,model,[0,.02,0],[.28,.15,.14],CREAM if kind.begins_with("birch") else RUST)
			piece.rotation.z=-.20
			for i in 4:
				var cut:=box(rig,model,[(i-1.5)*.085,.038+i*.009,.118],[.044,.047,.012],DARK)
				cut.rotation.z=.24
		"seed","cone","acorn":
			oval(rig,model,[0,0,0],[.14,.23,.14],RUST)
			if kind=="acorn":
				oval(rig,model,[0,.13,0],[.16,.09,.14],DARK)
				box(rig,model,[.03,.23,0],[.034,.09,.035],RUST)
			else:
				for i in 3:
					oval(rig,model,[0,.12-i*.10,.04],[.14-i*.012,.055,.13],OCHRE)
		"mint","wormwood","daisy","blossom","squash","dandelion":
			box(rig,model,[0,.035,0],[.023,.43,.024],LEAF)
			for side in [-1,1]:
				var leaf:=oval(rig,model,[side*.081,.035+side*.045,0],[.11,.045,.031],LEAF if kind!="wormwood" else STEEL)
				leaf.rotation.z=side*.5
			if kind not in ["mint","wormwood"]:
				for i in 6:
					var phi:=i*TAU/6
					oval(rig,model,[sin(phi)*.085,.23+cos(phi)*.085,0],[.052,.048,.03],CREAM if kind in ["daisy","blossom"] else GOLD)
				oval(rig,model,[0,.23,.025],[.056,.055,.03],GOLD)
		"coin","anchor":
			if kind=="coin":
				oval(rig,model,[0,.04,0],[.19,.19,.026],GOLD)
			else:
				box(rig,model,[0,.01,0],[.047,.48,.05],STEEL)
				box(rig,model,[0,.15,0],[.26,.035,.05],STEEL)
				for side in [-1,1]:
					var hook:=box(rig,model,[side*.103,-.14,0],[.26,.057,.052],STEEL)
					hook.rotation.z=side*.5
		"weight_small","weight_medium","weight_large":
			var w:float={"weight_small":.2,"weight_medium":.29,"weight_large":.39}[kind]
			box(rig,model,[0,0,0],[w,.13,w],RUST)
			oval(rig,model,[0,.11,0],[.06,.085,.06],STEEL)
		"rosehip_tea", "mint_tea", "currant_tea":
			var blend: Color = {"rosehip_tea": OCHRE, "mint_tea": LEAF, "currant_tea": RED}[kind]
			oval(rig,model,[0,.08,0],[.25,.26,.25],CREAM)
			oval(rig,model,[0,.20,0],[.22,.035,.22],blend)
			oval(rig,model,[.15,.09,0],[.084,.088,.063],CREAM)
			oval(rig,model,[0,-.075,0],[.33,.045,.33],CREAM)
		"scale_unequal","scale_equal","scale_offset":
			box(rig,model,[0,.05,0],[.04,.29,.05],STEEL)
			var slope:float=0 if kind=="scale_equal" else (.17 if kind=="scale_offset" else -.10)
			var beam:=box(rig,model,[0,.15,0],[.54,.035,.05],DARK)
			beam.rotation.z=slope
			for side in [-1,1]:
				oval(rig,model,[side*.22,.11+side*slope*.22,0],[.10,.037,.09],GOLD)
	return model


static func box(rig, model:Node3D, p:Array, size:Array, paint:Color) -> MeshInstance3D:
	return rig._box(Vector3(p[0],p[1],p[2]),Vector3(size[0],size[1],size[2]),paint,model)


static func oval(rig, model:Node3D, p:Array, size:Array, paint:Color) -> MeshInstance3D:
	var shape:MeshInstance3D=rig._form(Vector3(p[0],p[1],p[2]),1.0,1,model)
	shape.scale=Vector3(size[0],size[1],size[2])
	shape.material_override=rig._paint(paint)
	return shape
