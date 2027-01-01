class_name Brigida
extends FacedGirl
## A brachiosaurus three seconds behind everybody else, eyelids and all, sculpted
## by art/brigida.py after her round 1 art and her expressions sheet. She eats the flowers.

const LILAC := Color("8d70b8")
## The eight faces on her sheet, in its order.
const LOOKS := [{"mood": &"rest"}, {"mood": &"dreamy"}, {"mood": &"puzzled"}, {"mood": &"flattered"},
	{"mood": &"thrilled"}, {"mood": &"startled"}, {"mood": &"munching"}, {"mood": &"sad"}]
## Everything arrives under heavy lids.
const OWN := {
	&"rest": {"smile": 0.45, "cheek": 0.12, "lid": 0.64, "droop": 0.35, "up": 0.0, "inner": 0.25},
	&"dreamy": {"smile": 0.70, "cheek": 0.30, "lid": 0.56, "droop": 0.30, "up": 0.50, "inner": 0.45, "look": Vector2(-0.75, 0.75)},
	&"puzzled": {"wave": 0.55, "smile_r": 0.55, "frown_l": 0.25, "press": 0.2, "lid_l": 0.44, "lid_r": 0.66, "droop": 0.25, "up_l": 0.55, "up_r": -0.10, "inner": 0.15, "look": Vector2(-0.63, 0.10)},
	&"flattered": {"smile": 0.75, "cheek": 0.45, "blush": 1.0, "lid": 0.52, "droop": 0.30, "up": 0.50, "inner": 0.50, "look": Vector2(-0.23, 0.65)},
	&"thrilled": {"smile": 0.95, "cheek": 0.6, "wide": 0.10, "jaw": 0.72, "lid": 0.52, "droop": 0.30, "up": 0.65, "raise": 0.3, "look": Vector2(-0.43, 0.10)},
	&"munching": {"puff": 1.8, "press": 0.45, "cheek": 0.8, "lid": 0.56, "droop": 0.35, "inner": 0.7, "up": 0.35, "look": Vector2(-0.55, -0.05)},
	&"sad": {"frown": 0.60, "inner": 0.9, "outer": -0.3, "furrow": 0.4, "raise": 0.3, "lid": 0.64, "droop": 0.50, "look": Vector2(-0.23, -0.15)},
}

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
	add_face("brigida", 0.40, OWN)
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
	for i in 4:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 1.1 - i * 0.6) * 0.13, 0))
	if _glad > lag: # Now she's got it.
		hop(0.09)
		aim("neck2", Vector3(0.10, 0, 0.18 * sin(clock * 5.0)))
		aim("neck4", Vector3(0.35, 0, 0.2 * sin(clock * 5.0 - 0.8)))
		aim("head", Vector3(0.35, 0, 0.2 * sin(clock * 5.0 - 1.6)))
	elif _guilty > lag:
		aim("neck1", Vector3(-0.30, 0, 0))
		aim("neck3", Vector3(-0.35, 0.2, 0))
		aim("head", Vector3(-0.2, 0, 0.35))


func pose(delta: float) -> void:
	super(delta)
	if posing and not _news.is_empty():
		_seen = _news.pop_back()[1]
		_news.clear()
	if not posing and feeling == &"":
		face.mood = &"thrilled" if _glad > lag else &"sad" if _guilty > lag else &"munching" if snack else &"dreamy" if fmod(clock, 11.0) > 7.0 else &"rest"
	face.hold = {"jaw": mouth * 0.8, "lid": sleepy - 0.27} if not posing or mouth > 0.0 else face.hold
	face.watching = Vector3.INF if posing or _seen == Vector3.INF or face.moods[face.mood].has("look") and fmod(clock, 7.0) > 4.5 else _seen
	_sunflower.visible = snack
