class_name InputSetup
extends RefCounted

static func ensure() -> void:
	_keys("move_left", [KEY_A, KEY_LEFT])
	_keys("move_right", [KEY_D, KEY_RIGHT])
	_keys("move_up", [KEY_W, KEY_UP])
	_keys("move_down", [KEY_S, KEY_DOWN])
	_keys("fire", [KEY_SPACE])
	_keys("reload", [KEY_R])
	var has_mouse := false
	for event in InputMap.action_get_events("fire"):
		if event is InputEventMouseButton:
			has_mouse = true
			break
	if not has_mouse:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", mouse)


static func _keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var existing := {}
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			existing[event.physical_keycode] = true
	for key in keys:
		if existing.has(key):
			continue
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
