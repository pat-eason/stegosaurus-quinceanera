class_name Glyph
extends Control
## The picture of the button that does something, in the shape and colors of
## the pad in hand. Pressing lights it up in its own color, and holding draws a
## marigold thread around it. Hidden for mouse and touch.

const BLACK := "#1b181e"
const PALE := "#f3eff4"
const RIM := 'stroke="#fff3dc" stroke-opacity=".55" stroke-width="1.5"'
const INK := "#3a1733"
const GOLD := Color("ffb52b")
const XBOX := {"south": ["A", "#73cf4b"], "east": ["B", "#ff5b50"], "west": ["X", "#3fa9ff"], "north": ["Y", "#ffd335"]}
const CLASSIC := {"south": "#86b0f7", "east": "#ff6d72", "west": "#f094cf", "north": "#45d6a8"}
const NINTENDO := {"south": "B", "east": "A", "west": "Y", "north": "X"}
const KEYS := {
	&"confirm": "Enter", &"back": "Esc", &"undo": "Z", &"hint": "H", &"prev": "Q", &"next": "E", &"tool": "T",
	&"main": "R", &"side": "X", &"look": "Tab", &"menu": "Esc", &"move": "Arrows", &"camera": "+ –", &"center": "0",
}
const PLACES := {
	&"confirm": "south", &"back": "east", &"undo": "west", &"tool": "north", &"hint": "north", &"prev": "lb", &"next": "rb",
	&"side": "lt", &"main": "rt", &"look": "view", &"menu": "menu", &"move": "ls", &"camera": "rs", &"center": "rsc",
}
## Drawn this much bigger than asked for, so they stay sharp on a 4K screen.
const SHARP := 4.0

static var _drawn := {}

var action: StringName
var side: float
var _state := ""
## What to draw: a picture, its width in fortieths of its height, and words on it.
var _look := {}


func _init(for_action: StringName, tall := 29.0) -> void:
	action = for_action
	side = tall
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER
	Controls.device_changed.connect(_match_device)
	_match_device()


func _match_device() -> void:
	visible = action != &"" and Controls.steers()
	_state = ""
	if visible:
		_look = _design(_down())
		custom_minimum_size = Vector2(_look.wide * side / 40.0, side).ceil()
	queue_redraw()


func _down() -> bool:
	return Controls.down.has(action)


func _process(_delta: float) -> void:
	if not visible:
		return
	var now := "%s %.2f" % [_down(), Controls.holding if action == &"confirm" else 0.0]
	if now != _state:
		_state = now
		_look = _design(_down())
		queue_redraw()


func _draw() -> void:
	if _look.is_empty():
		return
	var by := side / 40.0
	draw_set_transform(Vector2(0, (custom_minimum_size.y - side) / 2.0), 0.0, Vector2.ONE * by)
	draw_texture_rect(_picture(_look.svg, _look.wide), Rect2(-6, -6, _look.wide + 12.0, 56), false)
	if _look.has("text"):
		var font := Cloth.font(&"label")
		var tall: float = _look.tall
		# Lettered at its real size, so it isn't a stretched small one.
		draw_set_transform(Vector2(0, (custom_minimum_size.y - side) / 2.0))
		var real := roundi(tall * by)
		var wide := font.get_string_size(_look.text, HORIZONTAL_ALIGNMENT_LEFT, -1, real).x
		draw_string(font, (_look.at as Vector2) * by + Vector2(-wide / 2.0, real * 0.355), _look.text, HORIZONTAL_ALIGNMENT_LEFT, -1, real, Color(_look.ink))
	if action == &"confirm" and Controls.holding > 0.0:
		draw_set_transform(Vector2(0, (custom_minimum_size.y - side) / 2.0), 0.0, Vector2.ONE * by)
		var middle := Vector2(_look.wide / 2.0, 20)
		draw_arc(middle, 24.5, 0, TAU, 48, Color(1.0, 0.95, 0.86, 0.3), 4.4, true)
		draw_arc(middle, 24.5, -PI / 2.0, -PI / 2.0 + TAU * Controls.holding, 48, GOLD, 4.4, true)


static func _picture(svg: String, wide: float) -> Texture2D:
	if not _drawn.has(svg):
		var image := Image.new()
		image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="56" viewBox="-6 -6 %d 56">%s</svg>' % [wide + 12, wide + 12, svg], SHARP)
		image.generate_mipmaps()
		_drawn[svg] = ImageTexture.create_from_image(image)
	return _drawn[svg]


# --- The shapes -------------------------------------------------------------

func _design(pressed: bool) -> Dictionary:
	if Controls.family == Controls.Family.KEYS:
		return _arrows() if action == &"move" else _key(KEYS.get(action, ""), pressed)
	var place: String = PLACES.get(action, "south")
	var nintendo := Controls.family == Controls.Family.NINTENDO
	var sony := Controls.family == Controls.Family.PLAYSTATION
	if nintendo and action in [&"confirm", &"back"]: # Yes is on the right.
		place = "east" if place == "south" else "south"
	match place:
		"south", "east", "west", "north":
			if sony:
				return _symbol(place, CLASSIC[place] if Controls.classic else PALE, pressed)
			var of: Array = [NINTENDO[place], PALE] if nintendo else XBOX[place]
			return _round(of[0], of[1], 26.0, pressed)
		"lb", "rb", "lt", "rt": return _shoulder(place, pressed)
		"ls", "rs": return _stick(place, pressed)
		"rsc": return _round("RS" if not nintendo and not sony else "R3" if sony else "R", PALE, 24.0, pressed)
	return _middle(place == "menu", pressed)


## A shape with a lip under it, sunk and filled with its own color when pressed.
func _shape(shape: String, color: String, pressed: bool, over := "") -> String:
	var lip := "" if pressed else '<g transform="translate(0 2.4)" opacity=".55">%s</g>' % shape.replace("FILL", 'fill="#000000"')
	return lip + '<g transform="translate(0 %d)">%s%s</g>' % [2 if pressed else 0, shape.replace("FILL", 'fill="%s" %s' % [color if pressed else BLACK, RIM]), over]


func _round(letters: String, color: String, tall: float, pressed: bool) -> Dictionary:
	return {"svg": _shape('<circle cx="20" cy="20" r="19" FILL/>', color, pressed), "wide": 40.0,
		"text": letters, "at": Vector2(20, 22 if pressed else 20), "tall": tall, "ink": BLACK if pressed else color}


## Cross, circle, square and triangle.
func _symbol(place: String, color: String, pressed: bool) -> Dictionary:
	var line := 'fill="none" stroke="%s" stroke-width="3.7" stroke-linejoin="round" stroke-linecap="round"' % (BLACK if pressed else color)
	var over: String = {"south": '<path d="M12 12L28 28M28 12L12 28" %s/>', "east": '<circle cx="20" cy="20" r="9.6" %s/>',
		"west": '<rect x="11.6" y="11.6" width="16.8" height="16.8" %s/>', "north": '<path d="M20 9.4L30 26.6H10Z" %s/>'}[place] % line
	return {"svg": _shape('<circle cx="20" cy="20" r="19" FILL/>', color, pressed, over), "wide": 40.0}


## Bumpers are low and wide. Triggers are tall with a curved pull.
func _shoulder(place: String, pressed: bool) -> Dictionary:
	var left := place[0] == "l"
	var trigger := place[1] == "t"
	var nintendo := Controls.family == Controls.Family.NINTENDO
	var hand := "L" if left else "R"
	var letters := hand + ("T" if trigger else "B")
	if nintendo:
		letters = ("Z" if trigger else "") + hand
	elif Controls.family == Controls.Family.PLAYSTATION:
		letters = hand + ("2" if trigger else "1")
	var shape := "M25 1H47Q53 1 53 7V33Q53 39 47 39H8Q1 39 1 32C2 14 10 1 25 1Z"
	if not trigger:
		shape = "M22 5H47Q53 5 53 11V30Q53 36 47 36H7Q1 36 1 30V26Q2 6 22 5Z" if nintendo else "M17 5H47Q53 5 53 11V30Q53 36 47 36H7Q1 36 1 30V19Q2 5 17 5Z"
	var flipped := "" if left else 'transform="translate(54 0) scale(-1 1)"'
	return {"svg": _shape('<path %s d="%s" FILL/>' % [flipped, shape], PALE, pressed), "wide": 54.0, "text": letters,
		"at": Vector2((29 if left else 25) if trigger else 27, (21.5 if trigger else 20.5) + (2 if pressed else 0)), "tall": 24.5, "ink": BLACK if pressed else PALE}


## A stick from above, with a point each way it tilts.
func _stick(place: String, pressed: bool) -> Dictionary:
	var svg := ""
	for turned in [0, 90, 180, 270]:
		svg += '<path d="M31 -5L36.2 1.7H25.8Z" fill="%s" stroke="%s" stroke-width="2" stroke-linejoin="round" transform="rotate(%d 31 20)"/>' % [PALE, BLACK, turned]
	svg += '<circle cx="31" cy="20" r="16.8" fill="%s" %s/>' % [PALE if pressed else BLACK, RIM]
	return {"svg": svg, "wide": 62.0, "text": "L" if place == "ls" else "R", "at": Vector2(31, 20), "tall": 24.0, "ink": BLACK if pressed else PALE}


## The two small buttons in the middle of a pad. PlayStation's other one
## belongs to the console, so its touch pad stands in.
func _middle(menu: bool, pressed: bool) -> Dictionary:
	var ink := BLACK if pressed else PALE
	var line := 'fill="none" stroke="%s" stroke-linecap="round" stroke-linejoin="round"' % ink
	const ROUND := '<circle cx="20" cy="20" r="19" FILL/>'
	match Controls.family:
		Controls.Family.PLAYSTATION:
			if menu:
				return {"svg": _shape('<rect x="1" y="3" width="108" height="34" rx="17" FILL/>', PALE, pressed), "wide": 110.0,
					"text": "Options", "at": Vector2(55, 22 if pressed else 20), "tall": 24.4, "ink": ink}
			return {"svg": _shape('<path d="M7 3H53Q59 3 58.3 9L56 31Q55 37 49 37H11Q5 37 4 31L1.7 9Q1 3 7 3Z" FILL/>', PALE, pressed,
				'<circle cx="30" cy="20" r="3.4" fill="%s"/><circle cx="30" cy="20" r="9" stroke-width="2.6" %s/>' % [ink, line]), "wide": 60.0}
		Controls.Family.NINTENDO:
			return {"svg": _shape(ROUND, PALE, pressed, '<path d="M10.5 20H29.5%s" stroke-width="4.2" %s/>' % ["M20 10.5V29.5" if menu else "", line]), "wide": 40.0}
	return {"svg": _shape(ROUND, PALE, pressed, '<path d="M11.5 13H28.5M11.5 20H28.5M11.5 27H28.5" stroke-width="3.1" %s/>' % line if menu
		else '<rect x="9.5" y="10.5" width="13.5" height="11.5" stroke-width="2.7" %s/><path d="M27 17.5H30.5V29.5H16.5V26.5" stroke-width="2.7" %s/>' % [line, line]), "wide": 40.0}


## Key caps are pale with a deep front edge, so they never look like a pad.
func _key(named: String, pressed: bool) -> Dictionary:
	var wide := named.length() * 13.5 + 20.0 if named.length() > 1 else 38.0
	var line := 'stroke="%s" stroke-width="1.8"' % INK
	var down := 3.5 if pressed else 0.0
	return {"svg": '<rect x="1" y="5" width="%.1f" height="34" rx="8" fill="%s" %s/><rect x="1" y="%.1f" width="%.1f" height="%.1f" rx="8" fill="%s" %s/>' % [
			wide - 2, "#a86a10" if pressed else "#c9b48f", line, 1 + down, wide - 2, 31.5 if pressed else 33.0, "#ffb52b" if pressed else "#fffaf0", line],
		"wide": wide, "text": named, "at": Vector2(wide / 2.0, 17.5 + down), "tall": 24.5, "ink": INK}


func _arrows() -> Dictionary:
	var svg := ""
	for cap: Array in [[21, 0, 0], [0, 20, 270], [21, 20, 180], [42, 20, 90]]:
		svg += '<rect x="%d" y="%d" width="19" height="17.5" rx="4.5" fill="#fffaf0" stroke="%s" stroke-width="1.6"/>' % [cap[0], cap[1], INK]
		svg += '<path transform="translate(%.1f %.1f) rotate(%d)" d="M0 -4.6L4.6 3H-4.6Z" fill="%s"/>' % [cap[0] + 9.5, cap[1] + 8.7, cap[2], INK]
	return {"svg": svg, "wide": 61.0}
