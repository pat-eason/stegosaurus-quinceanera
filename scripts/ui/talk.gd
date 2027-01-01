class_name Talk
extends Control
## Somebody talking: one soft patch low on the screen, with their name on a
## tilted tag. A key word or two is colored, so a long line can be skimmed.

signal pressed

## Words worth finding again, most telling first. At most two are colored.
const KEYS := [
	["over there", &"key-jade"], ["beside me", &"key-jade"], ["clear way", &"key"], ["record player", &"key"], ["see the cake", &"key"], ["see her", &"key"],
	["striped balloons", &"key"], ["small one", &"key"], ["bring the chair", &"key"], ["near the", &"key-jade"], ["by the cake", &"key"], ["beside the", &"key-jade"],
	["flowers", &"key"], ["tacos", &"key"], ["DJ", &"key"], ["coat", &"key"], ["pictures", &"key"], ["the tail", &"key-jade"], ["tail", &"key"],
	["the trash", &"key"], ["Paint it", &"key"], ["The list", &"key-jade"], ["the floor", &"key"], ["the family", &"key-jade"], ["skip them", &"key"],
]

## Shows the little arrow that says there's more.
var more := false:
	set(value):
		more = value
		_arrow.visible = value

var _patch := FeltPatch.soft(&"milk", &"blob")
var _tag := FeltPatch.soft(&"jade")
var _words := RichTextLabel.new()
var _arrow := Control.new()
var _long := 0
var _narrow := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for child: Control in [_patch, _tag, _arrow]:
		add_child(child)
		child.mouse_filter = MOUSE_FILTER_IGNORE
	_words.bbcode_enabled = true
	_words.fit_content = true
	_words.scroll_active = false
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.mouse_filter = MOUSE_FILTER_IGNORE
	_words.size_flags_vertical = SIZE_SHRINK_CENTER
	_words.size_flags_horizontal = SIZE_EXPAND_FILL
	_words.add_theme_constant_override("line_separation", 2)
	_patch.fill(_words)
	_tag.rotation_degrees = -3.5
	_arrow.visible = false
	_arrow.draw.connect(func() -> void:
		var gold := Cloth.color(&"ink" if Party.settings.clear else &"marigold")
		var tip := PackedVector2Array([Vector2(3, 3), Vector2(19, 3), Vector2(11, 14)])
		_arrow.draw_colored_polygon(tip, gold)
		tip.append(tip[0])
		_arrow.draw_polyline(tip, gold, 4.0, true))


func tell(who: String, words: String, rosa := false) -> void:
	words = Cloth.plain(words)
	_long = words.length()
	_set_letters(&"body" if _narrow else &"longer" if _long > (88 if Cloth.compact else 150) else &"speech")
	_words.add_theme_color_override("default_color", Cloth.color(&"words"))
	_words.text = colored(words)
	_tag.cloth = &"rosa" if rosa else &"jade"
	_tag.padding = Vector4(16, 4, 16, 6) if Cloth.compact else Vector4(22, 6, 22, 8)
	_tag.fill(Cloth.label(who, &"heading", Cloth.color(&"milk")))
	_tag.refresh()
	_patch.refresh()
	accessibility_name = "%s. %s" % [who, words]


func _set_letters(style: StringName) -> void:
	_words.add_theme_font_override("normal_font", Cloth.font(style))
	_words.add_theme_font_size_override("normal_font_size", Cloth.size(style))


static func colored(words: String) -> String:
	var safe := words.replace("[", "[lb]")
	var found := 0
	var used := ""
	for key: Array in KEYS:
		var at := safe.find(key[0])
		var after := safe.substr(at + String(key[0]).length(), 1)
		if at < 0 or found == 2 or used.contains(key[0]) or after.to_lower() != after.to_upper(): # Whole words only.
			continue
		safe = safe.substr(0, at) + "[color=#%s]%s[/color]" % [Cloth.color(key[1]).to_html(false), key[0]] + safe.substr(at + String(key[0]).length())
		used += key[0]
		found += 1
	return safe


## Sits on the bottom of this area, in the middle of it.
func fit(area: Rect2) -> void:
	var small := Cloth.compact
	var wide := minf(area.size.x, (620.0 if small else 850.0) if _long > 90 else (600.0 if small else 800.0))
	if _narrow != (area.size.x < 500.0):
		_narrow = not _narrow
		_set_letters(&"body" if _narrow else &"longer" if _long > (88 if small else 150) else &"speech")
	var side := 34.0 if _narrow else 48.0 if small else 76.0
	_patch.padding = Vector4(side, 20 if small else 26, side + (14.0 if more else 0.0), 12 if small else 18)
	_patch._pad()
	_words.custom_minimum_size.x = 60
	_patch.size.x = wide
	var tall := maxf(_patch.get_combined_minimum_size().y, 86.0 if small else 104.0)
	_patch.size = Vector2(wide, tall)
	size = _patch.size
	position = Vector2(area.position.x + (area.size.x - wide) / 2.0, area.end.y - tall).round()
	_tag.size = _tag.get_combined_minimum_size()
	_tag.position = Vector2(34 if small else 52, -_tag.size.y * 0.48)
	_arrow.position = Vector2(wide - (58 if small else 84), tall - (30 if small else 40))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			pressed.emit()
