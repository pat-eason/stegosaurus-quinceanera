class_name Crowd
extends Node3D
## Hundreds of background guests for the price of a few main ones. Give it
## places to stand, tell it what to watch, and call startle() when it all goes
## wrong: the shock spreads outward and every pupil swings toward the trouble.

const COLORS := [ # Felt, trim and cloth.
	[Color("7fae5d"), Color("e8743b"), Color("f3c14b")], [Color("5aa7a0"), Color("f0b23c"), Color("e2557c")],
	[Color("d9708b"), Color("50b5a6"), Color("fff0dc")], [Color("9a7cc4"), Color("f3b63f"), Color("5aa86a")],
	[Color("e39a4a"), Color("8a5fb0"), Color("4fa7a3")], [Color("d8604a"), Color("f5d9a0"), Color("3f7fc0")],
	[Color("6f9fd0"), Color("f08a5b"), Color("fbe08a")], [Color("c9a57a"), Color("c84462"), Color("7fc4b8")],
	[Color("eec25a"), Color("d9486e"), Color("7a68b8")], [Color("4d8f78"), Color("f29ab2"), Color("f6e2b8")],
]

static var _cast: Array = [] # Of [meshes, band], one for each shape.
static var _poses: ImageTexture

## Real shadows cost a second drawing of everyone. A soft patch is always there.
var casts_shadows := true:
	set(on):
		casts_shadows = on
		for group in _groups:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var _groups: Array[MultiMeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _now := 0.0


## Forget the recordings when a scene closes for good.
static func clear() -> void:
	_cast.clear()
	_poses = null


## Puts a guest on every place. They face -Z of the place.
func fill(places: Array[Transform3D], chance := 7) -> void:
	_prepare()
	for child in get_children():
		child.free()
	_groups.clear()
	_materials.clear()
	var random := RandomNumberGenerator.new()
	random.seed = chance
	var rows := []
	for kind in _cast.size() * CrowdPuppet.OUTFITS:
		rows.append([])
	var last := -1
	for place in places:
		var shape := random.randi() % _cast.size()
		if shape == last: # Neighbors look different.
			shape = (shape + 1) % _cast.size()
		last = shape
		rows[shape * CrowdPuppet.OUTFITS + random.randi() % CrowdPuppet.OUTFITS].append(place)
	for kind in rows.size():
		var shape := kind / CrowdPuppet.OUTFITS
		var outfit := kind % CrowdPuppet.OUTFITS
		if outfit == 0:
			_materials.append(_material(shape))
		if rows[kind].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = _cast[shape][0][outfit]
		many.instance_count = rows[kind].size()
		for i in rows[kind].size():
			var size := random.randf_range(0.88, 1.12) * (0.66 if random.randf() < 0.16 else 1.0) # Some are children.
			many.set_instance_transform(i, rows[kind][i] * Transform3D(Basis(Vector3.UP, random.randf_range(-0.35, 0.35)) * Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
			many.set_instance_custom_data(i, _person(random, outfit + 1))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = _materials[-1]
		add_child(node)
		_groups.append(node)
	_ground(places)
	casts_shadows = casts_shadows
	_tell(&"now", _now)


func _material(shape: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/crowd.gdshader")
	mat.set_shader_parameter(&"fibers", Felt.fibers())
	mat.set_shader_parameter(&"poses", _poses)
	for column: Array in [[&"skins", 0], [&"accents", 1], [&"cloths", 2]]:
		mat.set_shader_parameter(column[0], COLORS.map(func(set_of: Array) -> Color: return set_of[column[1]]))
	mat.set_shader_parameter(&"first_row", shape * CrowdPuppet.Act.size() * CrowdPuppet.POSES)
	mat.set_shader_parameter(&"band", _cast[shape][1])
	return mat


## Everyone keeps an eye on this spot, in world space.
func watch(point: Vector3) -> void:
	_tell(&"interest", point)


## Something went wrong here. The news travels outward from the spot.
func startle(point: Vector3) -> void:
	_tell(&"cause", point)
	_tell(&"cause_at", floorf(_now))


func calm() -> void:
	_tell(&"cause_at", -1.0)


func _process(delta: float) -> void:
	if not Pace.ticks(delta) or _materials.is_empty():
		return
	if Pace.poses_per_second == Pace.SMOOTH:
		_now += Pace.delta * Pace.ON_TWOS
	else:
		_now = floorf(_now) + 1.0
	_tell(&"now", _now)


func _tell(what: StringName, value: Variant) -> void:
	for mat in _materials:
		mat.set_shader_parameter(what, value)


## A temper and an outfit: when in the loop, what shock does to them, what they
## wear, and what they do the rest of the time.
func _person(random: RandomNumberGenerator, outfit: int) -> Color:
	var usual := [CrowdPuppet.Act.CHAT, CrowdPuppet.Act.CHAT, CrowdPuppet.Act.CHAT, CrowdPuppet.Act.DANCE, CrowdPuppet.Act.DANCE,
		CrowdPuppet.Act.CHEER, CrowdPuppet.Act.DOZE]
	var shock := [CrowdPuppet.Act.GASP, CrowdPuppet.Act.GASP, CrowdPuppet.Act.GASP, CrowdPuppet.Act.LAUGH, CrowdPuppet.Act.FAINT]
	return Color(random.randi() % CrowdPuppet.POSES, shock[random.randi() % shock.size()],
		random.randi() % COLORS.size() + 10 * outfit, usual[random.randi() % usual.size()])


## One soft patch under each guest, all in one call.
func _ground(places: Array[Transform3D]) -> void:
	var holder := Node3D.new()
	Felt.contact_shadow(holder, 0.27)
	var one: MeshInstance3D = holder.get_child(0)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one.mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i].translated(Vector3.UP * 0.014))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = one.material_override
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	holder.free()


## Builds each shape once, records its acts and throws the puppet away.
func _prepare() -> void:
	if not _cast.is_empty():
		return
	var film: Image
	var tall := CrowdPuppet.Act.size() * CrowdPuppet.POSES
	for shape in CrowdPuppet.SHAPES.size():
		var puppet := CrowdPuppet.create(shape)
		add_child(puppet)
		if not film:
			film = Image.create_empty(96, tall * CrowdPuppet.SHAPES.size(), false, Image.FORMAT_RGBAH)
		film.blit_rect(puppet.recording, Rect2i(Vector2i.ZERO, puppet.recording.get_size()), Vector2i(0, shape * tall))
		_cast.append([puppet.meshes, puppet.band])
		puppet.free()
	_poses = ImageTexture.create_from_image(film)
