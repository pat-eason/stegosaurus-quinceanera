class_name Abuela
extends Relative
## A stegosaurus grandmother: droopy neck, lace shawl, big glasses, tiny plates.

const LILAC := Color("a886cc")
const TEAL := Color("277e82")
const GOLD := Color("f3b63f")

var _gaze := Vector3.INF
var _spin := 0.0


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.22, 0.02))
	bone("chest", "hips", Vector3(0, 0.42, 0.03))
	bone("neck", "chest", Vector3(0, 0.55, 0.045))
	var neck := chain("neck", "neck", [Vector3(0, 0.64, 0.05), Vector3(0, 0.78, 0.05)])
	bone("head", "neck2", Vector3(0, 0.885, -0.10))
	bone("jaw", "head", Vector3(0, 0.86, -0.18))
	var tail := chain("tail", "hips", [Vector3(0, 0.16, 0.22), Vector3(0, 0.11, 0.34), Vector3(0, 0.08, 0.45)])
	var arms := {}
	bone("knitting", "hips", _rest.hips)
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest",
			[Vector3(0.21 * side, 0.47, -0.06), Vector3(0.30 * side, 0.34, -0.165), Vector3(0.12 * side, 0.34, -0.33)])
		bone("needle%d" % side, "knitting", Vector3(0.095 * side, 0.35, -0.335))
	for i in 4:
		bone("plate%d" % i, ["neck1", "chest", "chest", "hips"][i],
			[Vector3(0, 0.66, 0.12), Vector3(0, 0.55, 0.14), Vector3(0, 0.42, 0.23), Vector3(0, 0.28, 0.235)][i])
	bone("bun", "head", Vector3(0, 1.045, 0.01))
	bone("bag", "hips", Vector3(0.313, 0.242, -0.085))
	bone("opera", "hips", Vector3(-0.21, 0.21, -0.29))
	finish_bones()

	var felt := Felt.material(LILAC)
	var smooth := Felt.material(LILAC, false)
	var cream := Felt.material(CREAM, false)
	var body := Felt.scrap_body(LILAC, CREAM, Vector2(0.16, 0.25), Felt.Pattern.GINGHAM, CREAM, Color("d9739a"))
	tube([
		[Vector3(0, 0.885, -0.10), 0.07, 0.07], [Vector3(0, 0.825, 0.03), 0.072, 0.075], [Vector3(0, 0.72, 0.06), 0.078, 0.08],
		[Vector3(0, 0.55, 0.045), 0.115, 0.115], [Vector3(0, 0.40, 0.03), 0.20, 0.19],
		[Vector3(0, 0.22, 0.02), 0.22, 0.22], [Vector3(0, 0.10, 0.02), 0.16, 0.16],
	], ["head", neck[1], neck[0], "neck", "chest", "hips"], body, 24)
	tube([[Vector3(0, 0.18, 0.12), 0.12, 0.12], [Vector3(0, 0.13, 0.28), 0.075, 0.075],
		[Vector3(0, 0.09, 0.42), 0.04, 0.04], [Vector3(0, 0.08, 0.48), 0.008, 0.008]], tail, smooth, 14)

	# Sunday dress, with a ruffled hem.
	var skirt := holder_at_origin("hips")
	var floral := Felt.patterned(Felt.Pattern.FLORAL, Color("fff0d6"), Color("e0578a"), 11.0)
	Felt.add(skirt, Felt.lathe([Vector2(0.205, 0.40), Vector2(0.25, 0.28), Vector2(0.30, 0.16), Vector2(0.34, 0.07)], 9, 0.025), floral)
	Felt.add(skirt, Felt.lathe([Vector2(0.325, 0.10), Vector2(0.36, 0.06), Vector2(0.385, 0.015)], 16, 0.02),
		Felt.material(Color("e0578a"), false))
	Felt.stitch_ring(skirt, Vector3(0, 0.115, 0), 0.337, 30, Vector3(0.036, 0.012, 0.012))
	for side: int in [-1, 1]: # Slippers.
		Felt.add(skirt, Felt.ball(0.085), Felt.material(Color("4fa7a3")), Vector3(0.12 * side, 0.051, -0.33), Vector3(1, 0.6, 1.4))
		Felt.add(skirt, Felt.ball(0.035), cream, Vector3(0.12 * side, 0.096, -0.40))

	# Lace shawl, pinned with a button.
	var shawl := holder_at_origin("chest")
	var red := Felt.material(Color("c93c55"), false)
	var wrap: Array[Vector2] = [Vector2(0.115, 0.565), Vector2(0.17, 0.51), Vector2(0.225, 0.44), Vector2(0.262, 0.37)]
	Felt.add(shawl, Felt.lathe(wrap, 11, 0.018), red, Vector3(0, 0, 0.02))
	Felt.stitch_ring(shawl, Vector3(0, 0.455, 0.02), 0.226, 26, Vector3(0.035, 0.012, 0.012))
	var fringe: Array[Transform3D] = []
	for i in 34:
		var angle := TAU * i / 34
		fringe.append(Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.BACK, PI / 2 + 0.1 * sin(i * 2.7)),
			Vector3(sin(angle) * 0.268, 0.335, 0.02 + cos(angle) * 0.268)))
	Felt.stitches(shawl, fringe, Vector3(0.085, 0.014, 0.014), Color("ffd98a"))
	Felt.button(shawl, Vector3(0, 0.50, -0.185), Vector3(-65, 0, 0), 0.042, Color("f3b63f"))

	for side: int in [-1, 1]:
		var arm: Array[String] = arms[side]
		noodle(arm, Vector3(0.103 * side, 0.34, -0.35), 0.052, smooth)
		var hand := holder(arm[2])
		Felt.add(hand, Felt.ball(0.058), smooth, Vector3(0, 0, -0.01), Vector3(1, 0.8, 1.1))
		for finger in 3:
			Felt.add(hand, Felt.ball(0.024), cream, Vector3((finger - 1) * 0.032, 0.014, -0.056))
		# A stuffed shoulder caps the open end of the noodle at its pivot.
		var shoulder: Vector3 = _rest[arm[0]]
		var padding := Felt.ball(0.061)
		padding.radial_segments = 10
		padding.rings = 5
		Felt.add(shawl, padding, smooth, shoulder)
		Felt.button(shawl, shoulder + Vector3(0.019 * side, 0.044, -0.031),
			Vector3(-35, 0, -20 * side), 0.044, Color("c98a4b"))

	_build_head(felt, smooth, cream)

	var plate := Felt.patterned(Felt.Pattern.DOTS, Color("e58bb0"), Color("fff0d6"), 26.0)
	var rim := Felt.material(Color("7d58ad"), false)
	for i in 4:
		var tall: float = [0.12, 0.17, 0.17, 0.13][i]
		var plate_holder := Node3D.new()
		plate_holder.rotation.x = 0.55 + i * 0.12
		holder("plate%d" % i).add_child(plate_holder)
		Felt.add(plate_holder, Felt.leaf(tall * 0.42, tall * 1.1, 0.02), rim)
		Felt.add(plate_holder, Felt.leaf(tall * 0.31, tall * 0.85, 0.032), plate, Vector3(0, 0.01, 0))
		flop("plate%d" % i, "plate%d" % i, tall, 1.2, 0.2, 0.1, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)

	_build_keepsakes(skirt, cream)
	flop("tail1", "tail3", 0.1, 1.2, 0.25, 0.2)
	flop("bun", "bun", 0.12, 1.6, 0.15, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	merge_parts()


func _build_head(felt: Material, smooth: Material, cream: Material) -> void:
	var head := Node3D.new()
	holder("head").add_child(head)
	head.rotation = Vector3(0.37, 0, -0.10)
	Felt.add(head, Felt.ball(0.125), felt, Vector3(0, 0.035, -0.02), Vector3(1.05, 0.92, 1.0))
	var snout := Vector3(0, -0.024, -0.145)
	var radii := Vector3(0.11, 0.062, 0.119)
	Felt.add(head, Felt.ball(0.10), smooth, snout, radii / 0.10)
	# Follow the upturned snout all the way to its tip.
	Felt.add(holder("jaw"), Felt.ball(0.085), cream, Vector3(0, 0.012, -0.079),
		Vector3(1.07, 0.45, 1.2), Vector3(21, 0, -6))
	var mulberry := Felt.material(Color("592043"), false)
	var gold := Felt.shiny(Color("eda92b"), 0.3)
	var hoop := Felt.hoop(0.073, 0.085)
	var rim_radius := (hoop.inner_radius + hoop.outer_radius) * 0.5
	var rose := Felt.material(Color("f57286"), false)
	for side: int in [-1, 1]:
		Felt.add(head, Felt.ball(0.0095), mulberry, Vector3(0.032 * side, 0.009, -0.24))
		Felt.add(head, Felt.ball(0.039), rose, Vector3(0.1 * side, -0.014, -0.158), Vector3(0.8, 1, 1))
		add_eye(head, Vector3(0.082 * side, 0.098, -0.115), 0.071, Vector3(0.11, -0.09 * side, 0))
		Felt.add(head, Felt.ball(0.02), gold, Vector3(0.116 * side, -0.031, -0.019)) # Earrings.

		# Follow the tilt of each rim out to the hinge and in to the bridge.
		var rim := Felt.add(head, hoop, gold, Vector3(0.097 * side, 0.103, -0.18), Vector3.ONE, Vector3(96, -8 * side, 0))
		var hinge := rim.transform * Vector3(rim_radius * side, 0, 0)
		_strand(head, gold, 0.005, hinge, Vector3(0.135 * side, 0.076, 0.02))
		var nose := rim.transform * Vector3(-rim_radius * side, 0, 0.009)
		var bend := Vector3(0.011 * side, 0.105, -0.195)
		_strand(head, gold, 0.0055, nose, bend)
		_strand(head, gold, 0.0055, bend, Vector3(0, 0.109, -0.196))

	# Backstitch a smile along the curved snout.
	var last := Vector3.ZERO
	for i in range(-4, 5):
		var t := i / 4.0
		var x := 0.072 * t
		var y := -0.046 + 0.03 * t * t
		var depth := sqrt(1.0 - pow(x / radii.x, 2) - pow((y - snout.y) / radii.y, 2))
		var point := Vector3(x, y, snout.z - radii.z * depth - 0.002)
		if i > -4:
			var inset := last.direction_to(point) * 0.004
			_strand(head, mulberry, 0.0085, last + inset, point - inset)
		if absi(i) == 4:
			Felt.add(head, Felt.ball(0.01), mulberry, point)
		last = point

	# Curls: a cap of felt balls, and a loose bun.
	var silver := Felt.material(Color("e6e3ee"))
	for i in 9:
		var angle := PI * (i / 8.0) - PI / 2
		Felt.add(head, Felt.ball(0.05), silver, Vector3(sin(angle) * 0.115, 0.125 - absf(sin(angle)) * 0.05, 0.045 - cos(angle) * 0.035))
	Felt.add(head, Felt.ball(0.105), silver, Vector3(0, 0.075, 0.06))
	var bun := holder("bun")
	Felt.add(bun, Felt.ball(0.075), silver, Vector3(0, 0.02, 0.05))
	Felt.add(bun, Felt.ball(0.022), Felt.material(Color("c93c55"), false), Vector3(0.06, 0.07, -0.02))
	Felt.add(bun, Felt.pill(0.009, 0.24), Felt.material(Color("c98a4b"), false), Vector3(0, 0.04, 0.02), Vector3.ONE, Vector3(0, 0, 62))


func _strand(parent: Node3D, mat: Material, radius: float, a: Vector3, b: Vector3) -> void:
	var thread := Felt.pill(radius, a.distance_to(b) + 2 * radius)
	thread.radial_segments = 6
	thread.rings = 1
	var strand := Felt.add(parent, thread, mat, (a + b) * 0.5)
	strand.quaternion = Quaternion(Vector3.UP, a.direction_to(b))


func _build_keepsakes(skirt: Node3D, cream: Material) -> void:
	var teal := Felt.material(TEAL, false)
	var gold := Felt.shiny(GOLD)
	var plum := Felt.material(Color("64285a"), false)
	# Piped velvet cushion under the ruffles.
	Felt.add(skirt, Felt.ball(0.43), teal, Vector3(0, 0.064, 0.025), Vector3(1, 0.15, 0.94))
	Felt.add(skirt, Felt.hoop(0.418, 0.441), gold, Vector3(0, 0.06, 0.025), Vector3(1, 1, 0.94))

	# A gilt-edged photo album tucked under her elbow.
	var album := holder("bag")
	Felt.add(album, Felt.box(Vector3(0.164, 0.202, 0.06)), cream)
	for side: int in [-1, 1]:
		Felt.add(album, Felt.box(Vector3(0.18, 0.207, 0.016)), plum, Vector3(0, 0, 0.036 * side))
	Felt.add(album, Felt.box(Vector3(0.026, 0.207, 0.086)), gold, Vector3(0.078, 0, 0))
	Felt.add(album, Felt.box(Vector3(0.11, 0.108, 0.01)), cream, Vector3(-0.012, 0, -0.045))
	Felt.add(album, Felt.box(Vector3(0.092, 0.079, 0.01)), teal, Vector3(-0.012, 0.006, -0.051))
	var green := Felt.material(Color("a4bf6d"), false)
	Felt.add(album, Felt.ball(0.029), green, Vector3(-0.012, 0, -0.058), Vector3(1, 1, 0.35))
	for side: int in [-1, 1]:
		var spot := Vector3(-0.012 + 0.012 * side, 0.01, -0.067)
		Felt.add(album, Felt.ball(0.011), cream, spot)
		Felt.add(album, Felt.ball(0.006), plum, spot + Vector3(0, 0, -0.008))
	Felt.add(album, Felt.box(Vector3(0.03, 0.012, 0.012)), gold, Vector3(-0.012, 0.029, -0.061))

	# A ribbed scarf on her lap and two crossed needles.
	var scarf := holder_at_origin("knitting")
	Felt.add(scarf, Felt.box(Vector3(0.17, 0.21, 0.04)), teal, Vector3(0, 0.28, -0.309), Vector3.ONE, Vector3(14, 0, 0))
	for i in 7:
		var x := (i - 3) * 0.024
		_strand(scarf, teal, 0.014, Vector3(x, 0.18, -0.355), Vector3(x, 0.39, -0.305))
		_strand(scarf, cream, 0.008, Vector3(x, 0.15, -0.36), Vector3(x, 0.18, -0.355))
	for side: int in [-1, 1]:
		var pin := holder("needle%d" % side)
		_strand(pin, gold, 0.008, Vector3(-0.168 * side, 0, 0), Vector3(0.10 * side, 0, 0))
		Felt.add(pin, Felt.ball(0.017), plum, Vector3(0.10 * side, 0, 0))

	# Twin barrels, with brass rims and dark lenses.
	var opera := holder("opera")
	_strand(opera, gold, 0.012, Vector3.ZERO, Vector3(0, 0.125, 0))
	_strand(opera, gold, 0.012, Vector3(-0.06, 0, 0), Vector3(0.06, 0, 0))
	for side: int in [-1, 1]:
		var center := Vector3(0.053 * side, 0, 0)
		Felt.add(opera, Felt.tube(0.048, 0.031, 0.10), teal, center, Vector3.ONE, Vector3(90, 0, 0))
		Felt.add(opera, Felt.hoop(0.036, 0.052), gold, center + Vector3(0, 0, -0.05), Vector3.ONE, Vector3(90, 0, 0))
		Felt.add(opera, Felt.ball(0.036), Felt.shiny(Color("302342")), center + Vector3(0, 0, -0.05), Vector3(1, 1, 0.32))


func look_at_point(point: Vector3) -> void:
	_gaze = point
	super.look_at_point(point)


# Blend offsets at the same rate as Relative blends turns.
func _place(part: String, offset: Vector3, delta: float) -> void:
	var id := skeleton.find_bone(part)
	var here := skeleton.get_bone_pose_position(id)
	skeleton.set_bone_pose_position(id, here.lerp(offset, 1.0 - exp(-EAGERNESS * delta)))


# Swing the whole chain from the shoulder when tossed. Turn the sleeve
# along the forearm so it stays round even when the hand drops into her lap.
func _reach(side: int, elbow: Vector3, hand: Vector3, delta: float) -> void:
	var arm := "arm%d_" % side
	var sleeve: Vector3 = _rest[arm + "3"] - _rest[arm + "2"]
	var swing := Quaternion(sleeve.normalized(), elbow.direction_to(hand))
	var bend := Quaternion.IDENTITY.slerp(swing, 0.55)
	aim(arm + "1", Vector3(0, -_spin, 0))
	aim(arm + "2", bend.get_euler())
	aim(arm + "3", bend.inverse().get_euler())
	_place(arm + "2", elbow - _rest[arm + "1"], delta)
	_place(arm + "3", bend.inverse() * (hand - elbow), delta)


func act(delta: float) -> void:
	# Drag in Relative catches translation and tumbling. Let the arms lag a spin, too.
	var facing := global_basis.orthonormalized()
	var yaw := (_last_basis.inverse() * facing).get_euler().y if clock > delta else 0.0
	_spin = lerpf(_spin, clampf(yaw * 0.06 / maxf(delta, 0.001), -0.75, 0.75), 1.0 - exp(-10.0 * delta))
	_last_basis = facing
	var beat := sin(clock * 5.0)
	var knitting := mood == Mood.WAITING
	var stitch := beat * 0.023 if knitting else 0.0
	var glasses := Vector3(-0.217, 0.154, -0.252)
	var tilt := -0.36
	var rise := 0.0
	var fold := 0.0
	var album: Vector3 = _rest.bag
	var tuck := 0.0
	aim("hips", Vector3.ZERO)
	aim("jaw", Vector3.ZERO)
	aim("bag", Vector3(-0.2, -0.60, 0.20))
	super.look_at_point(cause if mood == Mood.UNMET and cause.is_finite() else _gaze)
	match mood:
		Mood.WAITING:
			tuck = 0.038
			aim("chest", Vector3.ZERO)
			aim("neck", Vector3(-0.30 + beat * 0.05, 0, 0.25))
			aim("head", Vector3(0.16, 0, -0.12))
			for side: int in [-1, 1]:
				_reach(side, Vector3(0.306 * side, 0.375, -0.205),
					Vector3(0.105 * side, 0.35 + stitch * side, -0.332), delta)
		Mood.MET:
			album += Vector3(-0.015, 0.032, -0.056)
			rise = 0.018 * (1.0 + beat)
			aim("chest", Vector3(0.10 + beat * 0.04, 0, 0))
			aim("neck", Vector3(0.08, 0, beat * 0.09))
			aim("head", Vector3(-0.18, 0, 0))
			_reach(1, Vector3(0.37, 0.59, -0.085), Vector3(0.395 + beat * 0.037, 0.81, -0.04), delta)
			_reach(-1, Vector3(-0.31, 0.36, -0.13), Vector3(-0.315, 0.255, -0.297), delta)
			glasses = Vector3(-0.31, 0.19, -0.27)
			tilt = -0.66
		Mood.UNMET:
			var way := toward_cause()
			var side := 1.0 if way.x >= 0 else -1.0
			aim("chest", lean(way, -0.095) + Vector3(0, 0, 0.145 * side))
			aim("neck", Vector3(0, 0, 0.46 * side))
			aim("neck1", Vector3(0, 0, 0.22 * side))
			aim("head", Vector3(0.0, -0.42 * side, -0.645 * side))
			for arm: int in [-1, 1]:
				_reach(arm, Vector3(0.305 * arm, 0.33, -0.15), Vector3(0.315 * arm, 0.205, -0.24), delta)
			aim("bag", Vector3(-0.14, -0.60, -0.12 * side))
		Mood.LIMP:
			album = Vector3(0.254, 0.223, -0.163)
			tuck = 0.095
			fold = 0.064
			aim("chest", Vector3(-0.36, 0, -0.04))
			aim("neck", Vector3(-1.10, 0, -0.35))
			aim("head", Vector3(0.83, 0.08, -0.25))
			for arm: int in [-1, 1]:
				_reach(arm, Vector3(0.35 * arm, 0.30, -0.175), Vector3(0.375 * arm, 0.165, -0.235), delta)
	_place("chest", _rest.chest - _rest.hips + Vector3.UP * rise, delta)
	_place("neck2", _rest.neck2 - _rest.neck1 + Vector3.DOWN * tuck * 0.6, delta)
	_place("head", _rest.head - _rest.neck2 + Vector3.DOWN * tuck * 0.4 + Vector3.BACK * fold, delta)
	_place("bag", album - _rest.hips, delta)
	_place("opera", glasses - _rest.hips, delta)
	_place("knitting", Vector3(0, -0.068, -0.026) if mood == Mood.MET else Vector3.ZERO, delta)
	aim("opera", Vector3(tilt, 0, 0.15))
	for side: int in [-1, 1]:
		var pin := "needle%d" % side
		var lift := 0.35 + stitch * side if knitting else 0.37
		var depth := -0.358 if knitting else -0.328
		_place(pin, Vector3(0.095 * side, lift, depth + side * 0.009) - _rest.hips, delta)
		var angle := -0.51 * side + beat * 0.17 if knitting else -0.16 * side
		aim(pin, Vector3(0, 0, angle))
