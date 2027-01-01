class_name Feel
extends Node
## Makes the room feel touched as a hand passes over it: cloth dents and
## settles, and loose things lean away and swing back. Only for play. It never
## moves or picks up anything, and a new model needs nothing but felt to join in.

const TRAIL := 4
const DEEP := 0.08
## How loosely things swing, by words in their name. Others stay put and only dent.
const LOOSE := {"balloon": 1.5, "flower": 1.0, "bouquet": 1.0, "vase": 0.9, "pinata": 1.3, "lantern": 1.3, "garland": 1.0, "ribbon": 1.1,
	"banner": 1.0, "swag": 1.0, "papel": 1.2, "hoop": 0.8, "lights": 0.9, "cactus": 0.6, "plant": 0.9, "lamp": 0.35, "duster": 0.8,
	"guest_table": 0.5, "feast_table": 0.5, "long_table": 0.5}
## Soft all the way through, so a finger sinks in.
const SOFT := ["table", "sofa", "armchair", "pinata", "balloon", "cake", "dulce", "flower", "vase", "stool", "window"]
const HARD := ["jukebox", "door", "clock", "mirror", "cabinet", "piano"]

var view: StageView

var _at := Vector3.ZERO
var _was := Vector3.INF
var _deep := 0.0
var _speed := Vector3.ZERO
var _marks: Array[Vector4] = [] # Where the hand was, and how long ago.
var _springs := {} # Each thing that's swinging: [lean, speed, root, looseness, height].
var _soft := {}
var _over: Node3D
var _since := 0.0 # How far the hand went since the last sound.
var _hush := 0.0


static func looseness(kind: String) -> float:
	for word: String in LOOSE:
		if word in kind:
			return LOOSE[word]
	return 0.0


func _exit_tree() -> void:
	for i in TRAIL + 1:
		RenderingServer.global_shader_parameter_set("touch_%d" % i, Vector4.ZERO)


## The hand is at a point in the world, over a thing or just cloth. Root is the
## height where the thing is held, which is its top when it hangs.
func stroke(at: Vector3, thing: Node3D, kind := "", root := 0.0, tall := 1.0) -> void:
	_at = at
	if _was == Vector3.INF:
		_was = at
	if thing != _over:
		_over = thing
		_since += 0.3
		if thing and not _soft.has(thing.get_instance_id()):
			_soft[thing.get_instance_id()] = true
			for words: Array in [[SOFT, 0.55], [HARD, -1.0]]:
				if words[0].any(func(word: String) -> bool: return word in kind):
					_tell_cloth(thing, &"give", words[1])
	var loose := looseness(kind)
	if thing and loose > 0.0 and not _springs.has(thing) and _speed.length() > 0.15 and not Party.settings.calm:
		_springs[thing] = [Vector3.ZERO, Vector3.ZERO, root, loose, maxf(tall, 0.25)]


## The hand is gone, and whatever it touched settles.
func lift() -> void:
	_over = null
	_was = Vector3.INF
	_at = Vector3.INF


func _process(delta: float) -> void:
	_hush -= delta
	var here := _at != Vector3.INF and _was != Vector3.INF
	var step := (_at - _was) if here else Vector3.ZERO
	if step.length() > 1.6: # It jumped, from the floor to the wall perhaps.
		step = step.limit_length(0.1)
	_speed = _speed.lerp(step / maxf(delta, 0.001), 1.0 - exp(-18.0 * delta))
	var fast := clampf(_speed.length() / 3.0, 0.0, 1.0)
	_deep = lerpf(_deep, DEEP * (0.6 + 0.4 * fast) if here else 0.0, 1.0 - exp(-12.0 * delta))
	if here:
		if _marks.is_empty() or Vector3(_marks[0].x, _marks[0].y, _marks[0].z).distance_to(_at) > 0.17:
			_marks.push_front(Vector4(_at.x, _at.y, _at.z, 0.0))
			_marks.resize(mini(_marks.size(), TRAIL))
		_rustle(step.length(), fast)
		RenderingServer.global_shader_parameter_set(&"touch_0", Vector4(_at.x, _at.y, _at.z, _deep))
		_was = _at
		RenderingServer.global_shader_parameter_set(&"touch_way", (_at - view.camera.global_position).normalized())
	elif _deep < 0.001:
		RenderingServer.global_shader_parameter_set(&"touch_0", Vector4.ZERO)
	for i in TRAIL:
		var mark := Vector4.ZERO
		if i < _marks.size():
			_marks[i].w += delta
			var age := _marks[i].w
			mark = _marks[i]
			# It springs back a little past flat before it lies still.
			mark.w = DEEP * 0.6 * exp(-4.5 * age) * (cos(11.0 * age) if not Party.settings.calm else 1.0)
			if age > 1.4:
				mark = Vector4.ZERO
		RenderingServer.global_shader_parameter_set("touch_%d" % (i + 1), mark)
	_swing(minf(delta, 0.04))


func _swing(delta: float) -> void:
	for thing: Variant in _springs.keys():
		if not is_instance_valid(thing):
			_springs.erase(thing)
			continue
		var spring: Array = _springs[thing]
		if thing == _over: # Pushed along by the hand.
			spring[1] += Vector3(_speed.x, 0, _speed.z + _speed.y * -0.3).limit_length(4.0) * 7.0 * spring[3] * delta
		spring[1] += (-spring[0] * 70.0 - spring[1] * 3.6) * delta
		spring[0] = (spring[0] + spring[1] * delta).limit_length(0.3 * spring[3])
		var still: bool = thing != _over and spring[0].length() < 0.002 and spring[1].length() < 0.02
		_tell_cloth(thing, &"sway", Vector4.ZERO if still else Vector4(spring[0].x / spring[4], 0, spring[0].z / spring[4], spring[2]))
		if still:
			_springs.erase(thing)


func _tell_cloth(node: Node, what: StringName, to: Variant) -> void:
	if node is GeometryInstance3D:
		node.set_instance_shader_parameter(what, to)
	for child in node.get_children():
		_tell_cloth(child, what, to)


## Soft cloth under a fingertip, quieter when the hand goes slowly.
func _rustle(far: float, fast: float) -> void:
	_since += far
	if _since < 0.5 or _hush > 0.0 or fast < 0.05:
		return
	_since = 0.0
	_hush = 0.17
	var loose: bool = _springs.has(_over)
	Sounds.play(&"rustle" if loose else &"brush", 0.9 + fast * 0.25, lerpf(-27.0, -15.0, fast))
