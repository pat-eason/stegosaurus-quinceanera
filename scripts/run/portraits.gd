class_name Portraits
extends RefCounted
## Little pictures of everybody's face, for the circles beside their names.

const WHO: Array[StringName] = [&"abuela", &"papa", &"tia", &"primo", &"cousins", &"madrina", &"tio"]

static var faces := {}


## Takes the pictures that are still missing. Needs a few frames each.
static func take(under: Node) -> void:
	if not faces.has("estela"):
		faces["estela"] = load("res://assets/profile/estela-face.jpg")
	if DisplayServer.get_name() == "headless" or faces.size() > WHO.size():
		return
	var studio := SubViewport.new()
	studio.size = Vector2i(160, 160)
	studio.own_world_3d = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	under.add_child(studio)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-42, -30, 0)
	studio.add_child(lamp)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("e6e0ee")
	air.environment.ambient_light_energy = 0.5
	studio.add_child(air)
	var camera := Camera3D.new()
	camera.fov = 24.0
	studio.add_child(camera)
	for i in WHO.size():
		if faces.has(String(WHO[i])):
			continue
		air.environment.background_color = [Color("f7b3c8"), Color("8fd0e6"), Color("ffcf73"), Color("a9d68f"), Color("d3bdf0"), Color("ffc3a0"), Color("9fdccf")][i]
		var guest := Guest.create(WHO[i])
		studio.add_child(guest)
		var high: float = {&"cousins": 0.38, &"tio": 0.50, &"abuela": 0.74}.get(WHO[i], 0.84)
		var far := 2.9 if WHO[i] == &"cousins" else 2.1
		camera.position = Vector3(0.25, high + 0.12, -far)
		camera.look_at(Vector3(0, high, 0))
		guest.look_at_point(camera.position)
		for frame in 9:
			await under.get_tree().process_frame
		if not is_instance_valid(under) or not under.is_inside_tree():
			return
		await RenderingServer.frame_post_draw
		if not is_instance_valid(under) or not under.is_inside_tree():
			return
		faces[String(WHO[i])] = ImageTexture.create_from_image(studio.get_texture().get_image())
		guest.free()
	studio.queue_free()


## A round picture with a stitched rim, or a letter on felt for everybody
## who has no puppet yet.
class Face extends Control:
	var who := ""
	## Inside an app there's no felt rim, and the letters are the app's.
	var app := ""
	var egg := false
	## How much of the picture shows, for circles small enough to need the face alone.
	var close := 0.5

	func _init(of: String, side: float, on := "", as_egg := false) -> void:
		who = of
		app = on
		egg = as_egg
		custom_minimum_size = Vector2(side, side * 102.0 / 90.0) if egg else Vector2.ONE * side
		mouse_filter = MOUSE_FILTER_IGNORE
		size_flags_vertical = SIZE_SHRINK_CENTER

	func _draw() -> void:
		if egg:
			_draw_egg()
			return
		var middle := custom_minimum_size / 2.0
		var r := middle.x - 2.0
		if app == "":
			draw_circle(middle, r + 2.0, Cloth.color(&"rosa"), true, -1.0, true)
		else:
			r = middle.x
		var texture: Texture2D = Portraits.faces.get(who)
		if texture:
			var ring := PackedVector2Array()
			var grain := PackedVector2Array()
			for i in 40:
				var way := Vector2.from_angle(TAU * i / 40.0)
				ring.append(middle + way * r)
				grain.append(Vector2(0.5, 0.5 - (0.5 - close) * 0.35) + way * close)
			draw_colored_polygon(ring, Color.WHITE, grain, texture)
			return
		var cloths: Array[Color] = [Color("8fd0e6"), Color("ffcf73"), Color("a9d68f"), Color("d3bdf0"), Color("ffc3a0"), Color("9fdccf")]
		draw_circle(middle, r, cloths[absi(who.hash()) % cloths.size()], true, -1.0, true)
		var letter: String = Apps.account(who).name.trim_prefix("Don ").trim_prefix("Doña ").left(1)
		var font := Cloth.font(&"title") if app == "" else Apps.font(app, &"bold")
		var tall := int(r * (1.15 if app == "" else 0.95))
		var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		draw_string(font, middle + Vector2(-wide / 2.0, tall * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Cloth.color(&"ink") if app == "" else Apps.color("extinctagram", "ink"))

	## Profile pictures on Extinctagram are eggs, with an orange ring.
	func _draw_egg() -> void:
		var around := func(inset: float) -> PackedVector2Array:
			var shape := PackedVector2Array()
			var high := custom_minimum_size.y
			for i in 64:
				var way := Vector2.from_angle(TAU * i / 64.0)
				shape.append(Vector2(custom_minimum_size.x / 2.0, high * 0.58) + Vector2(way.x * (custom_minimum_size.x / 2.0 - inset), way.y * (high * (0.58 if way.y < 0.0 else 0.42) - inset)))
			return shape
		draw_colored_polygon(around.call(0.0), Apps.color(app))
		draw_colored_polygon(around.call(3.0), Apps.color(app, "page"))
		var picture: PackedVector2Array = around.call(6.0)
		var grain := PackedVector2Array()
		for point in picture:
			grain.append(Vector2(0.5, 0.5) + (point - custom_minimum_size / 2.0) / custom_minimum_size.y)
		var texture: Texture2D = Portraits.faces.get(who)
		if texture:
			draw_colored_polygon(picture, Color.WHITE, grain, texture)
		var rim: PackedVector2Array = around.call(1.5)
		rim.append(rim[0])
		draw_polyline(rim, Apps.color(app), 3.0, true)
