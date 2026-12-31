extends SceneTree
## Renders each asset up close, plus the whole room, for art reviews.
## Run with: godot --path . --script res://tools/review_shots.gd -- <folder> [names...]

const VIEWS := {
	"room": [],
	"estela": [Vector3(1.9, 1.7, 3.0), Vector3(-0.5, 0.5, -0.5)],
	"abuela": [Vector3(-0.6, 1.4, 2.8), Vector3(0.5, 0.48, 0.5)],
	"tio": [Vector3(-0.4, 1.2, 2.2), Vector3(0.5, 0.35, 0.5)],
	"cousins": [Vector3(-0.2, 1.0, 1.9), Vector3(0.5, 0.25, 0.5)],
	"cake": [Vector3(-0.5, 1.5, 2.8), Vector3(0.5, 0.45, 0.5)],
	"set": [Vector3(-3.4, 3.2, 6.0), Vector3(0.1, 0.3, -0.6)],
	"props": [Vector3(-1.5, 2.8, 4.0), Vector3(-3.2, 0.3, -4.2)],
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var room: RehearsalRoom = load("res://scenes/rehearsal_room.tscn").instantiate()
	root.add_child(room)
	await _frames(4)
	for view: String in VIEWS:
		if args.size() > 1 and not view in args:
			continue
		var solo := RoomRules.PIECES.has(StringName(view))
		for piece: StringName in room.guests:
			var guest: Guest = room.guests[piece]
			guest.visible = not solo or piece == StringName(view)
			var cell: Vector2i = {&"cake": Vector2i(3, 2), &"cousins": Vector2i(3, 0),
				&"abuela": Vector2i(3, 1), &"tio": Vector2i(2, 2)}[piece]
			guest.position = Vector3(0.5, 0, 0.5) if solo else PlaySet.tile_center(cell)
			guest.rotation.y = PI * 0.93
		room.estela.visible = not solo
		room.estela.position = PlaySet.tile_center(RoomRules.TWIRL)
		room.estela.rotation.y = PI * 0.8
		room.hud.visible = view == "room"
		room.set_tilt_shift(view == "room")
		if view == "room":
			room.frame_room()
		else:
			room.camera.fov = 26.0
			room.camera.position = VIEWS[view][0]
			room.camera.look_at(VIEWS[view][1])
		await _frames(14)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, view], 0.88)
	quit()


func _frames(count: int) -> void:
	for i in count:
		await process_frame
