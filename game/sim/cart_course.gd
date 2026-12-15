extends "res://sim/market_road.gd"

## The guide chain follows an achievable line, but a clean fast descent can
## deliberately cut those corners. Each launch ramp has a flat alternative.
const BRIEF:=[
	"Тётя Нина ждёт у садов. Вези двенадцать штук. Ворота коллектива узкие, а тележку брали без спросу.",
	"Барахолка уже открылась. Между ящиками есть проходы. Разогнался — перепрыгивай прямо через них.",
	"До отхода парома меньше минуты. Держи вираж, отпускай занос на выходе. Капитан любит целые арбузы."
]
const PURSE:=[850,1400,2250]
const TARGET:=[30.,35.5,40.]
const FRUIT_GOAL:=[11,9,9]
const TOKEN_GOAL:=[13,18,22]
const FINES:=["Без медали","Бронза","Серебро","Золото"]
const CHAINS:=[
	[[0,0],[64,0],[96,-2.02],[131,1.85],[164,1.85],[204,-2.20],[231,-2.05],[268,1.85],[306,.03],[356,0],[376,0]],
	[[0,0],[39,-1.96],[75,-1.96],[110,2.38],[151,2.38],[183,-2.50],[216,-2.5],[257,2.36],[289,2.36],[325,.0],[352,-2.45],[384,-2.45],[425,2.45],[445,2.45],[480,0],[488,0]],
	[[0,0],[35,2.22],[80,2.22],[112,-2.46],[153,-2.46],[198,2.3],[224,2.5],[263,-1.85],[305,-2.5],[345,2.6],[367,2.51],[404,.18],[437,-2.52],[457,-2.66],[491,1.9],[514,2.6],[554,0],[574,0]]
]
# Ramp end, lane center, rise. Six metres before the marked lip.
const RAMPS:=[
	[[59,0,.93],[160,1.85,1.10],[303,.0,1.16]],
	[[72,-1.96,1.11],[212,-2.5,1.10],[326,.0,1.26],[443,2.45,1.25]],
	[[70,2.22,1.20],[151,-2.46,1.27],[271,-1.98,1.11],[365,2.51,1.31],[453,-2.58,1.22],[524,2.30,1.27]]
]
# Center, lateral offset, width. The narrow light crates lift at impact.
const STACKS:=[
	[[100,1.8,2.78],[141,-1.65,2.8],[214,1.43,3.0],[264,-1.74,2.72],[342,2.82,2.32]],
	[[48,1.62,3.91],[117,-1.82,3.84],[144,-1.63,4.1],[192,1.80,4.1],[242,-2.90,2.94],[282,-1.91,4.28],[333,.0,2.6],[374,1.39,5.0],[421,-1.71,3.87],[470,-3.1,2.41]],
	[[43,-1.4,4.7],[78,2.22,3.08],[129,1.58,4.68],[194,-1.52,4.9],[225,-1.98,4.54],[280,-2.02,2.62],[310,1.60,5.75],[349,-1.31,5.6],[376,2.6,3.56],[404,-3.15,2.68],[405,3.24,2.45],[441,1.19,5.2],[488,-2.18,4.34],[531,1.75,3.48],[551,-3.75,1.48]]
]
const PADS:=[[27,119,189,283,339],[26,99,175,251,304,398,461],[23,97,172,234,317,393,473,508,548]]
const SOAK:=[[[235,2.80,2.9]],[[160,-.6,3.8],[305,2.94,2.6],[360,-.45,4.9]],[[103,2.,3.8],[209,-.35,4.7],[292,.2,4.1],[384,-2.03,3.9],[475,2.52,3.4],[544,-1.75,4.25]]]
const LIP:=6.
const HALF_WIDTH:=1.59
var props:Array[Dictionary]=[]
var ramps:Array=[]
var coins:=0


func _init(course:=0) -> void:
	super(course)
	ramps=RAMPS[id]
	for ramp:Array in ramps:
		_add("ramp",ramp[0],ramp[1],HALF_WIDTH*2.,ramp[2])
	for stack:Array in STACKS[id]:
		_add("crate",stack[0],stack[1],stack[2],.69)
	for puddle:Array in SOAK[id]:
		_add("water",puddle[0],puddle[1],puddle[2])
	for at:int in PADS[id]:
		_add("boost",at,route(at),2.47)
	for mark in range(13,int(length-8.),10):
		var time:=float(mark)
		var x:=route(time)
		var y:=.97
		for slope:Array in ramps:
			var d:float=time-slope[0]
			if d> -LIP and d<=.0:
				y+=rise(time,x)
			elif d>0 and d<12.:
				y+=maxf(.0,slope[2]+.32*d-.037*d*d)
		for crate:Array in STACKS[id]:
			if absf(time-crate[0])<1.8 and absf(crate[1]-x)<crate[2]*.5+1.:
				y=maxf(y,1.67)
		_add("coin",time,x,1.98,y)
		coins+=1
	props.sort_custom(func(a,b): return a.s<b.s)


func _add(kind:String,s:float,x:float,w:float,height:=.0) -> void:
	props.append({"kind":kind,"s":s,"x":x,"w":w,"y":height})


func route(s:float) -> float:
	var prev:Array=CHAINS[id][0]
	for point:Array in CHAINS[id]:
		if point[0]>s:
			return lerpf(prev[1],point[1],smoothstep(prev[0],point[0],s))
		prev=point
	return .0


static func rise_curve(progress:float) -> float:
	return progress*(.28+.72*progress)


static func ramp_edge(side:float) -> float:
	return 1.-smoothstep(HALF_WIDTH-.17,HALF_WIDTH+.07,absf(side))


func rise(s:float,x:float) -> float:
	for item:Array in ramps:
		if s<item[0]-LIP:
			break
		if s<=item[0]:
			var t:float=1.-(item[0]-s)/LIP
			return item[2]*rise_curve(t)*ramp_edge(x-item[1])
	return .0


func terrain(s:float,x:float) -> float:
	return elevation(s,x)+rise(s,x)
