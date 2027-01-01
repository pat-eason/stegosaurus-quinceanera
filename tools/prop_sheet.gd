extends SceneTree
## godot --path game --script res://tools/prop_sheet.gd -- <absolute output prefix> [look]

var world := SubViewport.new()
var camera := Camera3D.new()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for player: AudioStreamPlayer in root.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	var args := OS.get_cmdline_user_args()
	var path := args[0]
	var look := int(args[1])%4 if args.size() > 1 else 0
	world.size = Vector2i(384, 384)
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world.msaa_3d = Viewport.MSAA_4X
	root.add_child(world)
	world.add_child(camera)
	_build_light()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var ids: Array[String] = ["bag", "broom", "vacuum", "mop", "duster",
		"guest_table", "feast_table", "party_chair", "jukebox", "armchair",
		"cabinet", "stage", "long_table", "round_table", "chair",
		"bucket", "dustpan", "spray", "tied_bag", "vacuum_head",
		"cup", "plate", "napkin", "streamer", "balloon_skin", "sock"]
	for id: String in PartyPieces.PIECES.keys()+HallThings.LIST.keys():
		if id not in ids:
			ids.append(id)
	ids.erase("carpet")
	ids.append("clean_carpet")
	var report := FileAccess.open(path+".csv", FileAccess.WRITE)
	report.store_line("piece,triangles,surfaces")
	for side: int in [384, 144]:
		var sheet := Image.create_empty(side*5, side*ceili(ids.size()/5.0), false, Image.FORMAT_RGB8)
		camera.rotation_degrees = Vector3(-23 if side == 384 else -46, 24 if side == 384 else 8, 0)
		for i in ids.size():
			var id: String = ids[i]
			var item: Node3D
			if PartyPieces.PIECES.has(id):
				item = PartyPieces.build(id, look)
			elif HallThings.LIST.has(id):
				item = HallThings.make(id)
			else:
				item = CleaningThings.build(id.trim_prefix("clean_"), look)
			world.add_child(item)
			if id == "vacuum":
				item.rotation.y = PI
			var bounds := AABB()
			var tris := 0
			var calls := 0
			for node: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
				var box: AABB = Transform3D(camera.basis.inverse(), Vector3.ZERO) * node.global_transform * node.get_aabb()
				bounds = box if calls == 0 else bounds.merge(box)
				tris += node.mesh.get_faces().size()/3
				calls += node.mesh.get_surface_count()
			for batch: MultiMeshInstance3D in item.find_children("*", "MultiMeshInstance3D", true, false):
				var many := batch.multimesh
				tris += many.mesh.get_faces().size()/3 * many.instance_count
				calls += many.mesh.get_surface_count()
			if side == 384:
				report.store_line("%s,%d,%d" % [id, tris, calls])
			camera.position = camera.basis * (bounds.get_center()+Vector3(0, 0, 6))
			camera.size = maxf(bounds.size.x, bounds.size.y)*1.09 if side == 384 else 3.35
			await RenderingServer.frame_post_draw
			var pic := world.get_texture().get_image()
			pic.convert(Image.FORMAT_RGB8)
			pic.resize(side, side, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(0, 0, side, side), Vector2i(i%5, i/5)*side)
			item.free()
		sheet.save_png(path+("_close.png" if side == 384 else "_play.png"))
	world.free()
	quit()

func _build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -38, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	world.add_child(sun)
	var surroundings := Environment.new()
	surroundings.background_mode = Environment.BG_COLOR
	surroundings.background_color = Color("caa27c")
	surroundings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.ambient_light_color = Color("d9d3e6")
	surroundings.ambient_light_energy = 0.30
	surroundings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var holder := WorldEnvironment.new()
	holder.environment = surroundings
	world.add_child(holder)
