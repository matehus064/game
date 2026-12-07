extends Node
## Registra os controles por código (teclado + gamepad), assim o
## project.godot fica limpo e dá pra mexer nos botões num lugar só.


func _ready() -> void:
	_keys("move_left", [KEY_A, KEY_LEFT])
	_keys("move_right", [KEY_D, KEY_RIGHT])
	_keys("move_up", [KEY_W, KEY_UP])
	_keys("move_down", [KEY_S, KEY_DOWN])
	_keys("jump", [KEY_SPACE, KEY_Z, KEY_C])
	_keys("dash", [KEY_SHIFT, KEY_L])
	_keys("attack", [KEY_X, KEY_J])
	_keys("harpoon", [KEY_K, KEY_E])
	_keys("restart", [KEY_R])

	_button("jump", JOY_BUTTON_A)
	_button("attack", JOY_BUTTON_X)
	_button("dash", JOY_BUTTON_RIGHT_SHOULDER)
	_button("harpoon", JOY_BUTTON_Y)
	_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_button("move_up", JOY_BUTTON_DPAD_UP)
	_button("move_down", JOY_BUTTON_DPAD_DOWN)
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)


func _keys(action: String, keys: Array) -> void:
	_ensure(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		InputMap.action_add_event(action, e)


func _button(action: String, button: JoyButton) -> void:
	_ensure(action)
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)


func _axis(action: String, axis: JoyAxis, value: float) -> void:
	_ensure(action)
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(action, e)
