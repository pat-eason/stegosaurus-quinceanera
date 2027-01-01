extends SceneTree
## Estela in the two poses of her round 1 outfit art, from the same angles.
## godot --path . --fixed-fps 12 --script res://tools/outfit_pair.gd -- <folder> [front|side|face|back] [bare]

const SHOTS := {
	# Where the camera stands round her in degrees, how high, field of view, where it looks, and how wide.
	"front": [-34.0, 9.0, 13.2, Vector3(0.0, 0.55, 0.05)],
	"side": [-74.0, 8.0, 13.2, Vector3(0.0, 0.55, 0.12)],
	"face": [-20.0, 4.0, 5.2, Vector3(0.0, 0.76, -0.48)],
	"back": [-150.0, 12.0, 13.2, Vector3(0.0, 0.55, 0.12)],
	"right": [70.0, 8.0, 13.2, Vector3(0.0, 0.55, 0.12)],
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = 2.0 if args.has("fine") else 1.0
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	await process_frame
	var girl := Estela.new()
	girl.posing = true
	girl.gown = not args.has("bare")
	root.add_child(girl)
	# A soft shadow on the paper.
	var dim := StandardMaterial3D.new()
	dim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shade := Color("7d5540", 0.62)
	dim.albedo_texture = load("res://tools/girl_studio.gd")._wash(shade, Color(shade, 0.0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.9, 2.3) if girl.gown else Vector2(1.0, 1.9)
	Felt.add(root, plane, dim, Vector3(0, 0.001, 0.12))
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	var picked := SHOTS.keys().filter(func(k: String) -> bool: return args.has(k))
	for shot: String in SHOTS:
		if picked and not picked.has(shot):
			continue
		var s: Array = SHOTS[shot]
		var turn := deg_to_rad(s[0])
		var away := Vector3(0, 0, -7.5).rotated(Vector3.RIGHT, deg_to_rad(s[1])).rotated(Vector3.UP, -turn)
		cam.position = s[3] + away
		cam.look_at(s[3])
		cam.fov = s[2] * (1.25 if root.size.y > root.size.x else 1.0)
		girl.hold = {}
		if not args.has("plain"):
			girl.face.mood = "delighted"
			match shot:
				"front", "face":
					girl.hold = {"leg_fr": Vector3(0.85, 0, -0.10), "neck1": Vector3(0.51, 0, 0), "neck2": Vector3(0.20, 0.16, 0.10), "head": Vector3(-0.60, 0.20, 0.14)}
				"side":
					girl.hold = {"neck1": Vector3(0.60, 0, 0), "neck2": Vector3(0.24, 0.19, 0.0), "head": Vector3(-0.73, 0.35, 0.0)}
		girl.face.watching = cam.position
		for i in 16: await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], shot])
		RenderingServer.render_loop_enabled = false
	quit()
