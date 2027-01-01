extends SceneTree
## Films Estela talking through her moods, walking and twirling, under the
## stage's own light. Saves numbered frames. One part can be filmed at a time:
## godot --path . --fixed-fps 24 --script res://tools/estela_reel.gd -- <folder> [talk1|talk2|walk|twirl] [every N frames]

const FPS := 24
## Seconds, mood, line. An empty line is a beat without words.
const TALK1 := [[1.1, "rest", ""], [2.2, "happy", "Hi! I'm Estela."], [0.5, "happy", ""], [3.0, "embarrassed", "I think something is stuck to my tail. Again."], [0.8, "apologetic", ""]]
const TALK2 := [[2.4, "hopeful", "Do you think everybody will come?"], [0.9, "hopeful", ""], [1.0, "startled", ""], [1.3, "sad", "Even Tía?"], [0.5, "sad", ""], [1.9, "laughing", "Ha ha ha! Of course she is!"], [1.1, "delighted", ""]]

var _girl: Estela
var _cam := Camera3D.new()
var _words := Label.new()
var _folder := ""
var _part := ""
var _count := 0
var _skip := 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	_skip = int(args[2]) if args.size() > 2 else 1
	root.msaa_3d = Viewport.MSAA_4X
	var light := StageLight.new()
	root.add_child(light)
	root.add_child(PlaySet.new())
	root.add_child(_cam)
	_cam.current = true
	await process_frame # The window has its real size now.
	await process_frame
	_words.add_theme_font_size_override("font_size", int(root.size.y * 0.042))
	_words.add_theme_color_override("font_color", Color("5b2c35"))
	_words.add_theme_constant_override("outline_size", int(root.size.y * 0.014))
	_words.add_theme_color_override("font_outline_color", Color("fff3e4"))
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var layer := CanvasLayer.new()
	root.add_child(layer)
	layer.add_child(_words)
	_words.position = Vector2(0, root.size.y * 0.89)
	_words.size = Vector2(root.size.x, root.size.y * 0.08)
	_girl = Estela.new()
	_girl.gown = true
	root.add_child(_girl)
	light.reach(_cam, Vector3.ZERO, 3.0)
	_cam.position = Vector3(0, 2, 8)
	for part: String in (["talk1", "talk2", "walk", "twirl"] if args.size() < 2 or args[1] == "all" else [args[1]]):
		_part = part
		_count = 0
		_girl.position = Vector3.ZERO
		_girl.rotation = Vector3.ZERO
		_cam.fov = 17.0
		await call("_" + part)
	quit()


func _talk1() -> void: await _talk(TALK1, 0.0)
func _talk2() -> void: await _talk(TALK2, 0.5)


func _talk(script: Array, start: float) -> void:
	_girl.rotation.y = PI - 0.42
	var clock := start
	await _settle(20, Vector3(0, 0.74, 0.30), Vector3(-0.5, 0.95, 5.2))
	for beat: Array in script:
		_girl.face.mood = beat[1]
		_words.text = beat[2]
		if beat[2]:
			_girl.face.say(beat[2], beat[0] * 0.92)
		for i in int(beat[0] * FPS):
			clock += 1.0 / FPS
			var at := Vector3(-0.06, 0.70, 0.42)
			_cam.position = at + Vector3(0.35 + sin(clock * 0.3) * 0.2, 0.20, 2.75)
			_cam.look_at(at)
			_girl.look_at_point(_cam.position)
			await _take()
	_words.text = ""
	_girl.face.mood = &"rest"


func _walk() -> void:
	_girl.face.mood = &"happy"
	_girl.rotation.y = PI * 0.5
	_girl.position.x = 1.1
	await _settle(20, Vector3(0, 0.5, 0), Vector3(0, 1.9, 7.6))
	for i in int(4.6 * FPS):
		var t := i / float(FPS)
		_girl.position.x = 1.1 - 2.2 * smoothstep(0.15, 3.9, t)
		_cam.position = Vector3(_girl.position.x * 0.6, 1.9, 7.6)
		_cam.look_at(Vector3(_girl.position.x * 0.6, 0.52, 0))
		_girl.look_at_point(_cam.position)
		await _take()


func _twirl() -> void:
	_girl.face.mood = &"delighted"
	_girl.rotation.y = PI * 0.72
	await _settle(20, Vector3(0, 0.5, 0), Vector3(0, 2.5, 7.4))
	for i in int(5.4 * FPS):
		var t := i / float(FPS)
		_girl.rotation.y = PI * 0.72 + TAU * 2.0 * smoothstep(0.5, 3.3, t)
		_cam.position = Vector3(0, 2.5, 7.4)
		_cam.look_at(Vector3(0, 0.5, 0))
		await _take()


func _settle(frames: int, at: Vector3, from: Vector3) -> void:
	_cam.position = from
	_cam.look_at(at)
	RenderingServer.render_loop_enabled = false # Needs --fixed-fps.
	for i in frames:
		await process_frame


func _take() -> void:
	_count += 1
	if _count % _skip:
		await process_frame
		return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [_folder, _part, _count / _skip], 0.95)
	RenderingServer.render_loop_enabled = false
