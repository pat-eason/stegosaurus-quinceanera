class_name Dust
extends RefCounted
## The dust on one thing, and how much of it is left. It keeps a small picture
## of the thing from where the player sits, and sweeping rubs that picture out.

signal finished

const SHADER := preload("res://shaders/dust.gdshader")
const CELL := 0.045
## Done when this little is left and none of it is a patch anybody would see.
const ENOUGH := 0.09
const CRUMBS := 0.02

const FILM := 118 # What the first pass leaves on something to be polished.
const GONE := 60

var done := false
var touched := false # Swept a little, so worth remembering.
## Where it is, as the player sees it.
var bounds: Rect2
var depth := 0.0

var _size: Vector2i
var _dirt := PackedByteArray()
var _inside := PackedByteArray()
## Two coats: lint, then a dull film that wants a second pass.
var _polished := false
var _passed := PackedInt32Array()
var _total := 0
var _left := 0
var _picture: ImageTexture
var _look := ShaderMaterial.new()
var _parts: Array[GeometryInstance3D] = []
var _stale := false


## Dust over every part under a node, seen from a fixed eye. Scale is the
## distance at which the picture is life size.
func _init(over: Node3D, eye: Transform3D, scale: float, lint := Color("7d726c"), polished := false, shader := SHADER) -> void:
	_polished = polished
	_gather(over)
	var view := eye.affine_inverse()
	var triangles := PackedVector2Array()
	var box := Rect2()
	var first := true
	for part in _parts:
		if not part is MeshInstance3D or not part.mesh:
			continue
		var place := view * part.global_transform
		for point: Vector3 in place * (part.mesh as Mesh).get_faces():
			var flat := Vector2(point.x, point.y) / -point.z * scale
			triangles.append(flat)
			depth += -point.z
			box = Rect2(flat, Vector2.ZERO) if first else box.expand(flat)
			first = false
	depth /= maxf(triangles.size(), 1.0)
	bounds = box.grow(CELL * 2.0)
	_size = Vector2i((bounds.size / CELL).ceil()).max(Vector2i.ONE)
	bounds.size = Vector2(_size) * CELL
	_inside.resize(_size.x * _size.y)
	for i in range(0, triangles.size(), 3):
		_fill(triangles[i], triangles[i + 1], triangles[i + 2])
	_dirt.resize(_inside.size())
	for i in _inside.size():
		if _inside[i]:
			_total += 1
	_dirt = _inside.duplicate()
	_soften()
	_left = _total
	_passed.resize(_dirt.size())
	_picture = ImageTexture.create_from_image(_image())
	_look.shader = shader
	_look.set_shader_parameter(&"mask", _picture)
	_look.set_shader_parameter(&"polished", polished)
	_look.set_shader_parameter(&"wiped", 0.0)
	_look.set_shader_parameter(&"flash", 0.0)
	_look.set_shader_parameter(&"lint", lint)
	_look.set_shader_parameter(&"lint_light", lint.lightened(0.28))
	_look.set_shader_parameter(&"fibers", Felt.fibers())
	_look.set_shader_parameter(&"view", Projection(view))
	_look.set_shader_parameter(&"scale", scale)
	_look.set_shader_parameter(&"corner", bounds.position)
	_look.set_shader_parameter(&"span", bounds.size)
	for part in _parts:
		part.material_overlay = _look


func _gather(node: Node) -> void:
	if node is GeometryInstance3D:
		_parts.append(node)
	for child in node.get_children():
		_gather(child)


func _fill(a: Vector2, b: Vector2, c: Vector2) -> void:
	a = (a - bounds.position) / CELL
	b = (b - bounds.position) / CELL
	c = (c - bounds.position) / CELL
	_inside[int(a.y) * _size.x + int(a.x)] = 255
	var low := a.min(b).min(c)
	var high := a.max(b).max(c)
	if high.x - low.x < 1.0 and high.y - low.y < 1.0:
		return
	var area := (b - a).cross(c - a)
	if absf(area) < 0.001:
		return
	for y in range(int(low.y), int(high.y) + 1):
		for x in range(int(low.x), int(high.x) + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var u := (b - a).cross(p - a) / area
			var v := (c - b).cross(p - b) / area
			var w := (a - c).cross(p - c) / area
			if u >= -0.05 and v >= -0.05 and w >= -0.05:
				_inside[y * _size.x + x] = 255


## Dust reaches a little past the edge, so no rim of clean cloth shows.
func _soften() -> void:
	for y in _size.y:
		for x in _size.x:
			var i := y * _size.x + x
			if _inside[i]:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := Vector2i(x, y) + step
				if next.x >= 0 and next.y >= 0 and next.x < _size.x and next.y < _size.y and _inside[next.y * _size.x + next.x]:
					_dirt[i] = 255
					break


func _image() -> Image:
	return Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, _dirt)


## True where this thing itself is, dusty or not.
func covers(at: Vector2) -> bool:
	if not bounds.has_point(at):
		return false
	var cell := Vector2i((at - bounds.position) / CELL)
	return _inside[cell.y * _size.x + cell.x] > 0


## Rubs out the dust along a stroke. The pass is a number that changes each time
## the brush turns back, because a film only gives way to a new pass. Returns
## how many cells changed.
func sweep(from: Vector2, to: Vector2, radius: float, rub := 0) -> int:
	if done or not bounds.grow(radius).intersects(Rect2(from, Vector2.ZERO).expand(to).grow(0.001)):
		return 0
	var a := (from - bounds.position) / CELL
	var b := (to - bounds.position) / CELL
	var r := radius / CELL
	var low := Vector2i((a.min(b) - Vector2(r, r)).floor()).max(Vector2i.ZERO)
	var high := Vector2i((a.max(b) + Vector2(r, r)).ceil()).min(_size - Vector2i.ONE)
	var along := b - a
	var length := maxf(along.length_squared(), 0.0001)
	var cleaned := 0
	var changed := 0
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var i := y * _size.x + x
			var was := _dirt[i]
			if was == 0:
				continue
			var p := Vector2(x + 0.5, y + 0.5)
			var t := clampf((p - a).dot(along) / length, 0.0, 1.0)
			var away := p.distance_to(a + along * t) / r
			if away >= 1.0:
				continue
			var now := mini(was, int(255.0 * smoothstep(0.78, 1.0, away)))
			if _polished and (was > FILM or _passed[i] == rub):
				now = clampi(now, mini(was, FILM), 255)
			if now == was:
				continue
			_passed[i] = rub
			_dirt[i] = now
			_stale = true
			changed += 1
			touched = true
			if _inside[i] and was > GONE and now <= GONE:
				cleaned += 1
	_left -= cleaned
	return changed


## Shows the newest sweeping, and finishes the job when it is as good as done.
func settle() -> void:
	if not _stale or done:
		return
	_stale = false
	_picture.update(_image())
	if _left <= _total * CRUMBS or (_left <= _total * ENOUGH and not _patchy()):
		finish()


func to_text() -> String:
	return "%d,%d,%s" % [_size.x, _size.y, Marshalls.raw_to_base64(_dirt.compress(FileAccess.COMPRESSION_DEFLATE))]


## Picks up a half-swept thing where it was left. Anything that doesn't fit is
## ignored, and the thing is simply dusty again.
func from_text(text: String) -> void:
	var parts := text.split(",")
	if parts.size() != 3 or int(parts[0]) != _size.x or int(parts[1]) != _size.y:
		return
	var dirt := Marshalls.base64_to_raw(parts[2]).decompress(_dirt.size(), FileAccess.COMPRESSION_DEFLATE)
	if dirt.size() != _dirt.size():
		return
	_dirt = dirt
	_left = 0
	for i in _dirt.size():
		_left += int(_inside[i] and _dirt[i] > GONE)
	_picture.update(_image())


## Sets how it looks, for shaders with more to say than dust.
func dress(what: StringName, value: Variant) -> void:
	_look.set_shader_parameter(what, value)


func look() -> ShaderMaterial:
	return _look


## True if the film is all that is left here: sprayed, and ready to wipe.
func filmed(at: Vector2) -> bool:
	if not bounds.has_point(at):
		return false
	var cell := Vector2i((at - bounds.position) / CELL)
	return _dirt[cell.y * _size.x + cell.x] <= FILM


## Takes away the dirt wherever this says so, given a point as the player sees it.
func clear_where(hidden: Callable) -> void:
	for y in _size.y:
		for x in _size.x:
			var i := y * _size.x + x
			if _dirt[i] > 0 and hidden.call(bounds.position + Vector2(x + 0.5, y + 0.5) * CELL):
				if _inside[i]:
					_total -= 1
					if _dirt[i] > GONE:
						_left -= 1
				_inside[i] = 0
				_dirt[i] = 0
	_picture.update(_image())


func share_left() -> float:
	return 0.0 if done else _left / maxf(_total, 1.0)


## The nearest dust to a point, as the player sees it, or INF for none.
func nearest(to: Vector2) -> Vector2:
	var best := Vector2.INF
	if done:
		return best
	for y in _size.y:
		for x in _size.x:
			var i := y * _size.x + x
			if _dirt[i] > GONE and _inside[i]:
				var at := bounds.position + Vector2(x + 0.5, y + 0.5) * CELL
				if best == Vector2.INF or at.distance_squared_to(to) < best.distance_squared_to(to):
					best = at
	return best


## True if a whole patch is still gray, rather than a few crumbs.
func _patchy() -> bool:
	for y in range(1, _size.y - 1):
		for x in range(1, _size.x - 1):
			if _dirt[y * _size.x + x] <= GONE:
				continue
			var whole := true
			for near in 9:
				if _dirt[(y + near / 3 - 1) * _size.x + x + near % 3 - 1] <= GONE:
					whole = false
					break
			if whole:
				return true
	return false


func finish() -> void:
	done = true
	finished.emit()


## Wipes the crumbs away and runs a light along the stitches.
func shine(on: Node) -> void:
	var tween := on.create_tween()
	tween.tween_property(_look, "shader_parameter/wiped", 1.0, 0.22).from(0.0)
	tween.parallel().tween_property(_look, "shader_parameter/flash", 1.0, 0.5).from(0.0)
	tween.tween_callback(clear)


## Bare cloth again, with nothing extra left to draw.
func clear() -> void:
	done = true
	for part in _parts:
		if is_instance_valid(part):
			part.material_overlay = null


func glow(amount: float) -> void:
	_look.set_shader_parameter(&"glow", amount)
