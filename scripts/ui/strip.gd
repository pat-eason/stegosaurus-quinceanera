class_name Strip
extends Control
## The one soft strip low on the screen that things are picked from. What's in
## hand is lifted off it, with a few stitches underneath.

var _tray := FeltPatch.soft(&"milk", &"blob")
var _left := Pill.new([&"prev"])
var _right := Pill.new([&"next"])


func _init() -> void:
	_tray.alive = false # Not a text box.
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_tray)
	_tray.mouse_filter = MOUSE_FILTER_STOP
	for end: Pill in [_left, _right]:
		add_child(end)
		end.visible = false


static func tall() -> float:
	return 74.0 if Cloth.compact else 92.0


## Lies down in the middle of the screen, a little to the left, without
## reaching the corner that's kept for the marigold button.
func _lie(wide: float, spare := 0.0) -> void:
	_tray.size = Vector2(wide, tall())
	var middle: float = (get_parent() as Control).size.x / 2.0 - position.x - (40.0 if Cloth.compact else 60.0)
	var x := clampf(middle - wide / 2.0, 0.0, maxf(size.x - wide - spare, 0.0))
	_tray.position = Vector2(x, size.y - tall()).round()


## Puts the two shoulder buttons at the ends of something.
func _shoulders(along: Rect2, on: bool) -> void:
	_left.visible = on and Controls.steers()
	_right.visible = _left.visible
	if not _left.visible:
		return
	for end: Pill in [_left, _right]:
		end.size = end.get_combined_minimum_size()
	_left.position = Vector2(along.position.x - _left.size.x - 8.0, along.get_center().y - _left.size.y / 2.0)
	_right.position = Vector2(along.end.x + 8.0, along.get_center().y - _right.size.y / 2.0)
