class_name Phone
extends Control
## A felt phone with one long page on it. The page is dragged, turned with the
## wheel, or stepped through post by post with a stick or keys.

signal passed(card: int)

const BAR := 58.0

var cards: Array[Control] = []
## The post nearest the middle, which the confirm button acts on.
var current := 0

var _case := FeltPatch.new(&"grape")
var _glass := Panel.new()
var _list := Cloth.column(0)
var _bar := PanelContainer.new()
var _app := ""
var _at := 0.0
var _goal := 0.0
var _speed := 0.0
var _grabbed := false
var _grab := 0.0
var _went := 0.0
var _steering := false
var _hoop := Panel.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_case)
	_case.corner = 44.0
	_case.lift = 9.0
	var glass := StyleBoxFlat.new()
	glass.bg_color = Cloth.color(&"milk")
	glass.set_corner_radius_all(26)
	_glass.add_theme_stylebox_override("panel", glass)
	_glass.clip_children = CLIP_CHILDREN_AND_DRAW
	_glass.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_glass)
	_glass.add_child(_list)
	_glass.add_child(_hoop)
	_glass.add_child(_bar)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_hoop.mouse_filter = MOUSE_FILTER_IGNORE
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Cloth.color(&"marigold")
	ring.set_border_width_all(6)
	ring.set_corner_radius_all(16)
	_hoop.add_theme_stylebox_override("panel", ring)
	_hoop.visible = false


func screen_width() -> float:
	return _glass.size.x


func fit(area: Rect2) -> void:
	if Rect2(position, size).is_equal_approx(area):
		return
	position = area.position
	size = area.size
	_case.position = Vector2.ZERO
	_case.size = size
	_glass.position = Vector2(16, 16)
	_glass.size = size - Vector2(32, 34)
	_bar.size = Vector2(_glass.size.x, BAR)
	_list.position.x = 0
	_list.size.x = _glass.size.x
	_list.custom_minimum_size.x = _glass.size.x


func clear() -> void:
	for card in cards:
		card.queue_free()
	cards.clear()
	_at = 0.0
	_goal = 0.0


func add(card: Control, app := "") -> void:
	card.set_meta(&"app", app)
	_list.add_child(card)
	cards.append(card)


## The strip along the top, in the colors of whichever app this post is on.
func wear(app: String) -> void:
	if app == _app or app == "":
		return
	_app = app
	var strip := StyleBoxFlat.new()
	strip.bg_color = Apps.LOOKS[app].ground
	strip.content_margin_left = 16
	strip.content_margin_right = 16
	_bar.add_theme_stylebox_override("panel", strip)
	for old in _bar.get_children():
		_bar.remove_child(old)
		old.queue_free()
	var row := Cloth.row(10)
	var logo := Apps.picture(app)
	if logo:
		row.add_child(Cloth.picture(logo, Vector2(42, 42)))
	var lettering := Apps.picture(app + "-name")
	if lettering:
		row.add_child(Cloth.picture(lettering, Vector2(BAR * 2.9, BAR - 8.0)))
	else:
		var title := Cloth.label(Apps.named(app), &"heading", Color.WHITE)
		title.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(title)
	if not lettering and size.x > 380.0:
		var slogan := Cloth.label(Apps.facts(app).slogan, &"small", Color(1, 1, 1, 0.85))
		slogan.size_flags_horizontal = SIZE_EXPAND_FILL
		slogan.size_flags_vertical = SIZE_SHRINK_CENTER
		slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slogan.clip_text = true
		row.add_child(slogan)
	_bar.add_child(row)
	_bar.size = Vector2(_glass.size.x, BAR)


func _longest() -> float:
	return maxf(_list.size.y + BAR - _glass.size.y + 10.0, 0.0)


func _process(delta: float) -> void:
	if cards.is_empty():
		return
	_list.size = Vector2(_glass.size.x, _list.get_combined_minimum_size().y)
	if not _grabbed:
		_goal += _speed * delta
		_speed *= exp(-4.5 * delta)
		_goal = clampf(_goal, 0.0, _longest())
	_at = _goal if _grabbed or Party.settings.calm else lerpf(_at, _goal, 1.0 - exp(-14.0 * delta))
	_list.position.y = BAR - _at
	var middle := _at + (_glass.size.y - BAR) * 0.42
	for i in cards.size():
		if middle < cards[i].position.y + cards[i].size.y or i == cards.size() - 1:
			if i != current:
				current = i
				passed.emit(i)
			break
	wear(cards[current].get_meta(&"app"))
	_hoop.visible = _steering
	if _steering:
		_hoop.position = Vector2(4, _list.position.y + cards[current].position.y + 2.0)
		_hoop.size = Vector2(_glass.size.x - 8.0, cards[current].size.y - 4.0)


func steer(on: bool) -> void:
	_steering = on


func scroll(by: float) -> void:
	_speed = 0.0
	_goal = clampf(_goal + by, 0.0, _longest())


## Goes to a post, with a little of the one before it showing.
func show_card(which: int) -> void:
	which = clampi(which, 0, cards.size() - 1)
	_speed = 0.0
	var spare := maxf(_glass.size.y - BAR - cards[which].size.y, 0.0)
	_goal = clampf(cards[which].position.y - minf(spare / 2.0, 40.0), 0.0, _longest())


func at_end() -> bool:
	return _goal >= _longest() - 30.0


func holds(at: Vector2) -> bool:
	return Rect2(position, size).has_point(at)


func press(at: Vector2) -> void:
	_grabbed = holds(at)
	_grab = at.y
	_went = 0.0
	_speed = 0.0


func drag(at: Vector2, delta := 0.016) -> void:
	if not _grabbed:
		return
	var by := _grab - at.y
	_grab = at.y
	_went += absf(by)
	_goal = clampf(_goal + by, 0.0, _longest())
	_speed = lerpf(_speed, by / delta, 0.4)


## The post that was tapped, or -1 when the page was dragged.
func release(at: Vector2) -> int:
	if not _grabbed:
		return -1
	_grabbed = false
	_speed = clampf(_speed, -2600.0, 2600.0)
	if _went > 9.0:
		return -1
	_speed = 0.0
	var on := at - position - _glass.position - _list.position
	for i in cards.size():
		if Rect2(cards[i].position, cards[i].size).has_point(on):
			return i
	return -1


# --- What goes on the page --------------------------------------------------

static func sheet(color := Color.TRANSPARENT) -> PanelContainer:
	var made := PanelContainer.new()
	made.mouse_filter = MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = color
	paper.border_color = Color(Cloth.color(&"ink"), 0.12)
	paper.border_width_bottom = 2
	paper.content_margin_left = 14
	paper.content_margin_right = 14
	paper.content_margin_top = 12
	paper.content_margin_bottom = 14
	made.add_theme_stylebox_override("panel", paper)
	return made


## Words with somebody's name in front, wrapped together like a real post.
static func said(who: String, words: String, style := &"body") -> RichTextLabel:
	var made := RichTextLabel.new()
	made.bbcode_enabled = true
	made.fit_content = true
	made.scroll_active = false
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.size_flags_horizontal = SIZE_EXPAND_FILL
	made.add_theme_font_override("normal_font", Cloth.font(&"body"))
	made.add_theme_font_override("bold_font", Cloth.font(&"label"))
	made.add_theme_font_size_override("normal_font_size", Cloth.size(style))
	made.add_theme_font_size_override("bold_font_size", Cloth.size(style))
	made.add_theme_color_override("default_color", Cloth.color(&"ink"))
	made.text = ("[b]%s[/b]  " % who if who != "" else "") + words.replace("[", "[lb]")
	return made


## A post: by, app, caption, photo (a texture), comments [{by, text}], and
## badge, a line sewn on at the end such as "Fix it".
static func post(of: Dictionary, wide: float) -> PanelContainer:
	var app: String = of.app
	var made := sheet(Color("fffaf0") if of.get("mood", 1) >= 0 else Color("f3e6ee"))
	var column := Cloth.column(8)
	made.add_child(column)
	var account := Apps.account(of.by)
	var top := Cloth.row(10)
	top.add_child(Portraits.Face.new(of.by, 36.0 if Cloth.compact else 46.0))
	var names := Cloth.column(-3)
	names.size_flags_horizontal = SIZE_EXPAND_FILL
	names.add_child(Cloth.label(account.name.replace(" (typed by Mamá)", ""), &"label"))
	names.add_child(Cloth.label("@" + account.at, &"small", Cloth.color(&"ink-soft")))
	top.add_child(names)
	column.add_child(top)
	if of.get("photo"):
		var picture := TextureRect.new()
		picture.texture = of.photo
		picture.custom_minimum_size = Vector2(0, (wide - 28.0) * clampf(float(of.photo.get_height()) / of.photo.get_width(), 0.5, 1.15))
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		column.add_child(picture)
	var likes := absi(hash(of.caption)) % 180 + 24
	var count := Cloth.row(8)
	var bones := app == "facebones"
	var marks := [["bone" if bones else "stomped", str(likes)], ["grumble" if bones and of.get("mood", 0) < 0 else "roar", str(of.comments.size())], ["share", ""]]
	for mark: Array in marks:
		count.add_child(Cloth.picture(Apps.picture(mark[0]), Vector2(30, 30)))
		if mark[1] != "":
			count.add_child(Cloth.label(mark[1], &"small", Apps.color(app)))
	if of.get("pinned", false):
		var kept := Cloth.picture(Apps.picture("fossilize"), Vector2(30, 30))
		kept.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END
		count.add_child(kept)
	column.add_child(count)
	column.add_child(said("", of.caption, &"body"))
	if not of.comments.is_empty():
		var under := Cloth.column(5)
		var inset := MarginContainer.new()
		inset.mouse_filter = MOUSE_FILTER_IGNORE
		inset.add_theme_constant_override("margin_left", 12)
		inset.add_child(under)
		for comment: Dictionary in of.comments:
			under.add_child(said(Apps.account(comment.by).at, comment.text, &"small"))
		column.add_child(inset)
	if of.get("badge", "") != "":
		var badge := FeltPatch.new(&"marigold")
		badge.lift = 3.0
		badge.corner = 14.0
		badge.padding = Vector4(14, 6, 14, 8)
		var row := Cloth.row(8)
		row.add_child(Cloth.icon(of.get("badge_icon", "undo"), 22))
		row.add_child(Cloth.label(of.badge, &"small"))
		badge.fill(row)
		badge.size_flags_horizontal = SIZE_SHRINK_BEGIN
		column.add_child(badge)
	return made
