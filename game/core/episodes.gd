extends RefCounted

## All independent street scenes share one entry point. They temporarily own
## the camera, focus and movement. The settlement callback runs only once.
const Nightlife:=preload("res://core/nightlife/nightlife.gd")
const Neighbors:=preload("res://core/neighbors/neighbors.gd")
const Pawn:=preload("res://core/pawn/pawn.gd")
const Minibus:=preload("res://core/minibus/minibus.gd")
const Council:=preload("res://core/council/council.gd")
const Zone:=preload("res://core/zone/zone.gd")
const Pursuit:=preload("res://core/pursuit/pursuit.gd")
const Collectors:=preload("res://core/collectors/collectors.gd")
var game
var scenes:Dictionary={}
var key:=""
var host
var callback:=Callable()
var last:={}
var serial:=0


func _init(owner) -> void:
	game=owner
	scenes={
		"nightlife":Nightlife.new(owner),"council":Council.new(owner),"minibus":Minibus.new(owner),
		"pawn":Pawn.new(owner),"neighbors":Neighbors.new(owner),
		"zone":Zone.new(owner),"collectors":Collectors.new(owner),"pursuit":Pursuit.new(owner)
	}
	scenes.unpaid=preload("res://core/unpaid/episode.gd").new(owner)


func open(which:String,done:Callable,options:Dictionary={}) -> bool:
	if not scenes.has(which) or host!=null or game.mode not in ["play","modal","title"]:
		return false
	game.scooter.drop(game)
	game.input_buffer=.0
	if game.driving:
		game.car.speed=.0
		game.car.velocity=Vector3.ZERO
		game.sound.transport_speed(.0,false)
	key=which
	host=scenes[which]
	serial+=1
	callback=done
	host.start(_finished.bind(serial),options)
	if host!=null and not host.active():
		stop()
		return false
	return true


func _finished(result:Dictionary,token:int) -> void:
	if token!=serial or not host:
		return
	var target:=callback
	last=result.duplicate(true)
	callback=Callable()
	host=null
	key=""
	if target.is_valid():
		target.call(result)
	else:
		game._close()


func active() -> bool:
	return host!=null


func stop() -> void:
	callback=Callable()
	serial+=1
	if host!=null:
		var scene=host
		host=null
		key=""
		scene.stop()


func step(dt:float) -> void:
	if host:
		host.step(dt)
		if game.get("qa") and key!="neighbors" and (Engine.get_process_frames()%3==0 or not host):
			game._publish_qa()


func input(event:InputEvent) -> void:
	if host:
		host.input(event)


func focus_lost() -> void:
	if host:
		host.focus_lost()


func report() -> Dictionary:
	return {"key":key,"data":host.report() if host!=null else {},"last":last}

