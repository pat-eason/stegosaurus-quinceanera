extends SceneTree
## Checks that all 16 mixes of set, skirt, dish and banner can be solved.
## Run with: godot --headless --path . --script res://tests/test_big_day.gd

## Good seatings from the design notes, in the order the loops below visit them.
const EXPECTED := [4, 5, 5, 5, 2, 2, 3, 3, 3, 4, 4, 4, 2, 2, 3, 3]


func _init() -> void:
	var counts: Array[int] = []
	for patio: bool in [false, true]:
		for bell: bool in [false, true]:
			for tacos: bool in [false, true]:
				for banner: bool in [false, true]:
					var rules := BigDayRules.new()
					rules.patio = patio
					rules.bell = bell
					rules.tacos = tacos
					rules.banner = banner
					counts.append(rules.solutions().size())
	var ok := counts == Array(EXPECTED, TYPE_INT, &"", null)
	print("%s: good seatings per mix %s" % ["PASS" if ok else "FAIL", counts])
	quit(0 if ok else 1)
