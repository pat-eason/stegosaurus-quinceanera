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
const CARPET := 90 # Its id, clear of the furniture and of anything new.
const EDGE := 0.24 # Sweeping this near the edge of the screen looks further.
const EYE := 24.0 # How far away the dust is seen from.
const TUNE := [1.0, 1.125, 1.25, 1.5, 1.667]

var doing := Job.CLEAN
var hall: Hall
## Everything standing in the hall: id, family, kind, look, at, turn (in
## eighths), and on, the id of what it stands on or -1 for the floor.
var things: Array[Dictionary] = []

var _nodes := {}
## Trash, sweeping, vacuuming, mopping and dusting, in the order of the rack.
var chores: Array[Chore] = []
var using := 0
var _jobs := 0
var _box: Array = [] # Kinds of decoration found so far.
var _fresh := {}
var _shelf: DecorBox = _new_shelf()
var _eye: Transform3D
var _history: Array = []
var _snapping: bool:
	get:
		return Party.settings.snap

var _rack := ToolRack.new()
var _sweeping := false
var _raised := false # On sticks and keys, the tool is held off the floor.
var _last := Vector2.INF # On the screen.
var _zoom := 1.0
var _lean_in := 1.0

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

## What can be done with something already there, right on top of it.
var _bubble := Bubble.new()
var _bubble_buttons := {}
var _waiting := 0.0 # How long the finger or button has been down on one spot.
var _asked := false # This press already opened the bubble.
var _follows := false # A copy in hand goes along with the mouse, no button held.
var _name := FeltPatch.soft(&"jade") # What's in hand.
var _name_says := ""
var _hand := Vector2.INF
var _news := 0.0 # How long the label has something to add.
var _news_says := ""
var _sewn := Threads.new()
var _edge := Threads.new() # Around a rug, where a hoop would sink into the cloth.
var _rug := -1
var _leaving := false

var _hauling := Vector2.INF # Where the cloth was grabbed, to slide the room along.

const HOLD := 0.45
const ABOUT := {&"copy": ["Copy", "copy"], &"away": ["Put away", "away"], &"turn": ["Turn", "turn"], &"color": ["Color", "colors"]}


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
	var saved := _slot()
	hall = _new_hall(saved)
	add_child(hall)
	_box = saved.get("box", UNPACKED).filter(func(kind: String) -> bool: return Decor.LIST.has(kind))
	_furnish(saved.get("things", []))
	_make_a_mess(saved)
	_hoop = make_hoop(0.5)
	for extra: Control in [_sewn, _edge, _name, _bubble]:
		stage().add_child(extra)
		tree_exiting.connect(extra.queue_free)
	_name.visible = false
	_bubble.visible = false
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	_name.padding = Vector4(16, 4, 16, 6) if Cloth.compact else Vector4(20, 6, 20, 8)
	stage().add_child(_rack)
	tree_exiting.connect(_rack.queue_free)
	_rack.picked.connect(use_tool)
	_rack.take_pictures()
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


## Where this hall is kept, and which hall it is. The full party keeps its own.
func _slot() -> Dictionary:
	return Party.made.hall


func _store(state: Dictionary) -> void:
	Party.made.hall = state


func _new_hall(saved: Dictionary) -> Hall:
	return Hall.create(int(saved.get("number", 0)))


func _new_shelf() -> DecorBox:
	return DecorBox.new()


func _open() -> void:
	await wait(1.4)
	if doing != Job.CLEAN:
		return
	switch_to(Job.CLEAN)
	if cleaned() > 0:
		return
	say("Abuela", "Nobody has danced here in fifteen years. Start with the trash, corazón. Everything it touches jumps in the bag.", &"plain", 9.0)


func heading() -> String:
	return Hall.NAMES[hall.number]


func progress() -> String:
	return "%s, %d of %d clean, %d decorations up" % [Hall.NAMES[hall.number], cleaned(), _jobs, decorations().size()]


func job() -> String:
	return ["cleaning", "decorating", "party"][doing]


func cleaned() -> int:
	var many := 0
	for chore in chores:
		many += chore.finished
	return many


func decorations() -> Array:
	return things.filter(func(thing: Dictionary) -> bool: return thing.family == "decor")


# --- The hall as it was left ------------------------------------------------

func _furnish(saved: Array) -> void:
	if saved.is_empty():
		for piece: Array in hall.furniture():
			things.append({"id": things.size(), "family": "hall", "kind": piece[0], "look": 0, "at": piece[1], "turn": piece[2], "on": -1})
		things.append({"id": CARPET, "family": "hall", "kind": "carpet", "look": 0, "at": Vector3(0.05, 0.004, 0.75), "turn": 0, "on": -1})
	for one: Array in saved:
		if one.size() == 9 and Things.every(one[1]).has(one[2]):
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
	var state := {}
	for i in chores.size():
		state[ToolRack.TOOLS[i][0]] = chores[i].to_save()
	_store({"number": hall.number, "box": _box, "things": list, "chores": state})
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


# --- Cleaning ---------------------------------------------------------------

const CHORES: Array[GDScript] = [preload("res://scripts/hall/chores/trash.gd"), preload("res://scripts/hall/chores/sweep.gd"),
	preload("res://scripts/hall/chores/vacuum.gd"), preload("res://scripts/hall/chores/mop.gd"), preload("res://scripts/hall/chores/dusting.gd")]


## Each kind of mess, with whatever was already done about it.
func _make_a_mess(saved: Dictionary) -> void:
	var done: Dictionary = saved.get("chores", {})
	# Halls from before there were five kinds of cleaning.
	var was_clean: bool = not saved.has("chores") and saved.get("clean", []).size() >= Hall.FURNITURE.size() + 8
	for i in CHORES.size():
		var chore: Chore = CHORES[i].new()
		chore.hall = self
		add_child(chore)
		chores.append(chore)
		if was_clean:
			chore.complete()
		elif done.has(ToolRack.TOOLS[i][0]):
			chore.from_save(done[ToolRack.TOOLS[i][0]])
		chore.finished_one.connect(_finish.bind(chore))
	_jobs = 0
	for chore in chores:
		_jobs += chore.jobs


func chore() -> Chore:
	return chores[using]


## Takes another tool off the rack.
func use_tool(which: int) -> void:
	_lift_brush()
	chore().take(false)
	using = posmod(which, chores.size())
	_raised = false
	chore().take(true)
	chore().hover(_cursor if _steering else stage().get_local_mouse_position())
	if doing == Job.CLEAN:
		_lean_in = 1.0 if chore().done() else chore().lean
	Sounds.play(&"pop", 0.9 + using * 0.06)
	_show_rack()
	_tell(chore().title())
	changed.emit()


func _show_rack() -> void:
	_rack.show_state(using, chores.map(func(c: Chore) -> float: return c.finished / maxf(c.jobs, 1.0)))


func _lift_brush() -> void:
	if _sweeping:
		chore().lift()
		_save()
	_sweeping = false
	_last = Vector2.INF


func _stroke(at: Vector2) -> void:
	chore().stroke(_last if _last != Vector2.INF else at, at)
	_last = at


## A screen point as the dust sees it.
func seen(at: Vector2) -> Vector2:
	var sight := stage().ray(at)
	var ahead: Vector3 = sight[1]
	var out := -_eye.basis.z
	var point: Vector3 = sight[0] + ahead * ((_eye.origin + out * EYE - sight[0]).dot(out) / ahead.dot(out))
	var near := _eye.affine_inverse() * point
	return Vector2(near.x, near.y) / -near.z * EYE


## Where on the floor a point seen that way is.
func floor_seen(at: Vector2) -> Vector3:
	var ahead := (_eye.basis * Vector3(at.x, at.y, -EYE)).normalized()
	return _eye.origin - ahead * (_eye.origin.y / ahead.y)


func eye() -> Transform3D:
	return _eye


func node_of(id: int) -> Node3D:
	return _nodes[id]


func find_thing(id: int) -> Dictionary:
	return _find(id)


## The rug in the middle, or null once it has been put away.
func carpet() -> Node3D:
	for thing in things:
		if thing.kind == "carpet":
			return _nodes[thing.id]
	return null


## How far a spot on the floor is from the nearest thing standing on it.
func gap_at(spot: Vector3) -> float:
	var gap := INF
	for thing in things:
		gap = minf(gap, _gap(thing, Vector3(spot.x, 0, spot.z)))
	return gap


func crumbs_left() -> int:
	return SweepChore.SCRAPS - (chores[1] as SweepChore)._in if chores.size() > 1 else 0


## Too dirty to move yet.
func _still_dusty(id: int) -> bool:
	if _find(id).kind == "carpet":
		return not chores[2].done()
	return (chores[4] as DustingChore).is_dusty(id)


func open_doors(angle: float) -> void:
	for thing in things:
		if thing.kind == "door":
			for side: Array in [["left", 1.0], ["right", -1.0]]:
				var leaf := _nodes[thing.id].find_child(side[0], true, false) as Node3D
				if leaf:
					leaf.create_tween().tween_property(leaf, "rotation:y", -angle * side[1], 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _finish(middle: Vector3, by: Chore) -> void:
	Sounds.play(&"chime", TUNE[cleaned() % TUNE.size()])
	Controls.buzz(0.7, 0.18)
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
	_show_rack()
	_save()
	if cleaned() == _jobs:
		_lean_in = 1.0
		Sounds.play(&"fanfare")
		say("Abuela", "You can see the floor! There IS a floor! Now make it look like a party.", &"done", 9.0)
	elif by.done():
		_lean_in = 1.0 # Step back and look at it.
		Sounds.play(&"fanfare", 1.12)
		_tell("%s: done!" % by.title(), 4.0)
	elif cleaned() == 1:
		say("Abuela", "Ay, look what was under there! Everything you find is yours to decorate with.", &"done", 7.0)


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


## A little cloud, for anything that comes off.
func make_puffs(color: Color, size_of: float) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.emitting = false
	puffs.amount = 26
	puffs.lifetime = 0.7
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = 0.26
	puffs.direction = Vector3.UP
	puffs.spread = 70.0
	puffs.initial_velocity_min = 0.4
	puffs.initial_velocity_max = 1.1
	puffs.gravity = Vector3(0, 0.4, 0)
	puffs.damping_min = 1.0
	puffs.damping_max = 2.0
	puffs.scale_amount_min = 0.5
	puffs.scale_amount_max = 1.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.6))
	shrink.add_point(Vector2(0.3, 1.0))
	shrink.add_point(Vector2(1, 0.0))
	puffs.scale_amount_curve = shrink
	puffs.mesh = Felt.ball(size_of)
	puffs.material_override = Felt.material(color, false)
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs


# --- Every frame ------------------------------------------------------------

func _process(delta: float) -> void:
	_look_around(delta)
	var clear_floor := not game.talking() and not _leaving and not _reading()
	_rack.visible = doing == Job.CLEAN and clear_floor
	_shelf.visible = doing == Job.DECORATE and clear_floor
	if _rack.visible:
		_rack.fit(game.floor_area())
	if _shelf.visible:
		_shelf.fit(game.floor_area())
		_shelf.can_undo(can_undo(), can_redo())
	if doing == Job.DECORATE:
		_wait_for_hold(delta)
	_place_bubble()
	_say_name(delta)
	_edge_the_rug()
	_feel_around()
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


func explorable() -> AABB:
	return AABB(Vector3(-Hall.HALF.x, 0, -Hall.HALF.y), Vector3(Hall.HALF.x * 2, Hall.TALL, Hall.HALF.y * 2)) if doing == Job.DECORATE and not _leaving else AABB()


func let_go() -> void:
	_let_go()
	_waiting = -1.0
	_hauling = Vector2.INF


func busy() -> bool:
	return _held >= 0


func point_at(at: Vector2) -> Vector3:
	var found: Vector3 = _touched(at)[0]
	return found if found != Vector3.INF else super(at)


## What a hand on the screen is touching: the point in the room, or INF, and
## which thing it's on, or -1.
func _touched(at: Vector2) -> Array:
	var sight := stage().ray(at)
	var from: Vector3 = sight[0]
	var ahead: Vector3 = sight[1]
	var id := _thing_under(at, true)
	if id >= 0:
		var inside: Transform3D = _nodes[id].global_transform.affine_inverse()
		var hit: Variant = _bounds(_find(id)).grow(0.03).intersects_ray(inside * from, inside.basis * ahead)
		if hit != null: # Just inside, because nothing fills its whole box.
			return [_nodes[id].global_transform * (hit as Vector3) + ahead * 0.1, id]
	var wall := from + ahead * ((Hall.WALL - from.z) / ahead.z) if ahead.z < -0.01 else Vector3.INF
	if wall != Vector3.INF and absf(wall.x) < Hall.HALF.x and wall.y > 0.0 and wall.y < Hall.TALL:
		return [wall, -1]
	var ground := from - ahead * (from.y / ahead.y) if ahead.y < -0.01 else Vector3.INF
	if ground != Vector3.INF and absf(ground.x) < Hall.HALF.x and absf(ground.z) < Hall.HALF.y:
		return [ground, -1]
	return [Vector3.INF, -1]


## Cloth gives under the hand, and flowers nod. It changes nothing.
func _feel_around() -> void:
	var feel := stage().feel
	var at := stage().hand
	if doing != Job.DECORATE or at == Vector2.INF or _held >= 0 or _bubble.visible or _leaving or _reading():
		feel.lift()
		return
	var found := _touched(at)
	if found[0] == Vector3.INF:
		feel.lift()
	elif found[1] < 0:
		feel.stroke(found[0], null)
	else:
		var thing: Dictionary = _find(found[1])
		var room := _bounds(thing)
		var node: Node3D = _nodes[found[1]]
		var hangs: bool = Things.hangs(thing.family, thing.kind) or Things.on_wall(thing.family, thing.kind) or "table" in thing.kind # A cloth hangs from its table.
		feel.stroke(found[0], node, thing.kind, node.global_position.y + (room.end.y if hangs else room.position.y), room.size.y)


## Sticks, arrows and the D-pad move the hand smoothly, instead of in steps.
func _steer(delta: float) -> void:
	if _cursor.x < 1.0: # The stage had no size yet when this began.
		_cursor = stage().size / 2.0
	var way := Controls.leaning()
	_speed = _speed.lerp(way * stage().size.y * 0.95, 1.0 - exp(-10.0 * delta))
	if _speed.length() < 4.0:
		_speed = Vector2.ZERO
	var to := _cursor + _speed * delta
	_hand = _cursor
	_cursor = to.clamp(Vector2(20, 70), stage().size - Vector2(20, 30.0 + shelf))
	stage().hand = _cursor
	_pushing = _pushing + delta if way.y > 0.5 and to.y > _cursor.y else 0.0
	if doing == Job.CLEAN:
		if _speed != Vector2.ZERO and not _raised:
			_sweeping = true
			_stroke(_cursor)
		else:
			_lift_brush()
			chore().hover(_cursor)
	elif _held >= 0:
		_moved = _moved or _cursor.distance_to(_pressed) > 7.0
		_carry(_cursor + _grab)
	elif _bubble.visible:
		_speed = Vector2.ZERO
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


# --- What's in hand, and what can be done with the rest --------------------

## Something else covers the strip for now.
func _reading() -> bool:
	return false


## Adds a few words to the label at the hand for a moment.
func _tell(words: String, seconds := 2.4) -> void:
	_news_says = words
	_news = seconds


## The name of what's in hand, and where on the screen it is.
func _in_hand() -> Array:
	if doing == Job.CLEAN:
		if _hand == Vector2.INF or _hand.y > stage().size.y - shelf or (_sweeping and _news <= 0.0):
			return []
		return [ToolRack.TOOLS[using][1], stage().to_screen(stage().to_table(_hand) + Vector3(0, 0.66 if using in [0, 2] else 1.1, 0))]
	if doing == Job.DECORATE and _held >= 0:
		var thing: Dictionary = _find(_held)
		return [Things.facts(thing.family, thing.kind).name, _top_of(_held)]
	return []


func _say_name(delta: float) -> void:
	_news = maxf(_news - delta, 0.0)
	var now := _in_hand()
	_name.visible = not now.is_empty() and not _leaving and not game.talking()
	if not _name.visible:
		return
	var words: String = _news_says if _news > 0.0 else now[0]
	if words != _name_says:
		_name_says = words
		_name.fill(Cloth.label(words, &"small", Cloth.color(&"milk")))
		_name.refresh()
	_name.size = _name.get_combined_minimum_size()
	var to: Vector2 = now[1] - Vector2(_name.size.x / 2.0, _name.size.y + 10.0)
	_name.position = to.clamp(Vector2(20, 14), stage().size - Vector2(20, shelf + 30.0) - _name.size).round()


## Just above a thing, on the screen.
func _top_of(id: int) -> Vector2:
	var thing: Dictionary = _find(id)
	var high: float = Things.facts(thing.family, thing.kind).size.y
	if Things.on_wall(thing.family, thing.kind):
		high /= 2.0
	elif Things.hangs(thing.family, thing.kind):
		high = 0.0
	return stage().to_screen(_nodes[id].global_position + Vector3(0, high, 0))


## Held still on something for a moment: what would you like to do with it?
func _wait_for_hold(delta: float) -> void:
	if _waiting < 0.0 or (_steering and not Controls.down.has(&"confirm") and not Party.settings.taps):
		_waiting = -1.0
		Controls.holding = 0.0
		return
	_waiting += delta
	if _steering:
		Controls.holding = clampf((_waiting - 0.12) / (HOLD - 0.12), 0.0, 1.0)
	if _waiting < HOLD:
		return
	_waiting = -1.0
	if _steering and not Controls.down.has(&"confirm"):
		return
	if _held >= 0 and not _new and not _moved:
		_asked = true
		_open_bubble(_held)


## Right-clicked.
func ask_about(at: Vector2) -> void:
	if doing != Job.DECORATE:
		return
	var id := _thing_under(at)
	_let_go()
	if id >= 0 and not _still_dusty(id):
		_open_bubble(id)
	else:
		_choose(-1)


func _open_bubble(id: int) -> void:
	_let_go()
	_choose(id)
	Sounds.play(&"pop")


func bubble_tools() -> Array:
	var thing: Dictionary = _find(_chosen)
	var tools := [&"copy", &"away"]
	if not Things.on_wall(thing.family, thing.kind):
		tools.append(&"turn")
	if thing.family != "hall":
		tools.append(&"color")
	return tools


func _fill_bubble(tools: Array) -> void:
	var row := Cloth.row(4)
	var all: Array[FeltButton] = []
	_bubble_buttons.clear()
	for tool: StringName in tools:
		var button := FeltButton.item(Cloth.icon(ABOUT[tool][1], 31.0 if Cloth.compact else 35.0), ABOUT[tool][0], Vector2(48, 50), &"icon")
		button.tooltip_text = ABOUT[tool][0]
		button.pressed.connect(func() -> void: _use(tool))
		button.focus_entered.connect(func() -> void: changed.emit())
		row.add_child(button)
		all.append(button)
		_bubble_buttons[tool] = button
	FeltButton.gather(all)
	_bubble.fill(row)
	_bubble.refresh()
	_bubble.visible = true
	_place_bubble()
	if Controls.steers():
		all[0].grab_focus()
	changed.emit()


func _bubble_spot() -> Array:
	if _chosen < 0 or not _nodes.has(_chosen):
		return []
	return [_top_of(_chosen), stage().to_screen(_nodes[_chosen].global_position)]


func _place_bubble() -> void:
	if not _bubble.visible:
		return
	var spot := _bubble_spot()
	if spot.is_empty():
		_bubble.visible = false
		return
	_bubble.point_at(spot[0], Rect2(Vector2(20, 12), stage().size - Vector2(40, 24.0 + shelf)), spot[1])


func _close_bubble() -> void:
	if not _bubble.visible:
		return
	var steered := Controls.steers()
	_bubble.visible = false
	if steered:
		stage().grab_focus()
	changed.emit()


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
	for one in chores:
		one.take(false)
	_rack.visible = doing == Job.CLEAN
	if doing == Job.CLEAN:
		if chore().done() and cleaned() < _jobs: # On to the next kind of mess.
			for i in chores.size():
				if not chores[i].done():
					using = i
					break
		chore().take(true)
		_lean_in = 1.0 if chore().done() else chore().lean
		_show_rack()
		_tell(chore().title())
	_hoop.visible = false
	_shelf.visible = doing == Job.DECORATE
	shelf = (90.0 if Cloth.compact else 110.0) if doing == Job.DECORATE else (72.0 if Cloth.compact else 98.0) if doing == Job.CLEAN else 0.0
	clutter = 62.0 if doing == Job.DECORATE else 0.0
	game.make_room()
	changed.emit()
	if doing == Job.DECORATE:
		if not _told.has("decorate"):
			_told["decorate"] = true
			say("Abuela", "Put anything anywhere. There is no wrong place. I will only sigh a little.", &"plain", 7.0)
	if Controls.steers():
		stage().grab_focus()


func can_undo() -> bool:
	return doing == Job.DECORATE and not _history.is_empty()


func can_redo() -> bool:
	return false


func undo() -> void:
	_let_go()
	_restore(_history.pop_back())
	_choose(-1)
	_sync()
	_save()
	Sounds.play(&"pat", 0.9)
	changed.emit()


func _snapshot() -> Array:
	return things.map(func(thing: Dictionary) -> Dictionary: return thing.duplicate())


func _restore(before: Array) -> void:
	things.assign(before)


func _remember() -> void:
	_history.append(_snapshot())
	things = things.duplicate()
	if _history.size() > 80:
		_history.pop_front()


func hint() -> String:
	if doing == Job.CLEAN:
		if chore().done():
			for one in chores:
				if not one.done():
					return "That part is done. Try the next tool. There's still something to %s." % ["bag", "sweep", "vacuum", "mop", "dust"][chores.find(one)]
			return "Not one speck. I checked twice."
		var tween := create_tween()
		tween.tween_method(chore().glow, 0.0, 1.0, 0.3)
		tween.tween_method(chore().glow, 1.0, 0.0, 0.8).set_delay(3.0)
		_lean_in = 1.0 # Step back to see all of it.
		get_tree().create_timer(3.2).timeout.connect(func() -> void:
			if doing == Job.CLEAN and not chore().done():
				_lean_in = chore().lean)
		return chore().advice()
	return ["I like flowers. I'm not telling you what to do. I'm telling you I like flowers.",
		"Put something on the stage. Something with drama. It is for Estela.",
		"Things can stand on tables. And on the stage. And on other things, if you're brave.",
		"Try another color. Live a little."][randi() % 4]


func hands_full() -> bool:
	return doing == Job.CLEAN or _held >= 0


func prompts() -> Array:
	if doing == Job.CLEAN:
		var work: String = ToolRack.TOOLS[using][2]
		return [[&"move", "Move"], [&"confirm", work]] if _raised else [[&"move", work], [&"confirm", "Lift"]]
	if _bubble.visible:
		for tool: StringName in _bubble_buttons:
			if _bubble_buttons[tool].marked:
				return [[&"back", "Close"], [&"confirm", ABOUT[tool][0]]]
	var undoing := [[&"undo", "Undo"]] if can_undo() else []
	if _held >= 0:
		return undoing + [[&"tool", "Turn"]] + [[&"confirm", "Place"]]
	return undoing + ([[&"move", "Move"]] if _history.size() < 3 else []) + [[&"confirm", "Pick up"]]


func tool() -> bool:
	if doing != Job.DECORATE or (_held < 0 and _chosen < 0):
		return false
	_turn_it(1)
	return true


# --- Pointing ---------------------------------------------------------------

func press(at: Vector2) -> void:
	_hand = at
	if doing == Job.CLEAN:
		_lift_brush()
		_sweeping = true
		_stroke(at)
	elif doing == Job.DECORATE:
		_pressed = at
		_moved = false
		_asked = _bubble.visible # Putting the bubble away is all this press does.
		if _asked:
			_choose(-1)
		elif _follows:
			_carry(at)
		else:
			_waiting = 0.0
			_pick_up(_thing_under(at), at)
			if _held < 0 and stage().explore.closeness() > 1.05:
				_hauling = at # Nothing there, so the room itself is slid along.


func drag(at: Vector2) -> void:
	_hand = at
	if _steering:
		return
	if doing == Job.CLEAN:
		if _sweeping:
			_stroke(at)
		elif Controls.family == Controls.Family.MOUSE:
			chore().hover(at)
	elif _follows:
		_carry(at)
	elif _hauling != Vector2.INF:
		stage().explore.pan_by(at - _hauling)
		_hauling = at
	elif _held >= 0:
		_moved = _moved or at.distance_to(_pressed) > 7.0
		if _moved:
			_waiting = -1.0
			_carry(at + _grab)


func release(at: Vector2) -> void:
	_hauling = Vector2.INF
	if _steering:
		return
	if doing == Job.CLEAN:
		_lift_brush()
	elif doing == Job.DECORATE:
		_waiting = -1.0
		if _asked:
			_asked = false
		elif _held < 0:
			_choose(-1)
		elif _follows:
			_put_down()
		elif not _moved:
			_open_bubble(_held)
		elif at.y > stage().size.y - shelf and _shelf.visible:
			_put_away(_held)
		else:
			_put_down()


## The thing in front at a screen point, or -1. Windows and doors stay put.
func _thing_under(at: Vector2, all := false) -> int:
	var sight := stage().ray(at)
	var best := -1
	var least := INF
	for thing in things:
		if (thing.kind in Hall.FIXED and not all) or thing.id == _held:
			continue
		var node: Node3D = _nodes[thing.id]
		var inside := node.global_transform.affine_inverse()
		var from: Vector3 = inside * sight[0]
		var ahead: Vector3 = inside.basis * sight[1]
		var hit: Variant = _bounds(thing).grow(0.03).intersects_ray(from, ahead)
		if hit == null:
			continue
		var far := from.distance_to(hit) + (50.0 if thing.kind == "carpet" else 0.0) # Under everything.
		if far < least:
			least = far
			best = thing.id
	return best


func _bounds(thing: Dictionary) -> AABB:
	var room: Vector3 = Things.facts(thing.family, thing.kind).size
	if Things.on_wall(thing.family, thing.kind):
		return AABB(Vector3(-room.x / 2, -room.y / 2, 0), room)
	if Things.hangs(thing.family, thing.kind):
		return AABB(Vector3(-room.x / 2, -room.y, -room.z / 2), room)
	return AABB(Vector3(-room.x / 2, 0, -room.z / 2), room)


func _pick_up(id: int, at: Vector2) -> void:
	if id < 0:
		return
	if _still_dusty(id):
		pop(_nodes[id], 0.08)
		Sounds.play(&"no")
		say("Abuela", "That one is still dusty. Clean it first, then move it anywhere you like.", &"plain", 5.0)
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
		Landing.lift(node, thing.kind, half * 2.0, true)
		node.position = spot + Vector3(0, 0, 0.1)
		return
	if Things.hangs(thing.family, thing.kind):
		var hung := from + ahead * ((2.55 - from.y) / ahead.y)
		hung = _snap(hung, 0.25).clamp(Vector3(-3.5, 2.55, -2.4), Vector3(3.5, 2.55, 2.4))
		_landing = {"on": -1, "at": hung}
		Landing.lift(node, thing.kind, half * 2.0)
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
	if half.y > 0.03:
		Landing.lift(node, thing.kind, half * 2.0)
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
	if Landing.of(_nodes[id]):
		Landing.drop(_nodes[id])
	else:
		pop(_nodes[id], 0.16)
	if not Landing.of(_nodes[id]): # That makes its own noise, when it gets there.
		Sounds.play(&"pat" if thing.on < 0 else &"stitch", 0.95)
	Controls.buzz(0.3)
	_follows = false
	_choose(-1)
	_save()
	changed.emit()


## Never mind: back where it was, or back in the box if it came from there.
func _let_go() -> void:
	if _held < 0:
		return
	Landing.drop(_nodes[_held])
	_held = -1
	_follows = false
	if _new:
		_new = false
		_restore(_history.pop_back())
	_sync()
	_hoop.visible = false


func _put_away(id: int) -> void:
	if not _new:
		_remember()
	_new = false
	_follows = false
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
	var family := Things.family_of(kind)
	var id := _bring(family, kind)
	if Controls.steers():
		stage().grab_focus()
		_cursor = stage().size * Vector2(0.5, 0.55)
		_carry(_cursor)
		return
	_carry(stage().to_screen(Vector3(0, 1.75, Hall.WALL) if Things.on_wall(family, kind) else free_spot(Vector3(0, 0, 1.2), 0.45)))
	_put_down()
	_ring(id) # Shows where it landed.


func _pull(kind: String, at: Vector2) -> void:
	_bring(Things.family_of(kind), kind)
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
		&"undo": undo()
		&"turn": _turn_it(1)
		&"away":
			if _chosen >= 0:
				_put_away(_chosen)
		&"color":
			if _chosen >= 0 and _find(_chosen).family != "hall":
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
				_choose(-1)
				var id := _bring(thing.family, thing.kind, thing.look)
				_find(id).turn = thing.turn
				_sync()
				_carry(stage().to_screen(beside))
				if Controls.steers():
					stage().grab_focus()
					_cursor = stage().to_screen(beside)
				elif Controls.family == Controls.Family.MOUSE:
					_follows = true # In hand until the next click.
				else:
					_put_down()
				changed.emit()


func turn(way: int) -> void:
	if doing == Job.CLEAN:
		use_tool(using + way)
	elif doing == Job.DECORATE:
		_turn_it(way)


func _turn_it(way: int) -> void:
	var id := _held if _held >= 0 else _chosen
	if id < 0 and _steering:
		id = _thing_under(_cursor)
	if id < 0 or Things.on_wall(_find(id).family, _find(id).kind) or _still_dusty(id):
		Sounds.play(&"no")
		return
	_turn_thing(id, way)


func _turn_thing(id: int, way: int) -> void:
	if Things.on_wall(_find(id).family, _find(id).kind):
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


## Marks something and asks what to do with it. -1 puts that away again.
func _choose(id: int) -> void:
	_chosen = id
	if id >= 0:
		_ring(id)
		_fill_bubble(bubble_tools())
		return
	_close_bubble()
	if _hoop:
		_hoop.visible = false


func _edge_the_rug() -> void:
	var corners := PackedVector3Array()
	if _rug >= 0 and _hoop.visible and _hoop.scale.x < 0.01 and _nodes.has(_rug):
		var thing: Dictionary = _find(_rug)
		var half: Vector3 = Things.facts(thing.family, thing.kind).size / 2.0 + Vector3.ONE * 0.06
		for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(_nodes[_rug].global_transform * Vector3(half.x * way.x, 0.03, half.z * way.y))
	_edge.border(corners)


## A stitched hoop around the foot of a thing, or behind it on the wall.
func _ring(id: int) -> void:
	var thing: Dictionary = _find(id)
	var room: Vector3 = Things.facts(thing.family, thing.kind).size
	var hangs := Things.on_wall(thing.family, thing.kind)
	var wide := room.x + 0.22
	var deep := (room.y if hangs else room.z) + 0.22
	var turned_by := Basis(Vector3.RIGHT, PI / 2) if hangs else Basis(Vector3.UP, _nodes[id].global_rotation.y)
	_hoop.visible = true
	_rug = id if room.y < 0.12 and not hangs else -1
	if _rug >= 0:
		_hoop.scale = Vector3.ONE * 0.001
		return
	_hoop.transform = Transform3D(turned_by * Basis.from_scale(Vector3(wide, 1, deep)), _nodes[id].global_position + Vector3(0, 0.0 if Things.on_wall(_find(id).family, _find(id).kind) else 0.045, 0.03))


# --- Steering ---------------------------------------------------------------

func watch(steering: bool) -> void:
	_steering = steering
	_lift_brush()
	if not steering and doing == Job.DECORATE and _chosen < 0:
		_hoop.visible = false


func move(way: Vector2i) -> bool:
	return not (doing == Job.DECORATE and _held < 0 and way == Vector2i.DOWN and _pushing > 0.2)


func next_to(from: Control, way: Vector2i) -> Control:
	if _bubble.is_ancestor_of(from):
		var all := _bubble_buttons.values()
		return all[clampi(all.find(from) + way.x, 0, all.size() - 1)]
	if not _shelf.visible:
		return null
	if from == stage():
		return _shelf.first() if way.y > 0 else null
	if _shelf.is_ancestor_of(from):
		if way.y < 0:
			return stage()
		if way.x != 0: # Along the strip, and over its end to the next page.
			var row := from.get_parent()
			for i in range(from.get_index() + way.x, row.get_child_count() if way.x > 0 else -1, way.x):
				var other := row.get_child(i) as FeltButton
				if other and not other.disabled and other.focus_mode != Control.FOCUS_NONE:
					return other
			return from
	return null


func confirm() -> void:
	if doing == Job.CLEAN:
		_raised = not _raised
		_lift_brush()
		Sounds.play(&"pop" if _raised else &"pat", 1.1)
		return
	if doing != Job.DECORATE:
		return
	if _held >= 0:
		var id := _held
		var same: bool = Party.settings.taps and not _new and not _moved
		_put_down()
		if same: # Pressing twice in one place stands in for holding.
			_open_bubble(id)
		return
	_pick_up(_thing_under(_cursor), _cursor)
	if _held >= 0:
		Sounds.play(&"pop")
		_moved = false
		_waiting = 0.0
		_pressed = _cursor
		_carry(_cursor + _grab)
	changed.emit()


func back() -> bool:
	if _bubble.visible:
		_choose(-1)
		Sounds.play(&"pat", 0.8)
		return true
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
	if thing.on >= 0 or room.y < 0.1 or thing.kind in Hall.FIXED or Things.hangs(thing.family, thing.kind) or thing.kind == "flower_arch" or Things.on_wall(thing.family, thing.kind):
		return INF
	var inside: Vector3 = _nodes[thing.id].global_transform.affine_inverse() * spot
	var out := Vector2(maxf(absf(inside.x) - room.x / 2, 0.0), maxf(absf(inside.z) - room.z / 2, 0.0))
	return out.length()
