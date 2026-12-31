class_name Renata
extends BirthdayGirl
## A T. rex who cries at weddings, birthdays and nice weather. Enormous head,
## enormous heart, arms that can't reach her own tears.


## A tear on each cheek.
var crying := false
## Her mouth and brows, from a full pout at -1 to a brave, wobbly smile at 1.
var smile := 0.4


## Her round 1 ball gown, with her candle.
var gown := false:
	set(on):
		gown = on
		if _gown:
			_gown.visible = on

var _gown: MeshInstance3D


func _ready() -> void:
	wear("renata")
	_gown = wear("renata", "dress")
	gown = gown
	finish_bones()
	gait = {"leg-1_1": 0.8, "leg1_1": -0.8}
	var head := holder_at_origin("head")
	for side: int in [-1, 1]:
		add_eye(head, Vector3(0.0584 * side, 1.3194, -0.3461), 0.0562, Vector3(0.05, -0.10 * side, 0))
	flop("tail2", "tail3", 0.14, 3.8, 0.32, 0.08, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	merge_parts()


func act(_delta: float) -> void:
	# A sniffle every few seconds: up fast, down in two sobs.
	var sniff := fmod(clock, 3.4)
	var sob := (sin(sniff * 16.0) * exp(-sniff * 2.2)) * (1.0 if crying or sorry else 0.35)
	aim("hips", Vector3(0, 0, sin(clock * 1.3) * 0.04))
	aim("chest", Vector3(0.10 * sob, 0, 0))
	aim("neck", Vector3(-0.08 + 0.16 * sob, 0, sin(clock * 1.1) * 0.06))
	aim("head", Vector3(-0.05 + 0.10 * sob, sin(clock * 0.8) * 0.12, 0.05 * sin(clock * 0.9)))
	aim("jaw", Vector3(-0.05 * absf(sob), 0, 0))
	for i in 3:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 1.6 - i * 0.6) * 0.12, 0))
	for side: int in [-1, 1]:
		aim_arm(side, 0.35 + 0.2 * sob, 0.12, 0.5, 0.1)
	if cheering: # Happiest tears in the room.
		hop(0.13)
		aim("head", Vector3(0.14, 0, 0.12 * (1.0 if _hop % 12 < 6 else -1.0)))
		aim("jaw", Vector3(-0.14, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.6 + sin(clock * 24.0 + side) * 0.35, 1.7, 0.3)
	elif sorry: # Face down on the floor, as usual.
		aim("hips", Vector3(-0.42, 0, 0))
		aim("chest", Vector3(-0.38, 0, 0))
		aim("neck", Vector3(-0.35, 0, 0.06 * sin(clock * 9.0)))
		aim("head", Vector3(0.45, 0, 0))
		aim("jaw", Vector3(-0.1, 0, 0))
		for side: int in [-1, 1]: # The legs stay under her.
			aim("leg%d_1" % side, Vector3(0.42, 0, 0))
			aim_arm(side, 1.1, 0.3, 0.7)
		aim("tail1", Vector3(0.5, 0, 0))


func pose(delta: float) -> void:
	super(delta)
	var want := smile
	if cheering:
		want = 0.9
	elif sorry:
		want = -1.0
	# A pout is a nearly shut mouth, with the brows up in the middle.
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(0.15 * maxf(-want, 0.0) - 0.07 * clampf(want * 2.0, 0.0, 1.0) - mouth * 0.3, 0, 0))
	for side: int in [-1, 1]:
		turn("brow%d" % side, Vector3(0, 0, -side * (0.05 - 0.13 * want + 0.04 * sin(clock * 1.7))))
		shift("brow%d" % side, Vector3(0, (0.010 if side < 0 else 0.0) + 0.008 * maxf(want, 0.0) + 0.004 * sin(clock * 2.1), 0))
		var weep := 1.0 if crying or cheering or sorry else 0.0001
		skeleton.set_bone_pose_scale(skeleton.find_bone("tear%d_1" % side), Vector3.ONE * weep)


## Where Pepita stands, in Renata's own space.
func perch() -> Vector3:
	return Vector3(0, 1.415, -0.235)
