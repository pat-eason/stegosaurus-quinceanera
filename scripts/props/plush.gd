class_name Plush
extends RefCounted
## The props sewn in Blender by art/props/make.py. One mesh and one picture of
## its folds serve every colorway: only the dyes change.

const FOLDER := "res://models/props/"
const SHADER := preload("res://shaders/plush.gdshader")
const FUZZ := preload("res://shaders/plush_fuzz.gdshader")
const MOST_DYES := 24

static var old_ones := false ## For comparing with the props built from parts.
static var _dyes := {}
static var _cloth := {}
static var _fuzz_layers := 0


static func _book() -> Dictionary:
	if _dyes.is_empty():
		_dyes = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "dyes.json"))
	return _dyes


static func has(id: String) -> bool:
	return not old_ones and _book().has(id)


## A prop as one mesh per piece that moves. The pieces keep their names.
static func make(id: String, look := 0) -> Node3D:
	var made: Node3D = (load(FOLDER + id + ".glb") as PackedScene).instantiate()
	made.name = id
	var mat := cloth(id, look)
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			part.set_surface_override_material(i, mat)
	return made


static func cloth(id: String, look: int) -> ShaderMaterial:
	var key := "%s %d" % [id, look]
	if _cloth.has(key):
		return _cloth[key]
	var colors: Array = Decor.PALETTES[look % 4]
	var named := {"a": colors[0], "b": colors[1], "dark": colors[2], "pale": colors[3]}
	var dyes := PackedVector4Array()
	for dye: Array in _book()[id]:
		var color := _natural(Color(str(named.get(dye[0], dye[0])))).srgb_to_linear()
		dyes.append(Vector4(color.r, color.g, color.b, float(dye[1])))
	dyes.resize(MOST_DYES)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"folds", load(FOLDER + id + ".png"))
	mat.set_shader_parameter(&"blobs", Felt.fibers())
	mat.set_shader_parameter(&"wool", preload("res://assets/curly_wool.png"))
	mat.set_shader_parameter(&"dyes", dyes)
	_cloth[key] = mat
	_grow_fuzz(mat)
	return mat


## Plant dyes, like the ones on Estela: a little browner than paper or plastic.
static func _natural(c: Color) -> Color:
	var gray := c.get_luminance()
	return Color(gray, gray, gray).lerp(c, 0.84) * Color(1.0, 0.975, 0.92)


static func set_fuzz(layers: int) -> void:
	_fuzz_layers = mini(layers, 2)
	for key: String in _cloth:
		_grow_fuzz(_cloth[key])


static func _grow_fuzz(mat: ShaderMaterial) -> void:
	mat.next_pass = null
	var under := mat
	for i in _fuzz_layers:
		var shell := ShaderMaterial.new()
		shell.shader = FUZZ
		for what: StringName in [&"wool", &"dyes"]:
			shell.set_shader_parameter(what, mat.get_shader_parameter(what))
		shell.set_shader_parameter(&"layer", float(i + 1) / _fuzz_layers)
		under.next_pass = shell
		under = shell


static func clear() -> void:
	_cloth.clear()
