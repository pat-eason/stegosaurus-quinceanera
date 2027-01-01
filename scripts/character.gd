class_name Character
extends Kin
## Any character made with art/dinosaur.py. Her eyes, moods and soft parts come from
## models/<name>/<name>.json, which her file in art/ writes, so a new one needs no code here:
## Character.create("rosa"). Give her a script of her own, extending this, only for acting nobody else does.

const WAYS := {"down": SkeletonModifier3D.BONE_DIRECTION_MINUS_Y, "up": SkeletonModifier3D.BONE_DIRECTION_PLUS_Y,
	"back": SkeletonModifier3D.BONE_DIRECTION_PLUS_Z, "front": SkeletonModifier3D.BONE_DIRECTION_MINUS_Z}

## Her name in art/ and models/.
var who := ""
var notes := {}
## The faces on her expressions sheet, in its order.
var LOOKS: Array = []
var on_fours := false


static func create(name_: String) -> Character:
	var made := Character.new()
	made.who = name_
	return made


## Reads a character's notes, with moods ready for FaceRig.
static func read(name_: String) -> Dictionary:
	var found: Dictionary = (load("res://models/%s/%s.json" % [name_, name_]) as JSON).data.duplicate(true)
	var own := {}
	for key: String in found.get("moods", {}):
		var mood_: Dictionary = found.moods[key]
		if mood_.has("look"):
			mood_.look = Vector2(mood_.look[0], mood_.look[1])
		own[StringName(key)] = mood_
	found["moods"] = own
	return found


static func place(list: Array) -> Vector3:
	return Vector3(list[0], list[1], list[2])


func _ready() -> void:
	notes = Character.read(who)
	on_fours = notes.get("four_legs", false)
	LOOKS = notes.get("looks", [])
	for look: Dictionary in LOOKS:
		look.mood = StringName(look.mood)
	wear(who)
	finish_bones()
	add_eyes(Character.place(notes.eyes), notes.eye, notes.pupil)
	face.moods.merge(notes.moods, true)
	face.pout = 0.0
	face.domed = true
	for part: Dictionary in notes.get("soft", []):
		flop(part.start, part.end, part.limp, part.spring, part.drag, part.droop, WAYS[part.way])
	merge_parts()


## Somebody on all fours walks corner to corner: each front foot goes with the back one across from it.
func pose(delta: float) -> void:
	super(delta)
	if not on_fours or posing:
		return
	for side: int in [-1, 1]:
		if feet_free or tread.airborne:
			lift_off(side, true)
		else:
			var partner := tread.foot(-side)
			step(side, partner.origin - _rest["foot%d" % -side], Vector3(partner.basis.get_euler().x, 0, 0), true)
			_reach(side * 2)


func react(delta: float) -> void:
	super(delta)
	join_in(self, face, notes.get("joins", []), clock, shows)
	show_teeth(self, shows)


## Belongings that join in with a face. Several feelings on one bone add up.
static func join_in(puppet: Relative, rig: FaceRig, joins: Array, now: float, felt: Callable) -> void:
	var turns := {}
	var moves := {}
	for join: Dictionary in joins:
		var much: float = felt.call(join.feels)
		if rig.is_talking():
			much += join.talk * sin(now * 13.0) * 4.0
		turns[join.bone] = turns.get(join.bone, Vector3.ZERO) + place(join.turn) * much
		moves[join.bone] = moves.get(join.bone, Vector3.ZERO) + place(join.move) * much
	for bone_name: String in turns:
		puppet.turn(bone_name, turns[bone_name])
		puppet.call("shift", bone_name, moves[bone_name])


## Teeth are tucked small behind her lips and grow into place for an open smile.
static func show_teeth(puppet: Relative, felt: Callable, drop := 0.0) -> void:
	var bones := puppet.skeleton
	if bones.find_bone("teeth") < 0:
		return
	var show: float = clampf(felt.call("jaw") * 2.2 + felt.call("lip_up"), 0.0, 1.0) * clampf(1.0 - 2.0 * (felt.call("round_o") + felt.call("pucker")) - felt.call("frown"), 0.0, 1.0)
	for row: String in ["teeth", "teeth_low"]:
		var id := bones.find_bone(row)
		bones.set_bone_pose_position(id, bones.get_bone_rest(id).origin + Vector3(0, (-drop if row == "teeth" else drop * 0.5) * show, 0))
		bones.set_bone_pose_scale(id, Vector3(0.65, 0.5, 0.65).lerp(Vector3.ONE, show))


## Breathing, swaying and each mood's body. The walk, the springs and the face do the rest.
func act(_delta: float) -> void:
	if posing:
		return
	var breath := sin(clock * 2.3)
	var tall := 0.5 if on_fours else 1.0 # Front legs hold half of her up, so she can't lean as far.
	match mood:
		Mood.MET:
			var beat := absf(sin(clock * 4.6))
			aim("chest", Vector3(0.10, 0, 0.05 * sin(clock * 4.6)) * tall)
			aim("neck", Vector3(0.10 + 0.08 * beat, 0, 0.10 * sin(clock * 4.6 - 0.6)))
			aim("head", Vector3(0.05, 0, 0.10 * sin(clock * 4.6 - 1.1)))
			aim("tail1", Vector3(0.10, 0.45 * sin(clock * 9.0), 0))
			if not on_fours:
				for side: int in [-1, 1]:
					aim_arm(side, 0.55 + 0.25 * beat, 0.35, 0.6)
			face.mood = &"delighted"
		Mood.UNMET:
			var way := toward_cause()
			aim("chest", lean(-way, 0.10 * tall) + Vector3(0.02 * breath, 0, 0))
			aim("neck", Vector3(-0.10, 0.35 * way.x, 0))
			aim("head", Vector3(-0.06, 0.30 * way.x, 0.08))
			aim("tail1", Vector3(-0.15, 0.10 * breath, 0))
			if not on_fours:
				for side: int in [-1, 1]:
					aim_arm(side, 0.45, 0.10, 1.0)
			face.mood = &"cross"
		Mood.LIMP:
			aim("chest", Vector3(-0.35, 0, 0.08) * tall)
			aim("neck", Vector3(-0.45, 0, 0.2))
			aim("head", Vector3(-0.25, 0, 0.12))
			face.mood = &"sad"
		_:
			aim("chest", Vector3(0.03 * breath, 0, 0.02 * sin(clock * 0.9)) * tall)
			aim("neck", Vector3(-0.03 + 0.03 * sin(clock * 2.3 - 0.5), 0.08 * sin(clock * 0.6), 0.05 * sin(clock * 0.9 - 0.6)))
			aim("head", Vector3(0.02 * sin(clock * 2.3 - 1.0), 0.10 * sin(clock * 0.6 - 0.7), 0.04 * sin(clock * 0.9 - 1.1)))
			aim("tail1", Vector3(0, 0.14 * sin(clock * 1.4), 0))
			face.mood = &"rest"


## Long necks have several joints. Turns meant for the neck add up and are shared between them.
func aim(bone_name: String, euler: Vector3) -> void:
	if bone_name == "neck" and not _rest.has("neck"):
		var many := 0
		while _rest.has("neck%d" % (many + 1)):
			many += 1
		for i in many:
			var one := "neck%d" % (i + 1)
			super(one, _aims.get(one, Vector3.ZERO) + euler / many)
	elif _rest.has(bone_name):
		super(bone_name, euler)
