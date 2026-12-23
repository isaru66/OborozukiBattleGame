extends Resource

var pose: String
var startup: int
var active: int
var duration: int
var damage: int
var reach: int
var push: int
var lift: int

func _init(animation: String, windup: int, frames: int, total: int, power: int, distance: int, horizontal: int, vertical: int):
	pose = animation
	startup = windup
	active = frames
	duration = total
	damage = power
	reach = distance
	push = horizontal
	lift = vertical
