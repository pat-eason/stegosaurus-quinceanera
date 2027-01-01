class_name Valentina
extends FacedGirl
## A velociraptor on her ninth coffee. Everything is symmetrical except her eyes.
## Holds a smile like it's holding the ceiling up.

const TEAL := Color("1f8d9b")
const MAGENTA := Color("d8246f")
const MANGO := Color("f6a821")
const ORANGE := Color("ef7a27")
# The dress was cut for this stance. See STANCE in art/valentina_dress.py.
const GOWN_STANCE := {"hips": Vector3(0.70, 0, 0), "leg-1_1": Vector3(-0.70, 0, 0), "leg1_1": Vector3(-0.70, 0, 0), "tail1": Vector3(-0.51, 0, 0),
	"tail2": Vector3(-0.36, 0, 0), "tail3": Vector3(0.10, 0, 0), "neck1": Vector3(-0.30, 0, 0), "neck2": Vector3(-0.18, 0, 0), "head": Vector3(-0.22, 0, 0)}
const DOTS := Color("cfeee6")

## The eight faces on her sheet, in its order.
const LOOKS := [{"mood": &"rest"}, {"mood": &"gritted"}, {"mood": &"suspicious"}, {"mood": &"triumphant"},
	{"mood": &"touched"}, {"mood": &"startled"}, {"mood": &"exhausted"}, {"mood": &"laughing"}]
const OWN := {
	&"rest": {"smile": 0.50, "cheek": 0.15, "lid": -0.05, "up": 0.10},
	&"gritted": {"smile": 0.90, "cheek": 0.5, "wide": 0.55, "jaw": 0.24, "lip_up": 1.0, "lip_down": 0.9, "under": 0.15, "inner": 0.45, "up": 0.10, "look": Vector2(-0.51, 0.0)},
	&"suspicious": {"smile": 0.35, "press": 0.25, "lid_l": 0.15, "lid_r": 0.42, "under": 0.15, "inner": -0.40, "up_l": 0.25, "outer": 0.2, "look": Vector2(-0.83, 0.05)},
	&"triumphant": {"smile": 0.95, "cheek": 0.7, "wide": 0.15, "jaw": 1.0, "up": 0.80, "raise": 0.4, "lid": -0.1, "pupil": 0.90},
	&"touched": {"smile": 0.60, "cheek": 0.3, "blush": 1.0, "lid": 0.10, "inner": 0.95, "outer": -0.35, "up": 0.30, "pupil": 1.15, "look": Vector2(-0.27, 0.0)},
	&"laughing": {"smile": 1.0, "cheek": 1.0, "wide": 0.15, "jaw": 1.10, "lid": 0.71, "under": 1.32, "up": 0.6, "scrunch": 0.4},
	&"exhausted": {"wave": 0.7, "frown_r": 0.45, "press": 0.2, "lid": 0.78, "droop": 0.5, "under": 0.45, "inner": 0.85, "outer": -0.5, "up": -0.05, "look": Vector2(-0.51, -0.1)},
}

## Her quince dress and tiara. She stands taller in it, for the same reason anyone does.
var gown := false:
	set(on):
		gown = on
		if _gown:
			_gown.visible = on
			stance = GOWN_STANCE if on else {}

## Shaking, from calm at 0 to several coffees at 1.
var coffee := 0.6
## Fans the crest evenly and holds still, for a photo.
var composed := false

var _gown: MeshInstance3D
var _dart := 0.0
var _dart_at := 0.0
var _glance := 0.0


func _ready() -> void:
	wear("valentina")
	_gown = wear("valentina", "dress")
	finish_bones()
	gait = {"leg-1_1": 1.0, "leg1_1": -1.0}
	add_face("valentina", 0.34, OWN) # Two good round eyes, a little too open.
	teeth_drop = 0.002
	# Stuffed firmly: only the feathers and the end of the tail are loose.
	flop("tail3", "tail4", 0.08, 4.5, 0.4, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("plume", "plume", 0.14, 3.2, 0.3, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	for i in 5:
		flop("crest%d" % i, "crest%d" % i, 0.16, 3.4, 0.3, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	for side: int in [-1, 1]:
		flop("fan%d" % side, "fan%d" % side, 0.12, 3.0, 0.3, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	merge_parts()
	gown = gown


## One of hers, gone astray. For scenes and photos.
static func loose_feather(color := MAGENTA, tall := 0.2) -> Node3D:
	var root := Node3D.new()
	feather(root, color, tall)
	return root


## Her crest says it before she does: up when she wins, every which way in a fright, flat when she is done for.
func react(delta: float) -> void:
	super(delta)
	var fright := clampf(shows("raise") * (1.0 - shows("smile")), 0.0, 1.0)
	var glad := clampf(shows("smile") * shows("jaw") * 1.4, 0.0, 1.0)
	var flat := clampf(shows("lid") * 1.5 * (1.0 - glad) - 0.2, 0.0, 1.0)
	var wary := clampf(-shows("inner") * 2.0, 0.0, 1.0)
	for i in 5:
		var back := i / 4.0
		var lift := 0.42 * glad * back + 0.70 * fright * back + 0.12 * fright * sin(clock * 38.0 + i * 2.0) - 0.34 * flat * (1.0 - back * 0.6) - 0.20 * wary
		turn("crest%d" % i, Vector3(lift, 0, 0.35 * fright * (1.0 if i % 2 else -1.0)))


func act(delta: float) -> void:
	_dart_at -= delta
	if _dart_at <= 0.0: # Checks on something else. Everything, in fact.
		_dart_at = randf_range(0.35, 1.3)
		_dart = randf_range(-0.55, 0.55)
		_glance = randf_range(-0.12, 0.12)
	var buzz := sin(clock * 47.0) * 0.045 * coffee
	aim("chest", Vector3(sin(clock * 3.0) * 0.03, 0, buzz * 0.4))
	aim("neck1", Vector3(0, _dart * 0.4, 0))
	aim("head", Vector3(_glance + buzz * 0.5, _dart * 0.6, buzz))
	for i in 4:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 4.2 - i * 0.7) * 0.10, 0))
	for side: int in [-1, 1]:
		aim_arm(side, 0.75 + buzz, 0.10, 0.85, 0.2) # Clutching a list that isn't there.
	aim("leg1_3", Vector3(maxf(sin(clock * 15.0), 0.0) * 0.28 * (1.0 - stride), 0, 0)) # Tap tap tap tap.
	if cheering:
		hop(0.15)
		var way := 1.0 if _hop % 12 < 6 else -1.0
		aim("head", Vector3(0.22, 0, 0.16 * way))
		for side: int in [-1, 1]:
			aim_arm(side, 0.3, 2.35, 0.3)
	elif sorry: # This was NOT on the schedule.
		aim("chest", Vector3(0.2, 0, buzz))
		aim("neck1", Vector3(0.25, 0, 0))
		aim("head", Vector3(-0.12, 0, buzz * 2.0))
		for side: int in [-1, 1]:
			aim_arm(side, 2.2, 0.75, 1.5, 0.5)


func pose(delta: float) -> void:
	if not posing and feeling == &"": # Calm is a face she puts on between worries.
		face.mood = &"triumphant" if cheering else &"startled" if sorry else [&"rest", &"gritted", &"suspicious", &"rest"][int(clock / 2.6) % 4]
		face.watching = Vector3.INF
	if mouth > 0.0:
		face.hold = {"jaw": mouth * 0.8}
	super(delta)
	if composed:
		_spring_limit = 0.0
	else:
		_spring_limit = 1.0
