extends Node
## Registers the game's input actions at startup.
##
## Bindings live here so keyboard and gamepad are defined in one reviewable
## place. Any XInput / SDL gamepad Godot can see just works:
##   left stick or D-pad — move
##   A (bottom face button) — sting
##   B (right face button) — shield
##   Start — pause
##   X (left face button) — restart from pause or results
##   Y (top face button) — quit from a menu
##   Right bumper — graphics settings from a menu
##   Back / Select — toggle fullscreen

const DEADZONE := 0.25

const BINDINGS := {
	"move_left": {
		"keys": [KEY_A, KEY_LEFT],
		"axes": [[JOY_AXIS_LEFT_X, -1.0]],
		"buttons": [JOY_BUTTON_DPAD_LEFT],
	},
	"move_right": {
		"keys": [KEY_D, KEY_RIGHT],
		"axes": [[JOY_AXIS_LEFT_X, 1.0]],
		"buttons": [JOY_BUTTON_DPAD_RIGHT],
	},
	"move_up": {
		"keys": [KEY_W, KEY_UP],
		"axes": [[JOY_AXIS_LEFT_Y, -1.0]],
		"buttons": [JOY_BUTTON_DPAD_UP],
	},
	"move_down": {
		"keys": [KEY_S, KEY_DOWN],
		"axes": [[JOY_AXIS_LEFT_Y, 1.0]],
		"buttons": [JOY_BUTTON_DPAD_DOWN],
	},
	"fire": {
		"keys": [KEY_SPACE],
		"axes": [],
		"buttons": [JOY_BUTTON_A],
	},
	"shield": {
		"keys": [KEY_SHIFT],
		"axes": [],
		"buttons": [JOY_BUTTON_B],
	},
	"pause": {
		"keys": [KEY_ESCAPE],
		"axes": [],
		"buttons": [JOY_BUTTON_START],
	},
	"restart": {
		"keys": [KEY_R],
		"axes": [],
		"buttons": [JOY_BUTTON_X],
	},
	"quit": {
		"keys": [KEY_Q],
		"axes": [],
		"buttons": [JOY_BUTTON_Y],
	},
	"graphics": {
		"keys": [KEY_G],
		"axes": [],
		"buttons": [JOY_BUTTON_RIGHT_SHOULDER],
	},
	"ui_cancel": {
		"keys": [],
		"axes": [],
		"buttons": [JOY_BUTTON_B],
	},
	"ui_toggle_fullscreen": {
		"keys": [KEY_F11],
		"axes": [],
		"buttons": [JOY_BUTTON_BACK],
	},
}


func _ready() -> void:
	if Engine.is_embedded_in_editor():
		get_window().fullscreen_shortcut_enabled = false
	for action: String in BINDINGS:
		# Extend Godot's fullscreen action so its native Alt+Enter binding stays intact.
		if not InputMap.has_action(action):
			InputMap.add_action(action, DEADZONE)

		var b: Dictionary = BINDINGS[action]
		for k in b["keys"]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		for a in b["axes"]:
			var ev := InputEventJoypadMotion.new()
			ev.axis = a[0]
			ev.axis_value = a[1]
			InputMap.action_add_event(action, ev)
		for btn in b["buttons"]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = btn
			InputMap.action_add_event(action, ev)

	var keypad := InputEventKey.new()
	keypad.keycode = KEY_KP_ENTER
	keypad.alt_pressed = true
	InputMap.action_add_event("ui_toggle_fullscreen", keypad)


func toggle_fullscreen() -> void:
	# Route menu clicks through the same shortcut so all controls restore the same window.
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = "ui_toggle_fullscreen"
		event.pressed = down
		Input.parse_input_event(event)
