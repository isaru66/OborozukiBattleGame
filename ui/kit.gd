extends Node2D
# Shared drawing tools: slanted panels, gauges, key icons and portraits.

const INK := Color("17132b")
const PAPER := Color("f7f3ff")
const GOLD := Color("ffd24a")
const MINT := Color("5fe6a0")
const RED := Color("ff4d5e")
const SKY := Color("62cfff")
const TRACK := Color("453f63")
const MUTE := Color("c3bcdd")
const ACCENTS := [Color("d92b4b"),Color("8248da")]
const DISPLAY := preload("res://ui/Kanit-ExtraBoldItalic.ttf")
const BODY := preload("res://ui/Kanit-Medium.ttf")
const HERO_NAMES := ["Ren","Sumire"]
const HERO_ROLES := ["Swordman","Magician"]
const RANK_TINT := {"S":GOLD,"A":Color("ff9a5a"),"B":SKY,"C":MINT,"D":MUTE,"-":MUTE}
const POSES := [preload("res://characters/swordman/swordman.tres"),preload("res://characters/magician/magician.tres")]
const SHEETS := [preload("res://characters/swordman/swordman.png"),preload("res://characters/magician/magician.png")]
const FACES := [Rect2(134,74,118,118),Rect2(138,70,114,114)]
# Keyboard and gamepad label for each action.
const KEYS := {
	"light":["Z","X"], "heavy":["X","Y"], "special":["V","B"], "cast":["V","LB"], "burst":["B","RT"],
	"jump":["SPACE","A"], "dodge":["SHIFT","RB"], "pause":["ESC","START"], "accept":["Z","A"], "back":["X","B"],
}
const ARROWS := {"up":Vector2i.UP,"down":Vector2i.DOWN,"left":Vector2i.LEFT,"right":Vector2i.RIGHT}
const PAD_TINT := {"A":Color("3fae5a"),"B":Color("d8434e"),"X":Color("3b7fd6"),"Y":Color("d9a21b")}
const RECIPES := {
	"ember":[Vector2i(0,1),Vector2i(0,1),"light"],
	"lightning":[Vector2i(0,1),Vector2i(1,1),Vector2i(1,0),"light"],
	"frost":[Vector2i(0,1),Vector2i(0,1),"heavy"],
}
const SPELL_TINT := {"ember":Color("ff8a3c"),"lightning":Color("ffe25a"),"frost":Color("7fe3ff")}
var game

func measure(value: String, size: int, font: Font = BODY) -> float:
	return font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

# align: 0 left, 1 center, 2 right.
func text(value: String, x: float, y: float, size: int, color := PAPER, align := 0, outline := 0, font: Font = BODY):
	var point := Vector2(x-measure(value,size,font)*align*0.5,y)
	if outline:
		draw_string_outline(font,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline,Color(INK,color.a))
	draw_string(font,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func bold(value: String, x: float, y: float, size: int, color := PAPER, align := 0, outline := 0):
	text(value,x,y,size,color,align,outline,DISPLAY)

func panel(rect: Rect2, fill := INK, radius := 5):
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func shape(points: PackedVector2Array, fill: Color):
	draw_colored_polygon(points,fill)
	if fill.a == 1:
		points.append(points[0])
		draw_polyline(points,fill,1.2,true)

func slanted(rect: Rect2, slant: float) -> PackedVector2Array:
	return PackedVector2Array([rect.position+Vector2(slant,0),Vector2(rect.end.x+slant,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])

func slab(rect: Rect2, fill := INK, slant := 12.0, edge := Color.TRANSPARENT):
	if edge.a > 0:
		shape(slanted(rect.grow(2.5),slant),edge)
	shape(slanted(rect,slant),fill)

func gauge(x: float, y: float, length: float, height: float, ratio: float, color: Color, trail := 0.0):
	var slant := height*0.55
	shape(slanted(Rect2(x-3,y-3,length+6,height+6),slant+2),INK)
	shape(slanted(Rect2(x,y,length,height),slant),TRACK)
	for part in [[trail,Color("ffb45e")],[ratio,color]]:
		var width := length*clampf(part[0],0,1)
		if width >= 1:
			shape(slanted(Rect2(x,y,width,height),slant),part[1])
			if part[1] == color:
				shape(slanted(Rect2(x+slant*0.6,y,width,height*0.38),slant*0.4),Color(1,1,1,0.32))

func bar(x: float, y: float, length: float, height: float, ratio: float, color: Color):
	draw_rect(Rect2(x-2,y-2,length+4,height+4),INK)
	draw_rect(Rect2(x,y,length,height),TRACK)
	draw_rect(Rect2(x,y,length*clampf(ratio,0,1),height),color)

func chevron(center: Vector2, side: int, size: float, color: Color):
	shape(PackedVector2Array([center+Vector2(side*size*0.5,0),center+Vector2(-side*size*0.4,-size*0.6),center+Vector2(-side*size*0.4,size*0.6)]),color)

func arrow(center: Vector2, direction: Vector2i, size: float, color: Color):
	var along := Vector2(direction).normalized()*size*0.5
	var across := along.orthogonal()
	draw_line(center-along,center+along*0.2,color,size*0.26,true)
	shape(PackedVector2Array([center+along,center+across*0.85-along*0.05,center-across*0.85-along*0.05]),color)

func label(action: String) -> String:
	return KEYS[action][1 if game.pad else 0]

# Draws one key or direction icon and returns its width.
func cap(token, x: float, y: float, height: float, fade := 1.0, lit := false, paint := true) -> float:
	var name: String = "" if token is Vector2i else label(token)
	var size := int(height*0.58)
	var width := maxf(height,measure(name,size)+height*0.55)
	if not paint:
		return width
	var rect := Rect2(x,y-height/2,width,height)
	var round_pad: bool = game.pad and PAD_TINT.has(name)
	var face: Color = GOLD if lit else PAD_TINT[name] if round_pad else PAPER
	var ink := PAPER if round_pad and not lit else INK
	var radius := int(height/2) if game.pad and not token is Vector2i else 5
	panel(Rect2(rect.position+Vector2(-1.5,-1.5),rect.size+Vector2(3,5.5)),Color(INK,fade),radius+2)
	panel(rect,Color(face,fade),radius)
	if token is Vector2i:
		arrow(rect.get_center(),token,height*0.66,Color(ink,fade))
	else:
		text(name,rect.get_center().x,y+size*0.35,size,Color(ink,fade),1)
	return width

# Mixes key icons and words on one line. Direction names and actions become icons.
func inline(tokens: Array, x: float, y: float, size := 18, color := PAPER, align := 0, outline := 0, paint := true) -> float:
	if align:
		x -= inline(tokens,0,0,size,color,0,0,false)*align*0.5
	var start := x
	var height := size*1.4
	for token in tokens:
		if token is Vector2i or KEYS.has(token) or ARROWS.has(token):
			x += cap(ARROWS.get(token,token),x,y,height,1,false,paint)+5
		else:
			x += 4
			if paint:
				text(token,x,y+size*0.35,size,color,0,outline)
			x += measure(token,size)+16
	return x-start-(0 if tokens.is_empty() else 5)

func portrait(id: int, rect: Rect2, slant: float, tint := Color.WHITE):
	shape(slanted(rect.grow(4),slant),INK)
	shape(slanted(rect.grow(1.5),slant),PAPER)
	shape(slanted(rect,slant),ACCENTS[id])
	var face: Rect2 = FACES[id]
	face.size.y = face.size.x*rect.size.y/(rect.size.x+slant)
	var points := slanted(rect,slant)
	var uvs := PackedVector2Array()
	for point in points:
		var at := (point-rect.position)/Vector2(rect.size.x+slant,rect.size.y)
		uvs.append((face.position+at*face.size)/SHEETS[id].get_size())
	draw_colored_polygon(points,tint,uvs,SHEETS[id])

func figure(id: int, center: float, feet: float, scale: float):
	var frame: int = int(game.clock*POSES[id].get_animation_speed("idle"))%POSES[id].get_frame_count("idle")
	var corner := Vector2(center-[190,174][id]*scale,feet-337*scale)
	draw_texture_rect(POSES[id].get_frame_texture("idle",frame),Rect2(corner,Vector2.ONE*384*scale),false)

# progress: finished steps. alive: false once the entered steps rule this spell out.
func spell_card(id: String, rect: Rect2, progress := 0, alive := true, best := false, facing := 1):
	var cost: int = game.SPELL_COST[id]
	var short: bool = game.mode == "play" and game.sp < cost
	var fade := 0.28 if not alive else 0.6 if short else 1.0
	slab(rect,Color(INK,0.93 if alive else 0.7),10,Color(GOLD) if best and alive else Color.TRANSPARENT)
	shape(slanted(Rect2(rect.position,Vector2(8,rect.size.y)),10),Color(SPELL_TINT[id],fade))
	var middle := rect.get_center().y
	bold(id.to_upper(),rect.position.x+24,middle+7,20,Color(SPELL_TINT[id],fade))
	var x := rect.position.x+152
	for i in RECIPES[id].size():
		var step = RECIPES[id][i]
		if step is Vector2i:
			step.x *= facing
		x += cap(step,x,middle,27,fade,alive and i < progress)+6
	var price := "+12 SP" if cost == 0 else "%d SP" % cost
	text(price,rect.end.x-10,middle+6,17,Color(RED if short else MINT if cost == 0 else SKY,1.0 if short and alive else fade),2)
	if best and alive:
		slab(Rect2(rect.position+Vector2(20,-13),Vector2(50,16)),GOLD,5)
		bold("BEST",rect.position.x+47,rect.position.y,14,INK,1)
