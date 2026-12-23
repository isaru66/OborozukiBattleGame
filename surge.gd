extends RefCounted

# Each hero's burst: a short held introduction, then an invulnerable attack.
const FULL := 100.0
const INTRO := 48
const NAMES := ["THOUSAND PETAL CHARGE", "STARFRUIT STORM"]
const LENGTH := [84, 84]
const FLOOR_Y := preload("res://fighter.gd").FLOOR_Y

var game
var meter := 0.0
var intro := 0
var age := -1
var stars := []
var active: bool:
	get: return intro > 0 or age >= 0

func gain(amount: float):
	if active or meter >= FULL:
		return
	var bonus := 1.3 if game.progress.wears(game.selection,"fox") else 1.0
	meter = minf(FULL,meter + amount * bonus * game.progress.focus_scale(game.selection))
	if meter >= FULL:
		game.sound.play("ready")

func begin():
	game.cancel_command()
	meter = 0
	intro = INTRO
	age = -1
	stars.clear()
	game.move = ""
	game.chain = 0
	game.buffer.clear()
	game.hero.guarded = true
	game.hero.velocity.x = 0
	game.hero.enter(["spin","casting"][game.selection],INTRO)
	game.tally.use("burst")
	game.sound.play("burst")
	game.jolt(0.6)

# Returns true while the world should hold still for the introduction.
func hold() -> bool:
	if intro == 0:
		return false
	intro -= 1
	game.hero.age += 1
	if intro == 0:
		age = 0
	return true

func stop():
	if active:
		game.hero.guarded = false
		game.hero.invulnerable = 36
		game.hero.enter("idle")
	intro = 0
	age = -1
	stars.clear()

func step():
	game.hero.advance()
	match game.selection:
		0: petals()
		1: storm()
	age += 1
	if age >= LENGTH[game.selection]:
		stop()

func nearest():
	var found = null
	for enemy in game.enemies:
		if enemy.hp > 0 and (found == null or absf(enemy.position.x-game.hero.position.x) < absf(found.position.x-game.hero.position.x)):
			found = enemy
	return found

func strike(center: float, reach: float, damage: int, push: int, lift: int, weight: int):
	for enemy in game.enemies.duplicate():
		if enemy.hp <= 0 or absf(enemy.position.x-center) > reach:
			continue
		var side := 1 if enemy.position.x >= center else -1
		game.hit(enemy,damage,push*side,lift,weight)

func petals():
	var hero = game.hero
	if age < 56 and age % 8 == 0:
		var target = nearest()
		if target:
			var gap: float = target.position.x-hero.position.x
			if absf(gap) > 40:
				hero.facing = 1 if gap > 0 else -1
			hero.velocity.x = clampf(gap*5,-900,900)
		else:
			hero.velocity.x = 420*hero.facing
		hero.enter(["cut","return_cut"][(age/8)%2],8)
		game.sound.play("swing")
		strike(hero.position.x+hero.facing*50,215,8,24,90,0)
	elif age == 58:
		hero.velocity.x = 0
		hero.enter("cleave",26)
	elif age == 68:
		strike(hero.position.x+hero.facing*60,300,44,430,330,3)
		game.sound.play("boom")
		game.jolt(1.0)

func storm():
	if age == 0:
		game.hero.velocity.x = 0
		game.hero.enter("ward",LENGTH[1])
	if age >= 4 and age < 54 and age % 5 == 4:
		var living: Array = game.enemies.filter(func(e): return e.hp > 0)
		var i: int = age/5
		var x: float = living[i%living.size()].position.x if not living.is_empty() else game.hero.position.x + game.hero.facing*(80+i*45)
		stars.append({"x":x+(i%3-1)*34,"age":0})
	for star in stars.duplicate():
		star.age += 1
		if star.age == 18:
			strike(star.x,100,12,30,120,1)
			game.burst(Vector2(star.x,FLOOR_Y-20),12,1.4,Color("ffe37c"))
			game.sound.play("star")
			game.jolt(0.35)
			stars.erase(star)
