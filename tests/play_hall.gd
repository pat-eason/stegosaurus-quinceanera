extends "res://tests/play_stage.gd"
## Sweeps the hall, decorates it, throws the party and opens the next hall,
## through real input.
## godot --headless --path . res://tests/play_hall.tscn -- --no-save --with=mouse


func _whole_stage() -> void:
	if not _points():
		Engine.time_scale = 2.0 # A gliding hand overshoots when time runs too fast.
		await _act(&"down")
	await _press_side()
	await _until(func() -> bool: return game.part == &"hall", "the hall")
	var hall := game.stage.activity as HallParty
	await _pause(4.5 if film else 1.0)
	await _sweep_all(hall)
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
	if _points():
		await _tap(game._back.get_global_rect().get_center())
	else:
		await _act(&"back")
	await _until(func() -> bool: return game.part == &"title", "the title")


func _press_side() -> void:
	if _points():
		await _tap(game._side.get_global_rect().get_center())
	else:
		await _act(&"reset")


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
	for i in 400:
		var gap := to - hall._cursor
		if gap.length() < 28.0:
			return
		var way: StringName = (&"right" if gap.x > 0 else &"left") if absf(gap.x) > absf(gap.y) else (&"down" if gap.y > 0 else &"up")
		await _lean(way, true)
		for j in 3:
			await get_tree().process_frame
		await _lean(way, false)
	_check(false, "couldn't glide to %s, stuck at %s" % [to, hall._cursor])


## Always goes for the nearest dust left, the way a tidy player would.
func _sweep_all(hall: FixUp) -> void:
	await _pause(1.5)
	var hand := game.stage.size / 2.0
	if _points():
		if film:
			await _glide(hand)
		await _point_at(hand, true)
	await _pause(1.0)
	for point: Vector2 in [Vector2(100, 90), Vector2(1000, 500)]:
		_check(game.stage.to_screen(game.stage.to_table(point)).distance_to(point) < 1.0, "the brush should land where it points")
	var frames := 0
	while hall.cleaned() < hall._jobs and frames < 14000:
		if not _points():
			hand = hall._cursor
		var here := hall._seen(hand)
		var target := Vector2.INF
		for dust: Dust in hall._dusty.values():
			if dust.done or (target != Vector2.INF and not dust.bounds.grow(here.distance_to(target)).has_point(here)):
				continue
			var near := dust.nearest(here)
			if near != Vector2.INF and (target == Vector2.INF or here.distance_to(near) < here.distance_to(target)):
				target = near
		if target == Vector2.INF:
			await get_tree().process_frame
			frames += 1
			continue
		# A little past it, so every stroke also turns back.
		var way := (target - here).normalized()
		var to := target + way * 0.22
		for i in 14:
			frames += 1
			var at := game.stage.to_screen(hall._eye * (Vector3(to.x, to.y, -FixUp.EYE)))
			if at.distance_to(hand) < 14.0 or hall.cleaned() == hall._jobs:
				break
			if _points():
				hand = hand.move_toward(at, 34.0).clamp(Vector2(6, 6), game.stage.size - Vector2(6, 6))
				if film:
					_finger.position = hand
				await _point_at(hand, true, true)
			else:
				var gap := at - hall._cursor
				var lean: StringName = (&"right" if gap.x > 0 else &"left") if absf(gap.x) > absf(gap.y) else (&"down" if gap.y > 0 else &"up")
				await _lean(lean, true)
				await get_tree().process_frame
				await _lean(lean, false)
				hand = hall._cursor
	if _points():
		await _point_at(hand, false)
	if true:
		print("cleaned in %d frames" % frames)
	var left := hall._dusty.keys().filter(func(id: int) -> bool: return not hall._dusty[id].done)
	_check(left.is_empty(), "still dusty: %s" % [left.map(func(id: int) -> String: return "%d %.2f" % [id, hall._dusty[id].share_left()])])


## Takes a kind from the box and puts it at a point on the screen.
func _put(hall: FixUp, kind: String, to: Vector2) -> void:
	var before := hall.things.size()
	for i in 12:
		var found: FeltButton
		for button: FeltButton in hall._shelf._tray.find_children("*", "FeltButton", true, false):
			if button.get_meta(&"kind", "") == kind:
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
	for tool: String in ["turn", "color", "copy", "away"]:
		var things := hall.things.map(func(t: Dictionary) -> Dictionary: return t.duplicate())
		var button: FeltButton = hall._shelf._buttons[StringName(tool)]
		if _points():
			if tool != "away":
				await _tap(game.stage.to_screen(hall._nodes[rug].global_position))
				_check(hall._chosen >= 0, "a tap should choose something")
			await _tap(button.get_global_rect().get_center())
		else:
			if tool != "away":
				hall._choose(rug)
			button.grab_focus()
			await _act(&"confirm")
			if tool == "copy":
				await _act(&"confirm")
		await _pause(0.8 if film else 0.1)
		_check(hall.things != things, "%s should change something" % tool)
	var many := hall.things.size()
	if _points():
		await _tap(game._undo.get_global_rect().get_center())
	else:
		await _act(&"undo")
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
