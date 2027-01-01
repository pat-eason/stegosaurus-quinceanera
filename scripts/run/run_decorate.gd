class_name RunDecorate
extends FixUp
## The whole hall, any way you like. Paint the floor and walls patch by patch,
## put things anywhere, and keep an eye on the list: a party needs a few things
## before anybody can have one. The list ticks itself.

const BIG_ENOUGH := 0.3 # Anything taller stands in the way.
## Where Abuela puts each thing when she is asked: kind, place, turn, and what it goes on.
const HERS := {
	"dance_floor": [[Vector3(0.5, 0, 0.5), 0]],
	"feast_table": [[Vector3(-3.0, 0, -2.5), 0]],
	"guest_table": [[Vector3(-2.5, 0, 0.5), 0], [Vector3(3.5, 0, 0.5), 0]],
	"party_chair": [[Vector3(-1.5, 0, 0.5), 2], [Vector3(2.5, 0, 0.5), 2], [Vector3(-1.5, 0, -0.5), 0], [Vector3(2.5, 0, -0.5), 0], [Vector3(-3.5, 0, 0.5), 2], [Vector3(3.5, 0, 1.5), 4]],
	"flower_column": [[Vector3(-1.5, 0, -2.5), 0], [Vector3(1.5, 0, -2.5), 0]],
	"balloons": [[Vector3(3.5, 0, -1.5), 0]],
	"jukebox": [[Vector3(2.5, 0, -2.5), 0]],
	"pinata_star": [[Vector3(0.5, 2.55, 0.5), 0]],
	"papel_picado": [[Vector3(-2.4, 2.15, 0), 0], [Vector3(2.4, 2.15, 0), 0]],
	"xv_medallion": [[Vector3(0, 2.1, 0), 0]],
}

var shown := {} # Which of the list was done at the last look.

var _future: Array = []
var _painting := false
var _about := [] # The patch of cloth the bubble is about, as [on the wall, which].
var _about_to := false # Down on a patch, but not sewing until it moves or lets go.
var _list := FeltPatch.soft(&"milk")
var _count := FeltButton.disc(Control.new(), "What's left", 48.0)
var _counted := ""
var _swatches := MultiMeshInstance3D.new() # The cloth in hand, where it would go.
var _laid := []
var _hers := 0
var _warned := ""


func _init() -> void:
	super()
	middle += Vector3(-1.0, 0, 0) # The hall moves over, so the list never covers a wall.


func _slot() -> Dictionary:
	return Run.made().get("decor", {})


func _store(state: Dictionary) -> void:
	state["floor"] = Array(_floor().floors.duplicate())
	state["walls"] = Array(_floor().walls.duplicate())
	Run.made()["decor"] = state


func _new_hall(saved: Dictionary) -> Hall:
	return RunHall.open(saved, false)


func _new_shelf() -> DecorBox:
	return RunShelf.new()


func _floor() -> RunHall:
	return hall as RunHall


func _box_of() -> RunShelf:
	return _shelf as RunShelf


func _make_a_mess(_saved: Dictionary) -> void:
	pass


func _still_dusty(_id: int) -> bool:
	return false


func _furnish(saved: Array) -> void:
	super(saved if not saved.is_empty() else RunHall.built_in())


func _ready() -> void:
	super()
	add_child(_swatches)
	for extra: Control in [_list, _count]:
		stage().add_child(extra)
		tree_exiting.connect(extra.queue_free)
	_list.visible = false
	_list.corner = 56.0
	_list.mouse_filter = Control.MOUSE_FILTER_STOP
	_list.padding = Vector4(26, 16, 26, 18) if Cloth.compact else Vector4(34, 26, 34, 30)
	_count.visible = false
	_count.focus_mode = Control.FOCUS_NONE # The view button opens it.
	_count.padding = Vector4(20, 7, 20, 9) if Cloth.compact else Vector4(24, 8, 24, 10)
	_count.pressed.connect(open_list)
	_box_of().turned_to.connect(func(_tab: int) -> void: _choose(-1))
	changed.connect(_tick)


func _open() -> void:
	doing = Job.DECORATE
	_told["decorate"] = true
	switch_to(Job.DECORATE)
	_box_of().open_tab(0)
	_tick()
	await wait(1.0)
	_tick() # The pictures are ready by now.
	say("Abuela", "One empty hall. Paint it, fill it, any way you like. The list is only what a party can’t do without.", &"plain", 8.0)


func heading() -> String:
	return "Decorate"


func progress() -> String:
	return "%d of %d on the list" % [needs().filter(func(n: Array) -> bool: return n[2] >= n[3]).size(), needs().size()]


# --- The list ---------------------------------------------------------------

func _kinds(of: Array) -> int:
	return things.filter(func(t: Dictionary) -> bool: return t.kind in of).size()


## What a party can't do without, as [kind for the picture, words, have, want].
func needs() -> Array:
	return needs_of(things, _floor().floors, _floor().walls)


static func needs_of(list: Array, floors: Array, walls: Array) -> Array:
	var count := func(kinds: Array) -> int: return list.filter(func(t: Dictionary) -> bool: return t.kind in kinds).size()
	var feast := list.filter(func(t: Dictionary) -> bool: return t.kind in ["feast_table", "long_table"]).map(func(t: Dictionary) -> int: return t.id)
	var on_feast := func(kinds: Array) -> int: return list.filter(func(t: Dictionary) -> bool: return t.kind in kinds and t.on in feast).size()
	var small := list.filter(func(t: Dictionary) -> bool: return t.on >= 0).size()
	var hung := list.filter(func(t: Dictionary) -> bool: return Things.on_wall(t.family, t.kind) and t.kind not in Hall.FIXED).size()
	var by_floor := chairs_by(list, "dance_floor")
	var painted := floors.filter(func(f: int) -> bool: return f > 1).size()
	var papered := walls.filter(func(f: int) -> bool: return f > 1).size()
	return [
		["fabric:2", "Paint the floor", painted, 24],
		["fabric:4", "Paint the walls", papered, 8],
		["dance_floor", "A dance floor", count.call(["dance_floor"]), 1],
		["guest_table", "Tables for the family", count.call(["guest_table"]), 2],
		["party_chair", "Chairs beside the dance floor", by_floor, 4],
		["party_chair", "Chairs beside the tables", chairs_by(list, "guest_table"), 4],
		["feast_table", "A table for the food", feast.size(), 1],
		["cake_tower", "The cake, on that table", on_feast.call(["cake_tower"]), 1],
		["pan_dulce", "Pan dulce, from Abuela’s card", on_feast.call(["pan_dulce"]), 1] if Run.pick("food") == "pan_dulce"
			else ["pan_dulce", "Something else to eat there", on_feast.call(["cupcakes", "pan_dulce", "punch_cups", "candy_jar", "teacups"]), 1],
		["flower_column", "Flowers", count.call(["flower_column"]), 2],
		["balloons", "Balloons for Tía", count.call(["balloons"]), 1],
		["pinata_star", "A piñata", count.call(["pinata_star", "pinata_dino", "pinata_heart"]), 1],
		["jukebox", "Abuelo’s records", count.call(["jukebox"]), 1],
		["papel_picado", "Things on the wall", hung, 3],
		["vase", "Little things on the tables", small, 4],
	]


## Chairs on a square next to a kind of piece.
static func chairs_by(list: Array, kind: String) -> int:
	var beside := {}
	for thing: Dictionary in list:
		if thing.kind == kind:
			for cell in Run.cells(kind, thing.at, thing.turn):
				for way: Vector2i in PlacementRules.AROUND:
					beside[cell + way] = true
	return list.filter(func(t: Dictionary) -> bool:
		return t.kind == "party_chair" and beside.has(Run.cells(t.kind, t.at)[0])).size()


func _tick() -> void:
	if not is_inside_tree():
		return
	var all := needs()
	var left := []
	for i in all.size():
		var done: bool = all[i][2] >= all[i][3]
		if done and not shown.get(i, false) and shown.has(i):
			Sounds.play(&"chime", 1.0 + 0.05 * i)
			Controls.buzz(0.4)
		shown[i] = done
		if not done:
			left.append(all[i])
	_counted = "%d of %d" % [all.size() - left.size(), all.size()]
	_write_count()
	if _list.visible:
		_write_list(left)


func _write_count() -> void:
	var row := Cloth.row(8)
	if Controls.steers():
		row.add_child(Glyph.new(&"look", 29))
	row.add_child(Cloth.label(_counted, &"big", Cloth.color(&"words")))
	_count.accessibility_name = _counted + " on the list"
	_count.fill(row)
	_count.refresh()


## Only what is left, in a few words each.
func _write_list(left: Array) -> void:
	var fits := 7 if Cloth.compact else 11
	var column := Cloth.column(2 if Cloth.compact else 7)
	for need: Array in left.slice(0, fits if left.size() <= fits else fits - 1):
		var row := Cloth.row(28)
		row.add_child(Cloth.label(need[1], &"big", Cloth.color(&"words")))
		if need[3] > 1:
			var many := Cloth.label("%d of %d" % [need[2], need[3]], &"big", Cloth.color(&"key"))
			many.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
			row.add_child(many)
		column.add_child(row)
	if left.size() > fits:
		column.add_child(Cloth.label("and %d more" % (left.size() - fits + 1), &"big", Color(Cloth.color(&"words"), 0.75)))
	_list.fill(column)
	_list.refresh()


func open_list() -> void:
	if _list.visible or ready_for_guests():
		close_list()
		return
	_let_go()
	_choose(-1)
	_list.visible = true
	_tick()
	Sounds.play(&"paper")
	changed.emit()


func close_list() -> void:
	if _list.visible:
		_list.visible = false
		Sounds.play(&"pat", 0.8)
		changed.emit()


func look() -> bool:
	open_list()
	return true


func _reading() -> bool:
	return _list.visible


func _process(delta: float) -> void:
	super(delta)
	_count.visible = _counted != "" and not ready_for_guests() and not _leaving and not game.talking()
	_count.size = _count.get_combined_minimum_size()
	_count.position = game.corner_for(_count)
	_list.size = _list.get_combined_minimum_size()
	_list.position = game.corner_for(_list) - Vector2(0, _count.size.y + 14.0)
	_sew_or_wait()
	_border_the_cloth()


func watch(steering: bool) -> void:
	super(steering)
	_about_to = false
	_write_count()


func ready_for_guests() -> bool:
	return needs().all(func(n: Array) -> bool: return n[2] >= n[3])


func main_button() -> Array:
	return ["Invite the family", "guests", ready_for_guests() if hall else false]


func main() -> void:
	if not ready_for_guests():
		return
	_let_go()
	_choose(-1)
	_save()
	var trouble := HallRules.of(Run.made().decor).trouble()
	if trouble != "" and trouble != _warned:
		_warned = trouble
		say("Abuela", trouble + " Or press on. They’ll live.", &"fix", 12.0)
		return
	_leaving = true
	_list.visible = false
	_sewn.clear()
	game.quiet()
	await get_tree().process_frame
	await get_tree().process_frame
	Run.keep("hall_before", stage().photo())
	Sounds.play(&"snip", 0.6)
	game.flash()
	Run.next(game)


func side_button() -> Array:
	return ["", "", false]


func side() -> void:
	pass


## Abuela puts up one thing that is still missing, exactly where she'd like it.
func hint() -> String:
	_let_go()
	for need: Array in needs():
		if need[2] >= need[3]:
			continue
		if need[0] == "fabric:2":
			_remember()
			for i in RunHall.FLOOR:
				var edge := i % 8 in [0, 7] or i / 8 in [0, 5]
				_floor().sew(false, i, 13 if edge else 2 if (i % 8 + i / 8) % 2 else 3)
			_after()
			return "There. Pink and marigold. You can change it. You won’t want to."
		if need[0] == "fabric:4":
			_remember()
			for i in RunHall.WALLS:
				_floor().sew(true, i, 4 if i < 8 else 5)
			_after()
			return "Flowers above, stripes below. Like my kitchen."
		return _place_hers(need)
	return "Don’t ask me, I’m admiring it."


func _after() -> void:
	_sync()
	_save()
	Sounds.play(&"pat")
	changed.emit()


func _place_hers(need: Array) -> String:
	var kind: String = need[0]
	var tables := things.filter(func(t: Dictionary) -> bool: return t.kind == "feast_table" or t.kind == "long_table")
	var hold := -1
	var at := Vector3.ZERO
	var turned_by := 0
	if kind in ["cake_tower", "pan_dulce"] and not tables.is_empty():
		hold = tables[0].id
		at = Vector3(-0.45 if kind == "cake_tower" else 0.5, Things.facts(tables[0].family, tables[0].kind).get("top", 0.54), 0)
	elif kind == "vase":
		var family := things.filter(func(t: Dictionary) -> bool: return t.kind == "guest_table")
		var bare := family.filter(func(t: Dictionary) -> bool: return not things.any(func(o: Dictionary) -> bool: return o.on == t.id))
		var under: Dictionary = bare[0] if not bare.is_empty() else family[randi() % family.size()]
		hold = under.id
		at = Vector3(0, 0.5, 0) if not bare.is_empty() else Vector3(0.22, 0.5, 0.2)
		if bare.is_empty():
			kind = "candles"
	else:
		if kind == "papel_picado" and _kinds(["papel_picado"]) >= 2:
			kind = "xv_medallion"
		var spots: Array = HERS.get(kind, [])
		var free := spots.filter(func(s: Array) -> bool: return not things.any(func(t: Dictionary) -> bool: return t.kind == kind and Vector2(t.at.x, t.at.y).distance_to(Vector2(s[0].x, s[0].y)) < 0.3 and (Things.on_wall(t.family, kind) or absf(t.at.z - s[0].z) < 0.3)))
		if free.is_empty():
			free = spots
		at = free[0][0]
		turned_by = free[0][1]
	var family_of := Things.family_of(kind)
	_remember()
	var id := _next_id
	_next_id += 1
	if Things.on_wall(family_of, kind):
		at.z = Hall.WALL + 0.02
	elif Run.squares(kind) != Vector2i.ZERO:
		var room := _free_squares(kind, at, turned_by, id)
		if room == Vector3.INF:
			_history.pop_back()
			return "I’d put the %s in for you, but there’s no floor left. Put something away?" % String(Things.facts(family_of, kind).name).to_lower()
		at = room
	things.append({"id": id, "family": family_of, "kind": kind, "look": 0, "at": at, "turn": turned_by, "on": hold})
	_after()
	pop(_nodes[id], 0.25)
	return ["That goes there.", "And that, there.", "Mm. Yes.", "There. Like that.", "I’ve had this planned since she was born."][_kinds([kind]) % 5]


# --- Paint ------------------------------------------------------------------

## The patch under a screen point, as [on the wall, which], or nothing.
func _patch_at(at: Vector2) -> Array:
	var sight := stage().ray(at)
	var from: Vector3 = sight[0]
	var ahead: Vector3 = sight[1]
	var on_wall := from + ahead * ((Hall.WALL - from.z) / ahead.z)
	if absf(on_wall.x) < 4.0 and on_wall.y > 0.0 and on_wall.y < Hall.TALL:
		return [true, int(on_wall.x + 4.0) + (0 if on_wall.y > 0.62 else 8)]
	var on_floor := from - ahead * (from.y / ahead.y)
	if absf(on_floor.x) < 4.0 and absf(on_floor.z) < 3.0:
		return [false, int(on_floor.x + 4.0) + int(on_floor.z + 3.0) * 8]
	return []


func _paint(at: Vector2) -> void:
	var patch := _patch_at(at)
	if patch.is_empty():
		return
	var sewn := false
	for i in _covered(patch):
		sewn = _floor().sew(patch[0], i, _box_of().brush) or sewn
	if sewn:
		Sounds.play(&"stitch", randf_range(0.9, 1.15))


## Every patch one tap would sew: one, its row, or all the floor or one height of wall.
func _covered(patch: Array) -> Array:
	var many := RunHall.WALLS if patch[0] else RunHall.FLOOR
	return range(many).filter(func(i: int) -> bool:
		match _box_of().size_of_brush:
			0: return i == int(patch[1])
			1: return i / 8 == int(patch[1]) / 8
		return not patch[0] or i / 8 == int(patch[1]) / 8)


## Marigold stitches around the cloth a tap would change, or that the bubble is about.
func _border_the_cloth() -> void:
	var around := []
	var patch := _about
	if not _about.is_empty():
		around = [int(_about[1])]
	elif _holding_brush() and _shelf.visible and _hand != Vector2.INF and (_steering or _hand.y < _box_of().top()) and (_steering or _painting or _about_to or Controls.family == Controls.Family.MOUSE):
		patch = _patch_at(_hand)
		if not patch.is_empty():
			around = _covered(patch)
	_lay_out(patch[0] if patch else false, around if _about.is_empty() else [])
	if around.is_empty():
		_sewn.border(PackedVector3Array())
		return
	var from := Vector2(around.front() % 8, around.front() / 8)
	var to := Vector2(around.back() % 8, around.back() / 8) + Vector2.ONE
	if patch[0]:
		var low: bool = around.front() >= 8
		var top := 0.6 if low else Hall.TALL
		var bottom := 0.02 if low else 0.64
		_sewn.border(PackedVector3Array([Vector3(from.x - 4, top, Hall.WALL), Vector3(to.x - 4, top, Hall.WALL), Vector3(to.x - 4, bottom, Hall.WALL), Vector3(from.x - 4, bottom, Hall.WALL)]))
	else:
		_sewn.border(PackedVector3Array([Vector3(from.x - 4, 0, from.y - 3), Vector3(to.x - 4, 0, from.y - 3), Vector3(to.x - 4, 0, to.y - 3), Vector3(from.x - 4, 0, to.y - 3)]))


## Lays the cloth in hand on the squares it would be sewn to, over anything flat.
func _lay_out(on_wall: bool, squares: Array) -> void:
	var now := [on_wall, squares, _box_of().brush]
	if now == _laid:
		return
	_laid = now
	_swatches.visible = not squares.is_empty()
	if squares.is_empty():
		return
	var low: bool = on_wall and squares[0] >= RunHall.WIDE
	var high := 0.58 if low else Hall.TALL - 0.66
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = Felt.box(Vector3(0.93, high, 0.02) if on_wall else Vector3(0.93, 0.02, 0.93))
	made.instance_count = squares.size()
	for i in squares.size():
		var at := Vector3(squares[i] % 8 - 3.5, 0.045, squares[i] / 8 - 2.5)
		if on_wall:
			at = Vector3(at.x, 0.31 if low else 0.64 + high / 2.0, Hall.WALL + 0.012)
		made.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	_swatches.multimesh = made
	_swatches.material_override = RunHall.fabric(_box_of().brush)


func _start_painting(at: Vector2) -> void:
	_remember()
	_about_to = false
	_painting = true
	_paint(at)


func _stop_painting() -> void:
	if not _painting:
		return
	_painting = false
	if not _history.is_empty() and _history[-1][1] == _floor().floors and _history[-1][2] == _floor().walls:
		_history.pop_back() # Nothing changed.
	_save()
	changed.emit()


func _holding_brush() -> bool:
	return _box_of().tab == 0 and _box_of().brush >= 0


func press(at: Vector2) -> void:
	_hand = at
	if _list.visible:
		close_list()
		_asked = true
	elif _bubble.visible or not _holding_brush():
		super(at)
		_waiting = 0.0 if _held < 0 and not _asked else _waiting
	else:
		_asked = false
		_pressed = at
		_about_to = true
		_waiting = 0.0


func drag(at: Vector2) -> void:
	_hand = at
	if _steering:
		return
	if _about_to and at.distance_to(_pressed) > 7.0:
		_start_painting(_pressed)
	if _waiting > 0.0 and at.distance_to(_pressed) > 7.0:
		_waiting = -1.0
	if _painting:
		_paint(at)
	else:
		super(at)


func release(at: Vector2) -> void:
	if _steering:
		return
	if _about_to:
		_start_painting(at)
	if _painting:
		_waiting = -1.0
		_stop_painting()
	else:
		super(at)


## With a button held instead of a finger: let go and it's one patch, move and
## it's a line of them.
func let_go() -> void:
	_about_to = false
	if _painting:
		_stop_painting()
	super()


func busy() -> bool:
	return super() or _painting


func _sew_or_wait() -> void:
	if not _steering or not (_about_to or _painting):
		return
	if _about_to and (Party.settings.taps or _cursor.distance_to(_pressed) > 7.0 or not Controls.down.has(&"confirm")):
		_waiting = -1.0
		_start_painting(_pressed)
	if _painting and not Party.settings.taps and not Controls.down.has(&"confirm"):
		_stop_painting()
		changed.emit()


func _wait_for_hold(delta: float) -> void:
	var was := _waiting
	super(delta)
	if was < 0.0 or _waiting >= 0.0 or _asked or _painting or _bubble.visible or (_steering and not Controls.down.has(&"confirm")):
		return
	_about_to = false
	if _held < 0:
		_asked = not _steering
		_ask_at(_pressed)


func ask_about(at: Vector2) -> void:
	if _list.visible:
		close_list()
		return
	_let_go()
	_choose(-1)
	_ask_at(at)


## A thing if there is one there, or else the cloth under it.
func _ask_at(at: Vector2) -> void:
	var id := _thing_under(at)
	if id >= 0:
		_open_bubble(id)
		return
	var patch := _patch_at(at)
	if patch.is_empty():
		return
	_about = patch
	Sounds.play(&"pop")
	_fill_bubble([&"copy", &"away"])


func _bubble_spot() -> Array:
	if _about.is_empty():
		return super()
	var middle := Vector3(_about[1] % 8 - 3.5, 0, _about[1] / 8 - 2.5)
	if _about[0]:
		middle = Vector3(_about[1] % 8 - 3.5, 0.3 if _about[1] >= 8 else 1.55, Hall.WALL)
	return [stage().to_screen(middle + (Vector3(0, 0.3, 0) if _about[0] else Vector3(0, 0, -0.4))), stage().to_screen(middle)]


func _choose(id: int) -> void:
	_about = []
	super(id)


func _in_hand() -> Array:
	if doing != Job.DECORATE or not _holding_brush() or _bubble.visible or not _shelf.visible:
		return super()
	var words: String = RunHall.FABRICS[_box_of().brush][0] + RunShelf.BRUSHES[_box_of().size_of_brush]
	var over := _hand != Vector2.INF and _hand.y < _box_of().top()
	if over and (_steering or Controls.family == Controls.Family.MOUSE or _painting):
		return [words, _hand - Vector2(0, 14)]
	return [words, Vector2(_shelf._tray.global_position.x + _shelf._tray.size.x / 2.0, _box_of().top() - 4.0)]


func _unpack(kind: String) -> void:
	if kind.begins_with("fabric:"):
		_choose(-1)
		_box_of().pick_up(int(kind.trim_prefix("fabric:")))
		Sounds.play(&"pop")
		if Controls.steers():
			stage().grab_focus()
		return
	super(kind)


func _use(tool: StringName) -> void:
	match tool:
		&"brush":
			_box_of().next_size()
			Sounds.play(&"pop", 1.0 + 0.15 * _box_of().size_of_brush)
			changed.emit()
		&"redo": redo()
		&"copy" when not _about.is_empty():
			var fabric: int = (_floor().walls if _about[0] else _floor().floors)[_about[1]]
			_choose(-1)
			if _box_of().tab != 0:
				_box_of().open_tab(0)
			_box_of().pick_up(fabric)
			Sounds.play(&"pop", 1.3)
			changed.emit()
		&"away" when not _about.is_empty(): # Back to plain.
			var patch := _about
			_choose(-1)
			_remember()
			if _floor().sew(patch[0], patch[1], RunHall.PLAIN_LOW if patch[0] and patch[1] >= 8 else RunHall.PLAIN):
				_after()
			else:
				_history.pop_back()
				Sounds.play(&"pat", 0.8)
		_: super(tool)


# --- Undo and redo, paint included ------------------------------------------

func _snapshot() -> Array:
	return [super(), _floor().floors.duplicate(), _floor().walls.duplicate()]


func _restore(before: Array) -> void:
	super(before[0])
	for i in RunHall.FLOOR:
		_floor().sew(false, i, before[1][i])
	for i in RunHall.WALLS:
		_floor().sew(true, i, before[2][i])


func _remember() -> void:
	super()
	_future.clear()


func undo() -> void:
	_let_go()
	if _history.is_empty():
		return
	_future.append(_snapshot())
	super()


func can_redo() -> bool:
	return not _future.is_empty()


func redo() -> void:
	if _future.is_empty():
		return
	_let_go()
	_history.append(_snapshot())
	_restore(_future.pop_back())
	_choose(-1)
	_after()


# --- Pieces that fill whole squares -----------------------------------------

func _taken(except: int) -> Dictionary:
	var taken := {}
	for thing in things:
		if thing.id != except and Run.squares(thing.kind) != Vector2i.ZERO and thing.on < 0:
			for cell in Run.cells(thing.kind, thing.at, thing.turn):
				taken[cell] = true
	return taken


## The middle of the nearest free squares, or INF when the floor is full.
func _free_squares(kind: String, near: Vector3, turned_by: int, except: int) -> Vector3:
	var room := Run.squares(kind, turned_by)
	var taken := _taken(except)
	var best := Vector3.INF
	var least := INF
	for y in Run.SQUARES.y - room.y + 1:
		for x in Run.SQUARES.x - room.x + 1:
			var at := Vector3(x + room.x / 2.0 - Run.SQUARES.x / 2.0, 0, y + room.y / 2.0 - Run.SQUARES.y / 2.0)
			var gap := Vector2(at.x - near.x, at.z - near.z).length()
			if gap < least and not Run.cells(kind, at, turned_by).any(func(cell: Vector2i) -> bool: return taken.has(cell)):
				least = gap
				best = at
	return best


func _carry(at: Vector2) -> void:
	super(at)
	if _held < 0:
		return
	var thing: Dictionary = _find(_held)
	if Run.squares(thing.kind) == Vector2i.ZERO:
		return
	var sight := stage().ray(at)
	var point: Vector3 = sight[0] - sight[1] * (sight[0].y / sight[1].y)
	var free := _free_squares(thing.kind, point, thing.turn, _held)
	if free == Vector3.INF:
		free = point
	_landing = {"on": -1, "at": free}
	_nodes[_held].position = free + Vector3(0, 0.12, 0)
	_ring(_held)


## The shoulder buttons look in the next part of the box.
func turn(way: int) -> void:
	if _list.visible or game.talking():
		return
	_let_go()
	_choose(-1)
	_box_of().open_tab(_box_of().tab + way)
	changed.emit()


func tool() -> bool:
	if _holding_brush() and not _bubble.visible:
		_use(&"brush")
		return true
	return super()


## Things that fill whole squares turn by quarters, and need room for it.
func _turn_it(way: int) -> void:
	var id := _held if _held >= 0 else _chosen
	if id < 0 and _steering:
		id = _thing_under(_cursor)
	if id < 0:
		Sounds.play(&"no")
		return
	var room := Run.squares(_find(id).kind)
	_turn_thing(id, way * 2 if room != Vector2i.ZERO else way)
	if room.x == room.y or _held >= 0:
		return
	var thing: Dictionary = _find(id).duplicate()
	var free := _free_squares(thing.kind, thing.at, thing.turn, id)
	if free != Vector3.INF:
		thing.at = free
		things[things.find(_find(id))] = thing
		_sync()
		_save()
		_ring(id)


# --- Steering ---------------------------------------------------------------

func _ring_at_cursor() -> void:
	if not _holding_brush():
		super()
		return
	if _painting and _speed != Vector2.ZERO:
		_paint(_cursor)
	_hoop.visible = _patch_at(_cursor).is_empty() # Over cloth, the stitches around it do.
	_hoop.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.5), stage().to_table(_cursor) + Vector3(0, 0.03, 0))


func confirm() -> void:
	if _list.visible:
		close_list()
	elif _painting: # Only when presses stand in for holding: this one ends the line.
		_stop_painting()
	elif _holding_brush():
		_about_to = true
		_waiting = 0.0
		_asked = false
		_pressed = _cursor
	else:
		_asked = false
		super()
		if _held < 0: # Nothing there but cloth.
			_waiting = 0.0
			_pressed = _cursor
			if Party.settings.taps:
				_waiting = -1.0
				_ask_at(_cursor)


func back() -> bool:
	if _list.visible:
		close_list()
		return true
	if _bubble.visible or not _holding_brush():
		return super()
	_about_to = false
	_box_of().pick_up(-1)
	Sounds.play(&"pat", 0.8)
	changed.emit()
	return true


func hands_full() -> bool:
	return super() or _holding_brush()


func prompts() -> Array:
	if _list.visible:
		return [[&"back", "Close"]]
	if _bubble.visible or not _holding_brush():
		return super()
	return ([[&"undo", "Undo"]] if can_undo() else []) + [[&"tool", ["Whole row", "Everywhere", "One patch"][_box_of().size_of_brush]]] + [[&"confirm", "Hold to sew" if not Party.settings.taps else "Stop" if _painting else "Sew"]]
