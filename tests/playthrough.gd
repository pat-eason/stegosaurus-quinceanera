extends SceneTree
## Plays the room with real pointer events and saves screenshots.
## Run with: godot --path . --script res://tests/playthrough.gd -- <output folder>

var room: Node
var folder := "user://"


func _initialize() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		folder = OS.get_cmdline_user_args()[0]
	room = load("res://scenes/rehearsal_room.tscn").instantiate()
	root.add_child(room)
	_run()


func _run() -> void:
	await _frames(12)
	await _shot("1-start")
	await _drag(&"cake", Vector2i(1, 2)) # Refused: Estela's path.
	_check(room.plan.is_empty(), "gold tiles are refused")
	await _drag(&"cake", Vector2i(0, 0)) # Refused: not the right wall.
	_check(room.plan.is_empty(), "cake is refused away from the right wall")

	await _drag(&"cake", Vector2i(3, 0))
	await _drag(&"cousins", Vector2i(2, 1))
	await _drag(&"abuela", Vector2i(0, 1))
	await _drag(&"tio", Vector2i(3, 3))
	_check(room.plan.size() == 4, "all four guests placed by dragging")
	await _shot("2-bad-plan")
	await _play("3-mishap", 4)

	room.reset()
	_check(room.plan.is_empty(), "start over empties the room")
	room.undo()
	_check(room.plan.size() == 4, "undo brings the plan back")
	room.reset()
	await _drag(&"cake", Vector2i(3, 2))
	await _drag(&"cousins", Vector2i(3, 0))
	await _drag(&"abuela", Vector2i(3, 1))
	await _drag(&"tio", Vector2i(2, 2))
	await _shot("4-good-plan")
	await _play("5-party", 0)
	await _shot("6-after")
	quit(0 if _failures == 0 else 1)


var _failures := 0


func _check(ok: bool, what: String) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", what])
	_failures += 0 if ok else 1


func _play(shot: String, expected: int) -> void:
	room.play()
	var done := [false, 0]
	room.show_finished.connect(func(found: Array[StringName]) -> void:
		done[0] = true
		done[1] = found.size(), CONNECT_ONE_SHOT)
	var step := 0
	var next := Time.get_ticks_msec()
	while not done[0]:
		await process_frame
		if Time.get_ticks_msec() >= next:
			next = Time.get_ticks_msec() + 900
			await _shot("%s-%02d" % [shot, step])
			step += 1
	_check(done[1] == expected, "%s has %d mishaps" % [shot, expected])


func _drag(piece: StringName, cell: Vector2i) -> void:
	var from: Vector2 = room.camera.unproject_position(room.guests[piece].position + Vector3(0, 0.38, 0))
	var to: Vector2 = room.camera.unproject_position(PlaySet.tile_center(cell))
	_button(from, true)
	await _frames(2)
	for i in 3:
		var motion := InputEventMouseMotion.new()
		motion.position = from.lerp(to, (i + 1) / 3.0)
		motion.global_position = motion.position
		root.push_input(motion, true)
		await _frames(1)
	_button(to, false)
	await create_timer(0.35).timeout


func _button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	root.push_input(event, true)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, shot])
