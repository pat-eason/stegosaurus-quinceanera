class_name Phone
extends Control
## A plain felt phone with one long page on it. The page is dragged, turned with the
## wheel, or stepped through post by post with a stick or keys.

signal passed(card: int)

const SIDE := 16.0

static var BAR: float:
	get: return 46.0 if Cloth.compact else 58.0

var cards: Array[Control] = []
## The post nearest the middle, which the confirm button acts on.
var current := 0

var _case := FeltPatch.soft(&"ink")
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
	_case.alive = false # Not a text box.
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_case)
	_case.corner = 40.0
	_case.lift = 3.0
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color.WHITE
	glass.set_corner_radius_all(30)
	_glass.add_theme_stylebox_override("panel", glass)
	_glass.clip_children = CLIP_CHILDREN_AND_DRAW
	_glass.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_glass)
	_glass.add_child(_list)
	_glass.add_child(_hoop)
	_glass.add_child(_bar)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_hoop.mouse_filter = MOUSE_FILTER_IGNORE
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
	_glass.position = Vector2(10, 10)
	_glass.size = size - Vector2(20, 20)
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


## The top of whichever app this post is on.
func wear(app: String) -> void:
	if app == _app or app == "":
		return
	_app = app
	var page := StyleBoxFlat.new()
	page.bg_color = Apps.color(app, "page")
	page.set_corner_radius_all(30)
	_glass.add_theme_stylebox_override("panel", page)
	var strip := StyleBoxFlat.new()
	strip.bg_color = Apps.color(app, "page")
	strip.border_color = Apps.color(app, "line")
	strip.border_width_bottom = 1
	strip.content_margin_left = SIDE
	strip.content_margin_right = SIDE
	_bar.add_theme_stylebox_override("panel", strip)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Apps.color(app)
	ring.set_border_width_all(5)
	ring.set_corner_radius_all(18)
	_hoop.add_theme_stylebox_override("panel", ring)
	for old in _bar.get_children():
		_bar.remove_child(old)
		old.queue_free()
	var row := Cloth.row(10 if Cloth.compact else 16)
	var lettering := Apps.wordmark(app, (27.0 if app == "extinctagram" else 23.0) * (0.72 if Cloth.compact else 1.0))
	lettering.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_BEGIN
	row.add_child(lettering)
	for called: String in ["search" if app == "facebones" else "post", "message"]:
		row.add_child(Apps.icon(app, called, 24 if Cloth.compact else 28, Apps.color(app, "ink")))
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

static func _box(color: Color, corner := 0.0, side := 0.0, top := 0.0, bottom := 0.0) -> StyleBoxFlat:
	var made := StyleBoxFlat.new()
	made.bg_color = color
	made.set_corner_radius_all(int(corner))
	made.content_margin_left = side
	made.content_margin_right = side
	made.content_margin_top = top
	made.content_margin_bottom = bottom
	return made


static func _panel(box: StyleBox, inside: Control) -> PanelContainer:
	var made := PanelContainer.new()
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.add_theme_stylebox_override("panel", box)
	made.add_child(inside)
	return made


## Keeps words away from the edges that photos run into.
static func _inset(inside: Control, side := SIDE) -> MarginContainer:
	var made := MarginContainer.new()
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.add_theme_constant_override("margin_left", int(side))
	made.add_theme_constant_override("margin_right", int(side))
	made.add_child(inside)
	return made


## Words with somebody's name in front, wrapped together like a real post.
static func said(app: String, who: String, words: String, style := &"body", ink := "ink") -> RichTextLabel:
	var made := RichTextLabel.new()
	made.bbcode_enabled = true
	made.fit_content = true
	made.scroll_active = false
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.size_flags_horizontal = SIZE_EXPAND_FILL
	made.add_theme_font_override("normal_font", Apps.font(app))
	made.add_theme_font_override("bold_font", Apps.font(app, &"bold"))
	made.add_theme_font_size_override("normal_font_size", Apps.size(style))
	made.add_theme_font_size_override("bold_font_size", Apps.size(style))
	made.add_theme_color_override("default_color", Apps.color(app, ink))
	made.text = ("[b]%s[/b]  " % who if who != "" else "") + words.replace("[", "[lb]")
	return made


static func _photo(texture: Texture2D, tall: float) -> TextureRect:
	var made := TextureRect.new()
	made.texture = texture
	made.custom_minimum_size = Vector2(0, tall)
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return made


## The one button on a post: cut from the app's own felt, or plain once done.
static func _button(app: String, words: String, done := false) -> PanelContainer:
	var row := Cloth.row(8)
	row.add_child(Apps.label(app, words, &"bold", "ink" if done else "on_brand"))
	var box := _box(Apps.color(app, "page" if app == "facebones" else "quiet") if done else Apps.color(app), 12, 18, 9, 10)
	if not done:
		box.shadow_color = Color(Apps.color(app, "ink"), 0.25)
		box.shadow_size = 2
		box.shadow_offset = Vector2(0, 2)
	var made := _panel(box, row)
	made.size_flags_horizontal = SIZE_SHRINK_BEGIN
	return made


## A post: by, app, caption, photo (a texture), comments [{by, text}], and
## badge, the words on its button, such as "Fix it".
static func post(of: Dictionary, wide: float) -> Control:
	return _on_facebones(of, wide) if of.app == "facebones" else _on_extinctagram(of, wide)


static func _names(app: String, account: Dictionary) -> VBoxContainer:
	var names := Cloth.column(-2)
	names.size_flags_horizontal = SIZE_EXPAND_FILL
	names.size_flags_vertical = SIZE_SHRINK_CENTER
	var called := Apps.label(app, account.name.replace(" (typed by Mamá)", ""), &"bold")
	called.clip_text = true
	names.add_child(called)
	var at := Apps.label(app, account.at, &"small", "soft")
	at.clip_text = true
	names.add_child(at)
	return names


static func _likes(of: Dictionary) -> int:
	return int(of.get("stomps", absi(hash(of.caption)) % 180 + 24))


static func _on_extinctagram(of: Dictionary, wide: float) -> Control:
	const APP := "extinctagram"
	var ink := Apps.color(APP, "ink")
	var column := Cloth.column(10)
	var top := Cloth.row(10)
	top.add_child(Portraits.Face.new(of.by, 32.0 if Cloth.compact else 44.0, APP))
	top.add_child(_names(APP, Apps.account(of.by)))
	top.add_child(Apps.icon(APP, "more", 24, ink))
	if of.get("under_profile", false): # Her name is already right above, so there's room for her face.
		top.free()
		var lower := AtlasTexture.new()
		lower.atlas = of.photo
		lower.region = Rect2(Vector2(0, 0.27) * of.photo.get_size(), Vector2(1, 0.73) * of.photo.get_size())
		column.add_child(_photo(lower, wide * 0.73))
	else:
		column.add_child(_inset(top))
		if of.get("photo"): # Square, and all the way to the edges.
			column.add_child(_photo(of.photo, wide))
	var under := Cloth.column(7)
	var count := Cloth.row(8)
	count.add_child(Apps.icon(APP, "stomped", 28))
	count.add_child(Apps.label(APP, str(_likes(of)), &"small-bold"))
	count.add_child(Apps.icon(APP, "roar", 28, ink))
	count.add_child(Apps.label(APP, str(of.comments.size()), &"small-bold"))
	count.add_child(Apps.icon(APP, "share", 28, ink))
	var kept := Apps.icon(APP, "fossilize", 28, Apps.color(APP) if of.get("pinned", false) else ink)
	kept.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END
	count.add_child(kept)
	under.add_child(count)
	under.add_child(said(APP, "", of.caption))
	for comment: Dictionary in of.comments:
		under.add_child(said(APP, Apps.account(comment.by).at, comment.text, &"small"))
	if of.has("when"):
		under.add_child(Apps.label(APP, of.when, &"small", "soft"))
	if of.get("badge", "") != "":
		under.add_child(_button(APP, of.badge, of.get("pinned", false)))
	column.add_child(_inset(under))
	var page := _box(Apps.color(APP, "page"), 0, 0, 8 if Cloth.compact else 14, 18)
	page.border_color = Apps.color(APP, "line")
	page.border_width_bottom = 1
	return _panel(page, column)


static func _on_facebones(of: Dictionary, wide: float) -> Control:
	const APP := "facebones"
	var soft := Apps.color(APP, "soft")
	var side := 14.0
	var column := Cloth.column(10)
	var top := Cloth.row(10)
	top.add_child(Portraits.Face.new(of.by, 32.0 if Cloth.compact else 44.0, APP))
	top.add_child(_names(APP, Apps.account(of.by)))
	top.add_child(Apps.icon(APP, "more", 24, soft))
	column.add_child(_inset(top, side))
	column.add_child(_inset(said(APP, "", of.caption), side))
	if of.get("photo"):
		column.add_child(_photo(of.photo, (wide - 16.0) * 0.86))
	var count := Cloth.row(7)
	count.add_child(Apps.icon(APP, "bone-thrown", 22))
	var bones := Apps.label(APP, "%d %s" % [_likes(of), Apps.word(APP, "likes")], &"small", "soft")
	bones.size_flags_horizontal = SIZE_EXPAND_FILL
	count.add_child(bones)
	var said_so: int = of.comments.size()
	count.add_child(Apps.label(APP, "1 grumble" if said_so == 1 else "%d %s" % [said_so, Apps.word(APP, "comments")], &"small", "soft"))
	column.add_child(_inset(count, side))
	var line := ColorRect.new()
	line.color = Apps.color(APP, "line")
	line.custom_minimum_size.y = 1
	line.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(line)
	var words := Cloth.row(4)
	for one: Array in [["bone", Apps.word(APP, "like")], ["grumble" if of.get("mood", 0) < 0 else "roar", Apps.word(APP, "comment")], ["share", "Share"]]:
		var pair := Cloth.row(5)
		pair.size_flags_horizontal = SIZE_EXPAND_FILL
		pair.alignment = BoxContainer.ALIGNMENT_CENTER
		if not Cloth.compact: # The words are enough.
			pair.add_child(Apps.icon(APP, one[0], 22, soft))
		pair.add_child(Apps.label(APP, one[1], &"small-bold", "soft"))
		words.add_child(pair)
	column.add_child(_inset(words, 6))
	for comment: Dictionary in of.comments:
		var row := Cloth.row(8)
		var face := Portraits.Face.new(comment.by, 30.0, APP)
		face.size_flags_vertical = SIZE_SHRINK_BEGIN
		row.add_child(face)
		var bubble := _panel(_box(Apps.color(APP, "page"), 14, 12, 7, 9), said(APP, Apps.account(comment.by).name, comment.text, &"small"))
		bubble.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(bubble)
		column.add_child(_inset(row, side))
	if of.get("badge", "") != "":
		column.add_child(_inset(_button(APP, of.badge, of.get("pinned", false)), side))
	var card := _panel(_box(Apps.color(APP, "quiet"), 18, 0, 14, 14), column)
	return _panel(_box(Apps.color(APP, "page"), 0, 8, 5, 5), card)


## Everything that isn't a post: what the guests said, and what's being talked about.
static func reviews(title: String, list: Array, tags: Array) -> Control:
	const APP := "facebones"
	var column := Cloth.column(12)
	column.add_child(Apps.label(APP, title, &"name"))
	for review: Dictionary in list:
		var row := Cloth.row(10)
		var face := Portraits.Face.new(review.by, 36.0, APP)
		face.size_flags_vertical = SIZE_SHRINK_BEGIN
		row.add_child(face)
		row.add_child(said(APP, "", review.text))
		column.add_child(row)
	if not tags.is_empty():
		column.add_child(said(APP, "", " ".join(tags), &"body", "soft"))
	return _panel(_box(Apps.color(APP, "page"), 0, 8, 5, 5), _panel(_box(Apps.color(APP, "quiet"), 18, 16, 16, 18), column))


## The top of somebody's Extinctagram: who they are and how they're counted.
static func profile(who: String, bio: Array, counts: Array) -> Control:
	const APP := "extinctagram"
	var column := Cloth.column(4)
	var top := Cloth.row(8 if Cloth.compact else 12)
	top.add_child(Portraits.Face.new(who, 52.0 if Cloth.compact else 96.0, APP, true))
	for count: Array in counts:
		var one := Cloth.column(-3 if Cloth.compact else -2)
		one.size_flags_horizontal = SIZE_EXPAND_FILL
		one.size_flags_vertical = SIZE_SHRINK_BEGIN
		one.size_flags_stretch_ratio = 2.3 if String(count[1]).length() > 14 else 1.0
		var number := Apps.label(APP, str(count[0]), &"bold" if Cloth.compact else &"name")
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(number)
		var what := Apps.label(APP, count[1], &"small")
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if " " in String(count[1]):
			what.autowrap_mode = TextServer.AUTOWRAP_WORD
			what.custom_minimum_size.x = 44
		one.add_child(what)
		top.add_child(one)
	column.add_child(top)
	if not Cloth.compact: # On a phone, her first post says it right below.
		var account := Apps.account(who)
		var names := Cloth.row(7)
		names.add_child(Apps.label(APP, account.name, &"bold"))
		names.add_child(Apps.label(APP, account.at, &"body", "soft"))
		column.add_child(names)
	for line: String in bio:
		column.add_child(said(APP, "", line, &"small"))
	var page := _box(Apps.color(APP, "page"), 0, SIDE, 8 if Cloth.compact else 14, 8 if Cloth.compact else 16)
	page.border_color = Apps.color(APP, "line")
	page.border_width_bottom = 1
	return _panel(page, column)
