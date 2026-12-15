extends "res://sim/council/act.gd"

# The photos are taken from a rolling camera, not selected from a list.
# A gold raffle wheel behind the subjects periodically hides the view.
const SHOTS := 3
const RAIL := 4.41
var x := .0
var velocity := .0
var depth := .0
var reel := .0
var stage := 0
var focused := -1
var hidden := false
var shutter := .0
var printed := ""
var winner := ""
var photos: Array[Dictionary] = []
var exposed := []
var timing := .0
var oblique := .0
var consent := .0
var skilled := 0
var contact := .0
var near := .0
var stamina := 1.
var guided := false
var chosen := 0


func start(_checkpoint: Dictionary) -> void:
	goal = SHOTS
	label = "СНИМКИ"
	tool = "camera"
	other = "pause"
	icon = "camera"
	line = "Кто ответит?"
	help = "Веди объектив. В рамке либо зам, либо свой. Задержка замедляет карусель."
	_look()


func friend() -> String:
	return plan.friends[mini(stage,2)]


func figure(slot: int) -> Vector3:
	var t := reel+stage*1.415
	var choice := -1. if slot==0 else 1.
	var x_pos := choice*2.46+1.277*sin(t*1.474+slot*1.28)
	var z_pos := -.27+.41*cos(t*1.283+slot*.391)
	return Vector3(x_pos,.0,z_pos)


func balloon() -> Vector3:
	return Vector3(4.17*sin(reel*1.176+stage*.8),1.41+.43*cos(reel*2.35),1.12)


func _look() -> void:
	hero = Vector3(x,.0,4.07-depth)
	official = figure(0)
	cursor = Vector3(x,1.203,.0)
	var deputy := absf(x-official.x)
	var pal := absf(x-figure(1).x)
	chosen = 0 if deputy<pal else 1
	target = figure(chosen)+Vector3.UP*1.308
	near = minf(deputy,pal)
	oblique = (.974 if easy else (.481 if hard else .689))-.073*depth
	focused = chosen if near<oblique else -1
	hidden = absf(balloon().x-x)<.614 and balloon().y<1.77
	aim = Vector2(signf(target.x-x)*minf(1.,near),.0)
	line = "Кадр загорожен" if hidden else "Ловим лицо"
	icon = "camera"
	if focused>=0 and not hidden:
		line = "Сметанин" if focused==0 else plan.crew[friend()].name
		icon = "hall" if focused==0 else "heart"


func step(dt: float) -> void:
	contact = maxf(.0,contact-dt)
	if not started:
		_look()
		return
	if shutter>.0:
		shutter = maxf(.0,shutter-dt)
		if shutter<=.0:
			stage += 1
			if stage>=SHOTS:
				keep = greedy>good
				win(1+int(errors<=2)+int(errors==0 and skilled>=2))
				return
			x = .0
			velocity = .0
			consent = .0
			guided = false
			_look()
		return
	var slow := secondary and stamina>.01
	stamina = clampf(stamina+dt*(-.21 if slow else .144),.0,1.)
	reel += dt*(.228 if slow else (1.37 if hard else 1.))
	if absf(stick.x)>.12:
		guided = true
	var control := stick.x
	if not guided and primary or easy and primary and neutral>.87:
		var bias := figure(0).x-x
		control = clampf(bias*1.387,-1.,1.)
	velocity = move_toward(velocity,control*(3.71 if slow else 5.94),dt*24.14)
	x = clampf(x+velocity*dt,-RAIL,RAIL)
	depth = clampf(depth-dt*1.31*stick.y,-.8,1.08)
	_look()
	if focused>=0 and not hidden:
		timing += dt
	else:
		timing = .0
	var timed := (timing>.138 or near<.244) and holding>.33
	if primary_cd<=.0 and (guided or focused==0) and (tap or primary and timed):
		if not ready():
			errors += 1
			primary_cd = .54
			upset = .3
			emit("miss",cursor,"Смазано")
			if errors>=(8 if easy else 5):
				lose("Кончилась плёнка")
		else:
			_expose()


func _expose() -> void:
	winner = "smetanin" if focused==0 else friend()
	contact = .24
	printed = plan.crew[winner].name
	if winner=="smetanin":
		good += 1
	else:
		greedy += 1
		exposed.append(winner)
	var exact := near<.29
	skilled += int(exact)
	score += (320 if exact else 160)
	photos.append({"actor":winner,"frame":stage,"clear":exact})
	shutter = 1.73
	action = .54
	timing = .0
	emit("shutter",cursor,printed,1.,winner)
	if stage==0:
		say("fake" if winner=="lekha" else "files",winner if winner=="lekha" else "olya")


func ready() -> bool:
	return focused>=0 and not hidden and shutter<=.0 and primary_cd<=.0


func result() -> Dictionary:
	var data := super.result()
	data.exposed = exposed.duplicate()
	return data


func snapshot() -> Dictionary:
	var data := super.snapshot()
	data.merge({"x":x,"focus":focused,"hidden":hidden,"shutter":shutter,"friend":friend(),
		"official_x":figure(0).x,"friend_x":figure(1).x,"stamina":stamina,"shot":stage})
	return data
