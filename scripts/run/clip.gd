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
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("3a1733")
	paper.content_margin_bottom = 14
	add_theme_stylebox_override("panel", paper)
	var column := Cloth.column(8)
	add_child(column)
	var tall := minf(wide * 0.95, 430.0)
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
	column.add_child(screen)
	var inset := MarginContainer.new()
	inset.mouse_filter = MOUSE_FILTER_IGNORE
	inset.add_theme_constant_override("margin_left", 16)
	inset.add_theme_constant_override("margin_right", 16)
	column.add_child(inset)
	var under := Cloth.column(4)
	inset.add_child(under)
	under.add_child(Cloth.label("@" + Apps.account(of.who).at, &"label", Color("ffb52b")))
	var asked := Phone.said("Tito", String(of.get("tito", "")), &"small")
	asked.add_theme_color_override("default_color", Color("d9c5e8"))
	if String(of.get("tito", "")) != "":
		under.add_child(asked)
	_line = of.line
	_words = Phone.said("", _line, &"body")
	_words.add_theme_color_override("default_color", Color("fff3dc"))
	under.add_child(_words)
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
	var high: float = {&"cousins": 0.38, &"tio": 0.62}.get(who, 0.72)
	_camera.fov = 30.0
	_studio.add_child(_camera)
	_camera.position = _who.position + Vector3(0.15, high + 0.12, 2.9)
	_camera.look_at_from_position(_camera.position, _who.position + Vector3(0, high, 0))
	_spoon.position = _who.position + Vector3(0.17, high - 0.42, 0.95)
	_spoon.rotation_degrees = Vector3(-18, 0, 14)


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
