extends Node
## Plays Estela's whole stage through real input events and checks the result.
## godot --headless --path . res://tests/play_stage.tscn -- --no-save --with=mouse
## --with can be mouse, touch, keys, xbox, playstation, nintendo, or mishaps.

const PADS := {"xbox": Controls.Family.XBOX, "playstation": Controls.Family.PLAYSTATION, "nintendo": Controls.Family.NINTENDO}
const KEYS := {&"up": KEY_UP, &"down": KEY_DOWN, &"left": KEY_LEFT, &"right": KEY_RIGHT, &"confirm": KEY_ENTER, &"back": KEY_ESCAPE,
	&"undo": KEY_Z, &"hint": KEY_H, &"prev": KEY_Q, &"next": KEY_E, &"main": KEY_R, &"side": KEY_X, &"look": KEY_TAB, &"tool": KEY_T, &"menu": KEY_ESCAPE}

var game: Game
var device := "mouse"
## Slows down and shows a finger, for recording a video with --write-movie.
var film := false
var skirt := "slim"
var _failed := 0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--with="):
			device = argument.trim_prefix("--with=")
	film = "--film" in OS.get_cmdline_user_args()
	_random.seed = 15
	Engine.time_scale = 1.0 if film else 6.0
	get_window().size = Vector2i(1280, 720) # Headless windows start tiny.
	if PADS.has(device):
		Party.settings.prompts = PADS[device]
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	if film:
		_add_finger()
		_finger.visible = _points()
	await _pause(2.0 if film else 0.5)
	if device == "mishaps":
		await _every_mishap()
	else:
		await _whole_stage()
	print("%s: %s" % [device, "PASS" if _failed == 0 else "%d FAILED" % _failed])
	get_tree().quit(mini(_failed, 1))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FAILED (%s): %s" % [device, what])


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable, what: String, seconds := 40.0) -> bool:
	var left := seconds
	while left > 0.0:
		if done.call():
			return true
		await _pause(0.1)
		left -= 0.1
	_check(false, "waited too long for " + what)
	return false


# --- Input ------------------------------------------------------------------

func _points() -> bool:
	return device in ["mouse", "touch"]


func _act(action: StringName) -> void:
	for down: bool in [true, false]:
		if device == "keys":
			var event := InputEventKey.new()
			event.physical_keycode = KEYS[action]
			event.pressed = down
			Input.parse_input_event(event)
		elif Controls.TRIGGERS.values().has(action):
			var event := InputEventJoypadMotion.new()
			event.axis = Controls.TRIGGERS.find_key(action)
			event.axis_value = 1.0 if down else 0.0
			Input.parse_input_event(event)
		else:
			var event := InputEventJoypadButton.new()
			event.button_index = _button(action)
			event.pressed = down
			Input.parse_input_event(event)
		await get_tree().process_frame
	await get_tree().process_frame


## The physical button for an action, found by asking Controls.
func _button(action: StringName) -> JoyButton:
	for button in JOY_BUTTON_MAX:
		if Controls.action_of(button, PADS[device]) == action:
			return button as JoyButton
	return JOY_BUTTON_INVALID


func _point_at(at: Vector2, down: bool, moving := false) -> void:
	if device == "touch":
		var finger: InputEvent
		if moving:
			finger = InputEventScreenDrag.new()
		else:
			finger = InputEventScreenTouch.new()
			finger.pressed = down
		finger.position = at
		get_viewport().push_input(finger, true)
	var event: InputEventMouse
	if moving:
		event = InputEventMouseMotion.new()
		event.relative = Vector2(20, 0)
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
	if device == "touch": # What the engine sends after each finger event.
		event.device = InputEvent.DEVICE_ID_EMULATION
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)
	await get_tree().process_frame


func _tap(at: Vector2) -> void:
	if film:
		await _glide(at)
	await _point_at(at, true)
	await _point_at(at, false)


func _drag(from: Vector2, to: Vector2) -> void:
	if film:
		await _glide(from)
	await _point_at(from, true)
	var steps := 20 if film else 4
	for i in steps:
		var at := from.lerp(to, smoothstep(0.0, 1.0, (i + 1.0) / steps))
		if film:
			_finger.position = at
		await _point_at(at, true, true)
	await _point_at(to, false)


func _on_stage(point: Vector3) -> Vector2:
	return game.stage.global_position + game.stage.to_screen(point)


func _press_main() -> void:
	if not await _until(func() -> bool: return game._main.visible and not game._main.disabled, "the main button in %s" % game.part):
		return
	if _points():
		await _tap(game._main.get_global_rect().get_center())
	else:
		await _act(&"main")


func _press_side() -> void:
	if _points():
		await _tap(game._side.get_global_rect().get_center())
	else:
		await _act(&"side")


## Lets whoever is talking finish early, the way people do.
func _hush() -> void:
	if not game.talking() or (not _points() and game.stage.activity.hands_full()):
		return
	await _pause(0.5)
	if _points():
		await _tap(game._talk.get_global_rect().get_center())
	else:
		await _act(&"confirm")
	_check(not game.talking(), "a press should let them stop talking")


## Undoes the last thing, with whichever button offers it here.
func _take_back() -> void:
	if not _points():
		await _act(&"undo")
		return
	if game._undo.is_visible_in_tree():
		await _tap(game._undo.get_global_rect().get_center())
		return
	var hall := game.stage.activity as FixUp
	if hall:
		await _hush()
		await _pause(0.1)
		await _tap(hall._shelf._buttons[&"undo"].get_global_rect().get_center())
	else:
		await _from_menu(game.stage.activity.undo_words())


func _from_menu(words: String) -> void:
	if _points():
		_check(game._menu.is_visible_in_tree(), "the menu button should be there")
		await _tap(game._menu.get_global_rect().get_center())
	else:
		await _act(&"menu")
	await _pause(0.2)
	_check(game._modal != null, "the menu should open")
	if game._modal:
		await _choose(words, game._modal)
	await _pause(0.2)


## Finds a button in the tray by its words and presses it.
func _choose(words: String, among: Node = null) -> void:
	var button: FeltButton
	for found: FeltButton in (among if among else game._choices).find_children("*", "FeltButton", true, false):
		if found.accessibility_name.begins_with(words):
			button = found
	_check(button != null, "no button called " + words)
	if not button:
		return
	if _points():
		await _tap(button.get_global_rect().get_center())
		return
	# Walk the highlight there the way a player would: the longer way first,
	# and the other way when that goes nowhere or back where it came from.
	var been := {}
	for i in 80:
		var here := get_viewport().gui_get_focus_owner()
		if here == button:
			break
		been[here] = been.get(here, 0) + 1
		if not here or here == game.stage:
			await _act(&"right")
			continue
		var gap := button.get_global_rect().get_center() - here.get_global_rect().get_center()
		var sideways := absf(gap.x) > absf(gap.y)
		if absf(gap.y) > 30.0 and absf(gap.x) < 200.0:
			sideways = false # Rows are stacked, so change rows first.
		if been[here] % 2 == 0:
			sideways = not sideways
		await _act((&"right" if gap.x > 0 else &"left") if sideways else (&"down" if gap.y > 0 else &"up"))
	_check(get_viewport().gui_get_focus_owner() == button, "couldn't steer to %s from %s, going %s to %s" % [words, get_viewport().gui_get_focus_owner(),
		get_viewport().gui_get_focus_owner().get_global_rect() if get_viewport().gui_get_focus_owner() else null, button.get_global_rect()])
	await _act(&"confirm")


## Wanders with the directions until the activity's highlight is where we want.
func _seek(where: Callable, target: Variant) -> void:
	for i in 600:
		if get_viewport().gui_get_focus_owner() != game.stage:
			await _to_stage()
		if where.call() == target:
			return
		await _act([&"up", &"down", &"left", &"right"][_random.randi() % 4])
	_check(false, "couldn't steer to %s in %s" % [target, game.part])


func _to_stage() -> void:
	for i in 40:
		if get_viewport().gui_get_focus_owner() == game.stage:
			return
		await _act(&"left" if i % 5 != 4 else &"down")
	_check(false, "couldn't steer back to the stage in %s" % game.part)


# --- Filming ----------------------------------------------------------------

var _finger: Control


func _add_finger() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_finger = Control.new()
	_finger.position = Vector2(900, 600)
	_finger.draw.connect(func() -> void:
		_finger.draw_circle(Vector2.ZERO, 15, Color(1, 1, 1, 0.55), true, -1, true)
		_finger.draw_arc(Vector2.ZERO, 15, 0, TAU, 40, Color("43204c"), 3.0, true))
	layer.add_child(_finger)


func _glide(to: Vector2) -> void:
	var from := _finger.position
	for i in 14:
		_finger.position = from.lerp(to, smoothstep(0.0, 1.0, (i + 1.0) / 14.0))
		await get_tree().process_frame


## Seats the cousins in reach of her tail, watches what happens, and puts them back.
func _show_a_mishap(activity: BigDay, answer: Dictionary) -> void:
	for x in 4:
		for y in 4:
			var tile := Vector2i(x, y)
			if not activity.rules.can_place(&"cousins", tile) or tile in answer.values():
				continue
			var plan := answer.duplicate()
			plan[&"cousins"] = tile
			if not &"cousins_bonked" in activity.rules.mishaps(plan):
				continue
			await _seat(activity, &"cousins", tile)
			await _press_main()
			while activity._now != &"cousins_bonked":
				await _until(func() -> bool: return activity.state == BigDay.State.TROUBLE, "trouble")
				await _pause(2.2)
				if activity._now != &"cousins_bonked":
					await _tap(game._side.get_global_rect().get_center())
					await _pause(0.2)
			await _press_main()
			await _pause(1.2)
			await _seat(activity, &"cousins", answer[&"cousins"])
			return


# --- The stage --------------------------------------------------------------

func _whole_stage() -> void:
	if not _points():
		await _act(&"down") # Wakes the highlight up.
	_check(Controls.steers() != _points(), "wrong idea of the device")
	if PADS.has(device):
		_check(Controls.family == PADS[device], "wrong prompts for the pad")
	game.go(&"table") # Not part of the game any more, but still kept working.
	await _until(func() -> bool: return game.part == &"table", "the table")
	await _pause(0.8) # The tray slides in before it can be tapped.
	_check(game._main.disabled, "the big day should be locked at first")
	await _location()
	await _dress()
	await _food()
	await _decorations()
	_check(Party.ready_to_party(), "everything should be made")
	_check(Party.made.wishes.size() == 3, "all three wishes should be granted")
	await _big_day()
	await _settings()


func _location() -> void:
	await _choose("Place")
	await _until(func() -> bool: return game.part == &"location", "location")
	await _pause(0.8)
	var activity := game.stage.activity
	await _press_main() # Walk in too early: she bumps into something.
	await _until(func() -> bool: return not activity._busy, "Estela to come back")
	_check(not Party.has(&"location"), "the set shouldn't be clear yet")
	for tab: StringName in CraftRules.TABS:
		if _points():
			await _tap(_on_stage(activity._tabs[tab].position))
		else:
			await _seek(func() -> StringName: return activity._at, tab)
			await _act(&"confirm")
		await _pause(0.9)
	_check(CraftRules.in_the_way(Party.made.flaps).is_empty(), "the tabs didn't clear the set")
	await _press_main()
	await _until(func() -> bool: return Party.has(&"location"), "Estela to walk in")
	await _pause(0.3)
	await _choose("Patio")
	_check(Party.made.set == "patio", "patio not chosen")
	await _choose("Living room")
	await _choose("Floor 3")
	_check(Party.made.floor == 2, "floor not chosen")
	await _press_main()
	await _until(func() -> bool: return game.part == &"table", "the table after location")


func _dress() -> void:
	await _choose("Dress")
	await _until(func() -> bool: return game.part == &"dress", "dress")
	await _pause(0.8)
	var activity := game.stage.activity
	if device in ["touch", "playstation"]:
		skirt = "bell"
		await _choose("Bell skirt")
		await _pause(0.3)
	var plan := CraftRules.finish_layout(StringName(skirt))
	for piece: StringName in plan:
		var spot: Array = plan[piece]
		if _points():
			for i in spot[3]:
				await _tap(_on_stage(activity._nodes[piece].position))
				await _pause(0.5)
			await _drag(_on_stage(activity._nodes[piece].position), _on_stage(activity._center(spot, piece) + Vector3(0, 0.03, 0)))
		else:
			await _seek(func() -> StringName: return activity._pieces()[activity._at], piece)
			await _act(&"confirm")
			for i in spot[3]:
				await _act(&"next")
			await _seek(func() -> Array: return activity._cursor, spot.slice(0, 3))
			await _act(&"confirm")
		await _pause(0.5)
		_check(activity._laid.get(piece) == spot, "%s wasn't laid at %s" % [piece, spot])
	await _press_main()
	await _until(func() -> bool: return Party.has(&"dress") and not activity._busy, "the sewing")
	await _pause(0.4)
	await _choose("Cloth 3")
	await _choose("Tiara")
	_check(Party.made.cloth == 2 and Party.made.crown == 1, "gown colors not chosen")
	await _press_main()
	await _until(func() -> bool: return activity._twirled, "the twirl")
	await _press_main()
	await _until(func() -> bool: return game.part == &"table", "the table after the dress")


func _food() -> void:
	await _choose("Food")
	await _until(func() -> bool: return game.part == &"food", "food")
	await _pause(0.8)
	var activity := game.stage.activity
	var dish := &"cake"
	if device in ["touch", "xbox"]:
		dish = &"tacos"
		await _choose("Tacos")
		await _pause(0.3)
	var recipe: Array = CraftRules.RECIPES[dish]
	for order: Array in [[recipe[1], recipe[0], recipe[2], recipe[3]], recipe]:
		while activity.can_undo():
			if _points():
				await _tap(game._undo.get_global_rect().get_center())
			else:
				await _act(&"undo")
			await _pause(0.5)
		for item: StringName in order:
			if _points():
				await _tap(_on_stage(activity._nodes[item].position + Vector3(0, 0.25, 0)))
			else:
				await _seek(func() -> int: return activity._at, CraftRules.PANTRY[dish].find(item))
				await _act(&"confirm")
			await _pause(0.5)
		_check(activity._order == Array(order, TYPE_STRING_NAME, &"", null), "wrong order in the bowl: %s" % [activity._order])
		await _press_main()
		await _until(func() -> bool: return activity._faces.size() == 4 and not activity._busy, "the tasting")
	_check(Party.wished(&"recipe"), "the recipe wish")
	await _press_main()
	await _pause(0.5)
	await _choose("Icing 2")
	await _choose("Heart")
	_check(Party.made.icing == 1 and Party.made.topper == 1, "icing not chosen")
	await _press_main()
	await _until(func() -> bool: return game.part == &"table", "the table after the food")


func _decorations() -> void:
	await _choose("Décor")
	await _until(func() -> bool: return game.part == &"decorations", "decorations")
	await _pause(0.8)
	var activity := game.stage.activity
	for snip: Array in CraftRules.PATTERN:
		var spot := Vector2i(snip[1], snip[2])
		if _points():
			await _choose({"diamond": "Diamond", "circle": "Circle", "notch": "Notch"}[snip[0]])
			await _tap(_on_stage(activity._where(spot)))
		else:
			while activity._cut != StringName(snip[0]):
				await _act(&"next")
			await _seek(func() -> Vector2i: return activity._spot, spot)
			await _act(&"confirm")
		await _pause(0.3)
	_check(activity._snips.size() == 3, "three snips")
	await _press_main()
	await _until(func() -> bool: return Party.wished(&"pattern"), "Mamá's wish")
	await _pause(1.0)
	await _press_main()
	await _pause(0.5)
	if device in ["touch", "nintendo"]:
		await _choose("Long banner")
		_check(Party.made.banner == "banner", "banner not chosen")
	await _press_main()
	await _until(func() -> bool: return game.part == &"table", "the table after the paper")


func _seat(activity: Variant, piece: StringName, seat: Variant) -> void:
	var tile: Vector2i = seat[0] if seat is Array else seat
	if _points():
		var from: Vector3 = activity._guests[piece].position + Vector3(0, 0.55 if piece == &"banner" else 0.38, 0)
		var to := PlaySet.tile_center(tile)
		if seat is Array:
			to = activity._hang_point(tile, seat[1]) + (Vector3(0, 0, 0.12) if seat[1] == 0 else Vector3(-0.12, 0, 0))
		await _drag(_on_stage(from), _on_stage(to))
	else:
		await _seek(func() -> Vector2i: return activity._at, Vector2i(-1, activity.rules.pieces().find(piece)))
		await _act(&"confirm")
		_check(activity._held == piece, "didn't pick up %s" % piece)
		_check(activity._steering, "the hoop should follow the controller")
		await _seek(func() -> Vector2i: return activity._at, tile)
		if seat is Array and activity._side != seat[1]:
			await _act(&"next")
		await _act(&"confirm")
	await _pause(0.5)
	_check(activity.plan.get(piece) == seat, "%s should sit at %s, not %s" % [piece, seat, activity.plan.get(piece)])


func _big_day() -> void:
	await _press_main()
	await _until(func() -> bool: return game.part == &"bigday", "the big day")
	await _pause(0.8)
	var activity: BigDay = game.stage.activity
	var answer := activity.rules.solve()
	_check(answer.size() == activity.rules.pieces().size(), "no seating works")
	for piece: StringName in answer:
		await _seat(activity, piece, answer[piece])
	_check(activity.rules.mishaps(activity.plan).is_empty(), "the seating should work")
	if film:
		await _show_a_mishap(activity, answer)
	await _press_main()
	await _until(func() -> bool: return activity.state == BigDay.State.PARTY, "the party", 60.0)
	_check(Party.made.partied, "the party should count")
	if film:
		await _pause(5.0)
		get_tree().quit()
		return
	await _pause(1.0)
	await _press_main()
	await _until(func() -> bool: return game.part == &"table", "the table after the party")


func _settings() -> void:
	if _points():
		await _tap(game._settings.get_global_rect().get_center())
	else:
		await _act(&"menu")
	await _pause(0.3)
	_check(game._modal != null, "settings should open")
	if not _points():
		_check(game._modal.is_ancestor_of(get_viewport().gui_get_focus_owner()), "settings should take the highlight")
		await _act(&"back")
		await _pause(0.2)
		_check(game._modal == null, "back should close settings")
		_check(get_viewport().gui_get_focus_owner() != null, "the highlight got lost")


# --- Every disaster ---------------------------------------------------------

## Watches each disaster to the end once, and stops each one halfway once.
func _every_mishap() -> void:
	device = "xbox"
	var left: Array = BigDay.LINES.keys()
	for mix in 16:
		Party.made.set = "patio" if mix & 1 else "room"
		Party.made.skirt = "bell" if mix & 2 else "slim"
		Party.made.dish = "tacos" if mix & 4 else "cake"
		Party.made.banner = "banner" if mix & 8 else "garland"
		Party.made.snips = CraftRules.PATTERN.duplicate(true)
		Party.made.seats = {}
		for part in Party.PARTS:
			Party.finish(part)
		game.go(&"bigday")
		await _pause(0.3)
		var activity: BigDay = game.stage.activity
		for attempt in 30:
			var plan := _any_plan(activity.rules)
			var found := activity.rules.mishaps(plan)
			var new := found.filter(func(one: StringName) -> bool: return one in left)
			if new.is_empty() and not (attempt == 29 and mix > 3):
				continue
			activity.plan = plan.duplicate()
			activity.main()
			for disaster in found:
				if not await _until(func() -> bool: return activity.state == BigDay.State.TROUBLE and activity._now == disaster, str(disaster)):
					return
				left.erase(disaster)
				activity.side()
				await _pause(0.05)
			await _until(func() -> bool: return activity.state == BigDay.State.PLANNING, "planning again")
			activity.main() # Again, but stop at the first disaster and in the middle.
			await _until(func() -> bool: return activity.state == BigDay.State.TROUBLE, "trouble")
			activity.main()
			_check(activity.state == BigDay.State.PLANNING, "stopping should go back to planning")
			await _pause(1.5)
			for piece: StringName in plan:
				_check(activity._guests[piece].position.distance_to(activity._seat(piece)) < 0.05, "%s isn't back in their seat after %s" % [piece, found])
				if activity._guests[piece] is Guest:
					_check(absf(activity._guests[piece].rotation.x) < 0.01, "%s is still tumbling" % piece)
			break
	_check(left.is_empty(), "never saw %s" % [left])


func _any_plan(rules: BigDayRules) -> Dictionary:
	var plan := {}
	for piece in rules.pieces():
		while not plan.has(piece):
			var tile := Vector2i(_random.randi() % 4, _random.randi() % 4)
			if piece == &"banner":
				var side := _random.randi() % 2
				if rules.can_hang(tile, side):
					plan[piece] = [tile, side]
			elif rules.can_place(piece, tile) and not tile in plan.values():
				plan[piece] = tile
	return plan
