class_name FaceRig
extends Node
## Works a sculpted face: lips, cheeks, furrows, brows, lids and pupils. Give it
## a mood, or a line to say, and it does the small things by itself: blinks,
## darting eyes, brows that jump with the voice.
##
## The shapes are cut in art/<name>.py. Lids and brows are bones: lid_l, under_l,
## brow_l, brow_in_l, brow_out_l and the same with _r.

## Each mood names only what differs from a blank face. Keys without _l or _r
## move both sides. up, inner and outer lift the brows, lid and under close the
## lids, droop hangs the lids' outer corners, pupil is its size, jaw opens her mouth.
const MOODS := {
	&"rest": {"smile": 0.5, "cheek": 0.15, "lid": 0.10},
	&"happy": {"smile": 0.85, "cheek": 0.55, "under": 0.18, "up": 0.25},
	&"apologetic": {"smile_l": 0.42, "frown_r": 0.30, "inner": 0.85, "outer": -0.12, "up": 0.32, "furrow": 0.65, "raise": 0.35, "lid": 0.40, "under": 0.10, "press": 0.35, "look": Vector2(0.0, -0.30)},
	&"embarrassed": {"wave": 1.0, "smile_r": 0.80, "frown_l": 0.30, "press": 0.35, "cheek": 0.75, "blush": 1.0, "inner": 0.8, "outer": -0.08, "up": 0.26, "raise": 0.30, "lid": 0.38, "under": 0.25, "look": Vector2(-0.85, -0.25)},
	&"hopeful": {"smile": 0.75, "cheek": 0.35, "jaw": 0.26, "inner": 0.65, "up": 0.75, "raise": 0.45, "lid": -0.1, "pupil": 0.95, "look": Vector2(0.10, 1.10)},
	&"delighted": {"smile": 1.0, "cheek": 0.85, "wide": 0.22, "jaw": 0.84, "up": 0.95, "raise": 0.35, "under": 0.15, "pupil": 0.97},
	&"startled": {"round_o": 1.0, "jaw": 0.49, "up": 1.3, "raise": 1.0, "lid": -0.3, "pupil": 0.66},
	&"sad": {"frown": 0.92, "lip_down": 0.10, "chin": 0.9, "inner": 1.1, "outer": -0.65, "furrow": 0.6, "raise": 0.45, "lid": 0.42, "look": Vector2(0.0, -0.45)},
	&"laughing": {"smile": 1.0, "cheek": 1.0, "wide": 0.28, "jaw": 0.95, "lid": 0.71, "under": 1.32, "up": 0.7, "scrunch": 0.6},
	&"cross": {"frown": 0.5, "press": 0.55, "up": -0.66, "inner": -1.10, "outer": 0.42, "furrow": 1.0, "scrunch": 0.4, "lid": 0.30, "under": 0.25},
}
## What her mouth does for each sound. The mood shows through underneath.
const SOUNDS := {
	"m": {"press": 1.0, "jaw": 0.0},
	"f": {"bite": 0.95, "lip_up": 0.5, "jaw": 0.07},
	"e": {"wide": 0.85, "jaw": 0.26, "lip_up": 0.25, "lip_down": 0.3},
	"a": {"jaw": 0.72, "lip_up": 0.2},
	"o": {"round_o": 1.0, "jaw": 0.50},
	"u": {"pucker": 1.0, "jaw": 0.24},
	"s": {"small": 1.0, "jaw": 0.11, "lip_up": 0.08, "lip_down": 0.12},
	" ": {"jaw": 0.02},
}
const LETTERS := {"b": "m", "m": "m", "p": "m", "f": "f", "v": "f", "e": "e", "i": "e", "y": "e", "a": "a", "h": "a", "o": "o", "u": "u", "w": "u", "q": "u"}
## How far her jaw swings when it is fully open, and how lids turn to close.
const JAW := 0.18
const LID := deg_to_rad(84.0)
const UNDER := deg_to_rad(76.0)
## How far open lids roll back behind the globe, so the whole round eye shows from the side.
const TUCK := deg_to_rad(50.0)

## The moods this face knows. A character can add their own.
var moods: Dictionary = MOODS.duplicate()
## What the mouth does for each sound. Somebody with a mustache needs bigger ones.
var sounds: Dictionary = SOUNDS.duplicate()
var mood := &"rest"
## For lips that gather all the way round, from art/round_mouth.py. While they purse, a grin or a
## scowl lets go of the corners, and the jaw opens just as far as the shape was cut for.
var gathers := false
## How strongly a pouting lip is shaded. The shading was painted for Estela's lip, so new characters leave it off.
var pout := 1.0
## Half-closed lids stay round domes over the eye. Off, their corners fold back until she blinks.
var domed := false
## Mixes a second mood in, from 0 to 1.
var also := &"rest"
var also_amount := 0.0
## Adds to any key by hand, for photos.
var hold := {}
## Where her eyes point: a place in the world, or INF to follow the mood.
var watching := Vector3.INF

var _owner: Relative
var _mesh: Array[MeshInstance3D] = []
var _eyes: Array[GooglyEye] = []
var _axes: Array[Vector3] = []
var _now := {}
var _speech: Array[String] = []
var _spoken := 0.0
var _voice := 0.0
var _clock := 0.0
var _blink_in := 1.4
var _blink := 0.0
var _dart := Vector2.ZERO
var _dart_in := 0.7
var _luck := RandomNumberGenerator.new()


## ways: where each eye faces on her head, left then right.
func setup(owner: Relative, ways: Array[Vector3]) -> void:
	_owner = owner
	_eyes = owner.eyes
	_luck.seed = 7
	for body in owner.skeleton.get_children():
		if body is MeshInstance3D and body.name.begins_with("Face"):
			_mesh.append(body)
	for way in ways:
		_axes.append(Vector3.UP.cross(way).normalized())


## Moves her mouth through a line. Returns how many seconds it takes.
func say(line: String, seconds := 0.0) -> float:
	_speech.clear()
	var last := ""
	for letter in line.to_lower():
		var sound := " " if letter in " .,!?" else String(LETTERS.get(letter, "s"))
		if sound == last:
			continue
		last = sound
		_speech.append(sound)
		if letter in ".!?":
			_speech.append_array([" ", " "])
	_spoken = 0.0
	_voice = _speech.size() / seconds if seconds > 0.0 else 11.0
	return _speech.size() / _voice


func is_talking() -> bool:
	return _spoken * _voice < _speech.size()


func _want(key: String) -> float:
	var both := key.trim_suffix("_l").trim_suffix("_r")
	var value := 0.0
	for pair: Array in [[mood, 1.0 - also_amount], [also, also_amount]]:
		var set_: Dictionary = moods[pair[0]]
		value += float(set_.get(key, set_.get(both, 1.0 if key == "pupil" else 0.0))) * pair[1]
	return value


func act(delta: float) -> void:
	_clock += delta
	var goal := {}
	for key: String in ["smile_l", "smile_r", "frown_l", "frown_r", "cheek_l", "cheek_r", "wide", "small", "round_o", "pucker", "lip_up", "lip_down", "press", "bite", "furrow", "raise", "scrunch", "chin", "puff", "wave",
			"jaw", "lid_l", "lid_r", "under_l", "under_r", "up_l", "up_r", "inner_l", "inner_r", "outer_l", "outer_r", "droop_l", "droop_r", "blush", "pupil"]:
		goal[key] = _want(key)
	var accent := 0.0
	if is_talking():
		var at := int(_spoken * _voice)
		var sound: Dictionary = sounds[_speech[at]]
		_spoken += delta
		for key: String in ["wide", "small", "round_o", "pucker", "press", "bite", "lip_up", "lip_down", "chin"]:
			goal[key] = sound.get(key, 0.0)
		var opens: float = sound.jaw
		if gathers: # Lips are always on their way from one sound to the next.
			var along := _spoken * _voice - 0.5
			var from: Dictionary = sounds[_speech[clampi(floori(along), 0, _speech.size() - 1)]]
			var to: Dictionary = sounds[_speech[clampi(floori(along) + 1, 0, _speech.size() - 1)]]
			var between := smoothstep(0.0, 1.0, along - floorf(along))
			for key: String in ["wide", "small", "round_o", "pucker", "press", "bite", "lip_up", "lip_down", "chin"]:
				goal[key] = lerpf(from.get(key, 0.0), to.get(key, 0.0), between)
			opens = lerpf(from.jaw, to.jaw, between)
		for key: String in ["smile_l", "smile_r", "frown_l", "frown_r"]:
			goal[key] *= 1.0 - 0.45 * clampf(sound.get("pucker", 0.0) + sound.get("round_o", 0.0) + sound.get("press", 0.0) * 0.4, 0.0, 1.0)
		goal.jaw = opens * (1.0 + 0.11 * sin(_clock * 3.1))
		accent = maxf(0.0, sin(_clock * 5.6) * sin(_clock * 2.3 + 1.0))
		goal.inner_l += 0.23 * accent
		goal.inner_r += 0.18 * goal.jaw
		goal.under_l += 0.13 * accent
		goal.under_r += 0.13 * accent
		goal.cheek_l += 0.25 * goal.wide
		goal.cheek_r += 0.25 * goal.wide
		goal.up_l += accent * 0.55
		goal.up_r += accent * 0.55
		goal.raise += accent * 0.35
	# Blink every few seconds, sometimes twice, and more while she talks.
	_blink_in -= delta * (1.5 if is_talking() else 1.0)
	if _blink_in <= 0.0 and not _owner.get("posing"): # No blinks in photos.
		_blink = 0.20
		_blink_in = 0.32 if _luck.randf() < 0.18 else _luck.randf_range(1.8, 4.6)
	var shut := 0.0
	if _blink > 0.0:
		_blink -= delta
		shut = 1.0
	if gathers:
		var round_ := clampf(goal.round_o + goal.pucker, 0.0, 1.0)
		for key: String in ["smile_l", "smile_r", "frown_l", "frown_r", "cheek_l", "cheek_r", "wide", "small", "press", "bite", "lip_up", "lip_down", "chin", "wave"]:
			goal[key] *= 1.0 - round_
		goal.jaw = lerpf(goal.jaw, (0.50 * goal.round_o + 0.24 * goal.pucker) / maxf(goal.round_o + goal.pucker, 0.01), round_)
	for side: String in ["_l", "_r"]:
		goal["lid" + side] = maxf(goal["lid" + side], shut * 1.02)
		goal["under" + side] = maxf(goal["under" + side], shut * 0.94)
	for key: String in goal:
		var quick := 30.0 if key.begins_with("lid") or key.begins_with("under") else 24.0 if is_talking() and key in ["jaw", "wide", "small", "round_o", "pucker", "press", "bite", "lip_up", "lip_down"] else 11.0
		_now[key] = lerpf(_now.get(key, goal[key]), goal[key], 1.0 - exp(-quick * delta))
	_show()
	# Eyes dart to a new spot now and then, and never drift.
	_dart_in -= delta
	if _dart_in <= 0.0 and not _owner.get("posing"):
		_dart = Vector2(_luck.randf_range(-0.22, 0.22), _luck.randf_range(-0.10, 0.14))
		_dart_in = _luck.randf_range(0.7, 2.4)
	for i in _eyes.size():
		var eye := _eyes[i]
		var way := Vector2(moods[mood].get("look", Vector2.ZERO)).lerp(moods[also].get("look", Vector2.ZERO), also_amount) + _dart
		eye.gaze = way + Vector2(0.56 if i == 0 else -0.56, 0.0) if watching == Vector3.INF else Vector2.INF
		if watching != Vector3.INF:
			eye.target = watching
		eye.visible = _now["blink_l" if i == 0 else "blink_r"] < 0.999
		eye.squeeze = _now.pupil + float(hold.get("pupil", 0.0))


func _roll(reach: float, shut: float) -> float:
	return reach * shut - TUCK * (1.0 - smoothstep(0.0, 0.25, shut))


func _show() -> void:
	var value := func(key: String) -> float: return _now[key] + float(hold.get(key, hold.get(key.trim_suffix("_l").trim_suffix("_r"), 0.0)))
	for side: String in ["_l", "_r"]:
		var cover: float = LID * value.call("lid" + side) + UNDER * value.call("under" + side)
		_now["blink" + side] = smoothstep(2.46, 2.61, cover)
		if domed:
			_now["blink" + side] = maxf(_now["blink" + side], 0.75 * smoothstep(0.15, 0.42, value.call("lid" + side)))
	for mesh in _mesh:
		for i in mesh.get_blend_shape_count():
			var key := String(mesh.mesh.get_blend_shape_name(i))
			if key in _now:
				mesh.set_blend_shape_value(i, value.call(key))
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_surface_override_material(i) as ShaderMaterial
			if mat:
				mat.set_shader_parameter(&"blush", value.call("blush"))
				mat.set_shader_parameter(&"furrow", value.call("furrow"))
				mat.set_shader_parameter(&"pout", value.call("chin") * pout)
				var purse := clampf(value.call("round_o") + value.call("pucker"), 0.0, 1.0)
				if gathers: # The gathered cloth takes over early, or the old lip shows through inside the mouth.
					purse = smoothstep(0.08, 0.50, purse)
				# The cloth and its loose wool shells share the second layout.
				while mat:
					mat.set_shader_parameter(&"purse", purse)
					mat = mat.next_pass as ShaderMaterial
	var bones := _owner.skeleton
	_owner.turn("jaw", Vector3(-JAW * value.call("jaw"), 0, 0))
	for i in 2:
		var side: String = ["_l", "_r"][i]
		var out := -1.0 if i == 0 else 1.0
		bones.set_bone_pose_rotation(bones.find_bone("lid" + side), Quaternion(Vector3.BACK, -0.5 * out * value.call("droop" + side)) * Quaternion(_axes[i], _roll(LID, value.call("lid" + side))))
		bones.set_bone_pose_rotation(bones.find_bone("under" + side), Quaternion(_axes[i], -_roll(UNDER, value.call("under" + side))))
		var up: float = value.call("up" + side)
		var inner: float = value.call("inner" + side)
		var outer: float = value.call("outer" + side)
		if inner < 0.0:
			_scowl(i, clampf(-inner / 1.1, 0.0, 1.0), up, outer)
			continue
		_owner.shift("brow" + side, Vector3(0, 0.011 * up, 0.010 * up))
		_owner.turn("brow" + side, Vector3(0, 0, (inner - outer) * -0.42 * out))
		_owner.shift("brow_in" + side, Vector3(-0.004 * out * maxf(-inner, 0.0), 0.015 * inner, 0.010 * inner))
		_owner.turn("brow_in" + side, Vector3(0, 0, inner * -0.40 * out))
		_owner.shift("brow_out" + side, Vector3(0, 0.014 * outer, 0.008 * outer))
		_owner.turn("brow_out" + side, Vector3(0, 0, outer * 0.35 * out))


## An angry brow stays in one piece. Its inner end slides down onto the bridge of the nose,
## above the eye, and the rest swings up from there, so it never cuts into the eye.
func _scowl(i: int, amount: float, up: float, outer: float) -> void:
	var side: String = ["_l", "_r"][i]
	var out := -1.0 if i == 0 else 1.0
	var middle: Vector3 = _owner._rest["brow" + side]
	var apart := absf(middle.x - (_owner._rest["brow_in" + side] as Vector3).x)
	var eye := _eyes[i].radius
	# From the middle of the brow to its inner end, at rest and on the bridge.
	var end := Vector3(-1.75 * apart * out, -0.67 * apart, 0)
	var lifted := middle + end + Vector3(0, 0.011 * up, 0.010 * up)
	var at: Vector3 = _owner._rest["lid" + side]
	var bridge := Vector3(at.x - minf(1.05 * eye, absf(at.x) - 0.45 * apart) * out, at.y + 0.88 * eye + 0.60 * apart, 0)
	bridge.z = middle.z + (bridge.y - middle.y - end.y) * 0.9
	var pivot := lifted.lerp(bridge, amount)
	var angle := lerpf(0.42 * outer, 0.47 + 0.10 * outer, amount) * out
	_owner.shift("brow" + side, pivot - end.rotated(Vector3.BACK, angle) - middle)
	_owner.turn("brow" + side, Vector3(0, 0, angle))
	_owner.shift("brow_in" + side, Vector3.ZERO)
	_owner.turn("brow_in" + side, Vector3(0, 0, -0.10 * amount * out))
	_owner.shift("brow_out" + side, Vector3(0, 0.006 * outer, 0.004 * outer))
	_owner.turn("brow_out" + side, Vector3(0, 0, outer * 0.15 * out))
