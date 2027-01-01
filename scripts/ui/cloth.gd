class_name Cloth
extends RefCounted
## Colors, letters and sizes from the felt UI design language, plus shortcuts
## for making common bits of interface.

const FELT := {
	&"petal": Color("f7b3c8"), &"petal-deep": Color("ee94b1"), &"milk": Color("fff3dc"),
	&"tissue": Color("ecdab2"), &"ink": Color("3a1733"), &"words": Color("4b2443"), &"key": Color("b0165a"), &"key-jade": Color("0f6a5f"), &"ink-soft": Color("6b3f5e"),
	&"marigold": Color("ffb52b"), &"rosa": Color("b91d62"), &"jade": Color("14625a"),
	&"grape": Color("5b3788"), &"tomato": Color("ad2a21"), &"sky": Color("8fd0e6"), &"leaf": Color("8fc152"),
}
## The plain, high-contrast version for anyone who finds the texture hard to read.
const CLEAR := {
	&"petal": Color("f8e4eb"), &"petal-deep": Color("f1d3de"), &"milk": Color("ffffff"),
	&"tissue": Color("f3ead2"), &"ink": Color("1c0618"), &"words": Color("1c0618"), &"key": Color("8f0f47"), &"key-jade": Color("0b4a42"), &"ink-soft": Color("3f2438"),
	&"marigold": Color("ffc44d"), &"rosa": Color("8f0f47"), &"jade": Color("0b4a42"),
	&"grape": Color("3d1f63"), &"tomato": Color("8c1710"), &"sky": Color("b5e2f1"), &"leaf": Color("a9d66f"),
}
const DARK: Array[StringName] = [&"rosa", &"jade", &"grape", &"tomato"]
const TILE := preload("res://assets/felt_tile.png")
const PUFF := preload("res://assets/fonts/DynaPuff-Variable.woff2")
## Everything you read. Lexend fills in any letter it doesn't have.
const ROUND := preload("res://assets/fonts/MPLUSRounded1c-ExtraBold.woff2")
const PLAIN := preload("res://assets/fonts/Lexend-Variable.woff2")
## Font, weight, size, and size on a phone. Weight 0 is a font with only one.
const LETTERS := {
	&"party": [PUFF, 700, 50, 35], &"title": [PUFF, 600, 30, 24], &"heading": [ROUND, 0, 21, 17],
	&"big": [ROUND, 0, 20, 17], &"label": [ROUND, 0, 19, 17], &"speech": [ROUND, 0, 26, 20],
	&"longer": [ROUND, 0, 23, 18], &"body": [ROUND, 0, 20, 17], &"small": [ROUND, 0, 18, 17],
}

## Phones held sideways get a tighter layout with relatively bigger controls.
static var compact := false
static var _fonts := {}


static func color(cloth: StringName) -> Color:
	return (CLEAR if Party.settings.clear else FELT)[cloth]


## Letters on this cloth.
static func on(cloth: StringName) -> Color:
	return color(&"milk" if cloth in DARK else &"ink")


static func thread(cloth: StringName) -> Color:
	if cloth in DARK:
		return color(&"milk")
	if cloth == &"petal" or cloth == &"milk":
		return color(&"rosa")
	return color(&"ink-soft" if cloth == &"tissue" else &"ink")


static func font(style: StringName) -> FontVariation:
	if not _fonts.has(style):
		var made := FontVariation.new()
		made.base_font = LETTERS[style][0]
		if LETTERS[style][1]:
			made.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): LETTERS[style][1]}
		else:
			made.fallbacks = [PLAIN]
		_fonts[style] = made
	return _fonts[style]


static func size(style: StringName) -> int:
	return LETTERS[style][3 if compact else 2]


## Three full stops for a pause, because the round letters draw a single
## ellipsis halfway up.
static func plain(text: String) -> String:
	return text.replace("…", "...")


static func label(text: String, style := &"body", ink := Color.TRANSPARENT) -> Label:
	var made := Label.new()
	made.text = plain(text)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_font_override("font", font(style))
	made.add_theme_font_size_override("font_size", size(style))
	made.add_theme_color_override("font_color", ink if ink.a > 0.0 else color(&"ink"))
	return made


## A label that wraps. Labels need some width before they know their height.
static func words(text: String, style := &"body", ink := Color.TRANSPARENT) -> Label:
	var made := label(text, style, ink)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size.x = 60
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


static func icon(named: String, side: float) -> TextureRect:
	return picture(load("res://assets/icons/%s.svg" % named), Vector2(side, side * 1.04))


static func art(named: String, side: float) -> TextureRect:
	return picture(load("res://assets/art/%s.svg" % named), Vector2(side, side * 0.84))


static func picture(texture: Texture2D, area: Vector2) -> TextureRect:
	var made := TextureRect.new()
	made.texture = texture
	made.custom_minimum_size = area
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func row(gap := 12) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func column(gap := 12) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func grid(columns: int, gap := 10) -> GridContainer:
	var made := GridContainer.new()
	made.columns = columns
	made.add_theme_constant_override("h_separation", gap)
	made.add_theme_constant_override("v_separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made
