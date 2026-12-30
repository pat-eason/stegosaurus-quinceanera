class_name Felt
extends RefCounted
## Makes felt materials and plain felt shapes. Fuzz is drawn as a few extra
## see-through shells per material, which is the expensive part on a phone.

const SHADER := preload("res://shaders/felt.gdshader")
const FUZZ_LEVELS: Array[int] = [0, 3, 6]

static var _fibers: ImageTexture
static var _materials: Array[ShaderMaterial] = []
static var _fuzz_layers := 3


static func fibers() -> ImageTexture:
	if _fibers:
		return _fibers
	var channels: Array[Image] = []
	for i in 3:
		var noise := FastNoiseLite.new()
		noise.seed = 15 + i
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = [0.035, 0.11, 0.012][i]
		noise.fractal_octaves = [4, 2, 1][i]
		if i == 0: # Bend the noise into strands.
			noise.domain_warp_enabled = true
			noise.domain_warp_amplitude = 45.0
			noise.domain_warp_frequency = 0.03
		channels.append(noise.get_seamless_image(256, 256))
	var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			image.set_pixel(x, y, Color(channels[0].get_pixel(x, y).r,
				channels[1].get_pixel(x, y).r, channels[2].get_pixel(x, y).r))
	image.generate_mipmaps()
	_fibers = ImageTexture.create_from_image(image)
	return _fibers


static func material(color: Color, fuzzy := true, body_pattern := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"fibers", fibers())
	mat.set_shader_parameter(&"body_pattern", body_pattern)
	if fuzzy:
		_materials.append(mat)
		_apply_fuzz(mat)
	return mat


## Forget materials from a room that has been closed.
static func clear() -> void:
	_materials.clear()


static func set_fuzz(layers: int) -> void:
	_fuzz_layers = layers
	for mat in _materials:
		_apply_fuzz(mat)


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


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return mesh


static func tube(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 24
	mesh.rings = 1
	return mesh


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func pill(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 6
	return mesh
