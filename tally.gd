extends RefCounted

# Scores one stage. Retries keep the same tally so a checkpoint cannot erase mistakes.
const GRADES := [[110,"S","MOONLIT LEGEND"],[75,"A","AMAZING"],[45,"B","BRILLIANT"],[20,"C","COOL"]]
const RANKS := ["D","C","B","A","S"]
const PAR := [40, 80, 130]
const COMBO_GOAL := [8, 12, 15]
const VARIETY := [1.0, 0.9, 0.6, 0.4, 0.25, 0.2, 0.2]

var ticks := 0
var score := 0
var best_combo := 0
var hurts := 0
var retries := 0
var meter := 0.0
var weight := 1.0
var recent := []
var weights := 0.0
var attacks := 0

func use(move: String):
	weight = VARIETY[recent.count(move)]
	recent.append(move)
	if recent.size() > 6:
		recent.pop_front()
	weights += weight
	attacks += 1

func land(damage: int, combo: int):
	score += int(damage * 10 * weight * (1.0 + 0.05 * mini(combo,20)))
	meter = minf(140, meter + damage * weight * 0.9)
	best_combo = maxi(best_combo,combo)

func struck():
	hurts += 1
	meter *= 0.4

func tick():
	ticks += 1
	meter = maxf(0, meter - 0.22)

func grade() -> Array:
	for entry in GRADES:
		if meter >= entry[0]:
			return entry
	return []

func finish(stage: int, scale: float) -> Dictionary:
	var seconds := ticks / 60.0
	var par: float = PAR[stage]
	var points := 30.0 * clampf((par*3-seconds)/(par*2),0,1)
	points += maxf(0,30 - 6*hurts)
	points += 20.0 * minf(1,best_combo/float(COMBO_GOAL[stage]))
	points += 20.0 * clampf((weights/maxi(1,attacks)-0.25)/0.45,0,1)
	points -= 12 * retries
	var rank := 0
	for bound in [40,55,70,85]:
		if points >= bound:
			rank += 1
	var total := score + int(maxf(0,par*2-seconds)*20) + (1000 if hurts == 0 and retries == 0 else 0)
	return {"time":ticks,"score":int(total*scale),"combo":best_combo,"hurts":hurts,"rank":rank}
