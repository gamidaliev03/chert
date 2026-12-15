extends SceneTree
## The host stores JSON in memory. This exercises the real _save contract
## and case boundary without reading or altering anybody's user:// slot.
const Zone:=preload("res://core/zone/zone.gd")
const Rep:=preload("res://sim/infamy.gd")

class Display extends CanvasLayer:
	var reduced:=true
	var touch:=false
	func clear_overlay() -> void:
		pass

class City extends Node3D:
	var _sun:=DirectionalLight3D.new()
	func _ready() -> void:
		add_child(_sun)

class Sound extends Node:
	var greenlight:=true
	func ambience(enabled:bool) -> void:
		greenlight=enabled
	func hush() -> void:
		pass

class Game extends Node3D:
	var hud:=Display.new()
	var world:=City.new()
	var sound:=Sound.new()
	var camera:=Camera3D.new()
	var panel:="court"
	var mode:="modal"
	var reset_camera:=false
	var muted:=true
	var screen_quality:=0
	var infamy
	var saves:=0
	var raw:=""
	func _ready() -> void:
		for node in [hud,world,sound,camera]:
			add_child(node)
		camera.make_current()
	func _save() -> void:
		saves+=1
		raw=JSON.stringify(infamy.state)

const OPTIONS:={"reason":"traffic","witnesses":["timur","olya"],"crew":["sanya"],"minutes":2160}
var game:=Game.new()
var host:=Zone.new(game)
var failures:=0
var calls:=[]
var frame:=1./60.


func _initialize() -> void:
	_run.call_deferred()


func _key(code:int,on:bool) -> void:
	var k:=InputEventKey.new()
	k.physical_keycode=code
	k.pressed=on
	host.input(k)


func _tap(code:int) -> void:
	_key(code,true)
	_key(code,false)


func _pad(code:int) -> void:
	var key:=InputEventJoypadButton.new()
	key.button_index=code
	key.pressed=true
	host.input(key)
	key.pressed=false
	host.input(key)


func _check(value:bool,description:String) -> void:
	if value:
		return
	failures+=1
	printerr("FAIL ",description)


func _receive(data:Dictionary) -> void:
	_check(game.mode=="modal" and game.panel=="court","callback after modal state restored")
	_check(root.get_camera_3d()==game.camera and game.hud.visible and game.world._sun.visible,"restored prior camera and HUD")
	calls.append(data)


func _go(command:String) -> void:
	_tap(KEY_M)
	for _j in 14:
		if host.chapter.selection()==command:
			break
		_tap(KEY_DOWN)
	_tap(KEY_E)
	for _j in 555:
		if host.chapter.mode!="walk":
			break
		host.step(frame)
	_check(host.chapter.mode=="talk","navigated to "+command)


func _start() -> void:
	_check(host.start(_receive,OPTIONS),"start")
	_check(not host.start(_receive),"reject duplicate")
	_check(game.mode=="zone" and not game.world._sun.visible and not game.sound.greenlight and not game.hud.visible,"exclusive scene")
	_check(root.get_camera_3d()==host.arena.camera,"live camera")


func _run() -> void:
	root.add_child(game)
	await process_frame
	var before:=get_node_count()
	_start()
	_tap(KEY_ENTER)
	var p:=host.chapter.position
	_key(KEY_W,true)
	for _n in 27:
		host.step(frame)
	_check(host.chapter.position.distance_to(p)>.72,"walk forward")
	host.focus_lost()
	p=host.chapter.position
	host.step(.168)
	_check(host.chapter.paused and host.chapter.position==p and host.inputs.movement()==Vector2.ZERO,"loss of focus freezes motion")
	_pad(JOY_BUTTON_A)
	_check(not host.chapter.paused and host.inputs.pad,"gamepad resumes")
	host.stop()
	host.stop()
	await process_frame
	await process_frame
	_check(game.saves==0 and calls.is_empty(),"silent close outside the campaign")
	_check(get_node_count()==before,"all nodes retire")
	game.infamy=Rep.new({"minute":2776,"meal":"sanya_paid"})
	game.infamy.book.story.court={"current":{"phase":"zone","key":"court/1","sentence":2160}}
	game.infamy.book.acts["car/cherry"]={"kind":"ride","owner":"sanya","caption":"Угнал машину Санька.","back":false}
	game.infamy.state.contracts["d"]={"borrower":"hero","lender":"bank","kind":"bank","principal":5410,"interest":0,"issued":0,"due":2700,"closed":""}
	_start()
	_check(host.chapter.book.memories.has("table") and host.chapter.book.memories.has("tray") and host.chapter.book.memories.has("beat"),"personal history is read from acts, the bill and credit")
	_pad(JOY_BUTTON_A)
	_go("go_table")
	_tap(KEY_UP)
	_tap(KEY_E)
	_check(host.chapter.words.contains("Санька"),"specific street memory")
	_tap(KEY_E)
	_tap(KEY_E)
	_tap(KEY_BACKSPACE)
	_go("go_pairs")
	_tap(KEY_E)
	for _n in 37:
		host.step(.1)
	var view:Array=host.report().activity.view
	_check(view.count(-1)==8,"socks turn over")
	var cloth:Array=host.chapter.action.socks
	_tap(KEY_1+cloth.find(2))
	_tap(KEY_1+cloth.rfind(2))
	_check(host.chapter.action.paired.size()==2 and game.saves>=4,"partial progress written")
	_tap(KEY_P)
	_tap(KEY_UP)
	_tap(KEY_E)
	_check(calls.size()==1 and calls[0].outcome=="left","save then leave")
	game.infamy=Rep.new(JSON.parse_string(game.raw))
	var prior:=game.raw
	_check(host.start(_receive,{"reason":"practice"}),"practice open")
	_tap(KEY_E)
	host.stop()
	_check(prior==game.raw,"practice never overwrites the case")
	var legacy:=OPTIONS.duplicate(true)
	legacy.case_key="old_sentence/1"
	_check(host.start(_receive,legacy),"older court case")
	_check(host.chapter.mode=="intro" and not host.chapter.book.restored and host.chapter.book.card.case==legacy.case_key,"unrelated sentence does not inherit a different stay")
	host.stop()
	_start()
	_check(host.chapter.paused and host.chapter.mode=="pairs" and host.chapter.action.paired.size()==2,"reload partial pair game")
	_check(host.chapter.book.card.answers.get("table","")=="open","personal response survives")
	_tap(KEY_ESCAPE)
	_tap(KEY_P)
	_tap(KEY_DOWN)
	_tap(KEY_E)
	_go("go_gate")
	_tap(KEY_DOWN)
	_tap(KEY_E)
	_tap(KEY_DOWN)
	_tap(KEY_E)
	_tap(KEY_E)
	_check(host.chapter.mode=="stamp","chose all listed witnesses")
	for _n in 543:
		if host.chapter.mode!="stamp":
			break
		host.step(frame)
		var g:=host.chapter.action
		if host.chapter.mode=="stamp" and g.press<=.0 and absf(g.stamp_spot-g.stamp_x)<.143:
			_tap(KEY_SPACE)
	_check(host.chapter.page=="sign","before final signature")
	_tap(KEY_DOWN)
	_tap(KEY_E)
	_tap(KEY_E)
	host.step(.1)
	_tap(KEY_E)
	_tap(KEY_E)
	host.step(frame)
	host.stop()
	_check(calls.size()==2 and calls[1].outcome=="won" and calls[1].told==["sanya","timur","olya"] and calls[1].snitch,"court receives consent and names once")
	_check(not game.infamy.book.story.has("zone_session"),"released case clears the checkpoint")
	await process_frame
	await process_frame
	_check(get_node_count()==before,"no nodes left after repeated stays")
	if failures==0:
		print("PASS Zone life cycle, five entries, campaign save/reload, untouched practice, distinct street reactions and ",game.saves," in-memory saves.")
	quit(1 if failures else 0)

