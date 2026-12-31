extends Activity
## Dress. Lay four pattern pieces on two scraps so every stripe runs the right
## way, then choose colors and give it a twirl.

const CELL := 0.62
const CORNERS: Array[Vector3] = [Vector3(-2.95, 0, -1.85), Vector3(0.2, 0, -1.85)] # Of each scrap.
const RACK: Array[Vector3] = [Vector3(-2.35, 0, 1.55), Vector3(-0.85, 0, 1.55), Vector3(0.45, 0, 1.55), Vector3(1.65, 0, 1.55)]
const RACK_SIZE := 0.62
const NAMES := {&"slim": "Skirt", &"bell": "Skirt", &"bodice": "Bodice", &"sleeve_left": "Left sleeve", &"sleeve_right": "Right sleeve"}

var _sewn := false
var _busy := false
## Pieces on the scraps, as [scrap, column, row, turns].
var _laid := {}
var _turns := {}
var _nodes := {}
var _board: Node3D
var _history: Array[Dictionary] = []
var _held: StringName = &""
var _from: Variant
var _pressed := Vector2.ZERO
var _moved := false
var _cursor := [0, 0, 0]
var _at := 0
var _steering := false
var _hoop: Node3D
var _hints := 0

var _estela: Estela
var _gown: Gown
var _twirled := false


func _ready() -> void:
	sharp = 0.7
	if Party.has(&"dress"):
		_show_gown()
	else:
		_show_scraps()
		say("Estela", "Two scraps, one gown! Lay the paper pieces so their stripes follow the cloth.", &"plain", 9.0)


func heading() -> String:
	return "Cut the gown"


# --- Cutting ----------------------------------------------------------------

func _show_scraps() -> void:
	_sewn = false
	middle = Vector3(-0.45, 0.0, 0.05)
	reach = Vector2(6.3, 4.9)
	pitch = -62.0
	turned = 0.0
	if _estela:
		_estela.queue_free()
		_estela = null
	for child in get_children():
		child.queue_free()
	_board = Node3D.new()
	add_child(_board)
	_nodes.clear()
	_laid.clear()
	_history.clear()
	_held = &""
	var cloth := Gown.CLOTHS[Party.made.cloth]
	var stripes := Felt.patterned(Felt.Pattern.STRIPES, cloth, cloth.lerp(Color("fff3dc"), 0.72), 2.0 / CELL)
	for scrap in CraftRules.SCRAPS.size():
		var side := CraftRules.SCRAPS[scrap] * CELL
		var node := Node3D.new()
		node.position = CORNERS[scrap] + Vector3(side / 2.0, -0.3, side / 2.0)
		node.rotation.y = -PI / 2 * scrap
		_board.add_child(node)
		Felt.add(node, Cutout.extrude(_pinked(side + 0.22), 0.06), stripes)
		Felt.contact_shadow(node, side * 0.85)
		var marks: Array[Transform3D] = []
		for x in range(1, CraftRules.SCRAPS[scrap]):
			for y in range(1, CraftRules.SCRAPS[scrap]):
				for turn: float in [0.0, PI / 2]:
					marks.append(Transform3D(Basis(Vector3.UP, turn), Vector3(x * CELL - side / 2, 0.065, y * CELL - side / 2)))
		Felt.stitches(node, marks, Vector3(0.16, 0.024, 0.028), Color("3a1733"))
	for piece in _pieces():
		_nodes[piece] = _make_piece(piece)
		_turns[piece] = 0
	_hoop = make_hoop(0.55)
	_arrange(false)
	stage().frame(0.5)
	changed.emit()
	rebuild.emit()


func _pieces() -> Array[StringName]:
	return CraftRules.pieces(StringName(Party.made.skirt))


func _pinked(side: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	var teeth := int(side / 0.13)
	for edge in 4:
		for i in teeth * 2:
			outline.append(Vector2((i / (teeth * 2.0) - 0.5) * side, -side / 2 + (0.05 if i % 2 else 0.0)).rotated(PI / 2 * edge))
	return outline


## A paper pattern piece, centered on the node so it can turn in place.
func _make_piece(piece: StringName) -> Node3D:
	var node := Node3D.new()
	_board.add_child(node)
	var paper := Node3D.new()
	var size := Vector2(CraftRules.extent(piece, 0)) * CELL
	paper.position = Vector3(-size.x / 2, 0, -size.y / 2)
	node.add_child(paper)
	var outline := Cutout.around(CraftRules.squares(piece, 0), CELL, 0.025, 0.16)
	Felt.add(paper, Cutout.extrude(outline, 0.05),
		Felt.patterned(Felt.Pattern.STRIPES, Color("fff6e2"), Color("e9d3a4"), 2.0 / CELL))
	for look: Array in [["Loose", Color("b91d62")], ["Laid", Color("14625a")]]:
		var thread := Node3D.new()
		thread.name = look[0]
		paper.add_child(thread)
		Cutout.sew(thread, outline, 0.06, look[1], 0.075, Vector3(0.1, 0.03, 0.034))
	return node


func _center(spot: Array, piece: StringName) -> Vector3:
	var size := Vector2(CraftRules.extent(piece, spot[3])) * CELL / 2.0
	return CORNERS[spot[0]] + Vector3(spot[1] * CELL + size.x, -0.23, spot[2] * CELL + size.y)


func _arrange(moving := true) -> void:
	for piece: StringName in _nodes:
		if piece == _held:
			continue
		var node: Node3D = _nodes[piece]
		var laid := _laid.has(piece)
		var to := _center(_laid[piece], piece) if laid else RACK[_pieces().find(piece)] + Vector3(0, -0.27, 0)
		_dress_piece(piece, laid, 1.0 if laid else RACK_SIZE)
		if moving and not node.position.is_equal_approx(to):
			hop(node, to, 0.25, 0.2)
		else:
			node.position = to
	changed.emit()


func _dress_piece(piece: StringName, good: bool, size: float) -> void:
	var node: Node3D = _nodes[piece]
	node.scale = Vector3.ONE * size
	node.rotation.y = -PI / 2 * _turns[piece]
	node.get_child(0).get_node("Laid").visible = good
	node.get_child(0).get_node("Loose").visible = not good


func _turn_piece(piece: StringName, way := 1) -> void:
	_turns[piece] = posmod(_turns[piece] + way, 4)
	Sounds.play(&"paper", 1.2)
	var node: Node3D = _nodes[piece]
	var to: float = -PI / 2 * _turns[piece]
	if Party.settings.calm:
		node.rotation.y = to
	else:
		node.create_tween().tween_method(func(angle: float) -> void: node.rotation.y = angle,
			to + PI / 2 * way, to, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _remember() -> void:
	_history.append(_laid.duplicate())


## Tries to lay the held piece. Says why if it can't.
func _lay(spot: Array) -> bool:
	var why := CraftRules.problem(_held, spot, _laid)
	if why == &"":
		_remember()
		_laid[_held] = spot
		_held = &""
		Sounds.play(&"pat")
		Controls.buzz(0.3)
		_arrange()
		if _laid.size() == _pieces().size():
			say("Estela", "Every piece fits! Cut it out!", &"done")
		return true
	Sounds.play(&"no")
	say("Estela", {&"edge": "That hangs off the edge of the cloth.", &"overlap": "Two pieces can't share the same bit of cloth.",
		&"stripes": "The stripes have to run the same way. Turn it a quarter."}[why], &"fix")
	return false


func _cut() -> void:
	_busy = true
	changed.emit()
	_hoop.visible = false
	for piece in _pieces():
		Sounds.play(&"snip", randf_range(0.9, 1.1))
		Controls.buzz(0.3)
		hop(_nodes[piece], _nodes[piece].position + Vector3(0, 0.9, 0), 0.5, 0.2)
		if not Party.settings.calm:
			_nodes[piece].create_tween().tween_property(_nodes[piece], "rotation:y", _nodes[piece].rotation.y + TAU, 0.6)
		await wait(0.28)
	await wait(0.4)
	Sounds.play(&"stitch")
	Party.finish(&"dress")
	_busy = false
	_show_gown()
	say("Estela", "It's a real gown! Pick the colors, then let me twirl.", &"done")


# --- Styling ----------------------------------------------------------------

func _show_gown() -> void:
	_sewn = true
	middle = Vector3(0, 0.52, 0)
	reach = Vector2(3.9, 3.0)
	pitch = -26.0
	turned = -8.0
	_nodes.clear()
	for child in get_children():
		child.queue_free()
	_hoop = null
	var stand := Node3D.new()
	add_child(stand)
	stand.position.y = -0.3
	var rug := Cutout.circle(1.55, 72, 18, 0.05)
	Felt.add(stand, Cutout.extrude(rug, 0.12), Felt.material(Color("e57b91"), false))
	Cutout.sew(stand, rug, 0.13, Felt.THREAD_COLOR, 0.12, Vector3(0.12, 0.03, 0.035))
	Felt.add(stand, Cutout.extrude(Cutout.circle(1.05, 60, 14, 0.04), 0.16), Felt.patterned(Felt.Pattern.GINGHAM, Color("fff3dc"), Color("f3cf8e"), 5.0))
	Felt.contact_shadow(stand, 1.9)
	_estela = Estela.new()
	add_child(_estela)
	_estela.position.y = -0.14
	_estela.rotation.y = PI * 0.72
	_gown = Gown.new()
	_estela.add_child(_gown)
	_gown.wear(_estela, Party.made)
	stage().frame(0.5)
	changed.emit()
	rebuild.emit()


func _choose(what: String, value: Variant) -> void:
	Party.choose(what, value)
	if _sewn:
		Sounds.play(&"stitch", 1.1)
		_gown.wear(_estela, Party.made)
		rebuild.emit()
	else:
		Sounds.play(&"paper")
		_show_scraps()


func _twirl() -> void:
	_busy = true
	changed.emit()
	Sounds.play(&"boing")
	var from := _estela.rotation.y
	var spin := _estela.create_tween()
	spin.tween_method(func(t: float) -> void:
		_estela.rotation.y = from + t * TAU * 2.0
		_estela.tail_swing = -0.2 * sin(t * PI), 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await spin.finished
	_estela.cheering = true
	Sounds.play(&"chime")
	Controls.buzz(0.5, 0.3)
	var first := not Party.wished(&"twirl")
	Party.grant(&"twirl")
	say("Estela", "Nobody will forget that one. Wish granted!" if first else "Again! Again!", &"done")
	await wait(1.6)
	_estela.cheering = false
	_twirled = true
	_busy = false
	changed.emit()


# --- What the frame shows ---------------------------------------------------

func fill_tray(tray: VBoxContainer) -> void:
	if not _sewn:
		tray.add_child(Kit.choice("sleek", "Slim skirt", "Her tail swings free, so mind the guests", Party.made.skirt == "slim", _choose.bind("skirt", "slim")))
		tray.add_child(Kit.choice("ruffles", "Bell skirt", "Soft on guests, but it needs a wide path", Party.made.skirt == "bell", _choose.bind("skirt", "bell")))
		if not Cloth.compact:
			tray.add_child(Cloth.words("Stripes run down the big scrap and across the small one. Drag a piece onto the cloth, or tap it to turn it.", &"body"))
		return
	tray.add_child(Kit.swatches("Cloth", Gown.CLOTHS, Party.made.cloth, func(i: int) -> void: _choose("cloth", i)))
	tray.add_child(Kit.swatches("Trim", Gown.TRIMS, Party.made.trim, func(i: int) -> void: _choose("trim", i)))
	tray.add_child(Kit.options("Bow", ["Big", "Shoulders", "Sash"], Party.made.bow, func(i: int) -> void: _choose("bow", i)))
	tray.add_child(Kit.options("Crown", ["Flowers", "Tiara", "Tilted"], Party.made.crown, func(i: int) -> void: _choose("crown", i)))


func main_button() -> Array:
	if not _sewn:
		return ["Cut and sew", "dress", not _busy and _laid.size() == _pieces().size()]
	if _twirled:
		return ["That's the gown", "done", not _busy]
	return ["Try a twirl", "play", not _busy]


func main() -> void:
	if not _sewn:
		_cut()
	elif _twirled:
		left.emit()
	else:
		_twirl()


func side_button() -> Array:
	if not _sewn:
		return ["", "", false]
	return ["Twirl", "play", not _busy] if _twirled else ["Recut", "dress", not _busy]


func side() -> void:
	if _twirled:
		_twirl()
	else:
		_show_scraps()


func can_undo() -> bool:
	return not _sewn and not _busy and not _history.is_empty()


func undo() -> void:
	_held = &""
	_laid = _history.pop_back()
	for piece: StringName in _laid:
		_turns[piece] = _laid[piece][3]
	Sounds.play(&"paper", 0.9)
	_arrange()


func hint() -> String:
	if _sewn:
		return "Spin once before the party, mija. We need to know how far that skirt goes."
	_hints += 1
	if _hints == 1:
		return "Look at the stripes on the paper, then at the stripes on the cloth."
	if _hints == 2:
		return "The skirt is the biggest, so find its place first. It only fits on the big scrap."
	# Start from what is already laid if it can still work.
	var plan := CraftRules.finish_layout(StringName(Party.made.skirt), _laid)
	_remember()
	if plan.is_empty():
		_laid.clear()
		plan = CraftRules.finish_layout(StringName(Party.made.skirt))
	for piece in _pieces():
		if not _laid.has(piece):
			_laid[piece] = plan[piece]
			_turns[piece] = plan[piece][3]
			_held = &""
			_arrange()
			return "The %s goes here. Your hands will learn." % NAMES[piece].to_lower()
	return "It's all laid out. Pick up the scissors!"


# --- Pointing ---------------------------------------------------------------

func _spots() -> Dictionary:
	var places := {}
	for piece: StringName in _nodes:
		places[piece] = _nodes[piece].position
	return places


func press(at: Vector2) -> void:
	if _busy or _sewn:
		return
	var piece: Variant = pick(_spots(), at, 0.15)
	if not piece:
		return
	_held = piece
	_from = _laid.get(piece)
	_pressed = at
	_moved = false
	if _from:
		_remember()
		_laid.erase(piece)
	Sounds.play(&"pop")
	_dress_piece(piece, false, 1.0)
	_nodes[piece].position.y = 0.1


func drag(at: Vector2) -> void:
	if _held == &"" or _steering:
		return
	if at.distance_to(_pressed) > 10.0:
		_moved = true
	if not _moved:
		return
	var point := stage().to_table(at, -0.2)
	_nodes[_held].position = Vector3(point.x, 0.12, point.z)
	var spot := _spot_under(point)
	_dress_piece(_held, not spot.is_empty() and CraftRules.problem(_held, spot, _laid) == &"", 1.0)


func release(at: Vector2) -> void:
	if _held == &"" or _steering:
		return
	var piece := _held
	if not _moved:
		_held = &""
		_turn_piece(piece)
		_arrange()
		return
	var spot := _spot_under(stage().to_table(at, -0.2))
	if spot.is_empty() or not _lay(spot):
		_held = &""
		_arrange()


## The spot a piece would snap to if its middle were here, or [] off the cloth.
func _spot_under(point: Vector3) -> Array:
	for scrap in CraftRules.SCRAPS.size():
		var inside := (Vector2(point.x, point.z) - Vector2(CORNERS[scrap].x, CORNERS[scrap].z)) / CELL
		var side := CraftRules.SCRAPS[scrap]
		if Rect2(-0.4, -0.4, side + 0.8, side + 0.8).has_point(inside):
			var size := CraftRules.extent(_held, _turns[_held])
			var corner := Vector2i((inside - Vector2(size) / 2.0).round()).clamp(Vector2i.ZERO, (Vector2i.ONE * side - size).max(Vector2i.ZERO))
			return [scrap, corner.x, corner.y, _turns[_held]]
	return []


# --- Steering ---------------------------------------------------------------

func watch(steering: bool) -> void:
	_steering = steering
	if not steering and _held != &"" and Controls.steers():
		_held = &""
		_arrange()
	_point()


func _point() -> void:
	if not _hoop or _sewn:
		return
	_hoop.visible = _steering and _held == &"" and not _busy
	var piece: StringName = _pieces()[_at]
	_hoop.position = _nodes[piece].position + Vector3(0, 0.02, 0)
	if _held != &"":
		var size := CraftRules.extent(_held, _turns[_held])
		var side := CraftRules.SCRAPS[_cursor[0]]
		_cursor[1] = clampi(_cursor[1], 0, maxi(side - size.x, 0))
		_cursor[2] = clampi(_cursor[2], 0, maxi(side - size.y, 0))
		var spot: Array = _cursor + [_turns[_held]]
		_nodes[_held].position = _center(spot, _held) + Vector3(0, 0.16, 0)
		_dress_piece(_held, CraftRules.problem(_held, spot, _laid) == &"", 1.0)


func move(way: Vector2i) -> bool:
	if _sewn or _busy:
		return false
	if _held == &"":
		var pieces := _pieces()
		var spots := pieces.map(func(piece: StringName) -> Vector2:
			return Vector2(_nodes[piece].position.x, _nodes[piece].position.z))
		var next := nearest(spots, _at, way)
		if next == _at:
			return false
		_at = next
	else:
		var size := CraftRules.extent(_held, _turns[_held])
		var side := CraftRules.SCRAPS[_cursor[0]]
		if way.x > 0 and _cursor[1] + size.x >= side and _cursor[0] == 0:
			_cursor[0] = 1
			_cursor[1] = 0
		elif way.x < 0 and _cursor[1] == 0 and _cursor[0] == 1:
			_cursor[0] = 0
			_cursor[1] = CraftRules.SCRAPS[0]
		else:
			_cursor[1] += way.x
			_cursor[2] += way.y
	Sounds.play(&"move")
	_point()
	return true


func confirm() -> void:
	if _sewn or _busy:
		return
	if _held == &"":
		_held = _pieces()[_at]
		_from = _laid.get(_held)
		if _from:
			_remember()
			_laid.erase(_held)
			_cursor = _from.slice(0, 3)
		Sounds.play(&"pop")
	else:
		_lay(_cursor + [_turns[_held]])
	_point()
	changed.emit()


func turn(way: int) -> void:
	if _sewn or _busy:
		return
	var piece: StringName = _held if _held != &"" else _pieces()[_at]
	if _held == &"" and _laid.has(piece):
		return
	_turn_piece(piece, way)
	_point()


func back() -> bool:
	if _held == &"":
		return false
	_held = &""
	Sounds.play(&"pat", 0.8)
	_arrange()
	_point()
	changed.emit()
	return true


func prompts() -> Array:
	if _sewn or _busy:
		return []
	if _held == &"":
		return [[&"confirm", "Pick up"], [[&"prev", &"next"], "Turn"]]
	return [[&"confirm", "Lay it down"], [[&"prev", &"next"], "Turn"], [&"back", "Put back"]]
