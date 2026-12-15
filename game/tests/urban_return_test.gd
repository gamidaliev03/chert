extends SceneTree

# A save from before the LOD change put the player's feet on the covered
# regional mesh. The remedy must keep the horizontal coordinates intact.
const Banks:=preload("res://world/riverback.gd")
const Link:=preload("res://core/city_link.gd")
class Trial extends "res://core/main.gd":
	func _save() -> void:
		pass

var problems:=0
var checks:=0


func _initialize() -> void:
	run.call_deferred()


func expect(ok:bool,note:String) -> void:
	checks+=1
	if not ok:
		problems+=1
		push_error(note)


func run() -> void:
	var game:=Trial.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	game.friday.room=""
	game.friday.started=true
	var rider=game.player
	var old:=Vector3(-135.60,24.28,-104.35)
	game.friday.landscape.follow(old,true)
	await physics_frame
	rider.position=old
	game._bank_contact()
	var floor_y:=Banks.sample(old.x,old.z)
	expect(rider.position.y>=floor_y and rider.position.x==old.x and rider.position.z==old.z,"Saved shoreline position repaired vertically")
	rider.position.y+=3.
	var air:Vector3=rider.position
	game._bank_contact()
	expect(rider.position==air,"Never snap the player down during a jump")
	game.driving=true
	game.car.position=old
	game._bank_contact()
	expect(game.car.position.y>=floor_y and rider.position==game.car.position,"Legacy vehicle is not trapped under the hill")
	expect(game.trips.reason()!="","Travel forbidden while driving")
	game.driving=false
	var samples:=0
	for z in range(-25,-280,-2):
		for x in [-241.,-134.,-76.,-39.,3.,71.,155.,302.]:
			var y:=Banks.sample(x,z)
			if not is_finite(y):
				continue
			rider.position=Vector3(x,y-.46,z)
			game._bank_contact()
			samples+=1
			expect(rider.position.y>=y,"No penetration %d %d"%[int(x),z])
	expect(samples>800,"Survey size")
	for id:String in Link.LOCAL:
		rider.position=old
		game._bank_contact()
		game.friday.landscape.follow(old,true)
		await physics_frame
		game.trips.menu()
		expect(game.panel=="city_link","Travel from the far shore "+id)
		game.trips.go(id)
		await physics_frame
		expect(game.trips.last_stop==id and rider.position.distance_to(Link.LOCAL[id][1])<4.0,"Landing on solid ground "+id)
		if id in ["dash","park"]:
			for tick in 16:
				game._physics_process(1./60.)
			expect(game.street_games.gates(),"Correctly staged "+id)
			game.street_games.clear()
			game.scooter.drop(game)
		else:
			game._refresh_context()
			if id in ["office","club","home","wheel"]:
				expect(game.context==("ferris" if id=="wheel" else "door_"+id),"Entry key on arrival "+id)
			expect(game.mode=="play","Travel closes its modal "+id)
	game.queue_free()
	await process_frame
	print("URBAN RETURN  %d checks, %d errors"%[checks,problems])
	quit(1 if problems else 0)
