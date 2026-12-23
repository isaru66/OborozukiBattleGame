extends SceneTree
# Times the fox duel for each hero and difficulty: godot --headless --script tests\\balance.gd

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://main.gd").new()
	game.session_only = true
	root.add_child(game)
	game.set_physics_process(false)
	for level in 3:
		for hero in game.Hero.values():
			game.progress.difficulty = level
			game.selection = hero
			game.mode = "play"
			game.spawn(2)
			var marks := []
			var phase := 0
			for i in 20000:
				if game.mode != "play":
					break
				var input: Dictionary = game.controls.sample()
				var response := preload("res://tests/duel.gd").inputs(game)
				for action in input:
					if input[action] is bool:
						input[action] = action in response.actions
				input.x = response.x
				game.step(input)
				if not game.enemies.is_empty() and game.enemies[0].duel.phase != phase:
					phase = game.enemies[0].duel.phase
					marks.append("%ds/%dHP" % [game.elapsed/60,game.hero.hp])
			print(game.progress.DIFFICULTIES[level]," ",game.Hero.keys()[hero],": ",game.mode," after ",game.elapsed/60,"s, HP ",game.hero.hp,", phase ",phase+1,", hits taken ",game.tally.hurts,", phases at ",marks)
	quit()
