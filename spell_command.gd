extends RefCounted

const TOTAL := 1500000
const STEP := 250000
enum Phase { WAIT, DOWN, RELEASED, DIAGONAL, FORWARD, DOUBLE }
var phase := Phase.WAIT
var facing: int
var total_end: int
var step_end: int
var remaining := TOTAL
var failure := ""

func _init(start: int, direction: int):
	facing = direction
	total_end = start + TOTAL
	step_end = total_end

func resume(delay: int):
	total_end += delay
	step_end += delay

func update(events: Array, now: int) -> String:
	var result := advance(events,now)
	if result == "cancel" and failure == "":
		failure = "WRONG INPUT"
	return result

func advance(events: Array, now: int) -> String:
	for event in events:
		if event.time > mini(total_end,step_end):
			failure = "TOO SLOW"
			return "cancel"
		if event.action in ["light","heavy"]:
			if phase == Phase.DOUBLE:
				return "ember" if event.action == "light" else "frost"
			if phase == Phase.FORWARD and event.action == "light":
				return "lightning"
			return "cancel"
		if event.action != "direction":
			return "cancel"
		var dir: Vector2i = event.dir
		if dir == Vector2i.ZERO:
			if phase == Phase.DOWN:
				phase = Phase.RELEASED
			elif phase != Phase.WAIT:
				return "cancel"
			continue
		if phase == Phase.WAIT and dir == Vector2i.DOWN:
			phase = Phase.DOWN
		elif phase == Phase.RELEASED and dir == Vector2i.DOWN:
			phase = Phase.DOUBLE
		elif phase == Phase.DOWN and dir == Vector2i(facing,1):
			phase = Phase.DIAGONAL
		elif phase == Phase.DIAGONAL and dir == Vector2i(facing,0):
			phase = Phase.FORWARD
		else:
			return "cancel"
		step_end = event.time + STEP
	remaining = mini(total_end,step_end) - now
	if remaining < 0:
		failure = "TOO SLOW"
		return "cancel"
	return ""
