class_name DustingChore
extends Chore
## Two jobs with one shelf of tools. Furniture wants one light pass of the
## feather duster. Glass is sprayed white first, then wiped until it squeaks.
## Cobwebs wind up around the duster, and somebody lives in one.

const GLASS := ["window", "mirror", "jukebox"]
const BRUSH := 0.30
const WEBS := [[Vector3(-3.55, 2.05, 0), 1.0, 0.0], [Vector3(3.55, 2.05, 0), 1.0, 1.0], [Vector3(-1.15, 1.95, 0), 0.7, 0.0], [Vector3(1.2, 2.0, 0), 0.75, 1.0]]

var dusty := {} # Dust by the id of the thing it is on.
var _webs: Array[Node3D] = []
var _spider: Node3D
var _tools := {}
var _tool: Node3D
var _last := Vector2.INF
var _here := Vector2.ZERO # The hand, as the dust sees it.
var _way := Vector2.ZERO
var _rub := 1
var _swing := 0.0
var _sound := 0.0
var _checked := 0.0
var _puffs: CPUParticles3D
var _foam: CPUParticles3D


func _init() -> void:
	lean = 1.7


func title() -> String:
	return "Dust and wipe"


func _ready() -> void:
	_puffs = hall.make_puffs(Color("a59c93"), 0.07)
	_foam = hall.make_puffs(Color("f4fbff"), 0.05)
	add_child(_puffs)
	add_child(_foam)
	for thing in hall.things:
		if thing.id < Hall.FURNITURE.size():
			var glass: bool = thing.kind in GLASS
			var dust := Dust.new(hall.node_of(thing.id), hall.eye(), FixUp.EYE, Color("9a8c80"), glass)
			if glass:
				dust.dress(&"film", Color("f4fbff"))
			dusty[thing.id] = dust
			dust.finished.connect(_dusted.bind(thing.id))
	for spec: Array in WEBS:
		var web := _spin_web(spec[2] > 0.0)
		add_child(web)
		web.position = spec[0] + Vector3(0, 0, Hall.WALL + 0.06)
		web.scale = Vector3.ONE * spec[1]
		web.set_meta(&"left", 1.0)
		web.set_meta(&"size", spec[1])
		_webs.append(web)
	jobs = dusty.size() + _webs.size()
	for kind: String in ["duster", "cloth", "spray"]:
		_tools[kind] = Node3D.new()
		add_child(_tools[kind])
		var tool := CleaningThings.build("spray") if kind == "spray" else HallThings.make(StringName(kind))
		tool.scale = Vector3.ONE * (0.85 if kind == "spray" else 0.68)
		_tools[kind].add_child(tool)
		_tools[kind].visible = false


## Threads from a corner, with sagging rounds between them.
func _spin_web(flip: bool) -> Node3D:
	var web := Node3D.new()
	var thread := Felt.material(Color("e9e4ee"), false)
	var spokes: Array[Vector3] = []
	for i in 5:
		var a := -PI / 2 * i / 4.0
		spokes.append(Vector3(cos(a) * (-1.0 if flip else 1.0), sin(a), 0) * (0.62 + 0.07 * (i % 2)))
	for spoke in spokes:
		_strand(web, thread, Vector3.ZERO, spoke)
	for ring in 4:
		for i in 4:
			var share := 0.28 + ring * 0.2
			var a: Vector3 = spokes[i] * share
			var b: Vector3 = spokes[i + 1] * share
			var sag := (a + b) / 2.0 * 0.86
			_strand(web, thread, a, sag)
			_strand(web, thread, sag, b)
	Felt.merge(web)
	return web


func _strand(web: Node3D, mat: Material, a: Vector3, b: Vector3) -> void:
	var line := Felt.box(Vector3(a.distance_to(b), 0.013, 0.013))
	var node := Felt.add(web, line, mat, (a + b) / 2.0)
	node.rotation.z = (b - a).angle_to(Vector3.RIGHT) * (1.0 if b.y > a.y else -1.0)


func take(up: bool) -> void:
	super(up)
	if not up and _tool:
		_tool.visible = false


func hover(at: Vector2) -> void:
	_hold(at, 0.14)


## The right one finds its own way into the hand: feathers for furniture, the
## bottle for dirty glass and the cloth for wet glass.
func _hold(at: Vector2, off := 0.0) -> void:
	var spot := hall.seen(at)
	_here = spot
	var under: Variant = null
	for id: int in dusty:
		if dusty[id].covers(spot) and (under == null or dusty[id].depth < dusty[under].depth):
			under = id
	var kind := "duster"
	var sight := hall.stage().ray(at)
	var far: float = (Hall.WALL + 0.3 - sight[0].z) / sight[1].z
	var place: Vector3 = sight[0] + sight[1] * minf(far, -sight[0].y / sight[1].y)
	if under != null:
		var out := -hall.eye().basis.z
		var near: float = dusty[under].depth - 0.55
		place = sight[0] + sight[1] * ((hall.eye().origin + out * near - sight[0]).dot(out) / sight[1].dot(out))
		if hall.find_thing(under).kind in GLASS:
			kind = "cloth" if dusty[under].done or dusty[under].filmed(spot) else "spray"
	if _tools[kind] != _tool:
		if _tool:
			_tool.visible = false
		_tool = _tools[kind]
		hall.pop(_tool, 0.15)
	_tool.visible = true
	_tool.position = place + Vector3(0, off, 0)


func stroke(from: Vector2, to: Vector2) -> void:
	var way := to - _last if _last != Vector2.INF else Vector2.ZERO
	_last = to
	if way.length() > 1.5: # Turning back is what makes it a second wipe.
		if way.normalized().dot(_way) < 0.2:
			_rub += 1
			_way = way.normalized()
		else:
			_way = _way.lerp(way.normalized(), 0.3).normalized()
	_hold(to)
	_swing = clampf(_swing + way.x * 0.004, -0.6, 0.6)
	var a := hall.seen(from)
	var b := hall.seen(to)
	var wide := BRUSH * (1.25 if Cloth.compact else 1.0)
	var rubbed := 0
	for dust: Dust in dusty.values():
		rubbed += dust.sweep(a, b, wide, _rub)
	if _checked <= 0.0:
		_checked = 0.06
		for dust: Dust in dusty.values():
			dust.settle()
	for i in _webs.size():
		_wind(i, a, b)
	if rubbed > 0:
		var spraying: bool = _tool == _tools.spray
		var cloud := _foam if spraying or _tool == _tools.cloth else _puffs
		cloud.position = _tool.position
		cloud.emitting = true
		if _sound <= 0.0:
			_sound = 0.16
			if spraying:
				Sounds.play(&"spritz", randf_range(0.92, 1.1))
			elif _tool == _tools.cloth:
				Sounds.play(&"polish", 1.0 if way.x >= 0.0 else 1.25)
			else:
				Sounds.play(&"sweep", 1.45 if way.x >= 0.0 else 1.3)
			Controls.buzz(0.1, 0.05)


## Candy floss, only worse.
func _wind(i: int, a: Vector2, b: Vector2) -> void:
	var web := _webs[i]
	if not web.visible:
		return
	var size: float = web.get_meta(&"size")
	var middle := web.position + Vector3((0.25 if i % 2 == 0 else -0.25) * size, -0.22 * size, 0)
	var spot := hall.seen(hall.stage().to_screen(middle))
	if Geometry2D.get_closest_point_to_segment(spot, a, b).distance_to(spot) > 0.5 * size:
		return
	var left: float = web.get_meta(&"left") - a.distance_to(b) / 1.9
	web.set_meta(&"left", left)
	web.scale = Vector3.ONE * size * maxf(left, 0.05)
	web.rotation.z += a.distance_to(b) * 2.2
	_swing += 0.05
	if i == 1 and left < 0.6 and not _spider:
		_somebody_lives_here(web.position)
	if left <= 0.0:
		web.visible = false
		Sounds.play(&"pop", 1.4)
		_finish_one(middle + Vector3(0, -0.5, 0.4))


## Lowers itself on a thread, waves, and goes to find somewhere quieter.
func _somebody_lives_here(from: Vector3) -> void:
	_spider = Node3D.new()
	add_child(_spider)
	var coat := Felt.material(Color("7b5ea8"), false)
	Felt.add(_spider, Felt.ball(0.1), coat, Vector3.ZERO, Vector3(1, 0.9, 0.9))
	Felt.add(_spider, Felt.box(Vector3(0.008, 1.2, 0.008)), Felt.material(PlaySet.CREAM, false), Vector3(0, 0.65, 0))
	for side: int in [-1, 1]:
		for i in 4:
			var leg := Felt.add(_spider, Felt.pill(0.012, 0.16), coat, Vector3(side * 0.13, -0.02 + (i - 1.5) * 0.04, 0), Vector3.ONE, Vector3(0, 0, side * (50 + i * 24)))
			leg.set_meta(&"loose", true)
		var eye := GooglyEye.create(0.042)
		_spider.add_child(eye)
		eye.position = Vector3(side * 0.045, 0.03, 0.09)
		eye.rotation.y = PI
	Felt.add(_spider, Felt.tube(0.05, 0.035, 0.05), Felt.material(PlaySet.CORAL, false), Vector3(0, 0.1, 0)) # Dressed for the party.
	_spider.position = from + Vector3(-0.35, 0.1, 0.35)
	var down := _spider.create_tween()
	down.tween_property(_spider, "position:y", 1.2, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for i in 6:
		down.tween_property(_spider, "rotation:z", 0.25 if i % 2 else -0.25, 0.14)
	down.tween_property(_spider, "rotation:z", 0.0, 0.1)
	down.tween_interval(0.6)
	down.tween_property(_spider, "position:y", 3.2, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	down.tween_callback(func() -> void: _spider.visible = false)
	Sounds.play(&"boing", 1.7)
	_once("spider", "Oh, that's only Araceli. She's on the guest list.", 5.0)


func _dusted(id: int) -> void:
	var thing: Dictionary = hall.find_thing(id)
	var node := hall.node_of(id)
	dusty[id].shine(self)
	hall.pop(node, 0.22)
	if thing.kind == "trunk":
		var lid := node.find_child("lid", true, false) as Node3D
		if lid:
			lid.create_tween().tween_property(lid, "rotation:x", -1.3, 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if thing.kind == "window":
		_let_the_light_in(node, true)
	_finish_one(node.global_position + Vector3(0, 0.6, 0))


## A slope of sunlight from the glass to the floor.
func _let_the_light_in(window: Node3D, slowly: bool) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := [Vector3(-0.55, 1.15, 0.16), Vector3(0.55, 1.15, 0.16), Vector3(0.55, 0.2, 0.16), Vector3(-0.55, 0.2, 0.16)]
	var out := Vector3(0.55, 0, 2.3)
	var floor_at := func(p: Vector3) -> Vector3: return Vector3(p.x * 1.25, -window.global_position.y + 0.05, 0.0) + out + Vector3(0, 0, (p.y - 0.6) * 0.9)
	for i in 4:
		var a: Vector3 = top[i]
		var b: Vector3 = top[(i + 1) % 4]
		for one: Array in [[a, 0.30], [b, 0.30], [floor_at.call(b), 0.0], [a, 0.30], [floor_at.call(b), 0.0], [floor_at.call(a), 0.0]]:
			tool.set_color(Color(1, 1, 1, one[1]))
			tool.add_vertex(one[0])
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.vertex_color_use_as_albedo = true
	light.albedo_color = Color(1.0, 0.86, 0.55, 0.0 if slowly else 0.55)
	var beam := MeshInstance3D.new()
	beam.mesh = tool.commit()
	beam.material_override = light
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.name = "beam"
	window.add_child(beam)
	if slowly:
		beam.create_tween().tween_property(light, "albedo_color:a", 0.55, 1.4).set_trans(Tween.TRANS_SINE)
		_once("light", "Ay. There's a sun out there. I had forgotten which side it was on.", 6.0)


func lift() -> void:
	_last = Vector2.INF
	_rub += 1
	_way = Vector2.ZERO
	for dust: Dust in dusty.values():
		dust.settle()


func _process(delta: float) -> void:
	_sound -= delta
	_checked -= delta
	_swing = lerpf(_swing, 0.0, 1.0 - exp(-7.0 * delta))
	if _tool:
		_tool.rotation.z = -_swing
		var head := _tool.find_child("head", true, false) as Node3D
		if head:
			head.rotation.z = _swing * 1.3
	if _sound < -0.1:
		_puffs.emitting = false
		_foam.emitting = false


func glow(amount: float) -> void:
	for dust: Dust in dusty.values():
		if not dust.done:
			dust.glow(amount)
	for web in _webs:
		web.position.z = Hall.WALL + 0.06 + amount * 0.25


func advice() -> String:
	return "Feathers for the furniture. Spray the glass, then wipe it. And look up. Nobody ever looks up."


## Always the nearest that is left, a little past it, so every stroke turns back.
func next_stroke() -> Array:
	var here := _here
	var target := Vector2.INF
	for dust: Dust in dusty.values():
		if dust.done or (target != Vector2.INF and not dust.bounds.grow(here.distance_to(target)).has_point(here)):
			continue
		var near := dust.nearest(here)
		if near != Vector2.INF and (target == Vector2.INF or here.distance_to(near) < here.distance_to(target)):
			target = near
	if target != Vector2.INF:
		return [_in_room(here), _in_room(target + (target - here).normalized() * 0.2)]
	for i in _webs.size():
		if _webs[i].visible:
			var size: float = _webs[i].get_meta(&"size")
			var middle := _webs[i].position + Vector3((0.25 if i % 2 == 0 else -0.25) * size, -0.22 * size, 0)
			var way := Vector3(0.3 if _rub % 2 else -0.3, 0, 0)
			return [middle - way, middle + way]
	return []


func _in_room(at: Vector2) -> Vector3:
	return hall.eye() * Vector3(at.x, at.y, -FixUp.EYE)


func is_dusty(id: int) -> bool:
	return dusty.has(id) and not dusty[id].done


func to_save() -> Dictionary:
	var swept := {}
	for id: int in dusty:
		if not dusty[id].done and dusty[id].touched:
			swept[str(id)] = dusty[id].to_text()
	return {"finished": finished, "clean": dusty.keys().filter(func(id: int) -> bool: return dusty[id].done), "swept": swept,
		"webs": _webs.map(func(w: Node3D) -> bool: return w.visible)}


func from_save(saved: Dictionary) -> void:
	var clean: Array = saved.get("clean", []).map(func(i: Variant) -> int: return int(i))
	finished = 0
	for id: int in dusty:
		if id in clean:
			dusty[id].clear()
			finished += 1
			if hall.find_thing(id).kind == "window":
				_let_the_light_in(hall.node_of(id), false)
		elif saved.get("swept", {}).has(str(id)):
			dusty[id].from_text(str(saved.swept[str(id)]))
			dusty[id].touched = true
	for id: int in clean: # Furniture that has since been given away stays done.
		if not dusty.has(id):
			jobs += 1
			finished += 1
	var webs: Array = saved.get("webs", [])
	for i in _webs.size():
		_webs[i].visible = not i < webs.size() or bool(webs[i])
		finished += int(not _webs[i].visible)


func complete() -> void:
	from_save({"clean": dusty.keys(), "webs": [false, false, false, false]})
