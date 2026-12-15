extends "deco.gd"
## A raised stage, a theatre with a moving fan and a seaside karaoke room.
const HAZE:=Color("#5f4498")
const MAGENTA:=Color("#f84687")
const CYAN:=Color("#47f6e6")
const PLATINUM:=Color("#dae9fa")
const ORANGE:=Color("#ffa33a")
const RED_VELVET:=Color("#991d31")
const GLASS_BLUE:=Color("#1f3c72")
const SEA:=Color("#156483")
const LILAC:=Color("#cd92ff")
const BEADS:=[CYAN,STRAW,MAGENTA,SKY]
const TONES:=[Color("#5e2881"),Color("#bc3062"),Color("#11625b"),Color("#01445d")]


func palms(at:Vector3,size:float,tint:Color) -> void:
	rod(at,at+Vector3.UP*.38*size,.17*size,WALNUT,TIMBER,12,.276*size)
	rod(at+Vector3.UP*.344*size,at+Vector3.UP*.393*size,.279*size,GOLD,METAL,12)
	var heart:=at+Vector3.UP*.89*size
	rod(at+Vector3.UP*.327*size,heart,.093*size,WOOD,TIMBER,10,.06*size)
	for i in 13:
		var angle:=i*2.37
		var r:=Vector3(cos(angle),.0,sin(angle))
		var d:=r.cross(Vector3.UP)
		var peak:=.67+.22*sin(i*5.15)
		var reach:=.654+.202*cos(i*6.53)
		var from:=heart
		for j in range(1,6):
			var t:=j*.2
			var to:=heart+(r*(reach*t)+Vector3.UP*(peak*sin(t*2.49)+.12*t))*size
			var shade:=tint.lightened(.059+.153*sin(i*.492))
			var w:=d*(.031+.097*sin(t*PI))*size
			var fold:=Vector3.DOWN*.038*size
			quad(from,to,to+w+fold,from+w*.67+fold,Vector3.UP+d-r*.31,FOLIAGE,Vector2.ONE,shade)
			quad(from,to,to-w+fold,from-w*.67+fold,Vector3.UP-d-r*.31,FOLIAGE,Vector2.ONE,shade.darkened(.12))
			quad(from-w*.67+fold,to-w+fold,to+w+fold,from+w*.67+fold,Vector3.DOWN+r,FOLIAGE,Vector2.ONE,shade.darkened(.26))
			from=to


func speaker(p:Vector3,s:=1.,tint:=MAGENTA) -> void:
	box(p+Vector3.UP*.632*s,Vector3(.671,1.265,.428)*s,METAL,DARK)
	box(p+Vector3(.0,.632,.216)*s,Vector3(.602,1.189,.018)*s,CLOTH,INDIGO)
	for y in [.378,.917]:
		var center:=p+Vector3(.0,y,.23)*s
		var size:=.243 if y<.52 else .172
		badge(center,size*s,.032*s,LICORICE,SOLID,28)
		rim(center+Vector3.BACK*.021*s,size*s*.937,.024*s,tint,NEON,true,32)
		rim(center+Vector3.BACK*.023*s,size*s*.772,.022*s,GLASS_BLUE,SOLID,true,28)
		badge(center+Vector3.BACK*.024*s,size*.451*s,.036*s,HAZE,METAL,20)
		badge(center+Vector3.BACK*.051*s,size*.327*s,.027*s,INDIGO,METAL,16)
	for i in 6:
		badge(p+Vector3((i-2.5)*.061,1.143,.24)*s,.013*s,.031*s,STRAW if i==5 else PLATINUM,NEON,8)


func ball(r:float) -> void:
	var count:=22
	var rings:=13
	for j in rings:
		var p:=j*PI/rings-PI*.5
		var q:=(j+.936)*PI/rings-PI*.5
		for i in count:
			var a:=TAU*i/count
			var c:=TAU*(i+.953)/count
			var base:=Vector3(sin(a),.0,cos(a))
			var next:=Vector3(sin(c),.0,cos(c))
			var normal:=((base+next)*cos(p*.5+q*.5)+Vector3.UP*sin(p*.5+q*.5)*2.).normalized()
			var tint:Color=[LILAC,PLATINUM,SEA,IVORY,SKY,HAZE,BEADS[0]][posmod(i*9+j*5+i*j,7)]
			quad((base*cos(p)+Vector3.UP*sin(p))*r,(next*cos(p)+Vector3.UP*sin(p))*r,(next*cos(q)+Vector3.UP*sin(q))*r,(base*cos(q)+Vector3.UP*sin(q))*r,normal,MIRROR,Vector2.ONE,tint)
	oval(Vector3.ZERO,Vector3.ONE*r*.941,PLUM,METAL,12)


func tiles(tint:Color) -> void:
	box(Vector3(.0,-.109,.0),Vector3(10.,.205,4.582),METAL,DARK)
	for x in range(-9,10):
		for j in 8:
			var c:Color=TONES[posmod(j*9+x*x,4)]
			var p:=Vector3(x*.489,-.025,j*.492-1.642)
			box(p,Vector3(.468,.051,.476),FLOOR,c.lerp(tint,.13))
	for j in 4:
		var p:=Vector3(.827*(j-1.5),.008,.925)
		disc(p,.32,.011,INDIGO,METAL,30)
		rim(p+Vector3.UP*.011,.287,.017,BEADS[j],NEON,false,32)
		arrow(p+Vector3.UP*.016,j,.126,BEADS[j])


func arrow(p:Vector3,id:int,size:float,tint:Color) -> void:
	var d:Vector3=[Vector3.LEFT,Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT][id]
	var side:=d.cross(Vector3.UP)*size*.75
	d*=size
	quad(p+d,p+side,p-d*.071,p-side,Vector3.UP,BULB,Vector2.ONE,tint)
	quad(p+side*.38,p-side*.38,p-d-side*.38,p-d+side*.38,Vector3.UP,BULB,Vector2.ONE,tint)


func mercury(x:float,z:float,tint:Color) -> void:
	var p:=Vector3(x,.368,z)
	badge(p,.228,.073,DARK,METAL,30)
	badge(p+Vector3.BACK*.059,.18,.056,tint,NEON,32)
	rim(p+Vector3.BACK*.088,.231,.024,IVORY,BULB,true,36)
	for s:float in [-1.,1.]:
		box(p+Vector3(s*.093,1.151,.0),Vector3(.024,2.037,.036),BULB,IVORY)
	rim(p+Vector3(.0,2.171,.0),.094,.023,IVORY,BULB,true,16,PI)
	for i in 11:
		var long:=i%5==0
		box(p+Vector3(-signf(x)*(.198 if long else .165),.291+.171*i,.0),Vector3(.137 if long else .076,.023,.021),NEON,tint)


func stage_rail(center:Vector3,width:float,tint:Color) -> void:
	box(center+Vector3.DOWN*.088,Vector3(width,.186,.309),CLOTH,PLUM)
	box(center+Vector3.BACK*.157,Vector3(width,.024,.018),BULB,tint)
	for i in ceili(width/.29):
		var q:=center+Vector3((i+.5)*.29-width*.5,-.079,.161)
		badge(q,.025,.019,STRAW,BULB,8)


func curtain(p:Vector3,h:float,n:int) -> void:
	var shade:=Color("#96132f")
	for i in n:
		var x:=(i-.5*(n-1))*.188
		var q:=p+Vector3(x,.0,.052*sin(i*1.387))
		rod(q,q+Vector3.UP*h,.142,shade.lightened(.032*(i%3)),CLOTH,10,.126)
	box(p+Vector3(.0,h*.5,-.14),Vector3(n*.188+.1,h,.12),CLOTH,shade.darkened(.33))


func fan(r:float) -> void:
	for i in 23:
		var a:=PI*(i+.5)/23.
		var dir:=Vector3(cos(a),sin(a),.0)
		var side:=dir.rotated(Vector3.BACK,PI*.5)
		var end:=dir*(r-.113*(i%2))
		var v:=end*.75
		var color:=RED_VELVET if i%2 else Color("#eb5846")
		quad(Vector3.ZERO,v+side*.133,end,v-side*.133,Vector3.BACK,CLOTH,Vector2.ONE,color)
		rod(dir*.198+Vector3.BACK*.015,end+Vector3.BACK*.015,.016,GOLD,METAL,6)
		badge(end+Vector3.BACK*.026,.045,.037,STRAW,NEON,12)
		if i%2==0:
			star(end*.79+Vector3.BACK*.028,.091,IVORY,4,true,.0,BULB)


func parasol() -> void:
	rod(Vector3(.0,-.516,.0),Vector3.UP*.143,.014,GOLD,METAL,8)
	for i in 14:
		var a:=TAU*i/14.
		var c:=TAU*(i+1)/14.
		var x:=Vector3(sin(a),.0,cos(a))
		var y:=Vector3(sin(c),.0,cos(c))
		var apex:=Vector3.UP*.104
		var l:=x*.44
		var m:=y*.44
		var e:=l.lerp(m,.5)-Vector3.UP*.054
		var color:=IVORY if i%2 else RED_VELVET
		for s:float in [-1.,1.]:
			quad(apex,l,e,m,(Vector3.UP*3.+x+y)*s,CLOTH,Vector2.ONE,color)
		rod(l,apex,.007,GOLD,METAL,6)
		rod(l,e,.009,STRAW,METAL,6)
		rod(m,e,.009,STRAW,METAL,6)


func topper(tint:Color) -> void:
	disc(Vector3.ZERO,.192,.029,tint,CLOTH,22)
	disc(Vector3.UP*.097,.131,.177,tint,CLOTH,20,.132)
	disc(Vector3.UP*.041,.136,.049,GOLD,METAL,20)
	star(Vector3(.0,.073,.138),.039,STRAW)


func skyline() -> void:
	box(Vector3(.0,1.328,-3.002),Vector3(10.,4.,.07),SOLID,Color("#182043"))
	box(Vector3(.0,.411,-2.86),Vector3(10.,.84,.086),SOLID,SEA)
	for i in 43:
		var p:=Vector3(-4.7+i*.21,.188+.327*absf(cos(i*2.71)),-2.779)
		box(p,Vector3(.041+.119*absf(cos(i*1.67)),.014,.021),NEON,CYAN.darkened(.33))
	for i in 23:
		var x:=(i-11.)*.395
		var h:=.233+.488*absf(sin(i*73.))
		var p:=Vector3(x,.834,-2.859)
		box(p+Vector3.UP*h*.5,Vector3(.43,h,.236),SOLID,INDIGO.lightened(.029*(i%3)))
		for j in 3:
			for k in floori(h/.131):
				if posmod(i*4+j*2+k,7)>=3:
					continue
				box(p+Vector3((j-1.)*.115,(k+.47)*.128,.122),Vector3(.059,.066,.008),NEON,ORANGE)
	for i in 47:
		var p:=Vector3(sin(i*7.23)*4.189,2.289+cos(i*11.57)*.692,-2.953)
		star(p,.013+(i%3)*.014,IVORY,4)
	badge(Vector3(2.34,1.904,-2.953),.286,.036,STRAW,BULB,36)
	badge(Vector3(2.413,1.965,-2.921),.261,.033,Color("#182043"),SOLID,36)


func mike() -> void:
	rod(Vector3(.0,-.209,.0),Vector3.ZERO,.027,LICORICE,METAL,12,.037)
	rod(Vector3(.0,-.071,.0),Vector3(.0,-.046,.0),.037,STRAW,METAL,12)
	oval(Vector3.UP*.021,Vector3(.052,.073,.052),PLATINUM,METAL,12)
	for j in 3:
		disc(Vector3.UP*(.021+(j-1)*.019),.054,.006,DARK,METAL,14)

