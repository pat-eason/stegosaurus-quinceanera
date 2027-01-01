class_name SweepChore
extends Chore
## Confetti doesn't vanish. It gets pushed into a pile, and the pile into the
## dustpan, which comes to help. The last thin line never goes in.

const SCRAPS := 150
const LINE := 7 # The ones that will not go in.
const WIDE := 0.46
const PATIENCE := 5
const COLORS := [Color("e2557c"), PlaySet.GOLD, PlaySet.TEAL, PlaySet.LILAC, PlaySet.CREAM]

var _at := PackedVector3Array()
var _spin := PackedFloat32Array()
var _up := PackedFloat32Array() # How high each is in its little hop.
var _in := 0
var _many := MultiMesh.new()
var _broom := Node3D.new()
var _head: Node3D
var _pan := Node3D.new()
var _mound: MeshInstance3D
var _pan_hop: Tween
var _way := Vector3.FORWARD
var _swing := 0.0
var _swish := 0.0
var _tries := 0
var _ending := false
var _caught := 0 # With this one stroke.
var _idle := 0 # Strokes in a row that caught nothing.


func _init() -> void:
	jobs = 3
	lean = 1.25


func title() -> String:
	return "Sweep up the confetti"


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 15 + hall.hall.number
	var paper := BoxMesh.new()
	paper.size = Vector3(0.13, 0.014, 0.085)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	paper.material = mat
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.mesh = paper
	_many.instance_count = SCRAPS
	for i in SCRAPS:
		var at := Vector3.ZERO
		for attempt in 20:
			at = Vector3(random.randf_range(-3.75, 3.75), 0.03, random.randf_range(-2.0, 2.75))
			if hall.gap_at(at) > 0.08:
				break
		_at.append(at)
		_spin.append(random.randf() * TAU)
		_up.append(0.0)
		_many.set_instance_color(i, COLORS[i % COLORS.size()])
		_draw_one(i)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	add_child(node)
	add_child(_broom)
	var tool := HallThings.make(&"broom")
	tool.scale = Vector3(0.95, 0.8, 0.8)
	_broom.add_child(tool)
	_head = tool.find_child("head", true, false)
	_broom.visible = false
	add_child(_pan)
	_pan.add_child(CleaningThings.build("dustpan"))
	for side: int in [-1, 1]:
		var eye := GooglyEye.create(0.055)
		_pan.add_child(eye)
		eye.position = Vector3(side * 0.13, 0.22, -0.18)
		eye.rotation.y = PI
	_mound = Felt.add(_pan, Felt.ball(0.2), Felt.patterned(Felt.Pattern.DOTS, Color("e2557c"), PlaySet.GOLD, 9.0), Vector3(0, 0.02, -0.04), Vector3(1.2, 0.05, 0.75))
	_mound.visible = false
	_pan.position = _inside(Vector3(0.95, 0, 2.5))
	_pan.visible = false


func _draw_one(i: int) -> void:
	var turn := Basis.from_euler(Vector3(_up[i] * 3.0, _spin[i], _up[i] * 2.0))
	_many.set_instance_transform(i, Transform3D(turn, _at[i] + Vector3(0, _up[i] * 0.35 + 0.0012 * (i % 12), 0)))


func take(up: bool) -> void:
	super(up)
	_broom.visible = up
	_pan.visible = up and not done()


func hover(at: Vector2) -> void:
	_broom.visible = true
	_broom.position = _inside(_floor(at)) + Vector3(0, 0.12, 0)


func stroke(from: Vector2, to: Vector2) -> void:
	var a := _inside(_floor(from))
	var b := _inside(_floor(to))
	_broom.visible = true
	_broom.position = b
	var step := b - a
	if step.length() < 0.004 or _ending:
		return
	_way = _way.lerp(step.normalized(), 0.35).normalized()
	_swing = clampf(_swing + step.x * 1.6, -0.6, 0.6)
	var aside := Vector3(-_way.z, 0, _way.x)
	var pushed := 0
	for i in _at.size():
		if _at[i].x > 90.0:
			continue
		var near := Geometry3D.get_closest_point_to_segment(_at[i], a, b)
		if near.distance_to(_at[i]) > WIDE:
			continue
		# Ahead of the straw, and a little closer to the middle of the pile.
		var across := (_at[i] - b).dot(aside)
		var ahead := maxf((_at[i] - b).dot(_way), 0.13 + 0.16 * fposmod(i * 0.618, 1.0))
		var goes := _inside(b + _way * ahead + aside * across * 0.94, 0.12)
		goes.y = 0.03
		if goes.distance_to(_at[i]) > 0.02:
			pushed += 1
			_up[i] = minf(_up[i] + 0.12, 0.35)
			_spin[i] += 0.5
		_at[i] = goes
		if _in_pan(goes):
			_catch(i)
		else:
			_draw_one(i)
	if pushed > 0 and _swish <= 0.0:
		_swish = 0.19
		Sounds.play(&"sweep", randf_range(0.85, 1.1))
		Controls.buzz(0.15, 0.05)
	if pushed > 12 and _swish > 0.18:
		Sounds.play(&"paper", 1.5)


func _in_pan(point: Vector3) -> bool:
	var here := _pan.global_transform.affine_inverse() * point
	return absf(here.x) < 0.36 and here.z > -0.24 and here.z < 0.3


func _catch(i: int) -> void:
	if SCRAPS - _in <= LINE:
		_refuse(i)
		return
	_in += 1
	_caught += 1
	_at[i] = Vector3(99, -9, 0)
	_draw_one(i)
	if _in % 3 == 0:
		Sounds.play(&"pat", 1.4 + (_in % 30) * 0.02)
	_mound.visible = true
	var full := fposmod(_in, float(SCRAPS - LINE) / 3.0) / (float(SCRAPS - LINE) / 3.0)
	_mound.scale = Vector3(1.2, 0.08 + full * 0.55, 0.75)
	if _in >= int(float(SCRAPS - LINE) * (finished + 1) / 3.0) and finished < 2:
		_empty()
		_finish_one(_pan.position)


## Over the shoulder, and nobody asks where it went.
func _empty() -> void:
	Sounds.play(&"whoosh")
	_mound.visible = false
	var toss := _pan.create_tween()
	toss.tween_property(_pan, "rotation:x", -0.9, 0.14)
	toss.tween_property(_pan, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## That line of dust. Everybody knows that line of dust.
func _refuse(i: int) -> void:
	var lip := _pan.global_transform * Vector3((i % LINE - LINE / 2) * 0.08, 0.03, 0.36 + 0.02 * (i % 2))
	_at[i] = lip
	_up[i] = 0.3
	_draw_one(i)


func lift() -> void:
	_draw_out()
	if done() or not held:
		return
	if SCRAPS - _in <= LINE:
		_try_again()
		return
	_idle = 0 if _caught > 0 else _idle + 1
	_caught = 0
	if _idle >= PATIENCE:
		_idle = 0
		_help()
		return
	# With enough of a pile, the dustpan hurries over and gets in front of it.
	var pile := 0
	for at in _at:
		if at.distance_to(_broom.position + _way * 0.25) < 0.62:
			pile += 1
	if pile >= mini(12, SCRAPS - _in - LINE):
		_fetch_pan(_inside(_broom.position + _way * 0.95, 0.35))


## Some scraps lie where no broom gets at them. The nearest few jump in by themselves.
func _help() -> void:
	var near: Array[int] = []
	for i in _at.size():
		if _at[i].x < 90.0:
			near.append(i)
	near.sort_custom(func(a: int, b: int) -> bool: return _at[a].distance_to(_broom.position) < _at[b].distance_to(_broom.position))
	near.resize(mini(near.size(), mini(5, SCRAPS - _in - LINE)))
	Sounds.play(&"boing", 1.6)
	for i in near:
		var from := _at[i]
		var hop := create_tween()
		hop.tween_method(func(t: float) -> void:
			if _at[i].x < 90.0:
				_at[i] = from.lerp(_pan.position, t) + Vector3(0, sin(t * PI) * 0.5, 0)
				_draw_one(i), 0.0, 1.0, 0.35)
		hop.tween_callback(func() -> void:
			if _at[i].x < 90.0:
				_catch(i))


func _fetch_pan(to: Vector3) -> void:
	if _pan.position.distance_to(to) < 0.25:
		return
	if _pan_hop:
		_pan_hop.kill()
	var back := _broom.position - to
	_pan.rotation = Vector3(0, atan2(back.x, back.z), 0) # Mouth toward the broom.
	_pan_hop = hall.hop(_pan, to, 0.35, 0.35)
	Sounds.play(&"boing", 1.5)


func _try_again() -> void:
	_tries += 1
	Sounds.play(&"hmm", 1.2)
	if _tries == 1:
		hall.say("Abuela", "There is always a line. Go on. Get the line.", &"plain", 5.0)
	elif _tries >= 3:
		_under_the_rug()


## Three honest attempts are enough for anybody.
func _under_the_rug() -> void:
	_ending = true
	hall.say("Abuela", "Nobody beats the line. Lift the rug. I saw nothing.", &"done", 6.0)
	var rug := hall.carpet()
	var to := rug.global_position if rug else _pan.position
	Sounds.play(&"whoosh", 1.3)
	var from := _at.duplicate()
	var slide := create_tween()
	if rug:
		slide.tween_property(rug, "rotation:z", 0.07, 0.15)
	slide.tween_method(func(t: float) -> void:
		for i in _at.size():
			if from[i].x < 90.0:
				_at[i] = from[i].lerp(Vector3(to.x + (i % 5) * 0.05, 0.004, to.z), t)
				_draw_one(i), 0.0, 1.0, 0.4)
	if rug:
		slide.tween_property(rug, "rotation:z", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE)
	slide.tween_callback(func() -> void:
		for i in _at.size():
			_at[i] = Vector3(99, -9, 0)
			_draw_one(i)
		_in = SCRAPS
		_ending = false
		_pan.visible = false
		Sounds.play(&"pat", 0.8)
		_finish_one(to + Vector3(0, 0.1, 1.0)))


## Nothing stays hidden under a table where nobody would ever find it.
func _draw_out() -> void:
	for i in _at.size():
		if _at[i].x > 90.0:
			continue
		var moved := false
		for step in 14:
			if hall.gap_at(_at[i]) > 0.02:
				break
			_at[i] = _inside(_at[i] + Vector3(0, 0, 0.12), 0.12) + Vector3(0, 0.03, 0)
			moved = true
		if moved:
			_draw_one(i)


func _process(delta: float) -> void:
	_swish -= delta
	_swing = lerpf(_swing, 0.0, 1.0 - exp(-7.0 * delta))
	_broom.rotation.z = -_swing
	if _head:
		_head.rotation.z = _swing * 1.3
	for i in _up.size():
		if _up[i] > 0.0:
			_up[i] = maxf(_up[i] - delta * 1.6, 0.0)
			_draw_one(i)


func glow(amount: float) -> void:
	for i in _up.size():
		_up[i] = amount * 0.6
		_draw_one(i)


func advice() -> String:
	return "Push it all into a pile, then let go. The dustpan will come running. It's a good dustpan."


## Gathers from the far side of the thickest patch toward the pan.
func next_stroke() -> Array:
	if _ending:
		return []
	var mouth := _pan.global_transform * Vector3(0, 0, 0.1)
	var best := -1
	var far := -1.0
	for i in _at.size():
		if _at[i].x < 90.0 and _at[i].distance_to(mouth) > far:
			far = _at[i].distance_to(mouth)
			best = i
	if best < 0:
		return []
	var way := (mouth - _at[best]).normalized()
	return [_at[best] - way * 0.3, mouth]


func to_save() -> Dictionary:
	return {"finished": finished, "in": _in}


func from_save(saved: Dictionary) -> void:
	finished = clampi(int(saved.get("finished", 0)), 0, jobs)
	_in = clampi(int(saved.get("in", 0)), 0, SCRAPS)
	if finished == jobs:
		_in = SCRAPS
	elif _in > SCRAPS - LINE:
		_in = SCRAPS - LINE
	for i in _in:
		_at[i] = Vector3(99, -9, 0)
		_draw_one(i)


func complete() -> void:
	from_save({"finished": jobs})
	_pan.visible = false
