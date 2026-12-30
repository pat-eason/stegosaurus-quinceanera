class_name Guest
extends Node3D
## A plain-shape stand-in for a guest or the cake. Faces local -Z.

var kind: StringName
var eyes: Array[GooglyEye] = []
var dancing := false
var running := false
var asleep := false
var sulking := false

var _body: Node3D
var _parts: Array[Node3D] = []
var _clock := 0.0
var _bounce := 0.0
var _bounce_speed := 0.0


static func create(guest_kind: StringName) -> Guest:
	var guest := Guest.new()
	guest.kind = guest_kind
	guest.name = String(guest_kind).capitalize()
	return guest


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	match kind:
		&"cake": _build_cake()
		&"cousins": _build_cousins()
		&"abuela": _build_abuela()
		&"tio": _build_tio()
	_clock = kind.hash() % 100


func look_at_point(point: Vector3) -> void:
	for eye in eyes:
		eye.target = point


## Give the felt a squash. Positive stretches up, negative squashes down.
func boing(amount := -3.0) -> void:
	_bounce_speed += amount


func calm() -> void:
	dancing = false
	running = false
	asleep = false
	sulking = false
	rotation = Vector3(0, rotation.y, 0)
	for part in _parts:
		part.visible = true


## The cousins leave only the bottom tier.
func get_eaten() -> void:
	for i in range(1, _parts.size()):
		_parts[i].visible = false
	boing()


func _process(delta: float) -> void:
	delta = minf(delta, 0.033)
	_clock += delta
	_bounce_speed += (-_bounce * 220.0 - _bounce_speed * 7.0) * delta
	_bounce = clampf(_bounce + _bounce_speed * delta, -0.45, 0.5)
	var stretch := 1.0 + _bounce
	var lift := 0.0
	var tilt := 0.0
	if dancing:
		lift = absf(sin(_clock * 6.0)) * 0.16
		tilt = sin(_clock * 6.0) * 0.14
	if asleep:
		stretch += sin(_clock * 2.6) * 0.09
	if sulking:
		stretch -= 0.12
	_body.position.y = lift
	_body.rotation.z = tilt
	_body.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))
	if kind == &"cousins":
		for i in _parts.size():
			var rest := Vector3((i - 1) * 0.27, 0, 0.12 if i == 1 else -0.08)
			if running:
				var angle := _clock * 7.0 + TAU * i / 3.0
				rest = Vector3(sin(angle), 0, cos(angle)) * 0.33
				_parts[i].rotation.y = angle - PI / 2.0
			else:
				_parts[i].rotation.y = 0.0
			rest.y = absf(sin(_clock * (9.0 if running else 3.0) + i * 1.3)) * (0.13 if running else 0.035)
			_parts[i].position = rest


func _add_eyes(parent: Node3D, at: Vector3, radius: float) -> void:
	for side: int in [-1, 1]:
		var eye := GooglyEye.create(radius)
		eye.position = Vector3(at.x * side, at.y, at.z)
		eye.rotation.y = -0.2 * side
		parent.add_child(eye)
		eyes.append(eye)


func _build_cake() -> void:
	var cloth := Felt.material(Color("f7efe0"))
	var colors := [Color("f29bab"), Color("fbe6c0"), Color("f29bab")]
	Felt.add(_body, Felt.tube(0.43, 0.38, 0.26), cloth, Vector3(0, 0.13, 0))
	for i in 3:
		var tier := Node3D.new()
		tier.position.y = 0.27 + i * 0.19
		_body.add_child(tier)
		_parts.append(tier)
		var radius := 0.33 - i * 0.085
		Felt.add(tier, Felt.tube(radius, radius, 0.18), Felt.material(colors[i]), Vector3(0, 0.09, 0))
		var icing := Felt.material(Color("fff6e6"), false)
		for k in 10 - i * 2:
			var angle := TAU * k / (10 - i * 2)
			Felt.add(tier, Felt.ball(0.045), icing, Vector3(sin(angle) * radius, 0.17, cos(angle) * radius))
	Felt.add(_parts[2], Felt.ball(0.075), Felt.material(Color("d63f4c")), Vector3(0, 0.24, 0))


func _build_cousins() -> void:
	var colors := [Color("58b3b0"), Color("f2b63f"), Color("e8788a")]
	for i in 3:
		var cousin := Node3D.new()
		_body.add_child(cousin)
		_parts.append(cousin)
		var felt := Felt.material(colors[i])
		Felt.add(cousin, Felt.pill(0.13, 0.36), felt, Vector3(0, 0.2, 0))
		Felt.add(cousin, Felt.ball(0.08), felt, Vector3(0, 0.25, -0.12), Vector3(1.1, 0.7, 1.0))
		Felt.add(cousin, Felt.tube(0.055, 0.0, 0.2), felt, Vector3(0, 0.12, 0.17), Vector3.ONE, Vector3(65, 0, 0))
		Felt.add(cousin, Felt.tube(0.08, 0.0, 0.17), Felt.material(colors[(i + 1) % 3], false), Vector3(0, 0.45, 0.02))
		_add_eyes(cousin, Vector3(0.06, 0.34, -0.1), 0.055)


func _build_abuela() -> void:
	var lilac := Felt.material(Color("b89ad0"))
	var shawl := Felt.material(Color("c9485b"))
	var grey := Felt.material(Color("dcdce4"))
	Felt.add(_body, Felt.ball(0.31), lilac, Vector3(0, 0.29, 0), Vector3(1, 0.95, 1))
	Felt.add(_body, Felt.tube(0.36, 0.17, 0.24), shawl, Vector3(0, 0.45, 0))
	Felt.add(_body, Felt.ball(0.2), lilac, Vector3(0, 0.68, -0.03))
	Felt.add(_body, Felt.ball(0.11), lilac, Vector3(0, 0.63, -0.2), Vector3(1.1, 0.7, 1.1))
	Felt.add(_body, Felt.ball(0.19), grey, Vector3(0, 0.76, 0.05), Vector3(1.05, 0.75, 0.95))
	Felt.add(_body, Felt.ball(0.1), grey, Vector3(0, 0.93, 0.08))
	var rims := Felt.material(Color("e0a92e"), false)
	for side: int in [-1, 1]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.075
		ring.outer_radius = 0.093
		Felt.add(_body, ring, rims, Vector3(0.09 * side, 0.72, -0.225), Vector3.ONE, Vector3(90, 0, 0))
	_add_eyes(_body, Vector3(0.09, 0.72, -0.18), 0.075)


func _build_tio() -> void:
	var brown := Felt.material(Color("b98556"))
	var shell := Felt.material(Color("7d5a44"))
	var cream := Felt.material(Color("e8d9b4"))
	Felt.add(_body, Felt.ball(0.34), brown, Vector3(0, 0.24, 0.03), Vector3(1.05, 0.6, 1.05))
	Felt.add(_body, Felt.ball(0.33), shell, Vector3(0, 0.32, 0.05), Vector3(1.05, 0.62, 1.05))
	for ring in 2:
		for i in 7 - ring * 3:
			var angle := TAU * i / (7 - ring * 3)
			var out := 0.29 - ring * 0.15
			Felt.add(_body, Felt.tube(0.05, 0.005, 0.12), cream,
				Vector3(sin(angle) * out, 0.45 + ring * 0.08, 0.05 + cos(angle) * out),
				Vector3.ONE, Vector3(rad_to_deg(cos(angle)) * 0.6, 0, -rad_to_deg(sin(angle)) * 0.6))
	Felt.add(_body, Felt.ball(0.17), brown, Vector3(0, 0.36, -0.33), Vector3(1.15, 0.85, 1.0))
	for side: int in [-1, 1]:
		Felt.add(_body, Felt.pill(0.035, 0.17), Felt.material(Color("3f2f2a")),
			Vector3(0.07 * side, 0.32, -0.49), Vector3.ONE, Vector3(0, 0, 68 * side))
	Felt.add(_body, Felt.pill(0.05, 0.3), brown, Vector3(0, 0.22, 0.42), Vector3.ONE, Vector3(80, 0, 0))
	Felt.add(_body, Felt.ball(0.1), cream, Vector3(0, 0.23, 0.55))
	_add_eyes(_body, Vector3(0.085, 0.47, -0.4), 0.075)
