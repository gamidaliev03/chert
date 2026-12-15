extends RefCounted

## Shared by the exterior display and the people inside. Only the permanent
## local cast use this schedule. Members of Population use their own clocks.
static func seed_for(id: String) -> int:
	return 0 if id=="garden_00" else absi(id.hash())


static func night(minute: int) -> float:
	var hour := posmod(minute,1440)/60.
	return 1.-smoothstep(5.25,7.85,hour)+smoothstep(17.8,21.16,hour)


static func status(seed_id: int,flat: int,minute: int) -> Dictionary:
	var floor_index := flat/2
	var shift := absi((str(seed_id)+"/"+str(floor_index)).hash())
	var primary := (seed_id+floor_index+1)%2
	var time := posmod(minute,1440)
	var start := 397+shift%132
	var end := start+424+shift%149
	if (seed_id+floor_index)%4==2:
		start += 243
		end += 245
	if (seed_id+floor_index)%4==3:
		start += 128
		end += 244
	if flat%2!=primary:
		start = 1190+shift%118
		end = 360+shift%58
		if (seed_id+floor_index)%3==0:
			start = 1081+shift%49
			end = 1360+shift%48
	var away := time>=start and time<end if start<end else time>=start or time<end
	var asleep := not away and (time<343+shift%110 or time>=1349+shift%77)
	var returning := posmod(end-time,1440) if away else 0
	return {"away":away,"asleep":asleep,"return_in":returning}


static func text(minute: int) -> String:
	var now := posmod(minute,1440)
	return "%02d:%02d"%[now/60,now%60]


static func warmth(minute: int) -> Color:
	return Color("#ffd79b").lerp(Color("#ffb56d"),night(minute))

