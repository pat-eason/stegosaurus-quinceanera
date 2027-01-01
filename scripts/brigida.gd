class_name Brigida
extends BirthdayGirl
## A brachiosaurus three seconds behind everybody else, eyelids and all, sculpted
## by art/brigida.py after her round 1 art. She eats the flowers.

const LILAC := Color("8d70b8")

## How long news takes to reach her. Photos can set it to 0.
var lag := 2.6
## A sunflower to chew on.
var snack := false
## How far her eyelids hang, from 0 to 1.
var sleepy := 0.27

## Her round 1 gown, with a string of lights, a moon tiara and yellow sneakers.
var gown := false:
	set(on):
		gown = on
		if _gown:
			_gown.visible = on

var _gown: MeshInstance3D

var _news: Array = [] # Of [when, look].
var _seen := Vector3.INF
var _glad := 0.0
var _guilty := 0.0
var _sunflower: Node3D


func _ready() -> void:
	wear("brigida")
	_gown = wear("brigida", "dress")
	gown = gown
	finish_bones()
	gait = {"front-1_1": 1.0, "back1_1": 1.0, "front1_1": -1.0, "back-1_1": -1.0}
	var head := holder_at_origin("head")
	for side: int in [-1, 1]:
		var eye := add_eye(head, Vector3(0.0689 * side, 1.6606, -0.4579), 0.0489, Vector3(0.10, -0.22 * side, 0))
		eye.add_lid(Felt.material(LILAC, false), 0.5, -0.36 * side)
	flop("tail2", "tail4", 0.12, 3.6, 0.32, 0.08, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("neck2", "head", 0.2, 5.5, 0.38, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	merge_parts()
	_build_sunflower()


func _build_sunflower() -> void:
	_sunflower = Node3D.new()
	holder_at_origin("jaw").add_child(_sunflower)
	# Held in the corner of her mouth by the stem.
	var bite := Vector3(0.062, 1.522, -0.550)
	var tip := Vector3(0.150, 1.500, -0.630)
	var stem := Felt.add(_sunflower, Felt.pill(0.0085, bite.distance_to(tip) + 0.02), Felt.material(Color("5b8f45"), false), (bite + tip) / 2.0)
	stem.basis = Basis(Quaternion(Vector3.UP, (tip - bite).normalized()))
	var bloom := Node3D.new()
	_sunflower.add_child(bloom)
	bloom.position = tip
	bloom.basis = Basis(Quaternion(Vector3.UP, Vector3(0.45, 0.12, -1.0).normalized()))
	for i in 18: # Two rows of plump petals.
		var petal := Basis(Vector3.UP, TAU * (i + (0.5 if i > 8 else 0.0)) / 9.0) * Basis(Vector3.RIGHT, PI / 2 + (0.16 if i > 8 else -0.10))
		Felt.add(bloom, Felt.ball(0.030), Felt.material(Color("f3b63f") if i > 8 else Color("f9cf5e"), false), petal.y * 0.056, Vector3.ONE).basis = petal.scaled_local(Vector3(0.80, 1.22, 0.30))
	Felt.add(bloom, Felt.ball(0.040), Felt.material(Color("6b3d25"), false), Vector3(0, 0.006, 0), Vector3(1, 0.42, 1))
	Felt.merge(_sunflower)
	_sunflower.visible = false


## She notices eventually.
func look_at_point(point: Vector3) -> void:
	if _news.is_empty() or _news[-1][1] != point:
		_news.append([clock, point])


func act(delta: float) -> void:
	while not _news.is_empty() and clock - _news[0][0] >= lag:
		_seen = _news.pop_front()[1]
	_glad = clampf(_glad + (delta if cheering else -delta * 2.0), 0.0, lag + 1.0)
	_guilty = clampf(_guilty + (delta if sorry else -delta * 2.0), 0.0, lag + 1.0)
	var drift := sin(clock * 0.7)
	aim("neck1", Vector3(0.03 * drift, 0, 0.06 * sin(clock * 0.5)))
	aim("neck3", Vector3(0, 0.12 * drift, 0.07 * sin(clock * 0.45 + 1.0)))
	aim("neck5", Vector3(0.06 * sin(clock * 0.8), 0, 0.10 * drift))
	aim("head", Vector3(0, 0.12 * sin(clock * 0.6), 0.06 * drift))
	aim("jaw", Vector3(-0.05 - 0.04 * sin(clock * 1.3), 0, 0))
	for i in 4:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 1.1 - i * 0.6) * 0.13, 0))
	if snack: # Slow, sideways, like a cow.
		aim("jaw", Vector3(-0.14 - 0.10 * sin(clock * 4.0), 0.0, 0.16 * cos(clock * 4.0)))
	if _glad > lag: # Now she's got it.
		hop(0.09)
		aim("neck2", Vector3(0.10, 0, 0.18 * sin(clock * 5.0)))
		aim("neck4", Vector3(0.35, 0, 0.2 * sin(clock * 5.0 - 0.8)))
		aim("head", Vector3(0.35, 0, 0.2 * sin(clock * 5.0 - 1.6)))
		aim("jaw", Vector3(-0.45, 0, 0))
	elif _guilty > lag:
		aim("neck1", Vector3(-0.30, 0, 0))
		aim("neck3", Vector3(-0.35, 0.2, 0))
		aim("head", Vector3(-0.2, 0, 0.35))
		aim("jaw", Vector3(-0.32, 0, 0))


func pose(delta: float) -> void:
	super(delta)
	if posing and not _news.is_empty():
		_seen = _news.pop_back()[1]
		_news.clear()
	var waking := 0.2 if _glad > lag or _guilty > lag else 0.0
	for eye in eyes:
		eye.target = _seen
		eye.droop = clampf(sleepy - waking + (0.35 if fmod(clock, 5.3) < 0.25 else 0.0), 0.0, 1.0)
	aim("jaw", _aims.get("jaw", Vector3.ZERO) + Vector3(-mouth * 0.5, 0, 0))
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(-mouth * 0.5, 0, 0))
	_sunflower.visible = snack
