extends SceneTree

## 把当前引擎版本能识别的输入映射写进 project.godot。
## godot --headless --path . -s res://tools/bake_input_map.gd


func _init() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("jump", [KEY_W], [JOY_BUTTON_A])
	_bind("attack", [KEY_J], [JOY_BUTTON_X])
	_bind("dash", [KEY_SPACE], [JOY_BUTTON_B])
	_bind("spirit", [KEY_I], [JOY_BUTTON_Y])
	_bind("spirit_next", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("interact", [KEY_F], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("map", [KEY_M], [JOY_BUTTON_BACK])
	_bind("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	var err := ProjectSettings.save()
	print("BAKE ", err)
	quit()


func _bind(action: String, keys: Array, buttons: Array, axis: int = -1, axis_value: float = 0.0) -> void:
	var events: Array[InputEvent] = []
	for keycode in keys:
		var key := InputEventKey.new()
		key.physical_keycode = keycode
		events.append(key)
	for button in buttons:
		var joy := InputEventJoypadButton.new()
		joy.button_index = button
		events.append(joy)
	if axis >= 0:
		var motion := InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = axis_value
		events.append(motion)
	ProjectSettings.set_setting("input/%s" % action, {
		"deadzone": 0.25,
		"events": events,
	})
