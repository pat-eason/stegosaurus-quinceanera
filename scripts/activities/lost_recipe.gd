extends Activity
## Food. Abuela lost her recipe but remembers the taste. The stained card gives
## some of it away, and her face at each spoonful gives away the rest.

const SHELF: Array[Vector3] = [Vector3(-2.1, 0, -0.55), Vector3(-1.3, 0, -0.55), Vector3(-0.5, 0, -0.55),
	Vector3(-2.1, 0, 0.35), Vector3(-1.3, 0, 0.35), Vector3(-0.5, 0, 0.35)]
const STEPS: Array[Vector3] = [Vector3(-1.85, 0, 1.55), Vector3(-0.85, 0, 1.55), Vector3(0.15, 0, 1.55), Vector3(1.15, 0, 1.55)]
const CHAIR := Vector3(1.45, -0.22, -0.35)
const NAMES := {&"flour": "Flour", &"eggs": "Eggs", &"milk": "Milk", &"cinnamon": "Cinnamon", &"hot_sauce": "Hot sauce",
	&"button": "A button", &"tortilla": "Tortillas", &"beans": "Beans", &"cheese": "Cheese", &"salsa": "Salsa", &"frosting": "Frosting"}
## What can still be read on the card. Empty lines are under the coffee stains.
const CARD := {
	&"cake": ["", "Crack, crack, crack!", "", "Last, the warm stick from the tin"],
	&"tacos": ["Something round and warm first", "", "Then the one that melts", ""],
}
const FACES := {&"right": "Just right", &"moment": "Wrong moment", &"stranger": "Not in it"}
const ICONS := {&"right": "done", &"moment": "undo", &"stranger": "mishap"}

var _cooked := false
var _busy := false
var _order: Array[StringName] = []
var _nodes := {}
var _abuela: Guest
var _tags := {}
var _faces: Array[StringName] = []
var _tastings: Array = []
var _hoop: Node3D
var _steering := false
var _at := 0
var _held: StringName = &""
var _pressed := Vector2.ZERO
var _moved := false
var _hints := 0
var _dishes: Array[Node3D] = []


func _ready() -> void:
	sharp = 0.5
	middle = Vector3(-0.3, 0.12, 0.45)
	reach = Vector2(5.4, 4.5)
	pitch = -44.0
	turned = -6.0
	if Party.has(&"food"):
		_serve_up()
	else:
		_lay_table()
		say("Abuela", "The card got coffee on it. Put four things in order and I'll tell you if it tastes like home.", &"plain", 9.0)


func _dish() -> StringName:
	return StringName(Party.made.dish)


func heading() -> String:
	return "The lost recipe"


func _clear() -> void:
	for child in get_children():
		child.queue_free()
	_nodes.clear()
	_tags.clear()
	_dishes.clear()
	stage().clear_tags()


func _lay_table() -> void:
	_clear()
	_cooked = false
	_order.clear()
	_faces.clear()
	var cloth := Cutout.around([Vector2i.ZERO] as Array[Vector2i], 1.0, 0.0, 0.1)
	for i in cloth.size():
		cloth[i] = (cloth[i] - Vector2.ONE * 0.5) * Vector2(5.1, 2.0)
	var mat := Node3D.new()
	mat.position = Vector3(-0.35, -0.29, -0.1)
	add_child(mat)
	Felt.add(mat, Cutout.extrude(cloth, 0.05), Felt.patterned(Felt.Pattern.GINGHAM, Color("fff3dc"), Color("8fc7bf"), 3.0))
	Cutout.sew(mat, cloth, 0.06, Color("b91d62"), 0.1)
	for i in 4:
		var plate := Node3D.new()
		plate.position = STEPS[i] + Vector3(0, -0.29, 0)
		add_child(plate)
		Felt.add(plate, Cutout.extrude(Cutout.circle(0.43, 44, 12, 0.02), 0.05), Felt.material([Color("e57b91"), Color("f3b63f"), Color("7cc7bd"), Color("a886cc")][i], false))
		Felt.add(plate, Cutout.extrude(Cutout.circle(0.32), 0.065), Felt.material(Color("fff3dc"), false))
		var number := Label3D.new()
		number.text = str(i + 1)
		number.font = Cloth.PUFF
		number.font_size = 96
		number.pixel_size = 0.0034
		number.outline_size = 0
		number.modulate = Color("c98f3c")
		number.position.y = 0.075
		number.rotation_degrees.x = -90
		plate.add_child(number)
		Felt.contact_shadow(plate, 0.55)
	for item: StringName in CraftRules.PANTRY[_dish()]:
		var node := Node3D.new()
		node.add_child(Pantry.make(item))
		Felt.contact_shadow(node, 0.34)
		add_child(node)
		_nodes[item] = node
	_abuela = Guest.create(&"abuela")
	add_child(_abuela)
	_abuela.position = CHAIR
	_abuela.scale = Vector3.ONE * 1.35
	_abuela.rotation.y = PI * 0.93
	_hoop = make_hoop(0.4)
	_arrange(false)
	changed.emit()
	rebuild.emit()


func _home(item: StringName) -> Vector3:
	var step := _order.find(item)
	if step >= 0:
		return STEPS[step] + Vector3(0, -0.22, 0)
	return SHELF[CraftRules.PANTRY[_dish()].find(item)] + Vector3(0, -0.23, 0)


func _arrange(moving := true) -> void:
	for item: StringName in _nodes:
		if item == _held:
			continue
		if moving and not _nodes[item].position.is_equal_approx(_home(item)):
			hop(_nodes[item], _home(item), 0.35, 0.45)
		else:
			_nodes[item].position = _home(item)
	changed.emit()


func _wipe_faces() -> void:
	_faces.clear()
	for tag: FeltPatch in _tags.values():
		stage().untag(tag)
	_tags.clear()


## Puts something in the next free step, or takes it back out.
func _toggle(item: StringName) -> void:
	if _busy:
		return
	_wipe_faces()
	if item in _order:
		_order[_order.find(item)] = &""
		while not _order.is_empty() and _order[-1] == &"":
			_order.pop_back()
	else:
		var free := _order.find(&"")
		if free >= 0:
			_order[free] = item
		elif _order.size() < 4:
			_order.append(item)
		else:
			Sounds.play(&"no")
			say("Abuela", "Four things, no more. Take one out first.", &"fix")
			return
	Sounds.play(&"pop", randf_range(0.95, 1.1))
	Controls.buzz(0.2)
	_arrange()


## Puts something in a certain step, swapping with whatever was there.
func _put(item: StringName, step: int) -> void:
	_wipe_faces()
	var was := _order.find(item)
	while _order.size() <= step:
		_order.append(&"")
	var other := _order[step]
	if was >= 0:
		_order[was] = other
	_order[step] = item
	while _order[-1] == &"":
		_order.pop_back()
	Sounds.play(&"pop")
	_arrange()


func _full() -> bool:
	return _order.size() == 4 and not (&"" in _order)


func _taste() -> void:
	_busy = true
	_wipe_faces()
	changed.emit()
	var faces := CraftRules.taste(_dish(), _order)
	for i in 4:
		var node: Node3D = _nodes[_order[i]]
		pop(node, 0.2)
		_abuela.look_at_point(node.global_position + Vector3(0, 0.3, 0))
		await wait(0.45)
		match faces[i]:
			&"right": # Wide eyes, and a happy bounce.
				_abuela.boing(4.0)
				Sounds.play(&"yum", 1.0 + i * 0.08)
			&"moment": # A puzzled tilt of the head.
				_abuela.create_tween().tween_property(_abuela, "rotation:z", 0.2, 0.2)
				Sounds.play(&"hmm")
			&"stranger": # A long, slow chew.
				_abuela.sulking = true
				Sounds.play(&"eww")
		_tags[i] = stage().tag(FACES[faces[i]], STEPS[i] + Vector3(0, 0.5, 0), {&"right": &"jade", &"moment": &"marigold", &"stranger": &"tomato"}[faces[i]])
		Controls.buzz(0.25)
		await wait(0.65)
		_abuela.sulking = false
		_abuela.create_tween().tween_property(_abuela, "rotation:z", 0.0, 0.2)
	_faces = faces
	_tastings.append([_order.duplicate(), faces.duplicate()])
	_busy = false
	if faces.all(func(face: StringName) -> bool: return face == &"right"):
		Party.grant(&"recipe")
		Sounds.play(&"chime")
		_abuela.dancing = true
		say("Abuela", "That's it. That's my mother's kitchen. Wish granted!", &"done")
	else:
		var close := faces.count(&"right")
		say("Abuela", ["Interesting. We don't have to tell anyone.", "One of those took me back.", "Closer, mija. Two of those are home.",
			"Ay, so close I could cry."][mini(close, 3)])
	rebuild.emit()
	changed.emit()


# --- Dressing the dish ------------------------------------------------------

func _serve_up() -> void:
	_clear()
	_cooked = true
	middle = Vector3(0, 0.4, 0)
	reach = Vector2(3.4, 2.7)
	pitch = -30.0
	Cake.icing_choice = Party.made.icing
	Cake.topper_choice = Party.made.topper
	var kinds: Array[StringName] = [&"cake"]
	if _dish() == &"tacos":
		kinds.append(&"tacos")
	for i in kinds.size():
		var guest: Guest = Guest.create(&"cake") if kinds[i] == &"cake" else TacoGuest.new()
		add_child(guest)
		guest.position = Vector3((i - (kinds.size() - 1) / 2.0) * 1.15, -0.29, 0)
		guest.scale = Vector3.ONE * (1.6 if kinds.size() == 1 else 1.25)
		guest.rotation.y = PI
		guest.boing(3.0)
		_dishes.append(guest)
	stage().frame(0.5)
	changed.emit()
	rebuild.emit()


func _choose(what: String, value: Variant) -> void:
	Party.choose(what, value)
	Sounds.play(&"pat")
	if _cooked:
		_serve_up()
	else:
		_tastings.clear()
		_hints = 0
		_lay_table()


# --- What the frame shows ---------------------------------------------------

func fill_tray(tray: VBoxContainer) -> void:
	if _cooked:
		tray.add_child(Kit.swatches("Icing", Cake.ICINGS.map(func(colors: Array) -> Color: return colors[0]), Party.made.icing,
			func(i: int) -> void: _choose("icing", i)))
		tray.add_child(Kit.options("Topper", ["XV", "Heart", "Plates"], Party.made.topper, func(i: int) -> void: _choose("topper", i)))
		if _dish() == &"tacos":
			tray.add_child(Cloth.words("Tío is still baking his cake. The tacos get a table of their own.", &"body"))
		return
	var dishes := Cloth.row(12)
	for spec: Array in [["cake", "Tres leches"], ["tacos", "Tacos"]]:
		var button := FeltButton.make(spec[1], &"petal", "", &"", &"small" if Cloth.compact else &"label")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.chosen = Party.made.dish == spec[0]
		button.pressed.connect(_choose.bind("dish", spec[0]))
		dishes.add_child(button)
	tray.add_child(dishes)
	var card := FeltPatch.new(&"tissue")
	card.stitch = &"baste"
	card.lift = 2.0
	card.corner = 10.0
	card.padding = Vector4(16, 8, 14, 10)
	var lines := Cloth.column(2 if Cloth.compact else 7)
	for i in 4:
		var row := Cloth.row(8)
		row.add_child(Cloth.label("%d." % (i + 1), &"label", Cloth.color(&"rosa")))
		var clue: String = CARD[_dish()][i]
		if clue != "":
			row.add_child(Cloth.words(clue, &"small" if Cloth.compact else &"body"))
		else:
			row.add_child(Stain.new(i))
		lines.add_child(row)
	card.fill(lines)
	tray.add_child(card)
	if _tastings.is_empty():
		if not Cloth.compact:
			tray.add_child(Cloth.words("Two of the six don't belong at all.", &"body"))
		return
	tray.add_child(Cloth.label("Last tastings", &"label"))
	for tasting: Array in _tastings.slice(-1 if Cloth.compact else -3):
		var row := Cloth.row(6)
		for i in 4:
			var cell := Cloth.column(0)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var mark := Cloth.icon(ICONS[tasting[1][i]], 22)
			mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.add_child(mark)
			var item := Cloth.label(NAMES[tasting[0][i]], &"small")
			item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			item.clip_text = true
			cell.add_child(item)
			row.add_child(cell)
		tray.add_child(row)


func _perfect() -> bool:
	return _faces.size() == 4 and _faces.all(func(face: StringName) -> bool: return face == &"right")


func main_button() -> Array:
	if _cooked:
		return ["That's the food", "done", true]
	if _perfect():
		return ["Serve it", "food", not _busy]
	return ["Let Abuela taste", "food", _full() and not _busy]


func main() -> void:
	if _cooked:
		left.emit()
	elif _perfect():
		_serve()
	else:
		_taste()


## Any dish can be served, but only the right one grants the wish.
func side_button() -> Array:
	if _cooked:
		return ["Recook", "undo", true]
	return ["Serve anyway", "", not _busy] if not _tastings.is_empty() and not _perfect() else ["", "", false]


func side() -> void:
	if _cooked:
		_tastings.clear()
		middle = Vector3(-0.3, 0.12, 0.45)
		reach = Vector2(5.4, 4.5)
		pitch = -44.0
		_lay_table()
		stage().frame(0.4)
	else:
		_serve()


func _serve() -> void:
	Party.finish(&"food")
	_serve_up()
	say("Tío", "I'll bake it tall. Very tall. How should it look?", &"done")


func can_undo() -> bool:
	return not _cooked and not _busy and not _order.is_empty()


func undo() -> void:
	_wipe_faces()
	_order.pop_back()
	while not _order.is_empty() and _order[-1] == &"":
		_order.pop_back()
	Sounds.play(&"pat", 0.9)
	_arrange()


func hint() -> String:
	if _cooked:
		return "Tío will cry whichever one you choose."
	_hints += 1
	var recipe: Array = CraftRules.RECIPES[_dish()]
	if _hints == 1:
		return "I remember it started with %s." % NAMES[recipe[0]].to_lower()
	if _hints == 2:
		return "And %s went in third. Yes. Third." % NAMES[recipe[2]].to_lower()
	return "%s, %s, %s, %s. There, it came back to me." % recipe.map(func(item: StringName) -> String: return NAMES[item])


# --- Pointing ---------------------------------------------------------------

func _places() -> Dictionary:
	var places := {}
	for item: StringName in _nodes:
		places[item] = _nodes[item].position + Vector3(0, 0.25, 0)
	return places


func press(at: Vector2) -> void:
	if _busy or _cooked:
		return
	var item: Variant = pick(_places(), at, 0.11)
	if item:
		_held = item
		_pressed = at
		_moved = false


func drag(at: Vector2) -> void:
	if _held == &"":
		return
	_moved = _moved or at.distance_to(_pressed) > 10.0
	if _moved:
		var point := stage().to_table(at, 0.1)
		_nodes[_held].position = Vector3(point.x, 0.12, point.z)


func release(at: Vector2) -> void:
	if _held == &"":
		return
	var item := _held
	_held = &""
	if not _moved:
		_toggle(item)
		return
	var steps := {}
	for i in 4:
		steps[i] = STEPS[i]
	var step: Variant = pick(steps, at, 0.16)
	if step != null:
		_put(item, step)
	else:
		if item in _order:
			_toggle(item)
		_arrange()


# --- Steering ---------------------------------------------------------------

## The shelf comes first in this list, then the four steps.
func _stops() -> Array:
	return (SHELF + STEPS).map(func(at: Vector3) -> Vector2: return Vector2(at.x, at.z))


func watch(steering: bool) -> void:
	_steering = steering
	_point()


func _point() -> void:
	if not _hoop or _cooked:
		return
	_hoop.visible = _steering and not _cooked
	_hoop.position = (SHELF + STEPS)[_at] + Vector3(0, -0.22, 0)


func move(way: Vector2i) -> bool:
	if _cooked:
		return false
	var next := nearest(_stops(), _at, way)
	if next == _at:
		return false
	_at = next
	Sounds.play(&"move")
	_point()
	return true


func _under() -> StringName:
	if _at < SHELF.size():
		return CraftRules.PANTRY[_dish()][_at]
	return _order[_at - SHELF.size()] if _at - SHELF.size() < _order.size() else &""


func confirm() -> void:
	if not _cooked and _under() != &"":
		_toggle(_under())


## Shoulders move something earlier or later in the order.
func turn(way: int) -> void:
	var item := _under()
	if _busy or _cooked or not item in _order:
		return
	var to := _order.find(item) + way
	if to >= 0 and to < 4:
		_put(item, to)
		_at = SHELF.size() + to
		_point()


func prompts() -> Array:
	if _cooked or _busy:
		return []
	var item := _under()
	var list := []
	if item != &"":
		list.append([&"confirm", ("Take out %s" if item in _order else "Add %s") % NAMES[item].to_lower()])
	if item in _order:
		list.append([[&"prev", &"next"], "Move"])
	return list


## A coffee stain over a line of the card.
class Stain extends Control:
	var _seed := 0

	func _init(which: int) -> void:
		_seed = which
		custom_minimum_size = Vector2(120, 24)
		size_flags_horizontal = SIZE_EXPAND_FILL
		mouse_filter = MOUSE_FILTER_IGNORE
		tooltip_text = "Under a coffee stain"

	func _draw() -> void:
		var brown := Color("7a4a2b")
		for i in 9:
			var x := size.x * (0.04 + 0.1 * i)
			var y := size.y * (0.5 + 0.18 * sin(i * 2.3 + _seed))
			draw_line(Vector2(x, y - 4), Vector2(x + size.x * 0.05, y + 4), Color(brown, 0.35), 2.5, true)
		var spot := Vector2(size.x * (0.38 + 0.1 * _seed), size.y / 2.0)
		draw_circle(spot, 20.0, Color(brown, 0.55), true, -1.0, true)
		draw_arc(spot, 20.0, 0.0, TAU, 40, Color(brown, 0.8), 3.0, true)
		draw_circle(spot + Vector2(34, 5), 7.0, Color(brown, 0.5), true, -1.0, true)
