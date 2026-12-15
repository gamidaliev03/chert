extends SceneTree

const Hill := preload("res://audio/market_hill.gd")
var issues := 0

class Options extends RefCounted:
	var score_on := true

class Session extends RefCounted:
	var sound := Options.new()


func _initialize() -> void:
	_test.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		printerr("Ошибка · ",what)
		issues += 1


func _test() -> void:
	for key in ["SFX","Ambience","Music"]:
		if AudioServer.get_bus_index(key)<0:
			var index := AudioServer.bus_count
			AudioServer.add_bus(index)
			AudioServer.set_bus_name(index,key)
	var scene := Session.new()
	var mixer := Hill.new()
	root.add_child(mixer)
	var gui := DisplayServer.get_name()!="headless"
	for i in 3:
		mixer.start(scene,i)
		await process_frame
		var song := mixer.music.stream as AudioStreamOggVorbis
		_check(is_instance_valid(song),"Музыка "+str(i))
		if song == null:
			continue
		_check(song.resource_path.ends_with("/"+Hill.TRACKS[i]+".ogg"),"Музыка трассы")
		_check(song.loop and song.loop_offset==.0 and song.get_length()>68. and song.get_length()<90.,"Длина и повтор")
		_check(mixer.music.bus==&"Music" and mixer.beds.wind.bus==&"Ambience" and mixer.beds.tyres.bus==&"SFX","Шины")
		_check(mixer.get_child_count()==15,"Плееры переиспользуются")
		for key: String in Hill.BEDS:
			var loop := mixer.beds[key].stream as AudioStreamOggVorbis
			_check(loop!=null and loop.loop and loop.get_length()>=1.9,key)
		for n in 64:
			mixer.step(.016,0.,0.,true,0.,0.,0.)
		_check(mixer.music.volume_db > -16. and mixer.beds.tyres.volume_db < -63.,"На старте слышна только музыка")
		for key: String in Hill.EVENTS:
			var fx := mixer._voices.get(key) as AudioStreamOggVorbis
			_check(fx!=null and not fx.loop and fx.get_length()>.12,key)
			mixer.event(key)
			_check(mixer.channels[mixer._choice].stream==fx,"Пуск "+key)
			var index: int = mixer._choice
			mixer.event(key)
			_check(mixer._choice==index,"Защита от двойного события "+key)
			mixer.step(.08,13.,0.,true,0.,0.,0.)
		for n in 60:
			mixer.step(.02,21.,.81,true,.9,.89,.98)
		_check(mixer.beds.tyres.pitch_scale>1.48 and mixer.beds.basket.volume_db>-23.,"Тележка с разгону")
		_check(mixer.beds.wind.volume_db>-23. and mixer.beds.brake.volume_db>-21. and mixer.beds.skid.volume_db>-21.,"Ветер и торможение")
		if gui:
			_check(mixer.music.playing and mixer.beds.tyres.playing,"Потоки запущены")
		mixer.hold(true)
		if gui:
			_check(mixer.music.stream_paused and mixer.beds.tyres.stream_paused,"Пауза плееров")
		var pos := mixer._choice
		var v: float = mixer.beds.tyres.pitch_scale
		mixer.step(.12,0.,0.,false,.0,.0,.0)
		mixer.event("land")
		_check(mixer._choice==pos and mixer.beds.tyres.pitch_scale==v,"Пауза без утечек")
		mixer.hold(false)
		await process_frame
		if gui:
			_check(mixer.music.playing and not mixer.music.stream_paused,"Возврат на трассу")
		scene.sound.score_on = false
		for n in 80:
			mixer.step(.02,21.,1.,false,.0,1.,.8)
		_check(mixer.beds.tyres.volume_db < -64. and mixer.beds.wind.volume_db > -22.,"На лету остаётся ветер")
		_check(mixer.music.volume_db < -64. and not mixer.music.playing,"Музыка выключена настройкой")
		scene.sound.score_on = true
		for n in 75:
			mixer.step(.02,11.,0.,true,.0,.0,.5)
		_check(mixer.music.volume_db>-16.,"Вернули музыку")
		mixer.stop()
		for player: AudioStreamPlayer in mixer.get_children():
			_check(not player.playing and player.stream==null,"Полный выход со склона")
	mixer.queue_free()
	await process_frame
	if gui:
		# The audio thread frees queued Ogg voices on its next mixes.
		await create_timer(.38).timeout
	if issues==0:
		print("Тормоза потом · 3 трассы, 5 шумов, 12 перебивок, скорость, пауза, меню и освобождение")
	quit(issues)
