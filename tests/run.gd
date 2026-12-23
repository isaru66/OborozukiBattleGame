extends SceneTree

var game
var failed := false

func _initialize():
	call_deferred("run")

func check(ok: bool, context: String):
	if not ok:
		push_error(context)
		failed = true

func frame(actions := [], x := 0.0):
	var input: Dictionary = game.controls.sample()
	for action in input:
		if input[action] is bool:
			input[action] = action in actions
	input.x = x
	if "confirm" in actions:
		game.menu_age = game.MENU_LOCK
	game.step(input)

func leave():
	frame(["pause_game"])
	frame(["up"])
	frame(["confirm"])

# Runs out the current hit pause, plus the tick that resolves the hit.
func settle() -> int:
	var count: int = game.freeze + 1
	for i in count:
		frame()
	return count

func until_idle():
	for i in 90:
		if game.hero.state == "idle" and not game.freeze:
			return
		frame()

func command_frame(keys: Array, ms: int):
	var input: Dictionary = game.controls.sample()
	input.now = ms*1000
	for key in keys:
		if key is Vector2i:
			input.edges.append({"action":"direction","dir":key,"time":input.now})
		else:
			input[key] = true
			input.edges.append({"action":key,"time":input.now})
	game.step(input)

func spell(id: String):
	var side := Vector2i(game.hero.facing,0)
	command_frame(["cast",Vector2i.DOWN,Vector2i.DOWN+side,side,"light"] if id=="lightning" else
		["cast",Vector2i.DOWN,Vector2i.ZERO,Vector2i.DOWN,"heavy" if id=="frost" else "light"],0)

func test_commands():
	for timeout in [251,1501]:
		game.spawn(0)
		command_frame(["cast"],0)
		if timeout==251:
			command_frame([Vector2i.DOWN],0)
		command_frame([],timeout)
		check(not game.command and game.hero.state=="idle","Timeout ends casting without further input")
	game.spawn(0)
	frame(["ring"])
	check(game.move=="" and not game.command,"No Frost shortcut")
	game.spawn(0)
	command_frame(["cast"],0)
	check(game.hero.state=="casting","V starts casting")
	command_frame([Vector2i.DOWN],750)
	command_frame([Vector2i(1,1)],1000)
	command_frame([Vector2i.RIGHT],1250)
	command_frame(["light"],1500)
	check(game.move=="lightning","Inclusive deadline and held final direction")
	for times in [[100,351],[1251,1501]]:
		game.spawn(0)
		command_frame(["cast"],0)
		command_frame([Vector2i.DOWN],times[0])
		command_frame([Vector2i.ZERO,Vector2i.DOWN,"heavy"],times[1])
		check(not game.command and game.move=="" and game.sp==100,"Late command cancels without attack")
	for invalid in [[Vector2i.RIGHT,"light"],[Vector2i.DOWN,"heavy"],[Vector2i.DOWN,Vector2i.ZERO,Vector2i.DOWN,Vector2i.ZERO,"light"]]:
		game.spawn(0)
		command_frame(["cast"],0)
		command_frame(invalid,100)
		check(not game.command and game.move=="" and game.buffer.is_empty(),"Reject invalid command")
	game.spawn(0)
	game.hero.facing = -1
	spell("lightning")
	check(game.move=="lightning" and game.hero.facing==-1,"Mirrored bolt")
	game.spawn(0)
	command_frame(["cast"],0)
	command_frame(["pause_game"],500)
	command_frame(["confirm"],3000)
	command_frame([Vector2i.DOWN],3900)
	check(game.command!=null,"Pause suspends command deadline")
	command_frame(["dodge"],3920)
	check(game.hero.state=="dodge" and not game.command,"Dodge cancels")
	game.spawn(0)
	command_frame(["cast"],0)
	game.hurt(5,450)
	check(not game.command and game.hero.state=="hurt","Damage interrupts casting")
	game.spawn(0)
	frame(["jump"])
	command_frame(["cast"],0)
	check(not game.command,"Cannot cast in air")
	test_spell_guide()
	for action in ["light","heavy"]:
		game.spawn(0,game.Gate.FIRST)
		game.enemies[0].position.x = game.hero.position.x+82
		frame([action])
		for i in 18:
			frame()
			if action=="heavy" and game.freeze:
				game.hero.render(game.clock)
				var sprite = game.hero.magician
				check(not sprite.is_playing() and sprite.frame==game.moves.staff_swing.startup,
					"Heavy swing holds the contact pose through hit pause")
		check(game.enemies[0].hp<42 and game.enemies[1].hp==42 and game.sp==100,"Staff only hits nearby enemies")

func press(key: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_keys():
	var expected := {KEY_Z:["light","accept"],KEY_X:["heavy","back"],KEY_V:["ring","cast"],KEY_B:["burst"],KEY_C:[],KEY_J:[],KEY_K:[],KEY_L:[]}
	for key in expected:
		press(key,true)
		for action in game.controls.BINDINGS:
			check(Input.is_action_pressed(action)==(action in expected[key]),"%s on %s" % [action,OS.get_keycode_string(key)])
		press(key,false)

func test_rename():
	var base := OS.get_user_data_dir().path_join("rename-%s" % Time.get_ticks_usec())
	var from := base.path_join("old")
	var to := base.path_join("new")
	DirAccess.make_dir_recursive_absolute(from)
	DirAccess.make_dir_recursive_absolute(to)
	for text in ["first","second"]:
		for name in ["skills.json","skills-progress.json"]:
			var file := FileAccess.open(from.path_join(name),FileAccess.WRITE)
			file.store_string(text)
			file.close()
		game.adopt_saves(from,to)
		check(FileAccess.get_file_as_string(to.path_join("skills-progress.json"))=="first","Old saves are copied once and never overwrite new ones")
	for folder in [from,to]:
		for name in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(name))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(base)

func test_menu_lock():
	game.open("reward")
	game.menu_age = 0
	var input: Dictionary = game.controls.sample()
	input.confirm = true
	input.back = true
	for i in game.MENU_LOCK-1:
		game.step(input)
	check(game.mode=="reward" and game.cursor==0,"Mashing cannot skip a result screen")
	input.back = false
	game.step(input)
	check(game.mode=="play" and game.stage==1,"Result screen answers after the lock")
	game.open("pause")
	frame(["back"])
	check(game.mode=="play","Back resumes")
	game.open("pause",1)
	frame(["confirm"])
	check(game.mode=="controls","Moves open from pause")
	frame(["back"])
	check(game.mode=="pause" and game.cursor==1 and game.stage==1,"Moves return to the paused fight")
	frame(["back"])
	game.spawn(0)

func test_spell_guide():
	game.spawn(0)
	command_frame(["cast"],0)
	check(["ember","lightning","frost"].all(func(id): return game.hud.steps(id,game.command.phase)==0),"All spells open at first")
	command_frame([Vector2i.DOWN],100)
	command_frame([Vector2i(1,1)],200)
	check(game.hud.steps("lightning",game.command.phase)==2 and game.hud.steps("frost",game.command.phase)<0,"Diagonal leaves only Lightning")
	command_frame([Vector2i.UP],250)
	check(game.cast_note=="WRONG INPUT" and game.cast_note_ticks>0,"Explains a wrong input")
	game.spawn(0)
	command_frame(["cast"],0)
	command_frame([],1501)
	check(game.cast_note=="TOO SLOW" and game.cast_note_ticks>0,"Explains a timeout")
	game.spawn(0,game.Gate.FIRST)
	game.enemies[0].position.x = game.hero.position.x+200
	check(game.suggestion()=="frost","Suggest Frost first")
	game.enemies[0].chilled = 50
	check(game.suggestion()=="lightning","Suggest shattering a chilled foe")
	game.sp = 5
	check(game.suggestion()=="ember","Suggest Ember on low SP")

func run():
	game = preload("res://main.gd").new()
	game.profile = "user://check-%s.json" % Time.get_ticks_usec()
	root.add_child(game)
	game.set_physics_process(false)
	game.loot.enabled = false
	check(game.sword and game.hero.swordman != null,"Swordman starts selected")
	frame(["left"])
	check(game.mage,"Cycle to Magician")
	frame(["right"])
	check(game.sword,"Wrap to Swordman")
	frame(["confirm"])
	frame(["confirm"])
	test_keys()
	test_menu_lock()
	test_rename()
	test_exhausted_idle()
	test_gate()
	test_bridge()
	test_boss_forms()
	test_moth_shot()
	test_lance()
	test_fox()
	test_fox_frames()
	test_swordman()
	test_growth()
	test_burst()
	test_tower_waves()
	test_records()
	leave()
	frame(["right"])
	check(game.mage and game.hero.magician != null,"Select Magician from title")
	frame(["confirm"])
	frame(["confirm"])
	test_commands()
	game.spawn(0,game.Gate.FIRST)
	spell("frost")
	for i in 15:
		frame()
	check(game.enemies[0].chilled > 0 and game.sp == 70,"Frost spends SP on release")
	var frozen_pos: Vector2 = game.enemies[0].position
	for i in 26:
		frame()
	check(game.enemies[0].position == frozen_pos,"Frost stops movement")
	until_idle()
	spell("lightning")
	for i in 17:
		frame()
	settle()
	check(game.enemies.size()==1 and game.impacts.back().damage==57,"Lightning shatters chilled enemies")
	game.spawn(1)
	game.skills = ["echo_ring"]
	spell("lightning")
	for i in 17:
		frame()
	check(game.enemies[1].hp == 14,"Chain lightning strikes a second target")
	check(game.hits == 2 and game.hit_damage == 55,"Chain lightning counts both targets")
	game.spawn(0,game.Gate.FIRST)
	game.sp = 0
	spell("lightning")
	check(game.move == "" and game.toast_ticks>0,"Insufficient SP blocks lightning")
	spell("ember")
	for i in 10:
		frame()
	check(game.sp >= 12 and game.enemies[0].hp==29,"Ember restores SP")
	leave()
	frame(["right"])
	check(game.sword and game.hero.magician == null,"Return to Swordman from title")
	frame(["confirm"])
	frame(["confirm"])
	check(game.mode == "play","Start through handbook")
	game.spawn(0)
	game.skills = ["echo_ring"]
	frame(["up","heavy"])
	for i in 10:
		frame()
	frame(["jump"])
	check(game.hero.velocity.y == 0,"Missed launcher requires recovery")
	game.skills = []
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.mode == "pause","Focus loss pauses")
	frame(["confirm"])
	game._controller_changed(0,false)
	check(game.mode == "pause","Disconnect pauses")
	frame(["confirm"])
	game.spawn(2)
	game.hit(game.enemies[0],1,200,700)
	check(game.enemies[0].velocity.y == 0,"Boss resists launcher")
	game.spawn(2)
	game.hazards.append({"type":"seed","x":100,"y":120,"delay":25,"v":0})
	game.add_enemy("beetle",500)
	game.hurt(100,300)
	for i in 4:
		frame()
	check(game.mode == "defeat","Defeat")
	frame(["confirm"])
	check(game.enemies.size()==1 and game.stage==2 and game.hero.hp==100 and game.hazards.is_empty(),"Clean retry")
	game.spawn(0)
	for stage in 3:
		for i in 9000:
			if game.mode != "play":
				break
			if game.bridge_phase==game.Bridge.QUEEN:
				var response := preload("res://tests/counter.gd").inputs(game,false)
				frame(response.actions,response.x)
				continue
			if game.enemies.is_empty():
				frame([],1.0)
				continue
			if game.enemies[0].duel:
				var duel := preload("res://tests/duel.gd").inputs(game)
				frame(duel.actions,duel.x)
				continue
			var nearest = game.enemies[0]
			for e in game.enemies:
				if absf(e.position.x-game.hero.position.x) < absf(nearest.position.x-game.hero.position.x):
					nearest = e
			var dx: float = nearest.position.x-game.hero.position.x
			var axis := signf(dx) if absf(dx)>82 or signf(dx)!=game.hero.facing else 0.0
			frame(["burst"] if game.surge.meter>=100 else ["heavy"] if absf(dx)<140 and i%6==0 else [],axis)
			if i%60==0:
				await process_frame
		print("Stage ",stage+1,": ",game.mode," HP ",game.hero.hp," ticks ",game.ticks)
		check(game.mode == ("results" if stage==2 else "reward"),"Stage clear with heavy attacks and bursts")
		if failed and game.mode not in ["results","reward"]:
			break
		frame(["confirm"])
	game.skills = []
	game.load_profile()
	check(game.skills == ["echo_ring","downbeat"],"Persist both skills")
	var file := FileAccess.open(game.profile,FileAccess.WRITE)
	file.store_string("invalid")
	file.close()
	game.load_profile()
	check(game.mode=="recovery","Detect corrupted profile")
	frame(["confirm"])
	game.save_profile()
	check(FileAccess.get_file_as_string(game.profile)=="invalid","Preserve invalid file")
	DirAccess.remove_absolute(game.profile)
	game.session_only = false
	game.profile += "/skills.json"
	game.save_profile()
	check(not game.save_warning.is_empty(),"Report write failure")
	await create_timer(0.65).timeout
	print("FAILED" if failed else "PASS")
	game.queue_free()
	await create_timer(0.1).timeout
	quit(1 if failed else 0)

func test_growth():
	var progress = game.progress
	progress.reset()
	game.spawn(0,game.Gate.FIRST)
	var pauses := []
	for damage in [5,20,32]:
		game.hit(game.enemies[0],damage,0,0)
		pauses.append(game.freeze)
		game.hit(game.enemies[1],1,0,0)
		check(game.freeze==pauses.back(),"A light second hit keeps the heavy pause")
		game.freeze = 0
		game.enemies[0].hp = 42
	check(pauses==[3,5,7],"Heavier hits pause longer")
	check(not progress.change_stat(0,"power",1),"No points at level 1")
	check(progress.add_xp(0,60) and progress.points_left(0)==1,"Level 2 grants a point")
	check(progress.change_stat(0,"vigor",1) and not progress.change_stat(0,"vigor",1),"A point is spent once")
	game.spawn(0,game.Gate.FIRST)
	check(game.hero.hp==106 and progress.max_hp(1)==100,"Vigor raises only that hero's HP")
	game.award_card("beetle")
	check(progress.equip(0,0,1) and progress.wears(0,"beetle"),"Equip a found card")
	check(not progress.equip(0,1,1),"One card cannot fill both slots")
	game.hurt(50,400)
	check(game.hero.hp==62,"Beetle card softens damage")
	var score: int = game.tally.score
	game.award_card("beetle")
	check(game.tally.score==score+500,"Spare card becomes score")
	game.hero.hp = 50
	game.loot.add("apple",game.hero.position)
	game.loot.gather()
	check(game.hero.hp==65 and game.loot.items.is_empty(),"Apple heals")
	game.loot.enabled = true
	game.enemies[0].hp = 0
	frame()
	check(game.enemies.size()==1 and game.fallen.size()==1 and not game.loot.items.is_empty(),"A falling enemy leaves the wave at once and drops loot")
	game.loot.enabled = false
	progress.difficulty = 2
	game.spawn(0,game.Gate.FIRST)
	check(game.enemies[0].maximum==55,"Hard raises enemy HP")
	game.save_profile()
	progress.save_progress()
	progress.save_settings()
	progress.reset()
	progress.difficulty = 1
	progress.load_all()
	check(progress.max_hp(0)==106 and progress.wears(0,"beetle") and progress.difficulty==2,"Growth and settings persist")
	var older: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(progress.progress_path))
	older.heroes.courier = older.heroes.swordman.duplicate(true)
	check(progress.restore(older) and progress.max_hp(0)==106 and not progress.heroes.has("courier"),"Saves with the retired hero still load")
	older.version = 1
	older.cards = ["beetle","bell"]
	older.heroes.swordman.cards = ["bell","beetle"]
	older.bests = {"0/swordman/hard":{"score":5},"2/swordman/hard":{"score":9}}
	check(progress.restore(older) and progress.wears(0,"fox") and progress.cards==["beetle","fox"],"Old boss card becomes the Nine-Tail card")
	check(progress.bests.keys()==["0/swordman/hard"],"Only records from the replaced fight are dropped")
	var kept: String = progress.progress_path.get_basename()+"-damaged.json"
	for broken in ["{oops",'{"version":1,"heroes":{},"cards":[],"bests":{}}']:
		var file := FileAccess.open(progress.progress_path,FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		progress.load_all()
		check(progress.level(0)==1 and progress.cards.is_empty() and not progress.notice.is_empty()
			and FileAccess.get_file_as_string(kept)==broken,"Damaged progress is set aside")
	DirAccess.remove_absolute(kept)
	DirAccess.remove_absolute(progress.settings_path)
	progress.difficulty = 1
	progress.reset()

func test_burst():
	for hero in game.Hero.values():
		game.selection = hero
		game.spawn(0,game.Gate.FIRST)
		game.surge.meter = 0
		frame(["burst"])
		check(not game.surge.active,"Burst needs a full gauge")
		game.surge.meter = 100
		for enemy in game.enemies:
			enemy.cooldown = 0
		frame(["burst"])
		check(game.surge.active and game.surge.meter==0,"Burst spends the gauge")
		for i in 260:
			frame()
			if not game.surge.active:
				break
		check(not game.surge.active and game.enemies.is_empty() and game.hero.hp==100,"Burst clears beetles without harm to hero %d" % hero)
		check(not game.hero.guarded,"Guard ends with the burst")
		game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
		var queen = game.enemies[0]
		var hp: int = queen.hp
		game.surge.meter = 100
		frame(["burst"])
		for i in 200:
			queen.enter("hover",60)
			frame()
			if not game.surge.active:
				break
		check(queen.hp==hp,"Burst cannot reach the airborne Queen")
	game.selection = game.Hero.SWORDMAN

func test_tower_waves():
	game.spawn(2,game.Gate.APPROACH,game.Bridge.ENTRANCE,game.Shrine.FIRST)
	check(game.enemies.size()==3,"Shrine opens with guards")
	for next in [game.Shrine.SECOND,game.Shrine.BOSS]:
		for enemy in game.enemies:
			enemy.hp = 0
		for i in 120:
			frame()
			if game.shrine==next:
				break
		check(game.shrine==next,"Shrine advances")
		if next==game.Shrine.SECOND:
			var elite = game.enemies.filter(func(e): return e.elite)[0]
			elite.enter("windup",40)
			game.hit(elite,5,0,0)
			check(elite.state=="windup","Elite armor ignores a light hit")
			game.hit(elite,5,0,0,2)
			check(elite.state=="hurt","A finisher breaks elite armor")
	check(game.enemies.size()==1 and game.enemies[0].kind=="fox","Fox arrives last")
	game.hurt(100,300)
	game.surge.meter = 0
	settle()
	check(game.mode=="defeat","Shrine defeat")
	frame(["confirm"])
	check(game.shrine==game.Shrine.BOSS and game.surge.meter==50 and game.tally.retries==1,"Retry at the fox with half a burst")

func test_records():
	var tally = preload("res://tally.gd").new()
	tally.use("cut")
	tally.land(10,1)
	var fresh: int = tally.score
	tally.use("cut")
	tally.land(10,1)
	check(tally.score-fresh<fresh,"Repeating a move earns less")
	tally.ticks = 600
	tally.best_combo = 20
	tally.weights = 8
	tally.attacks = 10
	var clean: Dictionary = tally.finish(0,1.0)
	check(clean.rank==4,"Fast, clean and varied play earns S")
	tally.retries = 2
	tally.hurts = 5
	check(tally.finish(0,1.0).rank<3,"Mistakes lower the rank")
	var progress = game.progress
	check(progress.record("test",clean).size()==4,"First clear sets every record")
	var slower := clean.duplicate()
	slower.time += 60
	slower.combo += 1
	check(progress.record("test",slower)==["combo"] and progress.bests.test.time==clean.time,"Only improvements replace records")
	progress.reset()

func test_boss_forms():
	game.mode = "play"
	game.selection = game.Hero.SWORDMAN
	for edge in [60,1220]:
		game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
		var queen = game.enemies[0]
		game.hero.position.x = queen.lane.x+edge
		queen.hp = 109
		queen.transformed = true
		queen.pattern = 1
		queen.age = queen.duration-1
		frame()
		check(queen.state=="crosswind" and not game.within_height(queen),"Protected Crosswind starts")
		for i in 40:
			frame()
		check(queen.state=="mark" and absf(queen.position.x-queen.destination.x)>200,"Diagonal marker at edge")
		for i in 44+game.Fighter.QUEEN_DIVE_TICKS:
			frame()
		check(queen.state=="touchdown" and game.hero.hp==85,"One committed Crosswind contact")
	game.spawn(2)
	var target = game.enemies[0]
	target.hp = 20
	target.enter("stagger",40)
	game.hit(target,24,0,0)
	game.hazards.append({"type":"ring","x":game.hero.position.x,"y":game.FLOOR_Y-17,"vx":0.0,"vy":0.0,"delay":0,"damage":10})
	frame()
	check(target.state=="defeated" and game.hero.hp==100 and game.hazards.is_empty(),"Lethal hit cancels hazard before impact")
	for i in 42:
		frame()
	check(game.camera.zoom.x>1 and game.mode=="play","Finish focuses before results")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	frame()
	check(target.age==42,"Focus loss freezes finish")
	frame(["confirm"])
	for i in game.FINISH-42:
		frame()
	check(game.mode=="results" and game.camera.zoom==Vector2.ONE and game.camera.offset==Vector2.ZERO,"Finish restores camera before results")
	game.mode = "play"
	game.spawn(2)
	game.hit(game.enemies[0],1000,0,0)
	for i in 35:
		frame()
	check(game.sequence and game.sequence.state=="defeated" and not game.sequence.transformed,"Overkill skips reveal")
	leave()
	check(game.mode=="title" and not game.sequence and game.camera.zoom==Vector2.ONE and game.camera.offset==Vector2.ZERO,"Title cancels cinematic")
	game.mode = "play"
	game.spawn(0)

func test_exhausted_idle():
	for selection in [game.Hero.SWORDMAN,game.Hero.MAGICIAN]:
		game.selection = selection
		game.spawn(0)
		var hero = game.hero
		var sprite = hero.swordman if game.sword else hero.magician
		var frames: SpriteFrames = sprite.sprite_frames
		check(frames.get_frame_count("exhausted")==12 and frames.get_animation_loop("exhausted"),"Breathing loop available")
		for hp in [30,31,0,1]:
			hero.hp = hp
			hero.render(game.clock)
			check(sprite.animation==(&"exhausted" if hp in [30,1] else &"idle"),"Idle at %d HP" % hp)
		frame([],-1.0)
		hero.render(game.clock)
		check(sprite.animation==(&"run" if game.sword else &"glide"),"Movement overrides exhaustion")
		frame()
		hero.render(game.clock)
		check(sprite.animation==&"exhausted" and sprite.flip_h,"Return to mirrored breathing")
		frame(["pause_game"])
		hero.render(game.clock)
		var paused_frame: int = sprite.frame
		for i in 10:
			frame()
		hero.render(game.clock)
		check(sprite.frame==paused_frame,"Pause freezes breathing")
		frame(["confirm"])
		for action in ["jump","light","dodge"]:
			frame([action])
			hero.render(game.clock)
			check(sprite.animation!=&"exhausted","Immediate override: "+action)
			for i in 50:
				frame()
			hero.render(game.clock)
			check(sprite.animation==&"exhausted","Rest after "+action)
		hero.hp = 31
		game.hurt(1,500)
		hero.render(game.clock)
		check(sprite.animation!=&"exhausted","Hurt takes priority at threshold")
		game.mode = "defeat"
		frame(["confirm"])
		sprite = game.hero.swordman if game.sword else game.hero.magician
		check(game.hero.hp==100 and sprite.animation==&"idle","Retry restores normal idle")
	game.selection = game.Hero.SWORDMAN
	game.spawn(0)

func test_gate():
	check(game.enemies.is_empty(),"Gate opens onto a safe approach")
	for i in 45:
		frame([],1.0)
	check(game.gate == game.Gate.FIRST and game.enemies.size()==2,"First trigger locks the lane")
	game.hero.hp = 63
	game.spin_left = 180
	for enemy in game.enemies:
		game.hit(enemy,50,0,0)
	var waited := settle()
	check(game.gate == game.Gate.TRAVEL and game.hero.hp==63 and game.spin_left==180-waited,"Walk onward with health and cooldowns intact")
	for i in 160:
		frame()
	check(game.enemies.is_empty() and game.mode=="play" and game.skills.is_empty(),"Wait without advancing or learning a skill")
	for i in 130:
		frame([],1.0)
	check(game.camera.position.x>0,"Camera follows travel")
	for i in 170:
		frame([],-1.0)
	check(game.camera.position.x==0 and game.enemies.is_empty(),"Backtrack without respawn")
	for i in 510:
		if game.gate == game.Gate.AMBUSH:
			break
		frame([],1.0)
	check(game.camera.position.x==2560 and game.enemies.size()==2 and game.hero.hp==63,"Second lock preserves health")
	for enemy in game.enemies:
		game.hit(enemy,50,0,0)
	settle()
	var delay: int = game.wave_delay
	frame(["pause_game"])
	frame()
	check(game.wave_delay==delay and delay>0,"Pending wave pauses")
	frame(["confirm"])
	for i in delay:
		frame()
	check(game.enemies.size()==3 and game.skills.is_empty(),"Gap waits for pack before reward")
	game.hurt(100,3000)
	frame()
	frame(["confirm"])
	check(game.hero.hp==100 and game.gate==game.Gate.AMBUSH and game.enemies.size()==2 and game.camera.position.x==2560,"Retry begins at ambush")
	game.spawn(0)

func test_bridge():
	game.session_only = true
	game.skills = ["echo_ring"]
	game.spawn(1)
	game.hurt(100,700)
	frame()
	frame(["confirm"])
	check(game.enemies.size()==4 and game.hero.hp==100,"Entrance checkpoint restores original group")
	game.hero.hp = 74
	for enemy in game.enemies:
		enemy.hp = 0
	frame()
	for i in 115:
		frame([],1.0)
	for i in 90:
		frame([],-1.0)
	check(game.enemies.is_empty() and game.mode=="play","Backtracking cannot replay the entrance")
	for i in 300:
		if game.bridge_phase==game.Bridge.AMBUSH:
			break
		frame([],1.0)
	check(game.hero.hp==74 and game.camera.position.x==1280,"Ambush carries HP and locks the middle view")
	game.enemies[0].hp = 0
	frame()
	check(game.enemies.size()==1 and game.enemies[0].kind=="beetle","Early diver kill still requires backup")
	game.hurt(100,2000)
	frame()
	frame(["confirm"])
	check(game.hero.hp==100 and game.enemies[0].kind=="diver","Backup retry restarts the whole ambush")
	for i in 2:
		game.enemies[0].hp = 0
		frame()
	for i in 240:
		if game.bridge_phase==game.Bridge.QUEEN:
			break
		frame([],1.0)
	var queen = game.enemies[0]
	check(queen.kind=="queen" and game.camera.position.x==2560,"Final lock at the mill")
	queen.hp = queen.maximum/2+1
	game.hero.position.x = game.hero.lane.x+60
	queen.position.x = game.hero.position.x+100
	queen.age = queen.duration-1
	frame()
	var target: Vector2 = queen.destination
	check(not queen.double_dive and target.x==game.hero.lane.x+105,"Above half is single and edge marker stays reachable")
	frame(["pause_game"])
	var clock: float = game.clock
	frame()
	check(queen.age==0 and game.clock==clock,"Pause freezes warning and mill")
	frame(["confirm"])
	queen.hp -= 1
	var pass_ticks: int = queen.duration + game.Fighter.QUEEN_DIVE_TICKS
	for i in pass_ticks:
		frame([],1.0)
	check(queen.state=="touchdown" and queen.position==target and game.hero.hp==100,"Committed single dive misses moving player")
	for i in queen.duration+20+1:
		frame()
	check(queen.state=="transform" and queen.hp==110,"Exact half waits for rise")
	for i in game.REVEAL+60:
		frame()
	check(queen.transformed and queen.state=="mark" and queen.double_dive,"First transformed attack is double")
	for i in pass_ticks:
		if queen.state=="dive" and queen.age==29 and queen.hp==110:
			game.hit(queen,5,100,200)
		frame()
	for i in 3:
		frame()
	check(queen.state=="rebound" and game.hero.hp==85 and queen.hp==105,"Counter does not cancel contact or the second pass")
	for i in 26:
		frame()
	check(queen.state=="mark" and queen.second_dive,"Second dive gets a new warning")
	for i in pass_ticks:
		frame()
	check(queen.state=="touchdown" and not game.within_height(queen),"Double dive ends protected")
	game.hero.invulnerable = 0
	game.hurt(100,3000)
	frame()
	frame(["confirm"])
	queen = game.enemies[0]
	check(queen.kind=="queen" and queen.hp==queen.maximum and game.hero.hp==100,"Queen checkpoint resets both combatants")
	queen.hp = 1
	queen.transformed = true
	queen.age = queen.duration-1
	frame()
	queen.position.x = game.hero.position.x+100
	game.mark_dive(queen)
	for i in queen.duration+29:
		frame()
	game.hit(queen,10,0,0)
	for i in 4:
		frame()
	check(game.bridge_phase==game.Bridge.VICTORY and not game.skills.has("downbeat"),"Lethal hit cancels a pending double before reward")
	for i in game.FINISH:
		frame()
	check(game.mode=="reward" and game.learned and game.skills.count("downbeat")==1,"Queen grants the reward once")
	game.mode = "play"
	game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
	game.enemies[0].hp = 0
	for i in game.FINISH+1:
		frame()
	check(not game.learned and game.skills.count("downbeat")==1,"Replay keeps existing unlock")
	game.mode = "play"
	game.skills = ["echo_ring"]
	game.selection = game.Hero.MAGICIAN
	for spell in ["lightning","frost"]:
		game.spawn(1,game.Gate.APPROACH,game.Bridge.AMBUSH)
		var diver = game.enemies[0]
		game.add_enemy("beetle",diver.position.x+95)
		game.attack(spell)
		game.release_spell(game.moves[spell])
		check(diver.hp==diver.maximum and diver.chilled==0 and game.enemies[1].hp<42,"No high target via "+spell+" secondary damage")
		game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
		queen = game.enemies[0]
		queen.enter("rise",20)
		queen.position.y = game.FLOOR_Y-30
		game.add_enemy("beetle",queen.position.x+95)
		game.attack(spell)
		game.release_spell(game.moves[spell])
		check(queen.hp==queen.maximum and queen.chilled==0 and game.hits==1,"Protected Queen rejects "+spell+" secondary damage")
	game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
	queen = game.enemies[0]
	queen.enter("dive",game.Fighter.QUEEN_DIVE_TICKS)
	queen.position.y = game.FLOOR_Y-150
	check(not game.within_height(queen),"Early descent outside grounded reach")
	queen.position.y += 1
	check(game.within_height(queen),"Descent enters grounded reach")
	queen.position.y = game.FLOOR_Y-7
	queen.age = queen.duration-1
	game.attack("frost")
	game.release_spell(game.moves.frost)
	check(queen.chilled>0 and queen.hp==queen.maximum-22,"Last descending sample accepts Frost")
	for selection in game.Hero.values():
		game.selection = selection
		game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
		queen = game.enemies[0]
		queen.position.x = game.hero.position.x+90
		frame(["heavy"])
		for i in 35:
			frame()
		check(queen.hp==queen.maximum and game.sp==100,"Grounded attack misses high hover without spending SP")
		frame(["jump","heavy"])
		for i in 20:
			frame()
		check(queen.hp==queen.maximum and game.hits==0 and game.sp==100,"Jump cannot reach hover")
		for state in ["hover","mark","touchdown","rebound","rise"]:
			queen.enter(state,20)
			queen.position.y = game.FLOOR_Y-40
			game.hit(queen,10,0,0)
			check(queen.hp==queen.maximum and not game.within_height(queen),"Protected phase "+state)
		var grounded := queen_counter(false)
		var aerial := queen_counter(true)
		print(game.Hero.keys()[selection]," first impact tick: grounded ",grounded,", aerial ",aerial)
		check(aerial>0 and aerial<grounded,"Jump connects earlier in the dive")
	game.selection = game.Hero.SWORDMAN
	game.session_only = false
	game.skills = []
	game.spawn(0)

func queen_counter(jump: bool) -> int:
	game.skills = ["echo_ring"]
	game.mode = "play"
	game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
	var queen = game.enemies[0]
	var first := 0
	for i in 6000:
		if game.mode!="play":
			break
		var response := preload("res://tests/counter.gd").inputs(game,jump)
		frame(response.actions,response.x)
		if first==0 and queen.hp<queen.maximum:
			first = queen.age
			check(queen.state=="dive","First hit occurs only during descent")
	check(game.mode=="reward","Queen strategy reaches reward without Bridge skills")
	check(game.hero.hp==100,"Timed counter avoids trading damage")
	game.mode = "play"
	return first

func test_swordman():
	for launch in [false,true]:
		game.spawn(0,game.Gate.FIRST)
		game.skills = ["echo_ring"] if launch else []
		game.enemies[0].position.x = 545
		frame(["light"])
		if launch:
			for i in 17:
				frame()
			frame(["light"])
		for i in 7:
			frame()
		frame(["heavy","up"])
		for i in (6 if launch else 5):
			frame()
		check(game.move==("rising_cut" if launch else "heavy_cut") and game.hero.age==0,"Buffered hit branch before recovery ends")
		game.hurt(10,600)
		check(game.hits==0 and game.move=="","Taking damage interrupts the follow-up and clears hits")
	game.skills = []
	game.spawn(0,game.Gate.FIRST)
	frame(["light"])
	for i in 7:
		frame()
	frame(["heavy"])
	for i in 3:
		frame()
	check(game.move=="cut" and game.hits==0,"Miss cannot cancel recovery or score")
	game.spawn(0,game.Gate.FIRST)
	game.enemies[0].position.x = 545
	for cut in ["cut","return_cut","cleave"]:
		frame(["light"])
		check(game.move == cut,"Sword chain "+cut)
		for i in game.moves[cut].duration+2:
			frame()
	check(game.enemies.size()==1,"Finisher defeats beetle")
	game.spawn(0)
	frame(["light"])
	for i in 30:
		frame()
	frame(["light"])
	check(game.move=="cut","Late press starts a fresh combo")
	game.hurt(10,400)
	game.hero.render(game.clock)
	check(game.hero.swordman.animation==&"hurt","Swordman flinches on damage")
	for i in 16:
		frame()
	frame(["light"],-1.0)
	game.hero.render(game.clock)
	check(game.move=="cut" and game.hero.swordman.flip_h,"Hurt breaks combo and slash mirrors")
	game.spawn(0)
	frame(["up","heavy"])
	check(game.move=="heavy_cut","Launcher locked on fresh save")
	game.spawn(0)
	frame(["jump","ring"])
	game.hero.render(game.clock)
	check(game.hero.swordman.animation==&"jump","Swordman uses airborne animation")
	check(game.spin_left==0 and game.move=="","No airborne spin before bridge")
	game.spawn(0,game.Gate.FIRST)
	game.enemies[0].position.x = 330
	game.enemies[1].position.x = 580
	game.add_enemy("beetle",550)
	frame(["ring"])
	for i in 36:
		frame()
	check(game.enemies[0].hp==7 and game.enemies[1].hp==7,"Spin hits once per side")
	check(game.hits==3 and game.hit_damage==105,"Three victims count once each")
	frame(["pause_game"])
	var left: int = game.spin_left
	frame()
	frame(["confirm"])
	check(game.spin_left == left,"Pause freezes spin cooldown")
	until_idle()
	frame(["dodge"])
	game.hero.render(game.clock)
	check(game.hero.swordman.animation==&"dodge","Swordman uses dodge animation")
	check(game.hero.state=="dodge","Dodge available during spin cooldown")
	for i in 60:
		frame()
	check(game.hits==0 and game.hit_damage==0,"Inactive hit counter expires")
	game.skills = game.SKILLS.duplicate()
	game.save_profile()
	game.skills = []
	game.load_profile()
	game.mode = "play"
	game.spawn(0,game.Gate.FIRST)
	game.enemies[0].position.x = 555
	frame(["up","heavy"])
	for i in 10:
		frame()
	check(game.move=="rising_cut" and game.enemies[0].velocity.y<0,"Saved gate unlock launches")
	frame(["jump"])
	for i in 6:
		frame()
	frame(["ring"])
	check(game.move=="spin" and game.spin_left==180,"Saved bridge unlock enables aerial spin")
	for i in 179:
		frame()
	check(game.spin_left==1 and game.hero.position.y==game.FLOOR_Y,"Landing does not reset cooldown")
	frame(["ring"])
	check(game.move=="spin" and game.spin_left==180,"Spin ready after three seconds")
	game.spawn(0)
	game.skills = []

func test_moth_shot():
	game.mode = "play"
	game.selection = game.Hero.SWORDMAN
	for side in [-1,1]:
		game.spawn(2)
		game.enemies.pop_back().queue_free()
		game.hero.position.x = 640
		game.add_enemy("moth",640+side*400.0)
		var moth = game.enemies[0]
		moth.position.y = game.FLOOR_Y-92
		moth.cooldown = 0
		frame()
		for i in 42:
			frame()
		var orb: Dictionary = game.hazards[0]
		check(orb.type=="orb" and absf(orb.x-moth.position.x)<45 and absf(orb.y-moth.position.y)<45,"Orb starts at the moth")
		check(absf(Vector2(orb.vx,orb.vy).length()-4)<0.01,"Orb is slow")
		var path := Vector2(orb.vx,orb.vy)
		moth.cooldown = 500
		for i in 60:
			frame([],0.2 if i<20 else -0.2)
		check(Vector2(orb.vx,orb.vy)==path and game.hazards.size()==1,"Orb flies straight, one at a time")
		for i in 60:
			frame()
		check(game.hero.hp==94 and game.hazards.is_empty(),"Orb does small damage once, HP %d, left %s" % [game.hero.hp,game.hazards])

func test_lance():
	for case in [[2600.0,false],[3200.0,false],[3500.0,false],[3780.0,false],[3500.0,true]]:
		for spot in [0,1,2]:
			game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
			var queen = game.enemies[0]
			queen.lance_wide = not case[1]
			game.hero.position.x = case[0]
			queen.transformed = true
			queen.hp = 100
			queen.pattern = 2
			queen.age = queen.duration-1
			frame()
			check(queen.state=="glide","Lance follows Crosswind")
			for i in 40:
				frame()
			check(queen.state=="aim" and not game.within_height(queen),"Lance aims out of reach")
			var end: float = queen.position.x+queen.facing*game.lance_reach(queen)
			check(absf(end-game.hero.position.x)<1,"Lance points at the hero from %d" % case[0])
			check(queen.angle==(45.0 if case[1] or absf(case[0]-3200)<88 else 30.0),"Lance angle")
			check(queen.position.x>=queen.lane.x+70 and queen.position.x<=queen.lane.y-70,"Lance stays in the lane")
			queen.render(game.clock)
			var chest: Vector2 = queen.position+queen.lance_sprite.position
			check(queen.lance_sprite.visible and chest.distance_to(game.lance_from(queen))<0.1,"Beam starts at the chest")
			check(queen.lance_sprite.flip_h==(game.hero.position.x<queen.position.x) and queen.lance_sprite.frame==3,"She faces the hero before the warning line")
			# 0 stays put, 1 stands under her, 2 steps past the impact.
			if spot==1:
				game.hero.position.x = queen.position.x
			elif spot==2 and end+queen.facing*75>queen.lane.x+60 and end+queen.facing*75<queen.lane.y-60:
				game.hero.position.x = end+queen.facing*75
			elif spot==2:
				continue
			for i in 60:
				frame()
			check(game.hero.hp==(82 if spot==0 else 100),"Lance spot %d at %d takes %d HP left" % [spot,case[0],game.hero.hp])
			check(queen.state=="mark" and not queen.double_dive,"A single dive follows the lance")
	game.spawn(1,game.Gate.APPROACH,game.Bridge.QUEEN)
	var angles := []
	game.hero.position.x = 3700
	for i in 2:
		game.plan_lance(game.enemies[0])
		angles.append(game.enemies[0].angle)
	check(angles==[45.0,30.0],"Lance alternates both angles")
	game.enemies[0].pattern = 2
	game.enemies[0].enter("hover",2)
	frame()
	frame()
	check(game.enemies[0].state=="mark","No lance above half health")

func fox_at(phase: int, gap: float):
	game.mode = "play"
	game.spawn(2)
	var fox = game.enemies[0]
	for i in phase:
		fox.duel.evolve(fox)
	game.loot.items.clear()
	fox.hp = [990,660,330][phase]-1
	if phase<2:
		fox.hp = 990-330*phase
	fox.position.x = 640
	game.hero.position.x = 640-gap
	return fox

func test_fox():
	var fox = fox_at(0,200)
	check(fox.hp==990 and fox.maximum==990,"Fox has 990 HP")
	# Every attack hits a hero who ignores it.
	for case in [[0,"pounce",84],[0,"claw",90],[0,"sweep",86],[1,"foxfire",92],[1,"vanish",84],[2,"slam",78],[2,"pierce",90],[2,"beam",84]]:
		fox = fox_at(case[0],170)
		fox.duel.start(fox,case[1])
		var first := 100
		for i in 200:
			frame()
			if game.hero.hp<100:
				first = game.hero.hp
				break
		check(first==case[2],"%s first hit leaves %d HP" % [case[1],first])
		if case[1]!="pierce" and case[1]!="foxfire":
			continue
		check(game.hazards.size()>0 or case[1]=="foxfire","Volley continues")
	# Avoiding by moving, jumping or dodging works for all of them.
	for phase in 3:
		for attack in fox.duel.PLANS[phase]:
			for gap in [130,330,-330]:
				for volley in (3 if attack=="pierce" else 1):
					fox = fox_at(phase,gap)
					fox.duel.volley = volley
					fox.duel.start(fox,attack)
					for i in 330:
						var response := preload("res://tests/duel.gd").inputs(game)
						response.actions.erase("heavy")
						frame(response.actions,response.x)
						if fox.state=="idle" and game.hazards.is_empty():
							break
						fox.cooldown = 60
					check(game.hero.hp==100,"%s avoidable from %d (volley %d), HP %d" % [attack,gap,volley,game.hero.hp])
	fox = fox_at(1,200)
	fox.duel.start(fox,"vanish")
	frame()
	game.hit(fox,20,0,0)
	check(fox.hp==660 and not game.within_height(fox),"Vanished fox cannot be hit")
	fox = fox_at(0,300)
	fox.cooldown = 99
	fox.hp = 661
	frame()
	check(not game.sequence,"Phase two waits for two thirds")
	fox.hp = 660
	for phase in [1,2]:
		game.hazards.append({"type":"orb","x":100.0,"y":300.0,"vx":0.0,"vy":0.0,"delay":0,"damage":6})
		frame()
		check(game.sequence==fox and fox.state=="transform" and game.hazards.is_empty(),"Phase change clears hazards")
		frame(["pause_game"])
		var age: int = fox.age
		frame()
		check(fox.age==age,"Pause freezes the phase change")
		frame(["confirm"])
		for i in 100:
			frame(["heavy"])
			if not game.sequence:
				break
		check(fox.duel.phase==phase and fox.hp==990-330*phase,"Phase %d keeps her health" % (phase+1))
		fox.hp = 330
		fox.cooldown = 99
	game.hit(fox,400,0,0)
	for i in 8:
		frame()
	check(game.sequence==fox and fox.state=="defeated","Final blow starts the farewell")
	for i in game.FINISH:
		frame()
	check(game.mode=="results","Fox defeat clears the game")
	fox = fox_at(1,60)
	fox.duel.start(fox,"pounce")
	fox.hp = 5
	game.hit(fox,30,0,0)
	for i in 6:
		frame()
	check(game.sequence==fox and fox.state=="defeated","A lethal hit skips the phase change")
	game.mode = "play"
	game.spawn(0)

# Plays every attack and checks that the clips are complete and contact frames line up.
func test_fox_frames():
	var Frames = preload("res://characters/fox_frames.gd")
	var seen := {}
	for phase in 3:
		for attack in ["roam"]+preload("res://fox.gd").PLANS[phase]:
			var fox = fox_at(phase,150 if attack=="claw" else 570)
			if attack!="roam":
				fox.duel.start(fox,attack)
			else:
				fox.cooldown = 999
			for i in 330:
				game.hero.hp = 100
				var before: int = game.hazards.filter(func(h): return h.type=="blade" and h.delay==0).size()
				frame([],0.0)
				var pose: Array = fox.duel.pose(fox,game.clock)
				var rows: Array = Frames.WOMAN_ROWS if pose[0]==2 else Frames.FOX_ROWS
				if not rows.has(pose[1]) or pose[2]<0 or pose[2]>11:
					check(false,"Valid frame for %s: %s" % [fox.state,pose])
				seen.get_or_add([pose[0],pose[1]],{})[pose[2]] = true
				if attack=="pierce" and game.hazards.filter(func(h): return h.type=="blade" and h.delay==0).size()>before:
					check(pose[1]=="throw" and pose[2] in [6,7],"Blade leaves the open hand, frame %d" % pose[2])
				if fox.state=="slam" and fox.age==0:
					check(pose[1]=="slam" and pose[2]==2,"Bell is on the ground at impact")
				fox.cooldown = maxi(fox.cooldown,2)
	for need in [[0,"idle",12],[0,"run",12],[0,"pounce",11],[0,"land",12],[0,"claw",12],[0,"claw2",12],[0,"spin",12],[0,"pant",12],
			[1,"howl",12],[1,"vanish",12],[1,"ambush",12],[2,"idle",12],[2,"walk",12],[2,"raise",12],[2,"leap",12],[2,"slam",10],
			[2,"pant",12],[2,"guard",12],[2,"ring",12],[2,"throw",12]]:
		var count: int = seen.get([need[0],need[1]],{}).size()
		check(count>=need[2],"Form %d %s shows %d of %d frames" % [need[0]+1,need[1],count,need[2]])
	check(Frames.FOX_ROWS.size()*12>=132 and Frames.WOMAN_ROWS.size()*12>=132,"Both forms match the heroes' frame counts")
	game.mode = "play"
	game.spawn(0)
