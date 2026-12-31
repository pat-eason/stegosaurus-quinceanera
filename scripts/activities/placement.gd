class_name Placement
extends Activity
## The puzzle: put everyone on the floor, watching how each spot suits them,
## then press play and watch her entrance go beautifully or very wrong.

enum State { PLANNING, PLAYING, TROUBLE, PARTY }

const NAMES := {&"abuela": "Abuela", &"primo": "Primo", &"flowers": "Flowers", &"tia": "Tía", &"papa": "Papá",
	&"madrina": "Madrina", &"cousins": "Cousins", &"tio": "Tío", &"cake": "Cake"}
## One spoken line with the wordless bubble.
const SAYS := {
	&"abuela": "I came to see mija twirl. I want nobody's head in the way.",
	&"primo": "Flowers? No, no. I'm fine. I'b fide. Achoo.",
	&"flowers": "They smell wonderful. That's the problem.",
}
const TOLD := {
	&"bonk": ["Estela", "PRIMO! I'm so sorry! My tail does that!"],
	&"petals": ["Estela", "The flowers! I can put them back. Can I put them back?"],
	&"sneeze": ["Primo", "Ah… ah… ACHÚ! …Sorry, everyone."],
	&"cannot_see": ["Abuela", "Ah, much better. Best seat in the house."],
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
var _leftovers := Node3D.new()
var _tape := Node3D.new()
var _tile: MeshInstance3D
var _confetti: CPUParticles3D
var _thought := Thought.new()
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
	rules = PlacementRules.open(int(Party.made.puzzle))
	room = FiestaRoom.create(rules)
	add_child(room)
	_frame_room(0.0)
	_bowl = PunchBowl.new()
	_bowl.position = room.bowl_spot()
	add_child(_bowl)
	_estela = dressed_estela()
	for piece in rules.pieces:
		var node: Node3D = FlowerVase.new() if piece == &"flowers" else Guest.create(piece)
		add_child(node)
		node.rotation.y = PI
		_nodes[piece] = node
		_moods[piece] = [Puppet.Mood.WAITING, Vector2i(-1, -1)]
	for node: Node3D in [_threads, _leftovers, _tape, _thought]:
		add_child(node)
	_tile = Felt.add(self, Felt.box(Vector3(0.94, 0.02, 0.94)), _tile_paint())
	_tile.visible = false
	_hoop = make_hoop(0.46)
	_build_confetti()
	for spot in rules.spots:
		_stops.append(_flat(room.center(spot)))
	for i in rules.pieces.size():
		_stops.append(_flat(room.waiting(i)))
	_at = rules.spots.size()
	var saved: Dictionary = Party.made.places.get(str(int(Party.made.puzzle)), {})
	for piece: String in saved:
		var cell := Vector2i(int(saved[piece][0]), int(saved[piece][1]))
		if StringName(piece) in rules.pieces and cell in rules.spots:
			plan[StringName(piece)] = cell
	if Party.made.taped:
		_lay_tape()
	_estela_waits()
	_arrange(false)
	_introduce()


## Each guest shows their wish once, so nobody has to know to ask.
func _introduce() -> void:
	if not plan.is_empty():
		return
	await wait(1.0)
	for piece in rules.pieces:
		if not rules.wishes(piece).is_empty():
			if state != State.PLANNING or _held != &"" or not plan.is_empty():
				return
			_think(piece, 2.4)
			await wait(2.7)


func heading() -> String:
	return rules.puzzle.moment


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
			hop(node, to, 0.22, 0.3).tween_callback(func() -> void: node.boing())
		else:
			node.position = to
	_react()
	changed.emit()


func _save_places() -> void:
	var places := {}
	for piece: StringName in plan:
		places[String(piece)] = [plan[piece].x, plan[piece].y]
	Party.made.places[str(int(Party.made.puzzle))] = places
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


## A happy guest's patch is closed with blanket stitch. An unhappy one trails a
## loose thread to whatever is wrong.
func _sew_feelings(now: Dictionary) -> void:
	_clear(_threads)
	for piece in rules.pieces:
		if not now.has(piece) or rules.wishes(piece).is_empty():
			continue
		var here := room.center(now[piece])
		if _moods[piece][0] == Puppet.Mood.MET:
			_blanket(here)
		elif _moods[piece][1].x >= 0:
			_loose_thread(here, room.center(_moods[piece][1]))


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
	var length := from.distance_to(to) - 0.52
	var last := start
	var steps := int(length / 0.036)
	for i in range(1, steps + 1):
		var t := i / float(steps)
		var here := start + along * length * t + aside * sin(t * PI * 3.0) * 0.13 * sin(t * PI) + Vector3(0, 0.03 + sin(t * PI) * 0.05, 0)
		if i % 4 < 2:
			places.append(Transform3D(Basis(Vector3.UP, -_flat(here - last).angle()), (here + last) / 2.0))
		last = here
	# A curl at the far end, pointing at the trouble.
	for i in 9:
		var angle := TAU * i / 9.0
		places.append(Transform3D(Basis(Vector3.UP, -angle - PI / 2), last + along * 0.09 + Vector3(cos(angle), 0, sin(angle)) * 0.10))
	Felt.stitches(_threads, places, Vector3(0.10, 0.052, 0.052), Cloth.color(&"tomato"))


func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


## A bubble with a picture of what they want. One at a time, or it's noise.
func _think(piece: StringName, seconds := 2.0) -> void:
	var wishes := rules.wishes(piece)
	if wishes.is_empty():
		return
	_thinker = piece
	_thinking = seconds
	_thought.show_wish(wishes[0], _moods[piece][0] != Puppet.Mood.UNMET)
	_nodes[piece].boing(2.5)


func _process(delta: float) -> void:
	if _thinking > 0.0:
		_thinking -= delta
		if _thinking <= 0.0:
			_thought.go_away()
	if _thinker != &"":
		_thought.position = _nodes[_thinker].position + Vector3(0.12, 1.45, 0)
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
		State.PLAYING: return ["Stop", "undo", true]
		State.TROUBLE: return ["Fix it", "undo", true]
		State.PARTY: return ["Finish", "done", true]
	return ["Play", "play", _full()]


func main() -> void:
	match state:
		State.PLANNING: _perform()
		State.PARTY: left.emit()
		_: stop()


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
		return "Tap anyone, and they'll show you what they want."
	_let_go()
	var answer: Dictionary = rules.answer(plan)[0]
	for piece in rules.pieces:
		if plan.get(piece) != answer[piece]:
			_put(piece, answer[piece])
			_arrange()
			return "Let me. %s there." % NAMES[piece]
	return "There. Now press play."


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
		_nodes[piece].carried = true


func _let_go() -> StringName:
	var piece := _held
	_held = &""
	_over = Vector2i(-1, -1)
	_tile.visible = false
	if piece != &"" and _nodes[piece] is Guest:
		_nodes[piece].carried = false
	return piece


func drag(at: Vector2) -> void:
	if _held == &"" or _steering:
		return
	_moved = _moved or at.distance_to(_pressed) > 8.0
	if not _moved:
		return
	var point := stage().to_table(at)
	_nodes[_held].position = Vector3(point.x, 0.35, point.z + 0.3)
	_hover(_spot_near(point))


## The free floor under a point, forgiving a finger that is a little off.
func _spot_near(point: Vector3) -> Vector2i:
	var best := Vector2i(-1, -1)
	var least := 0.72
	for spot in rules.spots:
		var gap := _flat(room.center(spot)).distance_to(_flat(point))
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
	var spot := _spot_near(stage().to_table(at))
	var piece := _let_go()
	if _moved:
		_put(piece, spot)
	_arrange()
	_point()
	if _moved:
		_show_opinion(piece)
	else: # A tap asks them what they want.
		_think(piece)
		if SAYS.has(piece):
			say(NAMES[piece], SAYS[piece], &"plain", 4.0)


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
		return [[&"confirm", "Put down"], [&"back", "Never mind"]]
	var list := []
	if _under() != &"":
		list.append([&"confirm", "Pick up %s" % NAMES[_under()]])
	list.append([[&"prev", &"next"], "Ask everyone"])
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


## Acts out the plan. The same plan always goes the same way, and only the
## first thing to go wrong plays in full.
func _perform() -> void:
	if not _full() or state != State.PLANNING:
		return
	_let_go()
	_arrange(false)
	_take += 1
	var take := _take
	state = State.PLAYING
	_found = rules.mishaps(plan)
	_point()
	Party.made.tries += 1
	Party.save()
	Sounds.party(true)
	_thinking = 0.01
	game.quiet()
	rebuild.emit()
	_clear(_threads)
	var first: StringName = _found[0][0] if not _found.is_empty() else &""
	if first == &"sneeze":
		await _sneeze(_found[0][1], take)
		return
	if not await _entrance(take):
		return
	if first in [&"bonk", &"petals"]:
		await _twirl(_found[0][1], take)
		return
	if not await _spin(PI, PI + TAU, 1.5, take):
		return
	if first == &"cannot_see":
		await _climb(take)
	else:
		_party()


## Shows the final picture, with a thread from cause to victim, until the
## player is ready to fix it.
func _trouble(disaster: StringName, take: int) -> void:
	state = State.TROUBLE
	Controls.buzz(0.4, 0.2)
	var told: Array = TOLD.get(disaster, ["Estela", "Oh no."])
	rebuild.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	if take != _take:
		return
	var fresh := Scrapbook.paste(StringName("placing_%s" % disaster), stage().photo())
	Sounds.play(&"snip", 0.6) # The camera.
	say(told[0], told[1] + ("  (New scrapbook photo!)" if fresh else ""), &"fix", 60.0)


func stop() -> void:
	_take += 1
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	Sounds.play(&"fold", 0.8)
	game.quiet()
	state = State.PLANNING
	Sounds.party(false)
	_flying = null
	_watched = Vector3.INF
	_clear(_leftovers)
	_bowl.dry()
	for piece: StringName in _nodes:
		var node: Node3D = _nodes[piece]
		node.transform = Transform3D(Basis(Vector3.UP, PI), node.position)
		if node is Guest:
			node.calm()
			if node.puppet() is Primo:
				var primo: Primo = node.puppet()
				primo.flung = false
				primo.soaked = false
				primo.sneeze = 0.0
		else:
			node.regrow()
		node.boing(4.0) # Shaking it off.
	_moods.clear()
	for piece in rules.pieces:
		_moods[piece] = [-1, Vector2i(-1, -1)]
	_estela_waits()
	_frame_room()
	_arrange()
	_point()
	rebuild.emit()
	if Controls.steers():
		if not _found.is_empty() and plan.has(_found[0][1]):
			_at = rules.spots.find(plan[_found[0][1]])
		stage().grab_focus()


func _estela_waits() -> void:
	_estela.cheering = false
	_estela.sorry = false
	_estela.tail_swing = 0.0
	_estela.position = room.estela_spot()
	_estela.rotation = Vector3(0, PI * 0.72, 0)


func _entrance(take: int) -> bool:
	var path := room.carpet()
	hop(_estela, path[0], _secs(0.6), 0.35)
	_tween(_estela).tween_property(_estela, "rotation:y", 0.0, _secs(0.5))
	if not await _beat(0.75, take):
		return false
	for i in range(1, path.size()):
		var way := path[i] - path[i - 1]
		var walk := _tween(_estela).set_parallel()
		walk.tween_property(_estela, "position", path[i], _secs(0.42 * way.length()))
		var angle := _estela.rotation.y + angle_difference(_estela.rotation.y, atan2(-way.x, -way.z))
		walk.tween_property(_estela, "rotation:y", angle, _secs(0.25))
		if not await _beat(0.42 * way.length(), take):
			return false
	# Turns to beam at everyone.
	_tween(_estela).tween_property(_estela, "rotation:y", PI, _secs(0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_estela.cheering = true
	Sounds.play(&"chime")
	return await _beat(0.8, take)


## One turn on her mark. Her tail points along (sin, cos) of her angle.
func _spin(from: float, to: float, seconds: float, take: int) -> bool:
	_estela.cheering = false
	Sounds.play(&"whoosh")
	var spin := _tween(_estela).set_parallel()
	spin.tween_property(_estela, "rotation:y", to, _secs(seconds)).from(from).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	spin.tween_property(_estela, "tail_swing", 0.0, _secs(seconds)).from(-0.3)
	return await _beat(seconds + 0.2, take)


## The angle she must reach for her tail to touch a cell.
func _angle_to(cell: Vector2i) -> float:
	var way := cell - rules.mark
	return fposmod(atan2(way.x, way.y), TAU)


func _twirl(victim: StringName, take: int) -> void:
	var struck: Node3D = _nodes[victim]
	var contact := _angle_to(plan[victim])
	while contact < PI + 0.5:
		contact += TAU
	var over := struck.position.lerp(_bowl.position, 0.5)
	var points: Array[Vector3] = [_estela.position, struck.position, _bowl.position, Vector3(over.x, 1.85, over.z)]
	_frame_on(points, 0.75, 0.9, -34.0)
	# Build-up: the tail is slow to stop. The victim follows it, left and right.
	_flying = null
	_estela.cheering = true
	var drift := _tween(_estela)
	for way: float in [0.28, -0.38]:
		drift.tween_property(_estela, "tail_swing", way, _secs(0.45)).set_trans(Tween.TRANS_SINE)
	drift.parallel().tween_property(_estela, "rotation:y", PI - 0.95, _secs(0.45)).set_trans(Tween.TRANS_SINE)
	var tail := _estela.skeleton.find_bone("tail4")
	for i in 11:
		_watched = _estela.skeleton.global_transform * _estela.skeleton.get_bone_global_pose(tail).origin
		if not await _beat(0.09, take):
			return
	struck.boing(-3.0) # Oh. Oh no.
	Sounds.play(&"gasp")
	if not await _beat(0.34, take):
		return
	# Hit: the tail comes all the way round, and holds on contact.
	_estela.cheering = false
	Sounds.play(&"whoosh")
	var strike := maxf(0.32, 0.12 * (contact - PI + 0.95))
	_estela.striking = true # A straight tail, so it plainly touches him.
	_tween(_estela).tween_property(_estela, "tail_swing", 0.0, _secs(0.12)).set_delay(_secs(strike - 0.12))
	_tween(_estela).tween_property(_estela, "rotation:y", contact, _secs(strike)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _beat(strike, take):
		return
	# On twos she may still hold the pose before the hit. Nothing gets bonked
	# until the frame where her tail is seen to land.
	while true:
		await get_tree().process_frame
		if take != _take:
			return
		if Pace.ticks(get_process_delta_time()):
			break
	Sounds.play(&"bonk")
	Controls.buzz(1.0, 0.25)
	if struck is FlowerVase:
		await _petals(struck, take)
		return
	var guest: Guest = struck
	var out := Vector3(plan[victim].x - rules.mark.x, 0, plan[victim].y - rules.mark.y).normalized()
	if guest.puppet() is Primo:
		(guest.puppet() as Primo).flung = true
	_flying = guest
	guest.carried = true
	guest.transform = _tumble(guest.position + out * 0.05, guest.basis * Basis.from_scale(Vector3(1.2, 0.75, 1.2)), out, 0.35)
	if not await _beat(0.23, take):
		return
	_estela.striking = false
	guest.scale = Vector3.ONE
	_tween(_estela).tween_property(_estela, "rotation:y", ceilf((contact - PI) / TAU) * TAU + PI, _secs(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sounds.play(&"boing", 1.3)
	await _fly_to_punch(guest, take)


## A turn about the hips, tipping over in the direction of travel.
func _tumble(at: Vector3, facing: Basis, way: Vector3, angle: float) -> Transform3D:
	var tip := Basis(Vector3.UP.cross(way).normalized(), angle) * facing
	return Transform3D(tip, at + HIPS - tip * HIPS)


func _fly_to_punch(guest: Guest, take: int) -> void:
	var from := guest.position
	var facing := Basis(Vector3.UP, PI)
	var to := _bowl.position + Vector3(0, PunchBowl.SURFACE - 0.25, 0)
	var way := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	_tween(guest).tween_method(func(t: float) -> void:
		var here := from.lerp(to, t) + Vector3(0, 4.0 * t * (1.0 - t) * 1.10, 0)
		guest.transform = _tumble(here, facing, way, 0.35 + t * (TAU + PI - 0.35)), 0.0, 1.0, _secs(0.88))
	if not await _beat(0.88, take):
		return
	Sounds.play(&"splash")
	Controls.buzz(1.0, 0.4)
	_bowl.splash(1.0)
	for piece: StringName in _nodes:
		if _nodes[piece] != guest:
			_nodes[piece].boing(-3.5)
	_estela.sorry = true
	var guilt := atan2(_estela.position.x - to.x, _estela.position.z - to.z)
	_tween(_estela).tween_property(_estela, "rotation:y", _estela.rotation.y + clampf(angle_difference(_estela.rotation.y, guilt), -0.85, 0.85), _secs(0.28)).set_trans(Tween.TRANS_SINE)
	# Only his feet show, kicking.
	var dive := Basis(Vector3.RIGHT, PI) * facing
	var above := _bowl.position + Vector3(0, PunchBowl.SURFACE + 0.55, 0.1)
	for i in 11:
		guest.transform = Transform3D(Basis(Vector3.BACK, sin(i * 2.4) * 0.30) * dive, above - Vector3(0, maxf(i - 4, 0) * 0.14, 0))
		if not await _beat(0.085, take):
			return
	guest.visible = false
	if not await _beat(0.55, take): # Nothing at all.
		return
	_bowl.bubble()
	Sounds.play(&"blub")
	if not await _beat(0.65, take):
		return
	# And up he comes.
	guest.visible = true
	var seat := _bowl.position + Vector3(0, PunchBowl.SURFACE - 0.50, 0.22)
	guest.transform = Transform3D(Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.UP, PI * 0.96), seat - Vector3(0, 0.9, 0))
	if guest.puppet() is Primo:
		(guest.puppet() as Primo).flung = false
		(guest.puppet() as Primo).soaked = true
	_bowl.splash(0.12)
	Sounds.play(&"pop", 0.7)
	_tween(guest).tween_property(guest, "position", seat, _secs(0.24)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _beat(0.64, take):
		return
	if guest.puppet() is Primo:
		(guest.puppet() as Primo).blink()
	if not await _beat(0.35, take):
		return
	_react_nearest(guest)
	var points: Array[Vector3] = [_bowl.position, _estela.position + Vector3(0, 1.0, 0)]
	_frame_on(points, 0.65, 1.7, -35.0)
	if not await _beat(1.2, take):
		return
	var home := room.center(plan[_found[0][1]])
	_leave_mark(home)
	_loose_thread(home, _estela.position)
	if not Party.made.taped:
		Party.made.taped = true
		Party.save()
		_lay_tape()
		Sounds.play(&"paper")
	_trouble(&"bonk", take)


func _react_nearest(guest: Node3D) -> void:
	var best: Node3D
	for piece: StringName in _nodes:
		var other: Node3D = _nodes[piece]
		if other is Guest and other != guest and (not best or other.position.distance_to(guest.position) < best.position.distance_to(guest.position)):
			best = other
	if best:
		var way := guest.position - best.position
		_tween(best).tween_property(best, "rotation:y", lerp_angle(PI, atan2(-way.x, -way.z), 0.6), 0.25)
		best.boing(3.0)


## A faded cut-out of felt where somebody used to stand.
func _leave_mark(at: Vector3) -> void:
	var gone := Felt.material(Color("a9c9c4"), false)
	Felt.add(_leftovers, Cutout.extrude(Cutout.circle(0.33, 30, 7, 0.02), 0.012), gone, at + Vector3(0, 0.004, 0))
	Felt.stitch_ring(_leftovers, at + Vector3(0, 0.022, 0), 0.27, 16, Vector3(0.06, 0.016, 0.02))
	for side: int in [-1, 1]: # Two little footprints.
		Felt.add(_leftovers, Felt.ball(0.075), Felt.material(Color("7fa8a4"), false), at + Vector3(0.1 * side, 0.018, 0.02), Vector3(0.8, 0.12, 1.35))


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


func _petals(vase: FlowerVase, take: int) -> void:
	vase.boing(-4.0)
	if not await _beat(0.17, take):
		return
	vase.burst()
	Sounds.play(&"boing", 1.4)
	_tween(_estela).tween_property(_estela, "rotation:y", ceilf((_estela.rotation.y - PI) / TAU) * TAU + PI, _secs(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not await _beat(1.0, take):
		return
	_estela.sorry = true
	Sounds.play(&"gasp")
	if not await _beat(1.0, take):
		return
	_loose_thread(vase.position, _estela.position)
	if not Party.made.taped:
		Party.made.taped = true
		Party.save()
		_lay_tape()
	_trouble(&"petals", take)


func _sneeze(who: StringName, take: int) -> void:
	var guest: Guest = _nodes[who]
	var vase: FlowerVase = _nodes[&"flowers"]
	var points: Array[Vector3] = [guest.position, vase.position]
	_frame_on(points, 0.8, 2.6)
	var primo := guest.puppet() as Primo
	_watched = guest.position + Vector3(0, 0.9, 0)
	vase.puff_toward(guest.position + Vector3(0, 0.85, 0.2))
	if not await _beat(0.9, take):
		return
	for swell: float in [0.5, 1.0]:
		Sounds.play(&"ah", 0.8 + swell * 0.4)
		_tween(primo).tween_property(primo, "sneeze", swell, _secs(0.4))
		guest.boing(2.0)
		if not await _beat(0.62, take):
			return
	primo.sneeze = -1.0
	Sounds.play(&"achoo")
	Controls.buzz(1.0, 0.3)
	guest.boing(-5.0)
	vase.go_bald()
	var here: Vector2i = plan[who]
	for piece in rules.pieces:
		if piece == who or not plan[piece] in rules.beside(here) or not _nodes[piece] is Guest:
			continue
		var blown: Guest = _nodes[piece]
		var away := (blown.position - guest.position).normalized()
		blown.boing(-3.0)
		_tween(blown).tween_property(blown, "position", blown.position + away * 0.85, _secs(0.4)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween(blown).tween_property(blown, "rotation:x", -0.35 * signf(away.z if absf(away.z) > 0.5 else 1.0), _secs(0.3))
	var recoil := (guest.position - vase.position).normalized() * 0.4
	_tween(guest).tween_property(guest, "position", guest.position + recoil, _secs(0.35)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not await _beat(1.1, take):
		return
	primo.sneeze = 0.0
	if not await _beat(0.5, take):
		return
	_loose_thread(guest.position, vase.position)
	_trouble(&"sneeze", take)


func _climb(take: int) -> void:
	var abuela: Guest = _nodes[&"abuela"]
	var tall := _who(_found[0][2][0], plan)
	var blocker: Node3D = _nodes[tall]
	var points: Array[Vector3] = [abuela.position, blocker.position + Vector3(0, 1.0, 0), _estela.position]
	_frame_on(points, 0.8)
	for way: float in [0.4, -0.4]: # She leans. So do they.
		_tween(blocker).tween_property(blocker, "rotation:z", way * 0.7, _secs(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sounds.play(&"hmm", 1.0 if way > 0.0 else 1.15)
		if not await _beat(0.62, take):
			return
	_tween(blocker).tween_property(blocker, "rotation:z", 0.0, _secs(0.15))
	var top := blocker.position + Vector3(0, 0.88, 0.05)
	hop(abuela, top, _secs(0.55), 0.7)
	Sounds.play(&"boing")
	if not await _beat(0.58, take):
		return
	Sounds.play(&"deep_pat")
	blocker.boing(-6.0)
	abuela.boing(-3.0)
	if not await _beat(0.5, take):
		return
	abuela.dancing = true
	_leave_mark(room.center(plan[&"abuela"]))
	_loose_thread(room.center(plan[&"abuela"]), blocker.position)
	if not await _beat(0.9, take):
		return
	_trouble(&"cannot_see", take)


func _party() -> void:
	state = State.PARTY
	var number := int(Party.made.puzzle)
	if number not in Party.made.solved:
		Party.made.solved.append(number)
	Party.save()
	Sounds.play(&"fanfare")
	Controls.buzz(0.8, 0.5)
	_confetti.restart()
	_estela.cheering = true
	var points: Array[Vector3] = [_estela.position + Vector3(0, 1.2, 0)]
	for piece: StringName in _nodes:
		points.append(_nodes[piece].position)
		_nodes[piece].boing(4.0)
		if _nodes[piece] is Guest:
			_nodes[piece].dancing = true
	_frame_on(points, 1.1, 1.0, -37.0)
	_sew_feelings(plan)
	say("Abuela", "She missed everybody. I'm not crying, you're crying.", &"done", 12.0)
	rebuild.emit()


func _build_confetti() -> void:
	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 220
	_confetti.lifetime = 3.2
	_confetti.explosiveness = 0.9
	_confetti.position = room.center(rules.mark) + Vector3(0.8, 1.9, 1.0)
	_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_confetti.emission_box_extents = Vector3(2.6, 0.2, 2.2)
	_confetti.spread = 60.0
	_confetti.initial_velocity_min = 1.0
	_confetti.initial_velocity_max = 2.6
	_confetti.gravity = Vector3(0, -2.6, 0)
	_confetti.angular_velocity_min = -300.0
	_confetti.angular_velocity_max = 300.0
	var paper := BoxMesh.new()
	paper.size = Vector3(0.10, 0.014, 0.07)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	paper.material = mat
	_confetti.mesh = paper
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray([PlaySet.CORAL, PlaySet.GOLD, PlaySet.TEAL, PlaySet.LILAC])
	_confetti.color_initial_ramp = colors
	add_child(_confetti)
