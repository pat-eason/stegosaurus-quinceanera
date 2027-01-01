class_name Felt
extends RefCounted
## Makes felt materials and plain felt shapes. Fuzz is drawn as a few extra
## see-through shells per material, which is the expensive part on a phone.

const SHADER := preload("res://shaders/felt.gdshader")
const FUZZ_LEVELS: Array[int] = [0, 1, 3]

static var _fibers: ImageTexture
static var _relief: ImageTexture
static var _materials: Array[ShaderMaterial] = []
static var _fuzz_layers := 0
static var _plain := {}
static var _shadow: StandardMaterial3D


## Red is wool strands for color, green is stray hairs for the fuzz shells, and
## blue is big soft blobs for spots.
static func fibers() -> ImageTexture:
	if _fibers:
		return _fibers
	const SIZE := 256
	var random := RandomNumberGenerator.new()
	random.seed = 15
	var wool := PackedFloat32Array()
	wool.resize(SIZE * SIZE)
	wool.fill(0.5)
	for strand in 5200:
		var at := Vector2(random.randf(), random.randf()) * SIZE
		var angle := random.randf() * TAU
		var bend := random.randf_range(-0.12, 0.12)
		var shade := random.randf_range(0.2, 0.85)
		for step in random.randi_range(10, 30):
			var i := posmod(int(at.y), SIZE) * SIZE + posmod(int(at.x), SIZE)
			wool[i] = lerpf(wool[i], shade, 0.55)
			at += Vector2.from_angle(angle)
			angle += bend
	var hairs := _noise(0.11, 2, SIZE)
	# Estela's spots come from this exact picture, so keep its seed and size.
	var blobs := _noise(0.012, 1, 256, 17)
	blobs.resize(SIZE, SIZE, Image.INTERPOLATE_CUBIC)
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			image.set_pixel(x, y, Color(wool[y * SIZE + x], hairs.get_pixel(x, y).r, blobs.get_pixel(x, y).r))
	image.generate_mipmaps()
	_fibers = ImageTexture.create_from_image(image)
	_relief = _slopes(wool, SIZE)
	return _fibers


## The same strands as bumps: red and green are which way the wool leans, so
## a low lamp catches every fiber.
static func _slopes(wool: PackedFloat32Array, size: int) -> ImageTexture:
	var bytes := PackedByteArray()
	bytes.resize(size * size * 2)
	for y in size:
		for x in size:
			var across := wool[y * size + (x + 1) % size] - wool[y * size + posmod(x - 1, size)]
			var down := wool[((y + 1) % size) * size + x] - wool[posmod(y - 1, size) * size + x]
			bytes[(y * size + x) * 2] = clampi(roundi((across * 0.5 + 0.5) * 255.0), 0, 255)
			bytes[(y * size + x) * 2 + 1] = clampi(roundi((down * 0.5 + 0.5) * 255.0), 0, 255)
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RG8, bytes)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _noise(frequency: float, octaves: int, size: int, noise_seed := 16) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	return noise.get_seamless_image(size, size)


static func material(color: Color, fuzzy := true, body_pattern := false, fuzz_length := 0.012) -> ShaderMaterial:
	var key := "%s %s %s %s" % [color.to_html(), fuzzy, body_pattern, fuzz_length]
	if not body_pattern and _plain.has(key):
		return _plain[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	if not body_pattern:
		_plain[key] = mat
		mat.set_meta(&"paint", [color, "felt %s %s" % [fuzzy, fuzz_length], fuzzy, fuzz_length])
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"fibers", fibers())
	mat.set_shader_parameter(&"relief", _relief)
	mat.set_shader_parameter(&"body_pattern", body_pattern)
	mat.set_shader_parameter(&"fuzz_length", fuzz_length)
	if fuzzy:
		_materials.append(mat)
		_apply_fuzz(mat)
	return mat


## Forget materials from a room that has been closed.
static func clear() -> void:
	_materials.clear()
	_plain.clear()
	Plush.clear()


static func set_fuzz(layers: int) -> void:
	_fuzz_layers = layers
	for mat in _materials:
		_apply_fuzz(mat)
	Plush.set_fuzz(layers)


static func _apply_fuzz(mat: ShaderMaterial) -> void:
	mat.next_pass = null
	var previous := mat
	for i in _fuzz_layers:
		var shell: ShaderMaterial = mat.duplicate()
		shell.next_pass = null
		shell.set_shader_parameter(&"layer", float(i + 1) / _fuzz_layers)
		previous.next_pass = shell
		previous = shell


static func add(parent: Node, mesh: Mesh, mat: Material, at := Vector3.ZERO,
		scaled := Vector3.ONE, turned := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = turned
	node.scale = scaled
	parent.add_child(node)
	return node


## Rounder small parts, for puppets that get close-ups.
static var close_up := false


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	# Small parts are only a few pixels wide in the room.
	mesh.radial_segments = 8 if radius < 0.04 else (14 if radius < 0.1 else 24)
	if close_up:
		mesh.radial_segments = 14 if radius < 0.02 else (20 if radius < 0.04 else 28)
	mesh.rings = mesh.radial_segments / 2
	return mesh


static func tube(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 10 if maxf(bottom, top) < 0.06 else 24
	mesh.rings = 1
	return mesh


static func hoop(inner: float, outer: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20 if outer < 0.12 else 36
	mesh.ring_segments = 6 if outer < 0.12 else 10
	return mesh


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func pill(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8 if radius < 0.04 else 14
	mesh.rings = 2 if radius < 0.04 else 5
	if close_up and radius > 0.015:
		mesh.radial_segments = 16
		mesh.rings = 6
	return mesh


enum Pattern { PLAIN, GINGHAM, DOTS, FLORAL, QUILT, THREAD, YARN, STRIPES }

const THREAD_COLOR := Color("fff3d6")


## Felt or cotton with a woven or sewn pattern on it.
static func patterned(pattern: Pattern, color: Color, accent: Color, scale := 8.0,
		fuzzy := false, accent_2 := Color("f3b63f")) -> ShaderMaterial:
	var key := "%s %s %s %s %s %s" % [pattern, color.to_html(), accent.to_html(), scale, fuzzy, accent_2.to_html()]
	if not _plain.has(key):
		var mat: ShaderMaterial = material(color, false).duplicate()
		mat.remove_meta(&"paint")
		set_pattern(mat, pattern, accent, scale, accent_2)
		if fuzzy:
			_materials.append(mat)
			_apply_fuzz(mat)
		_plain[key] = mat
	return _plain[key]


## The same, but wrapped around the mesh. Scale is how many repeats go around.
static func wrapped(pattern: Pattern, color: Color, accent: Color, repeats: float) -> ShaderMaterial:
	var key := "wrapped %s %s %s %s" % [pattern, color.to_html(), accent.to_html(), repeats]
	if not _plain.has(key):
		var mat: ShaderMaterial = patterned(pattern, color, accent, repeats).duplicate()
		mat.set_shader_parameter(&"pattern_on_uv", true)
		_plain[key] = mat
	return _plain[key]


static func set_pattern(mat: ShaderMaterial, pattern: Pattern, accent: Color, scale := 8.0,
		accent_2 := Color("f3b63f")) -> void:
	var pass_material := mat
	while pass_material:
		pass_material.set_shader_parameter(&"pattern", pattern)
		pass_material.set_shader_parameter(&"accent", accent)
		pass_material.set_shader_parameter(&"accent_2", accent_2)
		pass_material.set_shader_parameter(&"pattern_scale", scale)
		pass_material = pass_material.next_pass as ShaderMaterial


## Felt for a puppet's body tube: a contrasting tummy, and one sewn-on band of
## patterned scrap between two distances along the tube.
static func scrap_body(color: Color, belly: Color, band: Vector2, pattern: Pattern,
		band_color: Color, accent: Color, fuzz_length := 0.012) -> ShaderMaterial:
	var mat := material(color, false, true, fuzz_length)
	mat.set_shader_parameter(&"soft_wool", true)
	mat.set_shader_parameter(&"belly_color", belly)
	mat.set_shader_parameter(&"band", band)
	mat.set_shader_parameter(&"band_color", band_color)
	set_pattern(mat, pattern, accent, 16.0)
	_materials.append(mat)
	_apply_fuzz(mat)
	return mat


## A flat, pointed felt leaf in the YZ plane, slightly puffed in the middle.
static func leaf(half_width: float, tall: float, puff: float) -> ArrayMesh:
	var outline: Array[Vector3] = []
	const POINTS := 20
	for i in POINTS:
		var t := float(i) / POINTS
		var up := 0.5 - 0.5 * cos(TAU * t)
		var wide := pow(sin(PI * clampf(up * 0.88 + 0.12, 0.0, 1.0)), 0.8) * half_width
		outline.append(Vector3(0, up * tall, wide * signf(sin(TAU * t))))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1, 1]:
		var middle := Vector3(puff * side, tall * 0.42, 0)
		for i in POINTS:
			var a := outline[i]
			var b := outline[(i + 1) % POINTS]
			for point: Vector3 in ([middle, a, b] if side > 0 else [middle, b, a]):
				tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


## Spins a profile of (radius, height) points, top first, around the Y axis.
## Waves make it a ruffle: they grow from nothing at the top to full at the hem.
static func lathe(profile: Array[Vector2], waves := 0, depth := 0.0, segments := 0) -> ArrayMesh:
	var around := segments if segments > 0 else maxi(24, waves * 6)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	for r in profile.size():
		if r > 0:
			along += profile[r].distance_to(profile[r - 1])
		var grow := float(r) / (profile.size() - 1)
		for a in around + 1:
			# Keep distinct UVs, but share the exact position so generate_normals
			# averages the faces on both sides of the wrap.
			var angle := TAU * (a % around) / around
			var radius := profile[r].x + cos(angle * waves) * depth * grow
			tool.set_uv(Vector2(float(a) / around, along))
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(sin(angle) * radius, profile[r].y, cos(angle) * radius))
	for r in profile.size() - 1:
		for a in around:
			var i := r * (around + 1) + a
			for corner: int in [i, i + 1, i + around + 1, i + 1, i + around + 2, i + around + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


## A sewn-on coat button. It faces +Y before turning.
static func button(parent: Node, at: Vector3, turned: Vector3, radius: float, color: Color) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation_degrees = turned
	node.scale = Vector3.ONE * radius
	parent.add_child(node)
	var mat := shiny(color)
	add(node, lathe([Vector2(0, 0.16), Vector2(0.62, 0.16), Vector2(0.74, 0.3), Vector2(0.9, 0.32),
		Vector2(1.0, 0.18), Vector2(1.0, -0.1)], 0, 0.0, 20), mat)
	var thread := shiny(color.darkened(0.7), 1.0)
	for side: int in [-1, 1]:
		add(node, box(Vector3(0.62, 0.1, 0.14)), thread, Vector3(0, 0.2, 0), Vector3.ONE, Vector3(0, 45 * side, 0))
	return node


## Many short thread stitches drawn at once.
static func stitches(parent: Node, places: Array[Transform3D], size: Vector3, color := THREAD_COLOR) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var thread := pill(0.5, 2.0)
	thread.radial_segments = 5
	thread.rings = 1
	many.mesh = thread
	many.instance_count = places.size()
	for i in places.size():
		# The pill stands along Y; lay it along the stitch's X.
		var lie := Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(size.y, size.x / 2.0, size.z))
		many.set_instance_transform(i, places[i] * Transform3D(lie, Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = shiny(color, 1.0)
	node.set_meta(&"loose", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


## A ring of stitches lying around the Y axis. Upright ones are blanket stitch.
static func stitch_ring(parent: Node, at: Vector3, radius: float, count: int, size: Vector3,
		upright := false, color := THREAD_COLOR) -> void:
	var places: Array[Transform3D] = []
	for i in count:
		var angle := TAU * i / count
		var basis := Basis(Vector3.UP, angle)
		if upright:
			basis = basis * Basis(Vector3.BACK, PI / 2)
		places.append(Transform3D(basis, at + Vector3(sin(angle), 0, cos(angle)) * radius))
	stitches(parent, places, size, color)


## A soft dark patch on the floor, so things sit on it instead of floating.
static func contact_shadow(parent: Node, radius: float, at := Vector3.ZERO) -> void:
	if not _shadow:
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(0.25, 0.1, 0.12, 0.55), Color(0.25, 0.1, 0.12, 0.35), Color(0.25, 0.1, 0.12, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var picture := GradientTexture2D.new()
		picture.gradient = fade
		picture.width = 64
		picture.height = 64
		picture.fill = GradientTexture2D.FILL_RADIAL
		picture.fill_from = Vector2(0.5, 0.5)
		picture.fill_to = Vector2(1.0, 0.5)
		_shadow = StandardMaterial3D.new()
		_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow.albedo_texture = picture
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	add(parent, plane, _shadow, at + Vector3(0, 0.014, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Plastic, wood or metal, for things that are not made of felt.
static func shiny(color: Color, roughness := 0.4) -> StandardMaterial3D:
	var key := "shiny %s %s" % [color.to_html(), roughness]
	if not _plain.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = roughness
		mat.set_meta(&"paint", [color, "shiny %s" % roughness, roughness])
		_plain[key] = mat
	return _plain[key]


## Joins every still part under a node into one mesh per kind of material. Eyes,
## and named nodes such as the crown, are left alone so they can move or be swapped.
static func merge(root: Node3D) -> void:
	var parts := []
	gather(root, Transform3D.IDENTITY, parts)
	join(root, parts)


## Collects the meshes under a node as [node, place, bone, bone's place]. A bone
## of -1 means the part does not follow one.
static func gather(node: Node3D, place: Transform3D, parts: Array, bone := -1, joint := Vector3.ZERO,
		with_stitches := false) -> void:
	for child in node.get_children():
		if not child is Node3D or child is GooglyEye or child is BoneAttachment3D or not child.visible:
			continue
		if child.name == &"Crown":
			merge(child)
			continue
		var here: Transform3D = place * child.transform
		gather(child, here, parts, bone, joint, with_stitches)
		if child is MeshInstance3D and child.mesh and not child.has_meta(&"loose"):
			parts.append([child, here, bone, joint])
		elif with_stitches and child is MultiMeshInstance3D:
			parts.append([child, here, bone, joint])


## Builds the joined meshes and removes the parts. Plain colors are painted onto
## the mesh, so a whole puppet needs only a few materials.
static func join(root: Node3D, parts: Array, skin: Skin = null) -> void:
	var groups := {}
	# The relatives use softer scraps. Estela keeps her original felt.
	var soft := skin != null and root.get_parent() is Relative
	for part: Array in parts:
		var mat: Material = part[0].material_override
		var paint: Array = mat.get_meta(&"paint", []) if not _glows(mat) else []
		# Stitches cast no shadow: joined with things that do, they'd shade themselves.
		var casts: bool = part[0].cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var key := "%s %s" % [paint[1] if paint else str(mat.get_instance_id()), casts]
		if not groups.has(key):
			groups[key] = {"mat": _joined(mat, paint, skin != null, soft), "parts": []}
		groups[key].parts.append([part, paint[0] if paint else Color.WHITE])
	for key: String in groups:
		_join_group(root, groups[key].mat, groups[key].parts, skin)
	for part: Array in parts:
		var node: GeometryInstance3D = part[0]
		if node.get_child_count() == 0:
			node.free()
		elif node is MeshInstance3D:
			node.mesh = null


static func _glows(mat: Material) -> bool:
	return mat is StandardMaterial3D and mat.emission_enabled


## The version of a material used on joined meshes.
static func _joined(mat: Material, paint: Array, skinned: bool, soft := false) -> Material:
	var key := "joined %s %s %s" % [paint[1] if paint else str(mat.get_instance_id()), skinned, soft]
	if _plain.has(key):
		return _plain[key]
	var made := mat
	if mat is StandardMaterial3D and paint:
		made = mat.duplicate()
		made.albedo_color = Color.WHITE
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
	elif mat is ShaderMaterial and mat.shader == SHADER and (paint or skinned):
		made = mat.duplicate()
		made.set_shader_parameter(&"painted", not paint.is_empty())
		made.set_shader_parameter(&"rest_in_custom", skinned)
		made.set_shader_parameter(&"soft_wool", soft)
		if mat in _materials:
			_materials.append(made)
			_apply_fuzz(made)
	_plain[key] = made
	return made


static func _join_group(root: Node3D, mat: Material, parts: Array, skin: Skin) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var rest_points := PackedVector3Array()
	var rest_normals := PackedVector3Array()
	var shadows := false
	for entry: Array in parts:
		var part: Array = entry[0]
		var node: GeometryInstance3D = part[0]
		shadows = shadows or node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh: Mesh = node.multimesh.mesh if node is MultiMeshInstance3D else node.mesh
		var places: Array[Transform3D] = [part[1]]
		if node is MultiMeshInstance3D:
			places.clear()
			for i in node.multimesh.instance_count:
				places.append(part[1] * node.multimesh.get_instance_transform(i))
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			for place in places:
				var start := vertices.size()
				var points: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				var upright := Transform3D(place.basis.inverse().transposed(), Vector3.ZERO)
				var facing: PackedVector3Array = upright * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
				for i in facing.size():
					facing[i] = facing[i].normalized()
				vertices.append_array(Transform3D(Basis.IDENTITY, part[3]) * points)
				normals.append_array(facing)
				if arrays[Mesh.ARRAY_TEX_UV] != null:
					uvs.append_array(arrays[Mesh.ARRAY_TEX_UV])
				uvs.resize(vertices.size())
				colors.resize(vertices.size())
				for i in range(start, vertices.size()):
					colors[i] = entry[1]
				if arrays[Mesh.ARRAY_INDEX] != null:
					for index: int in arrays[Mesh.ARRAY_INDEX]:
						indices.append(start + index)
				else:
					for index in points.size():
						indices.append(start + index)
				if skin:
					rest_points.append_array(points)
					rest_normals.append_array(facing)
					if arrays[Mesh.ARRAY_BONES] != null:
						bones.append_array(arrays[Mesh.ARRAY_BONES])
						weights.append_array(arrays[Mesh.ARRAY_WEIGHTS])
					else:
						for i in points.size():
							bones.append_array([part[2], 0, 0, 0])
							weights.append_array([1.0, 0.0, 0.0, 0.0])
	var joined := []
	joined.resize(Mesh.ARRAY_MAX)
	joined[Mesh.ARRAY_VERTEX] = vertices
	joined[Mesh.ARRAY_NORMAL] = normals
	joined[Mesh.ARRAY_COLOR] = colors
	joined[Mesh.ARRAY_TEX_UV] = uvs
	joined[Mesh.ARRAY_INDEX] = indices
	var format := 0
	if skin:
		joined[Mesh.ARRAY_BONES] = bones
		joined[Mesh.ARRAY_WEIGHTS] = weights
		joined[Mesh.ARRAY_CUSTOM0] = rest_points.to_byte_array().to_float32_array()
		joined[Mesh.ARRAY_CUSTOM1] = rest_normals.to_byte_array().to_float32_array()
		format = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, joined, [], {}, format)
	var whole := add(root, mesh, mat)
	if skin:
		whole.skin = skin
		whole.skeleton = NodePath("..")
	if not shadows:
		whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
