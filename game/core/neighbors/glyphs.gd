extends RefCounted

const DARK := Color("#102932")
const GLASS := Color("#0d2832f2")
const CORAL := Color("#ff8066")
const MINT := Color("#6de2cd")
const GOLD := Color("#ffc86b")
const IVORY := Color("#fff3d2")
const MUTE := Color("#afc8c6")
const SHADE := Color("#03131d50")


static func _stroke(c: Control,p: Vector2,r: float,xy: Array,col: Color,width := .148) -> void:
	var points := PackedVector2Array()
	for i in range(0,xy.size(),2):
		points.append(p+Vector2(xy[i],xy[i+1])*r)
	c.draw_polyline(points,col,maxf(1.,r*width),true)


static func _shape(c: Control,p: Vector2,r: float,xy: Array,col: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,xy.size(),2):
		points.append(p+Vector2(xy[i],xy[i+1])*r)
	c.draw_colored_polygon(points,col)


static func symbol(c: Control,p: Vector2,r: float,what: String,col: Color = IVORY) -> void:
	var thick := maxf(1.,r*.153)
	match what:
		"hand","bang":
			for i in 4:
				var x := -.54+i*.293
				var dy := -.641+.192*absf(i-1)
				_stroke(c,p,r,[x,-.01,x,dy],col,.269)
				c.draw_circle(p+Vector2(x,dy)*r,.132*r,col)
			_shape(c,p,r,[-.677,-.155,.482,-.155,.486,.022,.602,-.078,.83,.098,
				.633,.436,.319,.807,-.327,.807,-.663,.369],col)
			_stroke(c,p,r,[.461,-.146,.266,-.306,-.111,-.297],DARK,.076)
			if what=="bang":
				_stroke(c,p,r,[-.866,-.755,-1.106,-1.011],col)
				_stroke(c,p,r,[.574,-.785,.893,-1.094],col)
		"up","down":
			var sign_ := 1 if what=="up" else -1
			_stroke(c,p,r,[-.804,.09*sign_,.0,-.721*sign_,.804,.09*sign_],col,.237)
			_stroke(c,p,r,[.0,-.69*sign_,.0,.777*sign_],col,.242)
		"arrow":
			_stroke(c,p,r,[-.744,.0,.789,.0,.03,-.687],col,.211)
			_stroke(c,p,r,[.787,.0,.03,.688],col,.211)
		"exit","door":
			_stroke(c,p,r,[.07,.77,-.741,.77,-.741,-.772,.09,-.772],col,.195)
			if what=="door":
				_shape(c,p,r,[.082,-.77,.633,-.563,.633,.924,.082,.771],col)
			else:
				_stroke(c,p,r,[-.417,.0,.773,.0,.382,-.419],col,.171)
				_stroke(c,p,r,[.773,.0,.382,.419],col,.171)
		"note":
			for i in 2:
				var q := Vector2(-.499+i*.801,.537-i*.288)
				c.draw_circle(p+q*r,.278*r,col)
			_stroke(c,p,r,[-.296,.524,-.296,-.499,.51,-.762,.51,.305],col,.203)
			_stroke(c,p,r,[-.29,-.229,.497,-.489],col,.137)
		"moon":
			_shape(c,p,r,[.21,-.787,-.234,-.761,-.717,-.387,-.841,.146,-.542,.659,
				-.037,.829,.393,.764,.816,.363,.293,.334,-.104,-.066,-.087,-.413],col)
			c.draw_circle(p+Vector2(.448,-.423)*r,.111*r,col)
		"drop":
			_shape(c,p,r,[.0,-1.,-.568,-.048,-.629,.325,-.384,.721,.0,.883,.442,.688,
				.625,.308,.568,-.045],col)
			c.draw_arc(p+Vector2(.0,.188)*r,r*.386,1.673,3.224,12,DARK,r*.103,true)
		"heart":
			_shape(c,p,r,[.0,-.429,-.221,-.706,-.659,-.673,-.884,-.336,-.777,.115,
				.0,.847,.777,.115,.884,-.336,.659,-.673,.221,-.706],col)
		"paw":
			_shape(c,p,r,[-.67,.446,-.288,-.019,.112,-.017,.589,.366,.601,.722,.344,.808,
				.0,.66,-.359,.812,-.596,.694],col)
			for j in 4:
				c.draw_circle(p+Vector2((j-1.5)*.439,-.567+.251*absf(j-1.5))*r,.207*r,col)
		"cash":
			c.draw_arc(p,r*.785,.0,TAU,30,col,thick,true)
			_stroke(c,p,r,[-.152,.52,-.152,-.424,.198,-.424,.341,-.27,.296,-.061,.153,.0,-.312,.0],col,.122)
			_stroke(c,p,r,[-.32,.238,.224,.238],col,.111)
		"disc":
			c.draw_arc(p,r*.815,.0,TAU,28,col,thick,true)
			c.draw_arc(p,r*.516,.51,1.966,12,col,r*.10,true)
			c.draw_arc(p,r*.516,3.572,5.186,12,col,r*.10,true)
			c.draw_circle(p,.224*r,col)
		"letter":
			_stroke(c,p,r,[-.883,-.581,.883,-.581,.883,.561,-.883,.561,-.883,-.671],col,.172)
			_stroke(c,p,r,[-.86,-.52,.0,.053,.86,-.52],col,.156)
		"tv":
			_stroke(c,p,r,[-.859,-.503,.859,-.503,.859,.611,-.859,.611,-.859,-.581],col,.171)
			c.draw_rect(Rect2(p+Vector2(-.634,-.296)*r,Vector2(.938,.713)*r),col)
			c.draw_circle(p+Vector2(.588,-.109)*r,.103*r,col)
			_stroke(c,p,r,[-.461,-.913,-.098,-.515,.333,-.88],col,.118)
		"jar":
			_stroke(c,p,r,[-.449,-.528,-.625,-.26,-.625,.639,-.45,.772,
				.451,.772,.627,.622,.627,-.26,.45,-.528,-.532,-.528],col)
			_stroke(c,p,r,[-.533,-.791,.533,-.791],col,.231)
			for q: Vector2 in [Vector2(.0,-.149),Vector2(-.226,.321),Vector2(.22,.327)]:
				c.draw_circle(p+q*r,.188*r,col)
		"ear":
			_stroke(c,p,r,[-.33,.614,-.153,.828,.144,.791,.316,.48,.343,.227,.607,-.196,
				.559,-.501,.365,-.775,.071,-.869,-.237,-.834,-.459,-.629,-.562,-.343],col)
			c.draw_arc(p+Vector2(.0,-.276)*r,.293*r,-2.826,.46,13,col,r*.114,true)
			_stroke(c,p,r,[.26,-.162,.028,.15,-.193,.17],col,.126)
		"eye":
			_stroke(c,p,r,[-.916,.0,-.514,-.424,.0,-.623,.514,-.424,.916,.0,
				.514,.424,.0,.623,-.514,.424,-.916,.0,-.819,-.102],col)
			c.draw_circle(p,r*.334,col)
		"pause":
			for i in [-1,1]:
				_stroke(c,p,r,[i*.287,-.66,i*.287,.682],col,.302)
		"fast":
			_stroke(c,p,r,[-.741,-.63,-.139,.0,-.741,.629],col,.213)
			_stroke(c,p,r,[-.006,-.63,.598,.0,-.006,.629],col,.213)
		"cross":
			_stroke(c,p,r,[-.583,-.583,.583,.583],col,.227)
			_stroke(c,p,r,[.583,-.583,-.583,.583],col,.227)
		"check":
			_stroke(c,p,r,[-.739,.017,-.192,.571,.79,-.596],col,.237)
		_:
			var a := PackedVector2Array()
			for i in 10:
				a.append(p+Vector2.from_angle(i*PI*.2-PI*.5)*r*(.962 if i%2==0 else .434))
			c.draw_colored_polygon(a,col)

