extends Node2D

const LIFE := 540
const FLOOR_Y := preload("res://fighter.gd").FLOOR_Y
const INK := Color("32233b")
var game
var items := []
var luck := RandomNumberGenerator.new()
var enabled := true

func drop(enemy):
	if not enabled:
		return
	var rich: bool = enemy.elite
	for i in luck.randi_range(3,5) if rich else luck.randi_range(1,2):
		add("coin",enemy.position)
	var hungry: bool = game.hero.hp * 5 < game.hero.maximum * 2
	if luck.randf() < (0.7 if rich else 0.42 if hungry else 0.2):
		add("apple",enemy.position)
	elif luck.randf() < (0.6 if rich else 0.22):
		add("dew",enemy.position)
	if luck.randf() < (0.15 if rich else 0.03):
		add("card",enemy.position,enemy.kind)

# A guaranteed apple between shrine waves and boss phases.
func treat():
	if enabled:
		add("apple",game.hero.position+Vector2(150 if game.hero.position.x < 640 else -150,0))

func add(type: String, at: Vector2, card := ""):
	items.append({"type":type,"card":card,"pos":Vector2(at.x,minf(at.y,FLOOR_Y)-30),
		"vel":Vector2(luck.randf_range(-190,190),luck.randf_range(-560,-380)),"age":0})

func step():
	for item in items.duplicate():
		item.age += 1
		var target: Vector2 = game.hero.position - Vector2(0,40)
		var gap: Vector2 = target - item.pos
		if item.age > 22 and gap.length() < 125:
			item.vel = gap.normalized() * 620
		else:
			item.vel.y += 30
			item.vel.x *= 0.98 if item.pos.y < FLOOR_Y-17 else 0.8
		item.pos += item.vel / 60
		item.pos.x = clampf(item.pos.x,game.hero.lane.x+30,game.hero.lane.y-30)
		if item.pos.y > FLOOR_Y-16:
			item.pos.y = FLOOR_Y-16
			item.vel.y *= -0.35
		if item.age > 22 and gap.length() < 48:
			items.erase(item)
			collect(item)
		elif item.age >= LIFE:
			items.erase(item)

func gather():
	for item in items:
		collect(item)
	items.clear()

func collect(item: Dictionary):
	match item.type:
		"apple":
			game.hero.hp = mini(game.hero.maximum,game.hero.hp+15)
			game.popup("+15 HP",Color("62ee89"))
		"dew":
			if game.mage:
				game.sp = minf(100,game.sp+30)
				game.popup("+30 SP",Color("62dfff"))
			else:
				game.surge.gain(14)
				game.popup("+BURST",Color("62dfff"))
		"coin":
			game.tally.score += 50
		"card":
			game.award_card(item.card)
	game.sound.play("coin" if item.type == "coin" else "pickup")

func _draw():
	for item in items:
		if item.age > LIFE-150 and item.age % 12 < 5:
			continue
		var bob := sin((item.age+item.pos.x)*0.1)*2
		draw_set_transform(item.pos+Vector2(0,bob))
		match item.type:
			"apple":
				draw_circle(Vector2.ZERO,16,INK)
				draw_circle(Vector2.ZERO,13,Color("eb3c42"))
				draw_circle(Vector2(-4,-4),4,Color("ff9a86"))
				draw_line(Vector2(0,-11),Vector2(3,-19),INK,4,true)
				draw_colored_polygon([Vector2(3,-16),Vector2(14,-22),Vector2(12,-13)],Color("5fc24b"))
			"dew":
				var shape := PackedVector2Array([Vector2(0,-20),Vector2(12,0),Vector2(9,11),Vector2(0,15),Vector2(-9,11),Vector2(-12,0)])
				draw_colored_polygon(shape,Color("3fbef2"))
				shape.append(shape[0])
				draw_polyline(shape,INK,3,true)
				draw_circle(Vector2(-3,2),3.5,Color.WHITE)
			"coin":
				draw_set_transform(item.pos+Vector2(0,bob),0,Vector2(0.35+0.65*absf(cos(item.age*0.09)),1))
				draw_circle(Vector2.ZERO,12,INK)
				draw_circle(Vector2.ZERO,9.5,Color("ffb735"))
				draw_circle(Vector2.ZERO,5.5,Color("ffe37c"))
			"card":
				draw_circle(Vector2.ZERO,28+3*sin(item.age*0.15),Color(1,0.9,0.4,0.28))
				draw_rect(Rect2(-14,-20,28,38),INK)
				draw_rect(Rect2(-11,-17,22,32),Color("fff7d9"))
				draw_colored_polygon([Vector2(-7,-1),Vector2(0,-10),Vector2(7,-1),Vector2(0,8)],Color("9564bd"))
	draw_set_transform(Vector2.ZERO)
