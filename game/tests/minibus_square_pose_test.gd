extends SceneTree

## Standalone rigs plus the live tests' separate ray checks on the quay.
const Round:=preload("res://sim/minibus/plaza_round.gd")
const Stage:=preload("res://core/minibus/plaza_stage.gd")
const Fare:=preload("res://sim/minibus/fare.gd")
const Yard:=Stage.Yard
const FACE:=["galya","lida","lekha","timur","rita","petrovich","sanya","mikhailych","zhenya"]
var errors:=0
var frames:=0
var cases:=0
var bounds:=Vector3.ZERO
var musicians:=0
var camera_tests:=0


func _initialize()->void:
	_run.call_deferred()


func _ok(match_item:bool,item:String)->void:
	if match_item:
		return
	errors+=1
	if errors<=12:
		push_error(item)


func _cabinet(stage:Stage)->void:
	var table_y:=stage.table_point.y+Yard.DESK
	var gap:=absf(stage.tray.position.y-.0195-table_y)
	bounds.z=maxf(bounds.z,gap)
	_ok(gap<.0015,"Поднос касается скатерти")
	for j in 3:
		var bottle:Node3D=stage.tray.get_node("Лимонад"+str(j))
		_ok(absf(bottle.position.y-.028)<.0003,"Напиток стоит на подносе")


func _at_stage(info:Dictionary,idx:int)->void:
	var r:=Round.new(info,false,idx%4==0)
	var stage:=Stage.new()
	root.add_child(stage)
	stage.build(r,7. if idx%2==0 else 21.)
	var first:=stage.folks.active_guest
	_ok(first.get_meta("clock_id")==info.id and stage.folks.riders.size()==2,"Пришёл приглашённый")
	if r.kind=="tea":
		_cabinet(stage)
	elif r.kind=="concert":
		_ok(stage.spoons.size()==2 and stage.tips.size()==3 and stage.accordion!=null,"Два инструмента готовы")
		_ok(stage.find_child("print",true,false)!=null if info.picture else stage.find_child("print",true,false)==null,"Снимок в футляре")
		musicians+=1
	else:
		_ok(stage.soft.size()==2,"Подушки с обеих сторон")
	for j in 412:
		if r.state=="ready" and j==5:
			r.command("act")
		if r.kind=="concert" and r.due<r.melody.size() and r.clock>=r.scheduled(r.due)-.011:
			r.command(r.LANES[r.melody[r.due]])
		var axis:=1. if r.kind=="rematch" else clampf((-r.support-r.tilt_v*.12)*1.66,-1.,1.)
		r.tick(1./20.,axis)
		for event:Dictionary in r.events:
			stage.react(event.code,r)
		r.events.clear()
		stage.pose(r,1./20.)
		frames+=1
		if r.kind in ["concert","rematch"] or r.kind=="tea" and r.state=="won":
			for cast:Node3D in stage.folks.riders:
				var skull:Vector3=cast._head.global_position
				_ok(stage.camera.is_position_in_frustum(skull),"Лицо в кадре "+str(info.id)+" "+str(r.kind))
				camera_tests+=1
		if r.kind=="tea" and r.state=="play" and r.progress>.01:
			_ok(stage.camera.is_position_in_frustum(stage.tray.global_position),"Поднос в кадре")
			camera_tests+=1
		if r.state in ["lost","won"] and r.age>2.02:
			break
	_ok(r.state=="won","Завершить "+str(r.kind))
	if r.kind=="tea":
		_cabinet(stage)
	var status:=stage.contacts()
	bounds.x=maxf(bounds.x,status.max_palms)
	bounds.y=maxf(bounds.y,status.max_feet)
	_ok(status.max_palms<.009 and status.max_feet<.009,"Предельные зазоры "+str(status))
	stage.free()
	cases+=1


func _run()->void:
	var data:={"minute":619,"population_seed":17346}
	var residents:=Fare.Population.new(data)
	var book:=Fare.new(Fare.Rep.new(data),residents)
	for i in 15:
		var action:=i%5
		var selected:Dictionary=book.plan("brod","bereg","23",17)
		var row:Dictionary=selected.passengers[action]
		var id:=str(FACE[i]) if i<FACE.size() else str(row.id)
		if not residents.people.has(id):
			id=str(row.id)
		book.history.runs=i+1
		for kind:String in ["tea","concert","rematch"]:
			book.history.invitation={"id":id,"kind":kind,"name":residents.people[id].name,"seat":action,"until":1440,"to":"brod"}
			var info:=Round.Ticket.profile(book.history,residents)
			info.picture=(i%2==0)
			_at_stage(info,i)
			await process_frame
	print("Встречи на площади · ",cases," сцен, ",frames," кадров, ",camera_tests," проверок камеры. Предел в мм для рук, обуви, подноса ",bounds*1000.,". Ошибок ",errors)
	quit(1 if errors else 0)
