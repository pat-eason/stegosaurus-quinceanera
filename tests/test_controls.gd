extends SceneTree
## Checks that pads are recognized by name or maker, and that confirm sits
## where each maker puts it.
## godot --headless --path . --script res://tests/test_controls.gd

const Pads := preload("res://scripts/core/controls.gd")
const CASES := [
	["Xbox Wireless Controller", {}, Pads.Family.XBOX],
	["Xbox 360 Controller", {"vendor_id": 0x045e}, Pads.Family.XBOX],
	["DualSense Wireless Controller", {}, Pads.Family.PLAYSTATION],
	["PS4 Controller", {}, Pads.Family.PLAYSTATION],
	["Sony DualShock 4", {}, Pads.Family.PLAYSTATION],
	["Wireless Controller", {"vendor_id": 0x054c}, Pads.Family.PLAYSTATION],
	["Wireless Controller", {"vendor_id": "1356"}, Pads.Family.PLAYSTATION],
	["Nintendo Switch Pro Controller", {}, Pads.Family.NINTENDO],
	["Joy-Con (L/R)", {}, Pads.Family.NINTENDO],
	["Pro Controller", {"vendor_id": 0x057e}, Pads.Family.NINTENDO],
	["Some Other Gamepad", {}, Pads.Family.XBOX],
]


func _init() -> void:
	var failed := 0
	for one: Array in CASES:
		if Pads.identify(one[0], one[1]) != one[2]:
			failed += 1
			printerr("FAILED: %s %s" % [one[0], one[1]])
	for one: Array in [["DualSense Wireless Controller", {}, false], ["PS4 Controller", {}, true], ["Wireless Controller", {"vendor_id": 0x054c, "product_id": 0x09cc}, true],
			["Wireless Controller", {"vendor_id": 0x054c, "product_id": 0x0ce6}, false], ["Sony Interactive Entertainment", {}, false]]:
		if Pads.is_classic(one[0], one[1]) != one[2]:
			failed += 1
			printerr("FAILED: the colors of %s %s" % [one[0], one[1]])
	# Godot names buttons by position: A is the bottom one, B the right one.
	for spot: Array in [[JOY_BUTTON_A, Pads.Family.XBOX, &"confirm"], [JOY_BUTTON_A, Pads.Family.PLAYSTATION, &"confirm"],
			[JOY_BUTTON_B, Pads.Family.NINTENDO, &"confirm"], [JOY_BUTTON_A, Pads.Family.NINTENDO, &"back"],
			[JOY_BUTTON_BACK, Pads.Family.PLAYSTATION, &""], [JOY_BUTTON_TOUCHPAD, Pads.Family.PLAYSTATION, &"look"], [JOY_BUTTON_BACK, Pads.Family.XBOX, &"look"]]:
		if Pads.action_of(spot[0], spot[1]) != spot[2]:
			failed += 1
			printerr("FAILED: button %s on %s" % [spot[0], spot[1]])
	print("PASS: controllers are recognized" if failed == 0 else "%d FAILED" % failed)
	quit(mini(failed, 1))
