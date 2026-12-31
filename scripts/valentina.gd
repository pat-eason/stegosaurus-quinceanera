class_name Valentina
extends BirthdayGirl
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
	var head := holder_at_origin("head")
	# Two good round eyes, a little too open.
	for side: int in [-1, 1]:
		add_eye(head, Vector3(0.080 * side, 1.108, -0.262), 0.055, Vector3(0.04, -0.30 * side, 0))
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
	aim("jaw", Vector3(-0.03, 0, 0))
	for i in 4:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 4.2 - i * 0.7) * 0.10, 0))
	for side: int in [-1, 1]:
		aim_arm(side, 0.75 + buzz, 0.10, 0.85, 0.2) # Clutching a list that isn't there.
	aim("leg1_3", Vector3(maxf(sin(clock * 15.0), 0.0) * 0.28 * (1.0 - stride), 0, 0)) # Tap tap tap tap.
	if cheering:
		hop(0.15)
		var way := 1.0 if _hop % 12 < 6 else -1.0
		aim("head", Vector3(0.22, 0, 0.16 * way))
		aim("jaw", Vector3(-0.5, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.3, 2.35, 0.3)
	elif sorry: # This was NOT on the schedule.
		aim("chest", Vector3(0.2, 0, buzz))
		aim("neck1", Vector3(0.25, 0, 0))
		aim("head", Vector3(-0.12, 0, buzz * 2.0))
		aim("jaw", Vector3(-0.62, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 2.2, 0.75, 1.5, 0.5)


func pose(delta: float) -> void:
	super(delta)
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(-mouth * 0.7, 0, 0))
	if composed:
		_spring_limit = 0.0
	else:
		_spring_limit = 1.0
