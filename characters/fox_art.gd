extends Node2D
# Draws the fox boss. Tails are a separate swaying layer, so each form's count is exact.

const Frames := preload("res://characters/fox_frames.gd")
const BODIES := [preload("res://characters/fox3.webp"),preload("res://characters/fox6.webp"),preload("res://characters/woman.webp")]
const SLEEP := preload("res://characters/fox_sleep.png")
const TAILS := preload("res://characters/tails.png")
const COUNT := [3,6,9]
const SPREAD := [1.25,2.0,3.1]
const LEAN := [-0.72,-0.72,-0.3]
const SIZE := [0.62,0.64,0.7]
var form := 0
var clip := "idle"
var frame := 0
var facing := 1
var clock := 0.0
var droop := 0.0
var whirl := -1.0
var sleeping := false
# Tails lag behind her: x while running, y while leaping and landing.
var trail := Vector2.ZERO
var last := Vector2.INF

func show_pose(pose: Array, side: int, time: float, asleep := false):
	form = pose[0]
	clip = pose[1]
	frame = pose[2]
	droop = pose[3]
	whirl = pose[4]
	facing = side
	clock = time
	sleeping = asleep
	var moved := global_position-last
	last = global_position
	if moved.length() < 40:
		trail = trail.lerp(moved,0.18)
	queue_redraw()

func _draw():
	if sleeping:
		draw_set_transform(Vector2.ZERO,0,Vector2(facing,1)*0.5)
		draw_texture(SLEEP,Vector2(-SLEEP.get_width()*0.5,-SLEEP.get_height()))
		return
	var human := int(form == 2)
	var size: float = SIZE[form]
	var count: int = COUNT[form]
	var root: Vector2 = Frames.ROOTS[human][clip][frame]*size*Vector2(facing,1)
	var pull := clampf(trail.x*facing*0.055-trail.y*0.04,-0.45,0.45)
	# Paint outer tails first so the fan overlaps toward the middle.
	var order := range(count)
	var middle := (count-1)*0.5
	order.sort_custom(func(a,b): return absf(a-middle) > absf(b-middle))
	for i in order:
		var part: float = i/float(count-1)-0.5
		var angle: float = LEAN[form]+part*SPREAD[form]*(1-0.4*absf(pull))-pull+0.07*sin(clock*2.6+i*0.8)
		angle = lerpf(angle,-1.75+part*0.7,droop)
		var stretch := Vector2(facing,1)
		if whirl >= 0:
			angle = i*TAU/count+whirl*TAU*1.5
			stretch *= Vector2(1.5,0.5)
		var spot := Transform2D(0,stretch,0,root)
		draw_set_transform_matrix(spot*Transform2D(angle,Vector2.ONE*0.3*(1.0-0.12*absf(part)),0,Vector2.ZERO))
		draw_texture_rect_region(TAILS,Rect2(-85,-438,170,450),Rect2(170*form,0,170,450))
	draw_set_transform(Vector2.ZERO,0,Vector2(facing,1)*size/Frames.STORED)
	var cell: Vector2 = Frames.CELLS[human]
	var rows: Array = Frames.WOMAN_ROWS if human else Frames.FOX_ROWS
	draw_texture_rect_region(BODIES[form],Rect2(-cell.x*0.5,-Frames.FOOT,cell.x,cell.y),Rect2(Vector2(frame,rows.find(clip))*cell,cell))
