class_name FeltPatch
extends Container
## A piece of felt with a cut edge, a thickness, a shadow and stitches. Put its
## contents in with fill(). The top layer can sink, which is how presses feel.

var cloth := &"milk"
var edge := &"cut"
var stitch := &"running"
var lift := 5.0
var corner := 22.0
var padding := Vector4(24, 16, 24, 18) # Left, top, right, bottom.
## How far the top layer is pushed in. Negative floats up.
var sink := 0.0:
	set(value):
		sink = value
		_face.position.y = value

var _face := Control.new()
var _inside := MarginContainer.new()
var _seed := 0
var _outline := PackedVector2Array()
var _threads := PackedVector2Array()
var _fuzz := PackedVector2Array()
var _cut_for: Array = []

static var _next_seed := 7


func _init(of_cloth := &"milk") -> void:
	cloth = of_cloth
	_next_seed += 13
	_seed = _next_seed
	mouse_filter = MOUSE_FILTER_IGNORE
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_face.texture_repeat = TEXTURE_REPEAT_ENABLED
	_inside.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_face, false, INTERNAL_MODE_FRONT)
	_face.add_child(_inside)
	_inside.set_anchors_preset(PRESET_FULL_RECT)
	_inside.minimum_size_changed.connect(update_minimum_size)
	_face.draw.connect(_draw_face)


func _ready() -> void:
	_pad()


## Sets the contents, replacing whatever was there.
func fill(content: Control) -> FeltPatch:
	for old in _inside.get_children():
		_inside.remove_child(old)
		old.queue_free()
	_inside.add_child(content)
	return self


func look(of_cloth: StringName, of_stitch: StringName) -> void:
	if cloth == of_cloth and stitch == of_stitch:
		return
	cloth = of_cloth
	stitch = of_stitch
	refresh()


func refresh() -> void:
	_cut_for = []
	_pad()
	queue_redraw()
	_face.queue_redraw()


func _pad() -> void:
	var sides: Array[String] = ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	for i in 4:
		_inside.add_theme_constant_override(sides[i], int(padding[i]))


func _get_minimum_size() -> Vector2:
	return _inside.get_combined_minimum_size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_face.size = size
		_face.position = Vector2(0, sink)
	elif what == NOTIFICATION_RESIZED:
		_face.queue_redraw()


func _cut() -> void:
	var now := [size, edge, stitch, corner, lift]
	if now == _cut_for:
		return
	_cut_for = now
	var shape := FeltShape.new(size, corner)
	var fine := size.y < 54.0 and lift <= 2.0
	_outline = shape.outline(edge, _seed)
	_threads = shape.stitches(stitch, (5.0 if fine else 7.0) if edge == &"cut" else 12.0, _seed, fine)
	_fuzz = PackedVector2Array() if edge == &"pinked" or Party.settings.clear else shape.fuzz(_seed)


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	_cut()
	if lift <= 0.0:
		return
	var ink := Cloth.color(&"ink")
	var side := ink if Party.settings.clear else ink.lerp(Cloth.color(cloth), 0.62)
	if not Party.settings.clear:
		draw_set_transform(Vector2(0, lift * 1.9 + 2.0))
		draw_colored_polygon(_outline, Color(ink, 0.2))
	draw_set_transform(Vector2(0, lift))
	if not _fuzz.is_empty():
		draw_multiline(_fuzz, side, 0.9)
	draw_colored_polygon(_outline, side)
	draw_set_transform(Vector2.ZERO)


func _draw_face() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	_cut()
	var felt := Cloth.color(cloth)
	var closed := _outline.duplicate()
	closed.append(_outline[0])
	if Party.settings.clear:
		_face.draw_colored_polygon(_outline, felt)
		_face.draw_polyline(closed, Cloth.color(&"ink"), 2.5, true)
	else:
		if not _fuzz.is_empty():
			_face.draw_multiline(_fuzz, felt, 0.9)
		_face.draw_colored_polygon(_outline, felt)
		var grain := PackedVector2Array()
		for point in _outline:
			grain.append((point + Vector2(_seed * 17, _seed * 31)) / 190.0)
		_face.draw_colored_polygon(_outline, Color.WHITE, grain, Cloth.TILE)
		# A pale top edge and a darker bottom one, as if lit from above.
		var light := PackedColorArray()
		for point in closed:
			var down := clampf(point.y / size.y, 0.0, 1.0)
			light.append(Color(1, 1, 1, 0.55 * (1.0 - down / 0.35)) if down < 0.35
				else Color(Cloth.color(&"ink"), 0.28 * maxf(down - 0.7, 0.0) / 0.3))
		_face.draw_polyline_colors(closed, light, 2.4, true)
	if not _threads.is_empty():
		var thick := 2.2 if lift <= 2.0 else 3.0
		_face.draw_set_transform(Vector2(0, 1.6))
		_face.draw_multiline(_threads, Color(Cloth.color(&"ink"), 0.3), thick)
		_face.draw_set_transform(Vector2.ZERO)
		_face.draw_multiline(_threads, Cloth.thread(cloth), thick)
