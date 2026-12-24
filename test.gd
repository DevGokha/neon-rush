extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var profile_type := preload("res://Profile.gd")
	profile_type.path = "user://test-score.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("race","best",123)
	var result := legacy.save(profile_type.path)
	assert(result == OK)
	var game := preload("res://Race.gd").new()
	root.add_child(game)
	game.set_physics_process(false)
	assert(game.best == 123 and game.profile.wallet == 0)
	assert(game.profile.owns(0))
	game.start()
	for fps in [30,60,120]:
		game.held[0] = 1
		for frame in fps:
			game._physics_process(1.0/fps)
		assert(game.car_x == 416)
		assert(game.tilt == 0)
		game.held[0] = -1
		game._physics_process(1.0/fps)
		assert(game.tilt < 0)
		game.start()
		assert(game.tilt == 0 and game.held.is_empty())
	# A touch must steer without consulting the sensor, even when tilt is enabled.
	game.tilt_enabled = true
	game.held[0] = -1
	game._physics_process(.1)
	assert(game.car_x == 160)
	game.tilt_enabled = false
	game.start()
	game.rng.seed = 22
	for i in 119:
		game._physics_process(1.0/60)
	assert(game.traffic.is_empty())
	game.pause_run()
	var before := game.metres
	game._physics_process(.1)
	assert(game.metres == before)
	game.pause_run()
	for i in 481:
		game.car_x = 140
		game._physics_process(1.0/60)
	assert(is_equal_approx(game.metres,250))
	game.traffic.assign([Vector2(140,690)])
	game._physics_process(1.0/60)
	assert(game.mode == game.Mode.CRASH)
	var score := game.best
	game.start()
	assert(game.traffic.is_empty() and game.metres == 0)
	var reload := preload("res://Race.gd").new()
	root.add_child(reload)
	assert(reload.best == score and score >= 250)
	game.start()
	for i in 50:
		game.spawn_wave()
		var item: Vector2 = game.shields.back() if game.wave%7==3 else game.pickups.back()
		assert(item.x != game.traffic.back().x)
	game.start()
	game.pickups.assign([Vector2(190,690)])
	game.shields.assign([Vector2(190,690)])
	game._physics_process(.01)
	assert(game.coins==1 and game.shield==10 and game.score()==50)
	game.pause_run()
	game._physics_process(1)
	assert(game.shield==10)
	game.pause_run()
	game.traffic.assign([Vector2(190,690)])
	game._physics_process(.01)
	assert(game.shield==0 and game.traffic.is_empty() and game.mode==game.Mode.RACING)
	game.traffic.assign([Vector2(240,767),Vector2(390,767)])
	game._physics_process(.01)
	game._physics_process(.01)
	assert(game.close_calls==1 and game.overtakes==1 and game.score()==171)
	game.metres = 1500
	game.coins = 3
	game.elapsed = 60
	game.overtakes = 4
	assert(game.score()==2330)
	game.finish()
	game.finish()
	assert(game.profile.wallet==3)
	game.profile.equip(1)
	assert(game.profile.paint==0 and game.profile.wallet==3)
	game.start()
	assert(game.score()==0 and game.shield==0)
	game.coins = 2
	game.pause_run()
	game.home()
	game.profile.equip(1)
	game.profile.equip(0)
	game.profile.equip(1)
	var restored := profile_type.new()
	assert(restored.owns(1) and restored.paint==1 and restored.wallet==0)
	assert(restored.best==2330)
	game.start()
	game.boost()
	game._physics_process(.1)
	assert(game.used and game.charge==0 and game.nitro>0)
	assert(is_equal_approx(game.metres,3.75))
	game.pause_run()
	var remaining := game.nitro
	game._physics_process(1)
	assert(game.nitro==remaining)
	game.start()
	assert(game.charge==100 and game.nitro==0 and not game.used)
	game.rules.kind = game.RULES.Kind.CHASE
	game.start()
	game.rules.police_x = game.car_x
	game.rules.heat = 99
	game._physics_process(.1)
	assert(game.rules.result=="BUSTED")
	game.start()
	game.elapsed = 34.95
	game._physics_process(.1)
	assert(game.rules.result=="ESCAPED")
	game.rules.kind = game.RULES.Kind.RIVAL
	game.start()
	game.traffic.assign([Vector2(290,500)])
	game._physics_process(.1)
	assert(game.rules.rival_x!=290)
	game.metres = 599
	game._physics_process(.1)
	assert(game.rules.result=="VICTORY")
	game.start()
	game.rules.distance = 599
	game._physics_process(.1)
	assert(game.rules.result=="OUTRUN")
	restored.refresh_day()
	restored.daily = 0
	restored.awards = 31
	restored.reward(700,8,14,1,true,true,true)
	assert(restored.bonus==200)
	restored.reward(700,8,14,1,true,true,true)
	assert(restored.bonus==0)
	restored.refresh_day(restored.day+1)
	assert(restored.daily==0)
	print("Race, pursuit, progression and profile checks passed")
	quit()
