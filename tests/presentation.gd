extends SceneTree

func _initialize():
	call_deferred("run")

func capture(name: String):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("chime-"+name+".png"))

func run():
	var game = load("res://main.gd").new()
	game.profile = "user://presentation-%s.json" % Time.get_ticks_usec()
	game.session_only = true
	root.add_child(game)
	# Keep automated captures running when the test window loses focus.
	physics_frame.connect(func():
		if game.mode == "pause":
			game.mode = "play"
	)
	root.size = Vector2i(1920,1080)
	print("Renderer: ", RenderingServer.get_video_adapter_name(), " viewport: ", root.size)
	print("Controllers: ",Input.get_connected_joypads())
	game.mode = "play"
	game.set_physics_process(false)
	for selection in [game.Hero.SWORDMAN,game.Hero.MAGICIAN]:
		game.selection = selection
		game.spawn(0)
		game.hero.hp = 30
		game.hero.position.x = 635
		for facing in [1,-1]:
			game.hero.facing = facing
			for index in [11,0,6]:
				game.hero.render(index/8.0)
				game.petals.queue_redraw()
				game.hud.queue_redraw()
				await capture("tired-%d-%d-%d" % [selection,facing,index])
	game.mode = "title"
	game.selection = game.Hero.SWORDMAN
	game.spawn(0)
	game.set_physics_process(true)
	for state in ["title","controls","play","reward","pause","defeat","results","recovery"]:
		game.mode = state
		await process_frame
		await RenderingServer.frame_post_draw
		if state in ["title","play"]:
			root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("chime-"+state+".png"))
	game.mode = "play"
	game.spawn(0,game.Gate.FIRST)
	game.hero.position.x = 560
	game.enemies[0].position.x = 685
	game.enemies[1].position.x = 445
	game.attack("spin")
	for i in 18:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("chime-spin.png"))
	for enemy in game.enemies:
		game.hit(enemy,10,0,0)
	for i in 8:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("chime-clear.png"))
	game.hero.position.x = 1760
	for i in 85:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("chime-road.png"))
	game.spawn(0,game.Gate.AMBUSH)
	game.add_enemy("beetle",3250)
	for i in 42:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("chime-ambush.png"))
	var gate_start := Time.get_ticks_usec()
	var gate_frames := 0
	while Time.get_ticks_usec() - gate_start < 2500000:
		await process_frame
		gate_frames += 1
	print("Gate FPS: ",gate_frames * 1000000.0 / (Time.get_ticks_usec()-gate_start))
	game.selection = game.Hero.MAGICIAN
	game.mode = "controls"
	game.spawn(0)
	await capture("spellbook")
	game.mode = "play"
	game.spawn(0)
	game.hero.position.x = 340
	for id in ["staff_jab","staff_swing"]:
		game.attack(id)
		for i in game.moves[id].startup+2:
			await physics_frame
		await capture(id)
		for i in 24:
			await physics_frame
	var start_cast := InputEventKey.new()
	start_cast.keycode = KEY_V
	start_cast.pressed = true
	Input.parse_input_event(start_cast)
	Input.flush_buffered_events()
	for i in 12:
		await physics_frame
	assert(game.command and game.hero.state=="casting")
	await capture("casting")
	start_cast.pressed = false
	Input.parse_input_event(start_cast)
	Input.flush_buffered_events()
	game.spawn(1)
	game.skills = ["echo_ring"]
	game.mode = "play"
	game.attack("frost")
	for spell in ["frost","lightning"]:
		for i in 60:
			if game.hero.age >= game.moves[spell].startup:
				break
			await physics_frame
		assert(game.move == spell and game.hero.age >= game.moves[spell].startup)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("chime-"+spell+".png"))
		if spell == "frost":
			for i in 60:
				if game.hero.state == "idle":
					break
				await physics_frame
			game.attack("lightning")
	await create_timer(0.5).timeout
	var start := Time.get_ticks_usec()
	var frames := 0
	while Time.get_ticks_usec() - start < 2500000:
		await process_frame
		frames += 1
	print("Bridge FPS: ",frames * 1000000.0 / (Time.get_ticks_usec() - start), " mode: ",game.mode)
	game.selection = game.Hero.SWORDMAN
	game.spawn(1,game.Gate.APPROACH,game.Bridge.AMBUSH)
	await capture("crossing")
	game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
	var queen = game.enemies[0]
	queen.hp = 32
	await capture("queen")
	for state in ["transform","mark","dive","rebound","touchdown","rise","crosswind","mark"]:
		for i in 220:
			await physics_frame
			if queen.state==state and queen.age=={"dive":29,"touchdown":3,"transform":40}.get(state,9):
				break
		assert(queen.state==state)
		await capture("diagonal" if state=="mark" and queen.crosswind else state)
	for i in 230:
		await physics_frame
		if queen.state=="dive" and queen.age==10:
			game.attack("spin")
		if queen.state=="defeated":
			break
	assert(queen.state=="defeated")
	for i in 49:
		await physics_frame
	await capture("defeated")
	game.spawn(1)
	game.set_physics_process(false)
	for enemy in game.enemies:
		enemy.hp = 0
	game.step(game.controls.sample())
	game.hero.position.x = 1100
	for i in 45:
		game.step(game.controls.sample())
	game.set_physics_process(true)
	await capture("bridge-road")
	game.spawn(2)
	var fox = game.enemies[0]
	fox.hp = 660
	for i in 60:
		await physics_frame
		if fox.state=="transform" and fox.age==37:
			await capture("six-tails")
	assert(fox.duel.phase==1)
	fox.enter("idle")
	fox.hp = 330
	for i in 110:
		await physics_frame
	assert(fox.duel.phase==2)
	game.hit(fox,400,0,0)
	for i in 80:
		await physics_frame
	assert(fox.state=="defeated" and fox.age>=54)
	await capture("fox-asleep")
	quit()
