extends CharacterBody2D

enum Hero { SWORDMAN, MAGICIAN }

const FLOOR_Y := 640.0
const HOVER_Y := FLOOR_Y - 215
const QUEEN_HOVER_Y := FLOOR_Y - 330
const QUEEN_DIVE_TICKS := 48
const SHEETS := {"beetle":preload("res://characters/beetle.png"),"moth":preload("res://characters/moth.png"),"diver":preload("res://characters/hawk.png")}
var hover_y := HOVER_Y
var diving_moth: bool
var dive_origin := Vector2.ZERO
var destination := Vector2.ZERO
var double_dive := false
var second_dive := false
var transformed := false
var crosswind := false
var lance_wide := false
var angle := 45.0
var duel
var art
var sprite: Sprite2D
var queen_sprite: Sprite2D
var lance_sprite: Sprite2D
var lanced := false
var lane := Vector2(0,1280)
var kind: String
var hp: int
var maximum: int
var facing := 1
var age := 0
var duration := 1
var state := "idle"
var invulnerable := 0
var cooldown := 0
var guarded := false
var elite := false
var flash := 0
var victims := {}
var pattern := 0
var chilled := 0
var magician: AnimatedSprite2D
var swordman: AnimatedSprite2D
var hurtbox := Area2D.new()
var hitbox := Area2D.new()

func _init(type: String, x: float, selection := -1):
	kind = type
	diving_moth = kind in ["queen","diver"]
	position = Vector2(x, FLOOR_Y - (85 if kind == "moth" else 0))
	if diving_moth:
		if kind == "queen":
			hover_y = QUEEN_HOVER_Y
		position.y = hover_y
		enter("hover",115)
	maximum = {"hero":100,"beetle":42,"moth":32,"fox":990,"diver":58,"queen":220}[type]
	hp = maximum
	collision_layer = 0
	collision_mask = 0
	var size: Vector2 = {"hero":Vector2(54,98),"beetle":Vector2(82,64),"moth":Vector2(66,62),
		"fox":Vector2(150,112),"diver":Vector2(66,62),"queen":Vector2(104,122)}[kind]
	for area in [hurtbox, hitbox]:
		area.collision_layer = 0
		area.collision_mask = 0
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = size
		area.add_child(shape)
		area.position.y = -size.y / 2
		add_child(area)
	if kind == "queen":
		queen_sprite = Sprite2D.new()
		queen_sprite.texture = preload("res://characters/queen.png")
		queen_sprite.hframes = 3
		queen_sprite.vframes = 3
		queen_sprite.offset.y = -180
		queen_sprite.scale = Vector2.ONE * 0.54
		add_child(queen_sprite)
		# Its pivot is the glowing chest, which is also where the beam starts.
		lance_sprite = Sprite2D.new()
		lance_sprite.texture = preload("res://characters/queen_lance.webp")
		lance_sprite.hframes = 4
		lance_sprite.vframes = 3
		lance_sprite.scale = Vector2.ONE*0.7
		lance_sprite.hide()
		add_child(lance_sprite)
	elif kind == "fox":
		art = preload("res://characters/fox_art.gd").new()
		add_child(art)
	elif selection == Hero.SWORDMAN:
		swordman = preload("res://characters/swordman/swordman.tscn").instantiate()
		swordman.autoplay = &""
		add_child(swordman)
		swordman.stop()
		swordman.scale = Vector2.ONE * 0.53
	elif selection == Hero.MAGICIAN:
		magician = preload("res://characters/magician/magician.tscn").instantiate()
		# Combat sets the exact pose each physics tick, including during hit pause.
		magician.autoplay = &""
		add_child(magician)
		magician.stop()
		magician.scale = Vector2.ONE * 0.55
	else:
		sprite = Sprite2D.new()
		sprite.texture = SHEETS[kind]
		sprite.hframes = 3
		sprite.vframes = 3
		sprite.offset.y = -170 if kind == "beetle" else -80
		sprite.scale = Vector2.ONE*{"beetle":0.43,"moth":0.42,"diver":0.46}[kind]
		add_child(sprite)

func promote():
	elite = true
	maximum = roundi(maximum * 1.8)
	hp = maximum
	var shape: RectangleShape2D = hurtbox.get_child(0).shape
	shape.size *= 1.2
	sprite.texture = preload("res://characters/beetle_elite.png")
	sprite.scale *= 1.28
	hurtbox.position.y = -shape.size.y / 2

func ready_to_transform() -> bool:
	if duel:
		return duel.ready(self)
	return not transformed and hp > 0 and hp*2 <= maximum and state in ["idle","hover"]

func enter(next: String, length := 1):
	state = next
	duration = length
	age = 0
	victims.clear()

func bounds(area: Area2D) -> Rect2:
	var size: Vector2 = area.get_child(0).shape.size
	return Rect2(area.global_position - size / 2, size)

# Resolve current-frame rectangles directly so hit pause never queues late overlaps.
func reaches(target, width: float, height: float, centered := false) -> bool:
	hitbox.get_child(0).shape.size = Vector2(width, height)
	hitbox.position = Vector2(0 if centered else facing * (width / 2 - 18), -height / 2)
	return bounds(hitbox).intersects(target.bounds(target.hurtbox))

func advance():
	age += 1
	invulnerable = maxi(0, invulnerable - 1)
	cooldown = maxi(0, cooldown - 1)
	velocity.y += 34
	position += velocity / 60
	position.x = clampf(position.x, lane.x + 60, lane.y - 60)
	if position.y >= FLOOR_Y:
		position.y = FLOOR_Y
		velocity.y = 0

func render(clock: float):
	modulate = Color("91eaff") if chilled > 0 else Color.WHITE
	if flash > 0:
		flash -= 1
		modulate = Color(2.8,2.8,2.8)
	modulate.a = 0.55 if invulnerable > 0 and invulnerable % 6 < 3 else 1.0
	if queen_sprite:
		if show_lance():
			return
		queen_sprite.flip_h = facing > 0
		var bloom := transformed or (state == "transform" and age >= 24)
		queen_sprite.texture = preload("res://characters/queen_bloom.png") if bloom else preload("res://characters/queen.png")
		queen_sprite.scale = Vector2(0.63 if bloom else 0.54,0.54)
		match state:
			"transform":
				queen_sprite.frame = 2 if age < 24 else 7
				queen_sprite.scale.x *= 0.55 + 0.45*smoothstep(20,44,age)
			"crosswind","glide": queen_sprite.frame = [0,1,2,1][(age/3)%4]
			"hover": queen_sprite.frame = [0,1,2,1][(age/6)%4]
			"mark":
				queen_sprite.frame = 3
				queen_sprite.flip_h = facing < 0
			"dive": queen_sprite.frame = 4
			"touchdown": queen_sprite.frame = 5
			"defeated":
				queen_sprite.frame = 4 if age <= 9 else (6 if age < 42 else 8)
				modulate.a = clampf((duration-age)/24.0,0,1)
				queue_redraw()
			_: queen_sprite.frame = 7
		return
	var exhausted := state == "idle" and hp > 0 and hp * 10 <= maximum * 3 \
		and position.y == FLOOR_Y and velocity.is_zero_approx()
	if swordman:
		var clip := state
		if state == "idle":
			if position.y < FLOOR_Y or velocity.y < 0:
				clip = "jump"
			elif absf(velocity.x) > 10:
				clip = "run"
			elif exhausted:
				clip = "exhausted"
		swordman.flip_h = facing < 0
		swordman.animation = clip
		var frames := swordman.sprite_frames
		var count := frames.get_frame_count(clip)
		if clip == "jump":
			swordman.frame = clampi(int((velocity.y+775)/1550 * count),0,count-1)
		elif frames.get_animation_loop(clip):
			swordman.frame = int(clock * frames.get_animation_speed(clip)) % count
		else:
			swordman.frame = mini(count-1,age * count / duration)
		return
	if magician:
		var action := state in ["firebolt","ward","staff_jab","staff_swing"]
		var clip := state if action or state == "casting" else "idle"
		if clip == "idle":
			if state == "dodge" or absf(velocity.x) > 10:
				clip = "glide"
			elif position.y < FLOOR_Y:
				clip = "hover"
			elif exhausted:
				clip = "exhausted"
		magician.flip_h = facing < 0
		magician.animation = clip
		var count := magician.sprite_frames.get_frame_count(clip)
		var fps := magician.sprite_frames.get_animation_speed(clip)
		magician.frame = mini(count - 1, age * count / duration) if action else int(clock * fps) % count
		magician.rotation = -0.28 * facing if state == "hurt" else 0.0
		queue_redraw()
		return
	if duel:
		var pose: Array = duel.pose(self,clock)
		art.show_pose(pose,facing,clock,state == "defeated" and age > 62)
		match state:
			"fade": modulate.a = 1-float(age)/duration
			"unseen": modulate.a = 0
			"transform": modulate = Color.WHITE.lerp(Color(2.2,2.4,3),sin(PI*minf(1,float(age)/duration)))
			"defeated": modulate = Color(2.4,2.5,3) if age > 53 and age < 63 else Color.WHITE
		return
	sprite.flip_h = facing < 0
	sprite.frame = small_frame(clock)

# Height of her chest above her feet. She leans down into the shot.
func chest() -> float:
	return lerpf(80,50,smoothstep(20,38,age)) if state == "glide" else 80.0 if state == "mark" else 50.0

# The beam action: turn to the hero, charge, fire, then turn back before the dive.
func show_lance() -> bool:
	var frame := -1
	match state:
		"glide": frame = (age-22)/6 if age >= 22 else -1
		"aim": frame = 3+mini(3,age*4/duration)
		"lance": frame = 7+mini(2,age*3/duration)
		"mark": frame = 10+age/6 if lanced and age < 12 else -1
	lance_sprite.visible = frame >= 0
	queen_sprite.visible = frame < 0
	if frame < 0:
		return false
	lance_sprite.frame = mini(frame,11)
	lance_sprite.flip_h = facing < 0
	lance_sprite.offset = Vector2(-10*facing,-30)
	lance_sprite.position.y = -chest()
	lance_sprite.rotation = facing*deg_to_rad(angle-37)*(1.0 if state in ["aim","lance"] else 0.0)
	return true

func small_frame(clock: float) -> int:
	if hp <= 0:
		return 7
	if state == "hurt":
		return 6
	var flap: int = [0,1,2,1][int(clock*(14 if kind == "diver" else 11))%4]
	match kind:
		"beetle":
			if state == "windup":
				return 3
			if state == "attack":
				return 5 if age > duration-9 else 4
			return 1+int(clock*8)%2 if absf(velocity.x) > 10 else 0
		"moth":
			if state == "windup":
				return 3 if age < duration/2 else 4
			return 5 if state == "attack" and age < 14 else flap
	return {"mark":3,"dive":4,"landed":5,"rise":8}.get(state,flap)

func _draw():
	if magician and state == "casting":
		draw_set_transform(Vector2.ZERO,0,Vector2(1,0.28))
		var cyan := Color("83faff")
		for radius in [54,94,99]:
			draw_arc(Vector2.ZERO,radius,0,TAU,96,Color("175daf80"),7,true)
			draw_arc(Vector2.ZERO,radius,0,TAU,96,cyan,3,true)
		for i in 12:
			var ray := Vector2.from_angle(i*TAU/12+age*0.018)
			var across := ray.orthogonal()*7
			match i%3:
				0: draw_polyline([ray*83-across,ray*70,ray*83+across],cyan,4,true)
				1: draw_polyline([ray*73-across,ray*62,ray*73+across,ray*85,ray*73-across],cyan,3,true)
				2: draw_polyline([ray*67-across,ray*75+across,ray*84-across],cyan,4,true)
			draw_line(ray*63,ray*86,cyan,3,true)
			draw_circle(ray.rotated(PI/12)*75,3,Color.WHITE)
		return
	if not queen_sprite or state != "defeated" or age < 18:
		return
	for i in 32:
		var t := clampf((age-18-i%9*3)/54.0,0,1)
		var pos := Vector2.from_angle(i*2.4)*t*122 + Vector2(0,-65-t*92)
		draw_set_transform(pos,i+t*5)
		draw_colored_polygon([Vector2(-4,0),Vector2(0,-8),Vector2(4,0),Vector2(0,8)],Color(1,0.83,0.38,sin(PI*t)))
