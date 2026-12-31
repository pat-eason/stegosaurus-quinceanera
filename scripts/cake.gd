class_name Cake
extends Node3D
## Tío's masterpiece: three wobbly felt tiers on a skirted table.

const TIERS := [[0.28, 0.137], [0.204, 0.118], [0.125, 0.098]]
const RASPBERRY := Color("bc3056")
const BUTTERCREAM := Color("f7ead2")
const LILAC := Color("a886cc")
const CARAMEL := Color("84311f")

## Felt colors for the three tiers.
const ICINGS := [
	[Color("e57b91"), Color("f0d9a8"), Color("e992a8")], [Color("8fd0e6"), Color("fff3dc"), Color("a886cc")],
	[Color("f3b63f"), Color("ee7f9f"), Color("e2694f")], [Color("a9d28a"), Color("fbe3b0"), Color("ee94b1")],
]

## Which icing and topper to make. Every cake in the game is the same cake.
static var icing_choice := 0
static var topper_choice := 0

var tiers: Array[Node3D] = []

var _lean := Vector2.ZERO
var _lean_speed := Vector2.ZERO
var _last := Vector3.INF
var _last_motion := Vector3.ZERO


func _ready() -> void:
	# A low stand towards the front of the square keeps Abuela's feet in view.
	position.z = -0.105
	var cloth := Felt.patterned(Felt.Pattern.GINGHAM, Color("fff6e6"), Color("4fa7a3"), 10.0)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.113), Vector2(0.34, 0.113),
		Vector2(0.351, 0.084), Vector2(0.362, 0.005)], 13, 0.02), cloth)
	var lace := Felt.material(Color("f5e8d2"), false)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.125), Vector2(0.35, 0.124),
		Vector2(0.365, 0.116), Vector2(0.371, 0.088)], 18, 0.013), lace)
	Felt.stitch_ring(self, Vector3(0, 0.097, 0), 0.37, 36, Vector3(0.03, 0.011, 0.011), false, Color("e0578a"))
	Felt.add(self, Felt.tube(0.336, 0.34, 0.023), Felt.material(Color("895337"), false), Vector3(0, 0.134, 0))
	Felt.add(self, Felt.tube(0.322, 0.328, 0.014), Felt.shiny(Color("d9a441")), Vector3(0, 0.15, 0))
	Felt.merge(self)
	var colors: Array = ICINGS[icing_choice]
	var icing := Felt.material(BUTTERCREAM.lerp(colors[0], 0.21), false)
	var swirl := Felt.lathe([Vector2(0, 0.058), Vector2(0.02, 0.054), Vector2(0.034, 0.042),
		Vector2(0.04, 0.021), Vector2(0.031, 0.0)], 4, 0.0025, 12)
	var height := 0.157
	for i in 3:
		var tier := Node3D.new()
		tier.position.y = height
		tiers.append(tier)
		_build_tier(tier, i, colors, icing, swirl)
		height = TIERS[i][1]
	_crumbs(tiers[0], TIERS[0][1])
	_build_topper(tiers[2], TIERS[2][1])
	# Join each tier before stacking them so it can still sway or be eaten.
	var parent: Node3D = self
	for tier in tiers:
		Felt.merge(tier)
		parent.add_child(tier)
		parent = tier


func _build_tier(tier: Node3D, i: int, colors: Array, icing: Material, swirl: Mesh) -> void:
	var radius: float = TIERS[i][0]
	var tall: float = TIERS[i][1]
	Felt.add(tier, Felt.lathe([Vector2(0.0, tall), Vector2(radius * 0.92, tall), Vector2(radius, tall * 0.86),
		Vector2(radius * 1.03, tall * 0.4), Vector2(radius, 0.0)], 0, 0.0, 32), Felt.material(colors[i]))
	Felt.add(tier, _drips(radius, tall, 8 - i), icing)
	# A jam stripe, sewn round the middle.
	var jam := Felt.hoop(radius - 0.002, radius + 0.014)
	jam.ring_segments = 6
	Felt.add(tier, jam, Felt.material(RASPBERRY, false), Vector3(0, tall * 0.37, 0))
	# Place the button flowers in the valleys between swirls.
	var count: int = [12, 9, 6][i]
	for k: int in [4, 3, 0][i]:
		var angle := TAU * (k * 3 + 1.5) / count
		var at := Vector3(sin(angle), 0, cos(angle)) * (radius + 0.013)
		at.y = tall * 0.42
		_flower(tier, at, angle, 1.0 - 0.13 * i, [RASPBERRY, LILAC][k % 2])
	# The piping shares the icing's mesh after merging.
	var piping := Felt.material([BUTTERCREAM, colors[0], colors[2]][i], false)
	var shape := Vector3(1.38, 1.0 - 0.08 * i, 0.92)
	for k in count:
		var angle := TAU * k / count
		var at := Vector3(sin(angle), 0, cos(angle)) * radius * 1.075
		Felt.add(tier, swirl, piping, at, shape, Vector3(0, rad_to_deg(angle), 0))


## The middle tier hides these until the cousins get to it.
func _crumbs(tier: Node3D, tall: float) -> void:
	var crumb := Felt.ball(0.016)
	crumb.radial_segments = 6
	crumb.rings = 2
	var sponge := Felt.material(Color("d89a56"), false)
	var jam := Felt.material(RASPBERRY, false)
	var surface := Vector3.UP * (tall + 0.016)
	for spot: Vector3 in [Vector3(-0.09, 1.3, 0.067), Vector3(0.11, 0.71, -0.03), Vector3(0.025, 1, -0.115)]:
		var at := surface + Vector3(spot.x, 0, spot.z)
		var scatter := Vector3(spot.z, 0, -spot.x) * 0.31
		Felt.add(tier, crumb, sponge, at, Vector3(1.3, 1, 0.9) * spot.y)
		Felt.add(tier, crumb, sponge, at + scatter, Vector3.ONE * 0.52)
		Felt.add(tier, crumb, jam, at - scatter, Vector3.ONE * 0.7)


func _flower(tier: Node3D, at: Vector3, angle: float, size: float, color: Color) -> void:
	var flower := Node3D.new()
	flower.position = at
	flower.rotation.y = angle
	flower.scale = Vector3.ONE * size
	tier.add_child(flower)
	var petal := Felt.material(color, false)
	var puff := Felt.ball(0.02)
	puff.rings = 3
	for p in 5:
		var turn := TAU * p / 5
		Felt.add(flower, puff, petal, Vector3(sin(turn) * 0.024, cos(turn) * 0.024, 0.006), Vector3(1, 1, 0.55))
	Felt.button(flower, Vector3(0, 0, 0.016), Vector3(90, 0, 0), 0.014, Color("fff0d6"))


## Round the shoulder and tuck the dripping hem back into the sponge.
func _drips(radius: float, tall: float, count: int) -> ArrayMesh:
	var around := count * 8
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in around:
		var angle := TAU * a / around
		var run := 0.5 + 0.5 * cos(angle * count + 0.6 * sin(angle * 2.0))
		var bottom := tall * (0.77 - 0.32 * run * (0.8 + 0.2 * sin(angle * 3.0)))
		var profile := [Vector2(0, tall + 0.014), Vector2(radius - 0.026, tall + 0.014),
			Vector2(radius, tall + 0.009), Vector2(radius + 0.014, tall - 0.004),
			Vector2(radius + 0.019, bottom + 0.012), Vector2(radius + 0.016, bottom + 0.004),
			Vector2(radius + 0.009, bottom), Vector2(radius - 0.003, bottom + 0.004)]
		for point: Vector2 in profile:
			tool.add_vertex(Vector3(sin(angle) * point.x, point.y, cos(angle) * point.x))
		for r in profile.size() - 1:
			var i := a * profile.size() + r
			var j := (a + 1) % around * profile.size() + r
			for corner: int in [i, j, i + 1, j, j + 1, i + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


func _build_topper(tier: Node3D, tall: float) -> void:
	# Tip the padded cutouts up towards the player.
	var topper := Node3D.new()
	topper.position = Vector3(0, tall + 0.032, -0.107)
	topper.rotation = Vector3(-0.27, PI, 0)
	tier.add_child(topper)
	match topper_choice:
		0:
			_stroke(topper, Vector2(-0.1, 0.108), Vector2(-0.021, 0.0))
			_stroke(topper, Vector2(-0.099, 0.0), Vector2(-0.025, 0.112))
			_stroke(topper, Vector2(0.019, 0.11), Vector2(0.058, 0.0))
			_stroke(topper, Vector2(0.058, 0.0), Vector2(0.105, 0.115))
		1:
			var heart := _heart()
			Felt.add(topper, heart, Felt.material(RASPBERRY, false), Vector3(0, 0.055, 0))
			Felt.add(topper, heart, Felt.material(Color("ff7693"), false),
				Vector3(0, 0.055, 0.009), Vector3(0.8, 0.8, 1))
			Felt.button(topper, Vector3(0, 0.055, 0.032), Vector3(90, 0, 0), 0.019, BUTTERCREAM)
		2:
			for i in range(-1, 2):
				var height := 0.155 if i == 0 else 0.116
				var at := Vector3(0.047 * i, -0.021, 0.014 if i == 0 else 0.0)
				var turn := Vector3(26 * i, 90, 0)
				Felt.add(topper, Felt.leaf(height * 0.36, height, 0.017), Felt.material(Color("dc563b"), false),
					at, Vector3.ONE, turn)
				Felt.add(topper, Felt.leaf(height * 0.25, height * 0.76, 0.025), Felt.material(Color("ffb327"), false),
					at + Vector3(0, 0.009, 0.004), Vector3.ONE, turn)
	var wax := Felt.wrapped(Felt.Pattern.STRIPES, Color("fff8ea"), RASPBERRY, 1.0)
	var candle := _candle()
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color("ff7826")
	flame.emission_enabled = true
	flame.emission = Color("fa5114")
	var spacing := 0.038 if topper_choice == 1 else 0.063
	for side: int in [-1, 1]:
		_flower(tier, Vector3(spacing * side, tall + 0.018, -0.124), PI, 0.64, RASPBERRY)
		var base := Vector3(0.169 * side, 0.006, -0.075)
		Felt.add(tier, candle, wax, base)
		Felt.add(tier, Felt.tube(0.003, 0.003, 0.016), Felt.material(CARAMEL, false), base + Vector3.UP * 0.177)
		Felt.add(tier, Felt.leaf(0.021, 0.065, 0.015), flame, base + Vector3.UP * 0.182,
			Vector3.ONE, Vector3(0, 90, 7 * side))
		Felt.add(tier, Felt.leaf(0.012, 0.04, 0.01), Felt.material(Color("ffce45"), false), base + Vector3(0, 0.182, -0.011),
			Vector3.ONE, Vector3(0, 90, 7 * side))


## Mirror the hand-cut edge about the fold and pad both faces.
func _heart() -> ArrayMesh:
	var edge: Array[Vector3] = [Vector3(0, 0.037, 0), Vector3(0.017, 0.056, 0),
		Vector3(0.036, 0.068, 0), Vector3(0.058, 0.069, 0), Vector3(0.079, 0.062, 0),
		Vector3(0.094, 0.044, 0), Vector3(0.099, 0.022, 0), Vector3(0.094, 0.002, 0),
		Vector3(0.079, -0.018, 0), Vector3(0.043, -0.048, 0), Vector3(0, -0.083, 0)]
	for i in range(edge.size() - 2, 0, -1):
		edge.append(Vector3(-edge[i].x, edge[i].y, 0))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1, 1]:
		for i in edge.size():
			tool.add_vertex(Vector3(0, 0, 0.024 * side))
			tool.add_vertex(edge[i])
			tool.add_vertex(edge[(i + side) % edge.size()])
	tool.generate_normals()
	return tool.commit()


## Wind the stripe around the wax three times.
func _candle() -> ArrayMesh:
	var mesh := Felt.lathe([Vector2(0, 0.174), Vector2(0.015, 0.174),
		Vector2(0.017, 0.172), Vector2(0.017, 0)], 0, 0, 12)
	var arrays := mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in uvs.size():
		uvs[i].x += 3.0 * uvs[i].y / 0.174
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _stroke(letters: Node3D, a: Vector2, b: Vector2) -> void:
	var at := Vector3(a.x + b.x, a.y + b.y, 0) * 0.5
	var turn := Vector3(0, 0, rad_to_deg((b - a).angle()) - 90)
	var length := a.distance_to(b)
	Felt.add(letters, Felt.pill(0.021, length + 0.042), Felt.material(CARAMEL, false), at, Vector3.ONE, turn)
	Felt.add(letters, Felt.pill(0.013, length + 0.026), Felt.material(Color("ffb327"), false),
		at + Vector3.BACK * 0.013, Vector3.ONE, turn)
	var thread := Felt.pill(0.0035, 0.017)
	thread.radial_segments = 5
	thread.rings = 1
	for t: float in [0.08, 0.3, 0.7, 0.92]:
		var stitch := a.lerp(b, t)
		Felt.add(letters, thread, Felt.material(BUTTERCREAM, false), Vector3(stitch.x, stitch.y, 0.026), Vector3.ONE, turn)


## The tiers sway like a stack that was never quite straight.
func _process(frame_delta: float) -> void:
	if not Pace.ticks(frame_delta):
		return
	var delta := minf(Pace.delta, 0.034) # Stiff springs need small steps.
	if _last == Vector3.INF:
		_last = global_position
	var motion := (global_position - _last) / delta
	var shove := global_basis.orthonormalized().inverse() * (motion - _last_motion).limit_length(3.0)
	_last = global_position
	_last_motion = motion
	_lean_speed += (Vector2(-shove.x, -shove.z) * 0.10) - (_lean * 90.0 + _lean_speed * 3.5) * delta
	_lean = (_lean + _lean_speed * delta).limit_length(0.16)
	for i in tiers.size():
		tiers[i].rotation.z = -_lean.x * (0.6 + i * 0.4) + [0.0, 0.025, -0.04][i]
		tiers[i].rotation.x = _lean.y * (0.6 + i * 0.4)


## Sets the tiers wobbling without moving the table.
func wobble(amount: float) -> void:
	_lean_speed += Vector2(amount, amount * 0.4)
