class_name RunFeed
extends Activity
## The morning after, on everybody's phones. The stars on the left, the photos
## that were really taken in the middle, and on the right whatever still needs
## saying. Every complaint leads back to the plan.

var _phone := Phone.new()
var _feed: FeedWriter
var _stars := FeltPatch.new(&"milk")
var _said := FeltPatch.new(&"milk")
var _abouts: Array = []
var _estela: Estela


func _init() -> void:
	wide = true
	middle = Vector3(0, 1.0, 0.2)
	reach = Vector2(8.4, 4.4)
	pitch = -20.0
	turned = -5.0
	sharp = 0.3


func _ready() -> void:
	var made := Run.made()
	var party: Dictionary = made.get("party", {"upset": {}, "landing": {}, "moments": ["gown", "records", "garland", "ribbon"], "seed": 3})
	_feed = FeedWriter.write(party, HallRules.FAMILY, HallRules.FAMILY + ["estela"])
	add_child(RunHall.open(made.get("decor", {})))
	_estela = Estela.new()
	add_child(_estela)
	Run.dress(_estela)
	_estela.position = Vector3(-2.7, 0, 1.7)
	_estela.rotation.y = PI
	_estela.cheering = _feed.stars == 3
	_estela.sorry = _feed.stars == 1
	for part: Control in [_stars, _said, _phone]:
		stage().add_child(part)
		tree_exiting.connect(part.queue_free)
	_phone.passed.connect(_look_at_card)
	_place()
	made["stars"] = maxi(int(made.get("stars", 0)), _feed.stars)
	Party.save()
	await Portraits.take(self)
	if not is_inside_tree():
		return
	_fill()
	_fill_sides()
	_place()
	changed.emit()
	Sounds.play(&"fanfare" if _feed.stars == 3 else &"chime")
	for i in _feed.stars:
		await wait(0.25)
		Sounds.play(&"chime", 1.0 + i * 0.2)


func heading() -> String:
	return "What they posted"


func progress() -> String:
	return "%d stars" % (_feed.stars if _feed else 0)


func job() -> String:
	return "reading"


func focus_point() -> Vector3:
	return _estela.position + Vector3(0, 0.6, 0) if _estela else middle


func _place() -> void:
	var room := stage().size
	var small := Cloth.compact
	var wide_by := clampf(room.y * 0.62, 270.0, 480.0)
	var top := 6.0 if small else 14.0
	_phone.fit(Rect2((room.x - wide_by) / 2.0, top, wide_by, room.y - top - 14.0))
	var gap := 14.0
	var side := (room.x - wide_by) / 2.0 - gap - 24.0
	_stars.custom_minimum_size.x = side
	_stars.size = Vector2(side, _stars.get_combined_minimum_size().y)
	_stars.position = Vector2(24, 88 if small else 96)
	_said.custom_minimum_size.x = side
	_said.size = Vector2(side, _said.get_combined_minimum_size().y)
	_said.position = Vector2(room.x - side - 24.0, 88 if small else 96)


func _process(_delta: float) -> void:
	_place()
	_estela.look_at_point(stage().camera.global_position)


# --- The page ---------------------------------------------------------------

## A real photo from the party. If that moment was never caught, the best one of
## the same person, and then the picture of everybody.
func _picture(named: String, by: String) -> Texture2D:
	if named == "ribbon_tail":
		return load("res://assets/profile/estela-tail.jpg")
	if named == "":
		return null
	var taken := Run.photo(named)
	if taken:
		return taken
	const NEAR := {"gown_twirl": "the_twirl", "marigolds_twirl": "hall_before", "dance_on_abuelos_feet": "the_twirl", "estela_looks_for_flowers": "the_twirl",
		"estela_short_dress": "the_twirl", "escoba_waltz": "hall_before", "band_arrives": "hall_before", "estela_close_happy": "the_twirl"}
	if NEAR.has(named) and Run.photo(NEAR[named]):
		return Run.photo(NEAR[named])
	if data_has(by) and Run.photo(Run.text("estela_feed").happy[by].photo):
		return Run.photo(Run.text("estela_feed").happy[by].photo)
	var group := Run.photo("group_photo")
	return group if group else Run.photo("group_photo_messy")


static func data_has(who: String) -> bool:
	return Run.text("estela_feed").happy.has(who)


func _fill() -> void:
	var wide_by := _phone.screen_width()
	var fix: String = Run.text("estela_feed").apps.shared.fix
	var shown := {}
	var clips := _feed.clips.duplicate()
	for i in _feed.posts.size():
		var post: Dictionary = _feed.posts[i]
		var made := post.duplicate()
		var picture := _picture(post.photo_name, post.by)
		if picture and shown.has(picture): # Once is a photo. Twice is Mamá.
			picture = null
		if picture:
			shown[picture] = true
		made["photo"] = picture
		if can_fix(post.about):
			made["badge"] = fix
		_add(Phone.post(made, wide_by), post.app, post.about)
		if i % 2 == 1 and clips.size() > 1:
			_add(Clip.make(clips.pop_front(), wide_by), "triceratok", {})
	for clip: Dictionary in clips:
		_add(Clip.make(clip, wide_by), "triceratok", {})
	_add(_after(), "extinctagram", {})


func _add(card: Control, app: String, about: Dictionary) -> void:
	_phone.add(card, app)
	_abouts.append(about)


## Only wishes that were asked for in the plan can be mended there.
static func can_fix(about: Dictionary) -> bool:
	return not about.is_empty()


## Her profile again, so everybody can see what changed.
func _after() -> Control:
	var card := Phone.sheet(Color("fde3ec"))
	var column := Cloth.column(8)
	card.add_child(column)
	var row := Cloth.row(12)
	row.add_child(Portraits.Face.new("estela", 64.0))
	var names := Cloth.column(0)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_child(Cloth.label("Estela", &"heading"))
	names.add_child(Cloth.label("@" + Apps.account("estela").at, &"small", Cloth.color(&"ink-soft")))
	row.add_child(names)
	column.add_child(row)
	for line: String in _feed.bio:
		column.add_child(Phone.said("", line))
	var counts := Cloth.row(10)
	for count: Array in _feed.counts:
		var one := Cloth.column(-2)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.add_child(Cloth.label(str(count[0]), &"heading", Cloth.color(&"rosa")))
		one.add_child(Cloth.words(count[1], &"small") if " " in String(count[1]) else Cloth.label(count[1], &"small"))
		counts.add_child(one)
	column.add_child(counts)
	return card


func _look_at_card(which: int) -> void:
	for i in _phone.cards.size():
		if _phone.cards[i] is Clip:
			_phone.cards[i].play(i == which)


func _fill_sides() -> void:
	var small := Cloth.compact
	var column := Cloth.column(6 if small else 12)
	var row := Cloth.row(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		row.add_child(Star.new(38.0 if small else 62.0, i < _feed.stars))
	column.add_child(row)
	column.add_child(Cloth.words(Run.text("estela_cast").estela.stars[str(_feed.stars)], &"small" if small else &"body"))
	if not small:
		column.add_child(Cloth.words(" ".join(_feed.trending), &"small", Apps.color("extinctagram")))
	_stars.padding = Vector4(12, 8, 12, 10) if small else Vector4(20, 16, 20, 20)
	_stars.fill(column)
	_stars.refresh()
	_said.visible = not _feed.reviews.is_empty()
	if not _said.visible:
		return
	var list := Cloth.column(6 if small else 10)
	list.add_child(Cloth.label(Run.text("estela_feed").apps.shared.reviews_title, &"label", Cloth.color(&"rosa")))
	for review: Dictionary in _feed.reviews.slice(0, 2 if small else 4):
		var one := Cloth.row(8)
		one.add_child(Portraits.Face.new(review.by, 30.0 if small else 40.0))
		one.add_child(Phone.said("", review.text, &"small"))
		list.add_child(one)
	_said.padding = Vector4(12, 8, 12, 10) if small else Vector4(18, 14, 18, 18)
	_said.fill(list)
	_said.refresh()


# --- What can be done -------------------------------------------------------

func main_button() -> Array:
	return ["Finish", "done", true]


func main() -> void:
	Run.start_over()
	left.emit()


func side_button() -> Array:
	return ["Try again", "undo", true] if _feed and _feed.stars < 3 else ["", "", false]


func side() -> void:
	_fix({})


func _fix(about: Dictionary) -> void:
	if about.get("guest", "") == "estela": # Hers were chosen when she was asked.
		Run.made()["asked"] = {"gown": 0, "records": 1, "garland": 2}.get(about.reason, 0)
		if about.reason == "garland":
			Run.open(game, &"run_decorate")
		else:
			Run.open(game, &"run_interview")
		return
	if not about.is_empty():
		Run.made()["fix"] = about.guest
	Run.open(game, &"run_plan")


func _tap(which: int) -> void:
	if which < 0:
		return
	if can_fix(_abouts[which]):
		_fix(_abouts[which])
	else:
		pop_card(_phone.cards[which])


func pop_card(card: Control) -> void:
	Sounds.play(&"pop", 1.2)
	if Party.settings.calm:
		return
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2.ONE * 0.97
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func hint() -> String:
	return "Everybody says something. Read all of it. I did, at six this morning." if _feed.stars == 3 else "Press anybody who’s complaining. We can still move them. Nobody has to know."


func prompts() -> Array:
	if _phone.cards.is_empty():
		return []
	return [[[&"up", &"down"], "Scroll"]] + ([[&"confirm", "Fix it"]] if can_fix(_abouts[_phone.current]) else [])


func watch(steering: bool) -> void:
	_phone.steer(steering)


func move(way: Vector2i) -> bool:
	if way.y == 0 or _phone.cards.is_empty():
		return false
	_phone.show_card(_phone.current + way.y)
	Sounds.play(&"move")
	return true


func turn(way: int) -> void:
	if not _phone.cards.is_empty():
		_phone.show_card(_phone.current + way)


func confirm() -> void:
	if not _phone.cards.is_empty():
		_tap(_phone.current)


func press(at: Vector2) -> void:
	_phone.press(at)


func drag(at: Vector2) -> void:
	_phone.drag(at, maxf(get_process_delta_time(), 0.004))


func release(at: Vector2) -> void:
	_tap(_phone.release(at))


func wheel(by: float) -> void:
	_phone.scroll(by * 90.0)


## A felt star with a stitched edge.
class Star extends Control:
	var won := false

	func _init(side: float, is_won: bool) -> void:
		won = is_won
		custom_minimum_size = Vector2.ONE * side
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var middle := custom_minimum_size / 2.0
		for layer in 2:
			var points := PackedVector2Array()
			var r := middle.x * (1.0 if layer == 0 else 0.86)
			for i in 10:
				points.append(middle + Vector2.from_angle(-PI / 2 + i * PI / 5) * r * (1.0 if i % 2 == 0 else 0.56))
			var color := Cloth.color(&"tomato") if won else Color("cbb9a0")
			draw_colored_polygon(points, color if layer == 0 else Cloth.color(&"marigold") if won else Color("eadcc4"))
			if layer == 1:
				points.append(points[0])
				for i in 10:
					draw_dashed_line(points[i].lerp(middle, 0.14), points[i + 1].lerp(middle, 0.14), Cloth.color(&"milk"), 2.0, 5.0)
