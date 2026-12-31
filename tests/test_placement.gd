extends SceneTree
## Checks the placement rules against every listed solution and disaster, and
## counts all layouts of the smaller puzzles.
## godot --headless --path . --script res://tests/test_placement.gd

var _failed := 0


func _init() -> void:
	for puzzle: Dictionary in PlacementRules.puzzles():
		var rules := PlacementRules.new(puzzle)
		for one: Dictionary in puzzle.solutions:
			var wrong := rules.mishaps(PlacementRules.plan_from(one.places), one.dress)
			_check(wrong.is_empty(), "puzzle %d: a listed solution has %s" % [puzzle.number, wrong])
		var disasters: Dictionary = puzzle.get("disasters", {})
		for disaster: String in disasters:
			var shot: Dictionary = disasters[disaster]
			var found := rules.mishaps(PlacementRules.plan_from(shot.places), shot.dress)
			_check(found.any(func(one: Array) -> bool: return one[0] == StringName(disaster) and one[1] == StringName(shot.who)),
				"puzzle %d: expected %s, got %s" % [puzzle.number, disaster, found])
		var pieces := rules.pieces.size()
		if pieces <= 5:
			var good := 0
			for dress: String in puzzle.dresses:
				good += _count(rules, dress, {}, 0)
			_check(good == puzzle.solutions.size(), "puzzle %d: %d layouts work, not %d" % [puzzle.number, good, puzzle.solutions.size()])
	print("PASS: %d puzzles agree with their answers" % PlacementRules.puzzles().size() if _failed == 0 else "%d FAILED" % _failed)
	quit(mini(_failed, 1))


func _count(rules: PlacementRules, dress: String, plan: Dictionary, next: int) -> int:
	if next == rules.pieces.size():
		return 1 if rules.mishaps(plan, dress).is_empty() else 0
	var good := 0
	for cell in rules.spots:
		if cell not in plan.values():
			plan[rules.pieces[next]] = cell
			good += _count(rules, dress, plan, next + 1)
			plan.erase(rules.pieces[next])
	return good


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FAILED: " + what)
