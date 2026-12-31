extends Activity
## Location. A pop-up room whose furniture keeps falling in Estela's way. Each
## tab moves two things at once. Then choose the place, paper and floor.

## Where each thing stands when it's clear, and where it lands when it isn't:
## position, then turn in degrees.
const PLACES := {
	&"window_wall": [Vector3(-0.5, 0, -1.93), Vector3.ZERO, Vector3(-0.5, 0.02, -1.75), Vector3(84, 0, 0)],
	&"china_cabinet": [Vector3(-1.93, 0, -0.75), Vector3(0, 90, 0), Vector3(-1.35, 0.02, -0.6), Vector3(84, 90, 0)],
	&"sofa": [Vector3(-1.93, 0, 0.95), Vector3(0, 90, 0), Vector3(-0.9, 0.0, 0.75), Vector3(0, 68, 0)],
	&"lamp": [Vector3(1.55, 0, 1.4), Vector3(0, -20, 0), Vector3(0.85, 0.12, 1.55), Vector3(0, 0, 84)],
}
const NAMES := {&"window_wall": "window", &"china_cabinet": "china cabinet", &"sofa": "sofa", &"lamp": "lamp"}
const TABS := {
	&"window": [Vector3(-2.75, 0, -1.3), Vector3.LEFT, "Window tab"],
	&"rug": [Vector3(-2.75, 0, 0.9), Vector3.LEFT, "Rug tab"],
	&"corner": [Vector3(1.4, 0, 2.7), Vector3.BACK, "Corner tab"],
}
const START := Vector3(-0.5, 0, 3.1)

var _room: PartyRoom
var _estela: Estela
var _items := {}
var _tabs := {}
var _hoop: Node3D
var _at: StringName = &"rug"
var _steering := false
var _busy := false
var _history: Array = []
var _hints := 0


func _init() -> void:
	middle = Vector3(-0.3, 0.1, 0.45)
	reach = Vector2(6.3, 5.7)
	sharp = 0.5


func _ready() -> void:
	_estela = dressed_estela()
	_hoop = make_hoop(0.42)
	if Party.has(&"location"):
		_show_room()
		return
	_show_room()
	_estela.position = START
	_estela.rotation.y = 0.0
	for item in CraftRules.ITEMS:
		var node := Node3D.new()
		node.add_child(SetPiece.make(item))
		add_child(node)
		_items[item] = node
	for tab: StringName in TABS:
		_tabs[tab] = _make_tab(tab)
		stage().tag(TABS[tab][2], TABS[tab][0] + Vector3(0, 0.55, 0))
	_settle(false)
	say("Estela", "The set keeps falling over! Pull the tabs to clear me a path up the gold carpet.", &"plain", 9.0)


func _done() -> bool:
	return Party.has(&"location")


func _show_room() -> void:
	if _room:
		_room.queue_free()
	_room = PartyRoom.create(Party.made, not _done())
	add_child(_room)
	if _done():
		_estela.position = PlaySet.tile_center(RoomRules.TWIRL)
		_estela.rotation.y = PI * 0.8


func _make_tab(tab: StringName) -> Node3D:
	var out: Vector3 = TABS[tab][1]
	var node := Node3D.new()
	add_child(node)
	node.rotation.y = atan2(out.x, out.z)
	var card := Cutout.around([Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i], 0.6, 0.02, 0.2)
	var strip := Node3D.new()
	strip.position = Vector3(-0.3, -0.27, -0.75)
	node.add_child(strip)
	Felt.add(strip, Cutout.extrude(card, 0.07), Felt.patterned(Felt.Pattern.STRIPES, Color("f8ecd6"), Color("f3b63f"), 5.0))
	Cutout.sew(strip, card, 0.075, Color("b91d62"), 0.07)
	Felt.button(node, Vector3(0, -0.17, 0.12), Vector3.ZERO, 0.17, Color("d63f4c"))
	return node


## Moves everything to where the tabs say it should be.
func _settle(moving := true) -> void:
	var blocked := CraftRules.in_the_way(Party.made.flaps)
	for item: StringName in _items:
		var node: Node3D = _items[item]
		var place: Array = PLACES[item]
		var first := 2 if item in blocked else 0
		var to: Vector3 = place[first]
		var turn := Quaternion.from_euler(place[first + 1] * PI / 180.0)
		if node.position.is_equal_approx(to):
			continue
		if not moving:
			node.position = to
			node.quaternion = turn
			continue
		hop(node, to, 0.5, 0.45)
		var from := node.quaternion
		node.create_tween().tween_method(func(t: float) -> void: node.quaternion = from.slerp(turn, t), 0.0, 1.0, 0.75) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for tab: StringName in _tabs:
		var out := 0.38 if String(tab) in Party.made.flaps else 0.0
		var to: Vector3 = TABS[tab][0] + TABS[tab][1] * out
		if moving:
			_tabs[tab].create_tween().tween_property(_tabs[tab], "position", to, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_tabs[tab].position = to
	changed.emit()


func _pull(tab: StringName) -> void:
	if _busy or _done():
		return
	_history.append(Party.made.flaps.duplicate())
	if String(tab) in Party.made.flaps:
		Party.made.flaps.erase(String(tab))
	else:
		Party.made.flaps.append(String(tab))
	Party.save()
	Sounds.play(&"paper")
	Controls.buzz(0.3)
	_settle()
	rebuild.emit()
	await wait(0.35)
	Sounds.play(&"boing", 1.1)


func _walk_in() -> void:
	_busy = true
	changed.emit()
	var blocked := CraftRules.in_the_way(Party.made.flaps)
	var stop := PlaySet.tile_center(RoomRules.TWIRL).z
	var hit: StringName = &""
	for item: StringName in blocked:
		var front: float = {&"window_wall": 0.35, &"china_cabinet": 0.75, &"sofa": 1.6, &"lamp": 2.35}[item]
		if front > stop:
			stop = front
			hit = item
	var walk := _estela.create_tween()
	walk.tween_property(_estela, "position:z", stop, 0.62 * (START.z - stop))
	await walk.finished
	if hit != &"":
		Sounds.play(&"bonk")
		Controls.buzz(0.7, 0.2)
		pop(_items[hit], 0.2)
		say("Estela", "Oof. The %s is in the way." % NAMES[hit], &"fix")
		await wait(1.0)
		_estela.create_tween().tween_property(_estela, "position", START, 1.0)
		await wait(1.0)
		_busy = false
		changed.emit()
		return
	Sounds.play(&"chime")
	_estela.cheering = true
	await wait(1.4)
	_estela.cheering = false
	for node: Node3D in _items.values():
		node.queue_free()
	_items.clear()
	for node: Node3D in _tabs.values():
		node.queue_free()
	_tabs.clear()
	stage().clear_tags()
	_hoop.visible = false
	Party.finish(&"location")
	_busy = false
	_history.clear()
	_show_room()
	rebuild.emit()
	say("Estela", "It stands up! Now make it look like us.", &"done")


# --- Choosing the look ------------------------------------------------------

func _choose(what: String, value: Variant) -> void:
	Party.choose(what, value)
	Sounds.play(&"fold")
	_show_room()
	rebuild.emit()


func heading() -> String:
	return "The pop-up set"


func fill_tray(tray: VBoxContainer) -> void:
	if not _done():
		tray.add_child(Cloth.words("Each tab moves two things. Get all four standing clear of the gold carpet.", &"body"))
		var blocked := CraftRules.in_the_way(Party.made.flaps)
		for item in CraftRules.ITEMS:
			var row := Cloth.row(10)
			row.add_child(Cloth.icon(item, 34 if Cloth.compact else 46))
			row.add_child(Cloth.label(NAMES[item].left(1).to_upper() + NAMES[item].substr(1), &"label"))
			var state := Cloth.label("in the way" if item in blocked else "clear", &"small")
			state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(state)
			row.add_child(Cloth.icon("mishap" if item in blocked else "done", 26))
			tray.add_child(row)
		return
	tray.add_child(Kit.choice("salon", "Living room", "Four walls and everybody's shoes", Party.made.set == "room", _choose.bind("set", "room")))
	tray.add_child(Kit.choice("garden", "Patio", "A fountain in the middle", Party.made.set == "patio", _choose.bind("set", "patio")))
	if Party.made.set == "room":
		tray.add_child(Kit.swatches("Wallpaper", PartyRoom.WALLS.map(func(cloth: Array) -> Color: return cloth[0]),
			Party.made.walls, func(i: int) -> void: _choose("walls", i)))
	tray.add_child(Kit.swatches("Floor", PartyRoom.FLOORS.map(func(cloth: Array) -> Color: return cloth[0]),
		Party.made.floor, func(i: int) -> void: _choose("floor", i)))


func main_button() -> Array:
	return ["That's the place", "done", true] if _done() else ["Walk in", "play", not _busy]


func main() -> void:
	if _done():
		left.emit()
	elif not _busy:
		_walk_in()


func can_undo() -> bool:
	return not _busy and not _history.is_empty()


func undo() -> void:
	Party.made.flaps = _history.pop_back()
	Party.save()
	Sounds.play(&"paper", 0.9)
	_settle()
	rebuild.emit()


func hint() -> String:
	if _done():
		return "Outside there is a fountain to seat people around. Inside, there is my sofa."
	_hints += 1
	if _hints == 1:
		return "Pulling the same tab twice only puts things back, mija."
	if _hints == 2:
		return "Only the corner tab moves the lamp, and only the window tab moves the window."
	return "Every tab, pulled out once. That's how your mamá did it."


# --- Pointing and steering --------------------------------------------------

func _tab_places() -> Dictionary:
	var places := {}
	for tab: StringName in _tabs:
		places[tab] = _tabs[tab].position
	return places


func press(at: Vector2) -> void:
	var tab: Variant = pick(_tab_places(), at, 0.12)
	if tab:
		_pull(tab)


func watch(steering: bool) -> void:
	_steering = steering and not _tabs.is_empty()
	_point()


func _point() -> void:
	_hoop.visible = _steering and not _tabs.is_empty()
	if not _hoop.visible:
		return
	_hoop.position = TABS[_at][0] + TABS[_at][1] * 0.1
	# Show what the tab is tied to.
	for item: StringName in CraftRules.TABS[_at]:
		pop(_items[item], 0.1)


func move(way: Vector2i) -> bool:
	if _tabs.is_empty():
		return false
	var keys := _tabs.keys()
	var spots := keys.map(func(tab: StringName) -> Vector2:
		return Vector2(TABS[tab][0].x, TABS[tab][0].z))
	var next := nearest(spots, keys.find(_at), way)
	if keys[next] == _at:
		return false
	_at = keys[next]
	Sounds.play(&"move")
	_point()
	return true


func confirm() -> void:
	if not _tabs.is_empty():
		_pull(_at)


func prompts() -> Array:
	return [] if _tabs.is_empty() else [[&"confirm", "Pull or push the tab"]]
