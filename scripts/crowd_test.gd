extends Node3D
## How big a party can the game show? Run with:
## godot --path . res://scenes/crowd_test.tscn
## Keys: 1 to 5 change the guest list, Space starts the twirl, S turns the
## crowd's shadows on and off, T turns tilt-shift on and off.
## Add "-- --measure" to time every size of party and quit.

const SIZES := [40, 80, 150, 300, 500]
const MAIN: Array[StringName] = [&"abuela", &"tio", &"tia", &"papa", &"madrina", &"primo", &"cousins"]

var camera := Camera3D.new()
var crowd: Crowd
var estela: Estela
var hall: CrowdHall
var cake: Guest
var guests: Array[Guest] = []

var _tilt: ColorRect
var _busy := false
var _note := Label.new()
var _size := 0
var _set := Node3D.new()
var _home := Transform3D.IDENTITY
var _reach := 0.0


func _ready() -> void:
	_light()
	add_child(_set)
	var many := 300
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--guests="):
			many = int(argument.trim_prefix("--guests="))
	if "--measure" in OS.get_cmdline_user_args():
		_measure()
		return
	invite(many)
	if "--show" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.6).timeout
		await twirl()
		await get_tree().create_timer(0.5).timeout
		get_tree().quit()


func invite(many: int, mains := 7) -> void:
	_size = many
	for child in _set.get_children():
		child.free()
	guests.clear()
	# Grow the hall until everyone fits.
	var rings := 1.0
	hall = CrowdHall.open(rings)
	while hall.places(100000).size() < many:
		rings += 0.5
		hall.free()
		hall = CrowdHall.open(rings)
	_set.add_child(hall)
	crowd = Crowd.new()
	_set.add_child(crowd)
	if many > 0:
		crowd.fill(hall.places(many))
	estela = Estela.new()
	_set.add_child(estela)
	estela.position = hall.carpet()[0]
	var mark := hall.center(hall.rules.mark)
	# The main guests stand on the dance floor, clear of her tail.
	var spots: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 3), Vector2i(6, 1), Vector2i(5, 4), Vector2i(7, 3), Vector2i(2, 5), Vector2i(1, 5)]
	for i in mains:
		var guest := Guest.create(MAIN[i % MAIN.size()])
		_set.add_child(guest)
		guest.position = hall.center(spots[i]) if i < spots.size() else hall.center(Vector2i(i % 8, i / 8 % 6)) + Vector3(0.2, 0, 0.2) * (i / 48)
		_face(guest, mark)
		guest.feel(Puppet.Mood.MET)
		guests.append(guest)
	cake = Guest.create(&"cake")
	_set.add_child(cake)
	cake.position = hall.center(Vector2i(4, 1))
	cake.rotation.y = PI
	cake.visible = mains <= spots.size()
	crowd.watch(estela.position + Vector3(0, 0.8, 0))
	_frame()
	_note.text = "%d guests" % (many + mains + (2 if mains >= 7 else 0))


func _process(_delta: float) -> void:
	if not estela:
		return
	var trouble := cake.position + Vector3(0, 0.3, 0) if _busy and absf(cake.rotation.z) > 0.1 else estela.position + Vector3(0, 0.8, 0)
	if crowd:
		crowd.watch(trouble)
	for guest in guests:
		guest.look_at_point(trouble)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or _busy:
		return
	var key: int = (event as InputEventKey).keycode
	if key >= KEY_1 and key < KEY_1 + SIZES.size():
		invite(SIZES[key - KEY_1])
	elif key == KEY_SPACE:
		twirl()
	elif key == KEY_S:
		crowd.casts_shadows = not crowd.casts_shadows
	elif key == KEY_T:
		_tilt.visible = not _tilt.visible


## She walks in, twirls, and the cake leaves the party.
func twirl() -> void:
	_busy = true
	var mark := hall.center(hall.rules.mark)
	estela.sorry = false
	estela.rotation = Vector3.ZERO
	estela.position = hall.carpet()[0]
	cake.position = hall.center(Vector2i(4, 1))
	cake.rotation = Vector3(0, PI, 0)
	crowd.calm()
	var walk := create_tween()
	walk.tween_property(estela, "position", mark, 2.4)
	await walk.finished
	await get_tree().create_timer(0.3).timeout
	var spin := create_tween()
	var struck := [false]
	estela.striking = true
	spin.tween_method(func(angle: float) -> void:
		estela.rotation.y = angle
		estela.tail_swing = -0.22 * sin(angle / (TAU + PI) * PI)
		if angle > TAU + PI / 2 and not struck[0]:
			struck[0] = true
			_launch_cake(), 0.0, TAU + PI, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lean_in(0.40, Vector3(1.4, 0.4, -0.35), 1.9)
	await spin.finished
	estela.striking = false
	estela.tail_swing = 0.0
	estela.sorry = true
	await get_tree().create_timer(4.2).timeout
	_lean_in(1.0, Vector3.ZERO, 1.6)
	await get_tree().create_timer(2.6).timeout
	_busy = false


## From the whole party to a few faces, or back out again.
func _lean_in(share: float, toward: Vector3, seconds: float) -> void:
	var home := _home
	var there := home
	if share < 1.0:
		there.origin = hall.center(hall.rules.mark) + toward + home.basis.z * (_reach * share)
	create_tween().tween_property(camera, "position", there.origin, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _launch_cake() -> void:
	var from := cake.position
	var to := hall.center(Vector2i(6, 1)) + Vector3(-0.35, 0.55, 0.1) # Tía Paca's lap.
	var fly := create_tween()
	fly.tween_method(func(t: float) -> void:
		cake.position = from.lerp(to, t) + Vector3.UP * sin(PI * t) * 1.5
		cake.rotation = Vector3(0.4 * t, PI, 2.6 * t), 0.0, 1.0, 0.7)
	await fly.finished # Every pupil follows the cake. The gasp waits for the splat.
	for guest in guests:
		guest.feel(Puppet.Mood.UNMET, to)
	guests[2].boing(-6.0)
	crowd.startle(to)


func _face(who: Node3D, point: Vector3) -> void:
	var way := point - who.position
	who.rotation.y = atan2(-way.x, -way.z)


# --- Timing -----------------------------------------------------------------

## Prints one line for each party. Times are the average frame, in milliseconds.
func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var screen := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	print("crowd,main,shadows,tilt,frame_ms,worst_ms,draw_cpu_ms,gpu_ms,draws,triangles,size=", get_viewport().get_visible_rect().size, " window=", DisplayServer.window_get_size())
	for party: Array in [[0, 0, true], [0, 7, true], [0, 15, true], [0, 30, true], [0, 48, true], [0, 96, true],
			[50, 7, true], [100, 7, true], [200, 7, true], [300, 7, true], [300, 7, false], [500, 7, true], [500, 7, false], [1000, 7, false]]:
		invite(party[0], party[1])
		crowd.casts_shadows = party[2]
		for i in 60:
			await get_tree().process_frame
		var start := Time.get_ticks_usec()
		var last := start
		var worst := 0
		var cpu := 0.0
		var gpu := 0.0
		var frames := 0
		while Time.get_ticks_usec() - start < 4_000_000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(screen)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(screen)
			frames += 1
		print("%d,%d,%s,%s,%.2f,%.2f,%.2f,%.2f,%d,%d" % [party[0], party[1], party[2], _tilt.visible, (last - start) / 1000.0 / frames, worst / 1000.0,
			cpu / frames, gpu / frames, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


# --- Set dressing -----------------------------------------------------------

func _frame() -> void:
	var room := hall.bounds()
	var view := get_viewport().get_visible_rect().size
	camera.fov = 17.0
	var half := tan(deg_to_rad(camera.fov / 2.0))
	var distance := maxf((room.size.x - 0.5) / (2.0 * half * view.x / view.y), (room.size.y * 0.66 + 2.4) / (2.0 * half))
	var turn := Basis.from_euler(Vector3(deg_to_rad(-36), 0, 0))
	camera.transform = Transform3D(turn, Vector3(0, 0.5, room.get_center().y + 0.1) + turn.z * distance)
	_home = camera.transform
	_reach = distance
	camera.far = distance + 40.0


func _light() -> void:
	add_child(camera)
	camera.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -38, 0)
	sun.light_color = Color("ffe9cc")
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75.0
	add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("caa27c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d9d3e6")
	environment.ambient_light_energy = 0.30
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/tilt_shift.gdshader")
	glass.set_shader_parameter(&"focus", 0.48)
	glass.set_shader_parameter(&"sharp_half_height", 0.24)
	glass.set_shader_parameter(&"falloff", 0.3)
	_tilt = ColorRect.new()
	_tilt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tilt.material = glass
	layer.add_child(_tilt)
	_note.position = Vector2(20, 14)
	_note.add_theme_font_size_override(&"font_size", 26)
	_note.add_theme_color_override(&"font_outline_color", Color("492741"))
	_note.add_theme_constant_override(&"outline_size", 10)
	layer.add_child(_note)
