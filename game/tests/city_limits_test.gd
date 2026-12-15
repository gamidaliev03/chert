extends "res://tests/serial_play_test.gd"

## Check both quick travel and voluntary country roads on a real campaign.
const Blocks:=preload("res://sim/blocks.gd")


func _run_episode() -> void:
	var land=world.regions
	var user=game.player
	var links=game.trips
	links.blocks.fit(land)
	var map=links.blocks
	var doors:=0
	var lost:=[]
	for source:Dictionary in [land._sites,land._stops,land._homes]:
		for key:String in source:
			var point:Vector3=source[key]
			if point.is_finite():
				doors+=1
				if map.probe(Blocks.from3(point))<0.:
					lost.append(key)
	_check(lost.is_empty(),"No isolated address "+str(lost))
	var bank:int=story.campaign.ledger.balance("hero")
	var before:float=story.absolute_minute
	var original:int=serial.rules.data.revision
	var homes:=0
	for hub:String in Blocks.HUBS+Blocks.STATIONS:
		links.menu(2)
		if game.panel!="city_link":
			_check(false,"Could not call Sanya at "+hub)
			return
		links.go(hub)
		await physics_frame
		_check(links.last_stop==hub and game.mode=="play","Arrived "+hub)
		_check(map.label(Blocks.from3(user.position))==hub,"Correct neighbourhood "+hub+" "+str(user.position))
		_check(game.safe_feet.distance_to(user.position)<.05,"Valid checkpoint "+hub)
		homes+=1
	for j in 3:
		for k in 5:
			links.menu(2)
			links.villages(j)
			var id:String=links.ids[k]
			links.go(id)
			await physics_frame
			_check(links.last_stop==id and user.position.distance_to(land.stop(id+"_station"))<8.,"Village "+id)
			_check(map.label(Blocks.from3(user.position))==id,"No rural grey zone "+id)
			homes+=1
	_check(story.campaign.ledger.balance("hero")==bank and story.absolute_minute>before,"Time passes on the road. No withdrawal.")
	_check(int(serial.rules.data.revision)==original,"Does not collect or skip a scene")
	links.menu()
	_check(links.featured=="next" and links.ids[1]=="next","Sanya knows the next story beat")
	links.go(links.featured)
	await physics_frame
	_check(game.mode=="play" and user.position.distance_to(serial.fulldestination().at)<6.1,"Taken to the right story site")
	_check(serial.rules.data.phase=="invite","Encore does not start itself "+str(serial.rules.data.phase))
	links.menu(1)
	for id:String in links.NEIGHBORHOOD:
		links.go(id)
		await physics_frame
		_check(links.last_stop==id and game.mode=="play","Reached neighbourhood "+id)
		_check(map.label(Blocks.from3(user.position))=="brod","Same city "+id)
		links.menu(1)
	game._close()
	var far:=Vector3(1.,0.,302.)
	while map.probe(Blocks.from3(far))>-.1:
		far.z+=1.
	_check(far.z<389.,"End of Sadovaya near the last houses")
	var last:=far-Vector3.BACK*.1
	while map.probe(Blocks.from3(last))<.0:
		last.z-=.12
	far=last+Vector3.BACK*.15
	links._arrival_guard=.0
	user.position=last
	links.border(.016,last)
	user.position=far
	links.border(.016,last)
	_check(game.panel=="city_gate" and game.mode=="modal" and user.position==last,"Offer a route at the end of the street")
	links.back_inside()
	_check(game.mode=="play" and absf(user.heading)<.1,"Back toward the city")
	links._arrival_guard=.0
	links.border(.016,last)
	user.position=far
	links.border(.016,last)
	links._road_permission()
	user.position+=Vector3.BACK*10.
	links.border(4.,far)
	_check(game.mode=="play" and links._past_border,"Country road is an explicit choice")
	links.menu()
	links.go("center")
	_check(not links._past_border and user.position.distance_to(links.LOCAL.center[1])<4.,"Returned from backroads")
	story.story_journal()
	_check(game.panel=="campaign_journal","Open the campaign log after Friday")
	print("COMPACT CITY  ",doors," addresses  ",homes," terminals plus nine neighbourhoods")

