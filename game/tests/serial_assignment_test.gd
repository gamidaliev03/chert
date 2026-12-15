extends "res://tests/serial_tour_test.gd"

const Assignment := preload("res://sim/serial_assignment.gd")
const Effects := preload("res://core/serial_field_effects.gd")


func _initialize() -> void:
	var run := start(true)
	city(run,true)
	for id in ["depot","fish","music"]:
		trip(run,id,true)
	play(run,"front")
	play(run,"escort")
	while run.data.phase == "reckoning":
		play(run, str(run.menu().rows[0][0]))
	for command in ["pay","pay","together","horn"]:
		play(run,command)
	_clocks()
	_audio()
	_live(restored(run.state))
	_delegation(restored(run.state))
	if failures == 0:
		print("Редакция · 160 заездов, 20 хороших и 20 дурных историй, помощник, гонорар и повторная загрузка")
	quit(failures)


static func drive(trial: Assignment, side: int) -> Vector2:
	# Only information that is visible to the player. Keys and time are the
	# sole inputs, no forced catches or modifications of object transforms.
	var delta := trial.target(side) - trial.x
	var v := trial.speed
	var dist := absf(delta)
	var axis := signf(delta)
	var button := false
	match trial.mode:
		Assignment.ROAD:
			button = dist < .38 + v*v/36.
			if button:
				axis = .0
		Assignment.RIVER:
			if trial.progress < 6.5:
				delta = -trial.x
				axis = signf(delta)
				if absf(delta) < .55:
					axis = .0
				if trial.stage == "ready":
					axis = 1.
			else:
				button = dist < .55 + v*v/20.
				if button:
					axis = .0
		Assignment.MAGNET:
			var gap := delta - v*.27
			axis = signf(gap) if absf(gap) > .33 else .0
			button = trial.stage == "play" and absf(v) < 1.6 and absf(trial.magnet_head() - trial.target(side)) < .40
		Assignment.TRAY:
			button = dist < .17 + v*v/64.
			if button:
				axis = .0
	return Vector2(axis, 1. if button else 0.)


func _audio() -> void:
	var checksums := {}
	for key: String in [Assignment.RIVER, Assignment.ROAD, Assignment.MAGNET, Assignment.TRAY, "cable"]:
		var stream := Effects.tone(key)
		var bytes := stream.data
		check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin == 0 and stream.loop_end*2 == bytes.size(),"Замкнутый звук "+key)
		check(stream.get_length() == .5 and stream == Effects.tone(key),"Кэш звука "+key)
		var peak := 0
		var power := .0
		for i in stream.loop_end:
			var v := bytes.decode_s16(2*i)
			peak = maxi(peak,absi(v))
			power += float(v)*float(v)
		var rms := sqrt(power/float(stream.loop_end))
		var seam := absi(bytes.decode_s16(0)-bytes.decode_s16(bytes.size()-2))
		check(peak<31500 and rms>1500. and seam<rms,"Уровни и стык "+key+" · "+str([peak,rms,seam]))
		checksums[hash(bytes)] = key
	check(checksums.size()==5,"Разные дорожки для мотора, реки, подноса, магнитной лебёдки и фуникулёра")


static func simulate(trial: Assignment, side: int, fps: int) -> void:
	for frame in 22*fps:
		if trial.result != -1:
			break
		var input := drive(trial, side)
		if (input.y > .5) != trial.brake:
			trial.action(input.y > .5)
		trial.tick(1./fps,input.x)


func _clocks() -> void:
	check(Tour.NEWS.size()==Assignment.EDITIONS.size(),"Двадцать выпусков")
	for id: String in Tour.NEWS:
		if not Assignment.EDITIONS.has(id):
			check(false,"Нет репортажа " + id)
			continue
		for fps in [20,30,60,120]:
			var trial := Assignment.new(id)
			for side in 2:
				trial.reset()
				trial.tick(89.,0.)
				check(trial.elapsed == 0. and trial.result == -1,"До первого нажатия часы не идут")
				simulate(trial,side,fps)
				check(trial.result == side and trial.stage == "done" and trial.elapsed > .7,
					"Не пройдено %s · %d fps · №%d · x %.2f, целились %.2f, время %.3f" % [
						id,fps,side,trial.x,trial.target(side),trial.elapsed])
				var t := trial.elapsed
				trial.tick(3.,-1.)
				trial.action(true)
				check(trial.elapsed==t and trial.result==side,"После финиша часы остановились")
	var lift := Assignment.new("plotina")
	lift.action(true)
	for i in 80:
		lift.tick(1./60.,0.)
	check(lift.stage=="play" and lift.result==-1 and lift.attempts==1,"Промах возвращает управление")
	var held := Assignment.new("zavodskoe")
	held.tick(20.,1.)
	check(held.elapsed <= .251,"Не догоняем время после возврата к вкладке")


func _accept(tour: Tour, side: int) -> void:
	var target := tour.target()
	var stamp := tour.run.stamp()
	var actor := str(target.speaker)
	var trust := int(tour.run.data.trust.get(actor,0))
	var issue := int(tour.data.jobs[tour.town()].issued)
	var trial := Assignment.new(tour.town(),issue)
	var before := tour.run.cash()
	check(not tour.act(stamp,"field",target.people),"Без сцены нет репортажа")
	check(not tour.act(stamp,"field",target.people,trial),"Нельзя сдать пустой репортаж")
	simulate(trial,side,30)
	check(not tour.act(stamp,"field",[actor],trial),"Нужны все очевидцы")
	check(tour.act(stamp,"field",target.people,trial),"Принимаем с места событий")
	check(not tour.act(stamp,"field",target.people,trial),"Нельзя послать дважды")
	var job: Dictionary = tour.data.jobs[tour.town()]
	check(str(job.quote)==trial.quote() and not str(job.quote).is_empty(),"Свидетель дал комментарий")
	check(job.dispatch.witness==actor and job.dispatch.crooked==(side==1),"Автор вырезки")
	check(tour.target().people.has(actor),"Свидетель ждёт у лавочки")
	check(int(tour.run.data.trust[actor])==trust+(-2 if side==1 else 1),"Очевидец изменил отношение")
	check(tour.run.cash()==before+(Assignment.BONUS if issue==1 else 0),"Только одна доплата")


func _live(run: Serial) -> void:
	var tour := Tour.new(run,Mayor.new(run.state))
	var ids := Tour.NEWS.keys()
	ids.erase("bereg")
	ids.append("bereg")
	for i in ids.size():
		var id := str(ids[i])
		check(tour.choose(id),"Выпуск " + id)
		if not _press(tour,"take"):
			return
		_accept(tour,0)
		if not _press(tour,"return"):
			return
		check(tour.data.jobs[id].paid,"Гонорар за хороший репортаж")
		if i==4:
			run = restored(run.state)
			tour = Tour.new(run,Mayor.new(run.state))
			check(tour.data.jobs[id].dispatch.outcome==Assignment.EDITIONS[id][3],"Восстановлен репортаж")
		if not _press(tour,"take"):
			return
		_accept(tour,1)
		if not _press(tour,"keep") or not _press(tour,"credit"):
			return
		check(tour.rep.local_requirements_met(id),"Свидетели и отказ " + id)
		if id=="bereg":
			if not _mayor(tour):
				return
			if not tour.rep.won():
				_press(tour,"credit")
	check(tour.rep.won() and tour.rep.count()==20,"Репортажами можно заработать титул")
	check(run.ledger.balance(Assignment.POOL)==0,"Бюджет доплат конечен")


func _delegation(run: Serial) -> void:
	var tour := Tour.new(run,Mayor.new(run.state))
	tour.choose("kosa")
	_press(tour,"take")
	var person := str(tour.target().people[0])
	var previous := run.ledger.balance(person)
	var before := run.cash()
	_press(tour,"helper")
	check(run.cash()==before-Assignment.FEE and run.ledger.balance(person)==previous+Assignment.FEE,"Помощник получил оплату")
	_press(tour,"return")
	check(run.cash()==before-Assignment.FEE+Tour.REWARD and not tour.data.jobs.kosa.has("dispatch"),"Без доплаты за репортаж")
	_press(tour,"take")
	var poor := run.cash()
	run.ledger.transfer("hero","cafe",poor,"qa_donation")
	check(not tour.can_act(run.stamp(),"helper"),"Нельзя нанять в минус")
	_press(tour,"trick")
	_press(tour,"keep")
	_press(tour,"credit")
	check(tour.rep.count()==1,"Бесплатная ветка доступна при нулевых средствах")
