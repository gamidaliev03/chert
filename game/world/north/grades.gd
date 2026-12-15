extends RefCounted

## Street terraces are cut into both terrain meshes, before either is
## triangulated. Heights here are the finished bank, including its 1.47 m
## local lift. Slabs themselves still sample the actual triangles.
const MAIN := [
	Vector2(-175.,17.1),Vector2(-157.,23.4),Vector2(-145.,27.45),
	Vector2(-126.,27.45),Vector2(-110.,32.25),Vector2(-80.,32.25),
	Vector2(-49.,20.79),Vector2(-42.,19.99),Vector2(-34.,17.14),
	Vector2(-25.,15.91),Vector2(6.,14.6),Vector2(22.,13.64)
]
const INLAND := [
	Vector2(-175.,16.),Vector2(-151.,24.65),Vector2(-134.,27.54),
	Vector2(-120.,29.64),Vector2(-96.,28.2),Vector2(-80.,26.27),
	Vector2(-45.,23.81),Vector2(-31.,21.72),Vector2(-7.,18.56),Vector2(22.,16.61)
]
const EAST := [
	Vector2(50.,15.),Vector2(67.,16.51),Vector2(85.,20.06),
	Vector2(100.,24.13),Vector2(123.,27.82),Vector2(154.,29.69)
]
const HEIGHTS := [
	Vector2(50.,22.),Vector2(75.,28.78),Vector2(98.,35.1),
	Vector2(117.,37.1),Vector2(140.,35.3),Vector2(154.,32.2)
]
const LANDING := [
	Vector2(-39.,5.7),Vector2(-25.,5.18),Vector2(-9.,5.34),
	Vector2(6.,7.54),Vector2(24.,9.43)
]
const LOWER := [
	Vector2(-145.,1.54),Vector2(-130.,3.62),Vector2(-112.,4.42),
	Vector2(-94.,5.28),Vector2(-75.,4.59),Vector2(-57.,2.17),Vector2(-46.,1.43)
]
const TEA_STREET := [
	Vector2(50.,5.9),Vector2(77.,7.78),Vector2(99.,10.42),
	Vector2(126.,13.45),Vector2(154.,15.32)
]


static func grade(x:float,z:float,original:float,depth:float) -> float:
	if z<=-171. or z>=-50. or x<=-178. or x>=163. or (x>22. and x<50.):
		return original
	var back := smoothstep(-171.,-144.,z)
	var upriver := smoothstep(-128.,-118.,z)
	var camber := (-104.35-z)*.018
	var other := (-132.-z)*.014
	var elevation:float
	var weight:float
	if x<=22.:
		# The clock square and the lemonade window have level doorsteps.
		# At the saved position the pavement is 27.54 m above datum.
		var rise := smoothstep(8.,16.,absf(x+45.))
		var limit := lerpf(-98.,-92.5,rise)
		if x< -118.:
			limit = lerpf(limit,-95.,(1.-smoothstep(-142.,-126.,x)))
		var fade := 1.-smoothstep(limit,limit+20.,z)
		weight = smoothstep(-178.,-160.,x)*(1.-smoothstep(4.,20.,x))*back*fade
		elevation = lerpf(_line(INLAND,x)+other,_line(MAIN,x)+camber,upriver)
		if z> -101. and x> -38.:
			var land := smoothstep(-38.,-31.,x)*(1.-smoothstep(5.,20.,x))
			var quay := smoothstep(-101.,-81.,z)*(1.-smoothstep(-76.,-68.,z))
			elevation = lerpf(elevation,_line(LANDING,x)+(-81.-z)*.018,quay*land)
			weight = maxf(weight,quay*land)
	else:
		weight = smoothstep(50.,60.,x)*(1.-smoothstep(143.,163.,x))*back
		weight *= 1.-smoothstep(-70.,-64.,z)
		elevation = lerpf(_line(HEIGHTS,x)+other,_line(EAST,x)+camber,smoothstep(-131.,-113.,z))
		var slope := clampf((z+99.)/20.,.0,1.)
		elevation = lerpf(elevation,_line(TEA_STREET,x)+(-78.-z)*.024,slope)
	var height := lerpf(original,elevation-1.47,weight)
	# Two lanes descend from the esplanade. The top of the eastern one
	# comes off the higher road, beside the old path below the bridge.
	if x< -47.6 and x> -148. and z> -99.:
		var bluff := smoothstep(-148.,-132.,x)*(1.-smoothstep(-54.,-47.6,x))
		var lip := lerpf(90.9,97.25,smoothstep(-78.,-55.,x))
		var incline := clampf((-z-64.)/(lip-64.),.0,1.)
		var ramp := lerpf(_line(LOWER,x),_line(MAIN,x)-.185,incline)
		# The height offset fades at the shoreline. Remove only the amount
		# the fine mesh will restore, so there is no extra rise at the toe.
		var lift := 1.47*smoothstep(8.,25.,depth)
		var terrace := smoothstep(-99.,-lip,z)*smoothstep(8.,15.,depth)*bluff
		height = lerpf(height,ramp-lift,terrace)
	# The older path climbs under the viaduct. Give it a regular grade and
	# a clear exit to either side before the deck meets the ground.
	if x> -51. and x< -33. and z> -100. and z< -64.:
		var lane := smoothstep(-51.,-47.5,x)*(1.-smoothstep(-40.,-33.,x))
		var apron := smoothstep(-100.,-94.,z)*(1.-smoothstep(-69.,-64.,z))
		var path := minf(19.73,1.06+(-z-65.)*.634)-(x+45.)*.158
		height = lerpf(height,path-1.47*smoothstep(8.,25.,depth),lane*apron)
	return height


static func _line(profile:Array,x:float) -> float:
	var last:Vector2 = profile[0]
	for i in range(1,profile.size()):
		var p:Vector2 = profile[i]
		if x<=p.x:
			return lerpf(last.y,p.y,clampf((x-last.x)/(p.x-last.x),.0,1.))
		last = p
	return last.y
