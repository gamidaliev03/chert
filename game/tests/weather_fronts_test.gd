extends SceneTree
const Air:=preload("res://sim/world_weather.gd")
var failed:=0


func _initialize() -> void:
	var fronts:=0
	var onshore:=0
	var cloudy:=0
	var wet_days:=0
	var foggy:=0
	var across:=0
	var load_biggest:=.0
	var fine_days:=0
	var before:={}
	var max_seen:={}
	var report:=[]
	for day in 96:
		var rain:=.0
		var mist:=.0
		var deck:=.0
		var strongest:=0
		var dense_at:=0
		for at in range(0,1440,2):
			var t:=float(day*1440+at)
			var sky:=Air.at(t)
			var air:=Air.air(t,sky)
			if not before.is_empty():
				for channel:String in ["precipitation","ground","cloud"]:
					load_biggest=maxf(load_biggest,absf(sky[channel]-before[channel]))
				_check(air.speed<=1. and air.speed>=.0 and air.wind.is_finite(),"Скорость и направление ветра")
				if sky.precipitation>.015 and before.precipitation<=.015:
					fronts+=1
				if sky.precipitation>.045:
					_check(sky.cloud>.52,"Осадки при ясном небе "+str(sky))
				if at==0 and day!=0 and sky.ground>.013 and before.ground>.013:
					across+=1
			if sky.precipitation>rain:
				strongest=at
				rain=sky.precipitation
			if air.fog>mist:
				dense_at=at
				mist=air.fog
			deck=maxf(deck,sky.cloud)
			if at==568:
				_check(Air.at(t)==sky and Air.air(t,Air.at(t))==air,"Загрузка этого дня")
			before=sky
			max_seen=sky
		wet_days+=int(rain>.01)
		cloudy+=int(deck>.33 and rain<=.01)
		fine_days+=int(deck<.33)
		foggy+=int(mist>.43)
		onshore+=int(rain>.20 and strongest<570)
		if day<8:
			report.append([day,int(rain*100.),strongest,int(mist*100.),dense_at])
	_check(load_biggest<.195,"Погода за две минуты меняется плавно "+str(load_biggest))
	_check(wet_days>21 and onshore>3 and cloudy>8 and foggy>6 and fine_days>6,"Есть ясные, туманные, пасмурные дни и ливни в разное время")
	_check(across>0,"Вода на дороге не исчезает в полночь")
	var before_rain:=Air.at(1248.)
	var humid:=Air.air(1248.,before_rain)
	var coat:=Air.garment(.0,humid,1.,false,4.)
	var under_roof:=Air.garment(coat,humid,1.,true,2.)
	_check(coat>.3 and under_roof>0. and under_roof<coat and Air.garment(under_roof,humid,0.,true,120.)==.0,"Куртка намокает и просыхает постепенно")
	print("За 96 дней  дождь ",wet_days,"  только облака ",cloudy,"  ясно ",fine_days,"  туман ",foggy,"  ранний дождь ",onshore,"  мокрая полночь ",across,"  фронты ",fronts)
	print("Самый быстрый переход за две минуты ",load_biggest)
	print("Первая неделя [день, ливень, минута, туман, минута] ",report)
	quit(int(failed>0))


func _check(ok:bool,msg:String) -> void:
	if not ok:
		failed+=1
		if failed<5:
			push_error(msg)

