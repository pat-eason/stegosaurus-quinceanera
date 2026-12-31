class_name Apps
extends RefCounted
## How the three made-up apps look: real, modern phone apps, cut from felt.
## Colors are in assets/apps/colors.json and the art is loaded by path, so it
## can be painted again under the same names. Words are in
## data/estela_feed.json. The game's own fonts, stitches and pinks stay out.

const FONTS := {
	"extinctagram": ["outfit", "outfit"], "facebones": ["bricolage-grotesque", "onest"], "triceratok": ["unbounded", "figtree"],
}
## Weight, size, and size on a phone held sideways.
const LETTERS := {
	&"name": [600, 21, 17], &"bold": [600, 17, 14], &"body": [400, 17, 14], &"small": [400, 15, 13], &"small-bold": [600, 15, 13],
}

static var _colors := {}
static var _fonts := {}


static func facts(app: String) -> Dictionary:
	return Run.text("estela_feed").apps[app]


static func word(app: String, which: String) -> String:
	return facts(app).words.get(which, which)


## page, quiet (cards, bubbles and plain buttons), ink, soft, line, brand, or
## on_brand, for words on top of the brand color.
static func color(app: String, which := "brand") -> Color:
	if _colors.is_empty():
		_colors = JSON.parse_string(FileAccess.get_file_as_string("res://assets/apps/colors.json"))
	var all: Dictionary = _colors[app]
	match which:
		"ink": return Color(String(all.page.text))
		"soft": return Color(String(all.page.text if Party.settings.clear else all.secondary_text))
		"line": return Color(String(all.line))
		"on_brand": return Color(String(all.brand.text))
	return Color(String(all[which].hex))


static func font(app: String, style := &"body") -> FontVariation:
	var weight: int = LETTERS[style][0]
	var key := "%s%d" % [app, weight]
	if not _fonts.has(key):
		var made := FontVariation.new()
		made.base_font = load("res://assets/apps/fonts/%s.woff2" % FONTS[app][1])
		made.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight} # The name alone is ignored.
		_fonts[key] = made
	return _fonts[key]


static func size(style: StringName) -> int:
	return LETTERS[style][2 if Cloth.compact else 1]


static func label(app: String, text: String, style := &"body", ink := "ink") -> Label:
	var made := Label.new()
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_font_override("font", font(app, style))
	made.add_theme_font_size_override("font_size", size(style))
	made.add_theme_color_override("font_color", color(app, ink))
	return made


## The app's name, the way it's always written.
static func wordmark(app: String, tall: float) -> TextureRect:
	var art: Texture2D = load("res://assets/apps/%s/%s.png" % [app, "wordmark-light-640" if app == "triceratok" else "wordmark-640"])
	return Cloth.picture(art, Vector2(tall * art.get_width() / art.get_height(), tall))


## One of the app's own icons, or one that all three share. Without a color
## it comes the way it was painted, which is how a pressed one looks.
static func icon(app: String, called: String, side: float, ink := Color.TRANSPARENT) -> TextureRect:
	var folder := "icons-white" if ink.a > 0.0 else "icons"
	var file := "res://assets/apps/%s/%s/%s.png" % [app, folder, called]
	if not ResourceLoader.exists(file):
		file = "res://assets/apps/common/%s/%s.png" % [folder, called]
	var made := Cloth.picture(load(file), Vector2(side, side))
	if ink.a > 0.0:
		made.modulate = ink
	return made


## Somebody's account: at, name, app.
static func account(who: String) -> Dictionary:
	var all: Dictionary = Run.text("estela_feed").accounts
	return all.get(who, {"at": who, "name": who.capitalize(), "app": "extinctagram"})
