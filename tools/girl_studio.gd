extends SceneTree
## Studio pictures of one birthday girl: all sides, face, profile and a turn.
## godot --path . --fixed-fps 12 --script res://tools/girl_studio.gd -- <name> <folder>
func _initialize():
	var args := OS.get_cmdline_user_args()
	var who := args[0]
	var folder := args[1]
	var world := WorldEnvironment.new(); var e := Environment.new(); world.environment = e
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("efe4d3")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("f1e8e2"); e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white=2.0
	root.add_child(world)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 35, 0); sun.light_color = Color("fff0dc"); sun.light_energy = 1.0; sun.shadow_enabled = true; sun.light_angular_distance = 3.0; sun.shadow_blur=2.0; sun.directional_shadow_mode=0; sun.directional_shadow_max_distance=14
	root.add_child(sun)
	var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-15, -60, 0); fill.light_energy = 0.25; fill.light_color=Color("dfe6ff"); root.add_child(fill)
	var floor_ := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(30, 30); floor_.mesh = pl; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("efe4d3"); floor_.material_override = fm; root.add_child(floor_)
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true
	await process_frame
	var girls := []
	for i in 4:
		var g = load("res://scripts/%s.gd" % who).new(); root.add_child(g); g.set("posing", true); g.set("composed", true); g.set("gown", args.has("gown")); g.set("sleepy", 0.3)
		girls.append(g); g.position.x = (i - 1.5) * 1.35; g.rotation.y = [PI/2, PI, 0, PI*0.80][i]
	var shots := {"all": [Vector3(0, .75, 11), Vector3(0, .62, 0), 16.0], "face": [girls[1].position + Vector3(.35, 1.1, 2.4), girls[1].position + Vector3(0, .98, 0), 17.0], "side": [girls[0].position + Vector3(0, 1.1, 2.6), girls[0].position + Vector3(-.2, .95, 0), 19.0], "three": [girls[3].position + Vector3(0,.9,3.6), girls[3].position + Vector3(0,.62,0), 24.0]}
	for s in shots:
		cam.position = shots[s][0]; cam.look_at(shots[s][1]); cam.fov = shots[s][2]
		for g in girls: g.look_at_point(cam.position if s != "all" else g.global_transform * Vector3(0,1,-5))
		for i in (14 if s == "all" else 6): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder + "/%s.png" % s)
	quit()
