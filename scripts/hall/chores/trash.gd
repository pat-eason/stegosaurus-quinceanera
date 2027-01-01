class_name TrashChore
extends Chore
## Cups, plates and worse. Everything the bag touches jumps in, the bag swells,
## and when it can't take any more it has to be dragged out of the door. Slowly.

const KINDS := ["cup", "plate", "napkin", "streamer", "balloon_skin"]
const PIECES := 21
const BAG := 7 # How much one bag takes.
const REACH := 0.42
const ROPE := 0.42

var _pieces: Array[Node3D] = []
var _home: Array[Vector3] = []
var _gone := {} # Index: in the bag or out of the door.
var _in_bag: Array[int] = []
var _bag := Node3D.new()
var _open: Node3D
var _tied: Node3D
var _hauling := false
var _leaving := false
var _strain := 0.0
var _burst := false # Once is funny.
var _tilt := 0.0
var _goal := Vector3.INF


func _init() -> void:
	jobs = PIECES / BAG
	lean = 1.12


func title() -> String:
	return "Take out the trash"


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77 + hall.hall.number
	for i in PIECES:
		var at := Vector3.ZERO
		for attempt in 30: # Not under the furniture.
			at = Vector3(random.randf_range(-3.6, 3.6), 0, random.randf_range(-1.7, 2.6))
			if hall.gap_at(at) > 0.2 and _home.all(func(other: Vector3) -> bool: return other.distance_to(at) > 0.45):
				break
		var piece := CleaningThings.build(KINDS[i % KINDS.size()], i)
		piece.rotation.y = random.randf() * TAU
		piece.scale = Vector3.ONE * 1.25
		at.y = _rise(at)
		piece.position = at
		add_child(piece)
		_pieces.append(piece)
		_home.append(at)
	add_child(_bag)
	_open = CleaningThings.build("bag")
	_tied = CleaningThings.build("tied_bag")
	_bag.add_child(_open)
	_bag.add_child(_tied)
	_tied.visible = false
	_bag.visible = false


## The old rug is thick, and what lies on it lies on top.
func _rise(at: Vector3) -> float:
	var rug := hall.carpet()
	if rug == null:
		return 0.0
	var on := rug.to_local(hall.to_global(at)).abs()
	return 0.06 if on.x < 1.6 and on.z < 1.15 else 0.0


func take(up: bool) -> void:
	super(up)
	_bag.visible = (up and not done()) or _hauling
	if up and done():
		_bag.visible = false


func hover(at: Vector2) -> void:
	if not _hauling and not _leaving and not done():
		_bag.visible = true
		_bag.position = _inside(_floor(at)) + Vector3(0, 0.1, 0)


func stroke(from: Vector2, to: Vector2) -> void:
	if _leaving or done():
		return
	var a := _inside(_floor(from))
	var b := _inside(_floor(to))
	if _hauling:
		_goal = b
		return
	_bag.visible = true
	_bag.position = b
	_tilt = clampf(_tilt + (b.x - a.x) * 1.2, -0.5, 0.5)
	for i in _pieces.size():
		if not _gone.has(i) and _in_bag.size() < BAG:
			if Geometry3D.get_closest_point_to_segment(_home[i], a, b).distance_to(_home[i]) < REACH:
				_stuff(i)


func lift() -> void:
	_goal = Vector3.INF


## Up in an arc and in through the top. The bag feels every one.
func _stuff(i: int) -> void:
	_gone[i] = true
	_in_bag.append(i)
	var many := _in_bag.size()
	var piece := _pieces[i]
	var from := piece.position
	var spin := piece.rotation
	Sounds.play(&"pop", 1.0 + many * 0.07)
	var fly := piece.create_tween()
	fly.tween_method(func(t: float) -> void:
		var mouth := _bag.position + Vector3(0, 0.5 * _bag.scale.y, 0)
		piece.position = from.lerp(mouth, t) + Vector3(0, sin(t * PI) * 0.55, 0)
		piece.rotation = spin + Vector3(t * 5.0, t * 3.0, 0)
		piece.scale = Vector3.ONE * lerpf(1.25, 0.7, t), 0.0, 1.0, 0.3)
	fly.tween_callback(func() -> void:
		piece.visible = false
		Sounds.play(&"paper", 0.9 + many * 0.05)
		Controls.buzz(0.35, 0.07)
		var wide := 0.8 + 0.07 * many
		_bag.scale = Vector3(wide * 1.25, wide * 0.72, wide * 1.25)
		_bag.create_tween().tween_property(_bag, "scale", Vector3.ONE * wide, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if many == BAG:
			_tie())


func _tie() -> void:
	_hauling = true
	_strain = 0.0
	_open.visible = false
	_tied.visible = true
	Sounds.play(&"stitch", 0.7)
	hall.pop(_tied, 0.35)
	hall.open_doors(1.35)
	_once("haul", "That bag is full. Take it out through the doors. Gently. I bought the cheap ones.", 7.0)


func _process(delta: float) -> void:
	_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-6.0 * delta))
	if not _hauling or _leaving:
		_bag.rotation.z = -_tilt
		return
	var heavy := Vector3.ZERO
	if _goal != Vector3.INF:
		var pull := _goal - _bag.position
		pull.y = 0.0
		if pull.length() > ROPE: # It only comes along when the rope is tight.
			heavy = pull.normalized() * minf((pull.length() - ROPE) * 7.0, 6.5) * delta
			_bag.position += heavy
	var speed := heavy.length() / maxf(delta, 0.001)
	_strain = clampf(_strain + (speed - 3.4) * delta * 0.9, 0.0, 1.0)
	var wobble := sin(Time.get_ticks_msec() * 0.05) * _strain * 0.12
	_bag.rotation.z = lerpf(_bag.rotation.z, -heavy.x * 9.0 + wobble, 0.3)
	_bag.position.y = absf(sin(Time.get_ticks_msec() * 0.011)) * 0.05 * minf(speed, 2.0)
	_tied.scale = Vector3(1.0 + _strain * 0.22, 1.0 - _strain * 0.12, 1.0 + _strain * 0.22)
	if _strain >= 1.0 and not _burst:
		_split()
	elif _bag.position.distance_to(Vector3(0, 0, -2.35)) < 0.75:
		_out()


## The seam goes, and three things come straight back out.
func _split() -> void:
	_burst = true
	_hauling = false
	_open.visible = true
	_tied.visible = false
	Sounds.play(&"pop", 0.55)
	Sounds.play(&"boing", 0.8)
	Controls.buzz(1.0, 0.25)
	hall.pop(_bag, 0.5)
	for n in 3:
		var i: int = _in_bag.pop_back()
		_gone.erase(i)
		var to := _inside(_bag.position + Vector3((n - 1) * 0.75, 0, 0.75 + 0.2 * (n % 2)), 0.4)
		to.y = _rise(to)
		_home[i] = to
		_pieces[i].visible = true
		_pieces[i].scale = Vector3.ONE * 1.25
		_pieces[i].position = _bag.position
		hall.hop(_pieces[i], to, 0.45, 0.9)
	hall.say("Abuela", "Every time. EVERY time. Pick it up, and this time, gently.", &"plain", 6.0)


func _out() -> void:
	_leaving = true
	_goal = Vector3.INF
	var tween := _bag.create_tween()
	tween.tween_property(_bag, "position", Vector3(0, 0.75, -2.65), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_bag, "rotation:z", 0.8, 0.4)
	tween.tween_property(_bag, "position", Vector3(0, 0.1, -2.92), 0.2).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_bag, "scale", Vector3.ONE * 0.05, 0.2)
	Sounds.play(&"whoosh")
	await tween.finished
	Sounds.play(&"deep_pat", 0.8)
	Sounds.play(&"bonk", 0.7)
	_in_bag.clear()
	_hauling = false
	_leaving = false
	_open.visible = true
	_tied.visible = false
	_bag.scale = Vector3.ONE * 0.8
	_bag.rotation = Vector3.ZERO
	_bag.visible = held and finished + 1 < jobs
	hall.open_doors(0.0)
	_finish_one(Vector3(0, 0.2, -1.9))


func glow(amount: float) -> void:
	for i in _pieces.size():
		if not _gone.has(i):
			_pieces[i].scale = Vector3.ONE * (1.25 + amount * 0.5)


func advice() -> String:
	if _hauling:
		return "To the doors, mija. Slowly. That bag is mostly tape."
	return "%d things on the floor that nobody is going to eat." % (PIECES - _gone.size())


func next_stroke() -> Array:
	if _leaving:
		return []
	if _hauling:
		var way := Vector3(0, 0, -2.4) - _bag.position
		return [_bag.position, _bag.position + way.limit_length(0.95)]
	for i in _pieces.size():
		if not _gone.has(i):
			return [_bag.position, _home[i]]
	return []


func to_save() -> Dictionary:
	return {"finished": finished, "gone": _gone.keys().filter(func(i: int) -> bool: return i not in _in_bag)}


func from_save(saved: Dictionary) -> void:
	finished = clampi(int(saved.get("finished", 0)), 0, jobs)
	for one: Variant in saved.get("gone", []):
		var i := int(one)
		if i >= 0 and i < _pieces.size() and _gone.size() < finished * BAG:
			_gone[i] = true
			_pieces[i].visible = false
	for i in _pieces.size(): # The two always agree, whatever the file says.
		if _gone.size() < finished * BAG and not _gone.has(i):
			_gone[i] = true
			_pieces[i].visible = false


func complete() -> void:
	from_save({"finished": jobs, "gone": range(PIECES)})
	_bag.visible = false
