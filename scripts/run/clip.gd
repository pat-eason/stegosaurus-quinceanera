class_name Clip
extends PanelContainer
## A TriceraTok: one puppet, one wooden spoon, one answer. It only plays while
## it is the post being looked at.

var _studio := SubViewport.new()
var _who: Node3D
var _spoon := Node3D.new()
var _camera := Camera3D.new()
var _words: RichTextLabel
var _line := ""
var _time := 0.0
var _playing := false
var _guest: StringName


static func make(of: Dictionary, wide: float) -> Clip:
	var clip := Clip.new()
	clip._build(of, wide)
	return clip


func _build(of: Dictionary, wide: float) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	const APP := "triceratok"
	var white := Apps.color(APP, "ink")
	var paper := StyleBoxFlat.new()
	paper.bg_color = Apps.color(APP, "page")
	paper.content_margin_bottom = 4
	add_theme_stylebox_override("panel", paper)
	var tall := wide * (1.12 if Cloth.compact else 1.34)
	_studio.size = Vector2i(int(wide), int(tall)) * 2 if wide < 400 else Vector2i(int(wide * 1.5), int(tall * 1.5))
	_studio.own_world_3d = true
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_studio)
	var screen := TextureRect.new()
	screen.texture = _studio.get_texture()
	screen.custom_minimum_size = Vector2(0, tall)
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(screen)
	# The video fills the screen. Words sit over a dark fade.
	var fade := TextureRect.new()
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.set_color(0, Color(Apps.color(APP, "page"), 0.0))
	shade.gradient.set_color(1, Color(Apps.color(APP, "page"), 0.94))
	shade.gradient.set_offset(0, 0.3 if Cloth.compact else 0.42)
	shade.gradient.set_offset(1, 0.8)
	shade.fill_to = Vector2(0, 1)
	fade.texture = shade
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fade)
	var inset := MarginContainer.new()
	inset.mouse_filter = MOUSE_FILTER_IGNORE
	inset.add_theme_constant_override("margin_left", 16)
	inset.add_theme_constant_override("margin_right", 12)
	inset.add_theme_constant_override("margin_bottom", 16)
	add_child(inset)
	var over := Cloth.row(10)
	inset.add_child(over)
	var under := Cloth.column(3)
	under.size_flags_horizontal = SIZE_EXPAND_FILL
	under.size_flags_vertical = SIZE_SHRINK_END
	over.add_child(under)
	under.add_child(Apps.label(APP, Apps.account(of.who).at, &"bold"))
	if String(of.get("tito", "")) != "":
		under.add_child(Phone.said(APP, "Tito", String(of.tito), &"small", "soft"))
	_line = of.line
	_words = Phone.said(APP, "", _line)
	under.add_child(_words)
	under.add_child(Apps.label(APP, Apps.word(APP, "sound"), &"small", "soft"))
	var buttons := Cloth.column(6 if Cloth.compact else 10)
	buttons.size_flags_vertical = SIZE_SHRINK_END
	over.add_child(buttons)
	var face := Portraits.Face.new(of.who, 34.0 if Cloth.compact else 46.0, APP)
	face.size_flags_horizontal = SIZE_SHRINK_CENTER
	buttons.add_child(face)
	var loud := absi(hash(_line))
	for one: Array in [["horned", str(loud % 900 + 90)], ["bellow", str(loud % 70 + 6)], ["headbutt", Apps.word(APP, "reply_video")], ["share", "Share"]]:
		var pair := Cloth.column(-1)
		var mark := Apps.icon(APP, one[0], 24.0 if Cloth.compact else 32.0, Color.TRANSPARENT if one[0] == "horned" else white)
		mark.size_flags_horizontal = SIZE_SHRINK_CENTER
		pair.add_child(mark)
		if not Cloth.compact:
			var count := Apps.label(APP, one[1], &"small")
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pair.add_child(count)
		buttons.add_child(pair)
	_guest = StringName(of.who)


func _ready() -> void:
	_set_up(_guest)


func _set_up(who: StringName) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-40, -28, 0)
	lamp.shadow_enabled = true
	_studio.add_child(lamp)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("7a4a8e")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("e6e0ee")
	air.environment.ambient_light_energy = 0.5
	_studio.add_child(air)
	var hall := RunHall.open(Run.made().get("decor", {}))
	_studio.add_child(hall)
	if who == &"estela":
		var her := Estela.new()
		_studio.add_child(her)
		Run.dress(her)
		_who = her
	else:
		_who = Guest.create(who)
		_studio.add_child(_who)
		if who == &"tio":
			_who.asleep = false
	_who.position = Vector3(0.5, 0.03, 1.4)
	_who.rotation.y = PI
	var wood := Felt.material(Color("c98f52"), false)
	Felt.add(_spoon, Felt.pill(0.028, 0.75), wood, Vector3(0, -0.36, 0))
	Felt.add(_spoon, Felt.ball(0.095), wood, Vector3(0, 0.06, 0), Vector3(0.85, 1.15, 0.45))
	Felt.add(_spoon, Felt.ball(0.085), Felt.material(Color("7fae6d"), false), Vector3(0, -0.72, 0.02), Vector3(1.0, 1.1, 0.9)) # Tito's hand.
	_studio.add_child(_spoon)
	var high: float = {&"cousins": 0.38, &"tio": 0.62, &"estela": 0.98}.get(who, 0.72)
	_camera.fov = 30.0
	_studio.add_child(_camera)
	_camera.position = _who.position + Vector3(0.15, high + 0.12, 3.5 if who == &"estela" else 2.9)
	_camera.look_at_from_position(_camera.position, _who.position + Vector3(0, high - 0.24, 0))
	_spoon.position = _who.position + Vector3(0.27, high - 0.27, 0.62)
	_spoon.rotation_degrees = Vector3(-10, 0, 20)


func play(on: bool) -> void:
	if on == _playing:
		return
	_playing = on
	_studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_ONCE
	_time = 0.0
	if not on:
		_words.visible_characters = -1


func _process(delta: float) -> void:
	var at := _camera.position
	if _who is Guest:
		_who.look_at_point(at)
	elif _who is Estela:
		_who.look_at_point(at)
	if not _playing:
		return
	_time += delta
	var shown := int(_time * 32.0)
	if not Party.settings.calm:
		_words.visible_characters = shown if shown < _line.length() else -1
	if shown < _line.length() and int(_time * 7.0) != int((_time - delta) * 7.0) and _who is Guest:
		_who.boing(1.6 if int(_time * 7.0) % 2 else -1.4) # Talking is mostly bouncing.
	_spoon.position.y += sin(_time * 3.0) * delta * 0.03
