extends SceneTree
## Pictures of props sewn in Blender, next to the ones built from parts.
## godot --path . --script res://tools/prop_pair.gd -- <folder> [look=0] [turn=28] [size=900] <id>...

const LIGHT := Vector3(-46, -38, 0)

var world := SubViewport.new()
var camera := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: Array[String] = []
	var set_to := {"look": 0, "turn": 28, "size": 900, "zoom": 100, "fuzz": 2, "tilt": -20}
	var args := OS.get_cmdline_user_args()
	for arg in args.slice(1):
		if "=" in arg:
			set_to[arg.get_slice("=", 0)] = int(arg.get_slice("=", 1))
		else:
			ids.append(arg)
	world.size = Vector2i.ONE * int(set_to.size)
	world.msaa_3d = Viewport.MSAA_4X
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(world)
	world.add_child(camera)
	_light()
	Felt.set_fuzz(set_to.fuzz)
	for id in ids:
		var seen := AABB()
		var lift := 0.0
		for old: bool in [false, true]:
			Plush.old_ones = old
			if not old and not Plush.has(id):
				continue
			var item := _make(id, set_to.look)
			world.add_child(item)
			item.rotation_degrees.y = set_to.turn + (180 if id == "vacuum" else 0)
			camera.rotation_degrees = Vector3(set_to.tilt, 0, 0)
			camera.fov = 22
			if not old or not seen.has_volume():
				var first := true
				var tris := 0
				for node: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
					var box := node.global_transform * node.get_aabb()
					seen = box if first else seen.merge(box)
					first = false
					tris += node.mesh.get_faces().size() / 3
				print(id, " ", tris, " triangles, ", item.find_children("*", "MeshInstance3D", true, false)[0].get_aabb())
			if seen.position.y < -0.1: # Hanging things hang below the floor without this.
				item.position.y = 0.05 - seen.position.y
				seen.position.y = 0.05
			elif old and item.position.y == 0 and lift > 0:
				item.position.y = lift
			lift = item.position.y
			camera.position = seen.get_center() + camera.basis.z * seen.size.length() * 2.75 * 100.0 / float(set_to.zoom)
			for i in 4:
				await RenderingServer.frame_post_draw
			world.get_texture().get_image().save_png("%s/%s-%s.png" % [args[0], id, "before" if old else "after"])
			item.free()
	world.free()
	quit()


func _make(id: String, look: int) -> Node3D:
	if Decor.LIST.has(id):
		return Decor.make(StringName(id), look)
	if PartyPieces.PIECES.has(id):
		return PartyPieces.build(id, look)
	return HallThings.make(StringName(id)) if HallThings.LIST.has(id) and id != "carpet" else CleaningThings.build(id, look)


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = LIGHT
	sun.light_color = Color("ffeccf")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 20.0
	world.add_child(sun)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-25, 150, 0)
	back.light_color = Color("ffd9b8")
	back.light_energy = 0.45
	world.add_child(back)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 30
	ground.mesh = plane
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color("e6d6bf")
	ground.material_override.roughness = 1.0
	world.add_child(ground)
	var around := Environment.new()
	around.background_mode = Environment.BG_COLOR
	around.background_color = Color("e9dcc8")
	around.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	around.ambient_light_color = Color("e6dfe8")
	around.ambient_light_energy = 0.42
	around.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var holder := WorldEnvironment.new()
	holder.environment = around
	world.add_child(holder)
