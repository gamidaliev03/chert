extends RefCounted

const Builder := preload("res://world/brod/block_mesh.gd")
const CREME := Color("#d3cbb9")
const IRON := Color("#687779")
const WALLS := [
	Color("#cec6b3"), Color("#c7aa98"), Color("#a2afa0"),
	Color("#a7b4b8"), Color("#bbb9b0"), Color("#b39d93"),
]
const ROOFS := [Color("#666f6c"), Color("#6a7f85"), Color("#835f56")]
const OLD_BRICK := Color("#be9b91")
const FOUNDATION := Color("#b7b1a5")
const WHITE := Color.WHITE

static func building(b: Builder, p: Dictionary) -> void:
	var w: float = p.w
	var d: float = p.d
	var h: float = p.floors * 2.86 + .55
	var style: int = p.style
	var seed: int = p.seed
	var wall: Color = WALLS[seed % WALLS.size()]
	var tile: int = [1,2,3,1,0][style]
	if style == 3:
		wall = OLD_BRICK
	var depth: float = p.base - p.low + .25
	var gap := 4.6 if p.arch else 0.0
	for side: int in [-1,1] if gap > 0.0 else [0]:
		var bulk := (w-gap)*.5 if gap>0.0 else w
		var mid := side*(gap+bulk)*.5
		b.box(Vector3(mid,-depth*.5,0),Vector3(bulk,depth,d),27,FOUNDATION,2.1,true)
		b.box(Vector3(mid,h*.5,0),Vector3(bulk,h,d),tile,wall,1.45 if tile==1 else 2.85,true)
	if gap>0.0:
		b.box(Vector3(0,(h+4.05)*.5,0),Vector3(gap,h-4.05,d),tile,wall,2.85,true)
		_arch(b,gap,d,wall)
	b.box(Vector3(0,h+.10,0),Vector3(w+.48,.22,d+.48),4,ROOFS[seed%3])
	if style in [0,2]:
		_roof(b,w,d,h+.18,2.25 if style==0 else 2.85,seed)
	elif style==3:
		for bay in range(3):
			var span := w/3.0
			var x := -w*.5 + span*(bay+.5)
			_saw(b,x,span,d,h+.19)
	else:
		b.box(Vector3(-w*.22,h+.6,0),Vector3(3.1,1.,2.3),4,IRON)
	for front: int in [-1,1]:
		var z := front*(d*.5+.044)
		var bays := maxi(3,floori(w/(4.1 if style==3 else 3.25)))
		for floor_index in range(int(p.floors)):
			for bay in range(bays):
				var x := -w*.5+(bay+.5)*w/bays
				if gap>0.0 and absf(x)<gap*.5+.9 and floor_index<2:
					continue
				if floor_index==0 and bay==1:
					var entry_y: float=p.entrances[0 if front==-1 else 1]
					b.panel(x,entry_y,z,1.36,2.18,9,WHITE,front)
					b.box(Vector3(x,entry_y+.04,z+front*.25),Vector3(1.75,.13,.66),2,CREME)
					b.box(Vector3(x,entry_y+2.38,z+front*.48),Vector3(2.15,.13,1.05),4,ROOFS[seed%3])
					continue
				if floor_index==0 and front==-1 and style in [0,4] and bay>1 and ((bay+seed)%4)<2:
					b.panel(x,.37,z,2.55,1.96,7,Color("#9faeaa"),front,.30)
					for stripe in 6:
						var u:=x-1.38+stripe*.46
						var cloth:=CREME if stripe%2==0 else Color("#976a5b")
						b.quad(Vector3(u,2.60,z),Vector3(u+.46,2.60,z),Vector3(u+.46,2.28,z-.77),Vector3(u,2.28,z-.77),Vector3(0,.77,-.32),0,Vector2.ONE,cloth)
					continue
				var window: int = 7 if style==3 else [5,6,10][posmod(seed+bay+floor_index*7,3)]
				var lit := .42+.5*float(posmod(seed*7+bay*13+floor_index*11,9))/9.0 if (seed+bay*3+floor_index)%5<2 else 0.
				var sill := .82 + floor_index*2.86
				b.panel(x,sill,z,2.80 if style==3 else 1.65,1.66,window,WHITE,front,lit)
				if style==1 and front==-1 and floor_index>0 and (bay+seed)%3==0:
					b.box(Vector3(x,sill-.09,z-.46),Vector3(2.22,.16,1.02),2,CREME)
					b.box(Vector3(x,sill+.37,z-.92),Vector3(2.19,.76,.11),4,IRON)
				elif style in [0,2] and front==-1:
					b.box(Vector3(x,sill+1.72,z-.07),Vector3(1.96,.13,.22),3,CREME)
		if depth>.82:
			for vent in range(1,maxi(2,floori(w/5.))):
				var vx: float=-w*.5+vent*5.1
				if absf(vx)>gap*.5+1. and absf(vx)<w*.5-1.:
					b.panel(vx,-.65,z,1.08,.41,28,WHITE,front)
		if style==0:
			b.box(Vector3(0,h-.27,z),Vector3(w+.20,.17,.32),0,CREME)
	if style==4:
		# A stepped, plaster street corner marks the cooperative buildings.
		b.box(Vector3(w*.29,h+.67,-d*.39),Vector3(w*.31,1.12,d*.25),0,wall)
		b.box(Vector3(w*.29,h+1.31,-d*.39),Vector3(w*.23,.38,d*.21),4,CREME)
		b.box(Vector3(-w*.22,2.63,-d*.5-.60),Vector3(w*.51,.22,1.36),4,ROOFS[seed%3])
	if style==3:
		b.panel(w*.30,.08,-d*.5-.09,3.35,2.65,8,IRON)
		b.box(Vector3(-w*.39,h+2.75,d*.27),Vector3(1.05,5.5,1.05),1,wall)
		b.box(Vector3(-w*.39,h+5.47,d*.27),Vector3(1.25,.22,1.25),2,CREME)
	if style in [0,3,4]:
		var sign: int = 20 if style==3 else 16+seed%8
		b.panel(-w*.29,2.47,-d*.5-.14,4.65,.98,sign,WHITE)
	# Both gables have windows; the tall side walls face the pedestrian shortcuts.
	var basis := b.rotation
	for face: int in [-1,1]:
		b.rotation = basis * Basis(Vector3.UP,face * PI*.5)
		for floor_index in int(p.floors):
			for k: int in [-1,1]:
				b.panel(k*d*.23,.88+floor_index*2.86,-w*.5-.045,1.48,1.55,6,WHITE,-1,.42 if seed%4==1 else 0.0)
	b.rotation = basis

static func _arch(b: Builder, gap: float, d: float, tint: Color) -> void:
	var radius := gap*.5
	for i in range(10):
		var a := PI*i/10
		var c := PI*(i+1)/10
		var left := Vector2(-cos(a)*radius,2.55+sin(a)*1.50)
		var right := Vector2(-cos(c)*radius,2.55+sin(c)*1.50)
		for side: int in [-1,1]:
			var z := side*(d*.5+.012)
			var normal := Vector3(0,0,side)
			b.quad(Vector3(left.x,left.y,z),Vector3(right.x,right.y,z),Vector3(right.x,4.08,z),Vector3(left.x,4.08,z),normal,1,Vector2.ONE,tint)
			b.quad(Vector3(left.x,left.y,z+side*.06),Vector3(right.x,right.y,z+side*.06),Vector3(right.x*1.11,right.y+.22,z+side*.06),Vector3(left.x*1.11,left.y+.22,z+side*.06),normal,0,Vector2.ONE,CREME)
		b.quad(Vector3(left.x,left.y,-d*.5),Vector3(right.x,right.y,-d*.5),Vector3(right.x,right.y,d*.5),Vector3(left.x,left.y,d*.5),Vector3(0,-1,0),1,Vector2(1.,d*.48),tint.darkened(.2))

static func _roof(b: Builder,w: float,d: float,h: float,peak: float,seed: int) -> void:
	var half_w := w*.5+.36
	var half_d := d*.5+.38
	for side: int in [-1,1]:
		var z := side*half_d
		b.quad(Vector3(-half_w,h,z),Vector3(half_w,h,z),Vector3(half_w-1.5,h+peak,0),Vector3(-half_w+1.5,h+peak,0),Vector3(0,half_d,side*peak),12,Vector2(w*.37,d*.4),ROOFS[seed%3])
		b.quad(Vector3(side*half_w,h,-half_d),Vector3(side*half_w,h,half_d),Vector3(side*(half_w-1.5),h+peak,0),Vector3(side*(half_w-1.5),h+peak,0),Vector3(side*peak,1.5,0),12,Vector2(d*.5,1.),ROOFS[seed%3])
	b.box(Vector3(w*.27,h+peak+.27,.05),Vector3(.7,1.45,.73),1,Color("#bd9b84"))

static func _saw(b: Builder,x: float,span: float,d: float,h: float) -> void:
	var a := x-span*.5
	var c := x+span*.5
	b.quad(Vector3(a,h,-d*.5),Vector3(c,h+1.78,-d*.5),Vector3(c,h+1.78,d*.5),Vector3(a,h,d*.5),Vector3(-1.78,span,0),4,Vector2(span*.5,d*.5),IRON)
	b.quad(Vector3(c,h,d*.5),Vector3(c,h,-d*.5),Vector3(c,h+1.78,-d*.5),Vector3(c,h+1.78,d*.5),Vector3.RIGHT,7,Vector2(d*.38,1.),WHITE)
	for side: int in [-1,1]:
		b.quad(Vector3(a,h,side*d*.5),Vector3(c,h,side*d*.5),Vector3(c,h+1.78,side*d*.5),Vector3(c,h+1.78,side*d*.5),Vector3(0,0,side),1,Vector2(2.,1.),CREME)
