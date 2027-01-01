class_name Landing
extends Node
## A decoration in hand, and how it comes down. It trails behind the hand and leans with
## it, falls when let go, and lands with a flourish: a cake stacks itself up layer by
## layer, flowers nod and lose a few petals. Only what's inside the thing moves. Where it
## stands was settled the moment it was let go, so nobody has to wait for this.

const FALL := 0.13
const TIERS := ["tier0", "tier1", "tier2", "topper"]
const MARIGOLD := ["ffd257", "ff9a45", "ff7fa8", "ffe9b8"]
const ROSES := ["ef3874", "ff81a1", "ffc1d4", "93c568"]
const PETALS := {"marigold_pot": MARIGOLD, "vase": ROSES, "bouquet": ROSES, "flower_arch": MARIGOLD, "flower_column": ["ff9a45", "f87313", "ffd257", "d8452f"],
	"cactus": ["ff7fa8", "ffc1d4"], "marigold_garland": MARIGOLD, "flower_hoop": ROSES,
	"pinata": ["ef3874", "ffd257", "3fb7a5", "a377db"], "pinata_star": ["ef3874", "ffd257", "3fb7a5", "a377db"],
	"pinata_dino": ["ef3874", "ffd257", "3fb7a5", "a377db"], "pinata_heart": ["ef3874", "ffd257", "3fb7a5", "a377db"]}
## How each sort of thing behaves. soft: how far it squashes. lean and loose: how easily it
## tips, and for how long. rattle: china and glass shiver. rock: legs that touch down one
## side first. float: it would rather go up. hang: it swings from its top.
const PLAIN := {"soft": 1.0, "lean": 1.0, "loose": 11.0, "sound": &"pat", "pitch": 0.95}
const SORTS := [
	[["cushion_pile", "plush_dino", "armchair"], {"soft": 2.1, "loose": 7.0, "sound": &"squeeze", "pitch": 1.0}],
	[["teacups", "punch_cups", "candy_jar", "music_box", "photo_frame", "jar_lights", "heels_box", "tiara_cushion", "last_doll", "mirror"], {"soft": 0.35, "lean": 0.7, "rattle": 1.0, "sound": &"stitch", "pitch": 1.25}],
	[["party_chair", "chair", "stool", "side_table", "guest_table", "feast_table", "long_table", "round_table"], {"soft": 0.25, "rock": 1.0, "sound": &"bonk", "pitch": 1.3}],
	[["jukebox", "cabinet", "trunk", "stage", "door"], {"soft": 0.4, "lean": 0.5, "rock": 0.5, "sound": &"deep_pat", "pitch": 0.8}],
	[["balloons"], {"soft": -1.1, "lean": 2.4, "loose": 2.6, "float": 1.0, "sound": &"squeeze", "pitch": 1.5}],
	[["gift_big", "gift_pile"], {"soft": 1.5, "rock": 0.5, "sound": &"paper", "pitch": 1.1}],
	[["candle_stand", "lantern_stand", "lamp", "candles", "flower_arch", "flower_column"], {"soft": 0.5, "lean": 1.3, "loose": 5.0, "sound": &"pat", "pitch": 0.9}],
	[["cactus"], {"soft": 1.6, "lean": 1.4, "loose": 5.0, "sound": &"boing", "pitch": 1.3}],
	[["guitar", "broom"], {"soft": 0.3, "rock": 1.3, "sound": &"chime", "pitch": 0.6}],
	[["cupcakes", "pan_dulce"], {"soft": 1.4, "rattle": 0.5, "sound": &"yum", "pitch": 1.1}],
	[["pinata", "pinata_star", "pinata_dino", "pinata_heart", "paper_lanterns"], {"soft": 0.3, "lean": 2.2, "loose": 1.7, "hang": 1.0, "sound": &"paper", "pitch": 1.0}],
]
const ON_WALL := {"soft": 0.0, "lean": 0.0, "loose": 3.4, "nail": 1.0, "sound": &"paper", "pitch": 1.1}

var kind := ""
var ways := {}
var _thing: Node3D
var _insides := {} # Each part of it, and where that belongs.
var _tiers: Array[Node3D] = []
var _flowers: Node3D
var _tall := 0.5
var _wide := 0.5
var _held := true
var _time := 0.0
var _at := Vector3.INF # Where it is seen, catching up with where it is.
var _speed := Vector3.ZERO
var _lean := Vector2.ZERO
var _rate := Vector2.ZERO
var _apart := 0.0
var _squash := 0.0
var _squash_speed := 0.0
var _stacked := 0
var _shaken := 0.0


static func of(thing: Node3D) -> Landing:
	return thing.get_node_or_null(^"Landing") as Landing


## Lifts a thing off whatever it's on.
static func lift(thing: Node3D, what: String, size: Vector3, wall := false) -> void:
	var it := of(thing)
	if not it:
		it = Landing.new()
		it.name = "Landing"
		it.kind = what
		it.ways = PLAIN.merged(ON_WALL, true) if wall else PLAIN
		for sort: Array in SORTS:
			if what in sort[0] and not wall:
				it.ways = PLAIN.merged(sort[1], true)
		it._tall = size.y
		it._wide = size.x
		thing.add_child(it)
	it._held = true
	it._stacked = 0


static func drop(thing: Node3D) -> void:
	var it := of(thing)
	if it and it._held:
		it._held = false
		it._time = 0.0


func _ready() -> void:
	_thing = get_parent()
	for part in _thing.get_children():
		if part is Node3D:
			_insides[part] = part.transform
	for tier: String in TIERS:
		var found := _thing.find_child(tier, true, false) as Node3D
		if found:
			_tiers.append(found)
			_insides[found] = found.transform
	_flowers = _thing.find_child("flowers", true, false) as Node3D
	if _flowers:
		_insides[_flowers] = _flowers.transform
	_at = _thing.global_position


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	var calm: bool = Party.settings.calm
	var to := _thing.global_position
	var was := _speed
	if _held:
		for i in 4:
			_speed += ((to - _at) * 900.0 - _speed * 60.0) * delta / 4
			_at += _speed * delta / 4
		_apart = move_toward(_apart, 0.0 if calm else 1.0, delta * 6.0)
	elif _stacked == 0:
		_at = _at.lerp(to, clampf(_time / FALL, 0.0, 1.0) ** 2.0)
		if _time >= FALL:
			_touch_down()
	else:
		_at = to
	var push := Vector2(_speed.x - was.x, _speed.z - was.z) * Dangle.SWING * float(ways.lean) * (0.15 if calm else 1.0)
	var stiff := 46.0 if ways.has("hang") else 60.0 if ways.has("float") else 210.0
	var loose := float(ways.loose)
	if not _held:
		push = Vector2.ZERO
	for i in 4: # The top is late for everything.
		_rate += (-push * 1.1 + (-_lean * stiff - _rate * loose * 0.8) * delta) / 4 if _held else (-_lean * stiff * 1.4 - _rate * loose) * delta / 4
		_lean = (_lean + _rate * delta / 4).limit_length(0.5)
		_squash_speed += (-_squash * 520.0 - _squash_speed * 17.0) * delta / 4
		_squash += _squash_speed * delta / 4
	_shake(delta)
	_place()
	if _stacked > 0:
		_stack()
		if _time > FALL + 1.1 and (_lean.length() + _rate.length() * 0.1 + absf(_squash) < 0.01 or _time > 3.5):
			_settle()


func _place() -> void:
	var into := _thing.global_basis.orthonormalized().inverse()
	var away := into * (_at - _thing.global_position)
	var side := into * Vector3(_lean.x, 0, _lean.y)
	var tilt := Basis(Vector3.RIGHT, side.z) * Basis(Vector3.BACK, -side.x)
	var squash := clampf(_squash, -0.3, 0.3)
	var since := _time - FALL if _stacked > 0 else -1.0
	var still := 0.3 if Party.settings.calm else 1.0
	if ways.has("hang"): # By its top, so the bottom trails.
		tilt = tilt.inverse()
	if since >= 0.0 and ways.has("rattle"):
		var shiver := still * float(ways.rattle) * exp(-since * 6.5)
		tilt *= Basis(Vector3.BACK, 0.07 * shiver * sin(since * 62.0)) * Basis(Vector3.UP, 0.05 * shiver * sin(since * 47.0))
	if since >= 0.0 and ways.has("rock"): # One side, the other side, and still.
		var tip := still * float(ways.rock) * 0.13 * exp(-since * 6.0) * cos(since * 15.0)
		var edge := Vector3(signf(tip) * _wide * 0.4, 0, 0)
		var rocked := Transform3D(Basis(Vector3.BACK, -tip), Vector3.ZERO)
		tilt = rocked.basis * tilt
		away += edge - rocked * edge
	if ways.has("nail"): # Hangs from a nail, and settles straight.
		var swing := still * (0.16 * exp(-since * 3.4) * cos(since * 11.0) if since >= 0.0 else clampf(_speed.x * -0.06, -0.25, 0.25)) * minf(0.9 / _wide, 1.0)
		var top := Vector3(0, _tall / 2.0, 0)
		tilt = Basis(Vector3.BACK, swing)
		away += top - tilt * top
	if ways.has("float"): # Up it goes, as far as the string lets it.
		away.y += still * (0.10 * exp(-since * 2.2) * sin(since * 7.0) if since >= 0.0 else 0.04 * sin(_time * 3.0))
	var shape := Basis.from_scale(Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6))
	if not _tiers.is_empty():
		tilt = Basis(Vector3.RIGHT, side.z * 0.35) * Basis(Vector3.BACK, -side.x * 0.35)
	for part: Node3D in _insides:
		if is_instance_valid(part) and part.get_parent() == _thing:
			part.transform = Transform3D(tilt * shape, away) * (_insides[part] as Transform3D)
	for i in _tiers.size():
		_tiers[i].transform = _insides[_tiers[i]]
		if _tiers[i].get_parent() == _thing:
			_tiers[i].transform = Transform3D(tilt * shape, away) * _tiers[i].transform
		if _held or _stacked <= i: # Not stacked yet: each floats over the one below.
			var up := 0.055 * i * _apart
			if not _held:
				up += _hop(i)
			_tiers[i].position += Vector3(side.x * 0.16 * i, up, side.z * 0.16 * i)
			_tiers[i].basis = Basis(Vector3.RIGHT, side.z * 0.5) * Basis(Vector3.BACK, -side.x * 0.5) * _tiers[i].basis
	if _flowers:
		var nod := Basis(Vector3.RIGHT, side.z * 0.9) * Basis(Vector3.BACK, -side.x * 0.9) * Basis.from_scale(Vector3(1.0 + squash * 0.5, 1.0 - squash * 1.6, 1.0 + squash * 0.8))
		_flowers.transform = _insides[_flowers]
		if _flowers.get_parent() == _thing:
			_flowers.transform = Transform3D(tilt * shape, away) * _flowers.transform
		_flowers.basis = nod * _flowers.basis


## When layer i comes to rest.
func _due(i: int) -> float:
	return FALL + 0.15 * i + (0.05 if i == 3 else 0.0)


## The rest of the way up, for a layer on its way down.
func _hop(i: int) -> float:
	var left := clampf((_due(i) - _time) / 0.24, 0.0, 1.0)
	var fling := sin(clampf((_time - FALL) / maxf(_due(i) - FALL, 0.01), 0.0, 1.0) * PI) * 0.085 * i
	return fling - 0.055 * i * _apart * (1.0 - sqrt(left))


func _touch_down() -> void:
	_stacked = 1
	_speed = Vector3.ZERO
	_squash_speed += 3.4 * float(ways.soft) if _tiers.is_empty() else 1.4
	_rate += Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * (3.0 if _flowers else 0.9 * float(ways.lean))
	if PETALS.has(kind):
		_shed(12)
		Sounds.play(&"fold", 1.35)
	Sounds.play(ways.sound, ways.pitch)


func _stack() -> void:
	while _stacked < _tiers.size() and _time >= _due(_stacked):
		Sounds.play(&"pat", 1.0 + 0.14 * _stacked)
		Controls.buzz(0.18)
		_squash_speed += 1.5 - 0.3 * _stacked # All the layers under it feel that.
		_stacked += 1


## A plant swung hard drops one on the way.
func _shake(delta: float) -> void:
	_shaken -= delta
	if _held and PETALS.has(kind) and _shaken < 0.0 and _rate.length() > 2.2:
		_shaken = 0.16
		_shed(1)


func _shed(many: int) -> void:
	if Party.settings.calm:
		many = ceili(many / 3.0)
	var room := _thing.get_parent()
	while room is Node3D and room.get_parent() is Node3D and room.has_meta(&"key"):
		room = room.get_parent()
	var petals := Petals.new()
	var high := -_tall * 0.6 if ways.has("hang") else 0.0 if ways.has("nail") else _tall * 0.78
	petals.from = _at + Vector3(0, high, 0.1 if ways.has("nail") else 0.0)
	petals.wide = _wide * 0.4 if ways.has("nail") or kind == "flower_arch" else 0.12
	petals.rest = 0.0 if high <= 0.0 else _thing.global_position.y
	petals.many = many
	petals.colors = PETALS[kind]
	room.add_child(petals)


func _settle() -> void:
	for part: Node3D in _insides:
		if is_instance_valid(part) and (part.get_parent() == _thing or part in _tiers or part == _flowers):
			part.transform = _insides[part]
	queue_free()
	name = "Done" # So that it can be picked up again right away.


## Felt petals that flutter down, lie about for a moment and are gone.
class Petals extends MultiMeshInstance3D:
	var from := Vector3.ZERO
	var rest := 0.0
	var many := 12
	var wide := 0.12
	var colors: Array = []
	var _each: Array[Dictionary] = []
	var _age := 0.0

	func _ready() -> void:
		top_level = true
		global_transform = Transform3D.IDENTITY
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = Felt.leaf(0.044, 0.098, 0.011)
		multimesh.instance_count = many
		var cloth := Pantry.plain("ffffff").duplicate() as ShaderMaterial
		cloth.set_shader_parameter(&"painted", true)
		material_override = cloth
		for i in many:
			var way := TAU * (i + randf() * 0.7) / many
			var out := Vector3(cos(way), 0, sin(way))
			_each.append({"at": from + Vector3(out.x * wide, 0, out.z * 0.12), "go": out * randf_range(0.35, 1.0) + Vector3(0, randf_range(0.7, 1.7), 0),
				"turn": Vector3(randf(), randf(), randf()) * TAU, "late": randf() * TAU, "size": randf_range(0.8, 1.2), "down": false})
			multimesh.set_instance_color(i, Color(str(colors[i % colors.size()] if many > 1 else colors.pick_random())))
		_show()

	func _process(delta: float) -> void:
		_age += delta
		for one in _each:
			if one.down:
				continue
			var go: Vector3 = one.go
			go.y -= 4.2 * delta
			go *= exp(-1.9 * delta)
			go.y = maxf(go.y, -0.62) # They sail, they don't drop.
			one.go = go
			var sail: float = 0.28 * sin(_age * 6.5 + one.late) if go.y < 0.0 else 0.0
			one.at += (go + Vector3(cos(one.late), 0, sin(one.late)) * sail) * delta
			one.turn += Vector3(2.6, 3.4, 1.7) * delta * (0.6 + absf(sail) * 3.0)
			var ground := rest if Vector2(one.at.x - from.x, one.at.z - from.z).length() < 0.34 else 0.0
			if go.y < 0.0 and one.at.y < ground + 0.012:
				one.at.y = ground + 0.012
				one.turn = Vector3(-PI / 2 + 0.12, one.turn.y, 0)
				one.down = true
		_show()
		if _age > 4.2:
			queue_free()

	func _show() -> void:
		var gone := smoothstep(3.5, 4.2, _age)
		for i in many:
			var one := _each[i]
			multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(one.turn).scaled(Vector3.ONE * one.size * maxf(1.0 - gone, 0.001)), one.at))
