extends SceneTree
## Renders guests in all four moods, for art reviews: waiting, met, unmet, limp.
## Run with: godot --path . --script res://tools/mood_shots.gd -- <folder> [names...]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var room: RehearsalRoom = load("res://scenes/rehearsal_room.tscn").instantiate()
	root.add_child(room)
	for i in 3:
		await process_frame
	room.hud.visible = false
	room.set_tilt_shift(false)
	for guest: Guest in room.guests.values():
		guest.visible = false
	room.estela.visible = false
	room.set_process(false)
	for kind in args.slice(1):
		var row: Array[Guest] = []
		for mood in 4:
			var guest := Guest.create(StringName(kind))
			room.add_child(guest)
			guest.position = Vector3(-1.5 + mood, 0, 0.5)
			guest.rotation.y = PI * 0.96
			var cause := guest.position + Vector3(-1, 0.5, 0.3)
			guest.feel(mood as Puppet.Mood, cause if mood == Puppet.Mood.UNMET else Vector3.INF)
			guest.look_at_point(cause if mood == Puppet.Mood.UNMET else room.camera.position)
			row.append(guest)
		for shot: Array in [["close", 24.0, Vector3(0, 1.9, 7.5)], ["play", 62.0, Vector3(0, 7.6, 7.6)]]:
			room.camera.fov = shot[1]
			room.camera.position = shot[2]
			room.camera.look_at(Vector3(0, 0.55, 0.5))
			for i in 24:
				await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if shot[0] == "play": # Each guest is about 52 pixels wide here.
				image = image.get_region(Rect2i(image.get_size() / 2 - Vector2i(200, 110), Vector2i(400, 200)))
			image.save_png("%s/%s-%s.png" % [args[0], kind, shot[0]])
		for guest in row:
			guest.queue_free()
	quit()
