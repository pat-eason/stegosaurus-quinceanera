class_name Estela
extends BirthdayGirl
## Estela, sculpted by art/estela.py after her round 1 art. Code moves the bones
## roughly; spring bones make her plates wobble and her tail follow through.
## She faces local -Z and is about two tiles long, nose to tail.

const PLATES := 8
## Her legs, and which pair each steps with: corner to corner, like a trot.
const LEGS := {"leg_fl": 1, "leg_br": 1, "leg_fr": -1, "leg_bl": -1}

## Her expressions and her talking.
var face := FaceRig.new()
## The mood she wears until she starts doing something else.
var _doing := &"rest"
## How much longer a fright or a thrill shows through her mood.
var _passing := 0.0
var _passing_for := 1.0
## Swings her gown.
var skirt := Skirt.new()
## Extra sideways swing of the tail, used by the twirl.
var tail_swing := 0.0
## Holds the tail dead straight for the moment it hits something.
var striking := false

## Her round 1 gown, crown and one slipper.
var gown := false:
	set(on):
		gown = on
		if is_node_ready():
			dress({} if on else null)

## The pieces she has on, and their file names.
var _gown: Dictionary[String, MeshInstance3D] = {}
var _held := Transform3D.IDENTITY
var _rise := Vector3.ZERO
var _lean := Vector3.ZERO

# One hop per six exposures. The lean catches up a pose after lift-off.
const HOP := [0.0, 0.82, 1.06, 0.98, 0.58, 0.0]
const SWAY := [0.0, 0.36, 0.94, 1.06, 0.84, 0.18]
var _cheer_pose := 0
# Gasp first. The head dips past its mark, then the tail curls in behind it.
const BOW := [0.46, 1.06, 1.0, 1.0]
const TUCK := [0.18, 0.84, 1.04, 1.0]
const SHIVER := [0.0, 0.025, -0.012, 0.0]
var _sorry_pose := 0
var _turning := 0.0
var _faced := INF
var _hop_now := 0.0


func _ready() -> void:
	looped = true
	wear("estela")
	finish_bones()
	var head := holder_at_origin("head")
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/estela_pupil.gdshader")
	for side: int in [-1, 1]:
		var eye := add_eye(head, Vector3(0.079360 * side, 0.807488, -0.571392), 0.048608, Vector3(0, -0.10 * side, 0), 1.0, 0.40)
		eye._pupil.material_override = glass
	flop("tail2", "tail4", 0.16, 3.4, 0.35, 0.10, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	for i in PLATES:
		flop("plate%d" % i, "plate%d" % i, 0.2, 3.6, 0.26, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	merge_parts()
	# Hold the padded upper rims over the eyes, and roll both lids
	# together higher on the globe for the laughing expression.
	face.moods[&"rest"] = FaceRig.MOODS.rest.merged({"lid": 0.235}, true)
	face.moods[&"apologetic"] = FaceRig.MOODS.apologetic.merged({"lid": 0.37}, true)
	face.moods[&"laughing"] = FaceRig.MOODS.laughing.merged({"lid": 0.65, "under": 1.37, "scrunch": 1.0}, true)
	add_child(face)
	face.gathers = true
	face.setup(self, [Vector3(-0.10, 0, -0.995), Vector3(0.10, 0, -0.995)])
	gown = gown


## Puts on her gown, or takes it off with null. `look` can have skirt "bell" or
## "slim", bow and crown from 0 to 2, and the colors cloth and trim. An empty
## look is the gown as drawn.
func dress(look: Variant) -> void:
	for piece: MeshInstance3D in _gown.values():
		piece.visible = false
	if look == null:
		return
	var cloth := "dress_" + String(look.get("skirt", "bell"))
	for piece: String in [cloth, "dress_bow%d" % look.get("bow", 0), "dress_crown%d" % look.get("crown", 0)]:
		if piece not in _gown:
			_gown[piece] = wear("estela", piece)
		_gown[piece].visible = true
		if piece == cloth:
			skirt.setup(self, _gown[piece])
		for i in _gown[piece].mesh.get_surface_count():
			var mat: ShaderMaterial = _gown[piece].get_surface_override_material(i)
			mat.set_shader_parameter(&"dyed", look.has("cloth"))
			mat.set_shader_parameter(&"cloth_dye", look.get("cloth", Color.WHITE))
			mat.set_shader_parameter(&"trim_dye", look.get("trim", Color.WHITE))


## Reuse the fitted slipper as a loose prop. It belongs to the set,
## so moving Estela never drags the second shoe along with her.
func loose_slipper() -> MeshInstance3D:
	var shoe := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	shoe.mesh = mesh
	for key: String in _gown:
		if not key.begins_with("dress_bow") or not _gown[key].visible:
			continue
		var piece := _gown[key]
		for i in piece.mesh.get_surface_count():
			var arrays := piece.mesh.surface_get_arrays(i)
			var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var indices := PackedInt32Array()
			for vertex: int in arrays[Mesh.ARRAY_INDEX]:
				if piece.skin.get_bind_name(joints[vertex * 4]) in [&"leg_fl", &"knee_fl"]:
					indices.append(vertex)
			if indices.is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = indices
			arrays[Mesh.ARRAY_BONES] = null
			arrays[Mesh.ARRAY_WEIGHTS] = null
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, piece.get_surface_override_material(i))
	return shoe


## Between poses, stay put even though the tween carries on underneath.
func _process(delta: float) -> void:
	super(delta)
	if Pace.poses_per_second == Pace.SMOOTH:
		skeleton.top_level = false
		skeleton.transform = Transform3D(Basis.from_euler(_lean), _rise)


func pose(delta: float) -> void:
	clock += delta
	var on_twos := Pace.poses_per_second == Pace.ON_TWOS
	if _last_position == Vector3.INF:
		_last_position = global_position
	var moved := global_position.distance_to(_last_position)
	_last_position = global_position
	if on_twos and moved > POSE_JUMP:
		moved = 0.0
		_speed = 0.0
	_speed = lerpf(_speed, moved / delta, 1.0 - exp(-12.0 * delta))
	stride = clampf(_speed, 0.0, 1.0)

	_aims.clear()
	tread.act(delta)
	_drag = (tread.lag * -8.0).limit_length(1.6)
	var facing := global_rotation.y
	if _faced == INF:
		_faced = facing
	_turning = lerpf(_turning, clampf(angle_difference(_faced, facing) / maxf(delta, 0.001), -9.0, 9.0), 1.0 - exp(-14.0 * delta))
	_faced = facing
	var cheer := sin(clock * 6.0) if cheering else 0.0
	var party := absf(cheer) * 0.14
	if cheering and on_twos:
		var beat := _cheer_pose % HOP.size()
		party = HOP[beat] * 0.14
		cheer = SWAY[beat] * (1.0 if _cheer_pose < HOP.size() else -1.0)
		_cheer_pose = (_cheer_pose + 1) % (2 * HOP.size())
	else:
		_cheer_pose = 0
	_hop_now = party
	_rise = Vector3(0, party, 0)
	_lean = Vector3(0, 0, cheer * 0.12)
	if Pace.poses_per_second != Pace.SMOOTH:
		_held = global_transform
		skeleton.top_level = true
		skeleton.global_transform = _held * Transform3D(Basis.from_euler(_lean), _rise)
	# Shoulders against hips on each step. Her neck leads a turn and her tail is last round.
	var along := tread.carry(0.0)
	var lead := clampf(_turning * 0.085, -0.34, 0.34)
	aim("hips", tread.hips_turn * Vector3(1, 0.8, 1.6) + Vector3(0.05 * clampf(_drag.z, -1.0, 1.0), 0, 0.10 * _drag.x))
	aim("chest", along["chest"] * Vector3(0.7, 0.8, -0.8) + Vector3(-_drag.z * 0.10, lead * 0.35, _drag.x * 0.12))
	aim("neck2", Vector3(-_drag.z * 0.22, lead * 0.8, _drag.x * 0.14) + along["neck"])
	aim("head", Vector3(-_drag.z * 0.20 - _drag.y * 0.12, lead * 0.7, _drag.x * 0.10) + along["head"])
	for i in 4:
		aim("tail%d" % (i + 1), Vector3(0, (0.0 if striking else sin(clock * 1.7 - i * 0.6) * 0.10 - clampf(_turning * 0.075, -0.30, 0.30)) + tail_swing, 0) + along["tail1"] * 0.4)
	aim("neck1", Vector3(sin(clock * 1.3) * 0.05 - _drag.z * 0.22, sin(clock * 0.9) * 0.10 + lead, _drag.x * 0.16))
	# Follow the windup tween all the way to a rigid contact pose.
	_spring_limit = 1.0
	if on_twos and striking and not sorry:
		_spring_limit = minf(1.0, absf(tail_swing) * 5.0)
	if _sorry_pose > 0 and (not sorry or not on_twos):
		_sorry_pose = 0
	if sorry:
		var shiver := sin(clock * 22.0) * 0.025
		var bow := 1.0
		var tuck := 1.0
		if on_twos:
			# Let the bow settle without a second dip from the neck spring.
			_spring_limit = 0.28
			bow = BOW[_sorry_pose]
			tuck = TUCK[_sorry_pose]
			shiver = SHIVER[_sorry_pose]
			_sorry_pose = mini(_sorry_pose + 1, BOW.size() - 1)
		aim("chest", Vector3(-0.16 * bow, 0, 0))
		aim("neck1", Vector3(-0.42 * bow, shiver, 0))
		aim("neck2", Vector3(0.22, 0, 0.16) * bow)
		for i in 4: # Hiding the evidence.
			aim("tail%d" % (i + 1), Vector3(0.10, 0.48, 0) * tuck)
	if posing:
		_aims.clear()
		_spring_limit = 0.0
	if not posing:
		for key: String in gesture:
			if not key.ends_with("_at"):
				aim(key, _aims.get(key, Vector3.ZERO) + asked(key))
	for extra: Dictionary in [stance, hold]:
		for bone_name: String in extra:
			aim(bone_name, _aims.get(bone_name, Vector3.ZERO) + extra[bone_name])
	for bone_name: String in _aims:
		_poses[bone_name] = _poses.get(bone_name, Vector3.ZERO)
	var exact := posing or sorry and on_twos # Those poses are drawn one by one.
	for bone_name: String in _poses:
		var goal: Vector3 = _aims.get(bone_name, Vector3.ZERO)
		if exact or striking and bone_name.begins_with("tail"):
			_poses[bone_name] = goal
			_goals.erase(bone_name)
			_rates.erase(bone_name)
		else:
			_poses[bone_name] = _follow(bone_name, goal, _poses[bone_name], delta)
		turn(bone_name, _poses[bone_name])
	_step(delta)
	_make_a_face(delta)
	face.act(delta)
	if not _gown.is_empty():
		skirt.act(delta)


## Her body rides on four legs that stand where they were put down.
func _step(delta: float) -> void:
	var hips := skeleton.find_bone("hips")
	if posing:
		skeleton.set_bone_pose_position(hips, _rest.hips)
		for leg: String in LEGS:
			skeleton.set_bone_pose_position(skeleton.find_bone(leg), skeleton.get_bone_rest(skeleton.find_bone(leg)).origin)
			turn(leg, hold.get(leg, Vector3.ZERO) + stance.get(leg, Vector3.ZERO))
			turn(leg.replace("leg", "knee"), Vector3.ZERO)
		return
	var breath := Vector3(0, sin(clock * 2.2) * 0.006, 0)
	_poses_at["hips"] = _follow("hips_at", tread.hips_at * Vector3(1.0, 1.1, 1.0) + breath + asked("hips_at")
		+ Vector3(0, clampf(_drag.y, -1.0, 1.0) * -0.04, 0), _poses_at.get("hips", Vector3.ZERO), delta)
	skeleton.set_bone_pose_position(hips, _rest.hips + _poses_at.hips)
	var into := skeleton.global_transform.affine_inverse()
	for leg: String in LEGS:
		var side: int = LEGS[leg]
		var id := skeleton.find_bone(leg)
		var home: Vector3 = _rest[leg]
		var long := home.y
		var body := skeleton.get_bone_global_pose(skeleton.get_bone_parent(id))
		var pair := tread.pair(side)
		var at := into * (pair * Vector3(home.x, 0, home.z) + Vector3(0, tread.raised(side) * 0.9 + _hop_now, 0))
		var joint := body * skeleton.get_bone_rest(id).origin
		var facing := Quaternion(Vector3.UP, clampf(angle_difference(global_rotation.y, pair.basis.get_euler().y), -0.5, 0.5))
		var knee := skeleton.find_bone(leg.replace("leg", "knee"))
		if knee < 0:
			var way := (at - joint).normalized()
			skeleton.set_bone_pose_rotation(id, body.basis.get_rotation_quaternion().inverse() * Quaternion(Vector3.DOWN, way) * facing)
			# The top of the leg slides a little under her gown, so the foot is always where it should be.
			skeleton.set_bone_pose_position(id, body.affine_inverse() * (joint + (at - joint - way * long).limit_length(0.16)))
			continue
		# Elbows point back and hind knees point forward, like anybody on four legs.
		var upper := skeleton.get_bone_rest(knee).origin
		var lower := Vector3(home.x, 0, home.z) - home - upper
		# A straight leg gives a little first, so it never locks. Past its reach the hip slides.
		var whole := upper.length() + lower.length() - 0.003
		var far := at - joint
		var slid := (far - far.normalized() * whole).limit_length(0.16) if far.length() > whole else Vector3.ZERO
		far -= slid
		var length := clampf(far.length(), absf(upper.length() - lower.length()) + 0.02, whole)
		var line := far.normalized()
		var along := (upper.length_squared() - lower.length_squared() + length * length) / (2.0 * length)
		var out := facing * Vector3(signf(home.x) * 0.25, 0, 1.0 if leg.contains("_f") else -1.0)
		out = (out - line * out.dot(line)).normalized()
		var bent := line * along + out * sqrt(maxf(upper.length_squared() - along * along, 0.0))
		var thigh := Quaternion(upper.normalized(), bent.normalized())
		var shin := Quaternion(lower.normalized(), (line * length - bent).normalized()) * facing
		skeleton.set_bone_pose_rotation(id, body.basis.get_rotation_quaternion().inverse() * thigh)
		skeleton.set_bone_pose_position(id, body.affine_inverse() * (joint + slid))
		skeleton.set_bone_pose_rotation(knee, thigh.inverse() * shin)


## Puts a mood on her face. It stays until she cheers, strikes or is sorry.
func feel(mood: StringName) -> void:
	_doing = _what_shows()
	face.mood = mood
	if _passing <= 0.0:
		face.also_amount = 0.0


## A mood that flashes across her face and fades into the one underneath.
func flash(mood: StringName, seconds := 0.9) -> void:
	face.also = mood
	_passing = seconds
	_passing_for = seconds


## Says a line aloud, in a mood. Empty keeps the mood she is in.
func speak(line: String, mood := &"") -> void:
	if mood != &"":
		feel(mood)
	face.say(line)


func _what_shows() -> StringName:
	return &"apologetic" if sorry else &"happy" if striking else &"delighted" if cheering else &"rest"


func _make_a_face(delta: float) -> void:
	var doing := _what_shows()
	if doing != _doing:
		if doing == &"apologetic" and _doing != &"rest":
			flash(&"startled", 1.1)
		feel(doing)
	if _passing > 0.0:
		_passing = maxf(_passing - delta, 0.0)
		face.also_amount = smoothstep(0.0, 0.45, _passing / _passing_for)


## Her eyes follow a point, unless her mood makes her look away.
func look_at_point(point: Vector3) -> void:
	super(point)
	face.watching = Vector3.INF if FaceRig.MOODS[face.mood].has("look") else point
