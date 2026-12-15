extends "res://tests/serial_play_test.gd"

func _run_episode() -> void:
	game._close()
	var lens=game.lens
	lens.set_process(false)
	game.player.position=Vector3(-1.,.01,203.)
	game.car.position=game.player.position
	game.camera.position=game.player.position+Vector3(.2,2.,4.)
	game.driving=true
	var original:=game.camera.position as Vector3
	for fps:int in [24,30,60,144]:
		lens.clear()
		var dt:=1./fps
		game.car.speed=16.
		game.car._steering=.24
		for n in fps:
			game.camera.look_at(game.player.position+Vector3.UP)
			lens._process(dt)
		_check(lens.frame.visible and lens.power>.6 and absf(lens.bank)>.003,"Motion engages "+str(fps))
		_check(game.camera.position==original and game.camera.h_offset==0.,"No camera translation")
		var seen:int=lens.events
		game.fx.impact(game.player.position+Vector3.LEFT,1.8,true)
		game.car.speed=0.
		game.car._steering=.0
		lens._process(dt)
		_check(lens.events>seen and lens.wave.length()>.0001,"Actual hit stimulates response")
		game.fx.shock=.0
		for n in fps*2:
			game.camera.look_at(game.player.position+Vector3.UP)
			lens._process(dt)
		_check(not lens.frame.visible and lens.wave.length()<.00001 and absf(lens.bank)<.0001,"Rest is steady")
	game.car.speed=15.
	for n in 30:
		lens._process(.016)
	_check(lens.frame.visible,"Before pause")
	game.mode="modal"
	lens._process(.016)
	_check(not lens.frame.visible,"No blur behind menus")
	game.mode="play"
	game.hud.reduced=true
	for n in 30:
		lens._process(.016)
	_check(not lens.frame.visible and lens.power==.0,"Calm")
	game.hud.reduced=false
	lens.blur=0
	for n in 30:
		lens._process(.016)
	_check(not lens.frame.visible,"Shutter independently switchable")
	for choice in lens.PALETTES.size():
		lens.stock=choice
		game.hud.reduced=true
		lens._process(.016)
		_check(lens.frame.visible==(choice!=0),"Цвет в спокойном режиме "+str(choice))
		_check(lens.shader.get_shader_parameter("stock")==choice,"Палитра")
		if choice!=0:
			_check(lens.shader.get_shader_parameter("run")==.0 and lens.shader.get_shader_parameter("flash")==.0 and lens.shader.get_shader_parameter("sweep")==Vector2.ZERO,"На паузе нет следов движения")
	game.mode="title"
	lens._process(.016)
	_check(not lens.frame.visible,"Фильтр не влияет на заставку и титры")
	lens.stock=0
	game.hud.reduced=false
	game.mode="play"
	print("Оптика · 24, 30, 60, 144 кадра, поворот, удар, остановка, пауза и настройки.")

