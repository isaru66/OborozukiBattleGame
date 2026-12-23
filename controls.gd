extends RefCounted

const BINDINGS = {
	"left": [KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1],
	"right": [KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1],
	"up": [KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1],
	"down": [KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1],
	"jump": [KEY_SPACE, JOY_BUTTON_A],
	"light": [KEY_Z, JOY_BUTTON_X],
	"heavy": [KEY_X, JOY_BUTTON_Y],
	# V is the special key: Swordman spins with "ring", Magician uses "cast".
	"ring": [KEY_V, JOY_BUTTON_B],
	"cast": [KEY_V, JOY_BUTTON_LEFT_SHOULDER],
	"dodge": [KEY_SHIFT, JOY_BUTTON_RIGHT_SHOULDER],
	"burst": [KEY_B, JOY_BUTTON_INVALID, JOY_AXIS_TRIGGER_RIGHT, 1],
	"pause_game": [KEY_ESCAPE, JOY_BUTTON_START],
	"accept": [KEY_Z, JOY_BUTTON_A],
	"back": [KEY_X, JOY_BUTTON_B],
}

func _init():
	for action in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.45)
		var binding = BINDINGS[action]
		var key := InputEventKey.new()
		key.keycode = binding[0]
		InputMap.action_add_event(action, key)
		if binding[1] != JOY_BUTTON_INVALID:
			var button := InputEventJoypadButton.new()
			button.button_index = binding[1]
			InputMap.action_add_event(action, button)
		if binding.size() == 4:
			var axis := InputEventJoypadMotion.new()
			axis.axis = binding[2]
			axis.axis_value = binding[3]
			InputMap.action_add_event(action, axis)

var edges := []
var last_direction := Vector2i.ZERO

func capture(event: InputEvent):
	if event.is_echo():
		return
	var now := Time.get_ticks_usec()
	var dir := Vector2i(int(Input.is_action_pressed("right"))-int(Input.is_action_pressed("left")),
		int(Input.is_action_pressed("down"))-int(Input.is_action_pressed("up")))
	if dir != last_direction:
		last_direction = dir
		edges.append({"time":now,"action":"direction","dir":dir})
	for action in ["cast","light","heavy","jump","dodge"]:
		if event.is_action_pressed(action):
			edges.append({"time":now,"action":action})

func sample() -> Dictionary:
	var input := {"x": Input.get_axis("left", "right")}
	input.edges = edges
	input.now = Time.get_ticks_usec()
	edges = []
	for action in BINDINGS:
		input[action] = Input.is_action_pressed(action) if action in ["up","down"] else Input.is_action_just_pressed(action)
	input.confirm = input.jump or input.accept or Input.is_action_just_pressed("ui_accept")
	input.back = input.back or input.pause_game
	return input
