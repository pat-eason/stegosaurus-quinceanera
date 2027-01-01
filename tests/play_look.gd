extends "res://tests/play_hall.gd"
## Looks around the hall while decorating, through real input: closer, along,
## to the side and home again. Touching things moves nothing.
## godot --headless --path . res://tests/play_look.tscn -- --no-save --with=mouse


func _whole_stage() -> void:
	if not _points():
		await _act(&"down")
	game.go(&"run_decorate")
	await _pause(0.5)
	var hall := game.stage.activity as RunDecorate
	for i in 26:
		hall.hint()
	hall._box_of().open_tab(1)
	game.quiet()
	hall.changed.emit()
	await _pause(0.5)
	var explore := game.stage.explore
	var before := str(hall._snapshot())
	var from: Vector3 = game.stage.camera.position
	_check(not explore.away(), "it should start at home")

	var flowers := game.stage.to_screen(Vector3(1.5, 0.9, -2.5))
	match device:
		"mouse":
			await _mouse_to(flowers, 0)
			await _click(flowers, MOUSE_BUTTON_WHEEL_UP, 6)
			_check(explore._near > 2.0, "the wheel should come closer")
			await _pause(0.8)
			await _click(flowers, MOUSE_BUTTON_RIGHT, 1, Vector2(120, 0))
			_check(explore._turn < -5.0 and not hall._bubble.visible, "a right drag should turn, and ask nothing")
			await _click(game.stage.to_screen(Vector3(1.5, 0.9, -2.5)), MOUSE_BUTTON_RIGHT, 1)
			_check(hall._bubble.visible, "a right click should still ask")
			hall._choose(-1)
			hall._close_bubble()
			var was := explore._off
			var bare := Vector2.INF # Cloth with nothing on it.
			for x in range(200, 1000, 40):
				var found := hall._touched(Vector2(x, 360))
				if bare == Vector2.INF and found[1] < 0 and found[0] != Vector3.INF:
					bare = Vector2(x, 360)
			_check(bare != Vector2.INF, "there should be some bare cloth")
			await _click(bare, MOUSE_BUTTON_LEFT, 1, Vector2(90, 0))
			_check(was.distance_to(explore._off) > 0.1, "dragging the cloth should slide the room")
		"touch":
			await _fingers(flowers, 60.0, 190.0, 0.3)
			_check(explore._near > 2.0 and absf(explore._turn) > 5.0, "a pinch should come closer and a twist turn")
			_check(hall._held < 0 and not hall._bubble.visible and not game.stage._two, "both fingers should be forgotten")
		"keys":
			await _hold_key(KEY_EQUAL, 1.0)
			await _hold_key(KEY_PERIOD, 0.4)
			_check(explore._near > 1.5 and explore._turn > 5.0, "the keys should come closer and turn")
		_:
			await _push(JOY_AXIS_RIGHT_Y, -1.0, 0.9)
			await _push(JOY_AXIS_RIGHT_X, 1.0, 0.4)
			_check(explore._near > 1.5 and explore._turn > 5.0, "the right stick should come closer and turn, not %.1f and %.1f" % [explore._near, explore._turn])
	await _pause(1.0)
	_check(explore.away() and from.distance_to(game.stage.camera.position) > 2.0, "the camera should have moved")
	_check(str(hall._snapshot()) == before, "looking should change nothing")

	# The same point comes back from the screen wherever the camera is.
	var spot := Vector3(0.5, 0, -1.3)
	_check(game.stage.to_table(game.stage.to_screen(spot)).distance_to(spot) < 0.02, "a point should still land where it's shown")

	if device == "touch":
		await _tap(game._whole.get_global_rect().get_center())
	elif device == "mouse":
		await _tap(game._whole.get_global_rect().get_center())
	elif device == "keys":
		await _hold_key(KEY_0, 0.05)
	else:
		var click := InputEventJoypadButton.new()
		click.button_index = JOY_BUTTON_RIGHT_STICK
		click.pressed = true
		Input.parse_input_event(click)
		await _pause(0.1)
		click = click.duplicate()
		click.pressed = false
		Input.parse_input_event(click)
	await _pause(1.6)
	_check(not explore.away() and from.distance_to(game.stage.camera.position) < 0.05, "it should be home, not %s away" % from.distance_to(game.stage.camera.position))
	_check(str(hall._snapshot()) == before, "nothing should have moved")
	game.go(&"run_plan")
	await _pause(0.5)
	explore.zoom_by(2.0, Vector2(400, 300))
	_check(explore._near == 1.0, "the puzzle should keep still")


func _mouse_to(at: Vector2, held: int, by := Vector2.ZERO) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	move.relative = by
	move.button_mask = held
	Input.parse_input_event(move)
	await get_tree().process_frame


func _click(at: Vector2, button: MouseButton, times: int, drag := Vector2.ZERO) -> void:
	for i in times:
		var down := InputEventMouseButton.new()
		down.button_index = button
		down.pressed = true
		down.position = at
		down.global_position = at
		Input.parse_input_event(down)
		await get_tree().process_frame
		var held := 1 << (button - 1)
		if drag != Vector2.ZERO:
			for j in 10:
				await _mouse_to(at + drag * (j + 1) / 10.0, held, drag / 10.0)
		var up := down.duplicate()
		up.pressed = false
		up.position = at + drag
		up.global_position = at + drag
		Input.parse_input_event(up)
		await get_tree().process_frame


func _fingers(at: Vector2, near: float, far: float, twist: float) -> void:
	for finger in 2:
		_touch_down(finger, at + Vector2(near * (finger * 2 - 1), 0), true)
		await get_tree().process_frame
	for i in 20:
		var t := (i + 1) / 20.0
		for finger in 2:
			var drag := InputEventScreenDrag.new()
			drag.index = finger
			drag.position = at + Vector2.from_angle(twist * t) * lerpf(near, far, t) * (finger * 2 - 1)
			Input.parse_input_event(drag)
		await get_tree().process_frame
	for finger in 2:
		_touch_down(finger, at + Vector2.from_angle(twist) * far * (finger * 2 - 1), false)
		await get_tree().process_frame


func _touch_down(which: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = which
	touch.position = at
	touch.pressed = down
	Input.parse_input_event(touch)


func _hold_key(key: Key, seconds: float) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _pause(seconds if down else 0.05)


func _push(axis: JoyAxis, to: float, seconds: float) -> void:
	for value: float in [to, 0.0]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = value
		Input.parse_input_event(event)
		await _pause(seconds if value != 0.0 else 0.05)
