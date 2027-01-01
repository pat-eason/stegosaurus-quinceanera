class_name Kin
extends Relative
## Estela's family. Sculpted by art/kin.py with her face, so FaceRig works
## their lips, brows and lids too, and they can talk.

## Moods of their own, on top of the ones FaceRig has.
const MOODS := {
	&"proud": {"smile": 0.60, "cheek": 0.25, "up": 0.30, "inner": 0.25},
	&"teary": {"frown": 0.35, "chin": 0.5, "press": 0.2, "inner": 1.0, "outer": -0.25, "up": 0.45, "raise": 0.4, "lid": 0.16, "under": 0.45, "look": Vector2(0, 0.45)},
	&"moved": {"smile": 0.75, "cheek": 0.45, "inner": 0.75, "up": 0.35, "raise": 0.25, "lid": 0.14, "under": 0.42},
	&"delighted": {"smile": 1.0, "cheek": 0.85, "wide": 0.15, "jaw": 0.52, "up": 0.6, "raise": 0.3, "under": 0.15},
	&"laughing": {"smile": 1.0, "cheek": 1.0, "wide": 0.2, "jaw": 0.56, "lid": 0.71, "under": 1.32, "up": 0.6, "scrunch": 0.6},
	&"asleep": {"lid": 1.02, "under": 0.94, "smile": 0.2, "jaw": 0.10},
}

var face := FaceRig.new()
## Still, for photos: no acting, no blinks.
var posing := false
## Wet eyes. They also fill up whenever the mood is teary.
var weeping := false
## Shown instead of the face that goes with the body's mood, until that mood changes.
var feeling := &""
var _felt := Mood.WAITING
var _seeing := Vector3.INF
var _eye_at: Vector3
var _eye_size: float
var _tears: Array[Node3D] = []
var _steps := {} # Where each foot is, by side.


func _init() -> void:
	super()
	looped = true


func add_eyes(at: Vector3, radius: float, pupil := 0.40) -> void:
	var head := holder_at_origin("head")
	for side: int in [-1, 1]:
		add_eye(head, at * Vector3(side, 1, 1), radius, Vector3(0, -0.10 * side, 0), 1.0, pupil)
	face.moods.merge(MOODS, true)
	face.gathers = true
	add_child(face)
	_eye_at = at
	_eye_size = radius
	face.setup(self, [Vector3(-0.10, 0, -0.995), Vector3(0.10, 0, -0.995)])


## Says a line aloud, with a face to match. Empty keeps the one that is on.
func speak(line: String, with := &"") -> void:
	if with != &"":
		feel(with)
	face.say(line)


func feel(with: StringName) -> void:
	feeling = with
	_felt = mood


## Their eyes follow a point, unless the mood makes them look away.
func look_at_point(point: Vector3) -> void:
	super(point)
	_seeing = point


func say(line: String, seconds := 0.0) -> float:
	return face.say(line, seconds)


func pose(delta: float) -> void:
	super(delta)
	if posing:
		for bone_name: String in _poses:
			if not bone_name.begins_with("arm"):
				turn(bone_name, Vector3.ZERO)
	if _tears.is_empty(): # After the parts are merged, which would take the glass away.
		var head := holder_at_origin("head")
		for side: int in [-1, 1]:
			_tears.append(_tear(head, _eye_at * Vector3(side, 1, 1), _eye_size, side))
	for tear: Node3D in _tears:
		tear.visible = weeping or face.mood == &"teary"
	for side: int in _steps:
		_reach(side)
	if mood != _felt:
		_felt = mood
		feeling = &""
	if feeling != &"" and not posing:
		face.mood = feeling
	if not posing:
		face.watching = Vector3.INF if face.moods[face.mood].has("look") else _seeing
	face.act(delta)
	react(delta)


func _still() -> bool:
	return posing


## Small things on a face that join in with it: a mustache, hairpins.
func react(_delta: float) -> void:
	pass


## How strongly the face shows something right now: both sides, averaged.
func shows(key: String) -> float:
	if key in face._now:
		return face._now[key] + float(face.hold.get(key, 0.0))
	return 0.5 * (shows(key + "_l") + shows(key + "_r")) if key + "_l" in face._now else 0.0


## Moves a bone from where it was built.
func shift(bone_name: String, by: Vector3) -> void:
	var id := skeleton.find_bone(bone_name)
	var parent := skeleton.get_bone_parent(id)
	var base: Vector3 = _rest[bone_name] - (_rest[skeleton.get_bone_name(parent)] if parent >= 0 else Vector3.ZERO)
	skeleton.set_bone_pose_position(id, base + by)


## Puts a foot somewhere and bends the knee to reach it, until lift_off. by: how far it is from where
## it stands at rest, in the figure's own space, so a foot stays put while the hips dip, sway or tilt.
## toe: turns the foot itself; x lifts the toes. front: a front foot of somebody on all fours.
func step(side: int, by: Vector3, toe := Vector3.ZERO, front := false) -> void:
	_steps[side * (2 if front else 1)] = [by, toe]


## Lets a leg hang from the hips again.
func lift_off(side: int, front := false) -> void:
	if _steps.erase(side * (2 if front else 1)):
		var joints := _leg(side * (2 if front else 1))
		for joint in joints:
			turn(joint, Vector3.ZERO)
		shift(joints[2], Vector3.ZERO)


## The three joints of a leg, from the top. Front legs count as 2 and -2.
func _leg(which: int) -> Array[String]:
	if absi(which) == 2:
		return ["arm%d_1" % signi(which), "arm%d_2" % signi(which), "arm%d_3" % signi(which)]
	return ["leg%d" % which, "knee%d" % which, "foot%d" % which]


func _reach(which: int) -> void:
	var names := _leg(which)
	if not _rest.has(names[0]):
		return
	var front := absi(which) == 2
	var from := "chest" if front else "hips"
	var body := skeleton.get_bone_global_pose(skeleton.find_bone(from))
	var top: Vector3 = _rest[names[0]] - _rest[from]
	var shin: Vector3 = _rest[names[2]] - _rest[names[1]]
	var thigh: Vector3 = _rest[names[1]] - _rest[names[0]]
	var goal := body.affine_inverse() * (_rest[names[2]] + _steps[which][0] as Vector3)
	var long := thigh.length()
	var low := shin.length()
	var away := goal - top
	var far := clampf(away.length(), absf(long - low) + 0.02, (long + low) * 0.999)
	var way := away.normalized() if away.length() > 0.001 else Vector3.DOWN
	# Knees point forward and a little out, elbows back.
	var ahead := Vector3(0.10 * signi(which), 0, 1 if front else -1)
	if absf(way.dot(ahead.normalized())) > 0.9: # Kicking straight out: the knee goes up.
		ahead = Vector3.UP
	ahead = (ahead - way * ahead.dot(way)).normalized()
	var bend := clampf((long * long + far * far - low * low) / (2.0 * long * far), -1.0, 1.0)
	var knee := top + (way * bend + ahead * sqrt(1.0 - bend * bend)) * long
	var ankle := top + way * far
	var upper := Quaternion(thigh.normalized(), (knee - top).normalized())
	var lower := Quaternion(shin.normalized(), (ankle - knee).normalized())
	skeleton.set_bone_pose_rotation(skeleton.find_bone(names[0]), upper)
	skeleton.set_bone_pose_rotation(skeleton.find_bone(names[1]), upper.inverse() * lower)
	var foot := skeleton.find_bone(names[2])
	var sole := body.basis.get_rotation_quaternion().inverse() * Quaternion.from_euler(_steps[which][1])
	skeleton.set_bone_pose_rotation(foot, lower.inverse() * sole)
	# Felt legs stretch a little when the ground is further than they reach.
	skeleton.set_bone_pose_position(foot, shin + lower.inverse() * (goal - ankle))


## A glass bead of a tear, welling at the outer corner of an eye.
func _tear(head: Node3D, eye: Vector3, radius: float, side: int) -> Node3D:
	var drop := MeshInstance3D.new()
	var bead := Felt.ball(radius * 0.25)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.80, 0.91, 1.0, 0.62)
	glass.roughness = 0.04
	glass.metallic_specular = 1.0
	glass.rim_enabled = true
	glass.rim = 0.8
	bead.material = glass
	drop.mesh = bead
	drop.position = eye + Vector3(radius * 0.62 * side, -radius * 0.98, -radius * 0.62)
	drop.scale = Vector3(0.85, 1.35, 0.7)
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(drop)
	return drop
