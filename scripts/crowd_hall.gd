class_name CrowdHall
extends FiestaRoom
## A hall for a big party: the dance floor in the middle, quilted steps around
## it, and room for hundreds. The guests nearest the floor get in first.

const STEP := 0.2

var _around := Vector2.ZERO


## Rings is how many rows of guests fit around the dance floor.
static func open(rings: float) -> CrowdHall:
	var map := []
	for row in 6:
		map.append(["........", "...M....", "...c....", "...c....", "...c....", "...c...."][row])
	var hall := CrowdHall.new()
	hall.rules = PlacementRules.new({"map": map, "pieces": [], "wishes": {}})
	hall._around = Vector2(rings, rings) * 0.62 + Vector2(0.55, 0.45)
	return hall


func bounds() -> Rect2:
	var half := Vector2(rules.size) / 2.0
	var front := minf(_around.y, 2.4)
	return Rect2(-half.x - _around.x, -half.y - _around.y, rules.size.x + _around.x * 2.0, rules.size.y + _around.y + front)


## Every place to stand, best first. Back and side rows stand on steps.
func places(many: int) -> Array[Transform3D]:
	var spots := []
	var half := Vector2(rules.size) / 2.0
	var room := bounds().grow(-0.32)
	var row := 0
	var z := room.position.y
	while z <= room.end.y:
		var x := room.position.x + (0.3 if row % 2 else 0.0)
		while x <= room.end.x:
			var out := maxf(absf(x) - half.x, absf(z) - half.y)
			if out > 0.22 and not (z > 0 and absf(x - center(rules.mark).x) < 0.75): # Leaves the way in open.
				var jitter := Vector2(sin(x * 37.0 + z * 11.0), cos(x * 17.0 - z * 29.0)) * 0.07
				spots.append([out + (0.9 if z > half.y else 0.0), Vector3(x + jitter.x, _floor_at(x, z), z + jitter.y)])
			x += 0.62
		z += 0.6
		row += 1
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var found: Array[Transform3D] = []
	var mark := center(rules.mark)
	for spot: Array in spots.slice(0, many):
		var way: Vector3 = mark - spot[1]
		found.append(Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), spot[1]))
	return found


func _floor_at(x: float, z: float) -> float:
	var half := Vector2(rules.size) / 2.0
	var out := maxf(absf(x) - half.x, -z - half.y)
	return BOARD + STEP * clampf(floorf((out - 0.95) / 1.2) + 1.0, 0.0, 5.0) if out > 0.0 else BOARD


func _build_table() -> void:
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://shaders/wood.gdshader")
	wood.set_shader_parameter(&"fibers", Felt.fibers())
	var top := PlaneMesh.new()
	top.size = Vector2(90, 70)
	Felt.add(self, top, wood, Vector3(0, -0.31, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_floor() -> void:
	super()
	var room := bounds()
	var half := Vector2(rules.size) / 2.0
	var cloths := [Felt.patterned(Felt.Pattern.GINGHAM, Color("5fb0aa"), Color("4f9a98"), 3.0), Felt.patterned(Felt.Pattern.DOTS, Color("d98799"), Color("ecd0c8"), 3.5),
		Felt.patterned(Felt.Pattern.GINGHAM, Color("e2b45c"), Color("d59a3d"), 3.0), Felt.patterned(Felt.Pattern.DOTS, Color("9a83bd"), Color("c3b2dc"), 3.5), Felt.material(TEAL, false)]
	for i in 5:
		var gap := 0.95 + i * 1.2
		var top := BOARD + STEP * (i + 1)
		var tall := STEP
		var back := room.position.y
		if half.y + gap < -back:
			var deep := -back - half.y - gap
			Felt.add(self, Felt.box(Vector3(room.size.x, tall, deep)), cloths[i], Vector3(0, top - tall / 2, back + deep / 2))
		var wide := room.end.x - half.x - gap
		if wide > 0:
			for side: int in [-1, 1]:
				var from := -half.y - gap
				Felt.add(self, Felt.box(Vector3(wide, tall, room.end.y - maxf(from, back))), cloths[i],
					Vector3(side * (room.end.x - wide / 2), top - tall / 2 - 0.001, (room.end.y + maxf(from, back)) / 2))


func _build_walls() -> void:
	var before := get_child_count()
	super()
	_raise(before)


func _build_window() -> void:
	var before := get_child_count()
	super()
	_raise(before)


func _build_party() -> void:
	var before := get_child_count()
	super()
	_raise(before)


## The wall stands on the top step.
func _raise(from: int) -> void:
	var up := _floor_at(0, bounds().position.y + 0.1) - BOARD
	for i in range(from, get_child_count()):
		(get_child(i) as Node3D).position.y += up
