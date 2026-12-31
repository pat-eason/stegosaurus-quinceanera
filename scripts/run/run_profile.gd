class_name RunProfile
extends Activity
## Meet Estela the way everybody does now: by looking through her photos. Her
## words say one thing and her tail says another. Nothing here can be missed.

var _phone := Phone.new()
var _estela: Estela
var _posts: Array = []
var _steering := false


func _init() -> void:
	wide = true
	middle = Vector3(-1.0, 0.75, 0.1)
	reach = Vector2(5.6, 2.9)
	pitch = -16.0
	turned = -6.0


func _ready() -> void:
	add_child(PartyRoom.create(Party.made))
	_estela = Estela.new()
	add_child(_estela)
	_estela.position = Vector3(0.75, 0, 0.7)
	_estela.rotation.y = PI * 0.9
	stage().add_child(_phone)
	tree_exiting.connect(_phone.queue_free)
	_place()
	Portraits.faces["estela"] = load("res://assets/profile/estela-face.jpg")
	_fill()
	_phone.passed.connect(_react)
	_greet()


func heading() -> String:
	return "Estela’s profile"


func _greet() -> void:
	await wait(0.8)
	say("Abuela", "My granddaughter turns fifteen. Look at her pictures. Read what she says, then look at the tail.", &"plain", 4.0 if Cloth.compact else 9.0)


func _place() -> void:
	var room := stage().size
	var wide_by := clampf(room.y * 0.60, 280.0, 470.0)
	var top := 6.0 if Cloth.compact else 14.0
	# Room under it for whoever is talking.
	var under := 14.0 if Cloth.compact else 112.0
	_phone.fit(Rect2(maxf(room.x * 0.5 - wide_by * 0.7, 380.0 if not Cloth.compact else 200.0), top, wide_by, room.y - top - under))


func _process(_delta: float) -> void:
	_place()
	_estela.look_at_point(stage().camera.global_position)


func _fill(at := 0.0) -> void:
	_phone.clear()
	var facts: Dictionary = Run.text("estela_profile").player_sees
	var top := Phone.sheet(Color("fde3ec"))
	var column := Cloth.column(8)
	top.add_child(column)
	var row := Cloth.row(14)
	row.add_child(Portraits.Face.new("estela", 62.0 if Cloth.compact else 92.0))
	var words := Cloth.column(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(Cloth.label(facts.name, &"title"))
	words.add_child(Cloth.label("@" + facts.handle, &"small", Cloth.color(&"ink-soft")))
	row.add_child(words)
	column.add_child(row)
	for line: String in facts.bio:
		column.add_child(Phone.said("", line))
	var counts := Cloth.row(10)
	for count: Array in facts.counts:
		var one := Cloth.column(-2)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.size_flags_stretch_ratio = 1.6 if String(count[1]).length() > 14 else 1.0
		one.add_child(Cloth.label(count[0], &"heading", Cloth.color(&"rosa")))
		one.add_child(Cloth.words(count[1], &"small") if " " in String(count[1]) else Cloth.label(count[1], &"small"))
		counts.add_child(one)
	column.add_child(counts)
	_phone.add(top, "extinctagram")
	_posts = facts.posts
	for post: Dictionary in _posts:
		var pinned := is_pinned(post.id)
		_phone.add(Phone.post({"by": "estela", "app": "extinctagram", "caption": post.caption, "photo": load("res://assets/profile/" + post.photo),
			"comments": post.comments.map(func(c: Array) -> Dictionary: return {"by": _whose(c[0]), "text": c[1]}),
			"pinned": pinned, "badge": "Pinned in your notebook" if pinned else "Pin it in your notebook", "badge_icon": "done" if pinned else "scrapbook"}, _phone.screen_width()), "extinctagram")
	_phone.scroll(at)


## Comments are listed by handle.
func _whose(handle: String) -> String:
	var all: Dictionary = Run.text("estela_feed").accounts
	for who: String in all:
		if all[who].at == handle:
			return who
	return handle


static func is_pinned(id: String) -> bool:
	return id in Run.made().get("pins", [])


func _pin(card: int) -> void:
	if card < 1 or card > _posts.size():
		return
	var id: String = _posts[card - 1].id
	var pins: Array = Run.made().get("pins", [])
	if id in pins:
		pins.erase(id)
	else:
		pins.append(id)
	Run.made()["pins"] = pins
	Party.save()
	Sounds.play(&"stitch" if id in pins else &"paper")
	_fill(_phone._goal)
	changed.emit()


## She sees which photo you're looking at.
func _react(card: int) -> void:
	_estela.sorry = card == 1
	_estela.cheering = false
	var wag := _estela.create_tween()
	for way: float in [0.3, -0.3, 0.25, 0.0]:
		wag.tween_property(_estela, "tail_swing", way if card >= 2 else way * 0.3, 0.22).set_trans(Tween.TRANS_SINE)
	Sounds.play(&"move")


func main_button() -> Array:
	return ["Plan her party", "done", true]


func main() -> void:
	Run.next(game)


func hint() -> String:
	return "" if Cloth.compact else "Pin anything that looks important. Her mouth is polite. Her tail is honest."


func progress() -> String:
	return "%d posts pinned" % Run.made().get("pins", []).size()


func job() -> String:
	return "reading"


func prompts() -> Array:
	return [[[&"up", &"down"], "Scroll"], [&"confirm", "Pin"]]


func watch(steering: bool) -> void:
	_steering = steering
	_phone.steer(steering)


func move(way: Vector2i) -> bool:
	if way.y == 0:
		return false
	_phone.show_card(_phone.current + way.y)
	Sounds.play(&"move")
	return true


func turn(way: int) -> void:
	_phone.show_card(_phone.current + way)


func confirm() -> void:
	_pin(_phone.current)


func press(at: Vector2) -> void:
	_phone.press(at)


func drag(at: Vector2) -> void:
	_phone.drag(at, maxf(get_process_delta_time(), 0.004))


func release(at: Vector2) -> void:
	_pin(_phone.release(at))


func wheel(by: float) -> void:
	_phone.scroll(by * 90.0)
