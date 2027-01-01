extends "res://tests/play_stage.gd"
## Sweeps the hall, decorates it, throws the party and opens the next hall,
## through real input.
## godot --headless --path . res://tests/play_hall.tscn -- --no-save --with=mouse


func _whole_stage() -> void:
	if not _points():
		Engine.time_scale = 2.0 # A gliding hand overshoots when time runs too fast.
		await _act(&"down")
	await _press_side()
	await _choose("Fix up the hall", game._modal)
	await _until(func() -> bool: return game.part == &"hall", "the hall")
	var hall := game.stage.activity as HallParty
	await _pause(4.5 if film else 1.0)
	await _sweep_all(hall)
	if "--only=clean" in OS.get_cmdline_user_args():
		await _pause(4.0)
		return
	_check(hall._box.size() == Decor.LIST.size(), "only %d of %d decorations turned up" % [hall._box.size(), Decor.LIST.size()])
	await _pause(3.0 if film else 0.3)
	await _press_side()
	await _pause(2.0 if film else 1.0)
	_check(hall.doing == FixUp.Job.DECORATE, "should be decorating")
	await _decorate(hall)
	await _pause(1.0)
	await _press_main()
	await _until(func() -> bool: return hall._finale, "the party", 120.0)
	_check(hall._guests.size() == 7, "everybody should come")
	await _pause(6.0 if film else 0.5)
	if film:
		return
	await _press_side() # Back to decorating, and then a second party, skipped.
	_check(hall.doing == FixUp.Job.DECORATE and hall._guests.is_empty(), "everybody should go home")
	await _pause(0.6)
	await _press_main()
	await _pause(0.6)
	await _press_main()
	await _until(func() -> bool: return hall._finale, "the skipped party")
	await _pause(0.5)
	var before := hall.get_instance_id()
	await _press_main()
	await _until(func() -> bool: return game.stage.activity and game.stage.activity.get_instance_id() != before, "the next hall")
	_check((game.stage.activity as FixUp).hall.number == 1, "it should be the garden room")
	await _pause(1.0)
	await _from_menu("Back to the title")
	await _until(func() -> bool: return game.part == &"title", "the title")


func _lean(way: StringName, down: bool) -> void:
	var event: InputEvent
	if device == "keys":
		event = InputEventKey.new()
		event.physical_keycode = KEYS[way]
	else:
		event = InputEventJoypadButton.new()
		event.button_index = _button(way)
	event.pressed = down
	Input.parse_input_event(event)
	await get_tree().process_frame


func _glide_to(hall: FixUp, to: Vector2) -> void:
	for i in 1200 if film else 400:
		var gap := to - hall._cursor
		if gap.length() < 28.0:
			return
		var way: StringName = (&"right" if gap.x > 0 else &"left") if absf(gap.x) > absf(gap.y) else (&"down" if gap.y > 0 else &"up")
		await _lean(way, true)
		for j in 3:
			await get_tree().process_frame
		await _lean(way, false)
	_check(false, "couldn't glide to %s, stuck at %s" % [to, hall._cursor])


## Does the five jobs one after another, the way a tidy player would.
func _sweep_all(hall: FixUp) -> void:
	await _pause(1.5)
	for point: Vector2 in [Vector2(100, 90), Vector2(1000, 500)]:
		_check(game.stage.to_screen(game.stage.to_table(point)).distance_to(point) < 1.0, "the brush should land where it points")
	for which in hall.chores.size():
		if hall.using != which:
			await _hush()
			if _points():
				await _pause(0.1)
				await _tap(hall._rack.button(which).get_global_rect().get_center())
			else:
				await _act(&"next")
		await _pause(1.6 if film else 0.6)
		_check(hall.using == which, "should be holding tool %d, not %d" % [which, hall.using])
		await _do_chore(hall, hall.chores[which])


func _do_chore(hall: FixUp, chore: Chore) -> void:
	var hand := game.stage.size * Vector2(0.5, 0.45)
	var began := Time.get_ticks_msec()
	var idle := 0
	while not chore.done() and Time.get_ticks_msec() - began < (900000 if film else 120000): # A film is slower than life.
		var strokes := chore.next_stroke()
		if strokes.is_empty():
			await get_tree().process_frame
			continue
		if _points():
			hand = await _slide(chore, hand, strokes[0], false)
			await _point_at(hand, true)
			hand = await _slide(chore, hand, strokes[1], true)
			await _point_at(hand, false)
		else:
			await _act(&"confirm") # Carry the tool over, then set it down.
			_check(hall._raised, "the tool should be up")
			await _steer_to(hall, chore, strokes[0])
			await _act(&"confirm")
			await _steer_to(hall, chore, strokes[1])
		idle += 1
		if idle % 4 == 0: # Now and then a hand rests, and the dustpan comes over.
			await _pause(0.35)
	print("%s: %d strokes, %d ms" % [chore.title(), idle, Time.get_ticks_msec() - began])
	_check(chore.done(), "%s stopped at %d of %d after %d ms" % [chore.title(), chore.finished, chore.jobs, Time.get_ticks_msec() - began])


## Holds the stick or the keys until the hand gets there, the way people do.
func _steer_to(hall: FixUp, chore: Chore, to: Vector3) -> void:
	var held := {}
	for i in 90:
		var gap := game.stage.to_screen(to) - hall._cursor
		if gap.length() < 26.0 or chore.done():
			break
		for lean: Array in [[&"right", gap.x > 18.0], [&"left", gap.x < -18.0], [&"down", gap.y > 18.0], [&"up", gap.y < -18.0]]:
			if held.get(lean[0], false) != lean[1]:
				held[lean[0]] = lean[1]
				await _lean(lean[0], lean[1])
		await get_tree().process_frame
	for way: StringName in held:
		if held[way]:
			await _lean(way, false)


func _slide(chore: Chore, hand: Vector2, to: Vector3, down: bool) -> Vector2:
	for i in 60:
		var at := game.stage.to_screen(to).clamp(Vector2(6, 6), game.stage.size - Vector2(6, 6))
		if at.distance_to(hand) < 3.0 or (down and chore.done()):
			break
		hand = hand.move_toward(at, 34.0 if down else 90.0)
		if film:
			_finger.position = hand
		if down or device == "mouse":
			await _point_at(hand, down, true)
	return hand


## Holds a finger or a button still over something until the bubble opens.
func _ask_about(hall: FixUp, at: Vector2) -> void:
	await _hush()
	if _points():
		await _point_at(at, true)
		await _pause(FixUp.HOLD + 0.2)
		await _point_at(at, false)
	else:
		if get_viewport().gui_get_focus_owner() != game.stage:
			game.stage.grab_focus()
		await _settle_on(hall, at)
		if Party.settings.taps:
			if hall is RunDecorate and hall._holding_brush():
				await _act(&"back") # Empty hands ask, full ones sew.
			await _act(&"confirm")
			if hall._held >= 0:
				await _act(&"confirm")
			await _pause(0.1)
			return
		await _lean(&"confirm", true)
		await _pause(FixUp.HOLD + 0.2)
		await _lean(&"confirm", false)
	await _pause(0.1)


## Glides there and waits for the hand to stop, in case it slid past.
func _settle_on(hall: FixUp, at: Vector2) -> void:
	for i in 8:
		await _glide_to(hall, at)
		await _pause(0.3)
		if at.distance_to(hall._cursor) < 30.0:
			return


func _use_bubble(hall: FixUp, tool: StringName) -> void:
	_check(hall._bubble_buttons.has(tool), "the bubble should offer %s" % tool)
	if not hall._bubble_buttons.has(tool):
		return
	if _points():
		await _tap(hall._bubble_buttons[tool].get_global_rect().get_center())
	else:
		for i in 5:
			if hall._bubble_buttons[tool].has_focus():
				break
			await _act(&"right")
		_check(hall._bubble_buttons[tool].has_focus(), "couldn't steer to %s" % tool)
		await _act(&"confirm")
	await _pause(0.1)


## Takes a kind from the box and puts it at a point on the screen.
func _put(hall: FixUp, kind: String, to: Vector2) -> void:
	await _hush()
	await _pause(0.1)
	var before := hall.things.size()
	for i in 12:
		var found: FeltButton
		for button: FeltButton in hall._shelf.choices():
			if button.get_meta(&"kind") == kind:
				found = button
		if found:
			if _points():
				await _drag(found.get_global_rect().get_center(), to)
			else:
				found.grab_focus()
				await _act(&"confirm")
				await _glide_to(hall, to)
				await _act(&"confirm")
			break
		hall._shelf.page = hall._box.find(kind) / hall._shelf._per_page()
		hall._shelf._show()
		await _pause(0.5 if film else 0.1)
	await _pause(0.5 if film else 0.2)
	_check(hall.things.size() == before + 1, "%s should be up" % kind)


func _decorate(hall: FixUp) -> void:
	await _hush()
	if not _points():
		await _lean(&"down", true) # Down past the edge opens the box.
		await _until(func() -> bool: return hall._shelf.is_ancestor_of(get_viewport().gui_get_focus_owner()), "the box", 8.0)
		await _lean(&"down", false)
		await _act(&"up")
		_check(game.stage.has_focus(), "up should lead back to the hall")
	var table := game.stage.to_screen(hall._nodes[7].global_position + Vector3(0.1, 0.52, 0))
	await _put(hall, "cake_tower", table)
	_check(hall.things[-1].on == 7, "the cake should stand on the table, not %d" % hall.things[-1].on)
	var cake: int = hall.things[-1].id
	await _put(hall, "papel_picado", game.stage.to_screen(Vector3(-2.4, 2.25, Hall.WALL)))
	_check(absf(hall.things[-1].at.z - Hall.WALL) < 0.1, "paper should hang on the wall")
	await _put(hall, "rug_round", game.stage.to_screen(Vector3(0, 0, 1.0)))
	var rug: int = hall.things[-1].id
	if film:
		for more: Array in [["candles", Vector3(-3.0, 0.52, -0.35)], ["cupcakes", Vector3(-1.7, 0.52, -0.3)], ["fairy_lights", Vector3(2.4, 2.3, -2.9)],
				["plush_dino", Vector3(2.6, 0.24, -2.0)], ["marigold_pot", Vector3(-1.0, 0, -2.0)], ["xv_medallion", Vector3(0, 2.15, -2.9)],
				["photo_frame", Vector3(-2.0, 0.82, -2.6)], ["guitar", Vector3(1.4, 0, -1.9)], ["balloons", Vector3(3.4, 0, -0.9)], ["heels_box", Vector3(2.55, 0.46, 0.75)]]:
			await _put(hall, more[0], game.stage.to_screen(more[1]))
	for tool: StringName in [&"turn", &"color", &"copy", &"away"]:
		var things := hall.things.map(func(t: Dictionary) -> Dictionary: return t.duplicate())
		await _ask_about(hall, game.stage.to_screen(hall._nodes[rug].global_position))
		_check(hall._bubble.visible and hall._chosen >= 0 and hall._find(hall._chosen).kind == hall._find(rug).kind, "the bubble should be about the rug for %s, not %d (open: %s)" % [tool, hall._chosen, hall._bubble.visible])
		await _use_bubble(hall, tool)
		if tool == &"copy" and hall._held >= 0: # In hand, until it's put somewhere.
			if _points():
				await _tap(game.stage.to_screen(Vector3(1.5, 0, 1.6)))
			else:
				await _act(&"confirm")
		await _pause(0.8 if film else 0.1)
		_check(hall.things != things, "%s should change something" % tool)
		hall._choose(-1)
		await _pause(0.1)
	var many := hall.things.size()
	await _take_back()
	_check(hall.things.size() == many + 1, "undo should bring it back")
	# Moving the table takes the cake along.
	var was: Vector3 = hall._nodes[cake].global_position
	var from := game.stage.to_screen(hall._nodes[7].global_position + Vector3(0.75, 0.35, 0.4))
	if _points():
		await _drag(from, from + Vector2(40, 45))
	else:
		game.stage.grab_focus()
		await _glide_to(hall, from)
		await _act(&"confirm")
		await _glide_to(hall, from + Vector2(40, 45))
		await _act(&"confirm")
	await _pause(0.4)
	_check(hall._nodes[cake].global_position.distance_to(was) > 0.2, "the cake should ride along with the table")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Party.made.hall))
	_check(saved.things.size() == hall.things.size(), "everything should be saved")
