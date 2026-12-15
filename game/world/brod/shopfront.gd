extends RefCounted

## Paint on the activity rooms. The venue controller owns hinges, timetables,
## prices and all the clearances around the individual game tables.
const Kit := preload("res://world/brod/urban_mesh.gd")
const EXTERIORS := ["#e8c586","#abcead","#9fc6cd","#e8a876","#e3aea6","#f3d59e"]
const COLOURS := {"photo":2,"cinema":1,"sauna":4,"karaoke":3,"concert":0,
	"gym":2,"dance":1,"bowling":5,"fair":0,"board_game":3,"table_tennis":5}
const ACCENTS := ["#106959","#9f3d32","#2a627f","#a7402d","#614978","#2b6270"]
const TRIM := Color("#fff0cf")
const WOOD := Color("#804a35")
const BRASS := Color("#fabe62")
const IRON := Color("#253946")
const RED := Color("#e86b41")
const TEAL := Color("#4cb397")
const LILAC := Color("#c997ce")


static func facade(b: Kit,kind: String,shade: Color,night_row: bool) -> void:
	b.frame(Vector3.ZERO)
	var fabric := shade.lightened(.14)
	if kind == "sauna": fabric = LILAC
	if kind in ["dance","fair","bowling","concert","theatre"]: fabric = RED
	if kind in ["gym","climbing","cycling","swimming","table_tennis"]: fabric = TEAL
	var awning := kind not in ["cinema","theatre","concert","photo","karaoke"]
	for side: int in [-1,1]:
		var x := 1.88*side
		var tile := Kit.FLAT if kind in ["sauna","relax","tea","dance","listening"] else Kit.SHOP
		b.panel(x,.909,.229,1.693,1.033,tile,Color.WHITE,1,.77)
		b.box(Vector3(x,1.82,.245),Vector3(1.796,.052,.042),Kit.METAL,TRIM)
		if not night_row:
			if awning:
				b.canopy(Vector3(x,2.369,.094),1.997,.647,fabric,.246)
			else:
				b.box(Vector3(x,2.336,.375),Vector3(2.024,.15,.648),Kit.METAL,shade)
				b.box(Vector3(x,2.265,.698),Vector3(1.937,.052,.038),Kit.BULB,BRASS)
			b.box(Vector3(3.018*side,1.484,.086),Vector3(.129,2.267,.095),Kit.PLASTER,TRIM)
		# Side windows are inset into the paint. Keep the main sill and the
		# rotating door clear for the price board and the approach camera.
		b.frame(Vector3(3.195*side,.0,-3.3),side*PI*.5)
		b.box(Vector3(.0,.196,.0),Vector3(4.811,.39,.065),Kit.BRICK,TRIM)
		for u: float in [-1.24,1.08]:
			b.box(Vector3(u,1.537,.022),Vector3(1.351,1.219,.069),Kit.PLASTER,TRIM)
			b.panel(u,1.005,.06,1.209,1.064,Kit.FLAT,TRIM,1,.5)
		b.frame(Vector3.ZERO)
	# Hotel-style timber dado and a framed print above the indoor counter.
	b.box(Vector3(.0,.344,-5.43),Vector3(5.871,.704,.071),Kit.TIMBER,WOOD)
	b.box(Vector3(.0,.714,-5.41),Vector3(5.876,.051,.098),Kit.METAL,BRASS)
	b.box(Vector3(-1.58,1.739,-5.41),Vector3(1.996,1.024,.091),Kit.TIMBER,WOOD)
	b.panel(-1.58,1.279,-5.35,1.87,.911,Kit.SHOP,TRIM,1,.68)
	b.box(Vector3(.0,2.639,-2.669),Vector3(1.4,.091,.458),Kit.METAL,IRON)
	b.box(Vector3(.0,2.589,-2.669),Vector3(1.284,.032,.361),Kit.BULB,TRIM)
	if night_row:
		return
	b.box(Vector3(.0,3.292,.131),Vector3(5.923,.094,.239),Kit.METAL,shade)
	b.box(Vector3(.0,3.229,.209),Vector3(5.712,.035,.088),Kit.BULB,BRASS)
	b.box(Vector3(.0,2.653,.209),Vector3(5.712,.04,.037),Kit.METAL,BRASS)
	b.box(Vector3(.0,2.996,-2.901),Vector3(6.682,.072,6.037),Kit.METAL,shade)
	b.frame(Vector3(.0,3.681,.061))
	b.box(Vector3.ZERO,Vector3(1.387,.859,.148),Kit.METAL,shade)
	b.box(Vector3(.0,.434,.0),Vector3(1.417,.069,.18),Kit.METAL,BRASS)
	_emblem(b,kind)


static func _emblem(b: Kit,kind: String) -> void:
	var p := Vector3(.0,.0,.093)
	if kind == "cinema":
		b.box(p,Vector3(.984,.571,.046),Kit.BULB,TRIM)
		b.box(p+Vector3.BACK*.031,Vector3(.891,.337,.041),Kit.METAL,IRON)
		for i in 6:
			for side: int in [-1,1]:
				b.box(p+Vector3((i-2.5)*.154,.227*side,.044),Vector3(.094,.074,.036),Kit.SOLID,IRON)
		b.quad(p+Vector3(-.096,-.121,.07),p+Vector3(.134,.0,.07),p+Vector3(-.096,.121,.07),
			p+Vector3(-.096,.121,.07),Vector3.BACK,Kit.BULB,Vector2.ONE,BRASS)
	elif kind in ["photo","exhibit","astronomy","birdwatch"]:
		b.box(p,Vector3(.993,.452,.055),Kit.SOLID,TRIM)
		b.box(p+Vector3(-.207,.254,0.),Vector3(.311,.089,.045),Kit.SOLID,TRIM)
		b.box(p+Vector3(-.314,.097,.04),Vector3(.153,.061,.025),Kit.BULB,BRASS)
		b.rod(p,p+Vector3.BACK*.061,.195,IRON,Kit.SOLID,10)
		b.rod(p+Vector3.BACK*.071,p+Vector3.BACK*.078,.126,TEAL,Kit.SOLID,8)
	elif kind in ["karaoke","concert","music","dance","listening","theatre"]:
		b.beam(p+Vector3(-.20,.205,.0),p+Vector3(.28,.279,.0),.097,TRIM,.0,Kit.BULB)
		for i in 2:
			var top := p+Vector3(-.213+i*.471,.216+.074*i,.0)
			var bottom := top+Vector3.DOWN*.418
			b.beam(top,bottom,.062,TRIM,.0,Kit.BULB)
			b.rod(bottom+Vector3.LEFT*.07,bottom+Vector3(-.07,.0,.037),.11,BRASS,Kit.BULB)
	elif kind in ["sauna","tea","relax","glass_art","pottery"]:
		b.box(p+Vector3.DOWN*.232,Vector3(.78,.112,.05),Kit.TIMBER,BRASS)
		for i in 3:
			var a := p+Vector3((i-1)*.237,-.11,.0)
			for k in 3:
				var e := a+Vector3(.069 if k%2==0 else -.069,.13,.0)
				b.beam(a,e,.059,TRIM,.0,Kit.BULB)
				a=e
	elif kind in ["gym","fitness","outdoor_gym","climbing","cycling","log_sport"]:
		b.box(p,Vector3(1.073,.078,.063),Kit.BULB,TRIM)
		for s: int in [-1,1]:
			b.box(p+Vector3.RIGHT*.346*s,Vector3(.126,.519,.075),Kit.SOLID,BRASS)
			b.box(p+Vector3.RIGHT*.468*s,Vector3(.071,.321,.074),Kit.SOLID,TRIM)
	else:
		# A die on the game halls and outdoor clubs.
		b.box(p,Vector3(.57,.57,.066),Kit.SOLID,TRIM)
		for i in 5:
			var q := p+Vector3(.159*cos(i*PI*.5+.7854),.159*sin(i*PI*.5+.7854),.054)
			if i==4:
				q = p+Vector3.BACK*.054
			b.rod(q,q+Vector3.BACK*.018,.049,RED if i==4 else IRON,Kit.SOLID,6)
