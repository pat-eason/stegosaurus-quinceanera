class_name FeltShape
extends RefCounted
## Outlines and stitches for a felt patch of any size. Walks around a rounded
## rectangle so every edge and stitch can follow it.

var width: float
var height: float
var radius: float
var length: float


func _init(area: Vector2, corner: float) -> void:
	width = area.x
	height = area.y
	radius = maxf(1.0, minf(corner, minf(width, height) / 2.0))
	length = 2.0 * (width + height - 4.0 * radius) + TAU * radius


## The point and outward direction at a distance around the edge.
func at(along: float) -> Array[Vector2]:
	var s := fposmod(along, length)
	var quarter := PI * radius / 2.0
	var across := width - 2.0 * radius
	var down := height - 2.0 * radius
	if s <= across:
		return [Vector2(radius + s, 0), Vector2.UP]
	s -= across
	if s <= quarter:
		return _arc(Vector2(width - radius, radius), s / radius - PI / 2.0)
	s -= quarter
	if s <= down:
		return [Vector2(width, radius + s), Vector2.RIGHT]
	s -= down
	if s <= quarter:
		return _arc(Vector2(width - radius, height - radius), s / radius)
	s -= quarter
	if s <= across:
		return [Vector2(width - radius - s, height), Vector2.DOWN]
	s -= across
	if s <= quarter:
		return _arc(Vector2(radius, height - radius), PI / 2.0 + s / radius)
	s -= quarter
	if s <= down:
		return [Vector2(0, height - radius - s), Vector2.LEFT]
	s -= down
	return _arc(Vector2(radius, radius), PI + s / radius)


func _arc(center: Vector2, angle: float) -> Array[Vector2]:
	var out := Vector2.from_angle(angle)
	return [center + out * radius, out]


## The one soft patch that talking and choosing happen on: a long blob, a
## little fuller on one side.
static func blob(area: Vector2) -> PackedVector2Array:
	var w := area.x
	var h := area.y
	var a := minf(h * 0.5, w * 0.3)
	var bends := [
		[Vector2(a * 0.75, h * 0.06), Vector2(w * 0.3, h * -0.035), Vector2(w * 0.7, h * -0.02), Vector2(w - a * 0.8, h * 0.07)],
		[Vector2(w - a * 0.8, h * 0.07), Vector2(w + a * 0.06, h * 0.14), Vector2(w + a * 0.1, h * 0.84), Vector2(w - a * 0.7, h * 0.95)],
		[Vector2(w - a * 0.7, h * 0.95), Vector2(w * 0.7, h * 1.03), Vector2(w * 0.3, h * 1.03), Vector2(a * 0.8, h * 0.95)],
		[Vector2(a * 0.8, h * 0.95), Vector2(a * -0.1, h * 0.86), Vector2(a * -0.06, h * 0.13), Vector2(a * 0.75, h * 0.06)],
	]
	var points := PackedVector2Array()
	for bend: Array in bends:
		for i in 24:
			points.append((bend[0] as Vector2).bezier_interpolate(bend[1], bend[2], bend[3], i / 24.0))
	return points


## Short loose fibers all the way around any shape, as pairs of points.
static func fuzz_along(shape: PackedVector2Array, random_seed: int) -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed + 99
	var lines := PackedVector2Array()
	var left := 0.0
	for i in shape.size():
		var from := shape[i]
		var to := shape[(i + 1) % shape.size()]
		var long := from.distance_to(to)
		if long < 0.01:
			continue
		var along := (to - from) / long
		var out := Vector2(along.y, -along.x)
		while left < long:
			var root := from + along * left - out * 2.0
			lines.append(root)
			lines.append(root + out * (2.8 + random.randf() * 1.7) + along * (random.randf() - 0.5) * 3.0)
			left += 1.8 + random.randf() * 2.0
		left -= long
	return lines


## "cut" is a wobbly hand cut, "pinked" is zigzag, "scallop" is for party moments.
func outline(edge: StringName, random_seed: int) -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var a := random.randf() * TAU
	var b := random.randf() * TAU
	var points := PackedVector2Array()
	var slow := maxf(2.0, roundf(length / 95.0))
	var quick := maxf(3.0, roundf(length / 38.0))
	var wobble := minf(1.5, minf(width, height) / 40.0)
	var count := maxi(24, roundi(length / 6.0))
	if edge == &"pinked":
		count = maxi(8, roundi(length / 11.0)) * 2
	elif edge == &"scallop":
		count = maxi(6, roundi(length / 24.0)) * 9
	for i in count:
		var spot := at(i * length / count)
		var out := 0.0
		match edge:
			&"pinked": out = -5.0 if i % 2 else 0.0
			&"scallop": out = -6.0 + 6.5 * absf(sin(PI * i / 9.0))
			_: out = wobble * (sin(TAU * i / count * slow + a) + 0.6 * sin(TAU * i / count * quick + b)) - 0.8
		points.append(spot[0] + spot[1] * out)
	return points


## Loose fibers around the edge, as pairs of points.
func fuzz(random_seed: int) -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed + 99
	var lines := PackedVector2Array()
	var s := 0.0
	while s < length:
		var spot := at(s)
		var from := spot[0] - spot[1] * 2.5
		lines.append(from)
		lines.append(from + spot[1] * (3.1 + random.randf() * 1.3)
			+ spot[1].orthogonal() * (random.randf() - 0.5) * 5.0)
		s += 4.0 + random.randf() * 6.0
	return lines


## Stitches as pairs of points. The kind of stitch tells you the state.
func stitches(kind: StringName, inset: float, random_seed: int, fine: bool) -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed + 5
	var lines := PackedVector2Array()
	if kind == &"none":
		return lines
	if kind == &"blanket":
		var count := maxi(8, roundi(length / 12.0))
		for i in count:
			var spot := at(i * length / count)
			var reach := (5.0 if minf(width, height) < 80.0 else 8.5) + random.randf() * 2.0
			lines.append(spot[0] - spot[1] * 0.5)
			lines.append(spot[0] - spot[1] * (0.5 + reach))
		return lines
	var inner := Vector2(width, height) - Vector2.ONE * 2.0 * inset
	if inner.x < 14.0 or inner.y < 10.0:
		return lines
	var track := FeltShape.new(inner, maxf(3.0, radius - inset))
	var shift := Vector2.ONE * inset
	if kind == &"cross":
		var count := maxi(6, roundi(track.length / (10.0 if fine else 15.0)))
		var arm := 2.0 if fine else 3.6
		for i in count:
			var middle := track.at(i * track.length / count)[0] + shift
			lines.append_array([middle - Vector2(arm, arm), middle + Vector2(arm, arm),
				middle + Vector2(arm, -arm), middle + Vector2(-arm, arm)])
		return lines
	var loose := kind == &"baste"
	var pitch := (20.0 if fine else 27.0) if loose else (10.0 if fine else 14.0)
	var long := (11.0 if fine else 15.0) if loose else (5.5 if fine else 8.0)
	var count := maxi(4, roundi(track.length / pitch))
	for i in count:
		var s := i * track.length / count + (random.randf() - 0.5) * (5.0 if loose else 1.6)
		for end: float in [0.0, long]:
			var spot := track.at(s + end)
			lines.append(spot[0] + shift + spot[1] * (random.randf() - 0.5) * (4.0 if loose else 1.0))
	return lines
