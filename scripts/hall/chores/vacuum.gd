class_name VacuumChore
extends Chore
## Long pulls that leave light and dark stripes in the pile. The vacuum rolls
## along behind on its hose, and it will eat a sock if there is one.

const SIZE := Vector2(3.0, 2.1)
const CELL := 0.05
const HEAD := Vector2(0.29, 0.13)
const HOSE := 1.05

var _rug: Node3D
var _cover: MeshInstance3D
var _look := ShaderMaterial.new()
var _wide := int(SIZE.x / CELL)
var _tall := int(SIZE.y / CELL)
var _state := PackedByteArray()
var _picture: ImageTexture
var _stale := false
var _left := 0
var _head := Node3D.new()
var _body := Node3D.new()
var _links: Array[MeshInstance3D] = []
var _sock: Node3D
var _eaten := false # The sock, some of the way.
var _tugs := 0
var _tug_way := Vector3.ZERO
var _speed := 0.0
var _heading := 0.0
var _busy := 0.0


func _init() -> void:
	jobs = 2
	lean = 1.75


func title() -> String:
	return "Vacuum the rug"


func _ready() -> void:
	_rug = hall.carpet()
	_state.resize(_wide * _tall * 2)
	for i in _wide * _tall:
		_state[i * 2] = 255
		_state[i * 2 + 1] = 128
	_left = _wide * _tall
	_picture = ImageTexture.create_from_image(_image())
	_look.shader = preload("res://shaders/carpet.gdshader")
	_look.set_shader_parameter(&"mask", _picture)
	_look.set_shader_parameter(&"fibers", Felt.fibers())
	_look.set_shader_parameter(&"span", SIZE)
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	if _rug:
		_cover = Felt.add(_rug, sheet, _look, Vector3(0, 0.056, 0))
		_cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else: # Given away since, so there is nothing to vacuum.
		finished = jobs
	for part: Array in [[_head, "vacuum_head"], [_body, "vacuum"]]:
		add_child(part[0])
		part[0].add_child(CleaningThings.build(part[1]))
		part[0].visible = false
	_body.position = Vector3(1.9, 0, 2.3)
	for i in 11:
		var link := Felt.add(self, Felt.ball(0.05), Felt.material(PlaySet.TEAL if i % 2 else Color("78d3ba"), false))
		link.visible = false
		_links.append(link)
	_sock = CleaningThings.build("sock")
	add_child(_sock)
	_sock.position = _on_rug(Vector3(0.55, 0.05, -0.25))
	_sock.scale = Vector3.ONE * 1.2
	_sock.visible = finished == 0


func _image() -> Image:
	return Image.create_from_data(_wide, _tall, false, Image.FORMAT_RG8, _state)


func _on_rug(point: Vector3) -> Vector3:
	return _rug.global_transform * point if _rug else point


func take(up: bool) -> void:
	super(up)
	_head.visible = up
	_body.visible = up
	for link in _links:
		link.visible = up
	if not up:
		Sounds.motor(false)


func hover(at: Vector2) -> void:
	_place_head(_inside(_floor(at), 0.25))
	_busy = 0.0


func _place_head(to: Vector3) -> void:
	var step := to - _head.position
	step.y = 0.0
	if step.length() > 0.02: # The nose points where it is pushed or pulled, never sideways on.
		var angle := atan2(step.x, step.z)
		if absf(angle_difference(_heading, angle)) > PI / 2:
			angle += PI
		_heading = lerp_angle(_heading, angle, 0.25)
		_head.rotation.y = _heading
	_head.position = Vector3(to.x, 0.05, to.z)


func stroke(from: Vector2, to: Vector2) -> void:
	var a := _inside(_floor(from), 0.25)
	var b := _inside(_floor(to), 0.25)
	_busy = 0.25
	_speed = lerpf(_speed, a.distance_to(b) * 14.0, 0.4)
	if _eaten:
		_tug(b - a)
		return
	_place_head(b)
	if done() or not _rug:
		return
	if _sock.visible and _sock.global_position.distance_to(_head.position) < 0.3 and not _told.has("sock"):
		_swallow()
		return
	var into := _rug.global_transform.affine_inverse()
	_brush(into * a, into * b)
	if _stale:
		_stale = false
		_picture.update(_image())
	var share := 1.0 - _left / float(_wide * _tall)
	if share > 0.5 and finished == 0:
		_finish_one(_rug.global_position + Vector3(-0.6, 0.1, 0.4))
	if share > 0.965 and finished == 1:
		_last_of_it()


func _brush(a: Vector3, b: Vector3) -> void:
	var way := Vector2(b.x - a.x, b.z - a.z)
	if way.length() < 0.004:
		return
	var ahead := way.normalized()
	# Away from us is light, toward us is dark. Sideways goes by left and right.
	var lean := -ahead.y if absf(ahead.y) > 0.35 else ahead.x
	var shade := 232 if lean > 0.0 else 26
	var start := Vector2(a.x, a.z) + SIZE / 2.0
	var end := Vector2(b.x, b.z) + SIZE / 2.0
	var r := HEAD.x
	var low := ((start.min(end) - Vector2(r, r)) / CELL).floor()
	var high := ((start.max(end) + Vector2(r, r)) / CELL).ceil()
	for y in range(maxi(int(low.y), 0), mini(int(high.y), _tall)):
		for x in range(maxi(int(low.x), 0), mini(int(high.x), _wide)):
			var point := Vector2(x + 0.5, y + 0.5) * CELL
			var along := (point - start).dot(ahead)
			var across := absf((point - start).dot(ahead.orthogonal()))
			if across > HEAD.x or along < -HEAD.y or along > way.length() + HEAD.y:
				continue
			var i := (y * _wide + x) * 2
			if _state[i] > 0:
				_state[i] = 0
				_left -= 1
			_state[i + 1] = shade
			_stale = true


func _last_of_it() -> void:
	for i in _wide * _tall:
		_state[i * 2] = 0
	_left = 0
	_picture.update(_image())
	hall.pop(_rug, 0.06)
	_once("stripes", "Stripes! Look at those stripes. Nobody is allowed to walk on it.", 6.0)
	_finish_one(_rug.global_position + Vector3(0.6, 0.1, 0.4))


func _swallow() -> void:
	_eaten = true
	_tugs = 0
	_told["sock"] = true
	Sounds.play(&"bonk", 1.4)
	Controls.buzz(0.9, 0.3)
	Sounds.motor(true, 1.7)
	hall.say("Abuela", "It's eating a sock! Pull! Back and forth! Pull!", &"plain", 6.0)


## Back and forth, until it lets go.
func _tug(step: Vector3) -> void:
	step.y = 0.0
	_head.position += step.limit_length(0.05) * 0.4
	if step.length() < 0.012:
		return
	if step.normalized().dot(_tug_way) < 0.2:
		_tug_way = step.normalized()
		_tugs += 1
		Sounds.play(&"boing", 0.8 + _tugs * 0.14)
		Controls.buzz(0.5, 0.08)
		hall.pop(_body, 0.18)
	if _tugs >= 5:
		_spit()


## The sock ends up as a hat.
func _spit() -> void:
	_eaten = false
	Sounds.play(&"pop", 0.7)
	Sounds.play(&"whoosh", 1.3)
	Sounds.motor(true, 1.0)
	hall.pop(_body, 0.4)
	_sock.reparent(_body)
	_sock.rotation = Vector3(0, 0.6, 0)
	hall.hop(_sock, Vector3(0, 0.46, -0.02), 0.6, 0.9)
	hall.say("Abuela", "There it is. No. Leave it. It suits him.", &"done", 5.0)


func lift() -> void:
	_busy = 0.0


func _process(delta: float) -> void:
	if not held:
		return
	_busy -= delta
	_speed = lerpf(_speed, 0.0, 1.0 - exp(-5.0 * delta))
	Sounds.motor(_busy > 0.0 or _eaten, (1.6 + 0.12 * sin(Time.get_ticks_msec() * 0.03)) if _eaten else 0.85 + clampf(_speed, 0.0, 3.0) * 0.12)
	if _eaten:
		_sock.position = _head.position + Vector3(0, 0.03, 0) + _head.basis.z * -0.2
		_sock.rotation = Vector3(sin(Time.get_ticks_msec() * 0.045) * 0.5, _head.rotation.y, sin(Time.get_ticks_msec() * 0.06) * 0.4)
	# Rolls after its own nose, like a dog on a lead.
	var nose := _head.position + _head.basis * Vector3(0, 0.42, 0.32)
	var gap := nose - _body.position
	gap.y = 0.0
	if gap.length() > HOSE:
		_body.position += gap.normalized() * (gap.length() - HOSE) * (1.0 - exp(-9.0 * delta))
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-gap.x, -gap.z), 1.0 - exp(-7.0 * delta))
	if _busy > 0.0 or _eaten:
		_body.position.y = absf(sin(Time.get_ticks_msec() * 0.03)) * (0.05 if _eaten else 0.012)
	var back := _body.position + _body.basis * Vector3(0, 0.26, -0.33)
	for i in _links.size():
		var t := (i + 0.5) / _links.size()
		_links[i].position = back.lerp(nose, t) + Vector3(0, sin(t * PI) * (0.34 + 0.08 * sin(Time.get_ticks_msec() * 0.008)), 0)


func glow(amount: float) -> void:
	_look.set_shader_parameter(&"glow", amount)


func advice() -> String:
	return "Long pulls, mija. Up and down. If it isn't striped, it isn't vacuumed."


func next_stroke() -> Array:
	if not _rug:
		return []
	if _eaten:
		var way := Vector3(0.6 if _tugs % 2 else -0.6, 0, 0)
		return [_head.position - way / 2, _head.position + way / 2]
	for x in _wide:
		for y in _tall:
			if _state[(y * _wide + x) * 2] > 0:
				var across := minf((x + 4.5) * CELL, SIZE.x - 0.2) - SIZE.x / 2.0
				return [_on_rug(Vector3(across, 0, SIZE.y / 2)), _on_rug(Vector3(across, 0, -SIZE.y / 2))]
	return []


func to_save() -> Dictionary:
	return {"finished": finished, "pile": Marshalls.raw_to_base64(_state.compress(FileAccess.COMPRESSION_DEFLATE))}


func from_save(saved: Dictionary) -> void:
	finished = clampi(int(saved.get("finished", 0)), 0, jobs)
	var state := Marshalls.base64_to_raw(str(saved.get("pile", ""))).decompress(_state.size(), FileAccess.COMPRESSION_DEFLATE)
	if state.size() == _state.size():
		_state = state
	_left = 0
	for i in _wide * _tall:
		if done():
			_state[i * 2] = 0
		_left += int(_state[i * 2] > 0)
	_picture.update(_image())
	_sock.visible = finished == 0


func complete() -> void:
	from_save({"finished": jobs})
	_sock.visible = false
