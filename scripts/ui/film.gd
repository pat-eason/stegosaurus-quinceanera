class_name Film
extends Node
## A second way to look at the stage: close, low and moving, like a film shot
## on the set. A scene asks for shots of whatever is happening, wherever the
## player put it. With "Less motion" on, no film ever starts.

## The room can't be seen from behind its back wall, or from under the table.
const LOWEST := 0.22

var rolling := false
var light: StageLight
var hurrying := false # The player asked to skip ahead.
## The back wall, which the camera stays in front of.
var wall := -INF

var _camera: Camera3D
var _picture: ColorRect
var _look := ShaderMaterial.new()
var _usual_look: Material
var _backdrop := MeshInstance3D.new()
var _depth := CameraAttributesPractical.new()

var _eye: Callable
var _aim: Callable
var _focus: Callable
var _lens := Vector2(30, 30)
var _seconds := 1.0
var _time := 0.0
var _roll := 0.0
var _loose := 0.0
var _eye_now := Vector3.ZERO
var _aim_now := Vector3.ZERO
var _focus_now := 5.0
var _cut := true

var _clock := 0.0
var _bars := 0.0
var _shake := 0.0
var _jolt := 0.0
var _wet := 0.0
var _slide := 0.0
var _smear := 0.0
var _aim_before := Vector2.ZERO
var _speed := 1.0
var _usual_speed := 1.0
var _usual_poses := Pace.ON_TWOS


func _init(camera: Camera3D, picture: ColorRect) -> void:
	_camera = camera
	_picture = picture
	_look.shader = preload("res://shaders/film.gdshader")
	var ball := SphereMesh.new()
	ball.radius = 42.0
	ball.height = 84.0
	ball.radial_segments = 24
	ball.rings = 12
	_backdrop.mesh = ball
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/backdrop.gdshader")
	_backdrop.material_override = paint
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_backdrop.visible = false
	add_child(_backdrop)
	_depth.dof_blur_far_enabled = true
	_depth.dof_blur_near_enabled = true
	_depth.dof_blur_amount = 0.13
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE) # Lights in the distance become round.


## Starts filming. Nothing changes on screen until the first shot.
func roll(back_wall: float) -> void:
	if rolling or Party.settings.calm:
		return
	rolling = true
	hurrying = false
	wall = back_wall
	_bars = 0.0
	_shake = 0.0
	_jolt = 0.0
	_wet = 0.0
	_smear = 0.0
	_speed = 1.0
	_usual_speed = Engine.time_scale
	_usual_poses = Pace.poses_per_second
	_usual_look = _picture.material
	_picture.material = _look
	_picture.visible = true
	_backdrop.visible = true
	_camera.attributes = _depth if Party.settings.tilt else null
	_eye = Callable()
	if light:
		light.evening(true)


## Puts everything back the way the game had it.
func finish() -> void:
	if not rolling:
		return
	rolling = false
	hurrying = false
	if is_instance_valid(light):
		light.evening(false)
	Engine.time_scale = _usual_speed
	Sounds.bend(1.0)
	Pace.poses_per_second = _usual_poses
	_picture.material = _usual_look
	_picture.visible = Party.settings.tilt
	_backdrop.visible = false
	_camera.attributes = null
	_camera.set_perspective(StageView.LENS, 0.05, 90.0)


## Cuts to a new shot. The camera stands at `eye` and looks at `aim`. Both are
## called every frame with how far the shot has got, from 0 to 1, so they can
## follow anything. The lens can change along the way.
func shot(eye: Callable, aim: Callable, lens := Vector2(30, 30), seconds := 1.0, options := {}) -> void:
	_eye = eye
	_aim = aim
	_lens = lens
	_seconds = maxf(seconds, 0.01)
	_focus = options.get("focus", aim)
	_roll = options.get("roll", 0.0)
	_loose = options.get("loose", 0.0) # Above 0, the camera lags behind.
	_smear = options.get("smear", 0.0)
	_time = 0.0
	_cut = true
	if not options.get("wet", false):
		_wet = 0.0 # A different camera, with a dry lens.
	if rolling:
		_process(0.0) # In place before the next picture is drawn.


## Slow motion below 1. Puppets take more poses, so it stays as fluid as film.
func speed(scale: float) -> void:
	if not rolling:
		return
	_speed = scale
	_apply_speed()


func hurry() -> void:
	hurrying = true
	_apply_speed()


func _apply_speed() -> void:
	Engine.time_scale = _usual_speed * (9.0 if hurrying else _speed)
	Sounds.bend(1.0 if hurrying else lerpf(1.0, _speed, 0.55))
	Pace.poses_per_second = _usual_poses if hurrying or _usual_poses == Pace.SMOOTH else roundi(_usual_poses / minf(_speed, 1.0))


## Somebody's flash went off.
func flash() -> void:
	_jolt = 0.7


func hit(amount := 1.0) -> void:
	_shake = amount
	_jolt = amount


func splash_lens() -> void:
	_wet = 1.0
	_slide = 0.0


func _exit_tree() -> void:
	finish()


func _process(delta: float) -> void:
	if not rolling or not _eye.is_valid():
		return
	var real := delta / maxf(Engine.time_scale, 0.001) * _usual_speed # Shakes and grain ignore slow motion.
	_clock += real
	_time += delta
	var t := smoothstep(0.0, 1.0, minf(_time / _seconds, 1.0))
	var eye: Vector3 = _eye.call(t)
	var aim: Vector3 = _aim.call(t)
	var focus: Vector3 = _focus.call(t)
	var ease := 1.0 if _cut or _loose <= 0.0 else 1.0 - exp(-delta / _loose)
	_eye_now = _eye_now.lerp(eye, ease)
	_aim_now = _aim_now.lerp(aim, ease)
	_eye_now.y = maxf(_eye_now.y, LOWEST)
	_eye_now.z = maxf(_eye_now.z, wall + 0.35)
	# Never perfectly still, as if somebody is holding it.
	var sway := Vector3(sin(_clock * 0.9) + 0.5 * sin(_clock * 2.3), sin(_clock * 1.1 + 2.0) + 0.4 * sin(_clock * 2.9), 0) * 0.008
	_shake = maxf(_shake - real * 2.6, 0.0)
	var rattle := Vector3(sin(_clock * 71.0), sin(_clock * 83.0 + 1.0), 0) * _shake * _shake * 0.075
	var far := maxf(_eye_now.distance_to(_aim_now), 0.1)
	_camera.position = _eye_now
	_camera.look_at(_aim_now, Vector3.UP)
	_camera.rotate_object_local(Vector3.BACK, deg_to_rad(_roll) + _shake * _shake * 0.03 * sin(_clock * 57.0))
	_camera.position += _camera.basis * ((sway + rattle) * far * 0.35)
	# Shots are framed for a wide screen. A squarer one sees taller, not narrower.
	var screen := _camera.get_viewport().get_visible_rect().size
	var squarer := clampf((16.0 / 9.0) * screen.y / maxf(screen.x, 1.0), 1.0, 1.6)
	var lens := rad_to_deg(2.0 * atan(tan(deg_to_rad(lerpf(_lens.x, _lens.y, t)) / 2.0) * squarer))
	_camera.set_perspective(lens, 0.05, 90.0)
	var want := maxf((focus - _camera.position).dot(-_camera.basis.z), 0.2)
	_focus_now = want if _cut else lerpf(_focus_now, want, 1.0 - exp(-real * 9.0))
	_depth.dof_blur_far_distance = _focus_now * 1.16 + 0.35
	_depth.dof_blur_far_transition = _focus_now * 0.9
	_depth.dof_blur_near_distance = maxf(_focus_now * 0.84 - 0.35, 0.06)
	_depth.dof_blur_near_transition = _focus_now * 0.4
	_cut = false
	_paint(real)


func _paint(real: float) -> void:
	_bars = minf(_bars + real * 1.8, 1.0)
	_jolt = maxf(_jolt - real * 5.0, 0.0)
	_slide += real
	if _slide > 1.6:
		_wet = maxf(_wet - real * 0.9, 0.0)
	_look.set_shader_parameter(&"bars", smoothstep(0.0, 1.0, _bars))
	_look.set_shader_parameter(&"jolt", _jolt)
	_look.set_shader_parameter(&"wet", _wet)
	_look.set_shader_parameter(&"slide", _slide)
	_look.set_shader_parameter(&"clock", _clock)
	# Streaks run along the way the camera is swinging.
	var heading := Vector2(_camera.basis.x.dot(_smear_way), -_camera.basis.y.dot(_smear_way))
	_look.set_shader_parameter(&"smear", heading * _smear)


var _smear_way := Vector3.ZERO


func smear_along(way: Vector3) -> void:
	_smear_way = way.normalized()


## Finds somewhere to stand, `far` from the subject, as near as possible to the
## wanted direction, with a clear view of every point that matters. Whatever is
## in `others` can block the view: [ground position, radius, height]. A strict
## shot would rather be crowded than turn away from the wanted direction.
func stand(subject: Vector3, far: float, height: float, wanted: Vector3, see: Array, others: Array, strict := 1.2) -> Vector3:
	var start := atan2(wanted.x, wanted.z)
	var best := Vector3.INF
	var least := INF
	for pick in 72:
		var step := pick % 36
		var turn := ceilf(step / 2.0) * deg_to_rad(10.0) * (1.0 if step % 2 else -1.0)
		var way := Vector3(sin(start + turn), 0, cos(start + turn))
		var eye := subject + way * far
		eye.y = height + (0.75 if pick >= 36 else 0.0) # Or look over whoever is in the way.
		var cost := absf(turn) * strict + (1.6 if pick >= 36 else 0.0)
		if eye.z < wall + 0.4:
			cost += 6.0 + (wall - eye.z)
		if way.z < 0.0: # The light and the pretty side are both in front.
			cost += -way.z * 1.2
		for other: Array in others:
			var spot: Vector3 = other[0]
			var gap := Vector2(eye.x - spot.x, eye.z - spot.z).length()
			if eye.y < spot.y + other[2] + 0.2:
				cost += 5.0 * smoothstep(other[1] + 0.8, other[1] + 0.3, gap)
			for point: Vector3 in see:
				# Where the line of sight passes nearest, and how high it is there.
				var line := Vector2(point.x - eye.x, point.z - eye.z)
				var along := clampf(Vector2(spot.x - eye.x, spot.z - eye.z).dot(line) / maxf(line.length_squared(), 0.001), 0.0, 1.0)
				var by := eye.lerp(point, along)
				var miss := Vector2(by.x - spot.x, by.z - spot.z).length()
				if miss < other[1] and by.y < spot.y + other[2]:
					cost += 2.5 * (1.0 - 0.5 * miss / other[1])
		if cost < least:
			least = cost
			best = eye
	return best
