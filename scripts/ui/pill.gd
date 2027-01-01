class_name Pill
extends PanelContainer
## A small dark pill naming what one real button does. Only for keys and pads.


func _init(actions: Array, words := "") -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Cloth.color(&"ink"), 1.0 if Party.settings.clear else 0.92)
	box.set_corner_radius_all(30)
	box.content_margin_left = 7
	box.content_margin_right = 15 if words != "" else 7
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	add_theme_stylebox_override("panel", box)
	var row := Cloth.row(7)
	add_child(row)
	for action: StringName in actions:
		row.add_child(Glyph.new(action, 29))
	if words != "":
		var said := Cloth.label(words, &"small", Cloth.color(&"milk"))
		said.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(said)
