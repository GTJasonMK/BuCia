extends Node
## 运行时补齐输入映射。项目设置里已经有按键时不会重复添加。


func _ready() -> void:
	_ensure("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_ensure("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_ensure("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_ensure("jump", [KEY_W], [JOY_BUTTON_A])
	_ensure("attack", [KEY_J], [JOY_BUTTON_X])
	_ensure("dash", [KEY_SPACE], [JOY_BUTTON_B])
	_ensure("spirit", [KEY_I], [JOY_BUTTON_Y])
	_ensure("spirit_next", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_ensure("skill_1", [KEY_1], [])
	_ensure("skill_2", [KEY_2], [])
	_ensure("skill_3", [KEY_3], [])
	_ensure("interact", [KEY_F], [JOY_BUTTON_RIGHT_SHOULDER])
	_force_interact_f()
	_force_keys("jump", [KEY_W])
	_force_keys("dash", [KEY_SPACE])
	_ensure("heal", [KEY_R], [])
	_ensure("map", [KEY_M], [JOY_BUTTON_BACK])
	_ensure("pause", [KEY_ESCAPE], [JOY_BUTTON_START])


func _ensure(action: String, keys: Array, buttons: Array, axis: int = -1, axis_value: float = 0.0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	if InputMap.action_get_events(action).size() > 0:
		return
	for keycode in keys:
		var key := InputEventKey.new()
		key.physical_keycode = keycode
		InputMap.action_add_event(action, key)
	for button in buttons:
		var joy := InputEventJoypadButton.new()
		joy.button_index = button
		InputMap.action_add_event(action, joy)
	if axis >= 0:
		var motion := InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = axis_value
		InputMap.action_add_event(action, motion)


func _force_interact_f() -> void:
	if not InputMap.has_action("interact"):
		return
	for ev in InputMap.action_get_events("interact"):
		if ev is InputEventKey and ev.physical_keycode == KEY_E:
			InputMap.action_erase_event("interact", ev)
	for ev in InputMap.action_get_events("interact"):
		if ev is InputEventKey and ev.physical_keycode == KEY_F:
			return
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	InputMap.action_add_event("interact", key)


func _force_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	for keycode in keys:
		var key := InputEventKey.new()
		key.physical_keycode = keycode
		InputMap.action_add_event(action, key)
