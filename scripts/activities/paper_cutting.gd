extends Activity
## Decorations. Mamá's banner is one sheet folded down the middle and snipped
## three times. Work out which half to cut, then unfold it.

const WIDE := 2.9
const TALL := WIDE / 1.3
const FOLD := Vector3(-1.15, -0.2, 0.1) # The middle of the fold.
const NAMES := {&"diamond": "Diamond", &"circle": "Circle", &"notch": "Notch"}
const PLACES := ["on the fold", "in the middle", "on the open edge"]

var _hung := false
var _busy := false
var _snips: Array = []
var _cut: StringName = &"diamond"
var _paper: ShaderMaterial
var _under: ShaderMaterial
var _hinge: Node3D
var _under_node: Node3D
var _scissors: Node3D
var _ghost: MeshInstance3D
var _ghost_mat: ShaderMaterial
var _spot := Vector2i(1, 1)
var _steering := false
var _pressing := false
var _hints := 0
var _opened := false


func _ready() -> void:
	if Party.has(&"decorations"):
		_snips = Party.made.snips
		_hang()
	else:
		_fold()
		say("Mamá", "One fold, three snips, just like mine. Picture it open before you cut.", &"plain", 9.0)


func heading() -> String:
	return "Mamá's banner"


func _color() -> Color:
	return PartyRoom.PAPERS[Party.made.paper][0]


# --- Cutting ----------------------------------------------------------------

func _fold() -> void:
	for child in get_children():
		child.queue_free()
	_hung = false
	_opened = false
	_snips = []
	sharp = 0.7
	middle = Vector3(-0.15, 0, 0.1)
	reach = Vector2(4.6, 3.7)
	pitch = -64.0
	turned = 0.0
	var mat := Node3D.new()
	mat.position = Vector3(-0.15, -0.29, 0.1)
	add_child(mat)
	var board := Cutout.around([Vector2i.ZERO] as Array[Vector2i], 1.0, 0.0, 0.06)
	for i in board.size():
		board[i] = (board[i] - Vector2.ONE * 0.5) * Vector2(4.5, 3.0)
	Felt.add(mat, Cutout.extrude(board, 0.04), Felt.patterned(Felt.Pattern.GINGHAM, Color("2f7a72"), Color("38877e"), 4.0))
	Cutout.sew(mat, board, 0.045, Felt.THREAD_COLOR, 0.09)
	Felt.contact_shadow(mat, 2.6)
	# The bottom layer lies still. The top one is hinged on the fold.
	_under = _half_material(1, true)
	_under_node = _half(_under, WIDE / 4.0)
	_under_node.position = FOLD
	add_child(_under_node)
	_hinge = Node3D.new()
	_hinge.position = FOLD + Vector3(0, 0.03, 0)
	add_child(_hinge)
	_paper = _half_material(1, false)
	_hinge.add_child(_half(_paper, WIDE / 4.0))
	var fold_line: Array[Transform3D] = []
	for i in 14:
		fold_line.append(Transform3D(Basis(Vector3.UP, PI / 2), FOLD + Vector3(-0.09, -0.02, (i - 6.5) * TALL / 14.0)))
	Felt.stitches(self, fold_line, Vector3(0.09, 0.025, 0.028), Color("fff3dc"))
	_tag("Fold", FOLD + Vector3(-0.42, 0, 0.0))
	_ghost_mat = Guide.ghost()
	_ghost = _half(_ghost_mat, WIDE / 4.0)
	_ghost.position = FOLD + Vector3(0, 0.05, 0)
	add_child(_ghost)
	_scissors = _make_scissors()
	add_child(_scissors)
	_point()
	stage().frame(0.5)
	changed.emit()
	rebuild.emit()


func _tag(text: String, at: Vector3) -> void:
	stage().clear_tags()
	stage().tag(text, at)


func _half_material(part: int, below: bool) -> ShaderMaterial:
	var mat := PartyRoom.paper(_color(), _snips, false)
	mat.set_shader_parameter(&"part", part)
	mat.set_shader_parameter(&"folded", below)
	return mat


func _half(mat: Material, x: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDE / 2.0, TALL)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = mat
	# The hinge is at the fold, so shift the sheet itself instead of the node.
	plane.center_offset = Vector3(x, 0, 0)
	return node


func _make_scissors() -> Node3D:
	var node := Node3D.new()
	var steel := Felt.shiny(Color("cfd3dc"), 0.3)
	for side: int in [-1, 1]:
		var arm := Node3D.new()
		arm.name = "Arm%d" % side
		node.add_child(arm)
		arm.position = Vector3(0.52, 0.05 + 0.02 * side, 0)
		arm.rotation_degrees.y = 14 * side
		Felt.add(arm, Felt.leaf(0.06, 0.62, 0.016), steel, Vector3(0.06, 0, 0), Vector3.ONE, Vector3(0, 0, 90))
		Felt.add(arm, Felt.hoop(0.12, 0.18), Felt.shiny(Color("d2456a")), Vector3(0.36, 0, 0.14 * side), Vector3(1.2, 1, 0.9))
		Felt.add(arm, Felt.pill(0.045, 0.3), Felt.shiny(Color("d2456a")), Vector3(0.14, 0, 0.05 * side), Vector3.ONE, Vector3(0, -30 * side, 90))
	Felt.button(node, Vector3(0.52, 0.09, 0), Vector3.ZERO, 0.055, Color("f3b63f"))
	return node


func _where(spot: Vector2i) -> Vector3:
	return FOLD + Vector3(spot.x * 0.25 * WIDE, 0.06, (0.2 + spot.y * 0.3 - 0.5) * TALL)


func _point() -> void:
	if _hung or not _scissors:
		return
	var ready := not _busy and not _opened and _snips.size() < CraftRules.SNIPS
	_scissors.visible = ready
	_ghost.visible = ready
	_scissors.position = _where(_spot) + Vector3(0.1, 0.08, 0)
	PartyRoom.snip(_ghost_mat, [[String(_cut), _spot.x, _spot.y]])


func _snip() -> void:
	if _busy or _opened or _hung:
		return
	if _snips.size() >= CraftRules.SNIPS:
		Sounds.play(&"no")
		say("Mamá", "That's three snips. Unfold it, or undo one.", &"fix")
		return
	for snip: Array in _snips:
		if snip[1] == _spot.x and snip[2] == _spot.y:
			Sounds.play(&"no")
			say("Mamá", "There's already a hole there.", &"fix")
			return
	_snips.append([String(_cut), _spot.x, _spot.y])
	Sounds.play(&"snip")
	Controls.buzz(0.35)
	if not Party.settings.calm:
		for side: int in [-1, 1]:
			var arm: Node3D = _scissors.get_node("Arm%d" % side)
			var tween := arm.create_tween()
			tween.tween_property(arm, "rotation_degrees:y", 0.0, 0.07)
			tween.tween_property(arm, "rotation_degrees:y", 14.0 * side, 0.16)
	_show_snips()
	_drop_scrap()
	if _snips.size() == CraftRules.SNIPS:
		say("Mamá", "Three snips. Shall we see?")
	rebuild.emit()


func _show_snips() -> void:
	for mat: ShaderMaterial in [_paper, _under]:
		PartyRoom.snip(mat, _snips)
	_point()
	changed.emit()


func _drop_scrap() -> void:
	var bit := Felt.add(self, Cutout.extrude(Cutout.circle(0.13, 4 if _cut == &"diamond" else (3 if _cut == &"notch" else 20)), 0.015),
		Felt.material(_color(), false), _where(_spot))
	var tween := bit.create_tween()
	tween.set_parallel()
	tween.tween_property(bit, "position", _where(_spot) + Vector3(randf_range(-0.3, 0.3), -0.22, 1.5 - _spot.y * 0.4), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(bit, "rotation", Vector3(0, 3.0, 0), 0.7)
	tween.chain().tween_interval(1.5)
	tween.chain().tween_callback(bit.queue_free)


func _unfold() -> void:
	_busy = true
	_point()
	changed.emit()
	Sounds.play(&"paper")
	stage().clear_tags()
	# Slide to the middle while the top half swings open like a page.
	var seconds := 0.01 if Party.settings.calm else 1.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_hinge, "rotation:z", PI, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for node: Node3D in [_hinge, _under_node]:
		tween.tween_property(node, "position:x", -0.15, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(t: float) -> void: _under.set_shader_parameter(&"color", _color().darkened(0.12 * (1.0 - t))), 0.0, 1.0, seconds)
	await tween.finished
	_under.set_shader_parameter(&"folded", false)
	_opened = true
	Party.made.snips = _snips.duplicate(true)
	Party.finish(&"decorations")
	if CraftRules.matches_mamas(_snips):
		var first := not Party.wished(&"pattern")
		Party.grant(&"pattern")
		Sounds.play(&"chime")
		Controls.buzz(0.5, 0.3)
		say("Mamá", "That's my banner! Wish granted!" if first else "Just like mine.", &"done")
	else:
		Sounds.play(&"yum")
		say("Mamá", "Not mine, but I like it. Hang it up, or fold another sheet and try for mine.")
	_busy = false
	changed.emit()
	rebuild.emit()


# --- Hanging ----------------------------------------------------------------

func _hang() -> void:
	for child in get_children():
		child.queue_free()
	stage().clear_tags()
	_hung = true
	_opened = true
	sharp = 0.5
	middle = Vector3(0, 0.55, -0.4)
	reach = Vector2(5.0, 4.0)
	pitch = -28.0
	turned = -18.0
	add_child(PartyRoom.create(Party.made))
	if Party.made.banner == "banner":
		var banner := PartyRoom.banner(Party.made)
		banner.position = Vector3(0.4, 0, -0.4)
		add_child(banner)
		pop(banner)
	stage().frame(0.5)
	changed.emit()
	rebuild.emit()


func _choose(what: String, value: Variant) -> void:
	Party.choose(what, value)
	Sounds.play(&"paper", 1.1)
	if _hung:
		_hang()
	else:
		for mat: ShaderMaterial in [_paper, _under]:
			mat.set_shader_parameter(&"color", _color())
		rebuild.emit()


# --- What the frame shows ---------------------------------------------------

func fill_tray(tray: VBoxContainer) -> void:
	var colors := Kit.swatches("Paper", PartyRoom.PAPERS, Party.made.paper,
		func(i: int) -> void: _choose("paper", i))
	if _hung:
		tray.add_child(Kit.choice("picado", "High garland", "All along the walls, out of the way", Party.made.banner == "garland", _choose.bind("banner", "garland")))
		tray.add_child(Kit.choice("picado", "Long banner", "Hangs in the room and blocks the view", Party.made.banner == "banner", _choose.bind("banner", "banner")))
		tray.add_child(colors)
		return
	var side := 124.0 if Cloth.compact else 176.0
	var pair := Cloth.row(12)
	var hers := Sheet.new(CraftRules.PATTERN, Cloth.color(&"rosa"), side)
	var theirs := Cloth.column(2)
	theirs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	theirs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theirs.add_child(Cloth.label("Hers, open", &"label"))
	theirs.add_child(Cloth.words("%d of 3 snips" % _snips.size(), &"small"))
	pair.add_child(hers)
	pair.add_child(theirs)
	tray.add_child(pair)
	if _opened:
		return
	var tools := Kit.options("Cut a", CraftRules.CUTS.map(func(cut: StringName) -> String: return NAMES[cut]), CraftRules.CUTS.find(_cut),
		func(i: int) -> void: _pick_cut(CraftRules.CUTS[i]))
	tray.add_child(tools)
	if not Cloth.compact:
		tray.add_child(colors)


func _pick_cut(cut: StringName) -> void:
	_cut = cut
	Sounds.play(&"pop")
	_point()
	rebuild.emit()


func main_button() -> Array:
	if _hung:
		return ["That's the look", "done", true]
	if _opened:
		return ["Hang it", "decorations", not _busy]
	return ["Unfold", "decorations", not _busy and _snips.size() == CraftRules.SNIPS]


func main() -> void:
	if _hung:
		left.emit()
	elif _opened:
		_hang()
	else:
		_unfold()


func side_button() -> Array:
	return ["New sheet", "", not _busy] if _opened else ["", "", false]


func side() -> void:
	_fold()


func can_undo() -> bool:
	return not _busy and not _opened and not _snips.is_empty()


func undo() -> void:
	_snips.pop_back()
	Sounds.play(&"paper", 0.9)
	_show_snips()
	rebuild.emit()


func hint() -> String:
	if _hung:
		return "The banner is beautiful, but nobody can see through it. Remember that when you seat us."
	_hints += 1
	if _hints == 1:
		return "Whatever you cut on one side shows up on the other. Hers has one diamond, and it's in the middle."
	if _hints == 2:
		return "Half a diamond on the fold opens into a whole one."
	return "All in the middle row: diamond on the fold, circle in the middle, notch on the open edge."


# --- Pointing and steering --------------------------------------------------

func _aim(at: Vector2) -> bool:
	var spots := {}
	for column in 3:
		for row in 3:
			spots[Vector2i(column, row)] = _where(Vector2i(column, row))
	var spot: Variant = pick(spots, at, 0.13)
	if spot == null:
		return false
	if spot != _spot:
		_spot = spot
		_point()
	return true


func press(at: Vector2) -> void:
	if not _hung and not _opened and not _busy:
		_pressing = _aim(at)


func drag(at: Vector2) -> void:
	if not _hung and not _opened and not _busy:
		_aim(at)


func release(at: Vector2) -> void:
	if _pressing and _aim(at):
		_snip()
	_pressing = false


func move(way: Vector2i) -> bool:
	if _hung or _opened:
		return false
	var next := _spot + way
	if next != next.clamp(Vector2i.ZERO, Vector2i(2, 2)):
		return false
	_spot = next
	Sounds.play(&"move")
	_point()
	return true


func confirm() -> void:
	_snip()


func turn(way: int) -> void:
	if not _hung and not _opened:
		_pick_cut(CraftRules.CUTS[posmod(CraftRules.CUTS.find(_cut) + way, 3)])


func prompts() -> Array:
	if _hung or _opened or _busy:
		return []
	return [[&"confirm", "Snip a %s %s" % [NAMES[_cut].to_lower(), PLACES[_spot.x]]], [[&"prev", &"next"], "Change shape"]]


## The dashed outline of the next snip.
class Guide:
	static func ghost() -> ShaderMaterial:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/snip_guide.gdshader")
		return mat


## A small flat drawing of an open sheet, for Mamá's pattern card.
class Sheet extends Control:
	var _cuts: Array
	var _felt: Color

	func _init(cuts: Array, felt: Color, wide: float) -> void:
		_cuts = cuts
		_felt = felt
		custom_minimum_size = Vector2(wide, wide / 1.3)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tall := size.x / 1.3
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, tall)), _felt)
		var hole := Cloth.color(&"milk")
		for cut: Array in _cuts:
			for side: int in [-1, 1]:
				var at := Vector2(size.x / 2.0 + side * cut[1] * 0.25 * size.x, (0.2 + cut[2] * 0.3) * tall)
				match cut[0]:
					"diamond":
						draw_colored_polygon(PackedVector2Array([at + Vector2(0, -0.145) * tall, at + Vector2(0.115, 0) * tall,
							at + Vector2(0, 0.145) * tall, at + Vector2(-0.115, 0) * tall]), hole)
					"circle":
						draw_circle(at, 0.088 * tall, hole, true, -1.0, true)
					"notch":
						draw_colored_polygon(PackedVector2Array([at + Vector2(-0.15 * side, 0) * tall, at + Vector2(0, -0.1125) * tall,
							at + Vector2(0, 0.1125) * tall]), hole)
		var middle := size.x / 2.0
		for i in 12:
			draw_line(Vector2(middle, (i + 0.2) * tall / 12.0), Vector2(middle, (i + 0.7) * tall / 12.0), Color(hole, 0.45), 1.5)
