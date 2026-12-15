extends RefCounted
## The terrace of Заречье slopes .018 m per metre. Props are modelled in
## metres, including shoe, bottle lip, tabletop and seat contact planes.
const B:=preload("forge.gd")
const Props:=preload("props.gd")
const GLASS:=[B.TANGERINE,B.GOLD,B.FOAM]
const INLAY:=[B.RED,B.BRASS,B.SEA]
const U:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const BOTTLE_H:=.325
const DESK:=.925
const PITCH:=.018
const CENTER:=Vector3(-91.14,32.181,-95.61)
const CALL:=Vector3(-90.87,32.212,-97.193)
const HEAD:=2.121
const START:=-5.259
const END:=2.101
const MAT:=.027
const GRIP:=.044
const RAIL:=.396
const STANCE_Z:=.225
const TRAY_Z:=-.178
var paint:ShaderMaterial
var kit:Props
var festival:Array[Node3D]=[]


func _init()->void:
	paint=ShaderMaterial.new()
	paint.shader=preload("grain.gdshader")
	kit=Props.new(paint)


static func path(x:float,z:float)->Vector3:
	return Vector3(x,-z*PITCH,z)


# Round the end of each table before turning. The foot rig and the
# paving stones use the same curve, including pauses midway through a step.
static func walking_z(t:float)->float:
	var f:=clampf(t,.0,1.)
	var center:=.17+.402*sin(TAU*f)-.068*sin(TAU*2.*f)
	var from_counter:=lerpf(STANCE_Z,.301,smoothstep(.0,.057,f))
	var to_counter:=lerpf(.303,STANCE_Z,smoothstep(.908,1.,f))
	center=lerpf(from_counter,center,smoothstep(.042,.193,f))
	return lerpf(center,to_counter,smoothstep(.632,.862,f))


func tumbler(parent:Node3D,k:int,soda:=false)->Node3D:
	var node:=B.node(parent,"Лимонад"+str(k))
	var b:=B.new()
	var base:Color=GLASS[k]
	var trim:Color=INLAY[k]
	var bottle:=.059 if soda else .072
	var neck:=bottle*.485
	var edge:=bottle*.84
	b.rod(U*.0,U*.016,edge,trim,B.METAL,14,bottle)
	b.rod(U*.016,U*.196,bottle,base,B.METAL,14)
	b.rod(U*.196,U*.219,bottle,base,B.METAL,14,edge)
	b.rod(U*.219,U*.258,edge,base,B.METAL,14,neck)
	b.rod(U*.258,U*.301,neck,base,B.METAL,14)
	b.rod(U*.301,U*.313,neck*1.206,trim,B.METAL,14)
	b.rod(U*.313,U*BOTTLE_H,neck*1.189,B.CREAM,B.METAL,14)
	b.rod(U*.071,U*.154,bottle+.0015,B.MILK,B.CLOTH,14)
	for p:float in [.062,.154]:
		b.rod(U*p,U*(p+.009),bottle+.0018,trim,B.METAL,14)
	for turn in 2:
		b.frame(Vector3.ZERO,PI*turn)
		b.ball(.0,.111,bottle,.037,.034,.008,trim)
		b.daisy(Vector3(.0,.112,bottle+.009),.024,B.MILK)
		b.line(Vector3(-bottle*.361,.171,bottle*.927),Vector3(-bottle*.361,.211,bottle*.84),.004,B.LEMON,B.BULB,5)
		b.line(Vector3(-neck*.361,.26,neck*.93),Vector3(-neck*.361,.29,neck*.93),.003,B.CREAM,B.BULB,5)
	b.frame(Vector3.ZERO)
	for i in 12:
		var a:=TAU*i/12.
		var at:=Vector3(cos(a)*neck*1.211,.32,sin(a)*neck*1.211)
		b.line(at-U*.006,at+U*.005,.0028,B.BRASS,B.METAL,5)
	b.bake(node,paint,"Клюква")
	return node


func cup(parent:Node3D,color:Color)->Node3D:
	var node:=B.node(parent,"Фарфор")
	var b:=B.new()
	b.rod(Vector3.ZERO,U*.014,.039,color,B.METAL,14)
	b.rod(U*.014,U*.094,.038,B.CREAM,B.METAL,14,.061)
	b.rod(U*.095,U*.101,.063,color,B.METAL,14)
	b.rod(U*.101,U*.103,.054,B.RUSSET,B.METAL,14)
	b.rim(Vector3(.077,.058,.0),Z,.026,.007,B.GOLD)
	for i in 9:
		b.frame(Vector3.ZERO,TAU*i/9.)
		b.ball(.0,.055,.049,.009,.013,.004,color,B.METAL)
	b.bake(node,paint,"Чай")
	return node


func table(parent:Node3D,at:Vector3,width:float,depth:float,cloth:Color)->Node3D:
	var node:=B.node(parent,"Скатерть",at)
	var b:=B.new()
	var dx:=width*.5
	var dz:=depth*.5
	for sign_x:float in [-1.,1.]:
		for sign_z:float in [-1.,1.]:
			var x:=sign_x*(dx-.113)
			var z:=sign_z*(dz-.098)
			var p:=path(x,z)
			b.line(p+U*.036,Vector3(x,DESK-.093,z),.041,B.RUSSET,B.TIMBER)
			b.line(p-U*.008,p+U*.058,.047,B.DEPTH,B.METAL)
			b.line(Vector3(x,DESK-.291,z),Vector3(x,DESK-.265,z),.048,B.GOLD,B.METAL)
		b.line(Vector3(sign_x*(dx-.113),.21,.097-dz),Vector3(sign_x*(dx-.113),.21,dz-.097),.021,B.BRASS)
	b.line(Vector3(-dx+.1,.213,.0),Vector3(dx-.1,.213,.0),.022,B.DEPTH)
	b.bevel(Vector3(.0,DESK-.077,.0),Vector3(width-.08,.088,depth-.08),.034,B.RUSSET,B.TIMBER)
	b.bevel(Vector3(.0,DESK-.026,.0),Vector3(width,.052,depth),.019,cloth,B.CLOTH)
	for side:float in [-1.,1.]:
		b.piece(.0,DESK-.092,dz*side,width-.016,.16,.042,cloth,B.CLOTH)
		for k in 2:
			b.piece(.0,DESK-.135-.017*k,(dz+.023)*side,width-.013,.009,.009,B.MILK,B.CLOTH)
		var n:=floori(width/.132)
		for j in n:
			var x:=(j-(n-1)*.5)*.13
			b.daisy(Vector3(x,DESK-.073,(dz+.018)*side),.034,B.MILK)
	for i in 10:
		b.piece(.0,DESK+.0001,(i-4.5)*depth*.093,width-.041,.0015,.004,B.CREAM,B.CLOTH)
	b.bake(node,paint,"Бахрома",true)
	var shadow:=B.node(node,"Тень")
	shadow.rotation.x=atan(PITCH)
	b.dark(U*.012,width*1.29,depth*1.36,.39)
	b.shade(shadow)
	return node


func samovar(parent:Node3D,at:Vector3)->Node3D:
	var node:=B.node(parent,"Самовар",at)
	var b:=B.new()
	for side:float in [-1.,1.]:
		for facing:float in [-1.,1.]:
			b.ball(.094*side,.036,.086*facing,.043,.036,.043,B.BRASS,B.METAL,9)
		b.line(Vector3(side*.126,.307,.0),Vector3(side*.237,.329,.0),.025,B.BRASS)
		b.line(Vector3(side*.198,.329,.0),Vector3(side*.237,.395,.0),.017,B.GOLD)
		b.line(Vector3(side*.244,.394,-.09),Vector3(side*.244,.394,.09),.026,B.RUSSET,B.TIMBER)
		b.line(Vector3(side*.097,.554,.0),Vector3(side*.138,.607,.0),.013,B.BRASS)
		b.ball(side*.138,.617,.0,.026,.024,.026,B.RUSSET,B.TIMBER)
	b.bevel(Vector3(.0,.074,.0),Vector3(.289,.058,.269),.024,B.GOLD,B.METAL)
	b.rod(U*.093,U*.142,.113,B.BRASS,B.METAL,18,.081)
	b.rod(U*.142,U*.175,.081,B.GOLD,B.METAL,18,.115)
	b.rod(U*.163,U*.215,.117,B.GOLD,B.METAL,18,.126)
	for j in 14:
		b.frame(Vector3.ZERO,TAU*j/14.)
		b.piece(.0,.189,.122,.015,.024,.011,B.RUSSET)
	b.frame(Vector3.ZERO)
	b.ball(.0,.351,.0,.189,.183,.189,B.GOLD,B.METAL,16)
	b.rod(U*.431,U*.477,.172,B.BRASS,B.METAL,20,.137)
	b.rod(U*.477,U*.512,.137,B.GOLD,B.METAL,20,.183)
	b.rod(U*.512,U*.53,.19,B.BRASS,B.METAL,20)
	b.rod(U*.53,U*.574,.182,B.GOLD,B.METAL,20,.071)
	b.rod(U*.566,U*.643,.071,B.BRASS,B.METAL,16)
	b.rod(U*.635,U*.656,.081,B.GOLD,B.METAL,16)
	b.rod(U*.656,U*.737,.095,B.SEA,B.METAL,16,.078)
	b.rod(U*.737,U*.76,.081,B.LEMON,B.METAL,16,.027)
	b.rim(Vector3(-.093,.707,.0),Z,.045,.014,B.CREAM)
	b.rod(Vector3(.061,.687,.0),Vector3(.165,.749,.0),.041,B.SEA,B.METAL,9,.021)
	b.ball(.0,.771,.0,.03,.028,.03,B.SEA,B.METAL)
	b.line(Vector3(.0,.327,.157),Vector3(.0,.326,.301),.024,B.BRASS)
	b.line(Vector3(.0,.286,.294),Vector3(.0,.366,.294),.026,B.GOLD)
	b.rim(Vector3(.0,.399,.294),Z,.036,.01,B.BRASS)
	b.line(Vector3(-.051,.367,.294),Vector3(.051,.367,.294),.009,B.RUSSET)
	for y:float in [.237,.365,.421]:
		b.rim(U*y,U,.192 if y==.365 else .177,.007,B.LEMON)
	b.bake(node,paint,"Кипяток",true)
	return node


func table_tray(parent:Node3D)->Node3D:
	var node:=kit.make(parent,"pies")
	node.get_node("Rolling").hide()
	node.get_node("Shade").hide()
	# Raised walnut grips over the brass rail leave room for curled
	# fingers between the handles and a table on which the tray rests.
	var trim:=B.new()
	for side:float in [-1.,1.]:
		var p:=Vector3(RAIL*side,GRIP,.0)
		trim.line(p-Z*.126,p+Z*.126,.024,B.RUSSET,B.TIMBER)
		for k:float in [-1.,1.]:
			var at:=p+Z*.122*k
			trim.line(at-U*.033-X*(RAIL-.383)*side,at,.021,B.BRASS,B.METAL)
			trim.line(at-Z*.012,at+Z*.012,.026,B.GOLD,B.METAL)
	trim.bake(node,paint,"Подхваты")
	for i in 3:
		var bottle:=tumbler(node,i,true)
		bottle.position=Vector3((i-1)*.196,.028,.074)
		bottle.scale=Vector3(.971,.92+.037*i,.971)
	return node


func straw(parent:Node3D,k:int)->Node3D:
	var stick:=B.node(parent,"Ложка"+str(k))
	var b:=B.new()
	b.line(Vector3(.0,.0,-.029),Z*.221,.013,B.BRASS,B.TIMBER)
	b.ball(.0,.0,.223,.037,.022,.054,B.RED,B.TIMBER)
	b.line(Z*.039,Z*.072,.016,B.TANGERINE)
	b.line(Z*.185,Z*.196,.016,B.LEMON)
	b.daisy(Z*.236+U*.021,.018,B.CREAM)
	b.bake(stick,paint,"Хохлома")
	return stick


func ring(parent:Node3D)->Node3D:
	var node:=B.node(parent,"Полоса")
	var b:=B.new()
	node.rotation.x=atan(PITCH)
	b.rod(U*-.021,U*(MAT-.01),1.831,B.DENIM,B.CLOTH,64)
	b.rod(U*(MAT-.01),U*MAT,1.796,B.SEA,B.CLOTH,64)
	b.rim(U*MAT,U,1.529,.018,B.LEMON,B.CLOTH,64)
	b.rim(U*MAT,U,1.683,.014,B.CREAM,B.CLOTH,64)
	b.rim(U*MAT,U,.621,.011,B.ICE,B.CLOTH,40)
	b.piece(.0,MAT,.0,.021,.009,2.866,B.CREAM,B.CLOTH)
	for j in 36:
		b.frame(Vector3.ZERO,j*TAU/36.)
		b.piece(.0,MAT+.002,1.614,.029,.008,.059,B.FOAM if j%3 else B.GOLD,B.CLOTH)
		b.line(Vector3(-.017,MAT,1.749),Vector3(.0,.005,1.814),.012,B.GOLD if j%2 else B.MILK,B.CLOTH)
	b.frame(Vector3.ZERO)
	b.bake(node,paint,"Овал")
	return node


func lights(parent:Node3D,start:float,end:float,depth:float,tall:=2.284)->void:
	var node:=B.node(parent,"Гирлянда")
	var b:=B.new()
	for x:float in [start,end]:
		var p:=path(x,depth)
		b.rod(p-U*.017,p+U*.091,.177,B.DEPTH,B.METAL,12,.116)
		b.rod(p+U*.082,p+U*.236,.108,B.BRASS,B.METAL,12,.047)
		b.line(p+U*.193,p+U*tall,.034,B.RUSSET,B.TIMBER)
		b.ball(p.x,p.y+tall,p.z,.074,.077,.074,B.GOLD,B.METAL)
		b.line(p+U*(tall-.177),p+U*(tall-.098),.041,B.FOAM)
	var n:=ceili((end-start)/.419)
	var old:=path(start,depth)+U*(tall-.131)
	for i in range(1,n+1):
		var f:=float(i)/n
		var p:=path(lerpf(start,end,f),depth)+U*(tall-.131-.318*4.*f*(1.-f))
		b.line(old,p,.009,B.INK,B.CLOTH,5)
		var at:Vector3=old.lerp(p,.5)
		b.line(at,at-U*.081,.012,B.DEPTH)
		b.ball(at.x,at.y-.098,at.z,.052,.064,.052,B.CREAM if i%2 else B.LEMON,B.BULB,8)
		if i<n:
			var flag:=B.node(node,"Лента",p)
			var f_b:=B.new()
			f_b.bevel(Vector3(.0,-.113,.0),Vector3(.193,.226,.019),.009,INLAY[i%3],B.CLOTH)
			f_b.daisy(Vector3(.0,-.117,.012),.056,B.MILK)
			f_b.bake(flag,paint,"Цветы")
			festival.append(flag)
		old=p
	b.bake(node,paint,"Под огоньками",true)


func audience(parent:Node3D,kind:String,expired:bool)->void:
	var board:=B.node(parent,"Маршрут")
	var b:=B.new()
	board.position=path(.796,-.141)
	board.rotation.y=-.376
	b.rod(-U*.017,U*.071,.161,B.DEPTH,B.METAL,12,.106)
	b.line(U*.057,U*1.311,.043,B.BRASS)
	b.bevel(U*1.458,Vector3(.681,.593,.091),.044,B.DEPTH)
	b.bevel(U*1.46+Z*.041,Vector3(.633,.544,.054),.023,B.GOLD)
	b.bevel(U*1.46+Z*.063,Vector3(.597,.513,.046),.019,B.SEA)
	b.bevel(U*1.187+Z*.14,Vector3(.72,.041,.389),.013,B.BRASS,B.TIMBER)
	b.bake(board,paint,"Афиша",true)
	if expired:
		var note:=kit.make(board,"ticket")
		note.position=Vector3(.0,1.451,.136)
		note.rotation.z=.111
		B.plate(board,"Номер","9",U*1.486+Z*.189,.0,.231,.341,B.DEPTH)
	elif kind=="tea":
		var jug:=tumbler(board,1,true)
		jug.position=Vector3(.0,1.2075,.205)
		jug.scale=Vector3.ONE*1.269
		for side:float in [-1.,1.]:
			var pie:=kit.make(board,"pie")
			pie.position=Vector3(.185*side,1.252,.208)
	elif kind=="concert":
		for j in 3:
			var bottle:=tumbler(board,j)
			bottle.position=Vector3(.191*(j-1),1.2075,.208)
			bottle.scale.y=1.38-.211*j
	else:
		var pillow:=kit.make(board,"right")
		pillow.rotation.y=PI*.5
		pillow.scale=Vector3.ONE*1.386
		pillow.position=Vector3(.0,1.428,.224)
	for j in 3:
		var p:=Vector3(.198*(j-1),1.802,.005)
		b.line(p-U*.062,p,.015,B.BRASS)
		b.ball(p.x,p.y,p.z,.038,.041,.038,B.LEMON,B.BULB)
	b.bake(board,paint,"Звёзды")
