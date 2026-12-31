extends SceneTree
## Renders a birthday girl like her design sheet: side, front, back, then happy
## and sorry. Run with:
## godot --path . --fixed-fps 12 --script res://tools/girl_shots.gd -- <folder> [names...]

const GIRLS := {"estela": "res://scripts/estela.gd", "brigida": "res://scripts/brigida.gd", "valentina": "res://scripts/valentina.gd",
	"renata": "res://scripts/renata.gd", "pepita": "res://scripts/pepita.gd"}
const TALL := {"estela": 1.35, "brigida": 1.8, "valentina": 1.45, "renata": 1.45, "pepita": 0.5}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var room: RehearsalRoom = load("res://scenes/rehearsal_room.tscn").instantiate()
	root.add_child(room)
	for i in 3:
		await process_frame
	for child in room.get_children():
		if child is PlaySet or child is Guest or child is Estela:
			child.visible = false
	room.hud.visible = false
	room.set_tilt_shift(false)
	room.set_process(false)
	Felt.add(room, Felt.box(Vector3(14, 0.1, 10)), Felt.material(Color("f0dfc4"), false), Vector3(0, -0.05, 0))
	for who: String in (args.slice(1) if args.size() > 1 else GIRLS.keys()):
		var tall: float = TALL[who]
		var row: Array[Puppet] = []
		for i in 5:
			var girl: Puppet = load(GIRLS[who]).new()
			room.add_child(girl)
			girl.position.x = (i - 2) * tall * 0.86
			girl.rotation.y = [PI * 0.5, PI, 0.0, PI * 0.88, PI * 0.88][i]
			girl.cheering = i == 3
			girl.sorry = i == 4
			if girl is Brigida:
				girl.lag = 0.0
			if girl is Renata:
				girl.crying = i == 4
			Felt.contact_shadow(girl, tall * 0.24)
			row.append(girl)
		room.camera.fov = 14.0
		room.camera.position = Vector3(0, tall * 1.0, tall * 8.2)
		room.camera.look_at(Vector3(0, tall * 0.5, 0))
		for i in 28:
			for girl in row:
				girl.look_at_point(room.camera.position)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], who])
		room.camera.fov = 9.0
		room.camera.position = Vector3(-tall * 0.86, tall * 0.95, tall * 7.0)
		room.camera.look_at(Vector3(-tall * 0.86, tall * 0.74, 0))
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-face.png" % [args[0], who])
		for girl in row:
			girl.queue_free()
	quit()
