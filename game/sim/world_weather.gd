extends RefCounted
## Calendar weather is a pure function. The same front crosses midnight,
## survives a reload and can be sampled ahead without advancing the world.
const DAY := 1440.0
const YEAR := DAY * 32.0


static func at(absolute_minute: float) -> Dictionary:
	var day := floori(absolute_minute / DAY)
	var minute := fposmod(absolute_minute, DAY)
	var season := floori(posmod(day, 32) / 8.0)
	var weather := {"season": season, "cloud": 0.0, "precipitation": 0.0, "ground": 0.0}
	if day==0:
		# The opening Friday has a scheduled evening squall in the script.
		weather.cloud = smoothstep(1134.0, 1203.0, minute) * (1.0 - smoothstep(1290.0, 1368.0, minute))
		weather.precipitation = smoothstep(1200.0, 1218.0, minute) * (1.0 - smoothstep(1270.0, 1296.0, minute))
		weather.ground = smoothstep(1201.0, 1248.0, minute) * (1.0 - smoothstep(1295.0, 1402.0, minute))
		return weather
	# Evaluate yesterday and tomorrow too. We don't roll anything on a save
	# or boundary. A second narrow bank follows some of the larger lows.
	for origin:int in range(day-1, day+2):
		if origin<=0 or origin==2:
			continue
		var phase:=float(origin)
		var annual:=cos((phase-3.0)*TAU/32.0)
		var low:=clampf(.472+.27*sin(phase*1.124+.13)+.19*sin(phase*.497+1.18)-annual*.064,.04,1.)
		if low<.212:
			continue
		var clock:=804.+468.*sin(phase*1.806+1.53)+100.*cos(phase*.428)
		if origin==1:
			clock=810.
		elif origin==3:
			clock=1020.
		var local_minute:=absolute_minute-DAY*phase-clock
		var width:=94.+190.*low+61.*sin(phase*1.425+.23)
		_bank(weather,local_minute,low,width,annual)
		if low>.615:
			_bank(weather,local_minute+width*1.26,low*.81,width*.59,annual)
	return weather


static func _bank(out:Dictionary, t:float, low:float, width:float, summer:float) -> void:
	if t < -width*1.36 or t > width*1.91+180.:
		return
	# A leading veil, then low clouds and the falling edge. Precipitation
	# needs both enough moisture and an actual cloud deck.
	var rise:=smoothstep(-width*1.36,-width*.25,t)
	var lift:=1.-smoothstep(width*.21,width*1.14,t)
	var bank:=rise*lift*clampf(.17+low*1.07,.11,1.)
	out.cloud=maxf(out.cloud,bank)
	var moisture:=smoothstep(.38,.91,low)
	if moisture<=.0:
		return
	var rain:=moisture*smoothstep(.53,.97,bank)
	var swell:=.77+.23*sin(.037*t+width*.035)
	var depth:=rain*swell*smoothstep(-width*.68,-width*.15,t)*(1.-smoothstep(width*.18,width*.73,t))
	out.precipitation=maxf(out.precipitation,depth)
	# Wet pavement lags behind the front. The tail is longer in winter.
	var water:=moisture*smoothstep(.53,.97,clampf(.17+low*1.07,.11,1.))
	var drying:=1.-smoothstep(width*.46,width*1.25+144.-summer*36.,t)
	out.ground=maxf(out.ground,water*smoothstep(-width*.535,width*.16,t)*drying)


static func air(t:float, weather:Dictionary) -> Dictionary:
	var days:=t/DAY
	var sun:=cos((days-.55)*TAU)
	var summer:=cos((days-3.)*TAU/32.)
	var rain:=float(weather.precipitation)
	var wet:=float(weather.ground)
	var clouds:=float(weather.cloud)
	var humidity:=clampf(.55-.19*sun+.138*sin(days*1.37+.16)+.25*wet+.19*clouds,.22,1.)
	var pressure:=sin(days*1.124+.13)
	var speed:=clampf(.20+.135*cos(days*2.1)+.055*sun+.23*clouds+.37*rain,.03,1.)
	var heading:=.6+.84*sin(days*.703)-.37*pressure
	var breeze:=Vector2(cos(heading),sin(heading))*speed
	# The river valley pools cool air before sunrise. Mist burns off with
	# daylight or wind, not at the instant the calendar flips.
	var dawn:=smoothstep(.22,.975,cos((days-.205)*TAU))
	var dew:=smoothstep(.52,.884,humidity)*(1.-smoothstep(.115,.47,speed))
	var fog:=clampf(dawn*dew*(.87-.093*summer)+.126*wet+.087*rain,.0,.95)
	var temperature:=7.8+16.*summer+5.23*sun-3.8*clouds-1.6*rain
	# Advect a seamless layer across the sky. Absolute distance rather
	# than TIME avoids a discontinuity on pause/resume and after loading.
	var sheet:=Vector2(.00178*t+.85*sin(.0017*t),.00083*t+.53*sin(.0022*t+.43))
	return {"fog":fog,"humidity":humidity,"wind":breeze,"speed":speed,"sheet":sheet,"temp":temperature}


static func garment(previous:float, air_mass:Dictionary, amount:float, sheltered:bool, seconds:float) -> float:
	var wet:=clampf(previous,.0,1.)
	if amount>.003 and not sheltered:
		return minf(1.,wet+amount*seconds*.095)
	var dry:=.005+.0046*float(air_mass.get("speed",.0))+.006*(1.-float(air_mass.get("humidity",.5)))
	if sheltered:
		dry+=.012
	return maxf(.0,wet-dry*seconds)


static func name(weather:Dictionary, atmosphere:Dictionary) -> String:
	if weather.precipitation>.07:
		if weather.season==2:
			return "Снегопад" if weather.precipitation>.55 else "Снег"
		return "Ливень" if weather.precipitation>.58 else ("Дождь" if weather.precipitation>.25 else "Моросит")
	if atmosphere.fog>.36:
		return "Туман"
	if weather.cloud>.68:
		return "Пасмурно"
	return "Облачно" if weather.cloud>.28 else "Ясно"

