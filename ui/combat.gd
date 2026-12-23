extends "res://ui/kit.gd"
# Everything drawn during a fight. Fixed pieces stay above y 200 or below y 652.

const FLOOR_Y := preload("res://fighter.gd").FLOOR_Y
const EDGE := 1256.0
const TILT := 0.025
const CUTINS := [preload("res://ui/cutin_ren.webp"),preload("res://ui/cutin_sumire.webp")]
const CUTIN_FILL := [Color("b8000d"),Color("6423c8")]
const PINK := Color("ff9fe0")
const MOON := Color("cfeaff")
const GLOW := Color("8fd0ff")
const FOXFIRE := Color("4fb4ff")
var trails := {}
var world := Transform2D.IDENTITY

# A gauge's old value drains slowly behind the new one, showing the size of a hit.
func trailing(id: String, actor) -> float:
	var ratio: float = actor.hp/float(actor.maximum)
	var saved: Array = trails.get(id,[0,0.0])
	if saved[0] != actor.get_instance_id() or saved[1] < ratio:
		saved = [actor.get_instance_id(),ratio]
	elif game.mode == "play" and not game.freeze:
		saved[1] = move_toward(saved[1],ratio,0.006)
	trails[id] = saved
	return saved[1]

func accent() -> Color:
	return ACCENTS[game.selection]

func status():
	var hero = game.hero
	var id: int = game.selection
	var low: bool = hero.hp*10 <= hero.maximum*3
	var pulse := 0.5+0.5*sin(Engine.get_physics_frames()*0.16)
	var shake := Vector2(3*sin(hero.age*2.3),0) if hero.state == "hurt" else Vector2.ZERO
	portrait(id,Rect2(Vector2(20,16)+shake,Vector2(84,92)),16,Color("ffb0b0") if hero.state == "hurt" else Color.WHITE)
	bold(HERO_NAMES[id].to_upper(),134,39,27,PAPER,0,8)
	bold("LV %d" % game.progress.level(id),408,38,18,GOLD,2,7)
	gauge(132,48,268,17,hero.hp/float(hero.maximum),RED.lerp(Color("ff7d89"),pulse) if low else MINT,trailing("hero",hero))
	bold("%d / %d" % [hero.hp,hero.maximum],396,63,16,PAPER,2,6)
	if game.mage:
		gauge(128,77,186,9,game.sp/100.0,SKY)
		bold("SP %d" % int(game.sp),328,87,15,SKY,0,6)
	else:
		var wait: float = hero.cooldown/(27.0 if game.progress.wears(id,"moth") else 38.0)
		gauge(128,77,186,9,1-wait,SKY)
		bold("DODGE",328,87,15,SKY if wait <= 0 else MUTE,0,6)
	var full: bool = game.surge.meter >= game.surge.FULL
	gauge(123,98,191,9,game.surge.meter/game.surge.FULL,GOLD.lerp(PAPER,pulse) if full else Color("ff8a3c"))
	if full:
		var wide := cap("burst",328,103,22,1,true)
		bold("BURST!",334+wide,110,19,GOLD.lerp(PAPER,pulse),0,7)
	else:
		bold("BURST",328,109,15,Color("ff9d5c"),0,6)

func headline():
	for enemy in game.enemies:
		if enemy.kind in ["queen","fox"]:
			var queen: bool = enemy.kind == "queen"
			var phase: int = 0 if queen else enemy.duel.phase
			bold("MOTH QUEEN" if queen else "TSUKIYO" if phase == 2 else "NINE-TAILED FOX",640,38,24,PAPER,1,8)
			gauge(452,48,376,15,enemy.hp/float(enemy.maximum),RED,trailing("boss",enemy))
			# Marks where the boss transforms.
			for cut in ([0.5] if queen else [1/3.0,2/3.0]):
				if not enemy.transformed and cut <= (2-phase)/3.0+0.01:
					var x: float = 452+376*cut
					draw_line(Vector2(x+5,47),Vector2(x-1,64),INK,3,true)
			return
	# The area name opens on a wide plate, then shrinks to a plain label.
	var name: String = game.STAGES[game.stage].to_upper()
	var open: float = 1-smoothstep(0.75,1,game.elapsed/120.0)
	if open > 0.02 and not game.tally.retries:
		slab(Rect2(640-190*open,14,380*open,44),accent(),14,INK)
	bold(name,640,38+9*open,20+int(12*open),PAPER,1,7)

func score():
	bold(grouped(game.tally.score),EDGE,42,30,PAPER,2,8)
	text(duration(int(game.elapsed)),EDGE,63,17,PAPER,2,6)
	if game.hits:
		var fresh := clampf((game.hit_until-game.ticks-50)/10.0,0,1)
		var word := "HIT" if game.hits == 1 else "HITS"
		bold(word,EDGE,114,21,PAPER,2,7)
		bold(str(game.hits),EDGE-measure(word,21,DISPLAY)-7,116,50+int(8*fresh),GOLD,2,10)
		text("%d damage" % game.hit_damage,EDGE,136,16,PAPER,2,6)
	var grade: Array = game.tally.grade()
	if not grade.is_empty():
		var tint: Color = RANK_TINT[grade[1]]
		bold(grade[1],EDGE,190,50,tint,2,10)
		var side := EDGE-measure(grade[1],50,DISPLAY)-12
		bold(grade[2],side,172,18,tint,2,6)
		var above: Array = game.tally.GRADES.filter(func(entry): return entry[0] > grade[0])
		var upper: float = 140.0 if above.is_empty() else float(above[-1][0])
		gauge(side-118,180,112,5,(game.tally.meter-grade[0])/(upper-grade[0]),tint)

func chips():
	var third := "cast" if game.mage else "special"
	var names := ["Jab","Swing","Cast"] if game.mage else ["Slash","Heavy","Spin"]
	var row := [["light",names[0]],["heavy",names[1]],[third,names[2]]]
	var total := 0.0
	for entry in row:
		total += cap(entry[0],0,0,28,1,false,false)+measure(entry[1],18)+30
	var x := EDGE-total
	slab(Rect2(x-16,664,total+20,42),Color(INK,0.82),12)
	for i in 3:
		var waiting: bool = i == 2 and game.sword and game.spin_left > 0
		var wide := cap(row[i][0],x,685,28,0.45 if waiting else 1.0)
		text(row[i][1],x+wide+8,691,18,MUTE if waiting else PAPER)
		if waiting:
			bar(x,702,wide+8+measure(row[i][1],18),3,1-game.spin_left/float(game.SPIN_TICKS),GOLD)
		x += wide+measure(row[i][1],18)+30

func tip() -> Array:
	if game.toast_ticks > 0:
		return [game.toast]
	if game.stage == 1 and game.bridge_phase == game.Bridge.QUEEN:
		return ["Step beside the mark, then strike while she dives."]
	if game.elapsed >= 300:
		return []
	if game.save_warning:
		return [game.save_warning]
	if game.stage == 1 and game.bridge_phase in [game.Bridge.AMBUSH,game.Bridge.BACKUP]:
		return ["Jump to attack, or strike after the dive lands."]
	if game.stage == 2:
		return ["Clear the guards to reach the shrine."] if game.shrine != game.Shrine.BOSS else ["Avoid her attack, then strike while she is EXPOSED."]
	if game.mage:
		return ["cast","Stand still and press this to see your spells."] if game.stage == 0 else ["Cast Frost, then Lightning, to shatter a foe."]
	if game.stage == 0:
		return ["light","light","light","Slash combo"]
	return ["up","heavy","Launch","jump","light","Follow in the air"]

# Steps already entered for a spell, or -1 once it can no longer be reached.
func steps(id: String, phase: int) -> int:
	var straight: Array = [0,1,1,-1,-1,2]
	var rolling: Array = [0,1,-1,2,3,-1]
	return rolling[phase] if id == "lightning" else straight[phase]

func spell_guide() -> bool:
	var command = game.command
	if not command and game.cast_note_ticks == 0:
		return false
	var best: String = game.suggestion() if command else ""
	for i in 3:
		var id: String = ["ember","lightning","frost"][i]
		var done := steps(id,command.phase) if command else -1
		spell_card(id,Rect2(22+413*i,667,396,38),done,done >= 0,id == best,game.hero.facing)
	if command:
		var waiting: bool = command.phase == 0
		bar(24,712,1232,4,command.remaining/(1500000.0 if waiting else 250000.0),SKY if waiting else GOLD)
	else:
		slab(Rect2(520,664,234,44),RED,12,INK)
		bold(game.cast_note,643,694,24,PAPER,1)
	return true

func strip():
	if spell_guide():
		return
	chips()
	var tokens := tip()
	if tokens.is_empty():
		return
	var length := inline(tokens,0,0,18,PAPER,0,0,false)
	slab(Rect2(18,664,length+24,42),Color(INK,0.82),12)
	inline(tokens,38,685)

func signpost():
	var gate_walk: bool = game.stage == 0 and game.gate in [game.Gate.APPROACH,game.Gate.TRAVEL]
	var bridge_walk: bool = game.stage == 1 and game.bridge_phase in [game.Bridge.CROSSING,game.Bridge.MILL_ROAD]
	if not gate_walk and not bridge_walk:
		return
	var x := 860+7*sin(game.clock*6)
	slab(Rect2(x,92,112,50),GOLD,14,INK)
	shape(PackedVector2Array([Vector2(x+136,82),Vector2(x+184,117),Vector2(x+122,152)]),INK)
	shape(PackedVector2Array([Vector2(x+137,89),Vector2(x+176,117),Vector2(x+126,146)]),GOLD)
	bold("GO!",x+64,131,38,INK,1)

func battle():
	if game.sequence:
		status()
		if game.sequence.state == "transform":
			var duel = game.sequence.duel
			var human: bool = duel and duel.phase == 1
			if not human or game.sequence.age > 40:
				bold("WINGS UNFURL" if not duel else "TSUKIYO AWAKENS" if human else "SIX TAILS ABLAZE",640,130,42,GOLD,1,12)
		return
	var left: float = game.camera.position.x
	var zoom: Vector2 = game.camera.zoom
	var view: Vector2 = -(game.camera.position+game.camera.offset)*zoom
	world = Transform2D(0,zoom,0,view)
	draw_set_transform_matrix(world)
	for enemy in game.enemies:
		var p: Vector2 = enemy.position
		if enemy.kind == "queen":
			pass
		elif enemy.duel:
			draw_fox(enemy,left)
		elif enemy.hp > 0 and enemy.elite:
			bar(p.x-46,p.y-128,92,8,enemy.hp/float(enemy.maximum),Color("ff9340"))
			bold("ELITE",p.x,p.y-136,16,GOLD,1,5)
		elif enemy.hp > 0:
			bar(p.x-33,p.y-96,66,6,enemy.hp/float(enemy.maximum),RED)
		if enemy.chilled > 0:
			ice(p,enemy.kind=="fox")
		if enemy.kind == "queen" and enemy.state in ["glide","aim","lance"]:
			draw_lance(enemy,left)
		if enemy.state == "crosswind":
			bold("CROSSWIND",left+640,160,24,GOLD,1,6)
		elif enemy.kind == "queen" and enemy.state == "dive":
			var marker: Vector2 = enemy.destination
			draw_line(marker-Vector2(79,0),marker+Vector2(79,0),RED,7)
			var ready: bool = game.within_height(enemy)
			bold("STRIKE" if ready else "Diving!",clampf(p.x,left+96,left+1184),maxf(149,p.y-188),23,MINT if ready else GOLD,1,6)
		elif enemy.state == "mark":
			var landing: Vector2 = enemy.destination
			draw_dashed_line(p,landing,INK,8,15)
			draw_dashed_line(p,landing,GOLD,4,15)
			var label := "CROSSWIND" if enemy.crosswind else "DIVE"
			if enemy.double_dive:
				label = "SECOND DIVE" if enemy.second_dive else "DOUBLE DIVE"
			bold(label,landing.x,landing.y-145,22,RED,1,7)
			for side in [-1,1]:
				var edge := landing + Vector2(side*78,0)
				draw_line(edge,landing,RED,9)
				draw_colored_polygon([edge,edge+Vector2(-side*16,-18),edge+Vector2(-side*16,18)],GOLD)
			draw_arc(landing,12+42*(1-enemy.age/float(enemy.duration)),PI,TAU,30,PAPER,5,true)
		elif enemy.state == "landed":
			bold("EXPOSED",p.x,p.y-(192 if enemy.kind=="queen" else 125),19,MINT,1,6)
		elif enemy.state == "windup":
			var warning := "!"
			if enemy.kind == "moth":
				glow_orb(p+Vector2(34*enemy.facing,-34),14*enemy.age/float(enemy.duration),PINK)
			bold(warning,clampf(p.x,left+75,left+1205),p.y-(158 if enemy.elite else 116),25,RED,1,7)
			if enemy.kind != "moth":
				draw_line(p,p+Vector2(330*enemy.facing,0),RED,6)
	for h in game.hazards:
		draw_hazard(h)
	for s in game.sparks:
		draw_line(s.pos,s.pos+s.vel*1.6,s.color,s.life*0.45)
	for impact in game.impacts:
		draw_impact(impact)
	if game.move in game.SPELL_NAMES:
		var p: Vector2 = game.hero.position - Vector2(0,182)
		p.x = clampf(p.x,left+95,left+1185)
		bold(game.SPELL_NAMES[game.move].to_upper()+"!",p.x,p.y,26,SPELL_TINT[game.move],1,8)
	elif game.move != "":
		var strike = game.moves[game.move]
		var age: int = game.hero.age - strike.startup
		if age >= 0 and age < strike.active:
			var point: Vector2 = game.hero.position - Vector2(0,65)
			var a := 0.0 if game.hero.facing == 1 else PI
			if game.move == "spin":
				var angle: float = age*TAU/strike.active * game.hero.facing
				draw_set_transform(view+point*zoom,0,zoom*Vector2(1,0.42))
				for offset in [0,PI]:
					draw_arc(Vector2.ZERO,strike.reach/2,angle+offset,angle+offset+2.6,32,GOLD,10,true)
					draw_arc(Vector2.ZERO,strike.reach/2-8,angle+offset,angle+offset+2.1,32,PAPER,5,true)
				draw_set_transform(view,0,zoom)
			elif game.move not in ["staff_jab","staff_swing"]:
				var tilt: float = {"rising_cut":-0.68,"return_cut":-0.32,"air_cut":0.45,"heavy_cut":0.22}.get(game.move,0.0)
				a += tilt * game.hero.facing
				if game.move == "cleave":
					draw_line(point,point+Vector2(game.hero.facing*strike.reach,0),GOLD,7,true)
				else:
					draw_arc(point,strike.reach-14,a-0.85,a+0.85,32,PAPER,8,true)
	draw_burst()
	for i in game.popups.size():
		var entry: Dictionary = game.popups[i]
		var t: int = game.ticks-entry.start
		var size := 24 + int(8*maxf(0,1-t/6.0))
		var fade := minf(1,(70-t)/18.0)
		var point: Vector2 = entry.pos-Vector2(0,t*0.7)
		bold(entry.text,clampf(point.x,left+120,left+1160),point.y,size,Color(entry.color,fade),1,7 if fade==1 else 0)
	draw_set_transform(Vector2.ZERO)
	if game.mode != "play":
		return
	burst_title()
	status()
	headline()
	score()
	signpost()
	strip()

func glow_orb(at: Vector2, radius: float, tint: Color):
	if radius < 1:
		return
	draw_circle(at,radius*1.7,Color(tint,0.25))
	draw_circle(at,radius*1.15,INK)
	draw_circle(at,radius,tint)
	draw_circle(at-Vector2(radius,radius)*0.22,radius*0.5,PAPER)

func flame(at: Vector2, size: float, tint: Color, seed := 0.0):
	for part in [[1.5,Color(tint,0.28)],[1.14,INK],[1.0,tint],[0.55,PAPER]]:
		var r: float = size*part[0]
		var points := PackedVector2Array([at+Vector2(0.35*r*sin(game.clock*11+seed),-r*1.8)])
		for i in 13:
			points.append(at+Vector2.from_angle(-0.35+i*(PI+0.7)/12)*r)
		draw_colored_polygon(points,part[1])

func draw_hazard(h: Dictionary):
	var at := Vector2(h.x,h.y)
	var side := signf(h.vx)
	match h.type:
		"orb":
			for i in 3:
				draw_circle(at-Vector2(h.vx,h.vy)*(i+1)*4,9-i*2,Color(PINK,0.4-i*0.1))
			glow_orb(at,14,PINK)
		"flame": flame(at,17,FOXFIRE,h.orbit)
		"ring":
			for part in [[16,INK],[10,GOLD],[4,PAPER]]:
				draw_arc(Vector2(h.x-side*30,FLOOR_Y+2),46,-PI/2,-PI/2+side*1.5,18,part[1],part[0],true)
		"beam":
			if h.delay > 0:
				var grown: float = 1-h.delay/40.0
				draw_rect(Rect2(h.x-58,-40,116,FLOOR_Y+40),Color(MOON,0.06+0.16*grown))
				draw_set_transform_matrix(world*Transform2D(0,Vector2(1,0.26),0,at))
				draw_arc(Vector2.ZERO,58,0,TAU,40,RED,9,true)
				draw_arc(Vector2.ZERO,maxf(1,58*(1-grown)),0,TAU,40,PAPER,7,true)
				draw_set_transform_matrix(world)
			else:
				var wide := 58*minf(1,h.life/5.0)
				for part in [[1.25,Color(GLOW,0.4)],[1.0,Color(MOON,0.85)],[0.55,PAPER]]:
					draw_rect(Rect2(h.x-wide*part[0],-40,wide*2*part[0],FLOOR_Y+40),part[1])
		"blade":
			var tint := GOLD if h.high else SKY
			if h.delay > 40:
				return
			if h.delay > 0:
				draw_dashed_line(at,at+Vector2(side*760,0),Color(tint,0.75),4,16)
				glow_orb(at,14*(1-h.delay/42.0),tint)
				bold("STAY DOWN" if h.high else "JUMP",at.x+side*140,at.y-12,22,tint,1,7)
				return
			var turn := 0.0 if side > 0 else PI
			for part in [[20,Color(GLOW,0.35)],[15,INK],[10,MOON],[4,PAPER]]:
				draw_arc(at-Vector2(side*24,0),28,turn-1.1,turn+1.1,20,part[1],part[0],true)

func draw_lance(queen, left: float):
	var from: Vector2 = game.lance_from(queen)
	var end := Vector2(from.x+queen.facing*game.lance_reach(queen),FLOOR_Y)
	if queen.state == "glide":
		bold("MOONBEAM LANCE",left+640,160,24,MOON,1,7)
	elif queen.state == "aim":
		var grown: float = queen.age/float(queen.duration)
		draw_line(from,end,Color(GLOW,0.25+0.2*grown),6+22*grown,true)
		draw_dashed_line(from,end,RED,4,14)
		draw_line(end-Vector2(46,0),end+Vector2(46,0),RED,8)
		glow_orb(from,24*grown,MOON)
	else:
		var fade := minf(1,(queen.duration-queen.age)/6.0)
		if fade <= 0:
			return
		for part in [[50,Color(GLOW,0.35*fade)],[32,Color(MOON,0.9*fade)],[15,Color(PAPER,fade)]]:
			draw_line(from,end,part[1],part[0]*fade,true)
		glow_orb(from,27*fade,MOON)
		draw_circle(end,44*fade,Color(MOON,0.55))

# Warnings and effects for the fox. Her body is drawn by characters/fox_art.gd.
func draw_fox(fox, left: float):
	var duel = fox.duel
	var p: Vector2 = fox.position
	var top := FLOOR_Y-(238 if duel.phase == 2 else 212)
	var label: String = duel.warning(fox)
	if label != "":
		bold(label,clampf(p.x,left+150,left+1130),top,24,RED,1,7)
	match fox.state:
		"exposed": bold("EXPOSED",p.x,top,24,MINT,1,7)
		"unseen":
			flame(p-Vector2(0,26),12+22*fox.age/float(fox.duration),FOXFIRE)
			draw_line(p,p+Vector2(fox.facing*197,0),RED,7)
			bold("BEHIND YOU!",clampf(p.x,left+110,left+1170),FLOOR_Y-130,22,RED,1,7)
		"crouch","slam_ready","leap":
			var spot := Vector2(duel.goal,FLOOR_Y)
			var wide := 125 if duel.phase == 2 else 88
			draw_line(spot-Vector2(wide,0),spot+Vector2(wide,0),RED,8)
			for side in [-1,1]:
				var edge := spot+Vector2(side*wide,0)
				draw_colored_polygon([edge,edge+Vector2(-side*16,-18),edge+Vector2(-side*16,18)],GOLD)
		"sweep_ready": draw_line(p-Vector2(195,0),p+Vector2(195,0),RED,8)
		"claw_ready","claw_again": draw_line(p,p+Vector2(fox.facing*173,0),RED,7)
		"claw","claw_last","ambush":
			var turn := 0.0 if fox.facing > 0 else PI
			if fox.state != "ambush" or fox.age > 4:
				for i in 3:
					draw_arc(p+Vector2(fox.facing*(28+i*20),-62),64,turn-1.0,turn+1.0,20,Color(PAPER,0.9),6,true)

func ice(p: Vector2, boss: bool):
	for i in range(-2,3):
		var base := p + Vector2(i*19,0)
		var tip := base + Vector2(i*14,-86+abs(i)*17)
		if boss:
			tip.y += 32
		var left := base - Vector2(15,12)
		var right := base + Vector2(13,-14)
		draw_colored_polygon([left,tip,right,base],Color("63ccffae"))
		draw_colored_polygon([left,tip,base],Color("d6fcffc8"))
		draw_polyline([left,tip,right],PAPER,2,true)

func draw_impact(event: Dictionary):
	var age: int = game.ticks - event.start
	var pos: Vector2 = event.pos
	if event.effect == "staff_swing" and age < 13:
		var fade := 1.0 - age / 13.0
		draw_arc(pos, 24 + age * 5, 0, TAU, 48, Color(GOLD,fade), 5*fade, true)
		for i in 10:
			var ray := Vector2.from_angle(i*TAU/10 + 0.72)
			var across := ray.orthogonal() * (9*fade)
			var base := pos + ray * age * 4
			var tip := base + ray * (76 if i%2==0 else 44) * fade
			draw_colored_polygon([base-across,tip,base+across],Color("ff922b",fade))
			draw_colored_polygon([base-across*.55,tip-ray*8*fade,base+across*.55],Color(PAPER,fade))
		draw_circle(pos,18*fade,Color(PAPER,fade))
	elif age < 13:
		var alpha := 1.0 - age/13.0
		if event.effect == "lightning":
			var path := PackedVector2Array([pos])
			for i in 40:
				var drift := 18*sin(0.53*i+age*0.3) + 8*sin(4.91*i+age) + 6*cos(13.2*i)
				path.append(pos + Vector2(drift,-18*(i+1)))
			for width in [44,27,16,9,4]:
				var color := Color("00cfff",alpha*5/width) if width>4 else Color(PAPER,alpha)
				draw_polyline(path,color,width,true)
			for i in [5,13,19,28]:
				var fork := path[i]
				var side := -1 if i in [5,19] else 1
				var branch := PackedVector2Array([fork])
				for j in range(1,8):
					branch.append(fork+Vector2((j*9+10*sin(j*2+i))*side,j*10))
				draw_polyline(branch,Color(SKY,alpha*0.6),6,true)
				draw_polyline(branch,Color(PAPER,alpha),2,true)
		elif event.effect == "ember":
			draw_line(event.origin,pos,Color("ff862c",alpha),9,true)
			draw_line(event.origin,pos,Color(GOLD,alpha),3,true)
		var tint := SKY if event.effect in ["lightning","frost"] else GOLD
		for radius in [63,46,28]:
			draw_circle(pos,radius,Color(tint,alpha*0.26))
		for i in 12:
			var ray := Vector2.from_angle(i*TAU/12 + 0.25)
			if event.effect == "frost":
				var center := pos + ray * (56+age*3)
				draw_colored_polygon([center-ray*12,center+ray.orthogonal()*5,center+ray*14,center-ray.orthogonal()*5],Color(PAPER,alpha))
			else:
				draw_colored_polygon([pos+ray.orthogonal()*6,pos+ray*(35+i%3*23),pos-ray.orthogonal()*6],Color(PAPER,alpha))
	if event.damage > 0:
		var at := Vector2(pos.x,event.label-54-age*1.7)
		var ink := RED if event.effect == "hurt" else GOLD if event.damage >= 30 else PAPER
		bold(str(event.damage),at.x,at.y,34 if event.damage>=30 else 27,Color(ink,minf(1,(38-age)/10.0)),1,7)

func draw_burst():
	var surge = game.surge
	if surge.age < 0:
		return
	for star in surge.stars:
		var t: float = star.age/18.0
		var pos := Vector2(star.x-170*(1-t),lerpf(-70,FLOOR_Y-24,t))
		draw_line(pos-Vector2(46,190),pos,Color("ffe37c55"),30,true)
		draw_line(pos-Vector2(31,130),pos,Color("fffbdcaa"),13,true)
		var points := PackedVector2Array()
		for i in 10:
			points.append(pos+Vector2.from_angle(i*TAU/10+star.age*0.25)*(34 if i%2==0 else 17))
		draw_colored_polygon(points,Color("ffd94a"))
		points.append(points[0])
		draw_polyline(points,INK,4,true)
		draw_circle(pos,8,PAPER)
	if game.selection == 0:
		for i in 14:
			var spread := Vector2.from_angle(i*2.4+surge.age*0.19)*Vector2(150,72)
			var pos: Vector2 = game.hero.position+Vector2(0,-66)+spread*(0.55+0.45*sin(i*1.7+surge.age*0.1))
			var along := Vector2.from_angle(i+surge.age*0.3)
			draw_colored_polygon([pos-along*11,pos+along.orthogonal()*6,pos+along*11,pos-along.orthogonal()*6],Color("ff9fc4") if i%3 else PAPER)
		if surge.age >= 68:
			var fade: float = 1-(surge.age-68)/16.0
			var at: Vector2 = game.hero.position+Vector2(game.hero.facing*60,-70)
			draw_arc(at,70+(surge.age-68)*17,0,TAU,64,Color("ff9fc4",fade),16*fade,true)
			draw_arc(at,50+(surge.age-68)*17,0,TAU,64,Color(PAPER,fade),7*fade,true)

# A tilted band with full-face art on the left and the burst's name on the right.
func burst_title():
	var surge = game.surge
	if surge.intro == 0:
		return
	var id: int = game.selection
	var t: float = 1-surge.intro/float(surge.INTRO)
	var open := smoothstep(0,0.16,t)
	draw_rect(Rect2(0,0,1280,720),Color(INK,0.6*open))
	if open < 0.05:
		return
	draw_colored_polygon(band(1280,168*open),INK)
	draw_colored_polygon(band(1280,161*open),PAPER)
	draw_colored_polygon(band(1280,156*open),CUTIN_FILL[id])
	for i in 16:
		var x := 1500-fposmod(i*151+t*1700,1700)
		var y := 360+((i*67)%270-135)*open-(x-640)*TILT
		draw_line(Vector2(x,y),Vector2(x+230,y-230*TILT),Color(PAPER,0.16+0.05*(i%3)),3+i%3*2,true)
	# The art rushes in, then keeps drifting slowly. Its left edge stays off screen.
	var corner := Vector2(-300*(1-smoothstep(0.04,0.3,t))-30+26*t,180)
	var size: Vector2 = CUTINS[id].get_size()*0.8
	var points := band(corner.x+size.x,156*open)
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append((point-corner)/size)
	draw_colored_polygon(points,Color.WHITE,uvs,CUTINS[id])
	var words: PackedStringArray = surge.NAMES[id].rsplit(" ",true,1)
	var shown := smoothstep(0.16,0.36,t)
	if shown > 0:
		var x := 1236+260*(1-shown)
		bold(words[0],x,350,64,Color(PAPER,shown),2,16)
		bold(words[1],x-12,440,96,Color(GOLD,shown),2,18)

func band(right: float, half: float) -> PackedVector2Array:
	var left_y := 360+640*TILT
	var right_y := 360-(right-640)*TILT
	return PackedVector2Array([Vector2(0,left_y-half),Vector2(right,right_y-half),Vector2(right,right_y+half),Vector2(0,left_y+half)])

func grouped(value: int) -> String:
	var digits := str(value)
	var at := digits.length() - 3
	while at > 0:
		digits = digits.insert(at,",")
		at -= 3
	return digits

func duration(ticks: int) -> String:
	return "%d:%02d" % [ticks/3600,ticks/60%60]
