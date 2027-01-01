class_name DecorBox
extends Strip
## The box of decorations, one strip at a time, with undo at its left end.

signal wanted(kind: String)
## Dragged up out of the box, still under the finger. Then where it goes.
signal pulled(kind: String, at: Vector2)
signal dragged(at: Vector2)
signal dropped(at: Vector2)
signal tool_used(tool: StringName)

static var _pictures := {}

var kinds: Array = []
var page := 0

var _buttons := {}
var _pulling := ""
var _fresh := {}
var _in_hand := ""


func _init() -> void:
	super()
	for tool: Array in [[&"undo", "Undo", "undo"], [&"redo", "Redo", "undo"]]:
		var picture := Cloth.icon(tool[2], 26.0)
		picture.flip_h = tool[0] == &"redo"
		var button := FeltButton.disc(picture, tool[1], 48.0 if Cloth.compact else 44.0)
		button.tooltip_text = tool[1]
		button.focus_mode = FOCUS_NONE
		button.visible = false
		button.pressed.connect(func() -> void: tool_used.emit(tool[0]))
		_buttons[tool[0]] = button
		add_child(button)


func fill(with: Array, fresh := {}) -> void:
	kinds = with
	_fresh = fresh
	_show()


## Undo is there once something can be undone, and redo right after undoing.
func can_undo(on: bool, again := false) -> void:
	_buttons[&"undo"].visible = on and not Controls.steers()
	_buttons[&"redo"].visible = again and not Controls.steers()


## Lifts whichever is in hand.
func hold(kind: String) -> void:
	if _in_hand == kind:
		return
	_in_hand = kind
	for button: FeltButton in choices():
		button.marked = button.get_meta(&"kind") == kind


## Fits the box into a stretch of the bottom of the screen.
func fit(area: Rect2) -> void:
	position = area.position
	size = area.size
	_place()


func _wide() -> float:
	return 500.0 if Cloth.compact else 690.0


## Room kept right of the strip for anything that lies there.
func _beside() -> float:
	return 0.0


func _side() -> float:
	return 46.0 if Cloth.compact else 60.0


func _per_page() -> int:
	return 7


func _pages() -> int:
	return ceili(kinds.size() / float(_per_page()))


func _show() -> void:
	page = clampi(page, 0, maxi(_pages() - 1, 0))
	var row := Cloth.row(0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if _pages() > 1:
		row.add_child(_arrow("Earlier", -1, page > 0))
	for i in _per_page():
		var at := page * _per_page() + i
		if at < kinds.size():
			row.add_child(_choice(kinds[at]))
		elif _pages() > 1:
			var gap := Control.new()
			gap.custom_minimum_size = _room()
			gap.mouse_filter = MOUSE_FILTER_IGNORE
			row.add_child(gap)
	if _pages() > 1:
		row.add_child(_arrow("More", 1, page < _pages() - 1))
	_tray.padding = Vector4(14, 0, 14, 0)
	_tray.fill(row)
	_tray.refresh()
	if is_inside_tree():
		_place()


func _room() -> Vector2:
	return Vector2((_wide() - 28.0 - 2.0 * 44.0) / _per_page(), tall())


func _arrow(spoken: String, way: int, on: bool) -> FeltButton:
	var button := FeltButton.item(Chevron.new(way), spoken, Vector2(49 if Cloth.compact else 46, tall()), &"icon")
	button.disabled = not on
	button.modulate.a = 1.0 if on else 0.0
	button.pressed.connect(func() -> void:
		page += way
		_show_kept.call_deferred(way))
	return button


## After turning the page with keys or a pad, the highlight stays at that end.
func _show_kept(way: int) -> void:
	var steered := _tray.is_ancestor_of(get_viewport().gui_get_focus_owner()) if get_viewport().gui_get_focus_owner() else false
	_show()
	if steered:
		var all := choices()
		(all.front() if way > 0 else all.back()).grab_focus()


func _choice(kind: String) -> FeltButton:
	var named: String = Things.facts(Things.family_of(kind), kind).name
	var held: Control = Cloth.picture(_pictures[kind], Vector2.ONE * _side()) if _pictures.has(kind) else Cloth.label(named, &"small")
	return _lay(kind, held, named)


func _lay(kind: String, held: Control, named: String) -> FeltButton:
	var button := FeltButton.item(held, named, _room())
	button.tooltip_text = named
	button.marked = kind == _in_hand
	button.set_meta(&"kind", kind)
	button.pressed.connect(func() -> void:
		if _pulling == "":
			wanted.emit(kind))
	button.gui_input.connect(_pull.bind(button, kind))
	if _fresh.has(kind): # Just turned up.
		var dot := Control.new()
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		dot.draw.connect(func() -> void:
			dot.draw_circle(Vector2(_room().x - 12.0, 16.0), 6.0, Cloth.color(&"marigold"), true, -1.0, true))
		button.add_child(dot)
	return button


## A finger that presses a picture and slides up takes the thing along.
func _pull(event: InputEvent, button: FeltButton, kind: String) -> void:
	if not event is InputEventMouse or kind.begins_with("fabric:"):
		return
	var at: Vector2 = button.get_global_transform() * event.position
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if _pulling == "" and at.y < _tray.global_position.y - 4.0:
			_pulling = kind
			pulled.emit(kind, at)
		elif _pulling != "":
			dragged.emit(at)
	elif event is InputEventMouseButton and not event.pressed and _pulling != "":
		dropped.emit(at)
		_done_pulling.call_deferred() # After the button has had its say.


func _done_pulling() -> void:
	_pulling = ""


func _place() -> void:
	_lie(_wide(), _beside())
	var next := _tray.position + Vector2(-10, tall() / 2.0)
	for tool: StringName in [&"undo", &"redo"]:
		var button: FeltButton = _buttons[tool]
		button.size = button.custom_minimum_size
		if button.visible:
			next.x -= button.size.x
			button.position = Vector2(next.x, next.y - button.size.y / 2.0)
			next.x -= 8.0


## How far up the box reaches.
func top() -> float:
	return global_position.y + _tray.position.y


## The things lying on the strip now.
func choices() -> Array:
	return _tray.find_children("*", "FeltButton", true, false).filter(
		func(b: FeltButton) -> bool: return b.has_meta(&"kind") and not b.is_queued_for_deletion())


func first() -> Control:
	return choices().front()


## Everything the box could ever hold.
func pictured() -> Array:
	return Decor.LIST.keys()


## Photographs every piece once, a few each frame, for the pictures in the box.
func take_pictures() -> void:
	if await Studio.take(self, _pictures, pictured(), Studio.make_thing, Studio.aim_at_thing):
		_show()


## A small marigold arrow: there's more this way.
class Chevron extends Control:
	var way := 1

	func _init(to: int) -> void:
		way = to
		custom_minimum_size = Vector2(14, 20)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var gold := Cloth.color(&"ink" if Party.settings.clear else &"marigold")
		var tip := PackedVector2Array([Vector2(2, 2), Vector2(12, 10), Vector2(2, 18)])
		if way < 0:
			for i in 3:
				tip[i].x = 14.0 - tip[i].x
		draw_colored_polygon(tip, gold)
		tip.append(tip[0])
		draw_polyline(tip, gold, 4.0, true)
