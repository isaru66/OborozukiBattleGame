extends RefCounted

# Plays the fox fairly: reads the same warnings the player sees, then punishes openings.
static func inputs(game) -> Dictionary:
	var hero = game.hero
	var fox = game.enemies[0]
	var duel = fox.duel
	var x: float = hero.position.x
	var gap: float = fox.position.x-x
	var grounded: bool = hero.position.y == game.FLOOR_Y
	var actions := []
	var axis := 0.0
	if game.surge.meter >= 100 and grounded and hero.state == "idle" and not duel.hidden(fox):
		return {"actions":["burst"],"x":0.0}
	for h in game.hazards:
		if h.type == "blade" and (h.x-x)*h.vx < 0:
			# Ticks until contact, counting the warning before launch.
			var wait: float = h.delay+(absf(h.x-x)-40)/11.0
			if not h.high and wait < 9 and grounded:
				return {"actions":["jump"],"x":0.0}
			if h.high and wait < 34:
				return {"actions":[],"x":0.0}
		if h.delay > 0:
			continue
		var closing: bool = (h.x-x)*h.vx < 0
		var away := absf(h.x-x)
		if h.type == "ring" and closing and away < 95 and grounded:
			return {"actions":["jump"],"x":0.0}
		if h.type == "flame" and closing:
			if away < 78 and grounded and hero.cooldown == 0 and (h.x-x)*hero.facing > 0:
				return {"actions":["dodge"],"x":0.0}
			if away < 118 and grounded and (hero.cooldown > 0 or (h.x-x)*hero.facing < 0):
				return {"actions":["jump"],"x":0.0}
	match fox.state:
		"crouch","pounce","slam_ready","leap":
			if absf(x-duel.goal) < 210:
				axis = -signf(gap) if gap else 1.0
				if (axis > 0 and hero.lane.y-duel.goal < 230) or (axis < 0 and duel.goal-hero.lane.x < 230):
					axis = -axis
			return {"actions":actions,"x":axis}
		"claw_ready","claw_again":
			if fox.duration-fox.age <= 3:
				actions.append("dodge")
			elif absf(gap) > 10 and signf(gap) != hero.facing:
				axis = signf(gap)
			return {"actions":actions,"x":axis}
		"sweep_ready":
			if fox.duration-fox.age <= 6:
				actions.append("jump")
			return {"actions":actions,"x":0.0}
		"sweep": return {"actions":actions,"x":0.0}
		"unseen":
			axis = -signf(gap)
			if (axis > 0 and hero.lane.y-fox.position.x < 320) or (axis < 0 and fox.position.x-hero.lane.x < 320):
				axis = -axis
			return {"actions":actions,"x":axis}
		"foxfire":
			if absf(gap) < 260:
				axis = -signf(gap)
				if (axis > 0 and hero.lane.y-x < 90) or (axis < 0 and x-hero.lane.x < 90):
					axis = 0.0
			elif signf(gap) != hero.facing:
				axis = signf(gap)
			if axis == 0.0 and signf(gap) != hero.facing:
				axis = signf(gap)
			return {"actions":actions,"x":axis}
		"beam":
			axis = hero.facing
			if (hero.lane.y-x if axis > 0 else x-hero.lane.x) < 100:
				axis = -axis
			return {"actions":actions,"x":axis}
	if duel.hidden(fox):
		return {"actions":actions,"x":0.0}
	if absf(gap) > 95 or signf(gap) != hero.facing:
		axis = signf(gap)
	if absf(gap) < 150 and signf(gap) == hero.facing and game.ticks%6 == 0:
		actions.append("heavy")
	return {"actions":actions,"x":axis}
