class_name RunPlan
extends PartyShow
## Everybody goes somewhere in the hall the player furnished, and then the
## party happens to them. A camera goes around the whole time, and what it
## catches is what everybody posts afterwards.

## Which disaster gets the whole film, funniest first.
const FILMED: Array[StringName] = [&"bonk", &"tripped", &"sneeze", &"cannot_see"]
const MORE := {
	&"tripped": ["Papá", "I’m all right! The shoes are all right! I have lost my sole!"],
	&"cannot_see": ["Abuela", "Finally. A good seat."],
}

var _crowd: Crowd
var _studio: SubViewport
var _lens: Camera3D
var _album: Array[String] = []
var _stack: Control
var _filming := false # The whole evening is one film, so nothing on the way ends it.
var _oops := &"" # Who the disaster is happening to, from the moment it starts.
var _trail: Array = [] # Where everybody was since then, to be played backwards.
var _rewinding := false
var _borrowed: Node3D # The flowers that were sneezed on, hidden for the vase.


func _open_rules() -> PlacementRules:
	return HallRules.of(Run.made().get("decor", {}))


func _open_room() -> FiestaRoom:
	return HallRoom.from(rules, Run.made().get("decor", {}))


func _saved_places() -> Dictionary:
	return Run.made().get("places", {})


func _store_places(places: Dictionary) -> void:
	Run.made()["places"] = places


## The first time, Abuela says what the job is before anybody starts wishing.
func _introduce() -> void:
	if plan.is_empty():
		await wait(0.5)
		say("Abuela", "Now the people. Pick each one up and find them a good spot. Watch their bubbles, and remember what they told you.", &"plain", 12.0)
		while game.talking() and plan.is_empty() and _held == &"":
			await wait(0.2)
	super()


func _hall() -> HallRules:
	return rules as HallRules


func dressed_estela() -> Estela:
	var estela := Estela.new()
	add_child(estela)
	Run.dress(estela)
	return estela


func _ready() -> void:
	super()
	for pins: Node3D in get_tree().get_nodes_in_group(&"pincushion"): # Out of the balloons, while the mat is there.
		var stood := pins.position
		pins.position += Vector3(4.0, 0, -0.5)
		tree_exiting.connect(func() -> void: pins.position = stood)
	_studio = SubViewport.new()
	_studio.size = Vector2i(720, 720)
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	_lens = Camera3D.new()
	_studio.add_child(_lens)
	_stack = Control.new()
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage().add_child(_stack)
	tree_exiting.connect(_stack.queue_free)
	Portraits.take(self) # For the feed, while nobody is looking.
	var fix := StringName(Run.made().get("fix", ""))
	Run.made().erase("fix")
	if fix in rules.pieces: # Straight to whoever complained.
		await wait(1.0)
		if state == State.PLANNING:
			_think(fix, 5.0)
			say(NAMES[fix], _says(fix), &"fix", 9.0)


func heading() -> String:
	return "Who goes where"


func progress() -> String:
	return "%d of %d placed, %d let down" % [plan.size(), rules.pieces.size(), _hall().let_down(plan).size()]


## Their own words, in the clue that isn't being kept. Otherwise their first.
func _says(piece: StringName) -> String:
	var wish: String = ""
	var bothers := rules._bothers(plan, piece)
	if not bothers.is_empty():
		wish = bothers[0][2]
	elif not rules.wishes(piece).is_empty():
		wish = rules.wishes(piece)[0]
	return RunInterview.clue(piece, wish)


func _broken(piece: StringName) -> String:
	var bothers := rules._bothers(plan, piece)
	return bothers[_asked.get(piece, 0) % bothers.size()][2] if not bothers.is_empty() else ""


func _places_of(wish: String) -> Array[Vector3]:
	var hall := _hall()
	var cells: Array = []
	var high := 0.45
	match wish:
		"seat": cells = hall.chairs.keys()
		"near:food": cells = hall.food.keys()
		"near:cake", "cake": cells = [hall.cake]
		"near:balloons": cells = hall.balloons.keys()
		"far:music": cells = hall.music.keys()
		"far:garland":
			cells = hall.flowers.keys()
			high = 0.8
		"see", "walk": cells = [rules.mark]
	var found: Array[Vector3] = []
	for cell: Vector2i in cells:
		if cell.x >= 0:
			found.append(Vector3(room.center(cell).x, 0.05 if cell == rules.mark else high, room.center(cell).z))
	return found


func main_button() -> Array:
	if _rewinding:
		return ["", "", false]
	match state:
		State.PARTY, State.TROUBLE: return ["See the posts", "scrapbook", true]
		State.PLANNING: return ["Start the party", "play", _full()]
	return super()


func main() -> void:
	if state in [State.PARTY, State.TROUBLE]:
		Run.next(game)
	else:
		super()


## Once the whole film has been seen, nobody has to sit through it again.
func can_rewind() -> bool:
	return state == State.PLAYING and _oops != &"" and not _rewinding and Run.made().has("party") and stage().film.rolling


func side_button() -> Array:
	if can_rewind():
		return ["Rewind and fix it", "undo", true]
	return ["Change the plan", "undo", true] if state in [State.PARTY, State.TROUBLE] else ["", "", false]


func side() -> void:
	if can_rewind():
		_rewind()
	elif state != State.PLAYING:
		stop()


func back() -> bool:
	if _rewinding:
		return true
	if can_rewind():
		_rewind()
		return true
	return super()


## Something has started to go wrong for somebody.
func _goes_wrong(who: StringName) -> void:
	if _oops == &"":
		_oops = who
		_trail.clear()
		rebuild.emit()


func _process(delta: float) -> void:
	super(delta)
	if can_rewind():
		var now := {}
		for node: Node3D in _nodes.values() + [_estela]:
			now[node] = [node.transform, node.visible]
		_trail.append(now)


## Everything flies back to where it was before it went wrong, and then the
## one it happened to is waiting to be moved.
func _rewind() -> void:
	var who := _oops
	_rewinding = true
	_keep_page(_filmed_page(), _filmed_photo())
	_take += 1
	var take := _take
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_flying = null
	_watched = Vector3.INF
	var film := stage().film
	film.hurrying = false
	film.speed(1.0)
	film.smear_along(Vector3.RIGHT)
	film.shot(func(t: float) -> Vector3: return Vector3(lerpf(0.8, 0.0, t), lerpf(2.6, 3.4, t), lerpf(7.4, 8.4, t)), func(_t: float) -> Vector3: return Vector3(0, 0.5, -0.4),
		Vector2(40, 42), 0.8, {"smear": 0.02})
	rebuild.emit()
	Sounds.play(&"whoosh", 1.5)
	const LONG := 0.8
	var left := LONG
	while left > 0.0 and not _trail.is_empty():
		await get_tree().process_frame
		if take != _take or not is_inside_tree():
			return
		left -= get_process_delta_time()
		var then: Dictionary = _trail[int(clampf(left / LONG, 0.0, 1.0) * (_trail.size() - 1))]
		for node: Variant in then:
			if is_instance_valid(node):
				node.transform = then[node][0]
				node.visible = then[node][1]
	stop()
	if Controls.steers() and plan.has(who):
		_at = rules.spots.find(plan[who])
		_point()
	_think(who, 5.0)
	if _found[0][0] == &"bonk" and _found[0][1] == who: # What he wishes for had nothing to do with it.
		_tape_it()
		say("Estela", "My tail goes all the way out to the tape. I measured. Could somebody stand a little farther? Sorry!", &"fix", 9.0)
	else:
		say(NAMES[who], _says(who), &"fix", 9.0)


func hint() -> String:
	var words := super()
	return words.replace("press Play", "start the party").replace("press play", "start the party")


func stop() -> void:
	_oops = &""
	_trail.clear()
	_rewinding = false
	_put_flowers_back()
	_estela.visible = true
	_filming = false
	if _crowd:
		_crowd.queue_free()
		_crowd = null
	for child in _stack.get_children():
		child.queue_free()
	super()


func _in_the_way(except: Array) -> Array:
	var list := super(except)
	if _crowd:
		for seat in (room as HallRoom).seats():
			list.append([seat.origin, 0.42, 1.0])
	for cell in _hall()._high:
		list.append([room.center(cell), 0.42, 1.35])
	for cell: Vector2i in _hall().chairs:
		list.append([Vector3(room.center(cell).x, 0, room.center(cell).z), 0.45, 0.95])
	for node: Node in _hall_node().get_children(): # Whatever hangs or stands tall, wherever it was put.
		for tall: String in ["pinata", "balloon", "jukebox", "lamp", "arch"]:
			if String(node.name).begins_with(tall):
				list.append([Vector3(node.position.x, 0, node.position.z), 0.55, 2.0])
	return list


func _hall_node() -> Node3D:
	return (room as HallRoom).hall


# --- The camera that goes around --------------------------------------------

## Takes a real photo of the party from anywhere, without moving the film's
## camera, and keeps it for the feed.
func _shoot(photo_name: String, eye: Vector3, aim: Vector3, lens := 32.0) -> void:
	if DisplayServer.get_name() == "headless": # Nothing is drawn, so a blank one.
		Run.keep(photo_name, Image.create(8, 8, false, Image.FORMAT_RGB8))
		_album.append(photo_name)
		return
	_studio.world_3d = get_world_3d()
	_lens.fov = lens
	_lens.global_position = eye
	_lens.look_at(aim)
	_lens.make_current()
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	Run.keep(photo_name, _studio.get_texture().get_image())
	_album.append(photo_name)


## A spot to photograph somebody from, with nothing in between.
func _portrait_eye(face: Vector3, far: float, wanted := Vector3(0.3, 0, 1)) -> Vector3:
	return stage().film.stand(face, far, face.y + 0.25, wanted, [face], _in_the_way([]), 1.6)


func _caught(moment: StringName) -> void:
	match moment:
		&"hit": _goes_wrong(_found[0][1])
		&"flight":
			var guest := _flying.global_transform * HIPS
			_shoot("tail_hit", guest + Vector3(0.5, 0.3, 3.0), guest + Vector3(0, 0.1, 0), 34.0)
		&"punch":
			var rim := _bowl.position + Vector3(0, 0.75, 0)
			await wait(0.2)
			if is_inside_tree() and state == State.PLAYING:
				_shoot("landing_punch", rim + Vector3(0.5, 1.1, 2.9), rim + Vector3(0, 0.15, 0), 34.0)


# --- The party --------------------------------------------------------------

func _perform() -> void:
	if not _full() or state != State.PLANNING:
		return
	_let_go()
	_arrange(false)
	_take += 1
	var take := _take
	state = State.PLAYING
	(room as HallRoom).plan = plan
	_estela.position = Vector3(-1.2, 0, 4.0) # In the doorway, breathing.
	_found = rules.mishaps(plan)
	_found.sort_custom(func(a: Array, b: Array) -> bool: return _rank(a[0]) < _rank(b[0]))
	_album.clear()
	_oops = &""
	_trail.clear()
	_point()
	Sounds.party(true)
	_thinking = 0.01
	game.quiet()
	rebuild.emit()
	_clear(_threads)
	_untie()
	_crowd = Crowd.new()
	add_child(_crowd)
	_crowd.fill((room as HallRoom).seats())
	var film := stage().film
	film.roll(room.bounds().position.y)
	_filming = film.rolling
	game.watching = film.rolling
	_thought.allow(not film.rolling)
	rebuild.emit()
	if film.rolling and not await _opening(take):
		return
	if not await _entrance(take):
		return
	var first: StringName = _found[0][0] if not _found.is_empty() else &""
	if first == &"bonk":
		await _twirl(_found[0][1], take)
		return
	if not await _her_twirl(take):
		return
	match first:
		&"tripped":
			_wrap()
			_goes_wrong(&"papa")
			await _trip(take)
		&"sneeze":
			_wrap()
			_goes_wrong(_found[0][1])
			_borrow_flowers(_found[0][2][0])
			await _sneeze(_found[0][1], take)
		&"cannot_see" when _who(_found[0][2][0], plan) != &"":
			_wrap()
			_goes_wrong(&"abuela")
			await _climb(take)
		_:
			await _album_time(take)


static func _rank(disaster: StringName) -> int:
	var at := FILMED.find(disaster)
	return at if at >= 0 else 9


func _wrap() -> void:
	if not _filming:
		super()


## While it's a film, looking at something means going there with the camera:
## low, a little to one side, and creeping in.
func _frame_on(points: Array[Vector3], seconds := 0.9, margin := 2.3, tilt := -39.0) -> void:
	super(points, seconds, margin, tilt)
	var film := stage().film
	if not film.rolling:
		return
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	var heart := box.get_center()
	heart.y = clampf(heart.y, 0.55, 1.2)
	var far := maxf(Vector2(box.size.x, box.size.z).length() * 1.15 + 1.9, 3.4)
	var see: Array = points.map(func(point: Vector3) -> Vector3: return Vector3(point.x, maxf(point.y, 0.7), point.z))
	var eye := film.stand(heart, far, 1.05, Vector3(0.35, 0, 1), see, _in_the_way(_nodes.values().filter(func(node: Node3D) -> bool: return points.any(func(point: Vector3) -> bool: return _flat(point).distance_to(_flat(node.position)) < 0.5)) + [_estela]), 0.9)
	film.shot(func(t: float) -> Vector3: return eye.lerp(heart, 0.16 * t), func(_t: float) -> Vector3: return heart, Vector2(38, 34), 3.2)


## Something they made for tonight, up close. Then who is waiting. Then the
## whole hall, the way it was decorated.
func _opening(take: int) -> bool:
	var film := stage().film
	_estela.visible = false # Nobody has seen the dress yet.
	var made := _hall_piece(["cake", "feast_table", "guest_table"])
	if made:
		var top := made.global_position + Vector3(0, 0.30, 0)
		var eye := film.stand(top, 2.3, top.y + 0.42, Vector3(0.5, 0, 1), [top], _in_the_way([]), 0.6)
		var across := (eye - top).cross(Vector3.UP).normalized()
		film.shot(func(t: float) -> Vector3: return eye + across * lerpf(0.35, -0.25, t), func(_t: float) -> Vector3: return top, Vector2(26, 23), 1.7)
		if not await _beat(1.5, take):
			return false
	var early: Node3D = _nodes.get(&"cousins", _nodes.values()[0])
	_close_up(early, Vector3(0.5, 0, 1), Vector2(3.0, 2.5), Vector2(27, 25), 1.4, 0.5)
	if not await _beat(1.2, take):
		return false
	film.shot(func(t: float) -> Vector3: return Vector3(lerpf(-4.4, 0.6, t), lerpf(0.9, 3.0, t), lerpf(6.6, 8.6, t)),
		func(t: float) -> Vector3: return Vector3(lerpf(0.9, 0.2, t), 0.75, -0.6), Vector2(44, 40), 3.0)
	return await _beat(2.7, take)


## Something standing in the hall, by the first of these names there is.
func _hall_piece(names: Array) -> Node3D:
	for named: String in names:
		for node: Node in _hall_node().find_children(named + "*", "Node3D", true, false):
			return node
	return null


## Everybody has gone quiet. First her hem and her shoes, then what she sees,
## then the one who has waited longest, then her face.
func _entrance(take: int) -> bool:
	var film := stage().film
	_estela.visible = true
	if not film.rolling:
		return await super(take)
	var path := room.carpet()
	var ahead := (path[-1] - path[0]).normalized() if path.size() > 1 else Vector3.FORWARD
	var side := Vector3(-ahead.z, 0, ahead.x)
	film.light.spotlight(_estela)
	# Beside whoever is standing along her way, not inside them.
	var aside := 0.9
	var room_there := -INF
	for try_: float in [-0.9, 0.9, -1.7, 1.7]:
		var gap := INF
		for node: Node3D in _nodes.values():
			gap = minf(gap, _flat(node.position).distance_to(_flat(path[0] + ahead * 3.4 + side * try_)))
		if minf(gap, 1.1) > room_there + 0.05:
			room_there = minf(gap, 1.1)
			aside = try_
	film.shot(func(t: float) -> Vector3: return _estela.position + ahead * lerpf(3.1, 2.5, t) + side * aside + Vector3(0, 0.26, 0),
		func(t: float) -> Vector3: return _estela.position + Vector3(0, lerpf(0.24, 0.92, t), 0), Vector2(34, 38), 2.0, {"loose": 0.12})
	_estela.feel(&"hopeful")
	hop(_estela, path[0], _secs(0.6), 0.35)
	_tween(_estela).tween_property(_estela, "rotation:y", 0.0, _secs(0.5))
	if not await _beat(0.9, take):
		return false
	var walked := 0.0
	var behind := false
	const STROLL := 0.80
	for i in range(1, path.size()):
		var way := path[i] - path[i - 1]
		if not behind and walked >= 1.5:
			behind = true
			film.shot(func(t: float) -> Vector3: return _estela.position - ahead * lerpf(3.2, 2.5, t) + side * lerpf(1.6, 0.8, t) + Vector3(0, lerpf(0.7, 1.7, t), 0),
				func(_t: float) -> Vector3: return _estela.position + ahead * 1.2 + Vector3(0, 0.6, 0), Vector2(40, 34), 2.6,
				{"loose": 0.22, "focus": func(_t: float) -> Vector3: return _estela.position + Vector3(0, 0.7, 0)})
		walked += way.length()
		var walk := _tween(_estela).set_parallel()
		walk.tween_property(_estela, "position", path[i], _secs(STROLL * way.length()))
		var angle := _estela.rotation.y + angle_difference(_estela.rotation.y, atan2(-way.x, -way.z))
		walk.tween_property(_estela, "rotation:y", angle, _secs(0.25))
		if not await _beat(STROLL * way.length(), take):
			return false
	_tween(_estela).tween_property(_estela, "rotation:y", PI, _secs(0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _watching(&"abuela", 1.0, take):
		return false
	_estela.cheering = true
	Sounds.play(&"chime")
	_close_up(_estela, Vector3(0.35, 0, 1), Vector2(3.0, 2.1), Vector2(27, 25), 1.6, 0.84)
	return await _beat(1.5, take)


## Cuts to somebody's face while something happens to somebody else.
func _watching(piece: StringName, seconds: float, take: int) -> bool:
	if _nodes.has(piece):
		var who: Node3D = _nodes[piece]
		who.boing(1.5)
		if who is Guest: # It's the twirl. Nobody's allergies are ready.
			who.look(&"moved", piece == &"papa")
		_close_up(who, Vector3(0.4, 0, 1), Vector2(2.3, 1.95), Vector2(26, 25), seconds + 0.2, who.face_height() if who is Guest else 0.86)
	return await _beat(seconds, take)


## The turn she has practiced for a year, all the way round and filmed.
func _her_twirl(take: int) -> bool:
	var film := stage().film
	var filmed := film.rolling
	var heart := _estela.position + Vector3(0, 0.66, 0)
	_catch_twirl(take)
	if filmed: # Down where the skirt flies, going round against her.
		film.shot(func(t: float) -> Vector3: return heart + Vector3(sin(0.75 - t * 1.5) * 3.3, lerpf(-0.30, 0.15, t), cos(0.75 - t * 1.5) * 3.3),
			func(_t: float) -> Vector3: return heart, Vector2(34, 38), 1.5, {"loose": 0.08})
		_from_above(heart, take)
	if not await _spin(PI, PI + TAU, 2.9 if filmed else 2.3, take):
		return false
	_estela.cheering = true
	Sounds.play(&"chime", 1.25)
	if filmed:
		if not await _watching(&"papa", 0.95, take):
			return false
		_close_up(_estela, Vector3(0.2, 0, 1), Vector2(2.7, 1.95), Vector2(27, 25), 1.5, 0.84)
	return await _beat(1.3, take)


## Halfway round, straight down on the skirt as it opens like a flower.
func _from_above(heart: Vector3, take: int) -> void:
	if await _beat(1.35, take) and stage().film.rolling:
		stage().film.shot(func(t: float) -> Vector3: return heart + Vector3(0.0, lerpf(4.2, 5.4, t), 1.5), func(_t: float) -> Vector3: return heart,
			Vector2(36, 36), 1.7, {"roll": -7.0})


func _catch_twirl(take: int) -> void:
	await wait(0.02 if Party.settings.calm else 1.35)
	if take == _take:
		_shoot("the_twirl", _estela.position + Vector3(0.6, 1.35, 3.1), _estela.position + Vector3(0, 0.62, 0), 38.0)


## Swaps the flowers he's beside for a vase that knows how to be sneezed on.
func _borrow_flowers(cell: Vector2i) -> void:
	var vase := FlowerVase.new()
	add_child(vase)
	vase.position = super_center(cell)
	vase.rotation.y = PI
	_nodes[&"flowers"] = vase
	var kind := ""
	var best := 0.75
	for one: Array in (room as HallRoom).hall.flowers:
		var far := _flat(one[0].global_position).distance_to(_flat(vase.position))
		if far < best:
			best = far
			_borrowed = one[0]
			kind = one[1]
	if not _borrowed:
		return
	_borrowed.visible = false
	vase.position = _borrowed.global_position
	if kind == "flower_column": # As high as the flowers were.
		vase.position.y += 0.70
		Felt.add(vase, Felt.tube(0.15, 0.17, 0.64), Felt.material(PlaySet.CREAM), Vector3(0, -0.36, 0))
		Felt.add(vase, Felt.tube(0.22, 0.22, 0.05), Felt.material(PlaySet.CREAM), Vector3(0, -0.025, 0))
		Felt.add(vase, Felt.tube(0.22, 0.24, 0.06), Felt.material(PlaySet.CREAM), Vector3(0, -0.67, 0))


func super_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - 3.5, 0, cell.y - 2.5)


func _put_flowers_back() -> void:
	if _nodes.has(&"flowers"):
		_nodes[&"flowers"].queue_free()
		_nodes.erase(&"flowers")
	if _borrowed:
		_borrowed.visible = true
		_borrowed = null


## A disaster has played out. Instead of stopping there, the party goes on.
func _trouble(disaster: StringName, take: int) -> void:
	if take != _take:
		return
	if disaster == &"sneeze":
		var nose := _nodes[_found[0][1]].position + Vector3(0, 0.8, 0) as Vector3
		await _shoot("primo_sneeze", nose + Vector3(0.4, 0.7, 3.2), nose, 36.0)
	elif disaster == &"tripped":
		var papa := _nodes[&"papa"].position + Vector3(0, 0.4, 0) as Vector3
		await _shoot("papa_trips", papa + Vector3(0.5, 0.9, 3.0), papa, 36.0)
	if take == _take:
		await _album_time(take)


# --- The rest of the evening, a photo at a time -----------------------------

func _album_time(take: int) -> void:
	var film := stage().film
	if not film.rolling:
		film.roll(room.bounds().position.y)
	game.watching = true # Still nothing to press but Skip.
	_watched = Vector3.INF
	_flying = null
	var down := _hall().let_down(plan)
	var sorry := not down.is_empty()
	_estela.sorry = false
	_estela.cheering = not sorry
	_estela.striking = false
	_estela.position = room.center(rules.mark)
	_estela.rotation = Vector3(0, PI, 0)
	for piece in rules.pieces:
		var guest: Guest = _nodes[piece]
		var wet: bool = guest.visible and guest.position.distance_to(_bowl.position) < 1.0
		if wet:
			continue
		guest.visible = true
		guest.calm()
		guest.transform = Transform3D(Basis(Vector3.UP, PI), _seat(piece))
		guest.feel(Puppet.Mood.UNMET if down.has(String(piece)) else Puppet.Mood.MET)
		guest.dancing = not down.has(String(piece)) and piece != &"abuela" and piece != &"tio"
		if piece == &"tio":
			guest.asleep = true
	_frame_on([Vector3(-3, 0, -2), Vector3(3.4, 1.4, 2.4)] as Array[Vector3], 0.9, 1.0, -30.0)
	if film.rolling: # The floor fills up.
		film.shot(func(t: float) -> Vector3: return Vector3(lerpf(4.2, 2.6, t), lerpf(1.5, 1.1, t), 5.6), func(_t: float) -> Vector3: return Vector3(-0.3, 0.6, -0.4),
			Vector2(40, 36), 2.2)
	if "the_twirl" not in _album:
		_catch_twirl(take)
		_spin(PI, PI + TAU, 2.0, take)
	if not await _beat(1.5, take):
		return
	if _keep_page(_filmed_page(), _filmed_photo()):
		_polaroid(Run.photo(_filmed_photo()), false, Scrapbook.PAGES[_filmed_page()])
	if not down.has("papa") and _nodes[&"papa"].position.distance_to(room.center(plan[&"papa"])) < 0.1:
		if not await _shoes(take):
			return
		await _snap(&"papa_shoes", _estela.position.lerp(_nodes[&"papa"].position, 0.5) + Vector3(0, 0.55, 0), 3.0, take)
	# Everybody gets one picture, at their happiest or their worst.
	for piece in rules.pieces:
		var why: Array = down.get(String(piece), [])
		var named := _photo_of(piece, why)
		if named in _album:
			continue
		var guest: Node3D = _nodes[piece]
		var face := guest.position + Vector3(0, 0.45 if piece == &"cousins" else 0.72, 0)
		if not why.is_empty():
			_goes_wrong(piece)
		if not await _snap(StringName(named), face, 2.5, take):
			return
	# And one of everyone, at the end.
	_watched = Vector3(0.4, 1.6, 8.0)
	if not await _beat(0.6, take):
		return
	_tween(_estela).tween_property(_estela, "rotation:y", PI, _secs(0.3))
	if not await _beat(0.4, take):
		return
	var all := Vector3(0, 0.55, -0.4)
	if film.rolling:
		film.light.spotlight(null)
		film.shot(func(t: float) -> Vector3: return Vector3(lerpf(-1.6, 0.0, t), lerpf(1.3, 2.3, t), lerpf(6.6, 8.0, t)), func(_t: float) -> Vector3: return all, Vector2(42, 42), 1.6)
		if not await _beat(1.1, take):
			return
		film.flash()
	await _shoot("group_photo_messy" if sorry else "group_photo", all + Vector3(0, 4.6, 7.2), all, 48.0)
	if take != _take:
		return
	_polaroid(Run.photo("group_photo_messy" if sorry else "group_photo"), true)
	if not await _beat(1.4, take):
		return
	_filming = false
	_wrap()
	_frame_on([Vector3(-3, 0, -2), Vector3(3.4, 1.4, 2.4)] as Array[Vector3], 0.0, 1.0, -30.0)
	_finish_up(down)


## Down at the height of the shoes, then on the two faces that matter.
func _shoes(take: int) -> bool:
	var film := stage().film
	if film.rolling:
		_cut_to_faces(1.05 + 0.52 * (rules.way_to_her(plan, plan[&"papa"]).size() - 1), take)
	return await super(take)


func _cut_to_faces(after: float, take: int) -> void:
	var film := stage().film
	var papa: Node3D = _nodes[&"papa"]
	if not await _beat(after, take) or not film.rolling:
		return
	var feet := _estela.position + Vector3(0, 0.28, 0)
	var eye := film.stand(feet, 2.7, 0.42, Vector3(0.2, 0, 1), [feet], _in_the_way([papa, _estela]), 1.0)
	film.shot(func(t: float) -> Vector3: return eye.lerp(feet, 0.12 * t), func(_t: float) -> Vector3: return feet, Vector2(32, 30), 1.2)
	if await _beat(1.0, take) and film.rolling:
		_close_up(_estela, Vector3(0.2, 0, 1) - _estela.global_basis.z, Vector2(2.7, 2.2), Vector2(28, 26), 1.6, 0.82)


## The photo the feed asks for by name.
static func _photo_of(piece: StringName, why: Array) -> String:
	var data := Run.text("estela_feed")
	for reason: String in why:
		if reason != "tail":
			return data.let_down["%s:%s" % [piece, reason]].photo
	return data.happy[String(piece)].photo if why.is_empty() else "%s_after" % piece


func _snap(named: StringName, face: Vector3, far: float, take: int) -> bool:
	var eye := _portrait_eye(face, far)
	var film := stage().film
	if film.rolling: # We see what the camera saw, a moment before the flash.
		film.shot(func(t: float) -> Vector3: return face + (eye - face) * lerpf(1.12, 0.94, t), func(_t: float) -> Vector3: return face, Vector2(30, 28), 1.4)
		if not await _beat(0.75, take):
			return false
		film.flash()
	await _shoot(String(named), eye, face, 34.0)
	if take != _take or not is_inside_tree():
		return false
	_polaroid(Run.photo(String(named)), false, Scrapbook.PAGES[named] if _keep_page(named, String(named)) else "")
	return await _beat(0.62, take)


## The disaster that got the whole film, as a page in the scrapbook.
func _filmed_page() -> StringName:
	if _found.is_empty():
		return &""
	match _found[0][0]:
		&"bonk": return StringName("punch_%s" % _found[0][1])
		&"sneeze": return &"primo_sneeze"
		&"tripped": return &"papa_trips"
	return &"" # The others have their picture taken later, like everybody.


func _filmed_photo() -> String:
	return "landing_punch" if _found and _found[0][0] == &"bonk" else String(_filmed_page())


## Puts a photo from tonight in the scrapbook. True if that page was empty.
func _keep_page(page: StringName, photo_name: String) -> bool:
	if not Scrapbook.PAGES.has(page) or photo_name not in _album or Scrapbook.page(page):
		return false
	var photo := Run.photo(photo_name)
	return photo != null and Scrapbook.paste(page, photo.get_image())


## A print lands on the pile in the corner. A new page for the scrapbook has
## its name written underneath.
func _polaroid(texture: Texture2D, big := false, title := "") -> void:
	Sounds.play(&"snip", 0.6)
	if not texture:
		return
	if big:
		game.flash()
	var side := stage().size.y * (0.62 if big else 0.36)
	var print_ := Panel.new()
	var card := StyleBoxFlat.new()
	card.bg_color = Color("fffaf0")
	card.set_corner_radius_all(6)
	card.shadow_color = Color(0.2, 0.05, 0.2, 0.3)
	card.shadow_size = 10
	print_.add_theme_stylebox_override("panel", card)
	print_.size = Vector2(side, side * (1.14 if title == "" else 1.3))
	print_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2.ONE * side * 0.05
	picture.size = Vector2.ONE * side * 0.9
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_.add_child(picture)
	if title != "":
		var words := Cloth.words(title, &"small", Cloth.color(&"words"))
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.add_theme_constant_override("line_spacing", -4)
		words.position = Vector2(side * 0.04, side * 0.96)
		words.size = Vector2(side * 0.92, side * 0.32)
		print_.add_child(words)
	_stack.add_child(print_)
	print_.pivot_offset = print_.size / 2.0
	var n := _stack.get_child_count()
	var room_ := stage().size
	var to := (room_ - print_.size) / 2.0 if big else Vector2(room_.x - side * (1.12 + 0.16 * (n % 3)), room_.y * 0.08 + side * 0.16 * (n % 4))
	print_.position = to
	print_.rotation = 0.0 if big else sin(n * 2.3) * 0.14
	if not Party.settings.calm:
		var drop := print_.create_tween().set_parallel()
		drop.tween_property(print_, "position", to, 0.28).from(to + Vector2(80, -room_.y * 0.7)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		drop.tween_property(print_, "rotation", print_.rotation, 0.28).from(0.6)


func _finish_up(down: Dictionary) -> void:
	game.watching = false
	_watched = Vector3.INF
	_oops = &""
	_trail.clear()
	_keep_page(_filmed_page(), _filmed_photo())
	var her := {}
	var moments := []
	if Run.pick("dress") == "gown":
		moments.append("gown")
	else:
		her["gown"] = true
	if Run.pick("music") == "records":
		moments.append("records")
	else:
		her["records"] = true
	if _hall().sees_flowers(plan):
		moments.append("garland")
	else:
		her["garland"] = true
	if Run.pick("tail") == "ribbon":
		moments.append("ribbon")
	if down.is_empty():
		moments.append("foco_in_photo")
	var upset := down.duplicate(true)
	if not her.is_empty():
		upset["estela"] = her.keys()
	var landing := {}
	if "landing_punch" in _album:
		landing[String(_found[0][1])] = "punch"
	Run.made()["party"] = {"upset": upset, "landing": landing, "moments": moments, "photos": _album.duplicate(), "seed": randi() % 10000}
	state = State.PARTY
	print("The party: ", JSON.stringify(Run.made().party))
	Party.save()
	_estela.cheering = down.is_empty()
	_estela.sorry = not down.is_empty()
	_confetti.restart()
	Sounds.play(&"fanfare", 1.0 if down.is_empty() else 0.85)
	Controls.buzz(0.8, 0.4)
	if down.is_empty():
		say("Abuela", "I saw everything. I saw every bit of it. Give me that handkerchief, your father’s is full.", &"done", 14.0)
		(_nodes[&"abuela"] as Guest).look(&"moved", true)
	else:
		say("Abuela", "Well. Nobody will forget it. Come, let’s see what they’re saying about us.", &"fix", 14.0)
	rebuild.emit()


func prompts() -> Array:
	return super() if state == State.PLANNING else []
