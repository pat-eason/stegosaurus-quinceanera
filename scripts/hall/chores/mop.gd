class_name MopChore
extends Chore
## A mop is only as clean as its bucket. It fills with the floor, and has to be
## wrung out before it does any more good. The shine at the end lasts exactly
## until Primo hears that the floor is wet.

const WIDE := 0.40
const THIRST := 1500.0 # How much floor one wringing is good for.
const SPILLS := [[Vector3(-2.6, 0, 1.7), .42], [Vector3(2.5, 0, 1.95), .36], [Vector3(-0.7, 0, -1.25), .40], [Vector3(1.0, 0, -1.3), .30]]

var _floors := {} # Number: Dust.
var _spills: Array[Node3D] = [] # Each remembers how much is left of it.
var _prints: Array[Node3D] = []
var _mop := Node3D.new()
var _head: Node3D
var _bucket := Node3D.new()
var _water: MeshInstance3D
var _murk := 0.0
var _soil := 0.0
var _wringing := false
var _swing := 0.0
var _slosh := 0.0
var _checked := 0.0
var _rub := 1
var _walked := false
var _walking := false
var _grime := StandardMaterial3D.new()


func _init() -> void:
	jobs = 7
	lean = 1.3


func title() -> String:
	return "Mop the floor"


func _ready() -> void:
	var rug := hall.carpet()
	var under := AABB(Vector3(-1.5, -1, -1.05), Vector3(3.0, 2, 2.1))
	for i in 6:
		var dust := Dust.new(hall.hall.surfaces[i], hall.eye(), FixUp.EYE, Color.WHITE, false, preload("res://shaders/grime.gdshader"))
		if rug: # Nobody mops under a rug. Everybody knows, nobody asks.
			var into := rug.global_transform.affine_inverse()
			dust.clear_where(func(seen: Vector2) -> bool: return under.has_point(into * hall.floor_seen(seen)))
		dust.dress(&"wet", 1.0)
		_floors[i] = dust
		dust.finished.connect(_floor_done.bind(i))
	for spec: Array in SPILLS:
		var spill := Node3D.new()
		add_child(spill)
		spill.position = spec[0]
		var wide: float = spec[1]
		var punch := Felt.shiny(Color("b3164f"), 0.12)
		Felt.add(spill, Cutout.extrude(Cutout.circle(wide, 40, 5, wide * 0.16), 0.014), punch, Vector3(0, 0.006, 0))
		for i in 5:
			var a := i * 1.9
			Felt.add(spill, Felt.ball(0.05 + 0.012 * (i % 3)), punch, Vector3(sin(a), 0, cos(a)) * wide * 1.3 + Vector3(0, 0.006, 0), Vector3(1, 0.2, 1))
		spill.set_meta(&"left", 1.0)
		_spills.append(spill)
	add_child(_mop)
	var tool := CleaningThings.build("mop")
	_mop.add_child(tool)
	_head = tool.find_child("head", true, false)
	_mop.visible = false
	add_child(_bucket)
	_bucket.add_child(CleaningThings.build("bucket"))
	_water = Felt.add(_bucket, Felt.tube(0.24, 0.255, 0.02), Felt.shiny(Color("8fd0e6"), 0.08), Vector3(0, 0.27, 0))
	_bucket.position = _inside(Vector3(-0.95, 0, 2.55))
	_bucket.visible = false


func take(up: bool) -> void:
	super(up)
	_mop.visible = up
	_bucket.visible = up and not done()
	if up and not done() and hall.crumbs_left() > 20:
		_once("soup", "You can mop confetti. It makes soup. I'd sweep first, but it's your soup.", 7.0)


func hover(at: Vector2) -> void:
	if not _wringing:
		_mop.position = _inside(_floor(at)) + Vector3(0, 0.08, 0)


func stroke(from: Vector2, to: Vector2) -> void:
	if _wringing:
		return
	var a := _inside(_floor(from), 0.05)
	var b := _inside(_floor(to), 0.05)
	_mop.position = b
	_swing = clampf(_swing + (b.x - a.x) * 1.8, -0.7, 0.7)
	if done():
		return
	if _soil > 0.12 and b.distance_to(_bucket.position) < 0.44: # A clean mop can do the floor around it.
		_wring()
		return
	var dry := _soil >= 1.0
	if dry:
		_once("wring", "That mop is only moving it around now. Into the bucket. Squeeze.", 6.0)
		if _slosh <= 0.0:
			_slosh = 0.5
			Sounds.play(&"no")
			hall.pop(_bucket, 0.3) # Over here.
		return
	var changed := 0
	for dust: Dust in _floors.values():
		changed += dust.sweep(hall.seen(from), hall.seen(to), WIDE, _rub)
	var way := a.distance_to(b)
	for spill in _spills + _prints:
		var gap := Geometry3D.get_closest_point_to_segment(spill.position, a, b).distance_to(spill.position)
		if spill.visible and gap < WIDE + 0.12:
			var left: float = spill.get_meta(&"left") - way / (0.55 if spill in _prints else 2.3)
			spill.set_meta(&"left", left)
			spill.scale = Vector3(0.35 + 0.65 * maxf(left, 0.0), maxf(left, 0.02), 0.35 + 0.65 * maxf(left, 0.0))
			_soil += way * 0.05
			changed += 1
			if left <= 0.0:
				_lick_up(spill)
	_soil = minf(_soil + changed / THIRST, 1.0)
	_tint_mop()
	if _checked <= 0.0:
		_checked = 0.07
		for dust: Dust in _floors.values():
			dust.settle()
	if changed > 0 and _slosh <= 0.0:
		_slosh = 0.3
		Sounds.play(&"slosh", randf_range(0.85, 1.15))
		Controls.buzz(0.1, 0.06)


func _tint_mop() -> void:
	if not _head:
		return
	_grime.albedo_color = Color(0.25, 0.18, 0.13, _soil * 0.75)
	_grime.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for part in _head.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = _grime


func _lick_up(spill: Node3D) -> void:
	spill.visible = false
	Sounds.play(&"pop", 1.2)
	if spill in _prints:
		_all_dry()


func _all_dry() -> void:
	if _walking or done() or _prints.any(func(p: Node3D) -> bool: return p.visible):
		return
	hall.say("Abuela", "Now nobody breathes on it.", &"done", 5.0)
	_bucket.visible = false
	_finish_one(_prints[-1].position)


## In, down, twist, and out again with everything it was holding.
func _wring() -> void:
	_wringing = true
	var top := _bucket.position + Vector3(0, 0.42, 0)
	var dunk := _mop.create_tween()
	dunk.tween_property(_mop, "position", top + Vector3(0, 0.25, 0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	dunk.tween_property(_mop, "position", top - Vector3(0, 0.12, 0), 0.12)
	dunk.tween_callback(func() -> void:
		Sounds.play(&"splash", 1.5)
		Controls.buzz(0.6, 0.15)
		_murk = minf(_murk + _soil * 0.22, 1.0)
		(_water.material_override as StandardMaterial3D).albedo_color = Color("8fd0e6").lerp(Color("5d4a36"), _murk)
		hall.pop(_bucket, 0.22))
	dunk.tween_property(_mop, "rotation:y", TAU * 1.5, 0.42).from(0.0).set_trans(Tween.TRANS_CUBIC)
	dunk.parallel().tween_method(func(t: float) -> void:
		_mop.scale = Vector3(1.0 - 0.25 * sin(t * PI), 1.0, 1.0 - 0.25 * sin(t * PI)), 0.0, 1.0, 0.42)
	dunk.tween_callback(func() -> void: Sounds.play(&"squeeze"))
	dunk.tween_property(_mop, "position", top + Vector3(0, 0.2, 0.3), 0.16)
	await dunk.finished
	_mop.rotation = Vector3.ZERO
	_mop.scale = Vector3.ONE
	_soil = 0.0
	_tint_mop()
	_wringing = false


func _floor_done(i: int) -> void:
	var dust: Dust = _floors[i]
	# It shines a while, and then dries.
	var tween := create_tween()
	tween.tween_property(dust.look(), "shader_parameter/wiped", 1.0, 0.25).from(0.0)
	tween.parallel().tween_property(dust.look(), "shader_parameter/flash", 1.0, 0.8).from(0.0)
	tween.tween_property(dust.look(), "shader_parameter/wet", 0.45, 6.0)
	_finish_one(hall.hall.surfaces[i].position + Vector3(0, 0.05, 0))
	if finished == 6:
		_somebody_walks_in()


## "Is it still wet?" He would like to find out with his feet.
func _somebody_walks_in() -> void:
	if _walked:
		return
	_walked = true
	_walking = true
	hall.open_doors(1.35)
	var primo := Guest.create(&"primo")
	add_child(primo)
	primo.position = Vector3(0, 0, -2.8)
	primo.rotation.y = PI
	hall.say("Primo", "Is the floor wet?", &"plain", 3.0)
	await hall.wait(0.8)
	var path := [Vector3(-0.9, 0, -2.0), Vector3(-1.75, 0, -1.3), Vector3(-1.8, 0, -0.2), Vector3(-1.85, 0, 0.75), Vector3(-1.75, 0, 1.6), Vector3(-1.1, 0, 2.2), Vector3(0.0, 0, 2.35), Vector3(1.1, 0, 2.4), Vector3(2.0, 0, 1.9), Vector3(2.1, 0, 0.9), Vector3(1.95, 0, -0.2), Vector3(1.8, 0, -1.1)]
	for i in path.size():
		var way: Vector3 = path[i] - primo.position
		primo.rotation.y = atan2(-way.x, -way.z)
		hall.hop(primo, path[i], 0.24, 0.22)
		await hall.wait(0.25)
		if not is_inside_tree():
			return
		Sounds.play(&"pat", 1.0 + (i % 3) * 0.1)
		_print_at(path[i], primo.rotation.y)
	primo.rotation.y = PI
	primo.look_at_point(hall.stage().camera.global_position)
	hall.say("Primo", "It's wet.", &"plain", 3.5)
	await hall.wait(1.5)
	Sounds.play(&"whoosh")
	hall.hop(primo, Vector3(0, 0, -2.85), 0.6, 0.5).tween_callback(primo.queue_free)
	await hall.wait(0.7)
	hall.open_doors(0.0)
	_walking = false
	hall.say("Abuela", "PRIMO! …Mija. One more time. I'm so sorry about him.", &"plain", 6.0)
	_all_dry() # In case somebody mopped right behind him.


func _print_at(at: Vector3, turned: float) -> void:
	var pair := Node3D.new()
	add_child(pair)
	pair.position = at
	pair.rotation.y = turned
	pair.set_meta(&"left", 1.0)
	var mud := Felt.material(Color("7a5136"), false)
	for side: int in [-1, 1]:
		Felt.add(pair, Felt.ball(0.1), mud, Vector3(side * 0.12, 0.008, side * 0.04), Vector3(0.85, 0.1, 1.25))
		for toe in 3:
			Felt.add(pair, Felt.ball(0.034), mud, Vector3(side * 0.12 + (toe - 1) * 0.055, 0.008, side * 0.04 - 0.14), Vector3(1, 0.24, 1))
	_prints.append(pair)


func lift() -> void:
	_rub += 1
	for dust: Dust in _floors.values():
		dust.settle()


func _process(delta: float) -> void:
	_checked -= delta
	_slosh -= delta
	_swing = lerpf(_swing, 0.0, 1.0 - exp(-6.0 * delta))
	if not _wringing:
		_mop.rotation.z = -_swing * 0.6
		if _head:
			_head.rotation = Vector3(0, _swing * 2.0, _swing * 0.8)


func glow(amount: float) -> void:
	for dust: Dust in _floors.values():
		dust.glow(amount)


func advice() -> String:
	if _soil > 0.8:
		return "The mop is thirsty, mija. No. The other thing. Full."
	return "Start at the back. If you start at the front, you'll live there now."


func next_stroke() -> Array:
	if _wringing or _walking:
		return []
	if _soil > 0.9:
		return [_mop.position, _bucket.position]
	for spill in _prints + _spills:
		if spill.visible:
			var way := Vector3(0.45 if _rub % 2 else -0.45, 0, 0)
			return [_inside(spill.position - way, 0.05), _inside(spill.position + way, 0.05)]
	for dust: Dust in _floors.values():
		if not dust.done:
			var near := dust.nearest(hall.seen(hall.stage().to_screen(_mop.position)))
			if near != Vector2.INF:
				var to := hall.floor_seen(near)
				var from := Vector3(_mop.position.x, 0, _mop.position.z)
				return [from, _inside(to + (to - from).normalized() * 0.2, 0.05)]
	return []


func to_save() -> Dictionary:
	var swept := {}
	for i: int in _floors:
		if not _floors[i].done and _floors[i].touched:
			swept[str(i)] = _floors[i].to_text()
	return {"finished": finished, "clean": _floors.keys().filter(func(i: int) -> bool: return _floors[i].done), "swept": swept,
		"spills": _spills.map(func(s: Node3D) -> bool: return s.visible)}


func from_save(saved: Dictionary) -> void:
	var clean: Array = saved.get("clean", []).map(func(i: Variant) -> int: return int(i))
	finished = 0
	for i: int in _floors:
		if i in clean:
			_floors[i].done = true
			_floors[i].dress(&"wiped", 1.0)
			_floors[i].dress(&"wet", 0.45)
			finished += 1
		elif saved.get("swept", {}).has(str(i)):
			_floors[i].from_text(str(saved.swept[str(i)]))
			_floors[i].touched = true
	var spills: Array = saved.get("spills", [])
	for i in _spills.size():
		_spills[i].visible = not i < spills.size() or bool(spills[i])
	if finished == 6: # Primo has been. Nobody needs to see that twice.
		finished = jobs
		for spill in _spills:
			spill.visible = false


func complete() -> void:
	_walked = true
	from_save({"clean": range(6)})
	_bucket.visible = false
