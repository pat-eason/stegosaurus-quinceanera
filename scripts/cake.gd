class_name Cake
extends Node3D
## Tío's masterpiece: three wobbly felt tiers on a skirted table.

const TIERS := [[0.27, 0.17], [0.195, 0.155], [0.125, 0.13]]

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
	var cloth := Felt.patterned(Felt.Pattern.GINGHAM, Color("fff6e6"), Color("4fa7a3"), 9.0)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.27), Vector2(0.30, 0.27), Vector2(0.345, 0.255), Vector2(0.36, 0.14), Vector2(0.385, 0.01)], 13, 0.03), cloth)
	var lace := Felt.material(Color("f5e8d2"), false)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.284), Vector2(0.35, 0.281), Vector2(0.385, 0.25), Vector2(0.395, 0.20)], 18, 0.014), lace)
	Felt.stitch_ring(self, Vector3(0, 0.215, 0), 0.392, 36, Vector3(0.03, 0.011, 0.011), false, Color("e0578a"))
	Felt.add(self, Felt.tube(0.335, 0.335, 0.03), Felt.material(Color("895337"), false), Vector3(0, 0.297, 0))
	Felt.add(self, Felt.tube(0.305, 0.305, 0.03), Felt.shiny(Color("d9a441")), Vector3(0, 0.317, 0))
	var colors: Array = ICINGS[icing_choice]
	var icing := Felt.material(Color("f7ead2"), false)
	var parent: Node3D = self
	var height := 0.33
	for i in 3:
		var tier := Node3D.new()
		tier.position.y = height
		parent.add_child(tier)
		tiers.append(tier)
		parent = tier
		_build_tier(tier, i, colors[i], icing)
		height = TIERS[i][1]
	_build_topper(tiers[2], TIERS[2][1])
	for tier in tiers:
		_join(tier)


## Joins a tier's own parts, leaving the next tier free to sway.
func _join(tier: Node3D) -> void:
	var above: Array[Node] = tier.get_children().filter(func(child: Node) -> bool: return child in tiers)
	for child in above:
		tier.remove_child(child)
	Felt.merge(tier)
	for child in above:
		tier.add_child(child)


func _build_tier(tier: Node3D, i: int, color: Color, icing: Material) -> void:
	var radius: float = TIERS[i][0]
	var tall: float = TIERS[i][1]
	Felt.add(tier, Felt.lathe([Vector2(0.0, tall), Vector2(radius * 0.92, tall), Vector2(radius, tall * 0.86),
		Vector2(radius * 1.03, tall * 0.4), Vector2(radius, 0.0)], 0, 0.0, 28), Felt.material(color))
	# Icing that has run down the side.
	var drip: Array[Vector2] = [Vector2(0.0, tall + 0.012), Vector2(radius * 0.94, tall + 0.012), Vector2(radius * 1.05, tall * 0.86)]
	Felt.add(tier, _drips(drip, 7 - i, tall * 0.42, radius * 1.075), icing)
	# A jam stripe, sewn round the middle.
	Felt.add(tier, Felt.hoop(radius * 0.99, radius * 1.045), Felt.material(Color("b93654"), false), Vector3(0, tall * 0.30, 0))
	# Piped rosettes around the foot of the tier.
	var swirl := Felt.lathe([Vector2(0.0, 0.05), Vector2(0.012, 0.04), Vector2(0.026, 0.02), Vector2(0.032, 0.0)], 5, 0.006, 15)
	var count: int = [16, 12, 8][i]
	var dollops := MultiMesh.new()
	dollops.transform_format = MultiMesh.TRANSFORM_3D
	dollops.mesh = swirl
	dollops.instance_count = count
	for k in count:
		var angle := TAU * k / count
		dollops.set_instance_transform(k, Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle), 0, cos(angle)) * radius * 1.04))
	var ring := MultiMeshInstance3D.new()
	ring.multimesh = dollops
	ring.material_override = Felt.material([Color("fff8ea"), Color("ee7f9f"), Color("f3b63f")][i], false)
	tier.add_child(ring)
	# Felt flowers with button middles.
	for k in [4, 3, 2][i]:
		var angle: float = TAU * k / [4, 3, 2][i] + 0.5 + i * 0.7
		var flower := Node3D.new()
		flower.position = Vector3(sin(angle), 0, cos(angle)) * radius * 1.05 + Vector3(0, tall * 0.36, 0)
		flower.rotation.y = angle
		tier.add_child(flower)
		var petal := Felt.material([Color("f3b63f"), Color("d2456a"), Color("a886cc")][(k + i) % 3], false)
		for p in 5:
			var turn := TAU * p / 5
			Felt.add(flower, Felt.ball(0.02), petal, Vector3(sin(turn) * 0.024, cos(turn) * 0.024, 0.006), Vector3(1, 1, 0.45))
		Felt.button(flower, Vector3(0, 0, 0.016), Vector3(90, 0, 0), 0.014, Color("fff0d6"))


func _drips(top: Array[Vector2], count: int, reach: float, radius: float) -> ArrayMesh:
	var around := 56
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 6:
		for a in around + 1:
			var angle := TAU * a / around
			var point := top[mini(r, 2)]
			if r > 2:
				var run := pow(0.5 + 0.5 * cos(angle * count + sin(angle * 2.0)), 2.0) * (0.75 + 0.25 * sin(angle * 3.0))
				point = Vector2(radius if r < 5 else radius * 0.99, top[2].y - run * reach * (r - 2) / 3.0 - 0.006)
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(sin(angle) * point.x, point.y, cos(angle) * point.x))
	for r in 5:
		for a in around:
			var i := r * (around + 1) + a
			for corner: int in [i, i + 1, i + around + 1, i + 1, i + around + 2, i + around + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


func _build_topper(tier: Node3D, tall: float) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("f3b63f")
	gold.roughness = 0.45
	gold.emission_enabled = true
	gold.emission = Color("5a3a08")
	match topper_choice:
		0:
			var number := TextMesh.new()
			number.text = "XV"
			number.font_size = 40
			number.pixel_size = 0.0052
			number.depth = 0.028
			Felt.add(tier, number, gold, Vector3(0, tall + 0.10, 0), Vector3.ONE, Vector3(0, 180, 0))
		1: # A felt heart.
			var red := Felt.material(Color("d2456a"))
			for side: int in [-1, 1]:
				Felt.add(tier, Felt.pill(0.042, 0.15), red, Vector3(0.029 * side, tall + 0.085, 0), Vector3(1, 1, 0.6), Vector3(0, 0, 38 * side))
		2: # A tiny Estela plate crest.
			for i in 3:
				Felt.add(tier, Felt.leaf(0.045, [0.12, 0.17, 0.12][i], 0.02), Felt.material([Color("e2694f"), Color("f0a03c"), Color("e2694f")][i]),
					Vector3((i - 1) * 0.05, tall, 0), Vector3.ONE, Vector3(0, 90, 0))
	for side: int in [-1, 1]:
		Felt.add(tier, Felt.pill(0.012, 0.10), Felt.patterned(Felt.Pattern.STRIPES, Color("fff8ea"), Color("e0578a"), 40.0),
			Vector3(0.085 * side, tall + 0.05, 0.02))
		var flame := StandardMaterial3D.new()
		flame.albedo_color = Color("ffb52e")
		flame.emission_enabled = true
		flame.emission = Color("ff9a1f")
		Felt.add(tier, Felt.leaf(0.014, 0.05, 0.012), flame, Vector3(0.085 * side, tall + 0.10, 0.02))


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
