extends SceneTree
## Studio pictures of one birthday girl: all sides, face, profile and a turn.
## godot --path . --fixed-fps 12 --script res://tools/girl_studio.gd -- <name> <folder>
## Add hero for square pictures of one girl, gown to dress her, and cutout to
## leave the background and shadows out.


func _initialize():
	var args := OS.get_cmdline_user_args()
	var who := args[0]
	var folder := args[1]
	root.msaa_2d = Viewport.MSAA_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = 2.0
	_studio()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	await process_frame
	var girls: Array[BirthdayGirl] = []
	for i in (1 if args.has("hero") else 4):
		var g = load("res://scripts/%s.gd" % who).new()
		root.add_child(g)
		g.set("posing", true)
		g.set("composed", true); g.set("gown", args.has("gown"))
		g.set("sleepy", .3)
		girls.append(g)
		g.rotation.y = [PI/2, PI, 0, PI*0.80][i]
	# Camera distances are for a 1.41 m toy.
	var size := _stage(girls) / 1.41
	var eyes := girls[-1].eyes[0].global_position.y / size
	if args.has("hero"): # Square pictures of one girl, for showing.
		for g in girls:
			g.rotation.y = PI
			g.visible = g == girls[0]
			g.position = Vector3.ZERO
			g.look_at_point(Vector3(-1.5, 1.4, 6.0))
		var up := 1.13 if args.has("gown") else 1.0
		var hero := {"turn": [Vector3(-4.6, 1.5, 5.4), .64, 16.5], "front": [Vector3(0, 1.1, 7.0), .66, 13.5], "back": [Vector3(-3.9, 1.7, -5.9), .62, 16.5], "side": [Vector3(-6.7, 1.3, 2.2), .62, 17.5], "face": [Vector3(-1.05, eyes + .25, 2.7), eyes - .02, 14.0 * up]}
		for s in hero:
			cam.position = hero[s][0] * size
			cam.look_at(Vector3(0, hero[s][1] * size * (1.0 if s != "face" else up), 0.0))
			if s == "face": # Look at the face, wherever it is.
				var face := (girls[0].eyes[0].global_position + girls[0].eyes[1].global_position) / 2.0 + Vector3(0, -0.02, 0)
				cam.position = face + Vector3(-1.05, 0.25, 2.5) * size * up
				cam.look_at(face)
			cam.fov = hero[s][2]
			# Let her settle without drawing. This needs --fixed-fps.
			RenderingServer.render_loop_enabled = false
			for i in 11: await process_frame
			RenderingServer.render_loop_enabled = true
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder + "/%s.png" % s)
		quit()
		return
	var shots := {
		"all": [Vector3(0, .95, 9.55), Vector3(0, .69, 0), 16.0, -1],
		"face": [Vector3(.35, eyes, 2.4), Vector3(0, eyes - .10, 0), 18.0, 1],
		"side": [Vector3(0, 1.1, 2.6), Vector3(-.10, .97, 0), 21.0, 0],
		"three": [Vector3(0, .9, 3.6), Vector3(0, .7, 0), 26.0, 3],
	}
	for s in shots:
		var index: int = shots[s][3]
		var at: Vector3 = girls[index].position if index >= 0 else Vector3.ZERO
		cam.position = at + shots[s][0] * size
		cam.look_at(at + shots[s][1] * size)
		cam.fov = shots[s][2]
		for g in girls:
			g.visible = index < 0 or g == girls[index]
			g.look_at_point(cam.position if s != "all" else g.global_transform * Vector3(0, 1, -5))
		for i in (14 if s == "all" else 6): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder + "/%s.png" % s)
	quit()


func _studio():
	light(root)


## The studio's lights and paper. Other tools borrow them.
static func light(root: Window) -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	world.environment = e
	e.background_mode = Environment.BG_CANVAS
	e.background_canvas_max_layer = -1
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("ffecdf")
	e.ambient_light_energy = 0.29
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.32
	root.add_child(world)
	if OS.get_cmdline_user_args().has("cutout"):
		root.transparent_bg = true
		RenderingServer.set_default_clear_color(Color("fff5e6")) # Eyes reflect it.
		e.background_mode = Environment.BG_CLEAR_COLOR

	var paper := CanvasLayer.new()
	paper.layer = -1
	root.add_child(paper)
	var backdrop := TextureRect.new()
	backdrop.texture = _wash(Color("fff5e6"), Color("f6e1ce"))
	paper.add_child(backdrop)
	paper.visible = not OS.get_cmdline_user_args().has("cutout")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var key := _light(root, Vector3(-48, -38, 0), "fff0dc", 0.9)
	key.shadow_enabled = true
	key.shadow_opacity = 0.48
	key.shadow_normal_bias = 1.6
	key.shadow_blur = 2.0
	key.directional_shadow_max_distance = 14.0
	_light(root, Vector3(-10, 42, 0), "edf3ff", 0.18)
	_light(root, Vector3(-32, 150, 0), "ffe2bb", 0.53)


static func _light(root: Window, angle: Vector3, tint: String, energy: float) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angle
	light.light_color = Color(tint)
	light.light_energy = energy
	root.add_child(light)
	return light


static func _wash(center: Color, edge: Color) -> GradientTexture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([center, edge])
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


# Find the soles in the posed girl's rest mesh. Some girls have four feet.
func _stage(girls: Array[BirthdayGirl]) -> float:
	var girl := girls[0]
	var height := 0.0
	var plain := OS.get_cmdline_user_args().has("cutout")
	var feet := {}
	for body in girl.skeleton.get_children():
		if not body is MeshInstance3D or not body.mesh or body.name.begins_with("dress"):
			continue
		height = maxf(height, body.mesh.get_aabb().end.y)
		for surface in body.mesh.get_surface_count():
			var points: PackedVector3Array = body.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for p in points:
				if p.y > 0.025:
					continue
				var foot := Vector2(1 if p.x >= 0 else -1, signf(p.z) if girl.gait.size() == 4 else 0.0)
				var point := Vector2(p.x, p.z)
				feet[foot] = feet.get(foot, Rect2(point, Vector2.ZERO)).expand(point)
	for i in girls.size():
		girls[i].position.x = (i - 1.5) * height * 0.82
		for sole: Rect2 in feet.values():
			if plain:
				continue
			_shadow(girls[i], sole, 3.6, 0.21)
			_shadow(girls[i], sole, 1.68, 0.77)
	return height


func _shadow(girl: Node3D, sole: Rect2, spread: float, strength: float):
	var shade := Color("663f2a", strength)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _wash(shade, Color(shade, 0.0))
	var plane := PlaneMesh.new()
	plane.size = sole.size * spread
	var center := sole.get_center()
	var shadow := Felt.add(girl, plane, mat, Vector3(center.x, 0.001, center.y))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
