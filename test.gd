extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := preload("res://Race.gd").new()
	root.add_child(game)
	game.set_physics_process(false)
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
	print("Race checks passed")
	quit()
