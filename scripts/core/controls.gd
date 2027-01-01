extends Node
## Turns every device into the same few named actions, and remembers which
## device was touched last so the prompts can match it.
##
## Actions are named by meaning. Godot reports face buttons by position, so on
## Nintendo pads, where "A" is on the right, confirm and back swap places.

signal acted(action: StringName)
signal device_changed
## The pad in use was unplugged or fell asleep.
signal pad_lost

enum Family { TOUCH, MOUSE, KEYS, XBOX, PLAYSTATION, NINTENDO }

const PADS: Array[Family] = [Family.XBOX, Family.PLAYSTATION, Family.NINTENDO]
const VENDORS := {0x045e: Family.XBOX, 0x054c: Family.PLAYSTATION, 0x057e: Family.NINTENDO}
const NAMES := {
	Family.PLAYSTATION: ["dualshock", "dualsense", "playstation", "ps3", "ps4", "ps5", "sony"],
	Family.NINTENDO: ["nintendo", "switch", "joy-con", "joycon", "pro controller"],
}
const KEYS := {
	KEY_UP: &"up", KEY_DOWN: &"down", KEY_LEFT: &"left", KEY_RIGHT: &"right",
	KEY_W: &"up", KEY_S: &"down", KEY_A: &"left", KEY_D: &"right",
	KEY_ENTER: &"confirm", KEY_KP_ENTER: &"confirm", KEY_SPACE: &"confirm",
	KEY_ESCAPE: &"back", KEY_BACKSPACE: &"back", KEY_Z: &"undo", KEY_H: &"hint",
	KEY_Q: &"prev", KEY_E: &"next", KEY_R: &"main", KEY_X: &"side", KEY_TAB: &"look", KEY_T: &"tool",
	KEY_0: &"center", KEY_KP_0: &"center", KEY_HOME: &"center",
}
const BUTTONS := {
	JOY_BUTTON_A: &"confirm", JOY_BUTTON_B: &"back", JOY_BUTTON_X: &"undo", JOY_BUTTON_Y: &"tool",
	JOY_BUTTON_LEFT_SHOULDER: &"prev", JOY_BUTTON_RIGHT_SHOULDER: &"next",
	JOY_BUTTON_RIGHT_STICK: &"center", JOY_BUTTON_START: &"menu", JOY_BUTTON_BACK: &"look",
	JOY_BUTTON_DPAD_UP: &"up", JOY_BUTTON_DPAD_DOWN: &"down",
	JOY_BUTTON_DPAD_LEFT: &"left", JOY_BUTTON_DPAD_RIGHT: &"right",
}
const LOOKS := {KEY_EQUAL: Vector2.UP, KEY_KP_ADD: Vector2.UP, KEY_MINUS: Vector2.DOWN, KEY_KP_SUBTRACT: Vector2.DOWN, KEY_COMMA: Vector2.LEFT, KEY_PERIOD: Vector2.RIGHT}
const TRIGGERS := {JOY_AXIS_TRIGGER_RIGHT: &"main", JOY_AXIS_TRIGGER_LEFT: &"side"}
## PlayStation pads from before the DualSense, whose symbols are in color.
const CLASSIC := [0x05c4, 0x09cc, 0x0ba0, 0x0268]
const DIRECTIONS := {
	&"up": Vector2i.UP, &"down": Vector2i.DOWN, &"left": Vector2i.LEFT, &"right": Vector2i.RIGHT,
}
const STICK_ON := 0.55
const FULL_PULL := 0.9
const STICK_OFF := 0.35
const FIRST_REPEAT := 0.38
const NEXT_REPEAT := 0.13

var family := Family.TOUCH if OS.has_feature("mobile") else Family.MOUSE
## Forces one style of prompt, for pads that hide what they are. -1 is automatic.
var forced := -1:
	set(value):
		forced = value
		if family in PADS:
			_use(family_of(_pad), _pad)
			device_changed.emit()

## Named actions whose button is down right now, for the ones that can be held.
var down := {}
## How far along a held confirm button is, from 0 to 1, for its prompt to show.
var holding := 0.0
## The pad in hand is a PlayStation one with colored symbols.
var classic := false

var _pad := -1
var _held: StringName = &""
var _wait := 0.0
var _stick := {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# Everything goes through this script, so the engine's own menu keys would
	# press things twice.
	for action in InputMap.get_actions():
		if action.begins_with("ui_"):
			InputMap.action_erase_events(action)
	Input.joy_connection_changed.connect(_pad_changed)


func uses_pad() -> bool:
	return family in PADS


## True when the player steers a highlight instead of pointing.
func steers() -> bool:
	return family == Family.KEYS or uses_pad()


## Which way the player is leaning on the stick, arrows or D-pad right now, for
## things that glide instead of stepping.
func leaning() -> Vector2:
	var way := Vector2.ZERO
	if uses_pad():
		way = Vector2(Input.get_joy_axis(_pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(_pad, JOY_AXIS_LEFT_Y))
		way = Vector2.ZERO if way.length() < 0.2 else way
		way += Vector2(int(Input.is_joy_button_pressed(_pad, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(_pad, JOY_BUTTON_DPAD_LEFT)),
			int(Input.is_joy_button_pressed(_pad, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(_pad, JOY_BUTTON_DPAD_UP)))
	else:
		for key: Key in KEYS:
			if DIRECTIONS.has(KEYS[key]) and Input.is_physical_key_pressed(key):
				way += Vector2(DIRECTIONS[KEYS[key]])
	return way.limit_length()


## Which way the player is looking: across turns the set, and up comes closer.
func looking() -> Vector2:
	var way := Vector2.ZERO
	if uses_pad():
		way = Vector2(Input.get_joy_axis(_pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(_pad, JOY_AXIS_RIGHT_Y))
		if absf(way.y) < absf(way.x) * 0.45: # Nobody turns perfectly level.
			way.y = 0.0
		elif absf(way.x) < absf(way.y) * 0.45:
			way.x = 0.0
		way = Vector2.ZERO if way.length() < 0.2 else way * way.length()
	for key: Key in LOOKS:
		if Input.is_physical_key_pressed(key):
			way += LOOKS[key]
	return way.limit_length()


func family_of(pad: int) -> Family:
	if forced >= 0:
		return forced as Family
	return identify(Input.get_joy_name(pad), Input.get_joy_info(pad))


## Works out who made a pad, first from its vendor number, then from its name.
## Unknown pads get Xbox prompts, the layout most of them copy.
static func identify(pad_name: String, info := {}) -> Family:
	var vendor := int(info.get("vendor_id", 0))
	if VENDORS.has(vendor):
		return VENDORS[vendor]
	var words := (pad_name + " " + String(info.get("raw_name", ""))).to_lower()
	for maker: Family in NAMES:
		for word: String in NAMES[maker]:
			if word in words:
				return maker
	return Family.XBOX


## True for pads known to have colored symbols. Any doubt means one color.
static func is_classic(pad_name: String, info := {}) -> bool:
	var words := (pad_name + " " + String(info.get("raw_name", ""))).to_lower()
	return int(info.get("product_id", 0)) in CLASSIC or "ps4" in words or "ps3" in words or "dualshock" in words


## The named action for a face button, shoulder or D-pad press.
static func action_of(button: JoyButton, maker: Family) -> StringName:
	if maker == Family.PLAYSTATION: # Create and Share belong to the console.
		if button == JOY_BUTTON_BACK:
			return &""
		if button == JOY_BUTTON_TOUCHPAD:
			return &"look"
	if maker == Family.NINTENDO:
		if button == JOY_BUTTON_A:
			return &"back"
		if button == JOY_BUTTON_B:
			return &"confirm"
	return BUTTONS.get(button, &"")


func buzz(strength := 0.4, seconds := 0.12) -> void:
	if uses_pad():
		Input.start_joy_vibration(_pad, strength * 0.6, strength, seconds)
	elif family == Family.TOUCH and OS.has_feature("mobile"):
		Input.vibrate_handheld(int(seconds * 250.0), strength)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_use(Family.TOUCH)
	elif event is InputEventMouse:
		# A finger also sends pretend mouse events, which don't count. Neither do
		# tiny bumps of the desk while someone is holding a pad.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event is InputEventMouseButton or (event as InputEventMouseMotion).relative.length() > 3.0:
			_use(Family.MOUSE)
	elif event is InputEventKey:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if KEYS.has(key) and not event.echo:
			_use(Family.KEYS)
			_press(KEYS[key], event.pressed)
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		_use(family_of(event.device), event.device)
		_press(action_of(event.button_index, family), event.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion:
		_tilt(event)


func _process(delta: float) -> void:
	if _held == &"":
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = NEXT_REPEAT
		acted.emit(_held)


func _tilt(event: InputEventJoypadMotion) -> void:
	if TRIGGERS.has(event.axis):
		_pull(event)
		return
	if event.axis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		if absf(event.axis_value) >= STICK_ON:
			_use(family_of(event.device), event.device)
		return
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	var key := [event.device, event.axis]
	var was: int = _stick.get(key, 0)
	var now := was
	if absf(event.axis_value) >= STICK_ON:
		now = int(signf(event.axis_value))
	elif absf(event.axis_value) <= STICK_OFF:
		now = 0
	if now == was:
		return
	_stick[key] = now
	_use(family_of(event.device), event.device)
	var pair: Array = [&"left", &"right"] if event.axis == JOY_AXIS_LEFT_X else [&"up", &"down"]
	if was != 0:
		_press(pair[0] if was < 0 else pair[1], false)
	if now != 0:
		_press(pair[0] if now < 0 else pair[1], true)


## A trigger counts as a button only when pulled all the way, so nobody moves
## on to the next part with a resting finger.
func _pull(event: InputEventJoypadMotion) -> void:
	var key := [event.device, event.axis]
	var was: int = _stick.get(key, 0)
	var now := 1 if event.axis_value >= FULL_PULL else 0 if event.axis_value <= STICK_OFF else was
	if now == was:
		return
	_stick[key] = now
	_use(family_of(event.device), event.device)
	_press(TRIGGERS[event.axis], now == 1)


func _press(action: StringName, pressed: bool) -> void:
	if action == &"":
		return
	if not pressed:
		down.erase(action)
		if action == _held:
			_held = &""
		return
	if DIRECTIONS.has(action):
		_held = action
		_wait = FIRST_REPEAT
	down[action] = true
	acted.emit(action)


func _use(now: Family, pad := -1) -> void:
	if pad != _pad and pad >= 0:
		var colored := is_classic(Input.get_joy_name(pad), Input.get_joy_info(pad))
		if colored != classic:
			classic = colored
			family = now
			device_changed.emit()
	_pad = pad
	if now != family:
		family = now
		device_changed.emit()


func _pad_changed(pad: int, connected: bool) -> void:
	if not connected and pad == _pad and uses_pad():
		_held = &""
		down.clear()
		_stick.clear()
		pad_lost.emit()
