class_name Kit
extends RefCounted
## Bigger pieces of interface, built from felt buttons.


## A pinked swatch: a picture, a name and one line about what it changes.
static func choice(art: String, named: String, note: String, on: bool, picked: Callable) -> FeltButton:
	var button := FeltButton.new(&"petal")
	button.edge = &"pinked"
	button.corner = 6.0
	button.padding = Vector4(18, 12, 14, 14) if Cloth.compact else Vector4(20, 16, 18, 18)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.accessibility_name = "%s. %s" % [named, note]
	var row := Cloth.row(12)
	row.add_child(Cloth.art(art, 58 if Cloth.compact else 84))
	var words := Cloth.column(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(Cloth.words(named, &"label"))
	words.add_child(Cloth.words(note, &"small"))
	row.add_child(words)
	var pin := Cloth.icon("done", 26)
	pin.modulate.a = 1.0 if on else 0.0
	row.add_child(pin)
	button.fill(row)
	button.chosen = on
	button.pressed.connect(picked)
	return button


## A named row of small cloth squares to pick a color from. Each is one color,
## or a list of them that come together.
static func swatches(named: String, colors: Array, now: int, picked: Callable) -> VBoxContainer:
	var column := Cloth.column(6)
	column.add_child(Cloth.label(named, &"label"))
	var row := Cloth.row(12)
	column.add_child(row)
	for i in colors.size():
		var button := FeltButton.new(&"petal")
		button.edge = &"pinked"
		button.corner = 4.0
		button.padding = Vector4(9, 9, 9, 10)
		button.custom_minimum_size = Vector2(48, 48)
		button.accessibility_name = "%s %d" % [named, i + 1]
		var patch := Cloth.row(0)
		for color: Color in (colors[i].slice(0, 3) if colors[i] is Array else [colors[i]]):
			var strip := ColorRect.new()
			strip.color = color
			strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			patch.add_child(strip)
		button.fill(patch)
		button.chosen = i == now
		button.pressed.connect(picked.bind(i))
		row.add_child(button)
	return column


## A named row of buttons with words on them.
static func options(named: String, words: Array, now: int, picked: Callable) -> VBoxContainer:
	var column := Cloth.column(6)
	column.add_child(Cloth.label(named, &"label"))
	var row := Cloth.row(10)
	column.add_child(row)
	for i in words.size():
		var button := FeltButton.new(&"petal")
		button.padding = Vector4(6, 8, 6, 10)
		button.corner = 16.0
		button.custom_minimum_size = Vector2(48, 48)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.write(words[i], "", &"small" if Cloth.compact else &"label")
		button.chosen = i == now
		button.pressed.connect(picked.bind(i))
		row.add_child(button)
	return column


## A flat label for something a guest wants. Basted until it is granted.
static func wish(text: String, granted: bool) -> FeltPatch:
	var patch := FeltPatch.new(&"jade" if granted else &"milk")
	patch.stitch = &"cross" if granted else &"baste"
	patch.lift = 2.0
	patch.corner = 18.0
	patch.padding = Vector4(12, 7, 14, 9)
	var row := Cloth.row(8)
	row.add_child(Cloth.icon("done" if granted else "guests", 20 if Cloth.compact else 24))
	row.add_child(Cloth.label(text, &"small", Cloth.on(patch.cloth)))
	patch.fill(row)
	patch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return patch
