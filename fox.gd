extends RefCounted
# The Nine-Tailed Fox: two fox phases, then her human form with the golden bell.

const FLOOR_Y := preload("res://fighter.gd").FLOOR_Y
const PLANS := [
	["pounce","claw","sweep"],
	["foxfire","vanish","claw","pounce","sweep"],
	["slam","pierce","beam"],
]
const NAMES := {"pounce":"POUNCE","claw":"CLAWS","sweep":"TAIL SWEEP","foxfire":"FOXFIRE",
	"slam":"BELL SLAM","pierce":"PIERCING MOONLIGHT","beam":"MOONLIGHT BEAM"}
const REST := 24
# 0 is a low blade to jump, 1 is a high blade that passes over a standing hero.
const VOLLEYS := [[0,1,0],[0,0,1],[1,0,1]]
const BLADE_Y := [FLOOR_Y-34,FLOOR_Y-158]
const BLADE_GAP := 54
const FIRST_BLADE := 42

var game
var phase := 0
var turn := 0
var volley := 0
var beams := 0
var goal := 0.0
var attack := ""
var from := 0.0

func ready(boss) -> bool:
	return phase < 2 and boss.hp > 0 and boss.hp <= boss.maximum*(2-phase)/3 and boss.state == "idle"

func hidden(boss) -> bool:
	return boss.state in ["fade","unseen"]

func evolve(boss):
	phase += 1
	turn = 0
	boss.transformed = phase == 2
	var size := Vector2(84,166) if phase == 2 else Vector2(150,112)
	boss.hurtbox.get_child(0).shape.size = size
	boss.hurtbox.position.y = -size.y/2
	boss.enter("idle")
	boss.cooldown = 40
	game.loot.treat()

func inside(boss, x: float) -> float:
	return clampf(x,boss.lane.x+95,boss.lane.y-95)

func face(boss):
	boss.facing = 1 if game.hero.position.x >= boss.position.x else -1

func finish(boss, length: int, tired := false):
	boss.enter("exposed" if tired else "recover",length)

func swipe(boss, reach: float, height: float, damage: int, around := false):
	if boss.victims.is_empty() and boss.reaches(game.hero,reach,height,around):
		boss.victims[game.hero] = true
		game.hurt(damage,boss.position.x)

func hazard(type: String, x: float, y: float, delay: int, damage: int, extra := {}):
	var made := {"type":type,"x":x,"y":y,"vx":0.0,"vy":0.0,"delay":delay,"damage":damage}
	made.merge(extra,true)
	game.hazards.append(made)

func step(boss):
	# Frost slows her but never stops her.
	if boss.chilled > 0 and game.ticks%3 == 0:
		return
	boss.age += 1
	var part: float = boss.age/float(boss.duration)
	var done: bool = boss.age >= boss.duration
	boss.velocity = Vector2.ZERO
	match boss.state:
		"idle": roam(boss)
		"recover","exposed","foxfire":
			if done:
				boss.enter("idle")
				boss.cooldown = REST
		"crouch":
			if done:
				from = boss.position.x
				boss.enter("pounce",28)
				game.sound.play("heavy_swing")
		"pounce":
			boss.position = Vector2(lerpf(from,goal,part),FLOOR_Y-150*sin(PI*part))
			swipe(boss,150,90,16,true)
			if done:
				boss.position.y = FLOOR_Y
				finish(boss,48)
		"stalk":
			face(boss)
			var gap := absf(game.hero.position.x-boss.position.x)
			if gap > 125:
				boss.velocity.x = 420*boss.facing
				boss.position.x = inside(boss,boss.position.x+7*boss.facing)
			if gap <= 125 or done:
				boss.enter("claw_ready",24)
		"claw_ready","claw_again":
			if done:
				boss.enter("claw" if boss.state == "claw_ready" else "claw_last",12)
				boss.position.x = inside(boss,boss.position.x+26*boss.facing)
				game.sound.play("swing")
		"claw","claw_last":
			swipe(boss,165,110,10)
			if done and boss.state == "claw":
				boss.enter("claw_again",20)
			elif done:
				finish(boss,46)
		"sweep_ready":
			if done:
				boss.enter("sweep",24)
				game.sound.play("heavy_swing")
		"sweep":
			swipe(boss,390,62,14,true)
			if done:
				finish(boss,100,true)
		"fade":
			if done:
				var side: int = -game.hero.facing
				goal = game.hero.position.x+side*135
				if goal != inside(boss,goal):
					goal = game.hero.position.x-side*135
				boss.position.x = goal
				face(boss)
				boss.enter("unseen",42)
				game.sound.play_note(330)
		"unseen":
			if done:
				boss.enter("ambush",18)
				game.sound.play("heavy_swing")
		"ambush":
			if boss.age > 4:
				swipe(boss,215,110,16)
			if done:
				finish(boss,60)
		"slam_ready":
			if done:
				from = boss.position.x
				boss.enter("leap",30)
		"leap":
			boss.position = Vector2(lerpf(from,goal,part),FLOOR_Y-190*sin(PI*part))
			if done:
				boss.position.y = FLOOR_Y
				boss.enter("slam",12)
				land(boss)
		"slam":
			if done:
				finish(boss,110,true)
		"pierce":
			if done:
				finish(boss,50)
		"beam":
			if beams < 3 and boss.age >= 26+36*beams:
				hazard("beam",inside(boss,game.hero.position.x),FLOOR_Y,40,16,{"life":12})
				game.sound.play_note([523,587,659][beams])
				beams += 1
			if done:
				finish(boss,56)

func land(boss):
	game.sound.play("boom")
	game.sound.play_note(196)
	game.jolt(1.0)
	game.burst(boss.position+Vector2(62*boss.facing,0),22,2.0)
	if boss.reaches(game.hero,250,150,true):
		game.hurt(22,boss.position.x)
	for side in [-1,1]:
		hazard("ring",boss.position.x+side*70,FLOOR_Y-17,0,10,{"vx":side*8.0})

func roam(boss):
	face(boss)
	boss.position.y = FLOOR_Y
	var human := phase == 2
	if absf(game.hero.position.x-boss.position.x) > (240 if human else 300):
		boss.velocity.x = (150 if human else 280)*boss.facing
		boss.position.x = inside(boss,boss.position.x+boss.velocity.x/60)
	if boss.cooldown > 0:
		boss.cooldown -= 1
		return
	start(boss,PLANS[phase][turn%PLANS[phase].size()])
	turn += 1

func start(boss, next: String):
	attack = next
	face(boss)
	boss.velocity = Vector2.ZERO
	goal = inside(boss,game.hero.position.x)
	match attack:
		"pounce": boss.enter("crouch",36)
		"claw": boss.enter("stalk",80)
		"sweep": boss.enter("sweep_ready",38)
		"vanish": boss.enter("fade",24)
		"slam": boss.enter("slam_ready",38)
		"foxfire":
			# Flames leave slower than the hero's dodge recharges.
			boss.enter("foxfire",146)
			for i in 3:
				hazard("flame",boss.position.x,boss.position.y-90,50+42*i,8,{"orbit":i*TAU/3,"owner":boss})
		"pierce":
			var pattern: Array = VOLLEYS[volley%3]
			volley += 1
			boss.enter("pierce",62+BLADE_GAP*2)
			for i in 3:
				hazard("blade",boss.position.x+72*boss.facing,BLADE_Y[pattern[i]],FIRST_BLADE+BLADE_GAP*i,10,{"vx":11.0*boss.facing,"high":pattern[i] == 1})
		"beam":
			beams = 0
			boss.enter("beam",150)
	game.sound.play_note({"foxfire":440,"pierce":988,"slam":262,"beam":784}.get(attack,392))

func warning(boss) -> String:
	match boss.state:
		"crouch": return NAMES.pounce
		"claw_ready","claw_again": return NAMES.claw
		"sweep_ready": return NAMES.sweep
		"slam_ready": return NAMES.slam
		"foxfire","pierce","beam": return NAMES[boss.state] if boss.age < 60 else ""
	return ""

# Maps progress onto a run of frames, so a clip always fills its state exactly.
static func through(part: float, first := 0, last := 11) -> int:
	return clampi(first+int(part*(last-first+1)),first,last)

# Returns form, clip, frame, tail droop and tail whirl for the art node.
func pose(boss, clock: float) -> Array:
	var age: int = boss.age
	var part: float = age/float(boss.duration)
	if boss.state == "transform":
		if phase == 0:
			return [0 if age < 27 else 1,"awaken",through(part),0.0,-1.0]
		return [1,"vanish",through(age/40.0,3),0.0,-1.0] if age < 40 else [2,"awaken",through((age-40)/52.0),0.0,-1.0]
	if boss.state == "defeated":
		return [2,"defeat",through(age/60.0),0.75,-1.0] if phase == 2 else [phase,"pant",through(age/60.0),0.75,-1.0]
	var pose: Array = human_pose(boss,clock,age,part) if phase == 2 else fox_pose(boss,clock,age,part)
	return [phase]+pose

func fox_pose(boss, clock: float, age: int, part: float) -> Array:
	var clip := "idle"
	var frame := int(clock*8)%12
	var droop := 0.0
	match boss.state:
		"idle","stalk":
			if absf(boss.velocity.x) > 10:
				clip = "run"
				frame = int(clock*(24 if boss.state == "stalk" else 18))%12
		"crouch": return ["pounce",through(part,0,5),0.0,-1.0]
		"pounce": return ["pounce",through(part,6,10),0.0,-1.0]
		"claw_ready": return ["claw",through(part,0,4),0.0,-1.0]
		"claw": return ["claw",through(part,5,9),0.0,-1.0]
		"claw_again": return ["claw",10+age/4,0.0,-1.0] if age < 8 else ["claw2",through((age-8)/12.0,0,4),0.0,-1.0]
		"claw_last": return ["claw2",through(part,5,9),0.0,-1.0]
		"sweep_ready": return ["pounce",through(part,0,4),0.0,-1.0]
		"sweep": return ["spin",through(part),0.0,part]
		"foxfire":
			if age < 40:
				return ["howl",through(age/40.0,0,5),0.0,-1.0]
			if age < boss.duration-16:
				return ["howl",6+(age/7)%4,0.0,-1.0]
			return ["howl",through((age-boss.duration+16)/16.0,10,11),0.0,-1.0]
		"fade","unseen": return ["vanish",through(part) if boss.state == "fade" else 11,0.0,-1.0]
		"ambush": return ["ambush",through(part,0,8),0.0,-1.0]
		"exposed":
			clip = "pant"
			frame = int(clock*11)%12
			droop = 0.8*minf(1,age/10.0)*minf(1,(boss.duration-age)/12.0)
		"recover":
			if attack == "pounce":
				return ["land",through(part),0.0,-1.0]
			if attack == "claw" and age < 12:
				return ["claw2",through(age/12.0,10,11),0.0,-1.0]
			if attack == "vanish" and age < 18:
				return ["ambush",through(age/18.0,9,11),0.0,-1.0]
	return [clip,frame,droop,-1.0]

func human_pose(boss, clock: float, age: int, part: float) -> Array:
	match boss.state:
		"idle":
			if absf(boss.velocity.x) > 10:
				return ["walk",int(clock*13)%12,0.0,-1.0]
		"slam_ready": return ["raise",through(part),0.0,-1.0]
		"leap": return ["leap",through(part),0.0,-1.0]
		"slam": return ["slam",through(part,2,5),0.0,-1.0]
		"exposed":
			var droop := 0.35*minf(1,age/10.0)*minf(1,(boss.duration-age)/12.0)
			if age < 30:
				return ["slam",through(age/30.0,6,11),droop,-1.0]
			if age < boss.duration-32:
				return ["pant",through((age-30)/float(boss.duration-62)),droop,-1.0]
			return ["guard",through((age-boss.duration+32)/32.0),droop,-1.0]
		"beam":
			if age < 26:
				return ["ring",through(age/26.0,0,5),0.0,-1.0]
			if age < boss.duration-14:
				return ["ring",6+(age/9)%4,0.0,-1.0]
			return ["ring",through((age-boss.duration+14)/14.0,10,11),0.0,-1.0]
		"pierce":
			# Frame 7 is the open hand, shown on the tick each blade leaves.
			if age < FIRST_BLADE:
				return ["throw",through(age/float(FIRST_BLADE),0,6),0.0,-1.0]
			var beat := (age-FIRST_BLADE)%BLADE_GAP
			if beat < 20 or age >= FIRST_BLADE+BLADE_GAP*2:
				return ["throw",through(beat/20.0,7,11),0.0,-1.0]
			return ["throw",through((beat-20)/float(BLADE_GAP-20),0,6),0.0,-1.0]
	return ["idle",int(clock*8)%12,0.0,-1.0]
