extends SceneTree
## Run with: godot --headless --path . --script res://tests/test_rules.gd

func _init() -> void:
	var cells: Array[Vector2i] = []
	for row in RoomRules.SIZE:
		for column in RoomRules.SIZE:
			if not Vector2i(column, row) in RoomRules.PATH:
				cells.append(Vector2i(column, row))
	var layouts := 0
	var solutions: Array[Dictionary] = []
	var seen := {}
	for cake in cells:
		for cousins in cells:
			for abuela in cells:
				for tio in cells:
					var plan := {&"cake": cake, &"cousins": cousins, &"abuela": abuela, &"tio": tio}
					if cake == cousins or cake == abuela or cake == tio or cousins == abuela or cousins == tio or abuela == tio:
						continue
					layouts += 1
					if not RoomRules.can_place(&"cake", cake):
						continue
					var found := RoomRules.mishaps(plan)
					for mishap in found:
						seen[mishap] = true
					if found.is_empty():
						solutions.append(plan)
	var ok := layouts == 17160 and solutions.size() == 4 and seen.size() == 7
	# The layout drawn in the design doc.
	ok = ok and {&"cake": Vector2i(3, 2), &"cousins": Vector2i(3, 0), &"abuela": Vector2i(3, 1), &"tio": Vector2i(2, 2)} in solutions
	print("%s: %d layouts, %d solutions, %d kinds of mishap" % ["PASS" if ok else "FAIL", layouts, solutions.size(), seen.size()])
	quit(0 if ok else 1)
