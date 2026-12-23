extends SceneTree
# Saves a tour of every screen: godot --script tests\shots.gd -- <folder>
var game
var folder := ""
var hold := false

func _initialize():
	call_deferred("run")

func shot(name: String):
	game.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))

func ticks(count: int):
	for i in count:
		await physics_frame

func grab() -> Image:
	game.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

# Compares the same frozen moment with and without the HUD.
func check_band(name: String):
	game.set_physics_process(false)
	game.sparks.clear()
	game.impacts.clear()
	var enemies: Array = game.enemies.duplicate()
	game.enemies.assign(enemies.filter(func(e): return e.kind in ["queen","fox"]))
	var with_hud: Image = await grab()
	with_hud.save_png(folder.path_join(name+".png"))
	game.hud.hide()
	var plain: Image = await grab()
	game.hud.show()
	var leaks := 0
	for y in range(200,652,3):
		for x in range(0,1280,3):
			if with_hud.get_pixel(x,y) != plain.get_pixel(x,y):
				leaks += 1
	print("Combat band ",name,": ","clear" if leaks==0 else "%d samples covered" % leaks)
	game.enemies.assign(enemies)
	game.set_physics_process(true)

func press(key: Key, down := true):
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tour_casting():
	game.selection = 1
	game.mode = "play"
	game.spawn(0,game.Gate.FIRST)
	await ticks(5)
	press(KEY_V)
	await ticks(3)
	press(KEY_V,false)
	await check_band("cast-open")
	press(KEY_DOWN)
	await ticks(2)
	await shot("cast-down")
	press(KEY_RIGHT)
	await ticks(2)
	press(KEY_DOWN,false)
	await ticks(2)
	await check_band("cast-forward")
	press(KEY_RIGHT,false)
	await ticks(3)
	await shot("cast-fail")
	await ticks(60)
	game.hero.facing = -1
	game.sp = 10
	press(KEY_V)
	await ticks(3)
	press(KEY_V,false)
	await shot("cast-low")
	await ticks(100)
	for hero in 2:
		game.selection = hero
		for boss in 2:
			game.spawn(1+boss,0,game.Bridge.QUEEN)
			await ticks(6)
			game.surge.meter = 100
			game.hits = 27
			game.hit_until = game.ticks+900
			game.tally.meter = 120
			game.hero.hp = 24
			game.spin_left = 90
			await check_band("boss%d-%d" % [hero,boss])
		game.spawn(0)
		game.elapsed = 40
		await check_band("start%d" % hero)

func at(phase: int, attack: String, tick: int, name: String, gap := 330):
	game.mode = "play"
	game.spawn(2)
	game.set_physics_process(false)
	var fox = game.enemies[0]
	for i in phase:
		fox.duel.evolve(fox)
	game.loot.items.clear()
	fox.hp = 990-330*phase
	fox.position.x = 700
	game.hero.position.x = 700-gap
	game.elapsed = 400
	if attack == "exposed" or attack == "transform":
		fox.enter(attack,96)
		if attack == "transform":
			game.sequence = fox
	elif attack == "defeated":
		game.begin_sequence(fox,true)
	elif attack != "":
		fox.duel.start(fox,attack)
	else:
		fox.cooldown = 99
	var input: Dictionary = game.controls.sample()
	for i in tick:
		game.hero.hp = 100
		game.step(input)
	for actor in game.enemies+[game.hero]:
		actor.render(game.clock)
	game.petals.queue_redraw()
	await shot(name)
	game.set_physics_process(true)

func small(kind: String, tick: int, name: String, elite := false):
	game.mode = "play"
	game.spawn(2)
	game.enemies.pop_back().queue_free()
	game.set_physics_process(false)
	game.hero.position.x = 420
	game.add_enemy(kind,760,elite)
	game.add_enemy("beetle",1000,true)
	game.elapsed = 400
	var foe = game.enemies[0]
	if kind == "moth":
		foe.position.y = game.FLOOR_Y-92
	foe.cooldown = 0
	var input: Dictionary = game.controls.sample()
	for i in tick:
		game.step(input)
	for actor in game.enemies+[game.hero]:
		actor.render(game.clock)
	await shot(name)
	game.set_physics_process(true)

# Steps one attack and saves a frame every few ticks, to judge motion.
func strip(phase: int, attack: String, name: String, every: int, gap := 330):
	game.mode = "play"
	game.spawn(2)
	game.set_physics_process(false)
	var fox = game.enemies[0]
	for i in phase:
		fox.duel.evolve(fox)
	game.loot.items.clear()
	fox.hp = 990-330*phase
	fox.position.x = 700
	game.hero.position.x = 700-gap
	game.elapsed = 400
	if attack == "transform":
		fox.enter("transform",96)
		game.sequence = fox
	elif attack == "defeated":
		game.begin_sequence(fox,true)
	else:
		fox.duel.start(fox,attack)
	for i in 12:
		for t in every:
			game.hero.hp = 100
			game.step(game.controls.sample())
			fox.render(game.clock)
		game.hero.render(game.clock)
		game.petals.queue_redraw()
		await shot("%s-%02d" % [name,i])
	game.set_physics_process(true)

func tour_queen():
	for wide in [false,true]:
		for side in [-1,1]:
			game.mode = "play"
			game.spawn(1,0,game.Bridge.QUEEN)
			game.set_physics_process(false)
			var queen = game.enemies[0]
			queen.transformed = true
			queen.hp = 90
			queen.lance_wide = not wide
			game.hero.position.x = 3200+side*330
			game.elapsed = 400
			game.toast_ticks = 0
			game.plan_lance(queen)
			for i in 12:
				for t in 9:
					game.hero.hp = 100
					game.step(game.controls.sample())
					queen.render(game.clock)
				await shot("queen%d%d-%02d" % [int(wide),side,i])
			game.set_physics_process(true)

func tour_strips():
	game.selection = 0
	await tour_queen()
	await strip(0,"pounce","s-pounce",8)
	await strip(0,"claw","s-claw",8,240)
	await strip(0,"sweep","s-sweep",6,150)
	await strip(1,"foxfire","s-fire",12)
	await strip(1,"vanish","s-vanish",9)
	await strip(1,"transform","s-wake",8)
	await strip(2,"slam","s-slam",15)
	await strip(2,"pierce","s-pierce",13)
	await strip(2,"beam","s-beam",12)
	await strip(2,"defeated","s-defeat",8)
	for enemy in game.enemies:
		enemy.queue_free()
	game.enemies.clear()
	game.sequence = null
	game.mode = "play"
	game.spawn(0)

func tour_foes():
	game.selection = 0
	await small("moth",30,"foe-moth-charge")
	await small("moth",75,"foe-moth-shot")
	await small("beetle",30,"foe-beetle-windup")
	await small("beetle",58,"foe-beetle-charge")
	await small("diver",40,"foe-hawk-hover")
	await small("diver",175,"foe-hawk-dive")
	for wide in [false,true]:
		for tick in [70,88]:
			game.spawn(1,0,game.Bridge.QUEEN)
			game.set_physics_process(false)
			var queen = game.enemies[0]
			queen.transformed = true
			queen.hp = 90
			queen.lance_wide = not wide
			game.hero.position.x = 3500
			game.elapsed = 400
			game.toast_ticks = 0
			game.plan_lance(queen)
			var input: Dictionary = game.controls.sample()
			for i in tick:
				game.step(input)
			queen.render(game.clock)
			await shot("lance%d-%d" % [int(queen.angle),tick])
			game.set_physics_process(true)
	await at(0,"",20,"fox-idle")
	await at(0,"pounce",30,"fox-crouch")
	await at(0,"pounce",50,"fox-pounce")
	await at(0,"claw",40,"fox-claw",150)
	await at(0,"sweep",48,"fox-sweep",150)
	await at(0,"exposed",20,"fox-exposed",150)
	await at(1,"",20,"fox6-idle")
	await at(1,"foxfire",40,"fox6-fire")
	await at(1,"foxfire",85,"fox6-fire2")
	await at(1,"vanish",50,"fox6-vanish")
	await at(1,"vanish",73,"fox6-ambush")
	await at(1,"transform",25,"fox6-sit")
	await at(2,"",20,"tsuki-idle")
	await at(2,"slam",30,"tsuki-windup")
	await at(2,"slam",54,"tsuki-leap")
	await at(2,"slam",76,"tsuki-slam")
	await at(2,"slam",120,"tsuki-stuck")
	await at(2,"pierce",34,"tsuki-aim")
	await at(2,"pierce",58,"tsuki-throw")
	await at(2,"beam",58,"tsuki-mark")
	await at(2,"beam",70,"tsuki-beam")
	await at(2,"defeated",40,"tsuki-kneel")
	await at(2,"defeated",78,"tsuki-sleep")
	for enemy in game.enemies:
		enemy.queue_free()
	game.enemies.clear()
	game.sequence = null
	game.mode = "play"
	game.spawn(0)

func run():
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://main.gd").new()
	game.session_only = true
	root.add_child(game)
	root.size = Vector2i(1280,720)
	physics_frame.connect(func():
		if game.mode == "pause" and not hold:
			game.mode = "play")
	game.progress.heroes[game.progress.HEROES[0]].xp = 400
	game.progress.cards = ["beetle","queen"]
	game.progress.bests[game.progress.best_key(0,0)] = {"rank":3,"score":100,"combo":3,"time":900}
	await ticks(3)
	await shot("title")
	game.mode = "hero"
	game.progress.equip(0,0,1)
	for i in 2:
		game.progress.change_stat(0,game.progress.STATS[1],1)
	await shot("hero")
	game.mode = "options"
	await shot("options")
	game.mode = "controls"
	await shot("controls")
	game.selection = 1
	game.spawn(0)
	await shot("moves1")
	game.pad = true
	await shot("moves1-pad")
	game.open("title",2)
	await shot("title1-pad")
	game.open("hero",3)
	await shot("hero1")
	game.pad = false
	game.mode = "recovery"
	await shot("recovery")
	game.selection = 0
	game.skills = []
	game.mode = "controls"
	await shot("moves0-locked")
	await tour_foes()
	await tour_strips()
	await tour_casting()
	game.skills = ["echo_ring","downbeat"]
	for hero in game.Hero.values():
		game.selection = hero
		game.mode = "play"
		game.spawn(2,0,0,game.Shrine.SECOND)
		await ticks(40)
		game.surge.meter = 100
		for i in 14:
			game.tally.use(["a","b","c"][i%3])
			game.tally.land(12,i)
		game.hits = 14
		game.hit_damage = 210
		game.hit_until = game.ticks+900
		await shot("ready%d" % hero)
		game.surge.begin()
		await ticks(8)
		await shot("intro%d-early" % hero)
		await ticks(22)
		await shot("intro%d" % hero)
		for t in [22,40,74]:
			for i in 400:
				if game.surge.age >= t:
					break
				await physics_frame
			await shot("burst%d-%d" % [hero,t])
		await ticks(30)
		await shot("after%d" % hero)
	game.selection = 0
	game.mode = "play"
	game.spawn(1)
	await ticks(5)
	for enemy in game.enemies:
		enemy.hp = 0
	await ticks(14)
	await shot("loot")
	for i in 60:
		game.tally.use(["a","b","c","d"][i%4])
		game.tally.land(10,i%13)
	game.clear_encounter()
	hold = true
	await shot("reward")
	game.stage = 2
	game.clear_encounter()
	await shot("results")
	game.mode = "pause"
	await shot("pause")
	game.mode = "defeat"
	await shot("defeat")
	quit()
