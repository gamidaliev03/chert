extends RefCounted
## Positions in metres on a 2.70 m slate. Tangential slip is retained as
## side spin, with partial transfer on the rubber nose. A shot has its own
## fixed clock; browser frame timing cannot skip a contact or pick a winner.
const X:=1.35
const Z:=.675
const R:=.031
const D:=R*2.
const POCKET:=.066
const MOUTH:=.082
const SLOT:=.067
const STEP:=1./360.
const FALL:=.285
const POCKETS:=[Vector2(-X,-Z),Vector2(0,-Z-.01),Vector2(X,-Z),
	Vector2(-X,Z),Vector2(0,Z+.01),Vector2(X,Z)]
const RACK:=[1,11,4,6,8,14,12,3,9,7,15,5,10,13,2]
var pos:=PackedVector2Array()
var vel:=PackedVector2Array()
var spin:=PackedFloat32Array()
var balls:=PackedByteArray()
var fall:=PackedFloat32Array()
var hole:=PackedInt32Array()
var moving:=false
var tapped:=false
var first:=-1
var sunk:Array[int]=[]
var rail:=false
var clock:=.0
var sounds:={}
var _left:=.0
var _sleep:=.0


func _init() -> void:
	for data:Variant in [pos,vel,spin,balls,fall,hole]:
		data.resize(16)


func layout(mode:int,puzzle:int,rng:RandomNumberGenerator) -> void:
	sunk.clear()
	moving=false
	sounds.clear()
	pos.fill(Vector2.ZERO)
	vel.fill(Vector2.ZERO)
	balls.fill(0)
	fall.fill(.0)
	hole.fill(-1)
	spin.fill(.0)
	first=-1
	place(0,Vector2(-.742,.0))
	if mode==1:
		var index:=0
		# Both back corners have opposite groups. The eight stays central.
		var deck:=RACK.duplicate()
		for i in range(1,10):
			if i==4:
				continue
			var j:=rng.randi_range(i,9)
			if j!=4:
				var a:int=deck[i]
				deck[i]=deck[j]
				deck[j]=a
		for row in 5:
			for col in row+1:
				var slot:=Vector2(.585+row*D*.870,(col-row*.5)*D*1.004)
				place(deck[index],slot)
				index+=1
		return
	if mode==2:
		for i in 6:
			var center:Vector2=POCKETS[i]
			place(i+1,center*.664+Vector2(rng.randf_range(-.116,.116),rng.randf_range(-.069,.069)))
		place(0,Vector2(-.254,.0))
		return
	# Short games present real, successively tighter cuts and bank shots.
	var layouts:=[
		[Vector2(-.56,.274),Vector2(.773,-.384),Vector2(-.19,-.391),Vector2(.78,.387)],
		[Vector2(-.46,.422),Vector2(-.062,-.512),Vector2(-.847,-.131),Vector2(.666,-.339)],
		[Vector2(.304,-.194),Vector2(-.766,.28),Vector2(.898,.061),Vector2(-.36,-.422)],
		[Vector2(-.704,-.371),Vector2(.313,.116),Vector2(.31,-.42),Vector2(.941,.145)],
		[Vector2(-.782,.18),Vector2(-.284,.469),Vector2(-.073,.127),Vector2(-.216,-.406)]]
	var spec:Array=layouts[puzzle%layouts.size()]
	var flip:=Vector2(-1. if puzzle%10>4 else 1.,1. if puzzle%3==0 else -1.)
	for i in 4:
		place([0,1,3,5][i],spec[i]*flip)


func place(i:int,p:Vector2) -> void:
	pos[i]=p
	vel[i]=Vector2.ZERO
	spin[i]=.0
	balls[i]=1
	fall[i]=0.
	hole[i]=-1


func clear(p:Vector2,ignore:=0) -> bool:
	if absf(p.x)>X-R-.015 or absf(p.y)>Z-R-.015:
		return false
	for i in 16:
		if i!=ignore and balls[i] and pos[i].distance_squared_to(p)<D*D*1.04:
			return false
	for spot:Vector2 in POCKETS:
		if p.distance_squared_to(spot)<.0144:
			return false
	return true


func respot(focus:Vector2,ignore:=0) -> Vector2:
	focus=focus.clamp(Vector2(-X+.10,-Z+.10),Vector2(X-.10,Z-.10))
	if clear(focus,ignore):
		return focus
	for radius in range(1,24):
		for j in radius*7:
			var p:=focus+Vector2.from_angle(j*TAU/(radius*7))*D*radius
			if clear(p,ignore):
				return p
	return Vector2.ZERO


func strike(direction:Vector2,speed:float,english:float) -> void:
	if moving or not balls[0]:
		return
	moving=true
	clock=.0
	_left=.0
	_sleep=.0
	first=-1
	rail=false
	tapped=false
	sunk.clear()
	vel[0]=direction.normalized()*clampf(speed,.12,6.25)
	spin[0]=clampf(english,-1.,1.)*speed*.45
	_sound("cue",speed)


func _sound(id:String,speed:float) -> void:
	if speed>.095:
		sounds[id]=maxf(sounds.get(id,.0),speed)


func advance(dt:float) -> void:
	if not moving:
		return
	_left+=dt
	while moving and _left>=STEP:
		_left-=STEP
		_step()


func _step() -> void:
	clock+=STEP
	var awake:=false
	for i in 16:
		if balls[i]==0:
			if fall[i]>.0:
				fall[i]=maxf(.0,fall[i]-STEP)
				awake=true
			continue
		var v:=vel[i]
		var speed:=v.length()
		if speed>.0:
			speed=maxf(.0,speed-STEP*(.36+.318*speed+.039*speed*speed))
			if speed<.013:
				speed=.0
			else:
				awake=true
			v=v.normalized()*speed
			vel[i]=v
			spin[i]=move_toward(spin[i],.0,STEP*.213)
			pos[i]+=v*STEP
			_rail(i)
	if awake:
		for i in 15:
			if balls[i]==0:
				continue
			for j in range(i+1,16):
				if not balls[j]:
					continue
				var d:=pos[j]-pos[i]
				if absf(d.x)>=D or absf(d.y)>=D or d.length_squared()>=D*D:
					continue
				var distance:=d.length()
				var n:=d/distance if distance>.00001 else Vector2.RIGHT
				var correction:=n*((D-distance)*.501+.000001)
				pos[j]+=correction
				pos[i]-=correction
				var closing:=vel[i]-vel[j]
				var vn:=closing.dot(n)
				if vn<=.0:
					continue
				if i==0 and first==-1:
					first=j
				var tangent:=n.orthogonal()
				var slip:=clampf((closing.dot(tangent)+spin[i]+spin[j])*.036,-.046*vn,.046*vn)
				var impulse:=n*(vn*.976)+tangent*slip
				vel[i]-=impulse
				vel[j]+=impulse
				spin[i]-=slip
				spin[j]-=slip
				_sound("clack",vn)
		_sleep=.0
	else:
		_sleep+=STEP
	if _sleep>.074 or clock>10.:
		vel.fill(Vector2.ZERO)
		fall.fill(.0)
		moving=false


func _rail(i:int) -> void:
	var p:=pos[i]
	var q:=p.abs()
	if q.x<X-R-.04 and q.y<Z-R-.04:
		return
	var gap:=q.x>X-MOUTH or q.x<SLOT
	if (q.y>Z-.078 and gap) or (q.x>X-.078 and q.y>Z-MOUTH):
		var which:=(3 if p.y>.0 else 0)+(1 if q.x<.2 else 0 if p.x<.0 else 2)
		var basket:Vector2=POCKETS[which]
		var offset:=basket-p
		var dist:=offset.length()
		if dist<POCKET or q.y>Z+.004 or q.x>X+.004:
			balls[i]=0
			vel[i]=Vector2.ZERO
			spin[i]=.0
			fall[i]=FALL
			hole[i]=which
			sunk.append(i)
			_sound("drop",1.)
			return
		if dist<.081:
			vel[i]+=offset*(STEP*29.)
	if q.x>X-R and q.y<=Z-MOUTH:
		_bounce(i,Vector2(-signf(p.x),0.),q.x-X+R)
	if q.y>Z-R and not gap:
		_bounce(i,Vector2(.0,-signf(p.y)),q.y-Z+R)
	if q.y>Z-MOUTH-.042:
		var sx:=signf(p.x)
		var sy:=signf(p.y)
		if q.x>X-MOUTH-.04:
			_nose(i,Vector2(sx*(X-MOUTH),sy*Z))
			_nose(i,Vector2(sx*X,sy*(Z-MOUTH)))
		elif q.x<SLOT+.04 and sx!=.0:
			_nose(i,Vector2(sx*SLOT,sy*Z))


func _nose(i:int,toe:Vector2) -> void:
	var delta:=pos[i]-toe
	var length:=delta.length()
	if length<R and length>.00001:
		_bounce(i,delta/length,R-length)


func _bounce(i:int,n:Vector2,depth:float) -> void:
	var speed:=-vel[i].dot(n)
	pos[i]+=n*depth
	if speed<=.0:
		return
	var tangent:=n.orthogonal()
	var slip:=clampf((spin[i]-.072*vel[i].dot(tangent))*.24,-.23*speed,.23*speed)
	vel[i]+=n*(speed*1.82)+tangent*slip
	spin[i]-=slip*1.46
	rail=rail or first>=0
	_sound("rubber",speed)


func path(a:Vector2,b:Vector2,ignore1:int,ignore2:int,tolerance:=.0) -> bool:
	var v:=b-a
	if v.length_squared()<.0000001:
		return true
	for k in range(16):
		if k==ignore1 or k==ignore2 or not balls[k]:
			continue
		var nearest:=a+v*clampf((pos[k]-a).dot(v)/v.length_squared(),.0,1.)
		if nearest.distance_squared_to(pos[k])<pow(D+tolerance,2):
			return false
	return true


func guide(start:Vector2,direction:Vector2,ignore:int) -> Dictionary:
	var tx:=(signf(direction.x)*(X-R)-start.x)/direction.x if absf(direction.x)>.0001 else 10.
	var tz:=(signf(direction.y)*(Z-R)-start.y)/direction.y if absf(direction.y)>.0001 else 10.
	var nearest:=maxf(.0,minf(tx,tz))
	var found:=-1
	for j in 16:
		if j==ignore or not balls[j]:
			continue
		var to:=pos[j]-start
		var line:=to.dot(direction)
		var s:=D*D-to.length_squared()+line*line
		if s<=.0 or line<.0:
			continue
		var length:=line-sqrt(s)
		if length>=-.0001 and length<nearest:
			nearest=length
			found=j
	var end:=start+direction*nearest
	var bounce:=Vector2(-direction.x,direction.y) if tx<tz else Vector2(direction.x,-direction.y)
	return {"ball":found,"end":end,"reflection":bounce,"length":nearest}

