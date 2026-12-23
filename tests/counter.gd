extends RefCounted

# Step clear of the locked target, turn back and time one attack per pass.
static func inputs(game, jump: bool) -> Dictionary:
	var queen = game.enemies[0]
	var axis := 0.0
	var actions := []
	if queen.state == "hover" and absf(game.hero.position.x-3200)>8:
		axis = signf(3200-game.hero.position.x)
	elif queen.state in ["aim","lance"]:
		# Step just past the impact, or back under her when the lane ends there.
		var impact: float = queen.position.x+queen.facing*game.lance_reach(queen)
		var room: float = queen.lane.y-impact if queen.facing > 0 else impact-queen.lane.x
		if absf(game.hero.position.x-impact) < (90 if room > 170 else 260):
			axis = queen.facing if room > 170 else -queen.facing
	elif queen.state == "mark":
		var side := 1 if queen.dive_origin.x < queen.destination.x else -1
		if queen.destination.x < queen.lane.x+210 or queen.destination.x > queen.lane.y-210:
			side = 1 if queen.destination.x < 3200 else -1
		var offset: float = (game.hero.position.x-queen.destination.x)*side
		if offset < 112:
			axis = side
		elif game.hero.facing == side:
			axis = -side
	elif queen.state == "dive":
		if jump and queen.age == 2:
			actions.append("jump")
		if queen.age == (11 if jump else 20):
			actions.append("heavy")
	return {"actions":actions,"x":axis}
