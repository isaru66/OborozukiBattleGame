extends Node2D

const VALLEY := preload("res://stages/valley.webp")
const GROVE := preload("res://stages/grove.webp")
const TRACK := preload("res://stages/track.webp")
const FLOWERS := preload("res://stages/flowers.webp")

var scroll := 0.0:
	set(value):
		if scroll != value:
			scroll = value
			queue_redraw()

func _draw():
	draw_texture_rect(VALLEY, Rect2(roundf(scroll * 0.8), 0, 1792, 720), false)
	draw_texture(GROVE, Vector2(roundf(scroll * 0.2), 0))
	draw_texture(TRACK, Vector2(0, 534))
	for x in [35, 530, 1170, 1640, 1990, 2530, 2930, 3310, 3890, 4190]:
		draw_texture_rect(FLOWERS, Rect2(x - roundf(scroll * 0.15), 676, 180, 90), false)
