extends Node2D

const Fighter = preload("res://fighter.gd")
const Hero = Fighter.Hero
const SPIN_TICKS := 180
enum Gate { APPROACH, FIRST, TRAVEL, AMBUSH, REINFORCEMENTS, PACK }
enum Bridge { ENTRANCE, CROSSING, AMBUSH, BACKUP, MILL_ROAD, QUEEN, VICTORY }
var bridge_phase := Bridge.ENTRANCE
var bridge := preload("res://stages/bridge.gd").new()
const LAST_VIEW := 2560.0
const FIRST_ENTRY := 455.0
const SECOND_ENTRY := LAST_VIEW + 480
var gate := Gate.APPROACH
var split := 0
var wave_delay := 0
var learned := false
var camera := Camera2D.new()
var orchard := preload("res://stages/orchard.gd").new()
const Strike = preload("res://strike.gd")
const Fox = preload("res://fox.gd")
const Command = preload("res://spell_command.gd")
var command: Command
var paused_at := 0
var paused_now := 0
const MENU_LOCK := 40
var menu_age := 0
var cast_note := ""
var cast_note_ticks := 0
const FLOOR_Y := Fighter.FLOOR_Y
const SKILLS := ["echo_ring", "downbeat"]
const STAGES := ["Orchard Gate", "Windmill Bridge", "Foxfire Shrine"]
const FOREST := [preload("res://stages/gate.webp"),preload("res://stages/bridge.webp"),preload("res://stages/shrine.webp")]
const SPELL_COST := {"ember":0, "lightning":24, "frost":30}
const SPELL_NAMES := {"ember":"Ember", "lightning":"Lightning Bolt", "frost":"Frost Bloom"}
const MOVES := {
	"staff_jab": ["staff_jab", 6, 4, 18, 12, 106, 65, 0],
	"staff_swing": ["staff_swing", 14, 6, 30, 28, 125, 270, 130],
	"cut": ["cut", 6, 4, 14, 12, 137, 55, 0],
	"return_cut": ["return_cut", 7, 4, 16, 14, 147, 70, 0],
	"cleave": ["cleave", 10, 5, 22, 22, 158, 370, 190],
	"heavy_cut": ["heavy_cut", 15, 6, 33, 32, 169, 335, 150],
	"rising_cut": ["rising_cut", 10, 5, 23, 16, 150, 75, 790],
	"air_cut": ["air_cut", 7, 5, 16, 14, 145, 85, 210],
	"spin": ["spin", 10, 13, 32, 35, 365, 420, 210],
	"ember": ["firebolt", 10, 1, 20, 13, 550, 75, 0],
	"lightning": ["firebolt", 17, 1, 34, 37, 790, 135, 160],
	"frost": ["ward", 15, 1, 38, 22, 625, 0, 0],
}
var moves := {}
var controls := preload("res://controls.gd").new()
var backdrop := Sprite2D.new()
var selection := Hero.SWORDMAN
var mage: bool:
	get: return selection == Hero.MAGICIAN
var sword: bool:
	get: return selection == Hero.SWORDMAN
var spin_left := 0
var sp := 100.0
var impacts := []
var elapsed := 0
var petals := Node2D.new()
var hud := preload("res://hud.gd").new()
var sound := preload("res://chimes.gd").new()
var hero: Fighter
var enemies: Array[Fighter] = []
var hazards := []
var sparks := []
var stage := 0
var mode := "title"
var clock := 0.0
var ticks := 0
var freeze := 0
const REVEAL := 54
const FINISH := 96
var sequence: Fighter
var move := ""
var chain := 0
var chain_timer := 0
var hits := 0
var hit_damage := 0
var hit_until := 0
var heavy_up := false
var buffer := {}
var skills := []
var profile := "user://skills.json"
var save_warning := ""
var session_only := false
var toast := ""
var toast_ticks := 0
var pad := false
enum Shrine { FIRST, REST, SECOND, HUSH, BOSS }
const XP := {"beetle":10, "moth":10, "diver":18, "queen":90, "fox":260}
const BOSS_CARDS := ["", "queen", "fox"]
const FINISHERS := ["cleave","staff_swing","spin"]
var shrine := Shrine.BOSS
var progress := preload("res://progress.gd").new()
var tally := preload("res://tally.gd").new()
var surge := preload("res://surge.gd").new()
var loot := preload("res://loot.gd").new()
var fallen: Array[Fighter] = []
var popups := []
var tremor := 0.0
var result := {}
var records := []
var new_card := ""
var cursor := 0
var last_vertical := 0
var options_from := "title"

const SAVES := ["skills.json","skills-progress.json","skills-settings.json"]

# The save folder follows the game's name. Copies saves made under the old name
# once, leaving the originals, and never touches a folder that is already in use.
static func adopt_saves(from: String, to: String):
	if SAVES.any(func(name): return FileAccess.file_exists(to.path_join(name))):
		return
	for name in SAVES:
		if FileAccess.file_exists(from.path_join(name)):
			DirAccess.copy_absolute(from.path_join(name),to.path_join(name))

func _ready():
	if profile == "user://skills.json" and not session_only:
		var folder := OS.get_user_data_dir()
		adopt_saves(folder.get_base_dir().path_join("Orchard Chime"),folder)
	surge.game = self
	loot.game = self
	loot.luck.randomize()
	sound.progress = progress
	progress.locate(profile)
	if not session_only:
		progress.load_all()
	for id in MOVES:
		var a: Array = MOVES[id]
		moves[id] = Strike.new(a[0],a[1],a[2],a[3],a[4],a[5],a[6],a[7])
	backdrop.centered = false
	backdrop.scale = Vector2.ONE * (1280.0 / FOREST[0].get_width())
	add_child(backdrop)
	add_child(orchard)
	add_child(bridge)
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	petals.draw.connect(draw_petals)
	add_child(petals)
	loot.z_index = 1
	add_child(loot)
	add_child(sound)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(hud)
	hud.z_index = 10
	hud.game = self
	Input.joy_connection_changed.connect(_controller_changed)
	spawn(0)
	load_profile()

func draw_petals():
	for actor in enemies + [hero]:
		if not actor.visible or (actor.duel and actor.duel.hidden(actor)):
			continue
		var width := 88.0 if actor.kind == "fox" else 50.0
		petals.draw_set_transform(Vector2(actor.position.x,FLOOR_Y),0,Vector2(width,10))
		petals.draw_circle(Vector2.ZERO,1,Color("28362688"))
	for i in 22:
		var x := fposmod(i*197+clock*(9+i%6)-camera.position.x*1.1, 1320)-20+camera.position.x
		var y := 190+(i*71)%325+sin(clock*1.6+i)*10
		petals.draw_set_transform(Vector2(x,y),clock+i,Vector2(1.0,0.45))
		petals.draw_circle(Vector2.ZERO, 3.5, Color("fff8bfcf"))

func _input(event):
	if mage and mode == "play" and not sequence:
		controls.capture(event)
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false

func _controller_changed(_device, connected):
	if not connected and mode == "play":
		cancel_command()
		open("pause")
		pad = false

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "play":
		cancel_command()
		open("pause")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		keep_progress()

func keep_progress():
	if not session_only and not progress.save_progress():
		save_warning = "Hero progress in memory only. Retry saving from the pause menu."

func load_profile():
	if not FileAccess.file_exists(profile):
		mode = "title"
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(profile)) == OK and json.data in [[], ["echo_ring"], SKILLS]:
		skills = json.data
		mode = "title"
	else:
		mode = "recovery"

func save_profile():
	if session_only:
		return
	var temp := profile + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	save_warning = "Skills in memory only. Retry saving from the pause menu."
	if not file:
		return
	file.store_string(JSON.stringify(skills))
	file.flush()
	var result := file.get_error()
	file.close()
	if result == OK and DirAccess.rename_absolute(temp, profile) == OK:
		save_warning = ""

func spawn(index: int, checkpoint := Gate.APPROACH, bridge_start := Bridge.ENTRANCE, shrine_start := Shrine.BOSS, retry := false):
	surge.stop()
	if retry:
		tally.retries += 1
		surge.meter = maxf(50,surge.meter)
	else:
		tally = preload("res://tally.gd").new()
	for body in fallen:
		body.queue_free()
	fallen.clear()
	popups.clear()
	loot.items.clear()
	tremor = 0
	shrine = shrine_start
	command = null
	controls.edges.clear()
	sequence = null
	camera.zoom = Vector2.ONE
	camera.offset = Vector2.ZERO
	for actor in enemies + [hero]:
		if actor:
			actor.queue_free()
	enemies.clear()
	hazards.clear()
	sparks.clear()
	impacts.clear()
	sp = 100.0
	spin_left = 0
	elapsed = 0
	buffer.clear()
	stage = index
	gate = checkpoint
	bridge_phase = bridge_start
	toast_ticks = 0
	cast_note_ticks = 0
	split = 0
	wave_delay = 0
	learned = false
	reset_hits()
	scroll_to(0)
	orchard.visible = stage == 0 and mode not in ["title","controls","recovery"]
	bridge.visible = stage == 1
	backdrop.visible = not orchard.visible and not bridge.visible
	backdrop.texture = FOREST[stage]
	hero = Fighter.new("hero", 225, selection)
	hero.z_index = 2
	hero.maximum = progress.max_hp(selection)
	hero.hp = hero.maximum
	add_child(hero)
	match stage:
		0:
			if gate == Gate.FIRST:
				hero.position.x = FIRST_ENTRY
				begin_fight(false)
			elif gate == Gate.AMBUSH:
				hero.position.x = SECOND_ENTRY
				begin_fight(true)
		1:
			if bridge_start == Bridge.ENTRANCE:
				add_enemy("beetle", 550)
				add_enemy("moth", 795)
				add_enemy("beetle", 975)
				add_enemy("moth", 1150)
			else:
				lock_bridge(bridge_start,true)
		2:
			begin_wave()
	ticks = 0
	freeze = 0
	chain_timer = 0
	chain = 0
	move = ""
	hero.render(clock)

func begin_wave():
	match shrine:
		Shrine.FIRST:
			toast = "The shrine's guards have spotted you!"
			toast_ticks = 90
			add_enemy("beetle",880)
			add_enemy("moth",1010)
			add_enemy("beetle",1180)
		Shrine.SECOND:
			toast = "Elite ahead! Its attacks shrug off light hits."
			toast_ticks = 110
			add_enemy("diver",980)
			add_enemy("beetle",1160,true)
			add_enemy("moth",130)
		Shrine.BOSS:
			add_enemy("fox",980)

func shrine_step():
	match shrine:
		Shrine.FIRST, Shrine.SECOND:
			if enemies.is_empty():
				hazards.clear()
				shrine = Shrine.REST if shrine == Shrine.FIRST else Shrine.HUSH
				wave_delay = 80
				loot.treat()
				if shrine == Shrine.HUSH:
					toast = "A bell rings in the moonlight..."
					toast_ticks = 90
					sound.play_note(98)
		Shrine.REST, Shrine.HUSH:
			wave_delay -= 1
			if wave_delay == 0:
				shrine = Shrine.SECOND if shrine == Shrine.REST else Shrine.BOSS
				begin_wave()

func scroll_to(left: float):
	camera.position.x = roundf(left)
	orchard.scroll = camera.position.x
	bridge.scroll = camera.position.x
	camera.force_update_scroll()

func lock_bridge(fight: Bridge, retry := false):
	bridge_phase = fight
	var left := LAST_VIEW if fight == Bridge.QUEEN else 1280.0
	scroll_to(left)
	hero.lane = Vector2(left,left+1280)
	if retry:
		hero.position.x = left+480
	add_enemy("queen" if fight == Bridge.QUEEN else "diver",left+875)
	toast = "Step beside the mark. Hit her on the way down, not after landing." if fight == Bridge.QUEEN else "Jump to attack, or dodge the dive and strike after landing."
	toast_ticks = 115

func release_lane():
	hazards.clear()
	reset_hits()
	split = elapsed
	hero.lane = Vector2(0,LAST_VIEW+1280)
	sound.play_note(880)

func bridge_step():
	match bridge_phase:
		Bridge.ENTRANCE, Bridge.BACKUP:
			if enemies.is_empty():
				release_lane()
				bridge_phase = Bridge.CROSSING if bridge_phase == Bridge.ENTRANCE else Bridge.MILL_ROAD
		Bridge.CROSSING, Bridge.MILL_ROAD:
			var to_mill := bridge_phase == Bridge.MILL_ROAD
			var stop := LAST_VIEW if to_mill else 1280.0
			scroll_to(move_toward(camera.position.x,clampf(hero.position.x-480,0,stop),16))
			if hero.position.x >= stop+480:
				lock_bridge(Bridge.QUEEN if to_mill else Bridge.AMBUSH)
		Bridge.AMBUSH:
			if enemies.is_empty() or enemies[0].state == "landed":
				bridge_phase = Bridge.BACKUP
				add_enemy("beetle",hero.lane.x+1100 if hero.position.x < hero.lane.x+640 else hero.lane.x+180,true)

func begin_fight(second: bool):
	var left := LAST_VIEW if second else 0.0
	scroll_to(left)
	hero.lane = Vector2(left,left+1280)
	if second:
		gate = Gate.AMBUSH
		toast = "Behind you!"
		toast_ticks = 75
		add_enemy("beetle",left+145)
		add_enemy("moth",left+980)
	else:
		gate = Gate.FIRST
		add_enemy("beetle",915)
		add_enemy("beetle",1160)

func gate_step():
	match gate:
		Gate.APPROACH:
			if hero.position.x >= FIRST_ENTRY:
				begin_fight(false)
		Gate.FIRST:
			if enemies.is_empty():
				release_lane()
				gate = Gate.TRAVEL
		Gate.TRAVEL:
			scroll_to(move_toward(camera.position.x,clampf(hero.position.x-480,0,LAST_VIEW),16))
			if hero.position.x >= SECOND_ENTRY:
				begin_fight(true)
		Gate.AMBUSH:
			if enemies.is_empty():
				gate = Gate.REINFORCEMENTS
				wave_delay = 48
				toast = "Beetles incoming!"
				toast_ticks = 75
		Gate.REINFORCEMENTS:
			wave_delay -= 1
			if wave_delay == 0:
				gate = Gate.PACK
				for x in [110,940,1150]:
					add_enemy("beetle",LAST_VIEW+x,x == 1150)
		Gate.PACK:
			if enemies.is_empty():
				clear_encounter()

func add_enemy(type: String, x: float, elite := false):
	var enemy := Fighter.new(type, x)
	enemy.maximum = roundi(enemy.maximum * progress.ENEMY_HP[progress.difficulty])
	enemy.hp = enemy.maximum
	if elite:
		enemy.promote()
	enemy.lane = hero.lane
	enemy.facing = 1 if x < hero.position.x else -1
	enemy.cooldown = 35 + enemies.size() * 32
	if type == "fox":
		enemy.duel = Fox.new()
		enemy.duel.game = self
		enemy.cooldown = 50
	enemies.append(enemy)
	add_child(enemy)
	enemy.render(clock)

func _physics_process(_delta):
	var input := controls.sample()
	if mage and mode == "play":
		# Use one event stream so a spell finisher cannot also buffer a staff hit.
		for action in ["cast","jump","light","heavy","ring","dodge"]:
			input[action] = false
		for event in input.edges:
			if event.action != "direction":
				input[event.action] = true
	step(input)
	if bridge.visible and mode == "play":
		bridge.clock = clock
		bridge.queue_redraw()
	petals.queue_redraw()
	for actor in enemies + [hero]:
		if actor == sequence and actor.state == "defeated" and actor.age <= 9:
			continue
		actor.render(clock)
	hero.visible = not fronting()
	if mode != "pause" and not freeze:
		tumble()
	if not sequence:
		sway()
	loot.queue_redraw()
	hud.queue_redraw()
	sound.music(theme(),mode == "pause" or surge.intro > 0)

func theme() -> String:
	if fronting() or mode == "results":
		return "title"
	if sequence and sequence.state == "defeated":
		return ""
	if not enemies.is_empty() and enemies[0].kind in ["queen","fox"]:
		return "fury" if enemies[0].transformed or (enemies[0].duel and enemies[0].duel.phase) else "boss"
	return ["orchard","bridge","tower"][stage]

# Defeated enemies are purely visual from here on; they never hold up a wave.
func tumble():
	for body in fallen.duplicate():
		body.age += 1
		body.velocity.y += 34
		body.position += body.velocity / 60
		if body.position.y > FLOOR_Y:
			body.position.y = FLOOR_Y
			body.velocity.y *= -0.45
		body.render(clock)
		if body.age > 26:
			burst(body.position-Vector2(0,35),16,1.5,Color("ffc6dd"))
			fallen.erase(body)
			body.queue_free()

func jolt(amount: float):
	if progress.shake:
		tremor = maxf(tremor,amount)

# A slight zoom leaves room to shake without exposing the backdrop's edges.
func sway():
	tremor = tremor * 0.86 if tremor > 0.04 and mode == "play" else 0.0
	camera.zoom = Vector2.ONE * (1.0 + 0.022*tremor)
	var slack := Vector2(1280,720) * (1.0 - 1.0/camera.zoom.x) * 0.5
	var beat := Engine.get_physics_frames()
	camera.offset = slack + slack * Vector2(sin(beat*2.1),cos(beat*2.7))

func popup(label: String, color: Color):
	popups.append({"text":label,"color":color,"start":ticks,"pos":hero.position-Vector2(0,150+popups.size()*30)})

func award_card(id: String):
	var title: String = progress.CARDS[id][0] + " Card"
	if progress.add_card(id):
		popup(title.to_upper()+"!",Color("ffda65"))
		toast = title + " found. Equip it on the Hero screen."
		toast_ticks = 150
		sound.play("level")
		keep_progress()
	else:
		tally.score += 500
		popup("SPARE CARD  +500",Color("ffda65"))

func earn(kind: String, bonus := 1.0):
	if progress.add_xp(selection,roundi(XP[kind]*bonus)):
		popup("LEVEL %d!" % progress.level(selection),Color("ffda65"))
		toast = "Level up! Spend your point on the Hero screen."
		toast_ticks = 150
		burst(hero.position-Vector2(0,60),24,2.0)
		sound.play("level")

func fell(enemy: Fighter):
	enemies.erase(enemy)
	fallen.append(enemy)
	var away := 1 if enemy.position.x >= hero.position.x else -1
	enemy.enter("hurt",30)
	enemy.velocity = Vector2(away*maxf(260,absf(enemy.velocity.x)),-430)
	earn(enemy.kind,2.5 if enemy.elite else 1.0)
	loot.drop(enemy)
	sound.play("pop")

func begin_sequence(boss: Fighter, lethal: bool):
	cancel_command()
	if lethal:
		surge.stop()
	tremor = 0
	camera.zoom = Vector2.ONE
	camera.offset = Vector2.ZERO
	sequence = boss
	buffer.clear()
	freeze = 0
	boss.velocity = Vector2.ZERO
	if lethal:
		boss.hp = 0
		boss.chilled = 0
		boss.enter("defeated",FINISH)
		if boss.kind == "queen":
			bridge_phase = Bridge.VICTORY
		hazards.clear()
		sound.play("boom")
		for other in enemies:
			if other != boss:
				other.hide()
		sound.play_note(784 if boss.kind == "queen" else 196)
	else:
		hazards.clear()
		boss.enter("transform",FINISH if boss.duel and boss.duel.phase == 1 else REVEAL)
		sound.play_note(330)

func sequence_step():
	var boss := sequence
	boss.age += 1
	if boss.state == "transform":
		if boss.age == 24:
			sound.play_note(660 if boss.kind == "queen" else 440)
		if boss.age >= boss.duration:
			if boss.duel:
				boss.duel.evolve(boss)
			else:
				boss.transformed = true
				boss.enter("hover",60)
			sequence = null
		return
	if boss.age <= 9:
		return
	var focus := smoothstep(9,36,boss.age)*(1.0-smoothstep(70,FINISH,boss.age))
	camera.zoom = Vector2.ONE * (1.0 + 0.28 * focus)
	var view := Vector2(1280,720)
	var inset := view - view/camera.zoom
	var center := boss.position - camera.position - Vector2(0,100)
	camera.offset = (center - view*0.5 + inset*0.5).clamp(Vector2.ZERO,inset)
	camera.force_update_scroll()
	if boss.kind == "queen":
		boss.position.y = move_toward(boss.position.y,FLOOR_Y,7)
		if boss.age in [22,40,58]:
			sound.play_note({22:659,40:523,58:392}[boss.age])
	else:
		boss.position.y = move_toward(boss.position.y,FLOOR_Y,12)
		if boss.age == 54:
			sound.play_note(880)
	if boss.age >= FINISH:
		sequence = null
		clear_encounter()

func step(input: Dictionary):
	if mode not in ["pause","defeat"] and not sequence:
		clock += 1.0 / 60
	if mode != "play":
		menu(input)
		return
	menu_age = 0
	if input.pause_game:
		paused_at = input.now
		open("pause")
		return
	if sequence:
		sequence_step()
		return
	# Bosses spawn first. A threshold crossing stays pending until neutral.
	var boss: Fighter
	if not enemies.is_empty() and enemies[0].kind in ["queen","fox"]:
		boss = enemies[0]
		if boss.hp <= 0:
			begin_sequence(boss,true)
			return
		if not freeze and boss.ready_to_transform():
			begin_sequence(boss,false)
			return
	if surge.hold():
		return
	elapsed += 1
	tally.tick()
	spin_left = maxi(0,spin_left-1)
	var spell := ""
	if mage and not surge.active and (command or input.cast):
		spell = handle_command(input)
	for action in ["jump","dodge","light","heavy","ring"]:
		if input[action]:
			buffer[action] = ticks + 8
	if input.heavy:
		heavy_up = input.up
	if input.get("burst",false):
		if surge.meter >= surge.FULL and not surge.active:
			surge.begin()
			return
		elif not surge.active:
			toast = "Land hits to fill the burst gauge."
			toast_ticks = 50
	if freeze > 0:
		freeze -= 1
		return
	ticks += 1
	if hits and ticks >= hit_until:
		reset_hits()
	sp = minf(100.0, sp + 0.2 * progress.focus_scale(selection))
	impacts = impacts.filter(func(effect): return ticks - effect.start < 38)
	popups = popups.filter(func(entry): return ticks - entry.start < 70)
	toast_ticks = maxi(0, toast_ticks - 1)
	cast_note_ticks = maxi(0,cast_note_ticks-1)
	for particle in sparks:
		particle.pos += particle.vel
		particle.life -= 1
	sparks = sparks.filter(func(s): return s.life > 0)
	if surge.active:
		surge.step()
		buffer.clear()
	elif spell != "":
		hero.advance()
		cast(spell)
	else:
		player_step(input)
	for enemy in enemies.duplicate():
		if boss and boss.hp <= 0:
			break
		if enemy == boss and boss.ready_to_transform():
			continue
		if enemy.hp > 0:
			enemy_step(enemy)
	if boss and boss.hp <= 0:
		begin_sequence(boss,true)
		return
	hazard_step()
	for enemy in enemies.duplicate():
		if enemy.hp <= 0:
			fell(enemy)
	loot.step()
	if hero.hp <= 0:
		open("defeat")
		keep_progress()
	elif stage == 0:
		gate_step()
	elif stage == 1:
		bridge_step()
	else:
		shrine_step()

func items() -> Array:
	match mode:
		"title": return ["start","hero","difficulty","options","quit"]
		"hero": return progress.STATS + ["card","card"]
		"options": return ["music","effects","shake"]
		"pause":
			var unsaved := save_warning != "" and not session_only
			return ["resume","moves","options"] + (["save"] if unsaved else []) + ["title"]
		"recovery": return ["guest","reload"]
		"reward": return ["next","title"]
		"results": return ["again","title"]
		"defeat": return ["retry","title"]
	return []

func open(next: String, at := 0):
	mode = next
	cursor = at

func fronting() -> bool:
	return mode in ["title","hero","options","controls","recovery"] and options_from != "pause"

func menu(input):
	var vertical := int(input.down) - int(input.up)
	var row := vertical if vertical != last_vertical else 0
	last_vertical = vertical
	# Attack keys double as menu keys, so ignore mashing carried over from a fight.
	menu_age += 1
	if mode in ["reward","results","defeat"] and menu_age < MENU_LOCK:
		return
	paused_now = input.now
	var side := int(input.right) - int(input.left)
	var list := items()
	if row and not list.is_empty():
		cursor = wrapi(cursor+row,0,list.size())
		sound.play("menu")
		return
	match mode:
		"title":
			if input.back:
				cursor = list.size()-1
				sound.play("menu")
			elif side and list[cursor] == "difficulty":
				change_difficulty(clampi(progress.difficulty+side,0,2))
			elif side:
				change_hero(side)
			elif input.confirm:
				choose(list[cursor])
		"hero":
			if input.confirm or input.back:
				keep_progress()
				open("title",1)
				spawn(0)
				sound.play("menu")
			elif input.cast:
				change_hero(1)
			elif side:
				var changed: bool = progress.change_stat(selection,progress.STATS[cursor],side) if cursor < 3 else progress.equip(selection,cursor-3,side)
				sound.play("coin" if changed else "deny")
		"options":
			if input.confirm or input.back:
				open(options_from,2 if options_from == "pause" else 3)
				options_from = "title"
				if not session_only and not progress.save_settings():
					save_warning = "Options could not be saved."
				sound.play("menu")
			elif side:
				match cursor:
					0: progress.music = clampi(progress.music+side,0,10)
					1: progress.effects = clampi(progress.effects+side,0,10)
					2: progress.shake = not progress.shake
				sound.play("coin")
		"controls":
			if options_from == "pause":
				if input.confirm or input.back:
					options_from = "title"
					open("pause",1)
					sound.play("menu")
			elif input.confirm:
				mode = "play"
				spawn(0)
			elif input.back:
				open("title")
				spawn(0)
		_:
			if input.back:
				if mode == "pause":
					choose("resume")
				else:
					cursor = list.size()-1
			elif input.confirm:
				choose(list[cursor])

func change_hero(side: int):
	selection = wrapi(selection+side,0,Hero.size()) as Hero
	spawn(0)
	sound.play("menu")

func change_difficulty(next: int):
	progress.difficulty = next
	if not session_only:
		progress.save_settings()
	sound.play("menu")

func choose(id: String):
	sound.play("menu")
	match id:
		"start":
			progress.notice = ""
			surge.meter = 0
			open("controls")
		"hero":
			progress.notice = ""
			open("hero")
		"difficulty": change_difficulty(wrapi(progress.difficulty+1,0,3))
		"options","moves":
			options_from = mode
			open("options" if id == "options" else "controls")
		"quit": get_tree().quit()
		"resume":
			if command:
				command.resume(paused_now-paused_at)
			mode = "play"
		"save":
			save_profile()
			keep_progress()
			cursor = 0
		"title":
			open("title")
			keep_progress()
			spawn(0)
		"guest":
			session_only = true
			save_warning = "Guest run. Your original save is untouched."
			open("title")
		"reload":
			cursor = 0
			load_profile()
		"next","again","retry": travel(id)

func travel(id: String):
	var next: int = {"next":stage+1,"again":0,"retry":stage}[id]
	var checkpoint := Gate.APPROACH
	var bridge_start := Bridge.ENTRANCE
	var shrine_start := Shrine.FIRST
	if id == "retry":
		match stage:
			0: checkpoint = Gate.FIRST if gate == Gate.FIRST else Gate.AMBUSH
			1:
				if bridge_phase in [Bridge.AMBUSH,Bridge.BACKUP]:
					bridge_start = Bridge.AMBUSH
				elif bridge_phase == Bridge.QUEEN:
					bridge_start = Bridge.QUEEN
			2: shrine_start = {Shrine.FIRST:Shrine.FIRST,Shrine.REST:Shrine.SECOND,Shrine.SECOND:Shrine.SECOND}.get(shrine,Shrine.BOSS)
	mode = "play"
	spawn(next,checkpoint,bridge_start,shrine_start,id == "retry")

func clear_encounter():
	cancel_command()
	reset_hits()
	surge.stop()
	hazards.clear()
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	loot.gather()
	if stage > 0:
		earn(["","queen","fox"][stage])
	new_card = ""
	if BOSS_CARDS[stage] != "" and progress.add_card(BOSS_CARDS[stage]):
		new_card = BOSS_CARDS[stage]
	result = tally.finish(stage,progress.SCORE_SCALE[progress.difficulty])
	records = progress.record(progress.best_key(stage,selection),result)
	keep_progress()
	sound.play("clear")
	if stage == 2:
		open("results")
		return
	learned = not skills.has(SKILLS[stage])
	if learned:
		skills.append(SKILLS[stage])
		save_profile()
	open("reward")

func take(action: String) -> bool:
	if buffer.get(action,-1) < ticks:
		return false
	buffer.erase(action)
	return true

func attack(id: String):
	move = id
	tally.use(id)
	var strike: Strike = moves[id]
	hero.enter(strike.pose, strike.duration)
	hero.velocity.x *= 0.4
	if id == "cleave":
		hero.velocity.x = 120 * hero.facing
	if id == "spin":
		spin_left = SPIN_TICKS
	if id in ["cut","return_cut","cleave"]:
		chain = (chain + 1) % 3
		chain_timer = strike.duration + 12
	else:
		chain_timer = 0

func cancel_command():
	controls.edges.clear()
	if command:
		command = null
		hero.enter("idle")
		buffer.clear()

func handle_command(input: Dictionary) -> String:
	var events: Array = input.edges
	if not command:
		if hero.state != "idle" or hero.position.y != FLOOR_Y or hero.velocity.y != 0 or freeze:
			return ""
		var start := events.find_custom(func(event): return event.action=="cast")
		if start < 0:
			return ""
		command = Command.new(events[start].time,hero.facing)
		events = events.slice(start+1)
		hero.enter("casting")
		cast_note_ticks = 0
		hero.velocity.x = 0
		buffer.clear()
		sound.play_note(494)
	for action in ["jump","light","heavy","ring"]:
		input[action] = false
	input.x = 0.0
	var result := command.update(events,input.now)
	if result == "cancel":
		cast_note = command.failure
		cast_note_ticks = 50
	if input.dodge:
		result = "cancel"
		cast_note_ticks = 0
	if result != "":
		cancel_command()
	return "" if result == "cancel" else result

func player_step(input):
	hero.advance()
	if command:
		return
	if hero.age >= hero.duration:
		hero.enter("idle")
		move = ""
	chain_timer -= 1
	if chain_timer <= 0:
		chain = 0
	if hero.state == "hurt":
		hero.velocity.x *= 0.86
		return
	if hero.state == "dodge":
		return
	var grounded := hero.position.y == FLOOR_Y
	if move in ["cut","return_cut"] and not hero.victims.is_empty():
		var current: Strike = moves[move]
		if hero.age >= current.startup + current.active and take("heavy"):
			attack("rising_cut" if heavy_up and skills.has("echo_ring") else "heavy_cut")
	if move == "rising_cut" and not hero.victims.is_empty() and take("jump"):
		hero.enter("idle")
		move = ""
		hero.velocity.y = -775
		grounded = false
	if hero.state == "idle":
		hero.velocity.x = input.x * 375
		if absf(input.x) > 0.1:
			hero.facing = int(signf(input.x))
		if grounded and take("jump"):
			if sword:
				chain_timer = 0
			hero.velocity.y = -775
			grounded = false
		if hero.cooldown == 0 and take("dodge"):
			if sword:
				chain_timer = 0
			hero.enter("dodge", 13)
			hero.invulnerable = 15
			hero.cooldown = 27 if progress.wears(selection,"moth") else 38
			sound.play("dodge")
			hero.velocity.x = 790 * hero.facing
		elif sword:
			if take("light"):
				attack(["cut","return_cut","cleave"][chain] if grounded else "air_cut")
			elif take("heavy"):
				attack("rising_cut" if grounded and heavy_up and skills.has("echo_ring") else "heavy_cut")
			elif take("ring"):
				if not grounded and not skills.has("downbeat"):
					toast = "Clear Windmill Bridge to unlock aerial spin."
					toast_ticks = 60
				elif spin_left == 0:
					attack("spin")
		elif take("light"):
			attack("staff_jab")
		elif take("heavy"):
			attack("staff_swing")
	if move.is_empty():
		return
	var strike: Strike = moves[move]
	if move in SPELL_COST:
		if hero.age == strike.startup:
			release_spell(strike)
		return
	if hero.age == strike.startup:
		sound.play("heavy_swing" if strike.damage >= 20 else "swing")
	if hero.age < strike.startup or hero.age >= strike.startup + strike.active:
		return
	for enemy in enemies:
		if hero.victims.has(enemy) or enemy.hp <= 0 or not within_height(enemy):
			continue
		if hero.reaches(enemy, strike.reach, 150, move == "spin"):
			hero.victims[enemy] = true
			var direction := hero.facing
			if move == "spin":
				direction = 1 if enemy.position.x >= hero.position.x else -1
			hit(enemy, strike.damage, direction * strike.push, strike.lift)

func cast(id: String):
	if sp < SPELL_COST[id]:
		toast = "Low SP! Hit with Ember to recharge."
		toast_ticks = 65
		return
	attack(id)
	sound.play_note(659)

func within_height(enemy: Fighter) -> bool:
	if enemy.kind == "queen":
		return enemy.hp > 0 and enemy.state == "dive" and hero.position.y-150 < enemy.position.y and hero.position.y > enemy.bounds(enemy.hurtbox).position.y
	if enemy.duel:
		return enemy.hp > 0 and not enemy.duel.hidden(enemy)
	if not enemy.diving_moth:
		return true
	return enemy.state == "landed" or (hero.position.y < FLOOR_Y and hero.position.y-150 < enemy.position.y)

# Returns the closest reachable enemy in front, and whether one was too high to hit.
func aim(reach: float) -> Array:
	var target: Fighter
	var too_high := false
	for enemy in enemies:
		var dx := (enemy.position.x - hero.position.x) * hero.facing
		if enemy.hp > 0 and dx >= -35 and absf(dx) <= reach:
			if not within_height(enemy):
				too_high = true
				continue
			target = enemy
			reach = absf(dx)
	return [target,too_high]

func suggestion() -> String:
	var target: Fighter = aim(moves.lightning.reach)[0]
	if not target or sp < SPELL_COST.lightning:
		return "ember"
	if target.chilled > 0:
		return "lightning"
	if sp < SPELL_COST.frost:
		return "ember"
	return "frost" if absf(target.position.x-hero.position.x) <= moves.frost.reach else "lightning"

func release_spell(strike: Strike):
	var found := aim(strike.reach)
	var target: Fighter = found[0]
	if not target and found[1]:
		toast = "Cast as the Queen dives." if bridge_phase == Bridge.QUEEN else "Jump and strike or wait for the landing."
		toast_ticks = 65
		return
	sp -= SPELL_COST[move]
	sound.play_note({"ember":784,"lightning":1175,"frost":988}[move])
	if not target:
		var end := hero.position + Vector2(strike.reach * hero.facing,-65)
		end.x = clampf(end.x,hero.lane.x+20,hero.lane.y-20)
		record_impact(end,0,move)
		return
	var center := target.position.x
	var power := strike.damage
	if move == "ember":
		sp = minf(100,sp + 12)
	elif move == "lightning" and target.chilled > 0:
		target.chilled = 0
		power += 20
		toast = "Shatter!   +20 damage"
		toast_ticks = 50
	hit(target,power,strike.push * hero.facing,strike.lift)
	if move == "frost":
		target.chilled = 100 if skills.has("downbeat") else 70
	for enemy in enemies:
		if enemy == target or enemy.hp <= 0 or not within_height(enemy):
			continue
		var distance := absf(center - enemy.position.x)
		if move == "frost" and distance <= 180:
			hit(enemy,strike.damage,0,0)
			enemy.chilled = target.chilled
		elif move == "lightning" and skills.has("echo_ring") and distance <= 300:
			hit(enemy,18,0,100)
			break

func record_impact(pos: Vector2, damage: int, effect: String):
	var label := pos.y
	for previous in impacts:
		if absf(previous.pos.x-pos.x) < 75:
			var above: float = previous.label - (ticks-previous.start)*1.7
			if absf(above-label) < 38:
				label = above-38
	impacts.append({"pos":pos,"label":label,"damage":damage,"effect":effect,"start":ticks,
		"origin":hero.position+Vector2(hero.facing*70,-95)})

func reset_hits():
	hits = 0
	hit_damage = 0
	hit_until = 0

func hit(enemy: Fighter, damage: int, push: int, lift: int, weight := -1):
	if enemy.kind in ["queen","fox"] and not within_height(enemy):
		return
	if weight < 0:
		weight = 2 if move in FINISHERS or damage >= 32 else 1 if damage >= 20 else 0
	damage = roundi(damage * progress.attack_scale(selection,hero.position.y < FLOOR_Y))
	if damage > 0 and enemy.hp > 0:
		hits += 1
		hit_damage += damage
		hit_until = ticks + 60
		tally.land(damage,hits)
		surge.gain(damage*0.35)
		if hits % 10 == 0 and progress.wears(selection,"queen"):
			hero.hp = mini(hero.maximum,hero.hp+2)
	enemy.hp -= damage
	record_impact(enemy.position - Vector2(0,90 if enemy.kind == "fox" else 42),damage,move if mage else "strike")
	burst(enemy.position - Vector2(0,65),10+weight*5,1.0+weight*0.3)
	freeze = maxi(freeze,3 + weight*2)
	sound.play(["hit","thud","slam","slam"][weight])
	if progress.shake:
		enemy.flash = 4
	if weight:
		jolt(0.28*weight)
	if enemy.diving_moth:
		return
	if enemy.duel:
		if enemy.hp <= 0:
			hazards.clear()
		return
	if enemy.elite and enemy.hp > 0 and weight < 2 and enemy.state in ["windup","attack"]:
		return
	enemy.enter("hurt", 18)
	enemy.velocity = Vector2(push, -lift * (1.12 if enemy.kind == "moth" else 1.0))

func burst(pos: Vector2, count := 10, speed := 1.0, color := Color("ffda65")):
	for i in count:
		sparks.append({"pos":pos,"vel":Vector2.from_angle(i * TAU / count) * (4 + i % 4) * speed,"life":14,"color":color})

func hurt(damage: int, origin: float):
	if hero.invulnerable or hero.guarded or hero.hp <= 0:
		return
	cancel_command()
	damage = maxi(1,roundi(damage * progress.ENEMY_DAMAGE[progress.difficulty] * (0.88 if progress.wears(selection,"beetle") else 1.0)))
	tally.struck()
	surge.gain(damage*0.9)
	jolt(0.5)
	hero.hp = maxi(0, hero.hp - damage)
	reset_hits()
	record_impact(hero.position - Vector2(0,80),damage,"hurt")
	hero.invulnerable = 54
	hero.enter("hurt", 16)
	if sword:
		chain_timer = 0
	move = ""
	buffer.clear()
	hero.velocity = Vector2(350 if origin < hero.position.x else -350, -205)
	burst(hero.position - Vector2(0,50))
	sound.play("hurt")

func mark_dive(enemy: Fighter):
	enemy.lanced = false
	enemy.dive_origin = enemy.position
	enemy.destination = Vector2(clampf(hero.position.x,enemy.lane.x+105,enemy.lane.y-105),FLOOR_Y)
	enemy.facing = 1 if enemy.destination.x > enemy.position.x else -1
	enemy.enter("mark",44)
	sound.play_note(880 if enemy.crosswind else (392 if enemy.second_dive else 494))

# Her beam starts at the glow on her chest while she leans into the shot.
const LANCE_CHEST := 50.0

func lance_from(enemy: Fighter) -> Vector2:
	return enemy.position-Vector2(0,LANCE_CHEST)

# Horizontal distance from her chest to where the beam meets the floor.
func lance_reach(enemy: Fighter) -> float:
	return (FLOOR_Y-enemy.hover_y+LANCE_CHEST)/tan(deg_to_rad(enemy.angle))

func lance_spot(enemy: Fighter) -> float:
	return clampf(hero.position.x-enemy.facing*lance_reach(enemy),enemy.lane.x+70,enemy.lane.y-70)

# Alternates 45 and 30 degrees. The shallow beam needs room, so it can fall back to 45.
func plan_lance(enemy: Fighter):
	enemy.lance_wide = not enemy.lance_wide
	enemy.dive_origin = enemy.position
	enemy.enter("glide",40)
	sound.play_note(587)
	var near := 1 if enemy.position.x <= hero.position.x else -1
	for degrees in ([45.0] if enemy.lance_wide else [30.0,45.0]):
		enemy.angle = degrees
		for side in [near,-near]:
			enemy.facing = side
			if absf(lance_spot(enemy)+side*lance_reach(enemy)-hero.position.x) < 1:
				return

func lance_touches(enemy: Fighter) -> bool:
	var body := hero.bounds(hero.hurtbox).grow(12)
	var end := Vector2(enemy.position.x+enemy.facing*lance_reach(enemy),FLOOR_Y)
	for i in 41:
		if body.has_point(lance_from(enemy).lerp(end,i/40.0)):
			return true
	return false

# A slow orb that leaves the moth's body toward where the hero stands now.
func shoot(moth: Fighter):
	var from := moth.position+Vector2(34*moth.facing,-34)
	var path := (hero.position-Vector2(0,46)-from).normalized()*4.0
	hazards.append({"type":"orb","x":from.x,"y":from.y,"vx":path.x,"vy":path.y,"delay":0,"damage":6,"owner":moth})
	sound.play_note(698)

func flight_step(enemy: Fighter):
	enemy.age += 1
	var progress := float(enemy.age)/enemy.duration
	match enemy.state:
		"hover":
			var distance := hero.position.x-enemy.position.x
			if absf(distance)>95:
				enemy.position.x += signf(distance)*3
			enemy.position.y = enemy.hover_y + 9*sin(enemy.age*0.09)
			if enemy.age >= enemy.duration:
				enemy.crosswind = enemy.transformed and enemy.pattern == 1
				enemy.double_dive = enemy.transformed and enemy.pattern == 0
				var lance := enemy.transformed and enemy.pattern == 2
				enemy.second_dive = false
				if enemy.transformed:
					enemy.pattern = (enemy.pattern+1)%3
				if lance:
					plan_lance(enemy)
					return
				if enemy.crosswind:
					var side := 1 if distance > 0 else -1
					var flank := hero.position.x + side*260
					if flank < enemy.lane.x+110 or flank > enemy.lane.y-110:
						flank = hero.position.x - side*260
					enemy.dive_origin = enemy.position
					enemy.destination = Vector2(flank,enemy.hover_y)
					enemy.enter("crosswind",40)
					sound.play_note(587)
					return
				mark_dive(enemy)
		"glide":
			enemy.position = enemy.dive_origin.lerp(Vector2(lance_spot(enemy),enemy.hover_y),smoothstep(0,1,progress))
			if enemy.age >= enemy.duration:
				enemy.enter("aim",45)
				sound.play_note(659 if enemy.angle == 45 else 740)
		"aim":
			if enemy.age >= enemy.duration:
				enemy.enter("lance",15)
				sound.play("star")
				jolt(0.6)
		"lance":
			if enemy.victims.is_empty() and lance_touches(enemy):
				enemy.victims[hero] = true
				hurt(18,enemy.position.x)
			if enemy.age >= enemy.duration:
				mark_dive(enemy)
				enemy.lanced = true
		"crosswind":
			enemy.position = enemy.dive_origin.lerp(enemy.destination,smoothstep(0,1,progress))
			if enemy.age >= enemy.duration:
				mark_dive(enemy)
		"mark":
			if enemy.age >= enemy.duration:
				enemy.enter("dive",Fighter.QUEEN_DIVE_TICKS if enemy.kind=="queen" else 22)
		"dive":
			enemy.position = enemy.dive_origin.lerp(enemy.destination,progress)
			if enemy.victims.is_empty() and enemy.bounds(enemy.hurtbox).intersects(hero.bounds(hero.hurtbox)):
				enemy.victims[hero] = true
				hurt(15 if enemy.kind=="queen" else 9,enemy.position.x)
			if enemy.age >= enemy.duration:
				burst(enemy.position)
				if enemy.double_dive and not enemy.second_dive:
					enemy.second_dive = true
					enemy.enter("rebound",26)
				elif enemy.kind == "queen":
					enemy.enter("touchdown",8)
				else:
					enemy.enter("landed",105)
		"rebound","rise":
			enemy.position.y = lerpf(FLOOR_Y,enemy.hover_y,progress)
			if enemy.age >= enemy.duration:
				if enemy.state == "rebound":
					mark_dive(enemy)
				else:
					enemy.enter("hover",100)
		"touchdown","landed":
			if enemy.age >= enemy.duration:
				enemy.enter("rise",20 if enemy.kind=="queen" else 30)

func enemy_step(enemy: Fighter):
	if enemy.chilled > 0:
		enemy.chilled -= 1
		if not enemy.duel and not enemy.diving_moth:
			return
	if enemy.diving_moth:
		flight_step(enemy)
		return
	if enemy.duel:
		enemy.duel.step(enemy)
		return
	enemy.advance()
	if enemy.state == "hurt":
		enemy.velocity.x *= 0.91
		if enemy.age >= enemy.duration:
			enemy.enter("idle")
		return
	var dx := hero.position.x - enemy.position.x
	var flying := enemy.kind == "moth"
	if flying:
		enemy.position.y = move_toward(enemy.position.y, FLOOR_Y - 92 + sin(clock * 4) * 12, 5)
		enemy.velocity.y = 0
	match enemy.state:
		"idle":
			enemy.facing = 1 if dx > 0 else -1
			enemy.velocity.x = enemy.facing * 112 if absf(dx) > (280 if flying else 90) else 0
			if flying and hazards.any(func(h): return is_same(h.get("owner"),enemy)):
				return
			if not enemy.cooldown and absf(dx) < (480 if flying else 320):
				if stage >= 1 and enemies.any(func(e): return e.state in ["mark","dive"]):
					return
				if stage == 0 and enemies.filter(func(e): return e.state == "windup").size() >= 2:
					return
				enemy.velocity.x = 0
				enemy.enter("windup", 42)
		"windup":
			if enemy.age >= enemy.duration:
				enemy.enter("attack", 26)
				if flying:
					shoot(enemy)
				else:
					enemy.velocity.x = 740 * enemy.facing
		"attack":
			if not flying and enemy.reaches(hero, 94, 55, true):
				hurt(12, enemy.position.x)
			if enemy.age >= enemy.duration:
				enemy.velocity.x = 0
				enemy.enter("idle")
				enemy.cooldown = 75

func hazard_step():
	for h in hazards.duplicate():
		if h.delay > 0:
			h.delay -= 1
			if h.type == "flame":
				h.orbit += 0.09
				h.x = h.owner.position.x+cos(h.orbit)*96
				h.y = h.owner.position.y-92+sin(h.orbit)*46
				if h.delay == 0:
					var path := (hero.position-Vector2(0,48)-Vector2(h.x,h.y)).normalized()*7.0
					h.vx = path.x
					h.vy = path.y
					sound.play_note(622)
			elif h.delay == 0:
				sound.play("star")
			continue
		h.x += h.vx
		h.y += h.vy
		var body := hero.bounds(hero.hurtbox)
		if h.type == "beam":
			h.life -= 1
			if body.end.x > h.x-58 and body.position.x < h.x+58:
				hurt(h.damage,h.x)
			if h.life <= 0:
				hazards.erase(h)
		elif body.grow(13).has_point(Vector2(h.x,h.y)):
			hurt(h.damage,h.x)
			hazards.erase(h)
		elif h.y > FLOOR_Y or h.x < hero.lane.x or h.x > hero.lane.y:
			hazards.erase(h)
