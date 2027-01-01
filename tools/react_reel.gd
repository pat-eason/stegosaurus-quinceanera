extends SceneTree
## Films one relative's face moving through moods, then the whole figure turning
## and hopping, to see what joins in: mustaches, hairpins, shawls.
## A mood written "talk:happy" has them say a line while they feel it.
## godot --path . --resolution 640x640 --fixed-fps 24 --script res://tools/react_reel.gd -- <class file> <folder> <turn> <mood,mood,...> [every nth frame] [face, to stop before the turn]

const BEAT := 34 ## Frames for each mood.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = 1.0
	load("res://tools/girl_studio.gd").light(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 14.0
	await process_frame
	var who: Kin = load("res://scripts/%s.gd" % args[0]).new()
	who.posing = true
	root.add_child(who)
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	for i in 30: await process_frame
	var nth := int(args[4]) if args.size() > 4 else 1
	var middle := (who.eyes[0].global_position + who.eyes[1].global_position) / 2.0 + Vector3(0, -0.02, 0)
	cam.position = middle + Vector3(0, 0.08, -2.7).rotated(Vector3.UP, deg_to_rad(float(args[2])))
	cam.look_at(middle)
	var at := 0
	for feeling in args[3].split(","):
		var talks: bool = feeling.begins_with("talk")
		if talks: # As in "talk:happy".
			who.say("Mi niña bonita! Your gown is so beautiful, I may weep.")
			feeling = feeling.trim_prefix("talk:")
		who.face.mood = StringName(feeling)
		for i in BEAT * (3 if talks else 1):
			at = await _shoot(args[1], at, nth)
	if args.size() > 5: # Faces only.
		quit()
		return
	# Back off for the cloth: a turn each way, then two hops.
	who.face.mood = &"delighted"
	cam.fov = 17.0
	cam.position = Vector3(0, 0.85, -4.6)
	cam.look_at(Vector3(0, 0.60, 0.05))
	for i in 96:
		var t := i / 24.0
		who.rotation.y = 0.9 * sin(t * 4.2) * (1.0 - smoothstep(1.9, 2.2, t))
		who.position.y = 0.10 * absf(sin(t * 6.5)) * smoothstep(2.1, 2.3, t) * (1.0 - smoothstep(3.3, 3.5, t))
		at = await _shoot(args[1], at, nth)
	quit()


func _shoot(folder: String, at: int, nth: int) -> int:
	RenderingServer.render_loop_enabled = at % nth == nth - 1
	await process_frame
	if at % nth == nth - 1:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%04d.png" % [folder, at / nth])
	return at + 1
