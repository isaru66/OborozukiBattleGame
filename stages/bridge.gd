extends Node2D

const RIVER := preload("res://stages/river.webp")
const MILL := preload("res://stages/mill.webp")
const SAILS := preload("res://stages/sails.webp")
const DECK := preload("res://stages/deck.webp")
var scroll := 0.0
var clock := 0.0

func _draw():
	var bank := roundf(scroll * 0.76)
	draw_texture_rect(RIVER,Rect2(bank,0,1900,650),false)
	for i in 20:
		var y := 459 + i*5
		var drift := 5*sin(clock*2+i*0.42)
		draw_texture_rect_region(RIVER,Rect2(bank-12+drift,y,1924,5),Rect2(0,y*793.0/650,1983,6.1))
	var hub := Vector2(2290+roundf(scroll*0.2),237)
	draw_texture_rect(MILL,Rect2(hub-Vector2(171,153),Vector2(358,418)),false)
	draw_set_transform(hub,clock*0.39)
	draw_texture_rect(SAILS,Rect2(-177,-177,354,354),false)
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		draw_texture_rect(DECK,Rect2(i*1280,512,1280,374),false)
	for i in 12:
		var pos := Vector2(scroll+fposmod(i*317+clock*73-scroll*1.2,1340)-30,
			150+fposmod(i*97+clock*30,385)+12*sin(clock*3+i))
		draw_set_transform(pos,clock*2+i,Vector2(1,0.42))
		draw_circle(Vector2.ZERO,7,Color("bad64c"))
