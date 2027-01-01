class_name Placement
extends Activity
## The puzzle: put everyone on the floor, watching how each spot suits them,
## then press play and watch her entrance go beautifully or very wrong.

enum State { PLANNING, PLAYING, TROUBLE, PARTY }

const NAMES := {&"abuela": "Abuela", &"primo": "Primo", &"flowers": "Flowers", &"tia": "Tía", &"papa": "Papá",
	&"madrina": "Madrina", &"cousins": "Cousins", &"tio": "Tío", &"cake": "Cake",
	&"dots": "Dotted balloons", &"stripes": "Striped balloons"}
## How many puzzles make one sitting, for now.
const RUN := 4
## What they'd say about it out loud, for puzzles that start from a complaint.
const SAYS := {
	&"abuela": "I came to see mija twirl. I want nobody's head in the way.",
	&"primo": "Flowers? No, no. I'm fine. I'b fide. Achoo.",
	&"flowers": "They smell wonderful. That's the problem.",
	&"papa": "I have her first heels. All four. I only need a way through to her.",
	&"tia": "Stripes beside me, please. Dots? With THIS dress?",
	&"dots": "Dotted balloons. Very round. Very tall.",
	&"stripes": "Striped balloons. They go with exactly one dress.",
}
const HIPS := Vector3(0, 0.5, 0)

var rules: PlacementRules
var room: FiestaRoom
var plan := {}
var state := State.PLANNING

var _nodes := {}
var _estela: Estela
var _bowl: PunchBowl
var _moods := {}
var _history: Array[Dictionary] = []
var _hints := 0
var _found: Array = []
## Goes up when a performance is stopped, so anything still waiting gives up.
var _take := 0
var _tweens: Array[Tween] = []
## What every googly eye follows during the show. INF for their own business.
var _watched := Vector3.INF
var _flying: Node3D

var _threads := Node3D.new()
var _tugged: Array = [] # Each is [what a loose thread is tied to, how it stood, which way it is pulled].
var _tugging := 0.0
var _leftovers := Node3D.new()
var _tape := Node3D.new()
var _tile: MeshInstance3D
var _confetti: CPUParticles3D
var _thought := Wish.new()
var _about := Threads.new() # Rings around what somebody is thinking of.
var _asked := {} # How many times each was asked, to go through all their wishes.
var _thinker: StringName = &""
var _thinking := 0.0

var _held: StringName = &""
var _over := Vector2i(-1, -1)
var _pressed := Vector2.ZERO
var _moved := false
var _steering := false
## Every place the highlight can stop: the floor, then the waiting mat.
var _stops: Array[Vector2] = []
var _at := 0
var _hoop: Node3D


func _init() -> void:
	wide = true
	turned = -5.0
	sharp = 0.46


func _ready() -> void:
	rules = _open_rules()
	room = _open_room()
	add_child(room)
	_frame_room(0.0)
	_bowl = PunchBowl.new()
	_bowl.position = room.bowl_spot()
	add_child(_bowl)
	_estela = dressed_estela()
	for piece in rules.pieces:
		var node: Node3D = _make(piece)
		add_child(node)
		node.rotation.y = PI
		_nodes[piece] = node
		_moods[piece] = [Puppet.Mood.WAITING, Vector2i(-1, -1)]
	for node: Node3D in [_threads, _leftovers, _tape]:
		add_child(node)
	for over: Control in [_about, _thought]:
		stage().add_child(over)
		tree_exiting.connect(over.queue_free)
	_tile = Felt.add(self, Felt.box(Vector3(0.94, 0.02, 0.94)), _tile_paint())
	_tile.visible = false
	_hoop = make_hoop(0.46)
	_confetti = make_confetti(room.center(rules.mark) + Vector3(0.8, 1.9, 1.0), Vector3(2.6, 0.2, 2.2))
	for spot in rules.spots:
		_stops.append(_flat(room.center(spot)))
	for i in rules.pieces.size():
		_stops.append(_flat(room.waiting(i)))
	_at = rules.spots.size()
	var saved := _saved_places()
	for piece: String in saved:
		var cell := Vector2i(int(saved[piece][0]), int(saved[piece][1]))
		if StringName(piece) in rules.pieces and cell in rules.spots:
			plan[StringName(piece)] = cell
	if Party.made.taped:
		_lay_tape()
	var all := []
	for piece in rules.pieces:
		all.append_array(rules.wishes(piece))
	_take_pictures(all)
	_estela_waits()
	_arrange(false)
	_introduce()


func _take_pictures(all: Array) -> void:
	await Portraits.take(self)
	if is_inside_tree():
		_thought.take_pictures(all)


func _open_rules() -> PlacementRules:
	return PlacementRules.open(int(Party.made.puzzle))


func _open_room() -> FiestaRoom:
	return FiestaRoom.create(rules)


func _saved_places() -> Dictionary:
	return Party.made.places.get(str(int(Party.made.puzzle)), {})


func _store_places(places: Dictionary) -> void:
	Party.made.places[str(int(Party.made.puzzle))] = places


## What somebody says when they are tapped.
func _says(piece: StringName) -> String:
	return SAYS.get(piece, "")


static func _make(piece: StringName) -> Node3D:
	match piece:
		&"flowers": return FlowerVase.new()
		&"dots", &"stripes": return Balloons.create(piece)
	return Guest.create(piece)


## Each guest shows their wish once, so nobody has to know to ask.
func _introduce() -> void:
	if not plan.is_empty():
		return
	await wait(0.6)
	say("Estela", rules.puzzle.line, &"plain", 7.0)
	await wait(1.0)
	for piece in rules.pieces:
		if not rules.wishes(piece).is_empty():
			if state != State.PLANNING or _held != &"" or not plan.is_empty():
				return
			_think(piece, 2.4)
			await wait(2.7)


func heading() -> String:
	return "%d. %s" % [rules.puzzle.number, rules.puzzle.moment]


# --- The camera -------------------------------------------------------------

func _frame_room(seconds := 0.8) -> void:
	pitch = -53.0 # High enough to see past a tall guest to the row behind.
	var all := room.bounds()
	var slope := deg_to_rad(-pitch)
	middle = Vector3(all.get_center().x, 0.25, all.get_center().y + 0.05)
	reach = Vector2(all.size.x + 0.3, all.size.y * sin(slope) + 0.95 * cos(slope))
	if stage() and seconds > 0.0:
		stage().frame(seconds)


## Eases toward cause and victim together, never the victim alone.
func _frame_on(points: Array[Vector3], seconds := 0.9, margin := 2.3, tilt := -39.0) -> void:
	pitch = tilt # Down to puppet height for the show.
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	middle = box.get_center()
	reach = Vector2(box.size.x + margin * 1.5, (box.size.z + 0.6) * sin(deg_to_rad(-pitch)) + (box.size.y + margin * 0.7))
	stage().frame(seconds)


func focus_point() -> Vector3:
	return _watched if _watched != Vector3.INF else Vector3(middle.x, 0.3, middle.z + 0.2)


# --- Placing ----------------------------------------------------------------

func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


func _seat(piece: StringName) -> Vector3:
	return room.center(plan[piece]) if plan.has(piece) else room.waiting(rules.pieces.find(piece))


func _arrange(moving := true) -> void:
	for piece: StringName in _nodes:
		if piece == _held:
			continue
		var node: Node3D = _nodes[piece]
		var to := _seat(piece)
		if node.position.is_equal_approx(to):
			continue
		if moving:
			hop(node, to, 0.22, 0.3).tween_callback(func() -> void:
				if not (node is Guest and node.up_in_the_air()): # They land in their own way.
					node.boing())
		else:
			node.position = to
	_react()
	changed.emit()


func _save_places() -> void:
	var places := {}
	for piece: StringName in plan:
		places[String(piece)] = [plan[piece].x, plan[piece].y]
	_store_places(places)
	Party.save()


func _who(cell: Vector2i, from: Dictionary) -> StringName:
	for piece: StringName in from:
		if from[piece] == cell:
			return piece
	return &""


## The plan as it would be with a piece on a cell. Whoever was there trades places.
func _with(piece: StringName, cell: Vector2i) -> Dictionary:
	var next := plan.duplicate()
	var from: Variant = next.get(piece)
	next.erase(piece)
	if cell in rules.spots:
		var other := _who(cell, next)
		if other != &"":
			next.erase(other)
			if from != null:
				next[other] = from
		next[piece] = cell
	return next


func _put(piece: StringName, cell: Vector2i) -> void:
	var next := _with(piece, cell)
	if next != plan:
		_history.append(plan)
		plan = next
		_save_places()
	Sounds.play(&"pat", 1.0 if cell in rules.spots else 0.8)
	Controls.buzz(0.3)


func _full() -> bool:
	return plan.size() == rules.pieces.size()


# --- How everyone feels about it --------------------------------------------

## Shows every guest's feelings about the plan, live, even while a piece is
## still in the air over a tile.
func _react() -> void:
	var now := _with(_held, _over) if _held != &"" else plan
	var changes := false
	for piece in rules.pieces:
		var mood := Puppet.Mood.WAITING
		var cause := Vector2i(-1, -1)
		if now.has(piece):
			var bother := rules.bother(now, piece)
			mood = Puppet.Mood.MET if bother.is_empty() else Puppet.Mood.UNMET
			if not bother.is_empty() and not bother[1].is_empty():
				cause = bother[1][0]
		elif piece == _held:
			mood = Puppet.Mood.LIMP
		if _moods[piece] == [mood, cause]:
			continue
		var before: Array = _moods[piece]
		_moods[piece] = [mood, cause]
		changes = true
		if _nodes[piece] is Guest:
			_nodes[piece].feel(mood, room.center(cause) + Vector3(0, 0.45, 0) if cause.x >= 0 else Vector3.INF)
			if before[0] != mood and mood != Puppet.Mood.LIMP and not rules.wishes(piece).is_empty():
				_nodes[piece].boing(3.0 if mood == Puppet.Mood.MET else -2.0)
				if mood == Puppet.Mood.UNMET:
					Sounds.play(&"gasp")
				elif before[0] == Puppet.Mood.UNMET:
					Sounds.play(&"pop", 1.3)
	var vase: FlowerVase = _nodes.get(&"flowers")
	if vase:
		var drifting: Array[Vector3] = []
		if now.has(&"flowers"):
			for cell in rules.beside(now[&"flowers"]):
				var nose := 0.75 if now.get(&"primo") == cell else 0.12
				drifting.append(room.center(cell) + Vector3(0, nose, 0))
		vase.puffing = drifting
	if changes or _held != &"":
		_sew_feelings(now)
	if changes and state == State.PLANNING:
		_she_hopes()


## Her face keeps score too: worried while anyone is upset, hopeful while
## places are still empty, and overjoyed when everybody is happy.
func _she_hopes() -> void:
	var placed := _moods.values().filter(func(mood: Array) -> bool: return mood[0] == Puppet.Mood.MET).size()
	var upset := _moods.values().any(func(mood: Array) -> bool: return mood[0] == Puppet.Mood.UNMET)
	_estela.feel(&"apologetic" if upset else &"delighted" if placed == _moods.size() else &"hopeful" if placed else &"rest")


## A happy guest's patch is closed with blanket stitch. An unhappy one trails a
## loose thread to whatever is wrong.
func _sew_feelings(now: Dictionary) -> void:
	_clear(_threads)
	_untie()
	for piece in rules.pieces:
		if not now.has(piece) or rules.wishes(piece).is_empty():
			continue
		var here := room.center(now[piece])
		if _moods[piece][0] == Puppet.Mood.MET:
			_blanket(here)
		elif _moods[piece][1].x >= 0:
			var there := room.center(_moods[piece][1])
			_loose_thread(here, there)
			_tie(_moods[piece][1], (here - there) * Vector3(1, 0, 1))


func _tie(cell: Vector2i, toward: Vector3) -> void:
	var thing: Node3D = room.standing_at(cell)
	for piece: StringName in plan:
		if plan[piece] == cell and piece != _held:
			thing = _nodes[piece]
	if thing and not thing is Guest and toward.length() > 0.1 and not _tugged.any(func(one: Array) -> bool: return one[0] == thing):
		_tugged.append([thing, thing.transform, toward.normalized()])


func _untie() -> void:
	for one: Array in _tugged:
		if is_instance_valid(one[0]):
			one[0].transform = one[1]
	_tugged.clear()


## Whatever a thread is tied to gets a little pull, again and again.
func _tug(delta: float) -> void:
	_tugging = fmod(_tugging + delta, 1.5)
	var pull := exp(-_tugging * 3.2) * sin(_tugging * 13.0) * (0.04 if Party.settings.calm else 0.17)
	for one: Array in _tugged:
		if is_instance_valid(one[0]):
			var thing: Node3D = one[0]
			var stood: Transform3D = one[1]
			var way: Vector3 = one[2]
			var turned := Basis(Vector3.UP.cross(way).normalized(), pull)
			var over := (thing.get_parent() as Node3D).global_basis.orthonormalized()
			thing.transform = Transform3D(over.inverse() * turned * over * stood.basis, stood.origin)


func _blanket(at: Vector3) -> void:
	var places: Array[Transform3D] = []
	for side in 4:
		var spin := Basis(Vector3.UP, PI / 2 * side)
		for i in 7:
			places.append(Transform3D(spin * Basis(Vector3.UP, PI / 2), at + spin * Vector3(-0.39 + i * 0.13, 0.022, 0.41)))
		for i in 6:
			places.append(Transform3D(spin, at + spin * Vector3(-0.325 + i * 0.13, 0.022, 0.455)))
	Felt.stitches(_threads, places, Vector3(0.12, 0.022, 0.026), Cloth.color(&"milk"))


func _loose_thread(from: Vector3, to: Vector3) -> void:
	var places: Array[Transform3D] = []
	var along := (to - from).normalized()
	var aside := along.cross(Vector3.UP)
	var start := from + along * 0.30
	var length := maxf(from.distance_to(to) - 0.72, 0.1)
	var last := start
	var steps := int(length / 0.036)
	for i in range(1, steps + 1):
		var t := i / float(steps)
		var here := start + along * length * t + aside * sin(t * PI * 3.0) * 0.13 * sin(t * PI) + Vector3(0, 0.03 + sin(t * PI) * 0.05, 0)
		if i % 4 < 2:
			places.append(Transform3D(Basis(Vector3.UP, -_flat(here - last).angle()), (here + last) / 2.0))
		last = here
	# Looped around the trouble, so it's plain what it is tied to.
	for i in 26:
		var angle := TAU * i / 26.0
		places.append(Transform3D(Basis(Vector3.UP, -angle - PI / 2), Vector3(to.x, last.y, to.z) + Vector3(cos(angle), 0, sin(angle)) * 0.42))
	Felt.stitches(_threads, places, Vector3(0.10, 0.052, 0.052), Cloth.color(&"tomato"))


func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


## A bubble with a picture of what they want. One at a time, or it's noise.
func _think(piece: StringName, seconds := 2.0) -> void:
	var wishes := rules.wishes(piece)
	if wishes.is_empty():
		return
	var broken := _broken(piece)
	_wonder(piece, broken if broken != "" else wishes[_asked.get(piece, 0) % wishes.size()], seconds)


## The wish that isn't being kept right now, if any.
func _broken(_piece: StringName) -> String:
	return ""


func _wonder(piece: StringName, wish: String, seconds: float) -> void:
	_thinker = piece
	_thinking = seconds
	_thought.show_wish(piece, wish, _moods[piece][0] != Puppet.Mood.UNMET)
	var places := _places_of(wish)
	_about.around(places, 0.4, Cloth.color(&"milk"))
	_nodes[piece].boing(2.5)
	_place_thought()


## Where the things a wish is about are standing.
func _places_of(wish: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var what := StringName(wish.get_slice(":", 1))
	if _nodes.has(what):
		found.append(_nodes[what].position + Vector3(0, 0.55, 0))
	elif wish == "see" or wish == "walk":
		found.append(room.center(rules.mark))
	return found


func _place_thought() -> void:
	if _thinker == &"" or not _thought.visible:
		return
	var feet: Vector3 = _nodes[_thinker].position
	var view := stage().size
	_thought.point_at(stage().to_screen(feet + Vector3(0, 1.12, 0)), Rect2(Vector2(16, 12), view - Vector2(32, 24)), stage().to_screen(feet))
	if not _steering and state == State.PLANNING and _held == &"":
		_hoop.visible = true
		_hoop.position = feet + Vector3(0, 0.02, 0)


func _process(delta: float) -> void:
	if not _tugged.is_empty():
		_tug(delta)
	if _thinking > 0.0:
		_thinking -= delta
		if _thinking <= 0.0:
			_thought.go_away()
			_about.clear()
			_thinker = &""
			_point()
	_place_thought()
	if _flying:
		_watched = _flying.global_transform * HIPS
	var her := _estela.global_position + Vector3(0, 0.9, 0)
	for piece: StringName in _nodes:
		if not _nodes[piece] is Guest or _nodes[piece] == _flying:
			continue
		var guest: Guest = _nodes[piece]
		var cause: Vector2i = _moods[piece][1]
		if _watched != Vector3.INF:
			guest.look_at_point(_watched)
		elif state == State.PLANNING and cause.x >= 0:
			guest.look_at_point(room.center(cause) + Vector3(0, 0.6, 0))
		elif state == State.PLANNING and _held != &"" and piece != _held:
			guest.look_at_point(_nodes[_held].position + Vector3(0, 0.5, 0))
		else:
			guest.look_at_point(her)
	_estela.look_at_point(_watched if _watched != Vector3.INF else stage().camera.global_position)


# --- What the frame shows ---------------------------------------------------

func main_button() -> Array:
	match state:
		State.PLAYING: return ["Skip", "play", not stage().film.hurrying] if stage().film.rolling else ["Stop", "undo", true]
		State.TROUBLE: return ["Fix it", "undo", true]
		State.PARTY: return ["Next" if _more() else "Finish", "done", true]
	return ["Play", "play", _full()]


func main() -> void:
	match state:
		State.PLANNING: _perform()
		State.PARTY: _next()
		State.PLAYING when stage().film.rolling:
			stage().film.hurry()
			changed.emit()
		_: stop()


func progress() -> String:
	return "puzzle %d of %d, %s" % [rules.puzzle.number, RUN, "solved" if state == State.PARTY else "not solved yet"]


func job() -> String:
	return "placing" if state == State.PLANNING else "watching"


func _more() -> bool:
	return int(rules.puzzle.number) < RUN


func _next() -> void:
	Party.made.puzzle = int(rules.puzzle.number) + 1 if _more() else 1
	if not _more(): # Ready for somebody new.
		Party.made.places = {}
		Party.made.taped = false
	Party.save()
	if _more():
		game.go(&"puzzle")
	else:
		left.emit()


func side_button() -> Array:
	match state:
		State.PARTY: return ["Dance again", "music", true]
		State.TROUBLE: return ["Watch again", "play", true]
	return ["", "", false]


func side() -> void:
	match state:
		State.PARTY:
			_confetti.restart()
			Sounds.play(&"fanfare")
		State.TROUBLE:
			stop()
			_perform()


func can_undo() -> bool:
	return state == State.PLANNING and not _history.is_empty()


func undo() -> void:
	_let_go()
	plan = _history.pop_back()
	_save_places()
	Sounds.play(&"pat", 0.9)
	_arrange()
	_point()


## Vague first, then she moves somebody herself.
func hint() -> String:
	if state != State.PLANNING:
		return "Shh. Watch."
	_hints += 1
	if _full() and rules.mishaps(plan).is_empty():
		return "Don't touch anything. It's perfect."
	if _hints == 1:
		for piece in rules.pieces:
			if _moods[piece][0] == Puppet.Mood.UNMET:
				_think(piece)
				return "Look at %s. Does that look happy to you?" % NAMES[piece]
		if Party.made.taped and plan.keys().any(func(piece: StringName) -> bool: return piece != &"tio" and rules.in_tail_reach(plan[piece])):
			return "Mind the tape, mija. That's as far as her tail goes."
		return "Put everyone on a square, then %s. %s what they want." % [String(main_button()[0]).to_lower(), "Press Ask to see" if Controls.steers() else "Click anyone to see" if Controls.family == Controls.Family.MOUSE else "Tap anyone to see"]
	_let_go()
	var answer: Dictionary = rules.answer(plan)[0]
	for piece in rules.pieces:
		if plan.get(piece) != answer[piece]:
			_put(piece, answer[piece])
			_arrange()
			return "Let me. %s there." % NAMES[piece]
	return "There. Now %s." % String(main_button()[0]).to_lower()


# --- Pointing ---------------------------------------------------------------

func press(at: Vector2) -> void:
	if state == State.PLANNING:
		var places := {}
		for piece: StringName in _nodes:
			places[piece] = _nodes[piece].position + Vector3(0, 0.45, 0)
		var piece: Variant = pick(places, at, 0.09)
		if piece:
			_pressed = at
			_moved = false
			_lift(piece)


func _lift(piece: StringName) -> void:
	_held = piece
	_over = plan.get(piece, Vector2i(-1, -1))
	Sounds.play(&"pop")
	_nodes[piece].boing(2.5)
	if _nodes[piece] is Guest:
		_nodes[piece].raise()


func _let_go() -> StringName:
	var piece := _held
	_held = &""
	_over = Vector2i(-1, -1)
	_tile.visible = false
	if piece != &"" and _nodes[piece] is Guest:
		_nodes[piece].put_down()
	return piece


func drag(at: Vector2) -> void:
	if _held == &"" or _steering:
		return
	_moved = _moved or at.distance_to(_pressed) > 8.0
	if not _moved:
		return
	var point := stage().to_table(at)
	_nodes[_held].position = Vector3(point.x, 0.35, point.z + 0.3)
	_hover(_spot_near(at))


## The free spot under a finger, forgiving one that is a little off. A chair
## is pointed at where its cushion is, not on the floor behind it.
func _spot_near(at: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var least := 0.72
	for spot in rules.spots:
		var center := room.center(spot)
		var gap := _flat(center).distance_to(_flat(stage().to_table(at, center.y)))
		if gap < least:
			least = gap
			best = spot
	return best


func _hover(cell: Vector2i) -> void:
	_tile.visible = cell in rules.spots
	if _tile.visible:
		_tile.position = room.center(cell) + Vector3(0, 0.02, 0)
	if cell == _over:
		return
	_over = cell
	_react()


func release(at: Vector2) -> void:
	if _held == &"" or _steering:
		return
	var spot := _spot_near(at)
	var piece := _let_go()
	if _moved:
		_put(piece, spot)
	_arrange()
	_point()
	if _moved:
		_show_opinion(piece)
	else: # A tap asks them what they want, and another asks what else.
		_asked[piece] = _asked.get(piece, -1) + 1
		_think(piece, 4.0)


## Whoever just landed shows their wish if they aren't happy with the spot.
func _show_opinion(piece: StringName) -> void:
	if _moods[piece][0] == Puppet.Mood.UNMET:
		_think(piece, 1.8)


func _tile_paint() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(Cloth.color(&"milk"), 0.55)
	return mat


# --- Steering ---------------------------------------------------------------

func watch(steering: bool) -> void:
	_steering = steering
	if not steering and _held != &"" and Controls.steers():
		_let_go()
		_arrange()
	_point()


func _stop_cell() -> Vector2i:
	return rules.spots[_at] if _at < rules.spots.size() else Vector2i(-1, -1)


func _point() -> void:
	_hoop.visible = _steering and state == State.PLANNING and _held == &""
	var here := Vector3(_stops[_at].x, 0.0, _stops[_at].y)
	_hoop.position = here + Vector3(0, 0.02, 0)
	if state == State.PLANNING and _held != &"" and _steering:
		_nodes[_held].position = here + Vector3(0, 0.35, 0)
		_hover(_stop_cell())


func _under() -> StringName:
	if _at < rules.spots.size():
		return _who(_stop_cell(), plan)
	var piece := rules.pieces[_at - rules.spots.size()]
	return &"" if plan.has(piece) else piece


func move(way: Vector2i) -> bool:
	if state != State.PLANNING:
		return false
	var next := nearest(_stops, _at, way)
	if next == _at:
		return _held != &"" # Hold on to a guest instead of wandering off with them.
	_at = next
	Sounds.play(&"move")
	_point()
	return true


func hands_full() -> bool:
	return _held != &""


func confirm() -> void:
	if state == State.TROUBLE or state == State.PARTY:
		main()
	if state != State.PLANNING:
		return
	if _held == &"":
		var piece := _under()
		if piece == &"":
			Sounds.play(&"no")
			return
		_lift(piece)
		_think(piece, 1.6)
	else:
		var piece := _let_go()
		_put(piece, _stop_cell())
		_arrange()
		_show_opinion(piece)
	_point()
	changed.emit()


## The shoulder buttons jump between guests, wherever they stand.
func turn(way: int) -> void:
	if state != State.PLANNING or _held != &"":
		return
	var here := rules.pieces.find(_under())
	var piece := rules.pieces[posmod(here + way, rules.pieces.size())]
	_at = rules.spots.find(plan[piece]) if plan.has(piece) else rules.spots.size() + rules.pieces.find(piece)
	_think(piece)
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
		return [[&"back", "Never mind"], [&"confirm", "Place"]]
	var list := []
	if can_undo():
		list.append([&"undo", "Undo"])
	if plan.size() < 3:
		list.append([&"move", "Move"])
	list.append([[&"prev", &"next"], "Ask"])
	if _under() != &"":
		list.append([&"confirm", "Pick up"])
	return list


# --- The show ---------------------------------------------------------------

func _tween(node: Node) -> Tween:
	var tween := node.create_tween()
	_tweens.append(tween)
	return tween


## Waits, and says whether this is still the same performance.
func _beat(seconds: float, take: int) -> bool:
	await wait(0.05 if Party.settings.calm else seconds)
	return take == _take


func _secs(seconds: float) -> float:
	return 0.02 if Party.settings.calm else seconds


# --- The show, which party_show.gd acts out ---------------------------------

func _perform() -> void:
	pass


func stop() -> void:
	pass


func _estela_waits() -> void:
	_estela.cheering = false
	_estela.sorry = false
	_estela.tail_swing = 0.0
	_estela.position = room.estela_spot()
	_estela.rotation = Vector3(0, PI * 0.72, 0)


## Curved masking tape around her mark, so the next try is fair.
func _lay_tape() -> void:
	_clear(_tape)
	var paper := Felt.material(Color("f2e2a8"), false)
	var spot := room.center(rules.mark)
	const STRIPS := 14
	for i in STRIPS:
		var angle := TAU * (i + 0.5) / STRIPS
		var at := spot + Vector3(sin(angle), 0, cos(angle)) * 1.44
		var strip := Felt.add(_tape, Felt.box(Vector3(0.56, 0.012, 0.10)), paper, at + Vector3(0, 0.014 + 0.004 * (i % 2), 0))
		strip.rotation.y = angle + sin(i * 2.1) * 0.05
	if state != State.PLANNING:
		for strip: Node3D in _tape.get_children():
			strip.scale = Vector3.ONE * 0.01
			_tween(strip).tween_property(strip, "scale", Vector3.ONE, 0.3).set_delay(strip.get_index() * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
