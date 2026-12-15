extends RefCounted

## Local inertial frame of the wire basket. Each piece has a mass, radius,
## rolling axis and velocity. Leaving the rim is a physical event, not a roll
## of the dice or a fixed penalty attached to an obstacle.
const FLOOR:=.535
const RIM:=1.005
const N:=12
const PIVOT:=-.0775
const STYLES:=[0,2,1,3,0,2,3,0,2,1,3,0] # watermelon, cabbage, apple, orange
const RADIUS:=[.154,.151,.140,.142]
const WEIGHT:=[1.35,1.02,.78,.86]
var position:=PackedVector3Array()
var velocity:=PackedVector3Array()
var radius:=PackedFloat32Array()
var inverse:=PackedFloat32Array()
var hidden:=PackedByteArray()
var orientation:Array[Quaternion]=[]
var remaining:=N
var stress:=.0
var losses:Array[int]=[]
var centroid:=Vector3.ZERO


func _init() -> void:
	for i:int in N:
		var r:float=RADIUS[STYLES[i]]
		var side:float=1. if i%2 else -1.
		var row:float=floori(float(i%6)/2.)-1.
		position.append(Vector3(side*(.155+.007*float(i>=6)),FLOOR+r+(.309 if i>=6 else .0),PIVOT+row*.317))
		velocity.append(Vector3.ZERO)
		orientation.append(Quaternion(Vector3(.42,1.,-.38).normalized(),float(i)*1.768))
		radius.append(r)
		inverse.append(1./float(WEIGHT[STYLES[i]]))
		hidden.append(0)


func recoil(kick:Vector3) -> void:
	for i:int in N:
		if not hidden[i]:
			var swing:=smoothstep(.66,.96,position[i].y)
			velocity[i]+=kick*(.25+.75*swing)*(.85+inverse[i]*.13)


func _basket(i:int) -> void:
	var p:=position[i]
	var r:=radius[i]
	p.y=maxf(FLOOR+r,p.y)
	var k:=clampf((p.y-FLOOR)/(RIM-FLOOR),.0,1.)
	# The top wire is rounded. An object rising above the rim can roll
	# over the edge. Below it, four tapering side walls keep it in.
	var section:=r
	if p.y>RIM:
		section=sqrt(maxf(0.,r*r-(p.y-RIM)*(p.y-RIM)))
	if section>.00001:
		var span:=lerpf(.328,.368,k)-section
		var front:=lerpf(-.56,-.609,k)+section
		var rear:=lerpf(.405,.445,k)-section
		p.x=clampf(p.x,-span,span)
		p.z=clampf(p.z,front,rear)
	position[i]=p


func _round(cycles:int) -> void:
	for it in cycles:
		for i:int in N:
			if hidden[i]:
				continue
			var center:=position[i]
			var r:=radius[i]
			for j:int in range(i+1,N):
				if hidden[j]:
					continue
				var d:=center-position[j]
				var sq:=d.length_squared()
				var separation:=r+radius[j]
				if sq>=separation*separation or sq<.00000001:
					continue
				var direction:=d/sqrt(sq)
				var compliance:=.0005
				var amount:=(separation-sqrt(sq))/(inverse[i]+inverse[j]+compliance)
				center+=direction*amount*inverse[i]
				position[j]-=direction*amount*inverse[j]
			position[i]=center
		for i:int in N:
			if not hidden[i]:
				_basket(i)


func tick(dt:float,force:Vector3) -> void:
	if remaining==0:
		return
	var old:=position.duplicate()
	for i:int in N:
		if hidden[i]:
			continue
		var v:=velocity[i]
		v=(v+force*dt)*maxf(.0,1.-dt*.94)
		position[i]+=v*dt
		velocity[i]=v
		var p:=position[i]
		if p.y>RIM and (absf(p.x)>.368 or p.z<-.609 or p.z>.445):
			hidden[i]=1
			remaining-=1
			losses.append(i)
	_round(3)
	var center:=Vector3.ZERO
	var top:=.0
	for i:int in N:
		if hidden[i]:
			continue
		var p:=position[i]
		var v:=velocity[i]
		var actual:Vector3=(p-old[i])/dt
		var correction:=actual-v
		if correction.length_squared()>.0025:
			actual+=correction*.147
			var friction:=minf(.2,dt*2.95)
			actual.x*=1.-friction
			actual.z*=1.-friction
		velocity[i]=actual.limit_length(6.5)
		var roll:=Vector3(actual.z,.0,-actual.x)
		if roll.length_squared()>.0016:
			orientation[i]=(Quaternion(roll.normalized(),roll.length()*dt/radius[i])*orientation[i]).normalized()
		center+=p
		top=maxf(top,p.y+.044*absf(actual.y))
	centroid=center/maxi(1,remaining)
	stress=lerpf(stress,smoothstep(1.02,1.18,top),1.-exp(-17.*dt))
