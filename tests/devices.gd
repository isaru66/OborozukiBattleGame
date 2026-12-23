extends SceneTree

var game
var failed := false
const TRIGGER := -1
var counter = load(get_script().resource_path.get_base_dir().path_join("counter.gd"))

func _initialize():
	call_deferred("run")

func send(code: int, pad: bool, pressed: bool):
	var event
	if pad and code == TRIGGER:
		event = InputEventJoypadMotion.new()
		event.axis = JOY_AXIS_TRIGGER_RIGHT
		event.axis_value = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		return
	if pad:
		event = InputEventJoypadButton.new()
		event.button_index = code
	else:
		event = InputEventKey.new()
		event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

var seen_spells := {}

func play(pad: bool, selection: int):
	game.selection = selection
	game.skills = game.SKILLS.duplicate() if pad else []
	var mage: bool = game.mage
	game.spawn(0)
	game.mode = "title"
	var confirm: int = JOY_BUTTON_A if pad else KEY_SPACE
	var left: int = JOY_BUTTON_DPAD_LEFT if pad else KEY_LEFT
	var right: int = JOY_BUTTON_DPAD_RIGHT if pad else KEY_RIGHT
	var heavy: int = JOY_BUTTON_Y if pad else KEY_X
	var light: int = JOY_BUTTON_X if pad else KEY_Z
	var cast: int = JOY_BUTTON_LEFT_SHOULDER if pad else KEY_V
	var down: int = JOY_BUTTON_DPAD_DOWN if pad else KEY_DOWN
	var combo := []
	var spells := {}
	var dodge: int = JOY_BUTTON_RIGHT_SHOULDER if pad else KEY_SHIFT
	var jumped := false
	var burst := false
	var dodged := false
	var held := {}
	for i in 14000:
		await physics_frame
		var desired := []
		burst = burst or game.surge.active
		if mage and game.move in game.SPELL_COST:
			spells[game.move] = true
		if game.mode!="play" or game.sequence or game.hero.state=="hurt":
			combo.clear()
		if game.mode in ["title","controls","reward"] and i%3 == 0:
			desired.append(confirm)
		elif not combo.is_empty():
			desired = combo.pop_front()
		elif game.mode == "play" and game.bridge_phase==game.Bridge.QUEEN:
			var response: Dictionary = counter.inputs(game,true)
			if game.enemies[0].state=="hover" and game.enemies[0].age==15 and not dodged:
				desired.append(dodge)
			dodged = dodged or game.hero.state=="dodge"
			if response.x != 0:
				desired.append(right if response.x>0 else left)
			if "jump" in response.actions:
				desired.append(confirm)
			if "heavy" in response.actions:
				desired.append(heavy)
			jumped = jumped or game.hero.velocity.y < -500
		elif game.mode == "play" and not game.enemies.is_empty() and game.enemies[0].duel:
			var response: Dictionary = preload("res://tests/duel.gd").inputs(game)
			if response.x != 0:
				desired.append(right if response.x>0 else left)
			for action in response.actions:
				desired.append({"jump":confirm,"heavy":heavy,"dodge":dodge,"burst":TRIGGER if pad else KEY_B}[action])
		elif game.mode == "play" and game.surge.meter>=100 and not game.enemies.is_empty() and game.hero.state=="idle":
			desired.append(TRIGGER if pad else KEY_B)
		elif game.mode == "play" and game.enemies.is_empty():
			desired.append(right)
		elif game.mode == "play":
			var nearest = game.enemies[0]
			for enemy in game.enemies:
				if absf(enemy.position.x-game.hero.position.x) < absf(nearest.position.x-game.hero.position.x):
					nearest = enemy
			var dx: float = nearest.position.x - game.hero.position.x
			if absf(dx)>(430 if mage else 82) or (dx != 0 and signf(dx)!=game.hero.facing):
				desired.append(right if dx>0 else left)
			if nearest.diving_moth and nearest.state == "mark":
				desired = [right if nearest.destination.x < game.hero.lane.x+640 else left]
				if nearest.age == 40:
					desired.append(dodge)
			elif nearest.diving_moth and nearest.state == "hover" and absf(dx)<115:
				if game.hero.position.y == game.FLOOR_Y and nearest.age < nearest.duration-45:
					desired.append(confirm)
				elif game.hero.position.y < game.FLOOR_Y-70 and game.hero.velocity.y < 0 and game.ticks%4==0:
					desired.append(heavy if mage and game.sp>=24 else light)
			elif mage and (not nearest.diving_moth or nearest.state=="landed") and absf(dx)<520 and not game.freeze:
				if game.hero.state=="idle" and game.hero.position.y==game.FLOOR_Y and dx*game.hero.facing>=0:
					desired = [cast]
					var forward := right if game.hero.facing==1 else left
					if game.sp>=54 and nearest.chilled==0:
						combo = [[down],[],[down,heavy]]
					elif game.sp>=24:
						combo = [[down],[down,forward],[forward,light]]
					else:
						combo = [[down],[],[down,light]]
			elif not mage and (not nearest.diving_moth or nearest.state=="landed") and absf(dx)<140 and game.ticks%6==0 and not game.freeze:
				desired.append(heavy)
			if game.stage == 1:
				dodged = dodged or game.hero.state == "dodge"
		for button in held.keys():
			if button not in desired:
				send(button,pad,false)
				held.erase(button)
		for button in desired:
			if not held.has(button):
				send(button,pad,true)
				held[button] = true
		if game.mode in ["results","defeat"]:
			break
	for button in held:
		send(button,pad,false)
	if mage:
		print("Command spells: ",spells.keys())
		seen_spells.merge(spells)
		# Ember is only needed when SP runs low, so it may appear in either run.
		if not spells.has("frost") or not spells.has("lightning") or (pad and seen_spells.size()!=3):
			failed = true
	print(game.Hero.keys()[selection]," ","Gamepad" if pad else "Keyboard",": ",game.mode," stage ",game.stage+1," HP ",game.hero.hp," jump ",jumped," dodge ",dodged," burst ",burst)
	if game.mode != "results" or game.pad != pad or not jumped or not dodged or not burst:
		failed = true

func run():
	game = load("res://main.gd").new()
	game.session_only = true
	game.profile = "user://device-test-%s.json" % Time.get_ticks_usec()
	root.add_child(game)
	for selection in game.Hero.values():
		await play(false,selection)
		await play(true,selection)
	var until := Time.get_ticks_msec() + 650
	while Time.get_ticks_msec() < until:
		OS.delay_msec(10)
		await process_frame
	print("DEVICE FAIL" if failed else "DEVICE PASS")
	quit(1 if failed else 0)
