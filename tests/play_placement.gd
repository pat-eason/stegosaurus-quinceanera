extends "res://tests/play_stage.gd"
## Plays the placement puzzle through real input: every disaster, then the answer.
## godot --headless --path . res://tests/play_placement.tscn -- --no-save --with=mouse
## --only=bonk plays one disaster and then the answer. --film records nicely.

## Primo in reach of her tail, happy with everything else. The nicest take.
const PUNCH := {"abuela": [3, 3], "primo": [2, 0], "flowers": [4, 2]}


func _whole_stage() -> void:
	if not _points():
		await _act(&"down")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--puzzle="):
			Party.made.puzzle = int(argument.trim_prefix("--puzzle="))
	await _press_side()
	await _choose("Seat the family", game._modal)
	await _until(func() -> bool: return game.part == &"puzzle", "the puzzle")
	var last := false
	while not last:
		last = int(Party.made.puzzle) == Placement.RUN
		await _one_puzzle()
		var before := game.stage.activity.get_instance_id()
		await _press_main()
		if not last:
			await _until(func() -> bool: return game.stage.activity and game.stage.activity.get_instance_id() != before, "the next puzzle")
	await _until(func() -> bool: return game.part == &"title", "the title after the party")
	_check(int(Party.made.puzzle) == 1 and Party.made.places.is_empty(), "the run should be ready to start over")


func _one_puzzle() -> void:
	var activity := game.stage.activity as PartyShow
	await _pause(5.6 if film else 0.6)
	var puzzle := activity.rules.puzzle
	var shows := {}
	for disaster: String in puzzle.disasters:
		shows[disaster] = puzzle.disasters[disaster].places
	if puzzle.number == 2:
		shows.bonk = PUNCH
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			var only := argument.trim_prefix("--only=")
			shows = {only: shows[only]} if shows.has(only) else {}
	for disaster: String in shows:
		await _seat_all(activity, PlacementRules.plan_from(shows[disaster]))
		await _pause(1.4 if film else 0.1)
		await _press_main()
		if disaster == "bonk" and not film:
			await _pause(1.5)
			_check(game.stage.film.rolling, "a film should be playing")
			_check(not game._back.visible, "only Skip should be on screen")
			if int(puzzle.number) % 2 == 0: # See half of them to the end.
				await _press_main()
				_check(game.stage.film.hurrying, "Skip should hurry it along")
		await _until(func() -> bool: return activity.state == Placement.State.TROUBLE, "%s in %d" % [disaster, puzzle.number])
		_check(not game.stage.film.rolling and game._back.visible, "the film should be over")
		_check(activity._found[0][0] == StringName(disaster), "expected %s, saw %s" % [disaster, activity._found])
		await _pause(3.5 if film else 0.2)
		await _press_main()
		_check(activity.state == Placement.State.PLANNING, "Fix it should go back to placing")
		await _pause(1.4 if film else 1.2) # The camera pulls back first.
		for piece: StringName in activity.plan:
			_check(activity._nodes[piece].position.distance_to(activity._seat(piece)) < 0.05, "%s isn't back after %s" % [piece, disaster])
	if not film and not shows.is_empty():
		_check(Party.made.taped, "there should be tape down")
		var before := activity.plan.duplicate()
		var piece: StringName = before.keys()[0]
		for cell in activity.rules.spots:
			if cell not in before.values():
				await _seat(activity, piece, cell)
				break
		if _points():
			await _tap(game._undo.get_global_rect().get_center())
		else:
			await _act(&"undo")
		await _pause(0.4)
		_check(activity.plan == before, "undo should put %s back" % piece)
	await _seat_all(activity, PlacementRules.plan_from(puzzle.solutions[-1].places))
	await _pause(1.4 if film else 0.1)
	await _press_main()
	await _until(func() -> bool: return activity.state == Placement.State.PARTY, "the party in %d" % puzzle.number)
	await _pause(4.0 if film else 0.4)


func _seat_all(activity: Placement, to: Dictionary) -> void:
	for piece: StringName in to:
		if activity.plan.get(piece) != to[piece]:
			await _seat(activity, piece, to[piece])
	_check(activity.plan == to, "wanted %s, got %s" % [to, activity.plan])


func _seat(activity: Variant, piece: StringName, cell: Variant) -> void:
	var node: Node3D = activity._nodes[piece]
	var spot: Vector3 = activity.room.center(cell)
	if _points():
		await _drag(_on_stage(node.position + Vector3(0, 0.45, 0)), _on_stage(spot))
	else:
		await _seek(func() -> StringName: return activity._under(), piece)
		await _act(&"confirm")
		await _seek(func() -> Vector2i: return activity._stop_cell(), cell)
		await _act(&"confirm")
	await _pause(1.3 if film else 0.4)
