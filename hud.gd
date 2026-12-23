extends "res://ui/combat.gd"
# Draws the fight, then whichever menu is open. Rows come from main.gd's items().

# Texture, columns and rows. The first frame is shown on the card.
const CARD_ART := {
	"beetle":[preload("res://characters/beetle.png"),3,3], "moth":[preload("res://characters/moth.png"),3,3],
	"diver":[preload("res://characters/hawk.png"),3,3], "queen":[preload("res://characters/queen.png"),3,3],
	"fox":[preload("res://characters/fox3.webp"),12,12],
}
const TAGLINES := ["Quick slashes and wide spins","Lightning, frost and fire"]
const LABELS := {
	"start":"START", "hero":"HERO & CARDS", "difficulty":"DIFFICULTY", "options":"OPTIONS", "quit":"QUIT",
	"resume":"RESUME", "moves":"MOVES", "save":"RETRY SAVE", "title":"TITLE SCREEN",
	"guest":"PLAY AS GUEST", "reload":"READ SAVE AGAIN", "again":"PLAY AGAIN", "retry":"TRY AGAIN", "next":"NEXT AREA",
	"vigor":"VIGOR", "power":"POWER", "focus":"FOCUS", "music":"MUSIC", "effects":"EFFECTS", "shake":"SCREEN SHAKE",
}
const SKILL_NAMES := [["Rising Cut","Aerial Spin"],["Chain Lightning","Deep Frost"]]
func _draw():
	if game.mode in ["play","pause","defeat"]:
		battle()
	match game.mode:
		"play": return
		"title": title_menu()
		"hero": hero_menu()
		"options": options_menu()
		"controls": moves_menu()
		"pause": pause_menu()
		"recovery": recovery_menu()
		"defeat": defeat_menu()
		"reward","results": clear_menu()
	if game.save_warning:
		text(game.save_warning,60,650,17,GOLD)

# Dark left column shared by most menus, with a stripe in the hero's color.
func column(veil := 0.55):
	draw_rect(Rect2(0,0,1280,720),Color(INK,veil))
	shape(PackedVector2Array([Vector2(0,0),Vector2(646,0),Vector2(526,720),Vector2(0,720)]),accent())
	shape(PackedVector2Array([Vector2(0,0),Vector2(632,0),Vector2(512,720),Vector2(0,720)]),INK)

func heading(value: String, y := 150.0):
	var size := 72
	while measure(value,size,DISPLAY) > 510:
		size -= 2
	bold(value,56,y,size,GOLD)

func prompts(tokens: Array, x := 60.0):
	inline(tokens,x,684,17,MUTE)

func rows(y: float, step := 54.0, values := {}):
	var list: Array = game.items()
	for i in list.size():
		var id: String = list[i]
		var at := y+step*i
		var chosen: bool = i == game.cursor
		if chosen:
			slab(Rect2(40,at-30,480,42),accent(),14)
		bold(LABELS[id],76 if chosen else 64,at,29,PAPER if chosen else MUTE)
		if values.has(id):
			text(values[id],486,at-1,20,GOLD,2)

func best(stage: int) -> Dictionary:
	return game.progress.bests.get(game.progress.best_key(stage,game.selection),{})

func rank_letter(entry: Dictionary) -> String:
	return game.tally.RANKS[clampi(entry.rank,0,4)] if entry.has("rank") else "-"

func title_menu():
	var id: int = game.selection
	draw_rect(Rect2(0,0,1280,720),Color(INK,0.18))
	shape(PackedVector2Array([Vector2(850,0),Vector2(1280,0),Vector2(1280,720),Vector2(730,720)]),Color(accent(),0.86))
	shape(PackedVector2Array([Vector2(816,0),Vector2(834,0),Vector2(714,720),Vector2(696,720)]),Color(PAPER,0.9))
	shape(PackedVector2Array([Vector2(0,0),Vector2(646,0),Vector2(526,720),Vector2(0,720)]),accent())
	shape(PackedVector2Array([Vector2(0,0),Vector2(632,0),Vector2(512,720),Vector2(0,720)]),INK)
	draw_texture_rect(preload("res://ui/logo.png"),Rect2(22,10,560,262),false)
	var name: String = HERO_NAMES[id].to_upper()
	bold(name,1246,104,[118,96][id],Color(PAPER,0.96),2)
	figure(id,[1000,1010][id],622,[1.95,1.88][id])
	slab(Rect2(742,636,500,64),INK,16)
	chevron(Vector2(1170,680),-1,20,GOLD)
	chevron(Vector2(1210,680),1,20,GOLD)
	bold(HERO_ROLES[id].to_upper(),776,664,24,GOLD)
	text(TAGLINES[id],770,689,18,PAPER)
	bold("LV %d" % game.progress.level(id),1234,662,22,PAPER,2)
	var mood: String = game.progress.DIFFICULTIES[game.progress.difficulty]
	var spare: int = game.progress.points_left(id)
	var values := {"difficulty":"<   %s   >" % mood if game.cursor == 2 else mood}
	if spare:
		values.hero = "%d point%s to spend" % [spare,"" if spare == 1 else "s"]
	rows(316,54,values)
	text("Best rank",64,606,18,MUTE)
	for i in 3:
		var letter := rank_letter(best(i))
		text(["Gate","Bridge","Shrine"][i],172+112*i,606,18,PAPER)
		bold(letter,250+112*i,608,24,RANK_TINT[letter],1)
	if game.progress.notice:
		text(game.progress.notice,60,650,15,GOLD)
	prompts(["up","down","Select","left","right","Hero","accept","OK"])

func hero_menu():
	var progress = game.progress
	var id: int = game.selection
	var sheet: Dictionary = progress.heroes[progress.HEROES[id]]
	var standing: Array = progress.standing(id)
	draw_rect(Rect2(0,0,1280,720),Color(accent(),0.9))
	shape(PackedVector2Array([Vector2(534,0),Vector2(1280,0),Vector2(1280,720),Vector2(414,720)]),PAPER)
	shape(PackedVector2Array([Vector2(548,0),Vector2(1280,0),Vector2(1280,720),Vector2(428,720)]),INK)
	bold(HERO_NAMES[id].to_upper(),36,98,92,PAPER)
	text(HERO_ROLES[id],42,130,24,PAPER)
	figure(id,236,640,1.75)
	inline(["cast","Next hero"],38,684,18,PAPER)
	bold("LEVEL %d" % standing[0],580,70,36,GOLD)
	if standing[0] < progress.MAX_LEVEL:
		gauge(770,50,310,16,standing[1]/float(standing[2]),MINT)
		text("%d / %d XP" % [standing[1],standing[2]],1240,66,18,PAPER,2)
	else:
		text("Highest level reached",770,68,19,MINT)
	var spare: int = progress.points_left(id)
	text("%d stat point%s to spend" % [spare,"" if spare == 1 else "s"],580,108,19,MINT if spare else MUTE)
	var details := ["+6 health each","+3% damage each","+8% burst gain each" if game.sword else "+8% burst and SP gain each"]
	for i in 3:
		var y := 158.0+50*i
		var chosen: bool = i == game.cursor
		if chosen:
			slab(Rect2(546,y-30,700,43),accent(),14)
		bold(LABELS[progress.STATS[i]],580,y,26,PAPER if chosen else MUTE)
		text(details[i],716,y-1,18,PAPER if chosen else MUTE)
		for n in progress.STAT_CAP:
			var filled: bool = n < sheet[progress.STATS[i]]
			shape(slanted(Rect2(1006+42*n,y-20,30,22),8),GOLD if filled else TRACK)
	text("Cards found: %d of %d" % [progress.cards.size(),progress.CARDS.size()],580,330,19,MUTE)
	for slot in 2:
		card_slot(slot,sheet.cards[slot],350.0+146*slot)
	inline(["up","down","Select","left","right","Change","accept","Done"],480,684,17,MUTE)

func card_slot(slot: int, worn: String, y: float):
	var chosen: bool = game.cursor == 3+slot
	slab(Rect2(520,y,720,130),accent() if chosen else Color("2a2446"),20)
	var frame := Rect2(560,y+9,82,112)
	panel(frame,GOLD if worn else TRACK,7)
	panel(frame.grow(-4),Color("8fd3e8") if worn else INK,5)
	var ink := PAPER if chosen else MUTE
	if worn:
		var art: Array = CARD_ART[worn]
		var cell: Vector2 = art[0].get_size()/Vector2(art[1],art[2])
		var tall := 78*cell.y/cell.x
		draw_texture_rect_region(art[0],Rect2(562,y+65-tall*0.5,78,tall),Rect2(Vector2.ZERO,cell))
		bold(game.progress.CARDS[worn][0].to_upper(),674,y+58,28,PAPER)
		text(game.progress.CARDS[worn][1],670,y+90,19,PAPER if chosen else MUTE)
	else:
		bold("EMPTY SLOT",674,y+58,28,ink)
		text("Pick a card with left and right" if game.progress.cards.size() > slot else "Defeat enemies to find cards",670,y+90,19,ink)
	if chosen:
		chevron(Vector2(1164,y+66),-1,26,PAPER)
		chevron(Vector2(1206,y+66),1,26,PAPER)

func options_menu():
	column()
	heading("OPTIONS")
	rows(270,76)
	for i in 3:
		var y := 270.0+76*i
		if i < 2:
			var level: int = [game.progress.music,game.progress.effects][i]
			gauge(270,y-19,176,16,level/10.0,GOLD)
			bold(str(level) if level else "OFF",504,y-3,20,PAPER,2)
		else:
			bold("ON" if game.progress.shake else "OFF",504,y-1,22,GOLD,2)
	text("Shake also controls the white hit flash.",64,474,18,MUTE)
	prompts(["up","down","Select","left","right","Change","back","Back"])

func moves_menu():
	draw_rect(Rect2(0,0,1280,720),Color(INK,0.94))
	shape(PackedVector2Array([Vector2(0,0),Vector2(700,0),Vector2(676,104),Vector2(0,104)]),accent())
	portrait(game.selection,Rect2(40,10,82,86),14)
	bold(HERO_NAMES[game.selection].to_upper()+"'S MOVES",158,74,50,PAPER)
	var list := [
		[["left","right"],"Move",""],
		[["jump"],"Jump","Attack in the air to reach flying enemies."],
		[["dodge"],"Dodge","Slip through an attack without being hurt."],
	]
	if game.mage:
		list += [
			[["light"],"Staff jab","Quick and close."],
			[["heavy"],"Staff swing","Slow, but hits hard."],
			[["burst"],"Burst","When the gauge is full. Nothing can hurt you."],
		]
	else:
		list += [
			[["light","light","light"],"Slash combo","The third slash hits hardest."],
			[["heavy"],"Heavy cut","Press it after a slash lands to attack sooner."],
			[["special"],"Spin","Hits both sides. Ready again after 3 seconds."],
			[["burst"],"Burst","When the gauge is full. Nothing can hurt you."],
			[["up","heavy"],"Rising Cut","Launches enemies. Jump to follow them.","echo_ring",0],
			[["jump","special"],"Aerial Spin","Spin in midair.","downbeat",1],
		]
	for i in list.size():
		var entry: Array = list[i]
		var y := 146.0+52*i
		if i%2 == 0:
			slab(Rect2(36,y-22,1200,44),Color("252040"),12)
		var locked: bool = entry.size() > 3 and not game.skills.has(entry[3])
		inline(entry[0],64,y,20)
		bold(entry[1].to_upper(),312,y+9,24,MUTE if locked else GOLD)
		text("Locked. Clear %s to learn it." % game.STAGES[entry[4]] if locked else entry[2],560,y+7,19,MUTE if locked else PAPER)
	if game.mage:
		inline(["cast","Then enter a spell. You have 1.5 seconds, and 0.25 between keys."],64,494,20)
		for i in 3:
			var id: String = ["ember","lightning","frost"][i]
			spell_card(id,Rect2(40+404*i,524,386,46))
			text(["Fire bolt. Restores SP when it hits.","Long range. +20 damage to frozen foes.","Freezes the target and foes near it."][i],62+404*i,598,18,PAPER)
		text("Forward is the way Sumire faces. Facing left, use the mirrored arrows.",64,636,18,MUTE)
	var paused: bool = game.options_from == "pause"
	inline(["accept","Back"] if paused else ["accept","Start","back","Title"],1236,684,19,PAPER,2)

func pause_menu():
	column()
	heading("PAUSED")
	text(game.STAGES[game.stage],62,190,22,MUTE)
	rows(290,58)
	prompts(["up","down","Select","accept","OK","back","Resume"])

func recovery_menu():
	column()
	heading("SAVE PROBLEM")
	text("Your save could not be read. It will not be changed.",62,200,19,PAPER)
	text("Play as a guest, or restore skills.json and try again.",62,230,19,PAPER)
	rows(330,58)
	prompts(["up","down","Select","accept","OK"])

func defeat_menu():
	column()
	heading("TAKE A BREATH")
	text("Try again with full health and half a burst.",62,200,20,PAPER)
	text("Your XP, cards and skills are safe.",62,230,20,PAPER)
	rows(330,58)
	prompts(["up","down","Select","accept","OK"])

func clear_menu():
	var done: bool = game.mode == "results"
	column(0.62)
	heading("ALL CLEAR!" if done else "AREA CLEAR!")
	text("The fox sleeps and the orchard is safe." if done else game.STAGES[game.stage],62,192,21,PAPER)
	rows(330,58,{} if done else {"next":game.STAGES[game.stage+1]})
	prompts(["up","down","Select","accept","OK"])
	if game.result.is_empty():
		return
	var result: Dictionary = game.result
	var letter := rank_letter(result)
	slab(Rect2(640,60,590,330),Color(INK,0.94),20,accent())
	text("Rank",1116,112,20,MUTE,1)
	bold(letter,1112,286,220,RANK_TINT[letter],1)
	var values := [["Score",grouped(result.score),"score"],["Time",duration(result.time),"time"],["Best combo",str(result.combo),"combo"],["Hits taken",str(result.hurts),""]]
	for i in 4:
		var y := 124.0+72*i
		text(values[i][0],690-i*4,y-10,18,MUTE)
		bold(values[i][1],686-i*4,y+26,34,PAPER)
		if game.records.has(values[i][2]):
			slab(Rect2(862-i*4,y-4,92,26),GOLD,7)
			bold("NEW BEST",911-i*4,y+15,16,INK,1)
	var y := 414.0
	if not done:
		var id: int = game.selection
		var name: String = SKILL_NAMES[id][game.stage]
		slab(Rect2(622,y,590,104),accent() if game.learned else Color(INK,0.94),16)
		text("New skill" if game.learned else "Skill known",662,y+30,17,PAPER if game.learned else MUTE)
		bold(name.to_upper(),660,y+62,30,PAPER)
		if game.sword:
			inline(["up","heavy","Launch, then jump to follow."] if game.stage == 0 else ["jump","special","Spin in midair."],658,y+84,16)
		else:
			text(["Lightning also strikes a second foe.","Frost lasts longer."][game.stage],658,y+90,18,PAPER)
		y += 122
	if game.new_card:
		var card: Array = game.progress.CARDS[game.new_card]
		slab(Rect2(604,y,590,84),GOLD,14)
		bold(card[0].to_upper()+" CARD",640,y+38,27,INK)
		text(card[1]+". Equip it in Hero & Cards.",636,y+66,18,INK)
