class_name BigDay
extends Activity
## Seat everyone, then watch the party act it out. When something goes wrong the
## player can stop right there and move a guest. A clean run is the real party.

enum State { PLANNING, PLAYING, TROUBLE, PARTY }

const START := Vector3(-0.5, 0, 3.3)
## Where she waits, facing the player, while everyone is seated.
const HOME := Vector3(1.25, -0.29, 2.85)
const NAMES := {&"cake": "Cake", &"cousins": "Cousins", &"abuela": "Abuela", &"tio": "Tío", &"tacos": "Tacos", &"banner": "Banner"}
## Who tells it, and what they say.
const LINES := {
	&"snoring": ["Abuela", "He is snoring in my ear. In my EAR."],
	&"tio_far": ["Tío", "I can't admire my cake from all the way over here."],
	&"tio_tacos": ["Tío", "I only meant to try one taco. There are no tacos now."],
	&"cousins_hungry": ["Cousins", "WE ARE SO HUNGRY."],
	&"cake_eaten": ["Cousins", "We saw the cake. There is no more cake."],
	&"cousins_loose": ["Abuela", "Who is watching the cousins? Nobody is watching the cousins!"],
	&"skirt_stuck": ["Estela", "My skirt is stuck! It needs more room beside the carpet."],
	&"cake_flies": ["Tío", "My cake! She hit it with her tail!"],
	&"tacos_fly": ["Cousins", "It's raining tacos!"],
	&"cousins_bonked": ["Cousins", "Again! Do it again!"],
	&"abuela_bonked": ["Abuela", "Mija. Your tail."],
	&"abuela_cannot_see": ["Abuela", "I couldn't see the twirl. I hopped and everything."],
}
const TITLES := {
	&"snoring": "The snore", &"tio_far": "So far from cake", &"tio_tacos": "One taco", &"cousins_hungry": "Hungry",
	&"cake_eaten": "No more cake", &"cousins_loose": "On the loose", &"skirt_stuck": "Stuck", &"cake_flies": "Flying cake",
	&"tacos_fly": "Taco rain", &"cousins_bonked": "Again!", &"abuela_bonked": "Mija", &"abuela_cannot_see": "Hop, Abuela",
}
## What each disaster is about, so stopping puts the highlight on it.
const CAUSE := {
	&"snoring": &"tio", &"tio_far": &"tio", &"tio_tacos": &"tio", &"cousins_hungry": &"cousins", &"cake_eaten": &"cousins",
	&"cousins_loose": &"cousins", &"cake_flies": &"cake", &"tacos_fly": &"tacos", &"cousins_bonked": &"cousins",
	&"abuela_bonked": &"abuela", &"abuela_cannot_see": &"abuela",
}
const WANTS := {
	&"cake": "Only fits against a wall", &"cousins": "Mustn't see the cake. Sit beside Abuela",
	&"abuela": "Needs a clear, straight view of the twirl", &"tio": "Beside his cake, but he snores",
	&"tacos": "Cousins beside them, Tío not", &"banner": "Blocks the view across it",
}

var rules: BigDayRules
## Piece to tile, or for the banner to [tile, side].
var plan := {}
var state := State.PLANNING

var _guests := {}
var _estela: Estela
var _history: Array[Dictionary] = []
var _found: Array[StringName] = []
var _seen: Array[StringName] = []
var _now: StringName = &""
## Goes up when a performance is stopped, so anything still waiting gives up.
var _take := 0
var _tweens: Array[Tween] = []
var _carry_on := false
var _tile: MeshInstance3D
var _confetti: CPUParticles3D
var _hints := 0
var _hint_for: Array[StringName] = []

var _held: StringName = &""
var _pressed := Vector2.ZERO
var _moved := false
var _side := 0
var _steering := false
## Column -1 is the waiting line, where the row is a place in it.
var _at := Vector2i(-1, 0)
var _hoop: Node3D


func _ready() -> void:
	sharp = 0.42
	middle = Vector3(-0.6, 0.12, 0.2)
	reach = Vector2(6.5, 5.2)
	pitch = -43.0
	turned = -7.0
	Cake.icing_choice = Party.made.icing
	Cake.topper_choice = Party.made.topper
	rules = BigDayRules.from(Party.made)
	add_child(PartyRoom.create(Party.made))
	_estela = dressed_estela()
	_estela.position = HOME
	_estela.rotation.y = PI * 0.86
	for piece in rules.pieces():
		var node: Node3D
		if piece == &"banner":
			node = PartyRoom.banner(Party.made)
		else:
			node = TacoGuest.new() if piece == &"tacos" else Guest.create(piece)
			node.rotation.y = PI
		add_child(node)
		_guests[piece] = node
	for piece: String in Party.made.seats:
		var seat: Array = Party.made.seats[piece]
		if not _guests.has(StringName(piece)):
			continue
		var tile := Vector2i(int(seat[0]), int(seat[1]))
		plan[StringName(piece)] = [tile, int(seat[2])] if seat.size() > 2 else tile
	_tile = Felt.add(self, Felt.box(Vector3(0.94, 0.02, 0.94)), _tile_paint())
	_tile.visible = false
	_hoop = make_hoop(0.46)
	_build_confetti()
	_arrange(false)
	_say_plan()


func _say_plan() -> void:
	if plan.is_empty():
		say("Estela", "Everybody's here! I walk up the carpet and twirl. Who sits where?", &"plain", 9.0)


func heading() -> String:
	return "The big day"


func focus_point() -> Vector3:
	return _estela.position + Vector3(0, 0.4, 0) if state == State.PLAYING and _estela.position.z < 1.6 else Vector3(0, 0.1, 0)


# --- Seating ----------------------------------------------------------------

func _waiting(piece: StringName) -> Vector3:
	var all := rules.pieces()
	var gap := 3.75 / maxf(all.size() - 1, 1)
	return Vector3(-3.2, -0.28, -1.8 + all.find(piece) * gap)


func _seat(piece: StringName) -> Vector3:
	if not plan.has(piece):
		return _waiting(piece)
	if piece == &"banner":
		return _hang_point(plan[piece][0], plan[piece][1])
	return PlaySet.tile_center(plan[piece])


func _hang_point(tile: Vector2i, side: int) -> Vector3:
	var out := BigDayRules.across(side)
	return PlaySet.tile_center(tile) + Vector3(out.x, 0, out.y) * 0.5


func _arrange(moving := true) -> void:
	for piece: StringName in _guests:
		if piece == _held:
			continue
		var node: Node3D = _guests[piece]
		var to := _seat(piece)
		if piece == &"banner":
			node.rotation.y = PI / 2 if plan.has(piece) and plan[piece][1] == 1 else 0.0
		if node.position.is_equal_approx(to):
			continue
		if moving:
			var landed := hop(node, to, 0.22, 0.25)
			if node is Guest:
				landed.tween_callback(node.boing)
		else:
			node.position = to
	changed.emit()


func _save_seats() -> void:
	var seats := {}
	for piece: StringName in plan:
		var seat: Variant = plan[piece]
		seats[String(piece)] = [seat[0].x, seat[0].y, seat[1]] if seat is Array else [seat.x, seat.y]
	Party.made.seats = seats
	Party.save()


func _remember() -> void:
	_history.append(plan.duplicate())


## Puts a piece on a tile. Whoever was there trades places if they can.
func _place(piece: StringName, tile: Vector2i, side := 0) -> bool:
	var ok := rules.can_hang(tile, side) if piece == &"banner" else rules.can_place(piece, tile)
	if not ok:
		Sounds.play(&"no")
		Controls.buzz(0.2)
		say("Estela", _why_not(piece, tile), &"fix")
		return false
	var before := plan.duplicate()
	var from: Variant = plan.get(piece)
	if piece == &"banner":
		plan[piece] = [tile, side]
	else:
		var other := _who(tile)
		plan.erase(piece)
		if other != &"" and other != piece:
			plan.erase(other)
			if from != null and rules.can_place(other, from):
				plan[other] = from
		plan[piece] = tile
	if plan != before:
		_history.append(before)
	Sounds.play(&"pat")
	Controls.buzz(0.3)
	_save_seats()
	return true


func _why_not(piece: StringName, tile: Vector2i) -> String:
	if piece == &"banner":
		return "The banner hangs between two tiles, and there's only a wall there."
	if tile in RoomRules.PATH:
		return "Keep the gold carpet clear, that's where I walk."
	if rules.patio and tile == BigDayRules.FOUNTAIN:
		return "That's a fountain. They would get soggy."
	return "The cake table is wobbly. It has to lean on a wall."


func _who(tile: Vector2i) -> StringName:
	for piece: StringName in plan:
		if piece != &"banner" and plan[piece] == tile:
			return piece
	return &""


func _send_back(piece: StringName) -> void:
	if plan.has(piece):
		_remember()
		plan.erase(piece)
		_save_seats()
	Sounds.play(&"pat", 0.8)


func _full() -> bool:
	return plan.size() == rules.pieces().size()


# --- What the frame shows ---------------------------------------------------

func fill_tray(tray: VBoxContainer) -> void:
	if state == State.PARTY:
		tray.add_child(Cloth.label("¡Mis quince!", &"title", Cloth.color(&"rosa")))
		tray.add_child(Cloth.words("Tío and Abuela are godparents now. They'll help with the next party.", &"body"))
		_add_album(tray)
		return
	if state != State.PLANNING:
		tray.add_child(Cloth.label("So far today", &"heading"))
		if _seen.is_empty():
			tray.add_child(Cloth.words("Nothing has gone wrong. Yet.", &"body"))
		for disaster in _seen:
			_add_disaster(tray, disaster)
		return
	var list: Container = Cloth.grid(2, 12) if Cloth.compact else Cloth.column(13)
	tray.add_child(list)
	for piece in rules.pieces():
		var button := FeltButton.new(&"petal")
		button.custom_minimum_size.y = 50
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.padding = Vector4(14, 5, 12, 7) if Cloth.compact else Vector4(16, 8, 14, 10)
		button.set_lift(3.0)
		button.accessibility_name = "%s. %s" % [NAMES[piece], WANTS[piece]]
		var row := Cloth.row(10)
		var words := Cloth.column(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_child(Cloth.label(NAMES[piece], &"label"))
		if not Cloth.compact and rules.pieces().size() < 6:
			words.add_child(Cloth.words(_wants(piece), &"small"))
		row.add_child(words)
		if plan.has(piece):
			row.add_child(Cloth.icon("done", 24))
		button.fill(row)
		button.pressed.connect(_from_tray.bind(piece))
		list.add_child(button)
	if Cloth.compact and rules.pieces().size() < 6:
		tray.add_child(Cloth.words("Tap anyone to hear what they want.", &"small"))
	if not Scrapbook.photos().is_empty() and not Cloth.compact:
		_add_album(tray)


func _wants(piece: StringName) -> String:
	if rules.tacos and piece == &"cousins":
		return "Beside the tacos"
	if rules.bell and piece == &"cake":
		return "Against a wall, clear of the carpet"
	return WANTS[piece]


func _add_disaster(tray: VBoxContainer, disaster: StringName) -> void:
	var row := Cloth.row(10)
	row.add_child(Cloth.icon("mishap", 28))
	row.add_child(Cloth.words(TITLES[disaster], &"label"))
	tray.add_child(row)


func _add_album(tray: VBoxContainer) -> void:
	var book := FeltButton.make("Scrapbook  %d of %d" % [Scrapbook.photos().size(), LINES.size()], &"sky", "scrapbook")
	book.pressed.connect(_open_album)
	tray.add_child(book)


func _open_album() -> void:
	game.open_modal("Disasters we survived", func(list: VBoxContainer) -> void:
		var grid := Cloth.grid(4, 10 if Cloth.compact else 16)
		for disaster: StringName in LINES:
			var photo: Texture2D = Scrapbook.photos().get(disaster)
			var page := FeltPatch.new(&"milk" if photo else &"tissue")
			page.stitch = &"cross" if photo else &"baste"
			page.lift = 2.0
			page.corner = 8.0
			page.padding = Vector4(8, 8, 8, 6)
			var column := Cloth.column(2)
			var area := Vector2(128, 56) if Cloth.compact else Vector2(190, 118)
			var picture := Cloth.picture(photo if photo else load("res://assets/icons/mishap.svg"), area)
			picture.modulate.a = 1.0 if photo else 0.25
			column.add_child(picture)
			var title := Cloth.label(TITLES[disaster] if photo else "Not yet", &"small")
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(title)
			page.fill(column)
			grid.add_child(page)
		list.add_child(grid)
		var done := FeltButton.make("Close the book", &"marigold")
		done.pressed.connect(game.close_modal)
		list.add_child(done))


func main_button() -> Array:
	match state:
		State.PLAYING: return ["Stop here", "undo", true]
		State.TROUBLE: return ["Fix it now", "undo", true]
		State.PARTY: return ["Finish", "done", true]
	return ["Start the party", "bigday", _full()]


func main() -> void:
	match state:
		State.PLANNING: _perform()
		State.PARTY: left.emit()
		_: stop()


func side_button() -> Array:
	match state:
		State.TROUBLE: return ["Keep watching", "play", true]
		State.PARTY: return ["Dance again", "music", true]
		State.PLANNING: return ["Clear", "", not plan.is_empty()]
	return ["", "", false]


func side() -> void:
	match state:
		State.TROUBLE: _carry_on = true
		State.PARTY:
			_confetti.restart()
			Sounds.play(&"fanfare")
		State.PLANNING:
			_remember()
			plan = {}
			_save_seats()
			Sounds.play(&"pat", 0.8)
			_arrange()
			rebuild.emit()


func can_undo() -> bool:
	return state == State.PLANNING and not _history.is_empty()


func undo() -> void:
	_held = &""
	plan = _history.pop_back()
	_save_seats()
	Sounds.play(&"pat", 0.9)
	_arrange()
	_point()
	rebuild.emit()


## Vague first, then the rule, then she moves somebody herself.
func hint() -> String:
	if state != State.PLANNING:
		return "Shh. Watch."
	var wrong: Array[StringName] = []
	if _full():
		wrong = rules.mishaps(plan)
		if wrong.is_empty():
			return "Don't touch anything. It's perfect."
	if wrong != _hint_for:
		_hint_for = wrong
		_hints = mini(_hints, 1)
	_hints += 1
	if _hints == 1:
		return "Start with the cake, mija. Then Tío has to stand beside it." if wrong.is_empty() \
			else "I'd look at %s first." % NAMES[CAUSE.get(wrong[0], &"cake")].to_lower()
	if _hints == 2:
		return "I need a straight line to the twirl, with nothing in between." if wrong.is_empty() \
			else {&"snoring": "Tío snores. Don't put us side by side.", &"tio_far": "Tío wants to touch his cake table.",
				&"tio_tacos": "Keep Tío away from the tacos.", &"cousins_hungry": "The cousins want to sit beside the tacos.",
				&"cake_eaten": "Put someone between the cousins and the cake.", &"cousins_loose": "The cousins behave when they're beside me.",
				&"skirt_stuck": "That skirt needs every tile beside the carpet empty.", &"cake_flies": "Her tail reaches the eight tiles around her. Move the cake out of them.",
				&"tacos_fly": "Move the tacos out of reach of her tail.", &"cousins_bonked": "The cousins are in reach of her tail.",
				&"abuela_bonked": "I'm in reach of her tail, mija.", &"abuela_cannot_see": "I need a straight line to the twirl, with nothing in between."}[wrong[0]]
	var answer := rules.solve(plan)
	for piece in rules.pieces():
		if plan.get(piece) != answer[piece]:
			_remember()
			var other: StringName = &"" if piece == &"banner" else _who(answer[piece])
			if other != &"":
				plan.erase(other)
			plan[piece] = answer[piece]
			_held = &""
			_save_seats()
			_arrange()
			rebuild.emit()
			return "Let me. %s goes there." % NAMES[piece]
	return "There. Now start the party."


# --- Pointing ---------------------------------------------------------------

func press(at: Vector2) -> void:
	if state != State.PLANNING:
		return
	var places := {}
	for piece: StringName in _guests:
		places[piece] = _guests[piece].position + Vector3(0, 0.55 if piece == &"banner" else 0.38, 0)
	var piece: Variant = pick(places, at, 0.1)
	if not piece:
		return
	_held = piece
	_pressed = at
	_moved = false
	_lift_held()


func _lift_held() -> void:
	Sounds.play(&"pop")
	if _guests[_held] is Guest:
		_guests[_held].boing(2.5)
		_guests[_held].carried = true


func _let_go() -> StringName:
	var piece := _held
	_held = &""
	_tile.visible = false
	if _guests[piece] is Guest:
		_guests[piece].carried = false
	return piece


func drag(at: Vector2) -> void:
	if _held == &"" or _steering:
		return
	_moved = _moved or at.distance_to(_pressed) > 8.0
	if not _moved:
		return
	var point := stage().to_table(at)
	_guests[_held].position = Vector3(point.x, 0.4, point.z + 0.2)
	_show_tile(PlaySet.tile_at(point), _side_near(point))


func release(at: Vector2) -> void:
	if _held == &"" or _steering:
		return
	var point := stage().to_table(at)
	var tile := PlaySet.tile_at(point)
	var piece := _let_go()
	if not _moved: # A tap only says what they want.
		_arrange()
		say(NAMES[piece], _wants(piece) + ".")
		return
	if RoomRules.in_room(tile):
		_place(piece, tile, _side_near(point))
	else:
		_send_back(piece)
	_arrange()
	rebuild.emit()


## Which edge of a tile the banner is closest to: the back or the right.
func _side_near(point: Vector3) -> int:
	var inside := Vector2(fposmod(point.x, 1.0), fposmod(point.z, 1.0))
	return 0 if inside.y < 1.0 - inside.x else 1


func _show_tile(tile: Vector2i, side: int) -> void:
	_tile.visible = RoomRules.in_room(tile)
	if not _tile.visible:
		return
	var ok: bool
	if _held == &"banner":
		ok = rules.can_hang(tile, side)
		_tile.position = _hang_point(tile, side) + Vector3(0, 0.03, 0)
		_tile.scale = Vector3(1, 1, 0.22) if side == 0 else Vector3(0.22, 1, 1)
		_guests[_held].rotation.y = PI / 2 * side
	else:
		ok = rules.can_place(_held, tile)
		_tile.position = PlaySet.tile_center(tile) + Vector3(0, 0.03, 0)
		_tile.scale = Vector3.ONE
	(_tile.material_override as StandardMaterial3D).albedo_color = Color(Cloth.color(&"jade" if ok else &"tomato"), 0.55)


func _tile_paint() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


# --- Steering ---------------------------------------------------------------

func watch(steering: bool) -> void:
	_steering = steering
	if not steering and _held != &"" and Controls.steers():
		_let_go()
		_arrange()
	_point()


func _point() -> void:
	_hoop.visible = _steering and state == State.PLANNING and _held == &""
	if state != State.PLANNING:
		return
	_hoop.position = _cursor_point()
	if _held != &"" and _steering:
		if _at.x < 0:
			_guests[_held].position = _waiting(_held) + Vector3(0, 0.35, 0)
			_tile.visible = false
		else:
			_show_tile(_at, _side)
			_guests[_held].position = (_hang_point(_at, _side) if _held == &"banner" else PlaySet.tile_center(_at)) + Vector3(0, 0.4, 0)


func _cursor_point() -> Vector3:
	return _waiting(rules.pieces()[_at.y]) if _at.x < 0 else PlaySet.tile_center(_at) + Vector3(0, 0.02, 0)


func _under() -> StringName:
	if _at.x < 0:
		var piece: StringName = rules.pieces()[_at.y]
		return &"" if plan.has(piece) else piece
	var who := _who(_at)
	if who == &"" and plan.has(&"banner") and _at in [plan[&"banner"][0], plan[&"banner"][0] + BigDayRules.across(plan[&"banner"][1])]:
		return &"banner"
	return who


func move(way: Vector2i) -> bool:
	if state != State.PLANNING:
		return false
	var last := rules.pieces().size() - 1
	var next := _at + way
	if _at.x < 0:
		if way.x < 0 or next.y < 0 or next.y > last:
			return _held != &"" # Hold on to a guest instead of wandering off with them.
		if way.x > 0:
			next = Vector2i(0, clampi(roundi(_waiting(rules.pieces()[_at.y]).z + 1.5), 0, 3))
	elif next.x < 0:
		if _held != &"":
			next = Vector2i(-1, rules.pieces().find(_held))
		else:
			next = Vector2i(-1, roundi(float(_at.y) / 3.0 * last))
	elif not RoomRules.in_room(next):
		return _held != &""
	_at = next
	Sounds.play(&"move")
	_point()
	return true


func confirm() -> void:
	if state == State.PARTY:
		side()
		return
	if state != State.PLANNING:
		return
	if _held == &"":
		var piece := _under()
		if piece == &"":
			Sounds.play(&"no")
			return
		_held = piece
		if piece == &"banner" and plan.has(piece):
			_side = plan[piece][1]
			_at = plan[piece][0]
		_lift_held()
	elif _at.x < 0:
		_send_back(_let_go())
		_arrange()
		rebuild.emit()
	else:
		var piece := _held
		if _place(piece, _at, _side):
			_let_go()
			_arrange()
			rebuild.emit()
	_point()
	changed.emit()


func turn(way: int) -> void:
	if state != State.PLANNING:
		return
	if _held == &"banner":
		_side = 1 - _side
		Sounds.play(&"fold")
		_point()
	elif _held == &"" and way > 0 and plan.has(&"banner"): # The banner can hide behind a guest.
		_at = plan[&"banner"][0]
		_held = &"banner"
		_side = plan[&"banner"][1]
		_lift_held()
		_point()
		changed.emit()


func back() -> bool:
	if _held != &"":
		_let_go()
		Sounds.play(&"pat", 0.8)
		_arrange()
		_point()
		changed.emit()
		return true
	if state in [State.PLAYING, State.TROUBLE]:
		stop()
		return true
	return false


func prompts() -> Array:
	if state != State.PLANNING:
		return []
	if _held != &"":
		var list := [[&"confirm", "Put down"]]
		if _held == &"banner":
			list.append([[&"prev", &"next"], "Other edge"])
		list.append([&"back", "Never mind"])
		return list
	var under := _under()
	var list := [[&"confirm", "Pick up %s" % NAMES[under].to_lower() if under not in [&"abuela", &"tio"] else "Pick up %s" % NAMES[under]]] if under != &"" else []
	if plan.has(&"banner") and under != &"banner":
		list.append([&"next", "Pick up banner"])
	return list


## Choosing a name in the list picks that guest up, ready to place.
func _from_tray(piece: StringName) -> void:
	say(NAMES[piece], _wants(piece) + ".")
	if not Controls.steers():
		if _guests[piece] is Guest:
			_guests[piece].boing(3.0)
		return
	stage().grab_focus()
	_at = Vector2i(-1, rules.pieces().find(piece))
	if plan.has(piece):
		_at = plan[piece][0] if piece == &"banner" else plan[piece]
		_side = plan[piece][1] if piece == &"banner" else 0
	_held = piece
	_lift_held()
	_point()
	changed.emit()


# --- The performance --------------------------------------------------------

## Acts out the plan. The same plan always goes the same way.
func _perform() -> void:
	if not _full() or state != State.PLANNING:
		return
	if _held != &"":
		_let_go()
	_arrange(false)
	_take += 1
	var take := _take
	state = State.PLAYING
	_found = rules.mishaps(plan)
	_seen.clear()
	_now = &""
	_point()
	Party.made.tries += 1
	Party.save()
	Sounds.party(true)
	rebuild.emit()
	game.quiet()
	for piece: StringName in _guests:
		if _guests[piece] is Guest:
			_face(_guests[piece], PlaySet.tile_center(RoomRules.TWIRL))
	_tween(_estela).tween_property(_estela, "position", START, 0.6).set_trans(Tween.TRANS_SINE)
	_tween(_estela).tween_property(_estela, "rotation:y", 0.0, 0.6)
	await wait(0.7)
	for scene: Callable in [_before_she_enters, _entrance, _twirl, _after]:
		if take != _take:
			return
		await scene.call(take)
	if take != _take:
		return
	if _found.is_empty():
		_party()
	else:
		say("Estela", "Good rehearsal! Let's move a few people and go again." if _found.size() < 3
			else "What a rehearsal! Let's never speak of it.")
		_back_to_planning()


func _tween(node: Node) -> Tween:
	var tween := node.create_tween()
	_tweens.append(tween)
	return tween


## Shows a disaster, takes its photo, and waits for the player to decide.
func _tell(disaster: StringName, take: int) -> void:
	if take != _take:
		return
	_now = disaster
	_seen.append(disaster)
	Controls.buzz(0.6, 0.2)
	await get_tree().process_frame
	if take != _take:
		return
	var fresh := Scrapbook.paste(disaster, stage().photo())
	Sounds.play(&"snip", 0.6) # The camera.
	state = State.TROUBLE
	_carry_on = false
	rebuild.emit()
	say(LINES[disaster][0], LINES[disaster][1] + ("  (New scrapbook photo!)" if fresh else ""), &"fix", 60.0)
	while not _carry_on and take == _take:
		await get_tree().process_frame
	if take != _take:
		return
	state = State.PLAYING
	game.quiet()
	rebuild.emit()


## Stops the show on the spot and rewinds, with the culprit under the highlight.
func stop() -> void:
	_take += 1
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	Sounds.play(&"fold", 0.8)
	_back_to_planning()
	var culprit: StringName = CAUSE.get(_now, &"")
	if _now == &"skirt_stuck":
		culprit = rules.crowding(plan)[0]
	if culprit != &"" and plan.has(culprit):
		_at = plan[culprit]
		if _guests[culprit] is Guest:
			_guests[culprit].boing(3.0)
	_point()
	if Controls.steers():
		stage().grab_focus()


func _back_to_planning() -> void:
	state = State.PLANNING
	Sounds.party(false)
	_estela.cheering = false
	_estela.tail_swing = 0.0
	_estela.rotation = Vector3(0, PI * 0.86, 0)
	_estela.position = HOME
	for piece: StringName in _guests:
		var node: Node3D = _guests[piece]
		if node is Guest:
			node.calm()
			node.rotation.y = PI
	_arrange()
	_point()
	rebuild.emit()


func _before_she_enters(take: int) -> void:
	if &"snoring" in _found:
		_guests[&"tio"].asleep = true
		Sounds.play(&"snore")
		await wait(1.0)
		_guests[&"abuela"].boing(5.0)
		await _tell(&"snoring", take)
	if take == _take and &"tio_far" in _found:
		_guests[&"tio"].sulking = true
		await wait(0.6)
		await _tell(&"tio_far", take)
	if take == _take and &"tio_tacos" in _found:
		await _visit(&"tio", &"tacos", take)
		if take == _take:
			_guests[&"tacos"].get_eaten()
			await _tell(&"tio_tacos", take)
			_return_home(&"tio", take)
	if take == _take and &"cousins_hungry" in _found:
		_guests[&"cousins"].running = true
		Sounds.play(&"boing", 1.4)
		await wait(0.8)
		await _tell(&"cousins_hungry", take)
	if take == _take and &"cake_eaten" in _found:
		_guests[&"cousins"].running = true
		await _visit(&"cousins", &"cake", take)
		if take == _take:
			_guests[&"cake"].get_eaten()
			await _tell(&"cake_eaten", take)
			_return_home(&"cousins", take)
	if take == _take and &"cousins_loose" in _found:
		_guests[&"cousins"].running = true
		Sounds.play(&"boing", 1.5)
		await wait(0.8)
		await _tell(&"cousins_loose", take)


## Runs over to a table and gobbles.
func _visit(who: StringName, table: StringName, take: int) -> void:
	var guest: Guest = _guests[who]
	var to: Vector3 = _guests[table].position
	var beside := to + (guest.position - to).normalized() * 0.62
	var run := _tween(guest)
	run.tween_property(guest, "position", beside, 0.7).set_trans(Tween.TRANS_QUAD)
	await wait(0.75)
	for i in 3:
		if take != _take:
			return
		Sounds.play(&"yum", 0.9 + i * 0.15)
		_guests[table].boing()
		await wait(0.2)


func _return_home(who: StringName, take: int) -> void:
	if take == _take:
		_guests[who].running = false
		_tween(_guests[who]).tween_property(_guests[who], "position", _seat(who), 0.6)


func _entrance(take: int) -> void:
	var goal := PlaySet.tile_center(RoomRules.TWIRL)
	if &"skirt_stuck" in _found:
		var snag := goal.z
		for piece in rules.crowding(plan):
			snag = maxf(snag, PlaySet.tile_center(plan[piece]).z)
		_tween(_estela).tween_property(_estela, "position:z", snag + 0.45, 0.65 * (START.z - snag - 0.45))
		await wait(0.65 * (START.z - snag - 0.45))
		for i in 4: # Tug, tug, tug.
			if take != _take:
				return
			Sounds.play(&"stitch", 0.8)
			var tug := _tween(_estela)
			tug.tween_property(_estela, "position:z", snag + 0.33, 0.12)
			tug.tween_property(_estela, "position:z", snag + 0.45, 0.14)
			for piece in rules.crowding(plan):
				if _guests[piece] is Guest:
					_guests[piece].boing(1.5)
			await wait(0.3)
		await _tell(&"skirt_stuck", take)
		if take != _take:
			return
		Sounds.play(&"pop", 0.7)
	var seconds := 0.65 * (_estela.position.z - goal.z)
	_tween(_estela).tween_property(_estela, "position", goal, seconds)
	await wait(seconds + 0.35)


func _twirl(take: int) -> void:
	# The tail points at +Z and swings round toward +X, and hits what it passes.
	var due: Array = []
	for piece: StringName in _guests:
		if piece != &"banner" and RoomRules.in_tail_sweep(plan[piece]):
			var offset: Vector2i = plan[piece] - RoomRules.TWIRL
			due.append([fposmod(atan2(offset.x, offset.y), TAU), piece])
	var spin := func(angle: float) -> void:
		_estela.rotation.y = angle
		_estela.tail_swing = -0.22 * sin(clampf(angle / (TAU * 2.0 + PI), 0.0, 1.0) * PI)
		for hit: Array in due.duplicate():
			if angle >= hit[0]:
				due.erase(hit)
				_hit(hit[1])
	_tween(_estela).tween_method(spin, 0.0, TAU * 2.0 + PI, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wait(3.0) # Let everything settle and flop.
	if take != _take:
		return
	_estela.tail_swing = 0.0
	for disaster: StringName in [&"cake_flies", &"tacos_fly", &"cousins_bonked", &"abuela_bonked"]:
		if take == _take and disaster in _found:
			await _tell(disaster, take)


func _hit(piece: StringName) -> void:
	var guest: Guest = _guests[piece]
	Controls.buzz(0.5)
	if piece == &"tio" or (rules.bell and piece in [&"cousins", &"abuela"]):
		Sounds.play(&"boing") # Armor, or a great deal of ruffle.
		guest.boing(3.0)
		return
	Sounds.play(&"bonk")
	guest.running = false
	var home := guest.position
	_tween(guest).tween_method(func(t: float) -> void:
		guest.position = home + Vector3(0, sin(t * PI) * 1.5, 0)
		guest.rotation.x = -TAU * t, 0.0, 1.0, 0.9)
	await wait(0.92)
	if state == State.PLANNING:
		return
	guest.rotation.x = 0.0
	guest.boing()
	if piece in [&"cake", &"tacos"]:
		guest.get_eaten()
		Sounds.play(&"eww", 1.2)


func _after(take: int) -> void:
	if not &"abuela_cannot_see" in _found:
		return
	var abuela: Guest = _guests[&"abuela"]
	for i in 3:
		if take != _take:
			return
		var home := abuela.position
		Sounds.play(&"boing", 1.2)
		_tween(abuela).tween_method(func(t: float) -> void:
			abuela.position = home + Vector3(0, sin(t * PI) * 0.45, 0), 0.0, 1.0, 0.3)
		await wait(0.36)
	await _tell(&"abuela_cannot_see", take)


func _party() -> void:
	state = State.PARTY
	Party.made.partied = true
	Party.save()
	Sounds.play(&"fanfare")
	Controls.buzz(0.8, 0.5)
	_confetti.restart()
	_estela.cheering = true
	for piece: StringName in _guests:
		if _guests[piece] is Guest and piece not in [&"cake", &"tacos"]:
			_guests[piece].dancing = true
	var granted: int = Party.made.wishes.size()
	say("Abuela", "The twirl was perfect. I'm not crying, you're crying." if granted < 3
		else "The dress, the recipe, the banner. Your mamá would be so proud.", &"done", 12.0)
	rebuild.emit()


func _face(node: Node3D, point: Vector3) -> void:
	var away := point - node.position
	# Turn toward the point, but keep some face toward the player.
	var angle := lerp_angle(PI, atan2(-away.x, -away.z), 0.6)
	_tween(node).tween_property(node, "rotation:y", node.rotation.y + angle_difference(node.rotation.y, angle), 0.3)


## Eyes show the rules: guests look at what they can see or want.
func _process(_delta: float) -> void:
	var cake: Vector3 = _guests[&"cake"].position + Vector3(0, 0.5, 0)
	var twirl := PlaySet.tile_center(RoomRules.TWIRL) + Vector3(0, 0.6, 0)
	if state != State.PLANNING:
		twirl = _estela.position + Vector3(0, 0.9, 0)
	var camera := stage().camera.global_position
	var tio: Guest = _guests[&"tio"]
	tio.look_at_point(Vector3.INF if tio.asleep else cake)
	var viewed: bool = plan.has(&"abuela") and rules.can_see(plan[&"abuela"], RoomRules.TWIRL, plan)
	_guests[&"abuela"].look_at_point(twirl if viewed else camera)
	var treat: Vector3 = _guests[&"abuela"].position + Vector3(0, 0.6, 0)
	if rules.tacos:
		treat = _guests[&"tacos"].position + Vector3(0, 0.4, 0)
	elif plan.has(&"cousins") and plan.has(&"cake") and rules.can_see(plan[&"cousins"], plan[&"cake"], plan):
		treat = cake
	_guests[&"cousins"].look_at_point(treat)
	_estela.look_at_point(camera if _estela.cheering else Vector3.INF)


func _build_confetti() -> void:
	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 160
	_confetti.lifetime = 4.5
	_confetti.explosiveness = 0.8
	_confetti.position = Vector3(0, 2.6, 0)
	_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_confetti.emission_box_extents = Vector3(1.8, 0.4, 1.8)
	_confetti.gravity = Vector3(0, -1.0, 0)
	_confetti.spread = 180.0
	_confetti.initial_velocity_max = 0.6
	_confetti.angular_velocity_max = 300.0
	_confetti.particle_flag_rotate_y = true
	_confetti.mesh = Felt.box(Vector3(0.07, 0.01, 0.07))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_confetti.material_override = mat
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	colors.colors = PackedColorArray([Color("e2557c"), Color("eda92b"), Color("9272bd"), Color("4fa7a3"), Color("fff3dc")])
	_confetti.color_initial_ramp = colors
	add_child(_confetti)
