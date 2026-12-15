extends RefCounted
const Book:=preload("book.gd")
const Listings:=Book.Listings
var book:Book
var id:String
var phase:="ready"
var clock:=.0
var time:=.0
var variant:=0
var revision:=0
var heading:=""
var instruction:=""
var badge:=""
var progress:=-1.
var flash:=.0
var missed:=false
var notice:=""
var status:=""
var response:=""
var theme:=""
var bpm:=100
var perfect:=0
var streak:=0
var chain:=0
var score:=0
var accepting:=true
var artist:String
var _started:=false


func _init(visit:Book,activity:String) -> void:
	book=visit
	id=activity
	artist=book.companion if book.companion!="" else book.host
	variant=int(book.memory.get(id+"_variant",0))
	theme=Listings.POSTERS[id][3]
	bpm=Listings.POSTERS[id][4]


func open() -> void:
	book.music(theme,bpm)
	preview()


func preview() -> void:
	pass


func start() -> void:
	phase="play"
	_started=true
	time=.0
	flash=.0
	progress=.0
	status=""
	perfect=0
	streak=0
	chain=0
	score=0
	accepting=true
	book.cue("pick")
	begin()


func begin() -> void:
	pass


func advance(dt:float,motion:Vector2,held:Dictionary) -> void:
	clock+=dt
	flash=maxf(.0,flash-dt)
	if phase=="play":
		time+=dt
		tick(dt,motion,held)
	else:
		idle(dt)


func tick(_dt:float,_motion:Vector2,_held:Dictionary) -> void:
	pass


func idle(_dt:float) -> void:
	pass


func command(key:String) -> void:
	if phase=="play":
		action(key)
	elif key=="accept":
		start()
	elif key in ["left","right","choice"]:
		change(-1 if key=="left" else 1)
	else:
		extra(key)


func change(direction:int) -> void:
	variant=posmod(variant+direction,3)
	book.memory[id+"_variant"]=variant
	phase="ready"
	flash=.0
	progress=-1.
	revision+=1
	book.cue("tick")
	preview()


func extra(_key:String) -> void:
	pass


func action(_key:String) -> void:
	pass


func point(_p:Vector2,_drag:bool,_release:bool) -> void:
	pass


func separate() -> bool:
	# Returning false keeps the visitor at a table until its bill is settled.
	return true


func say(text:String,bad:=false,seconds:=1.2) -> void:
	notice=text
	missed=bad
	flash=seconds


func get_point(clean:bool) -> void:
	streak+=1
	chain=maxi(chain,streak)
	if clean:
		perfect+=1


func finish(outcome:String,points:int,event:String,line:String,minutes:int,details:Dictionary={}) -> void:
	if phase!="play":
		return
	phase="result"
	progress=-1.
	flash=.0
	score=clampi(points,0,100)
	status=outcome
	response=line
	book.record(id,outcome,score,event,line,minutes,details)
	book.emit("done",outcome)
	book.cue("cheer" if outcome=="won" else "tock" if outcome=="lost" else "end")


func button(code:String,text:String,primary:=false) -> Array:
	return [code,text,primary]


func actions() -> Array:
	return [button("left","Назад"),button("accept","Начать" if phase=="ready" else "Ещё раз",true),button("right","Дальше")]


func report() -> Dictionary:
	return {"activity":id,"phase":phase,"heading":heading,"variant":variant,
		"time":time,"status":status,"progress":progress,"score":score,"line":response,
		"combo":streak,"notice":notice if flash>.0 else ""}

