extends RefCounted
## The shopping district is built around three different scales: shop
## thresholds and windows, upper storeys, and a much cheaper back street.
const A:=preload("atelier.gd")
const Kit:=A.Kit
const Road:=A.Road
const Walk:=preload("ribbons.gd")
const TENEMENTS:=[
	Color("#dc8768"),Color("#f4bf78"),Color("#82b8b0"),Color("#f6d4aa"),
	Color("#d97c89"),Color("#699ac0"),Color("#cc8761"),Color("#d1d09b")
]
const ROOFS:=[Color("#984635"),Color("#894521"),Color("#366577"),Color("#c14f39")]
const SIGNAGE:=["ПИРОГИ","ЦВЕТЫ","ЛОМБАРД","АПТЕКА","КИНО","КОФЕ","ОБУВЬ","СЫРЫ"]
const SIGN_TINT:=[A.VERMILION,A.ROSE,A.INK,Color("#337e4b"),A.VERMILION,A.PETROL,A.SKY,Color("#9f533c")]
const GLASS:=Color("#315767")
const WHITE:=Color("#ffeccb")
const CREAM:=Color("#ffe2bc")
const STEEL_GREY:=Color("#819899")
const SLAB:=Color("#cda592")
const FRAME:=Color("#613828")
const DIM:=Color("#6a6b69")
const LIME:=Color("#a6c242")
const GAP:=[[-1,37.,50.], [1,57.,74.], [-1,141.,155.], [1,204.,217.],
	[-1,256.,282.], [1,327.,347.], [-1,811.,834.], [1,866.,876.], [-1,950.,963.]]
var stock:A
var road:Road
var second_hand:Node3D
var _rng:=RandomNumberGenerator.new()


func build(store:A) -> void:
	stock=store
	road=store.road
	_rng.seed=621542
	for i in TENEMENTS.size():
		_house(i)
	for i in 3:
		_block(i)
	_mall()
	_market()
	for side:int in [-1,1]:
		_terrace(side,-18. if side<0 else 41.,393.)
		_terrace(side,715.,1161.)
		_background(side)


func _house(index:int) -> void:
	var b:=Kit.new()
	var detail:=Kit.new()
	var tone:Color=TENEMENTS[index]
	var shop:Color=SIGN_TINT[index]
	var brick:=index==3 or index==6
	var count:int=[3,4,2,3,2,4,3,3][index]
	var roofline:=4.43+count*3.23
	var box_width:=12.12
	var half:=box_width*.5
	b.box(Vector3(.0,(roofline-1.3)*.5,-5.23),Vector3(box_width,roofline+1.3,10.35),
			Kit.BRICK if brick else Kit.PLASTER,Color("#ffead9") if brick else tone)
	b.box(Vector3(.0,.116,-5.206),Vector3(box_width+.147,1.33,10.65),Kit.PLASTER,SLAB)
	b.box(Vector3(.0,2.13,-.054),Vector3(box_width+.05,3.89,.31),Kit.PLASTER,tone.darkened(.25))
	b.box(Vector3(.0,3.656,.039),Vector3(box_width+.22,.824,.37),Kit.SOLID,shop)
	b.box(Vector3(.0,4.119,-5.122),Vector3(box_width+.421,.228,11.026),Kit.PLASTER,CREAM)
	b.box(Vector3(.0,4.279,-5.122),Vector3(box_width+.27,.097,10.832),Kit.PLASTER,tone.darkened(.14))
	var door:=-1.479 if index%2==0 else 1.48
	for column in 4:
		var x:=(column-1.5)*2.941
		var entry:=absf(x-door)<.1
		var height:=2.765 if entry else 2.31
		var level:=.179 if entry else .593
		var w:=2.654
		b.box(Vector3(x,level+.5*height,.143),Vector3(w+.095,height+.126,.156),Kit.METAL,FRAME)
		var tile:=Kit.SHOP if (column+index)%3!=0 else Kit.FLAT
		if index==2 and column==0:
			tile=Kit.GARAGE
		b.panel(x,level,.243,w,height,tile,Color("#bfdce0") if entry else Color("#fcf5df"),1,.913)
		if not entry and (index+column)%2==0:
			detail.box(Vector3(x+.489,1.612,.322),Vector3(.795,1.106,.042),Kit.SOLID,shop)
			detail.box(Vector3(x+.489,1.989,.35),Vector3(.691,.081,.012),Kit.SOLID,A.GOLD)
			detail.oval(Vector3(x+.489,1.547,.354),Vector3(.272,.279,.041),A.MILK,Kit.SOLID,9)
			detail.oval(Vector3(x+.489,1.547,.378),Vector3(.212,.223,.036),A.PALETTE[(index+3)%6],Kit.BLOOM,8)
		detail.box(Vector3(x,level+height*.5,.257),Vector3(.056,height,.077),Kit.METAL,GLASS)
		detail.box(Vector3(x,level+height*.833,.257),Vector3(w,.051,.081),Kit.SOLID,WHITE)
		if entry:
			detail.box(Vector3(x,.112,.518),Vector3(2.73,.201,.852),Kit.PLASTER,SLAB)
			for dir:int in [-1,1]:
				detail.rod(Vector3(x+.106*dir,.982,.347),Vector3(x+.106*dir,1.429,.347),.025,CREAM,Kit.METAL,6)
		elif index%3==1:
			detail.box(Vector3(x,.604,.292),Vector3(w+.08,.161,.28),Kit.PLASTER,CREAM)
	if index%3!=1:
		for side:int in [-1,1]:
			detail.canopy(Vector3(2.933*side,3.126,.227),5.63,1.44,shop,.438)
			detail.rod(Vector3(side*5.57,2.132,.25),Vector3(side*5.57,2.703,1.597),.028,A.INK,Kit.METAL,6)
	else:
		detail.box(Vector3(.0,3.147,.966),Vector3(11.76,.149,1.477),Kit.METAL,shop)
		for j in 4:
			detail.box(Vector3((j-1.5)*2.885,3.066,1.172),Vector3(1.021,.054,.243),Kit.BULB,A.GOLD)
	for side:int in [-1,1]:
		b.frame(Vector3.ZERO)
		b.box(Vector3(side*(half-.223),2.117,.151),Vector3(.342,4.313,.402),Kit.PLASTER,CREAM)
		b.box(Vector3(side*(half-.223),.45,.176),Vector3(.477,.937,.491),Kit.PLASTER,SLAB)
		b.box(Vector3(side*(half-.274),roofline*.5+2.1,.037),Vector3(.38,roofline-4.15,.249),Kit.PLASTER,tone.lightened(.31))
		detail.rod(Vector3((half-.546)*side,.4,.27),Vector3((half-.546)*side,roofline,.27),.044,DIM,Kit.METAL,7)
		for floor in count:
			for j in 3:
				var wall:Vector3=Vector3(half*side,5.147+floor*3.23,-2.05-j*3.01)
				b.frame(wall,side*PI*.5)
				b.panel(.0,.0,.021,1.46,1.859,Kit.FLAT,WHITE,1,.42)
				b.box(Vector3(.0,-.062,.04),Vector3(1.8,.093,.229),Kit.PLASTER,CREAM)
	b.frame(Vector3.ZERO)
	for floor in count:
		var y:=4.906+floor*3.23
		for j in 4:
			var x:=(j-1.5)*2.834
			var balcony:=(index+floor*3+j)%5==1 or (floor==0 and j==2)
			_window(b,detail,x,y,index,balcony,floor)
		if floor==0 or index%2==0:
			b.box(Vector3(.0,y+2.761,.046),Vector3(box_width+.087,.082,.179),Kit.PLASTER,tone.lightened(.34))
	_roof(b,roofline,ROOFS[index%4],index)
	stock.publish("House%d"%index,b)
	stock.publish("Shop%d"%index,detail)


func _window(b:Kit,trim:Kit,x:float,y:float,i:int,terrace:bool,floor:int) -> void:
	var top:=y+2.219
	var base:=y-.021 if terrace else y+.224
	var w:=1.583 if (i+floor)%3!=1 else 1.772
	var bright:=.18+float(posmod(i+floor+int(absf(x*3.)),5))*.18
	b.box(Vector3(x,(top+base)*.5,.001),Vector3(w+.253,top-base+.224,.157),Kit.PLASTER,CREAM)
	b.panel(x,base,.101,w,top-base,Kit.FLAT,WHITE,1,bright)
	b.box(Vector3(x,base-.068,.092),Vector3(w+.411,.144,.286),Kit.PLASTER,WHITE)
	trim.box(Vector3(x,top+.149,.117),Vector3(w+.315,.127,.231),Kit.PLASTER,WHITE)
	if terrace:
		b.box(Vector3(x,base-.156,.47),Vector3(2.344,.148,1.113),Kit.PLASTER,SLAB)
		b.box(Vector3(x,base+.461,.99),Vector3(2.237,.924,.075),Kit.METAL,A.INK.lightened(.155))
		trim.box(Vector3(x,base+.442,1.032),Vector3(2.149,.74,.051),Kit.PLASTER,TENEMENTS[(i+2)%8].darkened(.292))
		trim.box(Vector3(x,base+.937,.982),Vector3(2.291,.077,.091),Kit.METAL,FRAME)
		for j in 8:
			trim.box(Vector3(x+(j-3.5)*.282,base+.43,1.077),Vector3(.034,.896,.032),Kit.METAL,A.INK)
		for side:int in [-1,1]:
			trim.box(Vector3(x+side*1.082,base+.41,.552),Vector3(.07,.903,.854),Kit.METAL,DIM)
		trim.box(Vector3(x,base+.822,1.176),Vector3(1.42,.243,.274),Kit.TIMBER,Color("#a65032"))
		for j in 8:
			var q:=Vector3(x+(j-3.5)*.179,base+.993+.039*sin(j*2.3),1.186)
			trim.oval(q,Vector3(.154,.116,.13),A.LEAF,Kit.FOLIAGE)
			trim.oval(q+Vector3(.0,.052,.069),Vector3.ONE*.076,[A.ROSE,A.WHITE,A.GOLD][(j+floor)%3],Kit.BLOOM)
	elif (i+floor)%2==0:
		for side:int in [-1,1]:
			var col:=A.PETROL.darkened(.49) if i%2==0 else FRAME
			trim.box(Vector3(x+side*(w*.5+.378),.5*(base+top),.022),Vector3(.425,top-base,.174),Kit.TIMBER,col)
			for dy in [-.62,.62]:
				trim.box(Vector3(x+side*(w*.5+.378),.5*(base+top)+dy,.123),Vector3(.39,.076,.041),Kit.METAL,A.INK)
	elif x>2.:
		trim.box(Vector3(x+.318,base-.316,.23),Vector3(.898,.474,.477),Kit.METAL,SLAB)
		trim.rod(Vector3(x+.169,base-.316,.447),Vector3(x+.169,base-.316,.494),.173,DIM,Kit.METAL,9)


func _roof(b:Kit,y:float,tint:Color,index:int) -> void:
	b.box(Vector3(.0,y,-5.216),Vector3(12.51,.249,10.841),Kit.PLASTER,WHITE)
	b.box(Vector3(.0,y+.213,-5.216),Vector3(12.72,.191,11.088),Kit.TIMBER,FRAME)
	var rise:=.418 if index%3==1 else 1.776
	for side:int in [-1,1]:
		var a:=Vector3(-6.34,y+.308,-5.216+side*5.72)
		var z:=Vector3(-5.49,y+rise,-5.216)
		var n:=Vector3(.0,1.,side*.32)
		b.quad(a,a+Vector3.RIGHT*12.68,z+Vector3.RIGHT*10.98,z,n,12,Vector2(4.9,2.647),tint.lightened(.24))
		b.quad(Vector3(side*6.34,a.y,-10.936),Vector3(side*6.34,a.y,.504),
				Vector3(side*5.49,z.y,-5.216),Vector3(side*5.49,z.y,-5.216),
				Vector3.RIGHT*side,12,Vector2(4.3,2.14),tint)
	b.box(Vector3((index%4-1.5)*2.016,y+.978,-3.561),Vector3(.728,2.26,.664),Kit.BRICK,WHITE)
	b.box(Vector3((index%4-1.5)*2.016,y+2.118,-3.561),Vector3(1.008,.139,.916),Kit.METAL,DIM)
	if index%2==0:
		b.rod(Vector3(3.63,y,-6.51),Vector3(3.63,y+4.85,-6.51),.035,DIM,Kit.METAL,6)
		b.beam(Vector3(2.78,y+4.458,-6.51),Vector3(4.456,y+4.458,-6.51),.036,DIM)


func _terrace(side:int,a:float,z:float) -> void:
	var s:=a
	var i:=0
	var basis:=Kit.new()
	while s<z:
		var id:=posmod(i*3+side*2+(1 if a<.0 else 4),8)
		var gap:=false
		for entry:Array in GAP:
			if entry[0]==side and s>entry[1] and s<entry[2]:
				gap=true
				break
		if s>846. and s<874.:
			gap=true
		var width:=_rng.randf_range(.972,1.015)
		var h:=_rng.randf_range(.928,1.063)
		var x:=side*(road.width(s)+(8.31 if s>925. else 5.94)+_rng.randf_range(-.243,.349))
		var angle:=-side*PI*.5
		if not gap:
			var pose:=Vector3(width,h,1.)
			stock.place("House%d"%id,s,x,Walk.WALK,angle,pose,A.FACADE)
			stock.place("Shop%d"%id,s,x,Walk.WALK,angle,pose,A.DETAIL)
			basis.frame(road.pos(s,x,Walk.WALK),-road.heading(s)+angle)
			stock.text(stock.group(s,A.DETAIL),basis,Vector3(.0,3.657*h,.247),
					SIGNAGE[id],.491*h,WHITE,.0,49.)
		var curve:=(road.heading(s+1.)-road.heading(s-1.))*.5
		s+=(12.08*width+.264)/clampf(1.-curve*x,.646,1.36)
		i+=1
	basis.finish(stock.host,stock.paint)


func _block(v:int) -> void:
	var b:=Kit.new()
	var h:=15.+v*5.4
	var tint:Color=[Color("#ae776a"),Color("#ecad76"),Color("#6a92a8")][v]
	b.box(Vector3(.0,h*.5-2.,-6.04),Vector3(19.12,h+4.,12.),Kit.PLASTER,tint)
	b.box(Vector3(.0,h+.191,-6.072),Vector3(19.36,.537,12.33),Kit.PLASTER,WHITE)
	b.box(Vector3(-3.81,h+.752,-5.728),Vector3(4.62,1.55,3.834),Kit.PLASTER,tint.darkened(.21))
	for j in 5+v*2:
		for i in 7:
			var x:=(i-3)*2.644
			var y:=1.087+j*2.715
			b.panel(x,y,.023,1.483,1.59,Kit.FLAT,WHITE,1,.2+float((i+j)%3)*.25)
		b.box(Vector3(.0,.49+j*2.715,.031),Vector3(18.916,.159,.189),Kit.PLASTER,tint.lightened(.29))
	for side:int in [-1,1]:
		b.frame(Vector3(9.58*side,.0,-6.04),PI*.5*side)
		for j in 4+v*2:
			for i in 3:
				b.panel((i-1)*3.,2.21+j*2.715,.0,1.38,1.7,Kit.FLAT,WHITE,1,.32)
	stock.publish("Distant%d"%v,b)


func _background(side:int) -> void:
	var s:=-37.
	var i:=0
	while s<Road.END:
		var x:=_rng.randf_range(33.,47.)*side
		var open_port:=s>382. and s<708.
		if not open_port:
			var h:=_rng.randf_range(.57,1.35)
			stock.place("Distant%d"%posmod(i*2+side,3),s,x,-1.2,-side*PI*.5+_rng.randf_range(-.19,.19),
				Vector3(_rng.randf_range(.79,1.361),h,1.14),A.FAR)
		s+=_rng.randf_range(19.,24.)
		i+=1


func _mall() -> void:
	var b:=Kit.new()
	var parent:=stock.group(.0,A.FACADE)
	# The same teal and red shop with a yellow metal staircase as the square.
	for front:int in 2:
		var position:=road.pos(-29.) if front==0 else road.pos(2.,15.64)
		var rotation:=PI if front==0 else -PI*.5
		var span:=40. if front==0 else 55.
		var bays:=10 if front==0 else 14
		var w:=span/bays
		b.frame(position,rotation)
		b.box(Vector3(.0,5.42,-6.),Vector3(span,11.4,12.),Kit.PLASTER,A.PETROL.darkened(.34))
		b.box(Vector3(.0,5.83,-.14),Vector3(span+.476,1.734,.678),Kit.METAL,A.VERMILION)
		b.box(Vector3(.0,6.76,.076),Vector3(span+.115,.118,.283),Kit.BULB,A.GOLD)
		b.box(Vector3(.0,10.97,-4.96),Vector3(span+.51,.449,11.75),Kit.METAL,A.PETROL)
		b.box(Vector3(.0,11.143,-4.878),Vector3(span+.635,.102,11.849),Kit.BULB,A.MILK)
		for i in bays:
			var x:=(i-(bays-1.)*.5)*w
			b.panel(x,7.113,.052,w-.243,3.315,Kit.FLAT,Color("#c4eaff"),1,.476)
			b.panel(x,.173,.119,w-.268,3.386,Kit.SHOP if i%3!=1 else Kit.FLAT,WHITE,1,.864)
			if i%4==2:
				b.panel(x,.292,.249,w-.46,2.774,Kit.GARAGE,WHITE,1,.5)
				b.box(Vector3(x,1.686,.281),Vector3(.072,2.813,.055),Kit.METAL,A.PETROL)
				b.box(Vector3(x,1.531,.283),Vector3(w-.326,.228,.061),Kit.SOLID,A.PETROL)
			b.box(Vector3(x-.5*w,5.368,.112),Vector3(.163,10.782,.377),Kit.METAL,STEEL_GREY)
			b.box(Vector3(x,1.846,.187),Vector3(.063,3.46,.088),Kit.METAL,A.INK)
			b.box(Vector3(x,2.681,.21),Vector3(w-.09,.079,.067),Kit.METAL,A.INK)
			b.box(Vector3(x,3.678,.352),Vector3(w-.026,.205,.921),Kit.METAL,A.INK)
			b.box(Vector3(x,3.906,.195),Vector3(w-.053,.782,.499),Kit.PLASTER,A.PETROL)
			b.canopy(Vector3(x,3.76,.474),w-.284,1.741,A.GOLD if i%3 else A.VERMILION,.549)
			if i%3==0 and i<bays-1:
				stock.text(parent,b,Vector3(x,3.98,.459),["ПОДАРКИ","СЫРЫ","ТОВАРЫ","КАССА","ПЕКАРНЯ"][i/3],.293)
			b.box(Vector3(x,9.141,.089),Vector3(w-.094,.101,.17),Kit.METAL,STEEL_GREY)
			if i%4==1:
				b.box(Vector3(x,8.754,.164),Vector3(2.174,3.987,.209),Kit.SOLID,A.PETROL)
				b.box(Vector3(x,8.88,.291),Vector3(1.928,3.328,.067),Kit.SOLID,A.ROSE)
				stock.text(parent,b,Vector3(x,9.31,.352),"−50",.777)
				stock.text(parent,b,Vector3(x,8.331,.353),"%",.63,A.GOLD)
		for side:int in [-1,1]:
			var title:="ТЦ  САМОБРАНКА"
			if side==1:
				title="ДО  23:00" if front==0 else "ФУДКОРТ"
			var x:=side*span*.255
			stock.text(parent,b,Vector3(x,5.907,.34),title,.971,A.WHITE,.0,96.,2)
			b.box(Vector3(x,4.858,.126),Vector3(span*.394,.103,.42),Kit.METAL,A.MILK)
		# Yellow mesh stair and landing outside the food court, seen emerging
		# onto Sadovaya and in the rear-view mirror.
		if front==1:
			b.box(Vector3(-9.1,4.446,1.881),Vector3(12.2,.351,3.7),Kit.METAL,A.INK)
			for step in 18:
				var x:=-3.24+(step+.5)*.332
				var y:=4.53-step*.245
				b.box(Vector3(x,y,2.754),Vector3(.353,.081,1.605),Kit.METAL,STEEL_GREY)
				for z in [2.,3.51]:
					if step%3==0:
						b.rod(Vector3(x,y,z),Vector3(x,y+1.188,z),.042,A.GOLD,Kit.METAL,6)
			for z in [2.,3.51]:
				var a:=Vector3(-3.187,4.427,z)
				var target:=Vector3(2.773,.08,z)
				b.beam(a,target,.13,A.INK)
				b.beam(a+Vector3.UP*1.239,target+Vector3.UP*1.239,.069,A.GOLD)
			for i in 4:
				b.box(Vector3(-15.+i*3.79,2.12,3.33),Vector3(.198,4.45,.238),Kit.METAL,A.INK)
	b.frame(road.pos(-27.),PI)
	for i in 7:
		b.box(Vector3(.0,.081+.025*i,-.329*i),Vector3(16.,.146,.37),Kit.PLASTER,CREAM)
	b.finish(parent,stock.paint)


func _market() -> void:
	var b:=Kit.new()
	var parent:=stock.group(1156.,A.FAR)
	b.frame(road.pos(1186.),.0)
	for side:int in [-1,1]:
		var x:=side*15.88
		b.box(Vector3(x,4.3,-6.),Vector3(23.7,9.64,11.93),Kit.BRICK,WHITE)
		b.box(Vector3(x,9.286,-5.488),Vector3(24.11,.417,12.989),Kit.PLASTER,CREAM)
		b.box(Vector3(x,9.754,-5.438),Vector3(24.33,.553,12.879),Kit.METAL,A.PETROL)
		b.box(Vector3(x,3.921,.029),Vector3(23.903,.419,.81),Kit.PLASTER,WHITE)
		for i in 6:
			var col:=side*(6.4+i*3.801)
			b.panel(col,.118,.097,3.153,3.58,Kit.SHOP,WHITE,1,.76)
			b.panel(col,4.289,.119,2.671,3.768,42,WHITE,1,.729)
			b.canopy(Vector3(col,3.54,.307),3.632,2.04,A.PETROL if i%2==0 else A.VERMILION,.594)
			b.box(Vector3(col-1.836,4.312,.132),Vector3(.296,8.82,.399),Kit.PLASTER,WHITE)
			b.box(Vector3(col-1.838,.68,.149),Vector3(.534,1.23,.584),Kit.PLASTER,SLAB)
		b.box(Vector3(x,8.163,.15),Vector3(16.183,1.726,.411),Kit.SOLID,A.PETROL)
		stock.text(parent,b,Vector3(x,8.174,.388),"САДОВЫЙ  РЫНОК",1.039,A.WHITE,.0,119.)
	b.box(Vector3(.0,7.35,-4.602),Vector3(9.102,15.761,10.287),Kit.PLASTER,Color("#d8794a"))
	for i in [-1,1]:
		b.box(Vector3(4.088*i,8.013,.653),Vector3(.58,16.401,.532),Kit.PLASTER,CREAM)
	b.box(Vector3(.0,3.478,.686),Vector3(6.471,7.023,.348),Kit.SOLID,A.INK)
	for j in 2:
		b.panel((j-.5)*2.943,.198,.91,2.829,5.965,Kit.SHOP,WHITE,1,.936)
	b.box(Vector3(.0,7.089,.827),Vector3(7.312,.669,1.601),Kit.PLASTER,WHITE)
	stock.text(parent,b,Vector3(.0,7.084,1.673),"ГЛАВНЫЙ ВХОД",.374,A.INK,.0,72.)
	var center:=Vector3(.0,11.447,.799)
	b.rod(center-Vector3.BACK*.231,center+Vector3.BACK*.111,3.096,A.INK,Kit.METAL,36)
	b.rod(center+Vector3.BACK*.102,center+Vector3.BACK*.196,2.838,A.GOLD,Kit.METAL,36)
	b.rod(center+Vector3.BACK*.204,center+Vector3.BACK*.237,2.628,A.MILK,Kit.BULB,36)
	for i in 12:
		var ray:=Vector3(sin(TAU*i/12.),cos(TAU*i/12.),.0)
		b.beam(center+ray*2.081+Vector3.BACK*.256,center+ray*2.513+Vector3.BACK*.256,.157,A.INK)
	second_hand=Node3D.new()
	second_hand.name="Seconds"
	second_hand.position=b.world(center+Vector3.BACK*.399)
	parent.add_child(second_hand)
	var moving:=Kit.new()
	moving.box(Vector3(.0,.775,.0),Vector3(.087,2.94,.046),Kit.METAL,A.VERMILION)
	moving.finish(second_hand,stock.paint)
	var hand:=center+Vector3.BACK*.296
	b.beam(hand,hand+Vector3(1.391,.661,.0),.211,A.INK)
	b.beam(hand,hand+Vector3(-.612,1.969,.0),.163,A.INK)
	b.oval(hand+Vector3.BACK*.167,Vector3(.302,.302,.123),A.VERMILION,Kit.METAL,10)
	for i in 3:
		b.box(Vector3(.0,15.479+i*.239,-4.532),Vector3(9.41+i*.374,.241,11.167+i*.441),Kit.PLASTER,WHITE if i%2==0 else SLAB)
	var roof:=Vector3(.0,16.203,-4.532)
	b.rod(roof,roof+Vector3.UP*4.947,6.361,A.PETROL,Kit.METAL,8,1.134)
	b.rod(roof+Vector3.UP*4.947,roof+Vector3.UP*6.348,1.143,A.BRASS,Kit.METAL,8,.069)
	b.oval(roof+Vector3.UP*6.357,Vector3.ONE*.32,A.GOLD,Kit.BULB,10)
	b.rod(roof+Vector3.UP*6.357,roof+Vector3.UP*8.696,.067,A.INK,Kit.METAL)
	b.box(roof+Vector3(1.264,7.991,.0),Vector3(2.557,1.327,.075),Kit.SOLID,A.VERMILION)
	b.finish(parent,stock.paint)


func advance(seconds:float) -> void:
	second_hand.rotation.z=-TAU*seconds/60.

