class_name FixUp
extends Activity
## One neglected hall and two jobs, in any order and at any time: sweep it
## clean, and decorate it however you like. Nothing is scored, nothing runs
## out, and nowhere is the wrong place. hall_party.gd brings the family.

enum Job { CLEAN, DECORATE, PARTY }

## What is already unpacked when the doors open, and what turns up under the
## dust after that, one or two for each thing cleaned.
const UNPACKED := ["marigold_pot", "balloons", "vase", "papel_picado", "rug_round", "cushion_pile"]
const BURIED := ["cake_tower", "fairy_lights", "plush_dino", "candles", "xv_medallion", "cactus", "teacups", "rug_long",
	"photo_frame", "marigold_garland", "guitar", "doily", "gift_big", "paper_fans", "cupcakes", "lantern_stand", "tiara_cushion",
	"side_table", "wall_quilt", "music_box", "petal_path", "pan_dulce", "candle_stand", "photo_string", "heels_box", "stool",
	"flower_hoop", "jar_lights", "gift_pile", "sun_mirror", "bouquet", "flower_arch", "candy_jar", "ribbon_swag", "punch_cups",
	"dino_banner", "last_doll"]
const BRUSH := 0.21
const CLOSE := 2.1 # How far the camera leans in for cleaning.
const EDGE := 0.24 # Sweeping this near the edge of the screen looks further.
const EYE := 24.0 # How far away the dust is seen from.
const TUNE := [1.0, 1.125, 1.25, 1.5, 1.667]

var doing := Job.CLEAN
var hall: Hall
## Everything standing in the hall: id, family, kind, look, at, turn (in
## eighths), and on, the id of what it stands on or -1 for the floor.
var things: Array[Dictionary] = []

var _nodes := {}
var _dusty := {} # Dust by id. Floor and walls have ids below zero.
var _jobs := 0
var _box: Array = [] # Kinds of decoration found so far.
var _fresh := {}
var _shelf := DecorBox.new()
var _eye: Transform3D
var _history: Array = []
var _snapping := true

var _tools := {}
var _tool: Node3D
var _sweeping := false
var _last := Vector2.INF # On the screen, and as the dust sees it.
var _from := Vector2.INF
var _rub := 1
var _rub_way := Vector2.ZERO
var _zoom := 1.0
var _lean_in := 1.0
var _checked := 0.0
var _swish := 0.0
var _swing := 0.0
var _puffs: CPUParticles3D
var _scraps := MultiMesh.new()
var _flying := {}
var _resting: PackedVector3Array = []

var _held := -1
var _new := false
var _moved := false
var _pressed := Vector2.ZERO
var _grab := Vector2.ZERO
var _landing := {}
var _chosen := -1
var _hoop: Node3D
var _next_id := 100

var _steering := false
var _cursor := Vector2.ZERO
var _speed := Vector2.ZERO
var _pushing := 0.0
var _told := {}


func _init() -> void:
	wide = true
	pitch = -34.0
	turned = -6.0
	sharp = 0.6
	_frame_hall()


func _frame_hall() -> void:
	pitch = -34.0
	middle = Vector3(0, 0.62, -0.1)
	reach = Vector2(8.75, 5.65)


func _ready() -> void:
	var turn := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(turned), 0))
	_eye = Transform3D(turn, middle + turn.z * EYE)
	var saved: Dictionary = Party.made.hall
	hall = Hall.create(int(saved.get("number", 0)))
	add_child(hall)
	_box = saved.get("box", UNPACKED).filter(func(kind: String) -> bool: return Decor.LIST.has(kind))
	_furnish(saved.get("things", []))
	_lay_dust(saved.get("clean", []), saved.get("swept", {}))
	_hoop = make_hoop(0.5)
	for kind: String in ["broom", "duster", "cloth"]:
		_tools[kind] = Node3D.new()
		add_child(_tools[kind])
		var tool := HallThings.make(StringName(kind))
		tool.scale = Vector3.ONE * 0.62
		_tools[kind].add_child(tool)
		_tools[kind].visible = false
	_build_puffs()
	stage().add_child(_shelf)
	tree_exiting.connect(_shelf.queue_free)
	_shelf.wanted.connect(_unpack)
	_shelf.pulled.connect(_pull)
	_shelf.dragged.connect(func(at: Vector2) -> void: _carry(at))
	_shelf.dropped.connect(_drop_pulled)
	_shelf.tool_used.connect(_use)
	_shelf.visible = false
	_shelf.fill(_box)
	_shelf.take_pictures()
	_cursor = stage().size / 2.0
	_open.call_deferred()


func _open() -> void:
	await wait(1.4)
	if doing == Job.CLEAN:
		_lean_in = CLOSE
	if doing != Job.CLEAN or cleaned() > 0:
		return
	say("Abuela", "Nobody has danced here in fifteen years. Hold and sweep, corazón. Scrub the furniture twice.", &"plain", 9.0)


func heading() -> String:
	return Hall.NAMES[hall.number]


func progress() -> String:
	return "%s, %d of %d clean, %d decorations up" % [Hall.NAMES[hall.number], cleaned(), _jobs, decorations().size()]


func job() -> String:
	return ["cleaning", "decorating", "party"][doing]


func cleaned() -> int:
	return _dusty.values().filter(func(dust: Dust) -> bool: return dust.done).size()


func decorations() -> Array:
	return things.filter(func(thing: Dictionary) -> bool: return thing.family == "decor")


# --- The hall as it was left ------------------------------------------------

func _furnish(saved: Array) -> void:
	if saved.is_empty():
		for piece: Array in hall.furniture():
			things.append({"id": things.size(), "family": "hall", "kind": piece[0], "look": 0, "at": piece[1], "turn": piece[2], "on": -1})
	for one: Array in saved:
		if one.size() == 9 and (Decor.LIST if one[1] == "decor" else HallThings.LIST).has(one[2]):
			things.append({"id": int(one[0]), "family": one[1], "kind": one[2], "look": int(one[3]),
				"at": Vector3(one[4], one[5], one[6]), "turn": int(one[7]), "on": int(one[8])})
			_next_id = maxi(_next_id, int(one[0]) + 1)
	for thing in things: # Damaged saves: nothing may stand on something missing.
		if thing.on >= 0 and not _find(thing.on):
			thing.on = -1
	_sync()


func _save() -> void:
	var list := things.map(func(t: Dictionary) -> Array:
		return [t.id, t.family, t.kind, t.look, snappedf(t.at.x, 0.001), snappedf(t.at.y, 0.001), snappedf(t.at.z, 0.001), t.turn, t.on])
	var clean := _dusty.keys().filter(func(id: int) -> bool: return _dusty[id].done)
	var swept := {}
	for id: int in _dusty:
		if not _dusty[id].done and _dusty[id].touched:
			swept[str(id)] = _dusty[id].to_text()
	Party.made.hall = {"number": hall.number, "box": _box, "things": list, "clean": clean, "swept": swept}
	Party.save()


func _find(id: int) -> Variant:
	for thing in things:
		if thing.id == id:
			return thing
	return null


## Makes the hall match the list: adds, moves and removes whatever differs.
func _sync() -> void:
	var wanted := {}
	for thing in things:
		wanted[thing.id] = "%s %s %d" % [thing.family, thing.kind, thing.look]
	for id: int in _nodes.keys():
		if wanted.get(id, "") != _nodes[id].get_meta(&"key"):
			for other: int in _nodes: # Whatever stood on it steps off first.
				if _nodes[other].get_parent() == _nodes[id]:
					_nodes[other].reparent(self)
			_nodes[id].free()
			_nodes.erase(id)
	for thing in things:
		if not _nodes.has(thing.id):
			var node := Things.make(thing.family, thing.kind, thing.look)
			node.set_meta(&"key", wanted[thing.id])
			add_child(node)
			_nodes[thing.id] = node
	for thing in things:
		var node: Node3D = _nodes[thing.id]
		var under: Node3D = _nodes[thing.on] if thing.on >= 0 else self
		if node.get_parent() != under:
			node.reparent(under)
	for thing in things:
		var node: Node3D = _nodes[thing.id]
		var turn: int = thing.turn - (_find(thing.on).turn if thing.on >= 0 else 0)
		node.transform = Transform3D(Basis(Vector3.UP, turn * PI / 4), thing.at)


# --- Dust -------------------------------------------------------------------

func _lay_dust(clean: Array, swept: Dictionary) -> void:
	var over := {}
	for i in hall.surfaces.size():
		over[-1 - i] = hall.surfaces[i]
	for thing in things:
		if thing.id < Hall.FURNITURE.size():
			over[thing.id] = _nodes[thing.id]
	var done := clean.map(func(id: Variant) -> int: return int(id))
	for id: int in over:
		var dust := Dust.new(over[id], _eye, EYE, Color("9a8c80") if id >= 0 else Color("5b5563") if id >= -6 else Color("7f7a78"), id >= 0 or id < -6)
		_dusty[id] = dust
		if id in done:
			dust.clear()
		else:
			dust.finished.connect(_finish.bind(id))
			if swept.has(str(id)):
				dust.from_text(str(swept[str(id)]))
				dust.touched = true
	for id: int in done: # Furniture that has since been given away stays done.
		if not _dusty.has(id):
			_jobs += 1
	_jobs += _dusty.size()
	_scatter()


func _lift_brush() -> void:
	if _sweeping:
		for dust: Dust in _dusty.values():
			dust.settle()
		_save()
	_sweeping = false
	_last = Vector2.INF
	_from = Vector2.INF
	_rub += 1
	_rub_way = Vector2.ZERO


## A screen point as the dust sees it.
func _seen(at: Vector2) -> Vector2:
	var sight := stage().ray(at)
	var ahead: Vector3 = sight[1]
	var out := -_eye.basis.z
	var point: Vector3 = sight[0] + ahead * ((_eye.origin + out * EYE - sight[0]).dot(out) / ahead.dot(out))
	var near := _eye.affine_inverse() * point
	return Vector2(near.x, near.y) / -near.z * EYE


func _stroke(at: Vector2) -> void:
	var to := _seen(at)
	var from := _from if _from != Vector2.INF else to
	var way := at - _last if _last != Vector2.INF else Vector2.ZERO
	_last = at
	_from = to
	# Turning back starts a new pass, so scrubbing polishes.
	if way.length() > 1.5:
		if way.normalized().dot(_rub_way) < 0.2:
			_rub += 1
			_rub_way = way.normalized()
		else:
			_rub_way = _rub_way.lerp(way.normalized(), 0.3).normalized()
	var wide := BRUSH * (1.25 if Cloth.compact else 1.0)
	var rubbed := 0
	for dust: Dust in _dusty.values():
		rubbed += dust.sweep(from, to, wide, _rub)
	if _checked <= 0.0:
		_checked = 0.06
		for dust: Dust in _dusty.values():
			dust.settle()
	_hold_tool(at)
	_swing = clampf(_swing + way.x * 0.004, -0.6, 0.6)
	_kick(stage().to_table(at - way), stage().to_table(at), way)
	if rubbed > 0:
		_puffs.position = _tool.position
		_puffs.emitting = true
		if _swish <= 0.0:
			_swish = 0.17
			Sounds.play(&"polish" if _tool == _tools.cloth else &"sweep", 1.0 if way.x >= 0.0 else 0.86)
			Controls.buzz(0.12, 0.05)


## The nearest thing under a point that can be cleaned: its id, or null.
func _dust_under(at: Vector2) -> Variant:
	var spot := _seen(at)
	var best: Variant = null
	for id: int in _dusty:
		var dust: Dust = _dusty[id]
		if _nodes.has(id) or id < 0:
			if dust.covers(spot) and (best == null or dust.depth < _dusty[best].depth):
				best = id
	return best


## The right tool finds its own way into the player's hand.
func _hold_tool(at: Vector2) -> void:
	var under: Variant = _dust_under(at)
	var kind := "duster"
	var sight := stage().ray(at)
	var spot := stage().to_table(at)
	if under == null or (under < 0 and under >= -6):
		kind = "broom"
		spot = spot.clamp(Vector3(-Hall.HALF.x, 0, -Hall.HALF.y), Vector3(Hall.HALF.x, 0, Hall.HALF.y + 0.6))
	else:
		if under >= 0 and _find(under).kind in ["window", "mirror", "jukebox"]:
			kind = "cloth"
		var out := -_eye.basis.z
		var far: float = _dusty[under].depth - 0.55
		spot = sight[0] + sight[1] * ((_eye.origin + out * far - sight[0]).dot(out) / sight[1].dot(out))
	var tool: Node3D = _tools[kind]
	if tool != _tool:
		if _tool:
			_tool.visible = false
		_tool = tool
		pop(tool, 0.15)
	_tool.visible = true
	_tool.position = spot + Vector3(0, 0.0 if _sweeping or _steering else 0.14, 0)


func _finish(id: int) -> void:
	var dust: Dust = _dusty[id]
	dust.shine(self)
	Sounds.play(&"chime", TUNE[cleaned() % TUNE.size()])
	Controls.buzz(0.7, 0.18)
	var middle := Vector3.ZERO
	if id >= 0:
		var node: Node3D = _nodes[id]
		pop(node, 0.22)
		middle = node.global_position + Vector3(0, 0.6, 0)
		if _find(id).kind == "trunk":
			_open_lid(node)
	else:
		var part := hall.surfaces[-1 - id]
		middle = part.global_position + Vector3(0, 0.3 if id >= -6 else 1.3, 0.2)
		if id >= -6:
			_clear_scraps(part.position)
	var found := 2 if _box.size() + 2 * (_jobs - cleaned()) < Decor.LIST.size() + _jobs else 1
	if _jobs - cleaned() == 0:
		found = BURIED.size()
	var turned_up := []
	for kind: String in BURIED:
		if kind not in _box and turned_up.size() < found:
			turned_up.append(kind)
	for kind: String in turned_up:
		_box.push_front(kind)
		_fresh[kind] = true
	get_tree().create_timer(0.42).timeout.connect(_turn_up.bind(turned_up.slice(0, 2), middle))
	_shelf.fill(_box, _fresh)
	game.retitle("%s   %d of %d clean" % [heading(), cleaned(), _jobs])
	_save()
	if cleaned() == 1:
		say("Abuela", "Ay, look what was under there! Everything you find is yours to decorate with.", &"done", 7.0)
	elif cleaned() == _jobs:
		_lean_in = 1.0
		Sounds.play(&"fanfare")
		say("Abuela", "You can see the floor! There IS a floor! Now make it look like a party.", &"done", 9.0)


## What was under the dust hops out, shows itself off and goes in the box.
func _turn_up(kinds: Array, from: Vector3) -> void:
	if doing != Job.CLEAN:
		return
	for i in kinds.size():
		var kind: String = kinds[i]
		var piece := Things.make("decor", kind, 0)
		add_child(piece)
		var to := from + Vector3((i * 2 - kinds.size() + 1) * 0.5, 0.35, 0.5)
		piece.position = from
		piece.scale = Vector3.ONE * 0.05
		var tag := stage().tag(Decor.LIST[kind].name, to + Vector3(0, 0.72, 0), &"marigold")
		var tween := piece.create_tween()
		tween.tween_property(piece, "scale", Vector3.ONE * 0.7, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.12)
		tween.parallel().tween_property(piece, "position", to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.12)
		tween.parallel().tween_property(piece, "rotation:y", 0.6, 1.0).from(-0.6)
		tween.tween_property(piece, "scale", Vector3.ONE * 0.05, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tween.tween_callback(func() -> void:
			if is_instance_valid(tag):
				stage().untag(tag)
			piece.queue_free())


func _open_lid(trunk: Node3D) -> void:
	var lid := trunk.find_child("lid", true, false) as Node3D
	if lid:
		lid.create_tween().tween_property(lid, "rotation:x", -1.3, 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# --- Paper from the last party ----------------------------------------------

func _scatter() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 15 + hall.number
	var paper := BoxMesh.new()
	paper.size = Vector3(0.12, 0.012, 0.075)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	paper.material = mat
	_scraps.transform_format = MultiMesh.TRANSFORM_3D
	_scraps.use_colors = true
	_scraps.mesh = paper
	for i in 130:
		var at := Vector3(random.randf_range(-3.9, 3.9), 0.02, random.randf_range(-2.8, 2.9))
		if not _dusty[_floor_of(at)].done:
			_resting.append(at)
	_scraps.instance_count = _resting.size()
	var colors := [CORAL_PAPER, PlaySet.GOLD, PlaySet.TEAL, PlaySet.LILAC, PlaySet.CREAM]
	for i in _resting.size():
		_scraps.set_instance_transform(i, Transform3D(Basis(Vector3.UP, random.randf() * TAU), _resting[i]))
		_scraps.set_instance_color(i, colors[i % colors.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = _scraps
	add_child(node)


const CORAL_PAPER := Color("e2557c")


func _floor_of(at: Vector3) -> int:
	var column := clampi(int((at.x + Hall.HALF.x) / (Hall.HALF.x * 2.0 / 3.0)), 0, 2)
	return -1 - (column + (3 if at.z > 0.0 else 0))


## Paper by the broom jumps out of the way and is gone.
func _kick(from: Vector3, to: Vector3, way: Vector2) -> void:
	for i in _resting.size():
		if not _flying.has(i) and _resting[i].distance_to(Geometry3D.get_closest_point_to_segment(_resting[i], from, to)) < BRUSH * 1.25:
			var out := Vector3(way.x, 0, way.y).limit_length(40.0) * 0.045
			_flying[i] = [out + Vector3(randf_range(-0.6, 0.6), randf_range(1.6, 2.8), randf_range(-0.6, 0.6)), 0.6, _resting[i]]


func _clear_scraps(around: Vector3) -> void:
	for i in _resting.size():
		if not _flying.has(i) and _floor_of(_resting[i]) == _floor_of(around):
			_flying[i] = [Vector3(randf_range(-0.7, 0.7), randf_range(1.8, 3.2), randf_range(-0.7, 0.7)), 0.9, _resting[i]]


func _fly(delta: float) -> void:
	for i: int in _flying:
		var one: Array = _flying[i]
		if one[1] <= 0.0:
			continue
		one[1] -= delta
		one[0].y -= 5.0 * delta
		one[2] += one[0] * delta
		var turn := Basis.from_euler(Vector3(one[1] * 9.0 + i, one[1] * 7.0, i))
		_scraps.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * clampf(one[1] * 2.5, 0.0, 1.0)), one[2]))


func _build_puffs() -> void:
	_puffs = CPUParticles3D.new()
	_puffs.emitting = false
	_puffs.amount = 26
	_puffs.lifetime = 0.7
	_puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_puffs.emission_sphere_radius = 0.26
	_puffs.direction = Vector3.UP
	_puffs.spread = 70.0
	_puffs.initial_velocity_min = 0.4
	_puffs.initial_velocity_max = 1.1
	_puffs.gravity = Vector3(0, 0.4, 0)
	_puffs.damping_min = 1.0
	_puffs.damping_max = 2.0
	_puffs.scale_amount_min = 0.5
	_puffs.scale_amount_max = 1.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.6))
	shrink.add_point(Vector2(0.3, 1.0))
	shrink.add_point(Vector2(1, 0.0))
	_puffs.scale_amount_curve = shrink
	_puffs.mesh = Felt.ball(0.07)
	_puffs.material_override = Felt.material(Color("a59c93"), false)
	_puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_puffs)


# --- Every frame ------------------------------------------------------------

func _process(delta: float) -> void:
	_swish -= delta
	_checked -= delta
	_look_around(delta)
	_fly(delta)
	_swing = lerpf(_swing, 0.0, 1.0 - exp(-7.0 * delta))
	if _tool:
		_tool.rotation.z = -_swing
		var head := _tool.find_child("head", true, false) as Node3D
		if head:
			head.rotation.z = _swing * 1.3
	if not _sweeping or absf(_swing) < 0.02:
		_puffs.emitting = false
	if _shelf.visible:
		_shelf.fit(game.floor_area())
	if _steering and doing != Job.PARTY:
		_steer(delta)


## Leans in for cleaning, and follows the brush when it nears an edge.
func _look_around(delta: float) -> void:
	var view := stage()
	var goal := _lean_in if doing == Job.CLEAN else 1.0
	if not is_equal_approx(_zoom, goal):
		_zoom = goal if Party.settings.calm or absf(_zoom - goal) < 0.004 else lerpf(_zoom, goal, 1.0 - exp(-4.5 * delta))
		view.zoom = _zoom
		view.pan = view.pan
	if _zoom < 1.05 or not _sweeping or _last == Vector2.INF:
		return
	var at := _last / view.size - Vector2(0.5, 0.5)
	var push := Vector2.ZERO
	for axis in 2:
		push[axis] = signf(at[axis]) * smoothstep(0.5 - EDGE, 0.5, absf(at[axis]))
	if push == Vector2.ZERO:
		return
	var was := view.pan
	view.pan += Vector2(push.x, -push.y) * delta * 0.55
	if view.pan != was: # The brush stays put on the glass, so the hall slides under it.
		var hand := _last
		_stroke(hand)


## Sticks, arrows and the D-pad move the hand smoothly, instead of in steps.
func _steer(delta: float) -> void:
	var way := Controls.leaning()
	_speed = _speed.lerp(way * stage().size.y * 0.95, 1.0 - exp(-10.0 * delta))
	if _speed.length() < 4.0:
		_speed = Vector2.ZERO
	var to := _cursor + _speed * delta
	_cursor = to.clamp(Vector2(20, 70), stage().size - Vector2(20, 30.0 + shelf))
	_pushing = _pushing + delta if way.y > 0.5 and to.y > _cursor.y else 0.0
	if doing == Job.CLEAN:
		if _speed != Vector2.ZERO:
			_sweeping = true
			_stroke(_cursor)
		else:
			_lift_brush()
			_hold_tool(_cursor)
	elif _held >= 0:
		_carry(_cursor + _grab)
	else:
		_ring_at_cursor()


func _ring_at_cursor() -> void:
	var under := _thing_under(_cursor)
	if under >= 0:
		_ring(under)
	else:
		_hoop.visible = true
		_hoop.scale = Vector3.ONE * 0.5
		_hoop.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.5), stage().to_table(_cursor) + Vector3(0, 0.03, 0))


# --- The buttons ------------------------------------------------------------

func main_button() -> Array:
	return ["Invite the family", "guests", true]


func main() -> void:
	pass # hall_party.gd


func side_button() -> Array:
	return ["Decorate", "decorations", true] if doing == Job.CLEAN else ["Clean", "broom", true]


func side() -> void:
	switch_to(Job.DECORATE if doing == Job.CLEAN else Job.CLEAN)


func switch_to(job_now: Job) -> void:
	_let_go()
	_choose(-1)
	doing = job_now
	_lift_brush()
	_lean_in = CLOSE if cleaned() < _jobs else 1.0
	if _tool:
		_tool.visible = false
	_hoop.visible = false
	_shelf.visible = doing == Job.DECORATE
	shelf = DecorBox.tall() + 6.0 if doing == Job.DECORATE else 0.0
	clutter = 62.0 if doing == Job.DECORATE else 0.0
	game.make_room()
	changed.emit()
	if doing == Job.DECORATE:
		_shelf.show_tools(false, _snapping)
		if not _told.has("decorate"):
			_told["decorate"] = true
			say("Abuela", "Drag anything anywhere. There is no wrong place. I will only sigh a little.", &"plain", 7.0)
	if Controls.steers():
		stage().grab_focus()


func can_undo() -> bool:
	return doing == Job.DECORATE and not _history.is_empty()


func undo() -> void:
	_let_go()
	things.assign(_history.pop_back())
	_choose(-1)
	_sync()
	_save()
	Sounds.play(&"pat", 0.9)
	changed.emit()


func _remember() -> void:
	_history.append(things.map(func(thing: Dictionary) -> Dictionary: return thing.duplicate()))
	things = things.duplicate()
	if _history.size() > 80:
		_history.pop_front()


func hint() -> String:
	if doing == Job.CLEAN:
		var left := _dusty.values().filter(func(dust: Dust) -> bool: return not dust.done)
		if left.is_empty():
			return "Not one speck. I checked twice."
		for dust: Dust in left:
			var tween := create_tween()
			tween.tween_method(dust.glow, 0.0, 1.0, 0.3)
			tween.tween_method(dust.glow, 1.0, 0.0, 0.8).set_delay(3.0)
		_lean_in = 1.0 # Step back to see all of it.
		get_tree().create_timer(3.2).timeout.connect(func() -> void:
			if doing == Job.CLEAN and cleaned() < _jobs:
				_lean_in = CLOSE)
		return "Everything glowing still needs a sweep. My glasses miss nothing."
	return ["I like flowers. I'm not telling you what to do. I'm telling you I like flowers.",
		"Put something on the stage. Something with drama. It is for Estela.",
		"Things can stand on tables. And on the stage. And on other things, if you're brave.",
		"Try another color. The Colors button. Live a little."][randi() % 4]


func prompts() -> Array:
	if doing == Job.CLEAN:
		return [[[&"left", &"right"], "Sweep"]]
	if _held >= 0:
		return [[&"confirm", "Put down"], [[&"prev", &"next"], "Turn"], [&"back", "Never mind"]]
	return [[&"confirm", "Pick up"], [[&"prev", &"next"], "Turn"], [&"down", "Open the box"]]


# --- Pointing ---------------------------------------------------------------

func press(at: Vector2) -> void:
	if doing == Job.CLEAN:
		_lift_brush()
		_sweeping = true
		_stroke(at)
	elif doing == Job.DECORATE:
		_pressed = at
		_moved = false
		_pick_up(_thing_under(at), at)


func drag(at: Vector2) -> void:
	if _steering:
		return
	if doing == Job.CLEAN:
		if _sweeping:
			_stroke(at)
		elif Controls.family == Controls.Family.MOUSE:
			_hold_tool(at)
	elif _held >= 0:
		_moved = _moved or at.distance_to(_pressed) > 7.0
		if _moved:
			_carry(at + _grab)


func release(at: Vector2) -> void:
	if _steering:
		return
	if doing == Job.CLEAN:
		_lift_brush()
	elif doing == Job.DECORATE:
		if _held < 0:
			_choose(-1)
		elif not _moved:
			var id := _held
			_let_go()
			_choose(id)
			Sounds.play(&"pop")
		elif at.y > stage().size.y - shelf and _shelf.visible:
			_put_away(_held)
		else:
			_put_down()


## The thing in front at a screen point, or -1. Windows and doors stay put.
func _thing_under(at: Vector2) -> int:
	var sight := stage().ray(at)
	var best := -1
	var least := INF
	for thing in things:
		if thing.kind in Hall.FIXED or thing.id == _held:
			continue
		var node: Node3D = _nodes[thing.id]
		var inside := node.global_transform.affine_inverse()
		var from: Vector3 = inside * sight[0]
		var ahead: Vector3 = inside.basis * sight[1]
		var hit: Variant = _bounds(thing).grow(0.03).intersects_ray(from, ahead)
		if hit != null and from.distance_to(hit) < least:
			least = from.distance_to(hit)
			best = thing.id
	return best


func _bounds(thing: Dictionary) -> AABB:
	var room: Vector3 = Things.facts(thing.family, thing.kind).size
	if Things.on_wall(thing.family, thing.kind):
		return AABB(Vector3(-room.x / 2, -room.y / 2, 0), room)
	if thing.kind == "pinata":
		return AABB(Vector3(-room.x / 2, -room.y, -room.z / 2), room)
	return AABB(Vector3(-room.x / 2, 0, -room.z / 2), room)


func _pick_up(id: int, at: Vector2) -> void:
	if id < 0:
		return
	if _dusty.has(id) and not _dusty[id].done:
		pop(_nodes[id], 0.08)
		Sounds.play(&"no")
		say("Abuela", "That one is still dusty. Give it a sweep first, then move it anywhere you like.", &"plain", 5.0)
		return
	_held = id
	_new = false
	_grab = stage().to_screen(_nodes[id].global_position) - at
	_landing = {}


## Moves the held thing to wherever a point rests: a table, the stage, a stool,
## the floor, or the wall for things that hang.
func _carry(at: Vector2) -> void:
	if _held < 0:
		return
	var thing: Dictionary = _find(_held)
	var node: Node3D = _nodes[_held]
	if node.get_parent() != self:
		node.reparent(self)
	var sight := stage().ray(at)
	var from: Vector3 = sight[0]
	var ahead: Vector3 = sight[1]
	var half: Vector3 = Things.facts(thing.family, thing.kind).size / 2.0
	if Things.on_wall(thing.family, thing.kind):
		var spot := from + ahead * ((Hall.WALL + 0.02 - from.z) / ahead.z)
		spot = _snap(spot, 0.125)
		spot.x = clampf(spot.x, -Hall.HALF.x + half.x, Hall.HALF.x - half.x)
		spot.y = clampf(spot.y, half.y, Hall.TALL - half.y + 0.1)
		spot.z = Hall.WALL + 0.02
		_landing = {"on": -1, "at": spot}
		node.position = spot + Vector3(0, 0, 0.1)
		return
	if thing.kind == "pinata":
		var hung := from + ahead * ((2.55 - from.y) / ahead.y)
		hung = _snap(hung, 0.25).clamp(Vector3(-3.5, 2.55, -2.4), Vector3(3.5, 2.55, 2.4))
		_landing = {"on": -1, "at": hung}
		node.position = hung
		return
	var on := -1
	var floor_point := from - ahead * (from.y / ahead.y)
	var spot := _snap(floor_point, 0.25).clamp(Vector3(-Hall.HALF.x + 0.2, 0, -Hall.HALF.y + minf(half.z, 0.5) + 0.05), Vector3(Hall.HALF.x - 0.2, 0, Hall.HALF.y - 0.1))
	var nearest_hit := INF
	var beneath := _standing_on(_held)
	for other in things:
		if other.id in beneath:
			continue
		var base: Node3D = _nodes[other.id]
		var tops := Things.tops(other.family, other.kind)
		if tops.is_empty():
			continue
		# Pointing at any part of a table means on the table, not under it.
		var into := base.global_transform.affine_inverse()
		var start: Vector3 = into * from
		var touched: Variant = _bounds(other).intersects_ray(start, into.basis * ahead)
		if touched == null or start.distance_to(touched) >= nearest_hit:
			continue
		for top: Array in tops:
			var height: float = base.global_position.y + top[1]
			var hit := from - ahead * ((from.y - height) / ahead.y)
			var inside := base.global_transform.affine_inverse() * hit
			nearest_hit = start.distance_to(touched)
			on = other.id
			inside = _snap(inside, 0.125)
			inside.y = top[1]
			var edge := (top[0] as Rect2)
			inside.x = clampf(inside.x, edge.position.x, edge.end.x)
			inside.z = clampf(inside.z, edge.position.y, edge.end.y)
			spot = base.global_transform * inside
	# Flat things lie in layers, so two rugs never flicker.
	if on < 0 and half.y < 0.03:
		spot.y = 0.004 + 0.003 * (_held % 5)
	_landing = {"on": on, "at": (_nodes[on].global_transform.affine_inverse() * spot) if on >= 0 else spot}
	node.position = spot + Vector3(0, 0.12, 0)
	_ring(_held)


func _snap(point: Vector3, step: float) -> Vector3:
	return point.snappedf(step) if _snapping else point


## A thing and everything standing on it, however high the pile.
func _standing_on(id: int) -> Array[int]:
	var pile: Array[int] = [id]
	var at := 0
	while at < pile.size():
		for thing in things:
			if thing.on == pile[at]:
				pile.append(thing.id)
		at += 1
	return pile


func _put_down() -> void:
	var id := _held
	if _landing.is_empty():
		_let_go()
		return
	if not _new:
		_remember()
	var thing: Dictionary = _find(id).duplicate()
	thing.on = _landing.on
	thing.at = _landing.at
	things[things.find(_find(id))] = thing
	_held = -1
	_new = false
	_sync()
	pop(_nodes[id], 0.16)
	Sounds.play(&"pat" if thing.on < 0 else &"stitch", 0.95)
	Controls.buzz(0.3)
	_choose(id)
	_save()
	changed.emit()


## Never mind: back where it was, or back in the box if it came from there.
func _let_go() -> void:
	if _held < 0:
		return
	_held = -1
	if _new:
		_new = false
		things.assign(_history.pop_back())
	_sync()
	_hoop.visible = false


func _put_away(id: int) -> void:
	if not _new:
		_remember()
	_new = false
	_held = -1
	var gone := _standing_on(id)
	things = things.filter(func(thing: Dictionary) -> bool: return thing.id not in gone)
	_choose(-1)
	_sync()
	_save()
	Sounds.play(&"fold", 1.2)
	changed.emit()


# --- The box ----------------------------------------------------------------

## A new thing, in the air until it is put somewhere.
func _bring(family: String, kind: String, look := 0) -> int:
	_let_go()
	_remember()
	var id := _next_id
	_next_id += 1
	things.append({"id": id, "family": family, "kind": kind, "look": look, "at": Vector3(0, 0, 1.5), "turn": 0, "on": -1})
	_sync()
	_held = id
	_new = true
	_grab = Vector2.ZERO
	_landing = {}
	_fresh.erase(kind)
	Sounds.play(&"pop")
	return id


## Tapped in the box: it lands in a free spot, ready to be dragged.
func _unpack(kind: String) -> void:
	var id := _bring("decor", kind)
	if Controls.steers():
		stage().grab_focus()
		_cursor = stage().size * Vector2(0.5, 0.55)
		_carry(_cursor)
		return
	_carry(stage().to_screen(Vector3(0, 1.75, Hall.WALL) if Things.on_wall("decor", kind) else free_spot(Vector3(0, 0, 1.2), 0.45)))
	_put_down()
	_choose(id)


func _pull(kind: String, at: Vector2) -> void:
	_bring("decor", kind)
	_carry(at)


func _drop_pulled(at: Vector2) -> void:
	if _held < 0:
		return
	if at.y > stage().size.y - shelf:
		_let_go()
	else:
		_put_down()


func _use(tool: StringName) -> void:
	match tool:
		&"snap":
			_snapping = not _snapping
			_shelf.show_tools(_chosen >= 0, _snapping)
		&"turn": turn(1)
		&"away":
			if _chosen >= 0:
				_put_away(_chosen)
		&"color":
			if _chosen >= 0 and _find(_chosen).family == "decor":
				_remember()
				var thing: Dictionary = _find(_chosen).duplicate()
				thing.look = (thing.look + 1) % 4
				things[things.find(_find(_chosen))] = thing
				_sync()
				pop(_nodes[_chosen], 0.12)
				Sounds.play(&"paper")
				_save()
				changed.emit()
			elif _chosen >= 0:
				say("Abuela", "That came with the hall. The color is called history.", &"plain", 4.0)
		&"copy":
			if _chosen >= 0:
				var thing: Dictionary = _find(_chosen)
				var beside: Vector3 = _nodes[_chosen].global_position + Vector3(0.6, 0, 0.2)
				var id := _bring(thing.family, thing.kind, thing.look)
				_find(id).turn = thing.turn
				_sync()
				_carry(stage().to_screen(beside))
				if Controls.steers():
					stage().grab_focus()
					_cursor = stage().to_screen(beside)
				else:
					_put_down()


func turn(way: int) -> void:
	if doing != Job.DECORATE:
		return
	var id := _held if _held >= 0 else _chosen
	if id < 0 and _steering:
		id = _thing_under(_cursor)
	if id < 0 or Things.on_wall(_find(id).family, _find(id).kind) or (_dusty.has(id) and not _dusty[id].done):
		Sounds.play(&"no")
		return
	if _held < 0:
		_remember()
	for other in _standing_on(id):
		var thing: Dictionary = _find(other).duplicate()
		thing.turn = posmod(thing.turn + way, 8)
		things[things.find(_find(other))] = thing
	if _held >= 0:
		_nodes[id].rotation.y = _find(id).turn * PI / 4
	else:
		_sync()
		_save()
	Sounds.play(&"move")
	changed.emit()


func _choose(id: int) -> void:
	_chosen = id
	_shelf.show_tools(id >= 0, _snapping)
	if id >= 0:
		_ring(id)
	elif _hoop:
		_hoop.visible = false


## A stitched hoop around the foot of a thing, or behind it on the wall.
func _ring(id: int) -> void:
	var thing: Dictionary = _find(id)
	var room: Vector3 = Things.facts(thing.family, thing.kind).size
	var hangs := Things.on_wall(thing.family, thing.kind)
	var wide := room.x + 0.22
	var deep := (room.y if hangs else room.z) + 0.22
	var turned_by := Basis(Vector3.RIGHT, PI / 2) if hangs else Basis(Vector3.UP, _nodes[id].global_rotation.y)
	_hoop.visible = true
	_hoop.transform = Transform3D(turned_by * Basis.from_scale(Vector3(wide, 1, deep)), _nodes[id].global_position + Vector3(0, 0.0, 0.03))


# --- Steering ---------------------------------------------------------------

func watch(steering: bool) -> void:
	_steering = steering
	_lift_brush()
	if not steering and doing == Job.DECORATE and _chosen < 0:
		_hoop.visible = false


func move(way: Vector2i) -> bool:
	return not (doing == Job.DECORATE and _held < 0 and way == Vector2i.DOWN and _pushing > 0.2)


func next_to(from: Control, way: Vector2i) -> Control:
	if not _shelf.visible:
		return null
	if from == stage():
		return _shelf.first() if way.y > 0 else null
	if _shelf.is_ancestor_of(from) and way.y < 0:
		if from.get_parent() == _shelf._tools or _chosen < 0:
			return stage()
	return null


func confirm() -> void:
	if doing != Job.DECORATE:
		return
	if _held >= 0:
		_put_down()
		return
	_pick_up(_thing_under(_cursor), _cursor)
	if _held >= 0:
		Sounds.play(&"pop")
		_carry(_cursor + _grab)
	changed.emit()


func back() -> bool:
	if _held >= 0:
		_let_go()
		Sounds.play(&"pat", 0.8)
		changed.emit()
		return true
	return false


# --- Room to stand ----------------------------------------------------------

## The nearest bit of open floor to a point, with nothing taller than a rug on it.
func free_spot(near: Vector3, room := 0.45, taken: Array = []) -> Vector3:
	var best := near
	var least := INF
	for i in 14:
		for j in 11:
			var spot := Vector3(-3.5 + i * 7.0 / 13.0, 0, -2.3 + j * 0.5)
			var gap := room * 2.0
			for other: Vector3 in taken:
				gap = minf(gap, spot.distance_to(other) - room)
			for thing in things:
				gap = minf(gap, _gap(thing, spot))
			var cost := spot.distance_to(near) + maxf(room - gap, 0.0) * 12.0
			for thing in things: # Nobody hides behind the furniture.
				var before: Vector3 = _nodes[thing.id].global_position - spot
				if before.z > 0.2 and before.z < 1.4 and absf(before.x) < 0.7 and thing.on < 0 and Things.facts(thing.family, thing.kind).size.y > 0.4:
					cost += 1.2
			if cost < least:
				least = cost
				best = spot
	return best


## How far a spot is from a thing standing on the floor.
func _gap(thing: Dictionary, spot: Vector3) -> float:
	var room: Vector3 = Things.facts(thing.family, thing.kind).size
	if thing.on >= 0 or room.y < 0.1 or thing.kind in Hall.FIXED or thing.kind == "pinata" or thing.kind == "flower_arch" or Things.on_wall(thing.family, thing.kind):
		return INF
	var inside: Vector3 = _nodes[thing.id].global_transform.affine_inverse() * spot
	var out := Vector2(maxf(absf(inside.x) - room.x / 2, 0.0), maxf(absf(inside.z) - room.z / 2, 0.0))
	return out.length()
