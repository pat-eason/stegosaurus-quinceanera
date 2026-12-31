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
var _borrowed: Node3D # The flowers that were sneezed on, hidden for the vase.


func _open_rules() -> PlacementRules:
	return HallRules.of(Run.made().get("decor", {}))


func _open_room() -> FiestaRoom:
	return HallRoom.from(rules, Run.made().get("decor", {}))


func _saved_places() -> Dictionary:
	return Run.made().get("places", {})


func _store_places(places: Dictionary) -> void:
	Run.made()["places"] = places


func _hall() -> HallRules:
	return rules as HallRules


func dressed_estela() -> Estela:
	var estela := Estela.new()
	add_child(estela)
	Run.dress(estela)
	return estela


func _ready() -> void:
	super()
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


func _think(piece: StringName, seconds := 2.0) -> void:
	var wishes := rules.wishes(piece)
	if wishes.is_empty():
		return
	var bothers := rules._bothers(plan, piece)
	_thinker = piece
	_thinking = seconds
	_thought.show_wish(bothers[0][2] if not bothers.is_empty() else wishes[0], _moods[piece][0] != Puppet.Mood.UNMET)
	_nodes[piece].boing(2.5)


func main_button() -> Array:
	match state:
		State.PARTY, State.TROUBLE: return ["See the posts", "scrapbook", true]
		State.PLANNING: return ["Start the party", "play", _full()]
	return super()


func main() -> void:
	if state in [State.PARTY, State.TROUBLE]:
		Run.next(game)
	else:
		super()


func side_button() -> Array:
	return ["Change the plan", "undo", true] if state in [State.PARTY, State.TROUBLE] else ["", "", false]


func side() -> void:
	stop()


func hint() -> String:
	var words := super()
	return words.replace("press Play", "start the party").replace("press play", "start the party")


func stop() -> void:
	_put_flowers_back()
	if _crowd:
		_crowd.queue_free()
		_crowd = null
	for child in _stack.get_children():
		child.queue_free()
	super()


func _in_the_way(except: Array) -> Array:
	var list := super(except)
	for cell in _hall()._high:
		list.append([room.center(cell), 0.42, 1.35])
	for cell: Vector2i in _hall().chairs:
		list.append([Vector3(room.center(cell).x, 0, room.center(cell).z), 0.45, 0.95])
	return list


# --- The camera that goes around --------------------------------------------

## Takes a real photo of the party from anywhere, without moving the film's
## camera, and keeps it for the feed.
func _shoot(photo_name: String, eye: Vector3, aim: Vector3, lens := 32.0) -> void:
	if DisplayServer.get_name() == "headless":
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
	return stage().film.stand(face, far, face.y + 0.25, wanted, [face], _in_the_way([]), 3.0)


func _caught(moment: StringName) -> void:
	match moment:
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
	_point()
	Sounds.party(true)
	_thinking = 0.01
	game.quiet()
	rebuild.emit()
	_clear(_threads)
	_crowd = Crowd.new()
	add_child(_crowd)
	_crowd.fill((room as HallRoom).seats())
	var film := stage().film
	film.roll(room.bounds().position.y)
	game.watching = film.rolling
	_thought.visible = not film.rolling
	rebuild.emit()
	if film.rolling: # The whole hall first, the way it was decorated.
		film.shot(func(t: float) -> Vector3: return Vector3(lerpf(-2.6, 0.4, t), lerpf(3.4, 2.7, t), 9.4), func(_t: float) -> Vector3: return Vector3(0.2, 0.7, 0), Vector2(46, 42), 2.6)
		if not await _beat(2.4, take):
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
			await _trip(take)
		&"sneeze":
			_wrap()
			_borrow_flowers(_found[0][2][0])
			await _sneeze(_found[0][1], take)
		&"cannot_see" when _who(_found[0][2][0], plan) != &"":
			_wrap()
			await _climb(take)
		_:
			await _album_time(take)


static func _rank(disaster: StringName) -> int:
	var at := FILMED.find(disaster)
	return at if at >= 0 else 9


## The turn she has practiced for a year, all the way round and filmed.
func _her_twirl(take: int) -> bool:
	var film := stage().film
	if film.rolling:
		var heart := _estela.position + Vector3(0, 0.72, 0)
		film.shot(func(t: float) -> Vector3: return heart + Vector3(sin(t * 1.1 - 0.35) * 3.9, lerpf(0.35, 1.1, t), cos(t * 1.1 - 0.35) * 3.9),
			func(_t: float) -> Vector3: return heart, Vector2(32, 36), 2.6, {"loose": 0.1})
	_catch_twirl(take)
	if not await _spin(PI, PI + TAU, 2.3, take):
		return false
	_estela.cheering = true
	Sounds.play(&"chime", 1.25)
	if film.rolling:
		_close_up(_estela, Vector3(0.2, 0, 1), Vector2(3.0, 2.3), Vector2(30, 27), 1.3, 0.95)
	return await _beat(1.2, take)


func _catch_twirl(take: int) -> void:
	await wait(0.02 if Party.settings.calm else 1.35)
	if take == _take:
		_shoot("the_twirl", _estela.position + Vector3(0.6, 1.35, 3.1), _estela.position + Vector3(0, 0.62, 0), 38.0)


## Swaps a column of flowers for a vase that knows how to be sneezed on.
func _borrow_flowers(cell: Vector2i) -> void:
	var vase := FlowerVase.new()
	add_child(vase)
	vase.position = super_center(cell)
	vase.rotation.y = PI
	_nodes[&"flowers"] = vase
	for node: Node3D in (room as HallRoom).hall.get_children():
		if String(node.name).begins_with("flower_column") and node.position.distance_to(vase.position) < 0.4:
			_borrowed = node
			node.visible = false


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
		var nose := _nodes[_found[0][1]].position + Vector3(0, 0.7, 0) as Vector3
		await _shoot("primo_sneeze", nose + Vector3(0.4, 0.7, 3.2), nose, 36.0)
	elif disaster == &"tripped":
		var papa := _nodes[&"papa"].position + Vector3(0, 0.4, 0) as Vector3
		await _shoot("papa_trips", papa + Vector3(0.5, 0.9, 3.0), papa, 36.0)
	if take == _take:
		await _album_time(take)


# --- The rest of the evening, a photo at a time -----------------------------

func _album_time(take: int) -> void:
	_wrap()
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
	if "the_twirl" not in _album:
		_catch_twirl(take)
		_spin(PI, PI + TAU, 2.0, take)
	if not await _beat(1.5, take):
		return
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
	await _shoot("group_photo_messy" if sorry else "group_photo", all + Vector3(0, 4.6, 7.2), all, 48.0)
	if take != _take:
		return
	_polaroid(Run.photo("group_photo_messy" if sorry else "group_photo"), true)
	if not await _beat(1.4, take):
		return
	_finish_up(down)


## The photo the feed asks for by name.
static func _photo_of(piece: StringName, why: Array) -> String:
	var data := Run.text("estela_feed")
	for reason: String in why:
		if reason != "tail":
			return data.let_down["%s:%s" % [piece, reason]].photo
	return data.happy[String(piece)].photo if why.is_empty() else "%s_after" % piece


func _snap(named: StringName, face: Vector3, far: float, take: int) -> bool:
	await _shoot(String(named), _portrait_eye(face, far), face, 34.0)
	if take != _take or not is_inside_tree():
		return false
	_polaroid(Run.photo(String(named)))
	return await _beat(0.62, take)


## A print lands on the pile in the corner.
func _polaroid(texture: Texture2D, big := false) -> void:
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
	print_.size = Vector2(side, side * 1.14)
	print_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2.ONE * side * 0.05
	picture.size = Vector2.ONE * side * 0.9
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_.add_child(picture)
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
	else:
		say("Abuela", "Well. Nobody will forget it. Come, let’s see what they’re saying about us.", &"fix", 14.0)
	rebuild.emit()


func prompts() -> Array:
	return super() if state == State.PLANNING else []
