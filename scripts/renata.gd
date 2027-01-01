class_name Renata
extends FacedGirl
## A T. rex who cries at weddings, birthdays and nice weather. Enormous head,
## enormous heart, arms that can't reach her own tears.


## The eight faces on her sheet, in its order.
const LOOKS := [{"mood": &"rest"}, {"mood": &"shy"}, {"mood": &"sad"}, {"mood": &"weeping"},
	{"mood": &"delighted", "hold": {"inner": 0.4}}, {"mood": &"startled", "hold": {"jaw": -0.25, "round_o": -0.5, "pucker": 0.5, "up": -0.4}}, {"mood": &"worried"}, {"mood": &"brave"}]
const OWN := {
	&"rest": {"smile": 0.45, "cheek": 0.15, "inner": 0.55, "outer": -0.2, "up": 0.20},
	&"shy": {"smile": 0.55, "smile_r": 0.80, "cheek": 0.3, "inner": 0.65, "outer": -0.25, "up": 0.25, "look": Vector2(-0.63, 0.30)},
	&"weeping": {"smile": 0.95, "cheek": 1.0, "wide": 0.2, "jaw": 0.66, "lid": 0.71, "under": 1.25, "inner": 0.65, "outer": -0.3, "up": 0.35, "scrunch": 0.4},
	&"sad": {"frown": 0.50, "press": 0.1, "inner": 0.7, "outer": -0.3, "up": 0.15, "raise": 0.3, "lid": 0.0, "pupil": 1.1, "look": Vector2(-0.19, 0.15)},
	&"worried": {"wave": 1.0, "frown": 0.45, "press": 0.2, "inner": 0.75, "outer": -0.35, "up": 0.15, "look": Vector2(0.45, -0.05)},
	&"brave": {"smile": 0.60, "cheek": 0.25, "lid": 0.16, "under": 0.2, "inner": -1.15, "outer": 0.25, "look": Vector2(-0.23, 0.0)},
}
const RIBBON := Color("a9c4f2")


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
var _ribbons: Array[MeshInstance3D] = []
var _flow: Array[float] = [0.0, 0.0]


func _ready() -> void:
	wear("renata")
	_gown = wear("renata", "dress")
	gown = gown
	finish_bones()
	gait = {"leg-1_1": 0.8, "leg1_1": -0.8}
	add_face("renata", 0.50, OWN)
	teeth_drop = 0.003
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
	for i in 3:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 1.6 - i * 0.6) * 0.12, 0))
	for side: int in [-1, 1]:
		aim_arm(side, 0.35 + 0.2 * sob, 0.12, 0.5, 0.1)
	if cheering: # Happiest tears in the room.
		hop(0.13)
		aim("head", Vector3(0.14, 0, 0.12 * (1.0 if _hop % 12 < 6 else -1.0)))
		for side: int in [-1, 1]:
			aim_arm(side, 0.6 + sin(clock * 24.0 + side) * 0.35, 1.7, 0.3)
	elif sorry: # Face down on the floor, as usual.
		aim("hips", Vector3(-0.42, 0, 0))
		aim("chest", Vector3(-0.38, 0, 0))
		aim("neck", Vector3(-0.35, 0, 0.06 * sin(clock * 9.0)))
		aim("head", Vector3(0.45, 0, 0))
		for side: int in [-1, 1]: # The legs stay under her.
			aim("leg%d_1" % side, Vector3(0.42, 0, 0))
			aim_arm(side, 1.1, 0.3, 0.7)
		aim("tail1", Vector3(0.5, 0, 0))


func pose(delta: float) -> void:
	if not posing and feeling == &"":
		face.mood = &"weeping" if cheering else &"sad" if sorry or smile < -0.3 else &"shy" if fmod(clock, 9.0) > 6.0 else &"rest"
	if mouth > 0.0:
		face.hold = {"jaw": mouth * 0.8}
	super(delta)
	var drops := 1.0 if face.mood == &"sad" or crying else 0.0001
	for side: int in [-1, 1]:
		skeleton.set_bone_pose_scale(skeleton.find_bone("tear%d_1" % side), Vector3.ONE * drops)


## Her tears are satin ribbons. They pour while she weeps, and when she is being brave, one gets away.
func react(delta: float) -> void:
	super(delta)
	if _ribbons.is_empty():
		for side: int in [-1, 1]:
			var ribbon := MeshInstance3D.new()
			ribbon.mesh = ImmediateMesh.new()
			var satin := StandardMaterial3D.new()
			satin.albedo_color = RIBBON
			satin.roughness = 0.34
			satin.cull_mode = BaseMaterial3D.CULL_DISABLED
			ribbon.material_override = satin
			holder_at_origin("head").add_child(ribbon)
			_ribbons.append(ribbon)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal := 1.0 if face.mood == &"weeping" else 0.75 if face.mood == &"brave" and i == 1 else 0.0
		_flow[i] = move_toward(_flow[i], goal, delta * 2.2)
		_ribbons[i].visible = _flow[i] > 0.02
		if _ribbons[i].visible:
			_pour(_ribbons[i].mesh, side, _flow[i])


func _pour(mesh: ImmediateMesh, side: float, long: float) -> void:
	var eye := Vector3(0.0651 * side, 1.3194, -0.3461)
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var k := i / 24.0 * long
		# Out over the cheek, then straight down in waves that travel.
		var wave := sin(k * 15.0 - clock * 5.0) * 0.016 * minf(k * 3.0, 1.0)
		var at := eye + Vector3((0.045 + 0.125 * smoothstep(0.0, 0.34, k)) * side + wave, -0.030 - 0.34 * k * k - 0.05 * k, -0.045 - 0.02 * k + wave * 0.9)
		var tilt := cos(k * 15.0 - clock * 5.0) * 0.8 * minf(k * 3.0, 1.0)
		var across := Vector3(cos(tilt), 0.15 * side, sin(tilt)) * 0.019
		var out := Vector3(-sin(tilt), 0.25, -cos(tilt)).normalized()
		for edge: float in [-1.0, 1.0]:
			mesh.surface_set_normal(out)
			mesh.surface_add_vertex(at + across * edge)
	mesh.surface_end()


## Where Pepita stands, in Renata's own space.
func perch() -> Vector3:
	return Vector3(0, 1.415, -0.235)
