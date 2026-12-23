extends RefCounted

const HEROES := ["swordman", "magician"]
const STATS := ["vigor", "power", "focus"]
const MAX_LEVEL := 10
const STAT_CAP := 5
const CARDS := {
	"beetle": ["Beetle", "Take 12% less damage"],
	"moth": ["Moth", "Dodge recharges 30% sooner"],
	"diver": ["Hawk Moth", "20% more damage in midair"],
	"queen": ["Moth Queen", "Every 10th combo hit heals 2 HP"],
	"fox": ["Nine-Tail", "Burst fills 30% faster"],
}
const DIFFICULTIES := ["Easy", "Normal", "Hard"]
const ENEMY_HP := [0.8, 1.0, 1.3]
const ENEMY_DAMAGE := [0.65, 1.0, 1.4]
const SCORE_SCALE := [0.8, 1.0, 1.3]

var heroes := {}
var cards := []
var bests := {}
var difficulty := 1
var music := 6
var effects := 8
var shake := true
var progress_path := ""
var settings_path := ""
var notice := ""

func _init():
	reset()

func reset():
	cards = []
	bests = {}
	for id in HEROES:
		heroes[id] = {"xp":0, "vigor":0, "power":0, "focus":0, "cards":["",""]}

static func needed(level: int) -> int:
	return 60 + 30 * (level - 1)

# Returns the level, XP earned within it and XP needed for the next one.
func standing(hero: int) -> Array:
	var left: int = heroes[HEROES[hero]].xp
	var level := 1
	while level < MAX_LEVEL and left >= needed(level):
		left -= needed(level)
		level += 1
	return [level, left, needed(level)]

func level(hero: int) -> int:
	return standing(hero)[0]

func points_left(hero: int) -> int:
	var sheet: Dictionary = heroes[HEROES[hero]]
	return level(hero) - 1 - sheet.vigor - sheet.power - sheet.focus

func add_xp(hero: int, amount: int) -> bool:
	var before := level(hero)
	if before < MAX_LEVEL:
		heroes[HEROES[hero]].xp += amount
	return level(hero) > before

func change_stat(hero: int, stat: String, change: int) -> bool:
	var sheet: Dictionary = heroes[HEROES[hero]]
	var next: int = sheet[stat] + change
	if next < 0 or next > STAT_CAP or change > points_left(hero):
		return false
	sheet[stat] = next
	return true

func equip(hero: int, slot: int, change: int) -> bool:
	var worn: Array = heroes[HEROES[hero]].cards
	var choices := [""]
	for id in CARDS:
		if cards.has(id) and worn[1-slot] != id:
			choices.append(id)
	if choices.size() == 1:
		return false
	worn[slot] = choices[wrapi(choices.find(worn[slot]) + change, 0, choices.size())]
	return true

func wears(hero: int, card: String) -> bool:
	return heroes[HEROES[hero]].cards.has(card)

func add_card(id: String) -> bool:
	if cards.has(id):
		return false
	cards.append(id)
	return true

func max_hp(hero: int) -> int:
	return 100 + 6 * heroes[HEROES[hero]].vigor

func attack_scale(hero: int, airborne: bool) -> float:
	return (1.0 + 0.03 * heroes[HEROES[hero]].power) * (1.2 if airborne and wears(hero,"diver") else 1.0)

func focus_scale(hero: int) -> float:
	return 1.0 + 0.08 * heroes[HEROES[hero]].focus

func best_key(stage: int, hero: int) -> String:
	return "%d/%s/%s" % [stage, HEROES[hero], DIFFICULTIES[difficulty].to_lower()]

# Stores improved values and returns the names of the records that were beaten.
func record(key: String, result: Dictionary) -> Array:
	var old: Dictionary = bests.get(key,{})
	var beaten := []
	for id in ["score","combo","rank"]:
		if not old.has(id) or result[id] > old[id]:
			beaten.append(id)
	if not old.has("time") or result.time < old.time:
		beaten.append("time")
	var next := old.duplicate()
	for id in beaten:
		next[id] = result[id]
	bests[key] = next
	return beaten

func locate(profile: String):
	progress_path = profile.get_basename() + "-progress.json"
	settings_path = profile.get_basename() + "-settings.json"

func load_all():
	notice = ""
	var data = read(settings_path)
	if data is Dictionary:
		difficulty = clampi(whole(data.get("difficulty"),1),0,2)
		music = clampi(whole(data.get("music"),6),0,10)
		effects = clampi(whole(data.get("effects"),8),0,10)
		shake = data.get("shake",true) != false
	if not FileAccess.file_exists(progress_path):
		return
	data = read(progress_path)
	if data is Dictionary and restore(data):
		return
	reset()
	var kept := progress_path.get_basename() + "-damaged.json"
	DirAccess.rename_absolute(progress_path,kept)
	notice = "Hero progress was damaged. It was set aside and a fresh one started."

static func read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null

static func whole(value, fallback := -1) -> int:
	return int(value) if (value is float or value is int) and is_finite(value) else fallback

func restore(data: Dictionary) -> bool:
	var version := whole(data.get("version"))
	if version not in [1,2] or not data.get("heroes") is Dictionary \
			or not data.get("cards") is Array or not data.get("bests") is Dictionary:
		return false
	reset()
	# Version 1 had another final boss: keep its card as the new one, drop its records.
	var renamed := {"bell":"fox"} if version == 1 else {}
	for id in data.cards:
		id = renamed.get(id,id)
		if not id is String or not CARDS.has(id):
			return false
		add_card(id)
	for i in HEROES.size():
		var saved = data.heroes.get(HEROES[i])
		if not saved is Dictionary or whole(saved.get("xp")) < 0 or not saved.get("cards") is Array or saved.cards.size() != 2:
			return false
		var sheet: Dictionary = heroes[HEROES[i]]
		sheet.xp = whole(saved.xp)
		for stat in STATS:
			sheet[stat] = whole(saved.get(stat))
			if sheet[stat] < 0 or sheet[stat] > STAT_CAP:
				return false
		if points_left(i) < 0:
			return false
		for slot in 2:
			var id = renamed.get(saved.cards[slot],saved.cards[slot])
			if not id is String or (id != "" and (not cards.has(id) or sheet.cards.has(id))):
				return false
			sheet.cards[slot] = id
	for key in data.bests:
		if version == 1 and str(key).begins_with("2/"):
			continue
		var entry = data.bests[key]
		if not entry is Dictionary:
			return false
		var clean := {}
		for id in ["score","combo","rank","time"]:
			if entry.has(id):
				if whole(entry[id]) < 0:
					return false
				clean[id] = whole(entry[id])
		bests[key] = clean
	return true

func save_settings() -> bool:
	return write(settings_path,{"version":1,"difficulty":difficulty,"music":music,"effects":effects,"shake":shake})

func save_progress() -> bool:
	return write(progress_path,{"version":2,"heroes":heroes,"cards":cards,"bests":bests})

static func write(path: String, data) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var result := file.get_error()
	file.close()
	return result == OK and DirAccess.rename_absolute(temp,path) == OK
