extends SceneTree
## Takes the profile picture each birthday girl chose for herself, using her real
## puppet from the game. Run with:
## godot --path . --script res://tools/profile_photos.gd -- <folder> [names...] [--draft]
##
## Every picture is many exposures added together. Between them the camera slides
## around a small lens and loose things move, so blur is real blur. To add a girl,
## write a function that builds her bedroom around her and fills in a Shot.

const SIZE := 1600
const EXPOSURES := 96
const PINK := Color("f4568f")
const GOLD := Color("ffbd36")
const CREAM := Color("fff3d6")

const DEVELOP := "shader_type canvas_item;
render_mode unshaded;
uniform sampler2D stickers : filter_linear;
uniform float exposure = 1.0;
void fragment() {
	vec3 color = texture(TEXTURE, UV).rgb * exposure;
	// A phone's idea of a flattering evening: rosy shadows, creamy highlights.
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = max(mix(vec3(grey), color, 1.08), 0.0);
	color *= mix(vec3(1.05, 0.96, 1.02), vec3(1.02, 1.0, 0.94), smoothstep(0.0, 0.6, grey));
	vec2 edge = UV - 0.5;
	color *= 1.0 - smoothstep(0.16, 0.62, dot(edge, edge)) * 0.75;
	color = mix(color * 12.92, 1.055 * pow(color, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, color));
	float shadow = texture(stickers, UV - vec2(0.004, 0.006)).a;
	color *= 1.0 - shadow * 0.35;
	vec4 sticker = texture(stickers, UV);
	COLOR = vec4(mix(color, sticker.rgb / max(sticker.a, 0.001), sticker.a), 1.0);
}"


## Everything one picture needs.
class Shot:
	var room := Node3D.new()
	var stickers := Node3D.new()
	## Where the phone is, what it points at, how far it leans, and what is sharp.
	var from := Vector3.ZERO
	var at := Vector3.ZERO
	var roll := 0.0
	var fov := 40.0
	var focus := Vector3.ZERO
	var lens := 0.03
	var size := SIZE
	## How far an unsteady hand swings the phone, in radians.
	var shake := 0.0
	## Called with 0 to 1 while the shutter is open.
	var move := Callable()


func _initialize() -> void:
	var folder := ""
	var names: Array[String] = []
	var draft := false
	for argument in OS.get_cmdline_user_args():
		if argument == "--draft":
			draft = true
		elif folder == "":
			folder = argument
		else:
			names.append(argument)
	if folder == "":
		push_error("Say which folder to save in.")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Pace.poses_per_second = Pace.SMOOTH
	Felt.set_fuzz(Felt.FUZZ_LEVELS[-1])
	var girls := {
		"estela": _estela,
		"estela-tail": _estela_proud,
		"estela-post-dress": _estela_dress,
		"estela-post-music": _estela_music,
		"estela-post-flowers": _estela_flowers,
		"brigida": _brigida,
		"brigida-post-feet": _brigida_feet,
		"brigida-post-table": _brigida_table,
		"brigida-post-stars": _brigida_stars,
		"valentina": _valentina,
		"valentina-post-chairs": _valentina_chairs,
		"valentina-post-coffee": _valentina_coffee,
		"valentina-post-laugh": _valentina_laugh,
		"renata": _renata,
		"renata-post-cupcakes": _renata_cupcakes,
		"renata-post-door": _renata_door,
		"renata-post-cousins": _renata_cousins,
	}
	for girl: String in girls:
		if names.is_empty() or girl in names:
			var image: Image = await _take(girls[girl], draft)
			var path := folder.path_join(girl + ".png")
			var error := image.save_png(path)
			print("Saved " + path if error == OK else "Could not save " + path)
	quit()


# The camera.

func _take(build: Callable, draft: bool) -> Image:
	var exposures := 16 if draft else EXPOSURES
	var stage := _viewport(SIZE)
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.positional_shadow_atlas_size = 4096
	var shot := Shot.new()
	stage.add_child(shot.room) # Puppets only grow bones once they are on stage.
	await process_frame
	build.call(shot)
	var size := shot.size / 2 if draft else shot.size
	stage.size = Vector2i.ONE * size
	var camera := Camera3D.new()
	camera.fov = shot.fov
	camera.near = 0.05
	stage.add_child(camera)
	camera.look_at_from_position(shot.from, shot.at)
	camera.rotate_object_local(Vector3.BACK, shot.roll)
	var home := camera.transform
	var depth := -(home.affine_inverse() * shot.focus).z

	# Stickers are flat and always sharp, so they get their own camera.
	var sheet := _viewport(size)
	sheet.own_world_3d = true
	sheet.transparent_bg = true
	sheet.use_hdr_2d = false
	sheet.msaa_3d = Viewport.MSAA_8X
	sheet.add_child(shot.stickers)
	_sun(shot.stickers, Vector3(-50, -25, 0), Color("fff4e4"), 0.9)
	_air(shot.stickers, Color("fff0ec"), 0.45, Color(0, 0, 0, 0))
	var above := Camera3D.new()
	above.projection = Camera3D.PROJECTION_ORTHOGONAL
	above.size = 2.0
	above.position.z = 3.0
	sheet.add_child(above)

	var film := _viewport(size)
	film.transparent_bg = true # Start from black, not the project's grey.
	film.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	var light := _picture(film, stage.get_texture())
	var adding := CanvasItemMaterial.new()
	adding.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = adding
	light.self_modulate = Color(1, 1, 1, 1.0 / exposures)

	await create_timer(2.5).timeout # Let everything flop and the pupils stop rattling.
	for girl: Node in shot.room.find_children("*", "Node3D", true, false):
		if girl is Puppet:
			girl.set_process(false)
	await _expose([sheet])
	for i in exposures:
		# An even spiral over a round lens, in a different order from time.
		var out := sqrt((i + 0.5) / exposures)
		var slide := Vector2.from_angle(i * 2.39996) * out * shot.lens
		camera.transform = home.translated_local(Vector3(slide.x, slide.y, 0))
		camera.h_offset = 0.0
		var target := home * Vector3(0, 0, -depth)
		camera.look_at(target, home.basis.y)
		var time := fposmod(i * 0.6180340, 1.0)
		camera.rotate_object_local(Vector3(0.4, 1, 0).normalized(), shot.shake * (time - 0.5))
		if shot.move:
			shot.move.call(time)
		await process_frame
		await _expose([stage])
		await _expose([film])

	var print := _viewport(size)
	print.use_hdr_2d = false
	var paper := _picture(print, film.get_texture())
	var developer := ShaderMaterial.new()
	developer.shader = Shader.new()
	developer.shader.code = DEVELOP
	developer.set_shader_parameter(&"stickers", sheet.get_texture())
	paper.material = developer
	await _expose([print])
	var image := print.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	for viewport: SubViewport in [stage, sheet, film, print]:
		viewport.queue_free()
	return image


func _viewport(size: int) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i.ONE * size
	viewport.use_hdr_2d = true # Light adds up properly only before gamma.
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	return viewport


func _picture(viewport: SubViewport, texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.size = viewport.size
	viewport.add_child(picture)
	return picture


## Draws these viewports once. macOS stops drawing a covered window, which would
## leave us waiting forever, so never rely on the window's own frames.
func _expose(viewports: Array) -> void:
	for viewport: SubViewport in viewports:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	RenderingServer.force_draw(false)


# Things every bedroom needs.

func _air(parent: Node, ambient: Color, energy: float, back: Color) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = back
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = energy
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	parent.add_child(world)


func _sun(parent: Node, angles: Vector3, color: Color, energy: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angles
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 12.0
	parent.add_child(sun)


func _bulb(parent: Node, at: Vector3, color: Color, energy: float, reach: float, shadow := false) -> void:
	var bulb := OmniLight3D.new()
	bulb.position = at
	bulb.light_color = color
	bulb.light_energy = energy
	bulb.omni_range = reach
	bulb.shadow_enabled = shadow
	parent.add_child(bulb)


func _place(parent: Node, thing: Node3D, at: Vector3, angles := Vector3.ZERO, size := 1.0) -> Node3D:
	parent.add_child(thing)
	thing.position = at
	thing.rotation_degrees = angles
	thing.scale = Vector3.ONE * size
	return thing


## A fat felt bow with two tails, facing +Z.
func _bow(color: Color) -> Node3D:
	var bow := Node3D.new()
	var felt := Felt.material(color, false)
	var dark := Felt.material(color.darkened(0.16), false)
	var loop := Felt.lathe([Vector2(0, 0.62), Vector2(0.24, 0.56), Vector2(0.30, 0.44),
		Vector2(0.15, 0.18), Vector2(0.08, 0)], 5, 0.03)
	for side: int in [-1, 1]:
		Felt.add(bow, loop, felt, Vector3.ZERO, Vector3(1, 1, 0.55), Vector3(0, 0, -76 * side))
		Felt.add(bow, Felt.leaf(0.15, 0.62, 0.05), dark, Vector3.ZERO, Vector3.ONE, Vector3(0, 90, 148 * side))
	Felt.add(bow, _round(0.14), dark, Vector3(0, 0, 0.06), Vector3(1, 1.1, 0.8))
	return bow


## A satin strip through some points, each with the way its width runs.
func _ribbon(points: Array[Vector3], across: Array[Vector3], width: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1, 1]:
		for i in points.size():
			var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
			tool.set_normal(across[i].cross(ahead).normalized() * side)
			for edge: int in [-1, 1]:
				tool.add_vertex(points[i] + across[i].normalized() * edge * width / 2)
	for side in 2:
		for i in points.size() - 1:
			var k := side * points.size() * 2 + i * 2
			for corner: int in ([k, k + 2, k + 1, k + 1, k + 2, k + 3] if side else [k, k + 1, k + 2, k + 1, k + 3, k + 2]):
				tool.add_index(corner)
	return tool.commit()


## A felt phone in a woolly case, seen from the back. No screen, no brand.
func _phone() -> Node3D:
	var phone := Node3D.new()
	Felt.add(phone, _slab(Vector2(0.13, 0.23), 0.05, 0.05), Felt.material(Color("8fd6ca")))
	Felt.add(phone, _slab(Vector2(0.036, 0.082), 0.036, 0.016), Felt.material(CREAM, false), Vector3(-0.065, 0.048, -0.115))
	for z: float in [-0.152, -0.078]:
		Felt.add(phone, _round(0.027), Felt.shiny(Color("3a2438"), 0.12), Vector3(-0.065, 0.064, z), Vector3(1, 0.4, 1))
	_glow(phone, Vector3(0.0, 0.06, -0.155), 0.018)
	Felt.add(phone, Felt.ball(0.05), Felt.material(PINK), Vector3(0.03, 0.05, 0.10), Vector3(1, 0.4, 1))
	return phone


func _rounded(half: Vector2, corner: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in 36:
		var way := Vector2.from_angle(TAU * (i + 0.5) / 36)
		outline.append(way.sign() * (half - Vector2.ONE * corner) + way * corner)
	return outline


func _slab(half: Vector2, corner: float, thick: float) -> ArrayMesh:
	return Cutout.extrude(_rounded(half, corner), thick)


func _round(radius: float) -> SphereMesh:
	var mesh := Felt.ball(radius)
	mesh.radial_segments = 48
	mesh.rings = 24
	return mesh


## Somewhere in front of the phone: right and up as shares of half the picture.
func _before_lens(shot: Shot, spot: Vector2, away: float) -> Vector3:
	var look := Transform3D(Basis.looking_at(shot.at - shot.from), shot.from).rotated_local(Vector3.BACK, shot.roll)
	var half := tan(deg_to_rad(shot.fov / 2)) * away
	return look * Vector3(spot.x * half, spot.y * half, -away)


## Paint that ignores the light, for skies and backdrops.
func _flat(top: Color, middle: Color, bottom: Color) -> StandardMaterial3D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([top, middle, bottom])
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.fill_to = Vector2(0, 1)
	picture.height = 256
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = picture
	return mat


## A tiny lit bulb, bright enough to bloom into a soft disc out of focus.
func _glow(parent: Node, at: Vector3, radius: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color("ffd98a")
	mat.emission_energy_multiplier = 5.0
	Felt.add(parent, Felt.ball(radius), mat, at)


## A sticker cut from felt: a cream edge, a colored middle and room for stitching.
func _sticker(parent: Node, outline: PackedVector2Array, color: Color, at: Vector2, turn: float) -> Node3D:
	var sticker := Node3D.new()
	sticker.position = Vector3(at.x, at.y, 0)
	sticker.basis = Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, deg_to_rad(-turn))
	parent.add_child(sticker)
	# Offset at a larger size, or the round corners come out chipped.
	var large := Transform2D.IDENTITY.scaled(Vector2.ONE * 100.0)
	var edge := large.affine_inverse() * Geometry2D.offset_polygon(large * outline, 2.2, Geometry2D.JOIN_ROUND)[0]
	Felt.add(sticker, Cutout.extrude(edge, 0.02),
		Felt.material(CREAM, false))
	Felt.add(sticker, Cutout.extrude(outline, 0.035), Felt.material(color, false))
	return sticker


func _daisy(parent: Node, at: Vector2, radius: float, turn: float) -> void:
	var outline := Cutout.circle(radius * 0.8, 96, 7, radius * 0.22)
	var daisy := _sticker(parent, outline, Color("fffaf0"), at, turn)
	(daisy.get_child(0) as MeshInstance3D).material_override = Felt.material(Color("ff9dbd"), false)
	Felt.add(daisy, _round(radius * 0.33), Felt.material(GOLD, false), Vector3(0, 0.035, 0), Vector3(1, 0.4, 1))


func _heart(parent: Node, at: Vector2, size: float, turn: float) -> void:
	var outline := PackedVector2Array()
	for i in 64:
		var t := TAU * i / 64
		outline.append(Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * size / 16)
	var heart := _sticker(parent, outline, Color("f0386f"), at, turn)
	Cutout.sew(heart, outline, 0.037, CREAM, 0.018, Vector3(0.026, 0.006, 0.008))


## Stops a puppet's own habits, so she holds whatever pose she is given.
func _pose_for_photo(girl: Puppet) -> void:
	girl.set_process(false)
	_round_eyes(girl)
	_calm_wool(girl)


func _round_eyes(girl: Puppet) -> void:
	for eye in girl.eyes: # Round enough for a close-up.
		for part: MeshInstance3D in eye.get_children():
			if part.mesh is SphereMesh:
				part.mesh.radial_segments = 64
				part.mesh.rings = 32


## The strands in the wool are made for the game's distance, too bold up close.
func _calm_wool(girl: Puppet, grain := 0.2) -> void:
	for part: MeshInstance3D in girl.skeleton.find_children("*", "MeshInstance3D", false, false):
		for i in part.get_surface_override_material_count():
			var mat := part.get_surface_override_material(i) as ShaderMaterial
			if mat and mat.shader.resource_path.ends_with("stuffed.gdshader"):
				mat.set_shader_parameter(&"grain", grain)
				mat.set_shader_parameter(&"relief", 0.6)


func _sun_sticker(parent: Node, at: Vector2, radius: float) -> void:
	var sun := _sticker(parent, Cutout.circle(radius, 120, 12, radius * 0.16), Color("ff9f2e"), at, 8)
	Felt.add(sun, Cutout.extrude(Cutout.circle(radius * 0.62, 48), 0.05), Felt.material(Color("ffd152"), false))
	Cutout.sew(sun, Cutout.circle(radius * 0.62, 48), 0.052, CREAM, 0.016, Vector3(0.022, 0.006, 0.008))


func _cloud_sticker(parent: Node, at: Vector2, size: float, turn: float) -> void:
	var outline := PackedVector2Array()
	for puff: Array in [[Vector2(-0.6, 0.12), 0.42], [Vector2(-0.1, -0.18), 0.55], [Vector2(0.5, 0.02), 0.46], [Vector2(0.1, 0.2), 0.36]]:
		var circle := Transform2D(0, puff[0] * 100.0) * Cutout.circle(puff[1] * 100.0, 48)
		outline = circle if outline.is_empty() else Geometry2D.merge_polygons(outline, circle)[0]
	outline = Transform2D.IDENTITY.scaled(Vector2.ONE * size / 100.0) * outline
	var cloud := _sticker(parent, outline, Color("bfe0f7"), at, turn)
	Cutout.sew(cloud, outline, 0.037, Color("ffffff"), 0.018, Vector3(0.026, 0.006, 0.008))


func _sparkle(parent: Node, at: Vector2, size: float, color: Color) -> void:
	var outline := PackedVector2Array()
	for i in 64:
		var way := Vector2.from_angle(TAU * i / 64)
		outline.append(Vector2(pow(absf(way.x), 3.6) * signf(way.x), pow(absf(way.y), 3.6) * signf(way.y)) * size)
	_sticker(parent, outline, color, at, 0)


func _cupcake_sticker(parent: Node, at: Vector2, size: float, turn: float) -> void:
	var cup := PackedVector2Array([Vector2(-0.62, 0.0), Vector2(0.62, 0.0), Vector2(0.44, 0.86), Vector2(-0.44, 0.86)])
	var top := PackedVector2Array()
	for puff: Array in [[Vector2(-0.42, -0.10), 0.38], [Vector2(0.42, -0.10), 0.38], [Vector2(0, -0.34), 0.48]]:
		var circle := Transform2D(0, puff[0] * 100.0) * Cutout.circle(puff[1] * 100.0, 48)
		top = circle if top.is_empty() else Geometry2D.merge_polygons(top, circle)[0]
	var whole := Geometry2D.merge_polygons(Transform2D.IDENTITY.scaled(Vector2.ONE * 100.0) * cup, top)[0]
	var shrink := Transform2D.IDENTITY.scaled(Vector2.ONE * size / 100.0)
	var cake := _sticker(parent, shrink * whole, Color("ffc46b"), at, turn)
	Felt.add(cake, Cutout.extrude(shrink * top, 0.055), Felt.material(Color("ff8fb8"), false))
	Felt.add(cake, _round(size * 0.17), Felt.material(Color("e8284f"), false), Vector3(0, 0.06, -size * 0.86))


# The girls.

## Holds one of the newer girls still for a photo.
func _sit(shot: Shot, girl: BirthdayGirl) -> BirthdayGirl:
	shot.room.add_child(girl)
	girl.posing = true
	_round_eyes(girl)
	_calm_wool(girl)
	return girl


## Her room in the evening: dotted wall, checked floor and firefly lights.
func _bedroom(room: Node3D) -> void:
	Felt.add(room, Felt.box(Vector3(9, 6, 0.1)), Felt.patterned(Felt.Pattern.DOTS, Color("c65f86"), Color("e58ca6"), 5.0), Vector3(0, 2, 2.6))
	Felt.add(room, Felt.box(Vector3(9, 0.1, 9)), Felt.patterned(Felt.Pattern.GINGHAM, Color("e9b9a4"), Color("cf7480"), 3.0), Vector3(0, -0.05, 0))
	var facing := Vector3(0, 180, 0)
	for i in 3:
		var place := Vector3(1.75 - i * 1.7, 1.62 - 0.12 * (i % 2), 2.5)
		_place(room, Decor.make(&"fairy_lights", i), place, facing)
		for j in 5:
			_glow(room, place + Vector3(0.68 - j * 0.34, -0.06 - 0.06 * (j % 2), -0.1), 0.045)
	_air(room, Color("d3b3d6"), 0.30, Color("b85f80"))
	_sun(room, Vector3(-32, 130, 0), Color("ffb884"), 0.55)


## The bedroom mirror selfie. She tucks her tail out of photos. Behind her back it
## has pulled a ribbon off its peg and will not let go. She has not noticed.
func _estela(shot: Shot) -> void:
	var girl := _mirror(shot)
	var lamp := _place(shot.room, HallThings.make(&"lamp"), Vector3(-0.62, 0.0, 1.0))
	shot.move = func(t: float) -> void:
		# The whole tail swings from its root, so the tip moves most.
		girl.turn("tail1", Vector3(-0.55, 1.15 + 0.05 * (t * 2.0 - 1.0), 0))
		girl.turn("tail2", Vector3(-0.35, 0.15, 0))
		girl.turn("tail3", Vector3(-0.25, 0, 0))
		girl.turn("tail4", Vector3(-0.10, 0.1, 0))
		lamp.rotation_degrees = Vector3(0, 0, 27 + 1.6 * t)
	_long_tail(girl)
	shot.move.call(0.5)
	_grab_ribbon(shot.room, girl, Vector3(-0.12, 1.24, 2.44))


## Pulls her tail out a little, so it can be seen past the rest of her.
func _long_tail(girl: Estela, by := 0.05) -> void:
	girl.shift("tail1", Vector3(0.10, 0.10, -0.04))
	for i in range(2, 5):
		girl.shift("tail%d" % i, Vector3(0, 0, by))


## Takes off whatever the gown hangs on these joints, such as the crown.
func _take_off(girl: Estela, joints: Array[String]) -> void:
	for piece: MeshInstance3D in girl._gown.values():
		var rest := ArrayMesh.new()
		var cloths: Array[Material] = []
		for surface in piece.mesh.get_surface_count():
			var arrays := piece.mesh.surface_get_arrays(surface)
			var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var many := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var gone := {}
			for bind in piece.skin.get_bind_count():
				for joint in joints:
					if String(piece.skin.get_bind_name(bind)).begins_with(joint):
						gone[bind] = true
			var kept := PackedInt32Array()
			for i in range(0, corners.size(), 3):
				var first := corners[i] * many
				var heaviest := first
				for k in range(first, first + many):
					if weights[k] > weights[heaviest]:
						heaviest = k
				if not gone.has(bones[heaviest]):
					kept.append_array(corners.slice(i, i + 3))
			if kept.is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = kept
			rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			cloths.append(piece.get_surface_override_material(surface))
		piece.mesh = rest
		for i in cloths.size():
			piece.set_surface_override_material(i, cloths[i])


## The last post of her stage: the same mirror, the tail on purpose.
func _estela_proud(shot: Shot) -> void:
	var girl := _mirror(shot)
	shot.size = 1200
	shot.lens = 0.009 # Nothing in this one is hiding, so keep the tail sharp.
	var lamp := _place(shot.room, HallThings.make(&"lamp"), Vector3(-1.02, 0.0, 1.0), Vector3(0, 0, 4))
	_bandage(lamp, Vector3(0, 0.46, 0))
	_bandage(lamp, Vector3(0, 0.74, 0))
	girl.gown = true
	_take_off(girl, ["leg_"]) # Hard to hold a phone in a slipper.
	_long_tail(girl)
	girl.turn("tail1", Vector3(-0.66, 1.02, 0))
	girl.turn("tail2", Vector3(-0.35, 0.15, 0))
	girl.turn("tail3", Vector3(-0.25, 0, 0))
	girl.turn("tail4", Vector3(-0.10, 0.1, 0))
	var tail := girl.skeleton.get_bone_global_pose(girl.skeleton.find_bone("tail4"))
	var knot := tail.origin + (shot.from - tail.origin).normalized() * 0.11
	var bow := _place(girl.holder("tail4"), _bow(Color("ff8fc0")), Vector3.ZERO)
	var facing_phone := Basis.looking_at(shot.from - knot, Vector3(0.12, 1, 0), true).scaled(Vector3.ONE * 0.33)
	bow.transform = tail.affine_inverse() * Transform3D(facing_phone, knot)
	Felt.add(girl.holder("tail4"), Felt.tube(0.105, 0.09, 0.06), Felt.material(Color("ff8fc0"), false), Vector3.ZERO, Vector3.ONE, Vector3(90, 0, 0))


## A strip of cloth wound around the lamp's pole and tied in a bow.
func _bandage(lamp: Node3D, at: Vector3) -> void:
	var cloth := Felt.material(CREAM, false)
	for i in 4:
		Felt.add(lamp, Felt.tube(0.052, 0.052, 0.035), cloth, at + Vector3(0, (i - 1.5) * 0.03, 0), Vector3.ONE, Vector3(0, 0, 14 if i % 2 else -10))
	_place(lamp, _bow(CREAM), at + Vector3(0, 0, -0.07), Vector3(0, 180, 0), 0.22)


## Her bedroom mirror, with her posed in it. Both selfies share this exactly.
func _mirror(shot: Shot) -> Estela:
	var room := shot.room
	shot.from = Vector3(0.28, 1.46, -1.98)
	shot.at = Vector3(0.03, 1.00, -0.50)
	shot.roll = deg_to_rad(-7)
	shot.fov = 39.0
	shot.focus = Vector3(0.05, 1.12, -0.80)
	shot.lens = 0.018

	var girl := Estela.new()
	room.add_child(girl)
	_pose_for_photo(girl)
	girl.look_at_point(shot.from)
	girl.turn("neck1", Vector3(0.10, -0.08, 0.06))
	girl.turn("neck2", Vector3(0, 0, 0.08))
	girl.turn("head", Vector3(0.10, -0.06, 0.24))
	girl.turn("jaw", Vector3(-0.42, 0, 0))
	girl.turn("leg_fr", Vector3(1.85, 0, 0.45))
	_place(girl.holder("leg_fr"), _phone(), Vector3(0.0, -0.335, -0.28), Vector3(180, 180, 0), 0.82)

	_bedroom(room)
	var facing := Vector3(0, 180, 0)
	_place(room, Decor.make(&"paper_fans", 1), Vector3(1.22, 1.0, 2.5), facing, 1.15)
	_bulb(room, Vector3(-1.0, 1.0, 0.9), Color("ffa850"), 1.3, 2.6)

	_bulb(room, shot.from + Vector3(0.25, 0.25, 0.1), Color("f3fff0"), 1.25, 5.0, true)

	_heart(shot.stickers, Vector2(0.71, -0.50), 0.13, -12)
	_daisy(shot.stickers, Vector2(0.52, -0.74), 0.09, 40)
	_daisy(shot.stickers, Vector2(-0.85, 0.83), 0.10, 10)
	_daisy(shot.stickers, Vector2(0.22, 0.86), 0.08, -20)
	return girl


## Winds a loose ribbon around the end of her tail, still trailing from its peg.
func _grab_ribbon(room: Node3D, girl: Estela, peg: Vector3) -> void:
	Felt.add(room, Felt.tube(0.025, 0.025, 0.16), Felt.shiny(Color("a8643c")), peg + Vector3(0, 0, -0.02), Vector3.ONE, Vector3(90, 0, 0))
	Felt.add(room, _round(0.05), Felt.shiny(Color("a8643c")), peg + Vector3(0, 0, -0.11))
	# Follow the tail from its middle to its tip.
	var spine := Curve3D.new()
	for joint: String in ["tail2", "tail3", "tail4"]:
		spine.add_point(girl.skeleton.get_bone_global_pose(girl.skeleton.find_bone(joint)).origin)
	var tail := girl.skeleton.get_bone_global_pose(girl.skeleton.find_bone("tail4"))
	spine.add_point(tail * Vector3(0, 0, 0.14))
	var hook := peg + Vector3(0, 0.04, -0.06)
	var points: Array[Vector3] = []
	var across: Array[Vector3] = []
	const TURNS := 2.5
	for i in 97:
		var t := i / 96.0
		var along := lerpf(0.22, 0.86, t) * spine.get_baked_length()
		var here := spine.sample_baked(along)
		var ahead := (spine.sample_baked(along + 0.03) - spine.sample_baked(along - 0.03)).normalized()
		var side := ahead.cross(Vector3.BACK).normalized()
		points.append(here + side.rotated(ahead, TAU * TURNS * t) * lerpf(0.135, 0.07, t))
		across.append(ahead)
	# The free end flicks out past the tip.
	var last := points[-1]
	var out := (last - points[-2]).normalized()
	for i in range(1, 25):
		var t := i / 24.0
		points.append(last + out * 0.12 * t + Vector3(0.22 * t, 0.06 * sin(t * 8.0) - 0.10 * t * t, -0.05 * t))
		across.append(across[96].lerp(Vector3.UP, t))
	# The other end sags back to the peg.
	var first := points[0]
	var way := across[0]
	for i in range(1, 41):
		var t := i / 40.0
		points.push_front(first.lerp(hook, t) + Vector3.DOWN * 0.22 * sin(PI * t))
		across.push_front(way.lerp(Vector3.UP, smoothstep(0.0, 0.4, t)))
	var strip := Felt.add(girl.holder("tail4"), _ribbon(points, across, 0.075), Felt.material(Color("ffb7d6"), false))
	strip.transform = tail.affine_inverse()


## Just a normal photo of the gown. Her tail has other ideas about hugging it.
func _estela_dress(shot: Shot) -> void:
	var room := shot.room
	shot.size = 1200
	shot.from = Vector3(0.12, 1.42, -2.85)
	shot.at = Vector3(-0.02, 0.82, 0.0)
	shot.shake = 0.0022
	shot.roll = deg_to_rad(5)
	shot.fov = 39.5
	shot.focus = Vector3(0, 1.0, -0.45)
	shot.lens = 0.008
	_bedroom(room)
	_bulb(room, shot.from + Vector3(0.3, 0.3, 0.1), Color("fff1e2"), 1.3, 6.0, true)

	# Her own gown on nobody: an unseen Estela, seen from behind.
	var nobody := Estela.new()
	room.add_child(nobody)
	_pose_for_photo(nobody)
	nobody.position = Vector3(0, 0.40, 0.10)
	nobody.rotation.y = PI
	nobody.scale = Vector3.ONE * 0.82
	nobody.gown = true
	_take_off(nobody, ["leg_", "head", "neck", "plate"])
	for part in nobody.skeleton.get_children():
		if part is Node3D:
			part.visible = part is MeshInstance3D and part in nobody._gown.values()
	var wood := Felt.shiny(Color("a8643c"))
	Felt.add(room, Felt.tube(0.03, 0.03, 2.6), wood, Vector3(0, 1.82, -0.1), Vector3.ONE, Vector3(0, 0, 90))
	for side: int in [-1, 1]:
		Felt.add(room, Felt.tube(0.03, 0.03, 1.84), wood, Vector3(side * 1.25, 0.91, -0.1))
		Felt.add(room, _round(0.055), wood, Vector3(side * 1.31, 1.82, -0.1))
		Felt.add(room, Felt.pill(0.018, 0.34), wood, Vector3(side * 0.13, 1.21, -0.1), Vector3.ONE, Vector3(0, 0, 62 * side))
	Felt.add(room, Felt.tube(0.012, 0.012, 0.56), Felt.shiny(GOLD, 0.25), Vector3(0, 1.54, -0.1))

	var girl := Estela.new()
	room.add_child(girl)
	_pose_for_photo(girl)
	girl.position = Vector3(0.12, 0.05, 0.56)
	girl.rotation.y = PI / 2
	_long_tail(girl, 0.32)
	girl.shift("neck1", Vector3(0, 0.08, -0.22))
	girl.turn("neck1", Vector3(0.05, 0.05, 0))
	girl.turn("head", Vector3(0.20, -0.75, 0.10))
	girl.turn("jaw", Vector3(0.15, 0, 0))
	girl.look_at_point(Vector3(-4.0, 4.0, -2.0)) # Whistling, basically.
	shot.move = func(t: float) -> void:
		girl.turn("tail1", Vector3(-0.12, 1.15, 0))
		girl.turn("tail2", Vector3(0, 0.40, 0))
		girl.turn("tail3", Vector3(0, 0.85, 0))
		girl.turn("tail4", Vector3(0.10, 0.75 + 0.06 * t, 0))


## Abuelo's record player, and somebody's tail keeping time.
func _estela_music(shot: Shot) -> void:
	var room := shot.room
	shot.size = 1200
	shot.from = Vector3(0.45, 1.75, -2.05)
	shot.at = Vector3(-0.10, 1.0, 0.0)
	shot.shake = 0.003
	shot.roll = deg_to_rad(-9)
	shot.fov = 40.0
	shot.focus = Vector3(0, 0.85, -0.15)
	shot.lens = 0.018
	_bedroom(room)
	_bulb(room, shot.from + Vector3(0.3, 0.3, 0.1), Color("fff1e2"), 1.0, 5.0, true)
	_bulb(room, Vector3(-0.8, 1.7, 0.6), Color("ffa850"), 0.8, 3.0)
	_place(room, Decor.make(&"side_table", 0), Vector3.ZERO, Vector3.ZERO, 1.05)
	var record := _record_player(room, Vector3(0, 0.67, 0))

	var girl := Estela.new()
	room.add_child(girl)
	_pose_for_photo(girl)
	girl.position = Vector3(-1.62, 0.18, -0.02)
	girl.rotation.y = PI / 2
	_long_tail(girl, 0.13)
	shot.move = func(t: float) -> void:
		record.rotation.y = 0.5 * t
		girl.turn("tail1", Vector3(-0.35, 0.10, 0))
		girl.turn("tail2", Vector3(0.05, 0.05, 0))
		girl.turn("tail3", Vector3(0.10, 0.05, 0))
		girl.turn("tail4", Vector3(0.05 - 0.22 * t, 0, 0))


## A felt gramophone facing -Z. Returns the record, so it can spin.
func _record_player(parent: Node3D, at: Vector3) -> Node3D:
	var player := _place(parent, Node3D.new(), at)
	var brown := Felt.material(Color("9a4f35"))
	var gold := Felt.material(GOLD, false)
	Felt.add(player, _slab(Vector2(0.27, 0.23), 0.04, 0.16), brown)
	Felt.add(player, _slab(Vector2(0.285, 0.245), 0.05, 0.03), gold)
	for x: float in [-0.14, 0.0, 0.14]:
		Felt.add(player, _round(0.032), Felt.material([PINK, Color("58b3b0"), GOLD][int(x * 7.2) + 1], false), Vector3(x, 0.095, -0.234), Vector3(1, 1, 0.55))
	var record := _place(player, Node3D.new(), Vector3(0.02, 0.17, -0.02))
	Felt.add(record, Cutout.extrude(Cutout.circle(0.19, 72), 0.016), Felt.material(Color("33232f"), false))
	for ring: float in [0.10, 0.13, 0.16]:
		Felt.stitch_ring(record, Vector3(0, 0.017, 0), ring, int(ring * 180), Vector3(0.018, 0.003, 0.003), false, Color("6b4d61"))
	Felt.add(record, Cutout.extrude(Cutout.circle(0.07, 36, 8, 0.006), 0.022), Felt.material(PINK, false))
	Felt.add(record, _round(0.014), gold, Vector3(0, 0.026, 0))
	# The horn grows out of the back corner and opens toward the camera.
	var neck := Node3D.new()
	player.add_child(neck)
	Felt.add(neck, Felt.tube(0.026, 0.022, 0.30), gold, Vector3(-0.19, 0.30, 0.16))
	Felt.add(neck, _round(0.036), gold, Vector3(-0.19, 0.45, 0.16))
	var horn := Felt.lathe([Vector2(0.27, 0.36), Vector2(0.20, 0.31), Vector2(0.125, 0.22),
		Vector2(0.07, 0.11), Vector2(0.03, 0.0)], 8, 0.0, 96)
	var inside := Felt.lathe([Vector2(0.028, 0.005), Vector2(0.066, 0.115), Vector2(0.12, 0.225),
		Vector2(0.195, 0.313), Vector2(0.27, 0.36)], 8, 0.0, 96)
	var bell := _place(neck, Node3D.new(), Vector3(-0.19, 0.45, 0.16), Vector3(-52, 24, 0))
	Felt.add(bell, horn, Felt.material(Color("d8436f")))
	Felt.add(bell, inside, Felt.patterned(Felt.Pattern.DOTS, Color("ffd9a0"), Color("f08a5d"), 12.0))
	# The arm rests its needle on the record.
	Felt.add(player, Felt.pill(0.012, 0.24), gold, Vector3(-0.13, 0.215, 0.06), Vector3.ONE, Vector3(68, -40, 0))
	return record


## Marigolds, mostly. She is certain nobody can see her.
func _estela_flowers(shot: Shot) -> void:
	var room := shot.room
	shot.size = 1200
	shot.from = Vector3(-0.12, 1.42, -2.55)
	shot.at = Vector3(0.0, 1.02, -0.6)
	shot.roll = deg_to_rad(4)
	shot.fov = 36.0
	shot.focus = Vector3(0, 1.12, -0.88)
	shot.lens = 0.018
	_bedroom(room)
	_bulb(room, shot.from + Vector3(0.3, 0.35, 0.1), Color("fff1e2"), 1.1, 5.0, true)
	_place(room, Decor.make(&"marigold_garland", 0), Vector3(0.2, 1.5, 2.45), Vector3(0, 180, 0), 1.2)

	var girl := Estela.new()
	room.add_child(girl)
	_pose_for_photo(girl)
	girl.position.y = 0.09
	girl.look_at_point(shot.from)
	girl.turn("head", Vector3(-0.06, 0.05, -0.10))
	var random := RandomNumberGenerator.new()
	random.seed = 15
	var colors: Array[Color] = [Color("ffad10"), Color("f87313"), Color("ffc93a"), Color("f2572f")]
	for row in 5:
		for i in 9:
			var at := Vector3((i - 4 + 0.5 * (row % 2)) * 0.21 + random.randf_range(-0.03, 0.03),
				0.99 - row * 0.15 + random.randf_range(-0.03, 0.03), -1.08 - row * 0.07)
			_marigold(room, at, random.randf_range(0.95, 1.25), colors[random.randi() % 4], random.randf_range(0, 90))
			Felt.add(room, Felt.leaf(0.05, 0.22, 0.015), Felt.material(Color("5f8f4a"), false), at + Vector3(0.1, -0.06, 0.03),
				Vector3.ONE, Vector3(random.randf_range(-20, 20), 90, random.randf_range(-60, 60)))
	shot.move = func(_t: float) -> void:
		girl.turn("tail1", Vector3(-0.90, 0.35, 0))
		girl.turn("tail2", Vector3(-0.35, 0.25, 0))


## A felt marigold like the ones in the game's pots, fuller, tipped to the camera.
func _marigold(parent: Node3D, at: Vector3, size: float, color: Color, spin: float) -> void:
	var flower := _place(parent, Node3D.new(), at, Vector3(-62, 0, 0), size)
	for layer in 5:
		var shade := color.lightened(0.07 * layer)
		var petals := Felt.lathe([Vector2(0, 0.035), Vector2(0.06, 0.03), Vector2(0.10, 0.012), Vector2(0.115, -0.014)], 11, 0.014)
		Felt.add(flower, petals, Felt.material(shade, false), Vector3(0, layer * 0.021, 0),
			Vector3.ONE * (1.0 - layer * 0.19), Vector3(0, spin + layer * 17, 0))


## Her phone is down there somewhere. Whoever found it took this. She is chewing.
func _brigida(shot: Shot) -> void:
	var room := shot.room
	shot.from = Vector3(0.24, 1.36, -1.52)
	shot.at = Vector3(-0.07, 1.55, -0.46)
	shot.roll = deg_to_rad(8)
	shot.fov = 33.0
	shot.focus = Vector3(0, 1.62, -0.56)
	shot.lens = 0.014
	_air(room, Color("f0c4c0"), 0.42, Color("f6b26b"))
	_sun(room, Vector3(-14, -140, 0), Color("ffb765"), 1.2)
	_bulb(room, shot.from + Vector3(-0.3, 0.0, -0.2), Color("ffe2bd"), 0.55, 3.0)
	var sky := QuadMesh.new()
	sky.size = Vector2(26, 26)
	var back := Felt.add(room, sky, _flat(Color("3f8fd0"), Color("ffb052"), Color("f0683c")))
	var ahead := (shot.at - shot.from).normalized()
	back.look_at_from_position(shot.from + ahead * 13.0, shot.from, Vector3.UP, true)
	for cloud: Array in [[Vector2(0.92, 0.36), 8.5, 0.72], [Vector2(-0.82, 0.16), 10.0, 0.9], [Vector2(0.40, 0.90), 11.0, 0.85], [Vector2(-0.45, 0.92), 11.0, 0.8]]:
		_cloud(room, _before_lens(shot, cloud[0], cloud[1]), cloud[2])
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i in 22: # The tops of the tallest trees, a long way below her chin.
		var spot := Vector2(-1.25 + i * 0.12, -1.02 + random.randf_range(-0.10, 0.12))
		var tree := _place(room, Node3D.new(), _before_lens(shot, spot, random.randf_range(6.0, 7.5)))
		var green := Felt.material([Color("4f8a4c"), Color("6fa04e"), Color("3f7550")][i % 3])
		for j in 4:
			Felt.add(tree, Felt.ball(0.42), green, Vector3(random.randf_range(-0.3, 0.3), random.randf_range(-0.35, 0.2), random.randf_range(-0.2, 0.2)))

	var girl := _sit(shot, Brigida.new()) as Brigida
	girl.lag = 0.0
	girl.snack = true
	girl.sleepy = 0.30
	girl.mouth = 0.16
	girl.hold = {"neck2": Vector3(0, 0, 0.10), "neck4": Vector3(0.10, 0.10, 0.12), "head": Vector3(-0.22, 0.02, -0.12), "jaw": Vector3(0, 0, 0.10)}
	girl.look_at_point(girl.to_global(Vector3(-3.0, 1.15, -2.2))) # That cloud.
	_sun_sticker(shot.stickers, Vector2(-0.66, 0.66), 0.13)
	_cloud_sticker(shot.stickers, Vector2(0.70, -0.52), 0.15, -6)
	_cloud_sticker(shot.stickers, Vector2(-0.74, -0.42), 0.11, 8)


## Cotton wool, pulled into a heap.
func _cloud(room: Node3D, at: Vector3, size: float) -> void:
	var cloud := _place(room, Node3D.new(), at, Vector3.ZERO, size)
	var wool := Felt.material(Color("fff4e6"), true, false, 0.05)
	for puff: Array in [[Vector3(-0.85, -0.05, 0), 0.42], [Vector3(-0.35, 0.22, 0), 0.58], [Vector3(0.28, 0.12, 0.1), 0.52], [Vector3(0.80, -0.06, 0), 0.40], [Vector3(0, -0.14, -0.1), 0.50]]:
		Felt.add(cloud, _round(puff[1]), wool, puff[0], Vector3(1.15, 0.85, 0.9))


## Take 41. Everything is perfect. Nobody look at the feather.
func _valentina(shot: Shot) -> void:
	var room := shot.room
	shot.from = Vector3(0, 1.13, -1.75)
	shot.at = Vector3(0, 1.09, 0)
	shot.fov = 26.0
	shot.focus = Vector3(0, 1.10, -0.33)
	shot.lens = 0.007
	_air(room, Color("ffd3ea"), 0.42, Color("43204f"))
	Felt.add(room, Felt.box(Vector3(6, 4, 0.1)), Felt.material(Color("4b2259"), false), Vector3(0, 1.2, 0.9))
	_bulb(room, Vector3(0, 1.16, -1.9), Color("fff4ee"), 1.45, 5.0, true)
	_bulb(room, Vector3(0, 1.3, 0.35), Color("ff8fd0"), 1.2, 2.0)

	var girl := _sit(shot, Valentina.new()) as Valentina
	girl.composed = true
	girl.coffee = 0.0
	girl.hold = {"jaw": Vector3(-0.05, 0, 0), "arm-1_1": Vector3(0.75, 0, -0.35), "arm-1_2": Vector3(1.45, 0, -0.1),
		"arm1_1": Vector3(0.75, 0, 0.35), "arm1_2": Vector3(1.45, 0, 0.1)}
	var stray := Vector3(0.300, 1.00, -0.22)
	girl.eyes[0].target = shot.from
	girl.eyes[1].target = stray + Vector3(0.6, -0.5, 0)
	_ring_light(girl)
	_iced_coffee(room, Vector3(-0.222, 0.838, -0.225))
	var feather := _place(room, Valentina.loose_feather(Color("ffc02e"), 0.115), stray)
	shot.move = func(t: float) -> void:
		feather.position = stray + Vector3(0.003, -0.008, 0) * t
		feather.rotation_degrees = Vector3(12, 20, 118 + 2 * t)
	var paper: Array[Color] = [Color("ffe36e"), Color("9be8df"), Color("ffb3d4"), Color("ffe36e")]
	for i in 4:
		var at := Vector2([-0.86, -0.90, 0.88, 0.90][i], [0.30, -0.08, 0.26, -0.12][i])
		_place(room, Node3D.new(), _before_lens(shot, at, 2.45), Vector3(0, 0, [7, -5, -8, 4][i]))
		Felt.add(room.get_child(-1), Felt.box(Vector3(0.13, 0.13, 0.006)), Felt.material(paper[i], false))
	for side: int in [-1, 1]:
		_sparkle(shot.stickers, Vector2(0.66 * side, 0.68), 0.19, Color("ffe27a"))
		_sparkle(shot.stickers, Vector2(0.38 * side, 0.84), 0.10, Color("ffe27a"))


## The ring light, reflected in the middle of both pupils.
func _ring_light(girl: Puppet) -> void:
	for eye in girl.eyes:
		var white := StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var hoop := Felt.hoop(eye.radius * 0.26, eye.radius * 0.33)
		hoop.rings = 48
		Felt.add(eye._pupil, hoop, white, Vector3(0, 0, -eye.radius * 0.45), Vector3.ONE, Vector3(90, 0, 0))


func _iced_coffee(parent: Node3D, at: Vector3) -> Node3D:
	var cup := _place(parent, Node3D.new(), at, Vector3(0, 0, -6), 0.8)
	Felt.add(cup, Felt.tube(0.040, 0.054, 0.13), Felt.material(Color("a8683f"), false))
	Felt.add(cup, Felt.tube(0.054, 0.056, 0.035), Felt.material(Color("f0d9b8"), false), Vector3(0, 0.08, 0))
	Felt.add(cup, Felt.tube(0.061, 0.061, 0.014), Felt.shiny(Color("fffaf2"), 0.3), Vector3(0, 0.103, 0))
	Felt.add(cup, Felt.tube(0.007, 0.007, 0.14), Felt.shiny(PINK, 0.4), Vector3(0.012, 0.165, 0), Vector3.ONE, Vector3(0, 0, -12))
	for i in 3: # Ice, against the side facing out.
		Felt.add(cup, Felt.box(Vector3.ONE * 0.026), Felt.shiny(Color("e8d3bd"), 0.15), Vector3((i - 1) * 0.026, 0.028 - 0.014 * (i % 2), -0.041 + 0.006 * absf(i - 1)), Vector3.ONE, Vector3(20 * i, 30, 15 * i))
	return cup


## Her arms are this long. Pepita has never been afraid of anything.
func _renata(shot: Shot) -> void:
	var room := shot.room
	shot.from = Vector3(0.14, 1.42, -1.62)
	shot.at = Vector3(-0.03, 1.25, -0.20)
	shot.roll = deg_to_rad(-6)
	shot.fov = 46.0
	shot.focus = Vector3(0, 1.33, -0.38) # Between the two of them.
	shot.lens = 0.006
	_air(room, Color("ffe3c8"), 0.42, Color("f3c98b"))
	_sun(room, Vector3(-35, 150, 0), Color("ffd9a6"), 0.5)
	_bulb(room, shot.from + Vector3(0.25, 0.35, 0.0), Color("fff1e2"), 0.75, 4.0, true)
	_kitchen(room)

	var girl := _sit(shot, Renata.new()) as Renata
	girl.crying = true
	girl.smile = 1.0
	girl.look_at_point(shot.from)
	girl.hold = {"head": Vector3(-0.08, 0.04, 0.06), "brow-1": Vector3(0, 0, -0.1), "brow1": Vector3(0, 0, 0.1)}
	for side: int in [-1, 1]: # Out where the phone can see them.
		girl.shift("tear%d_1" % side, Vector3(0.036 * side, -0.005, -0.085))
	shot.move = func(_t: float) -> void:
		for side: int in [-1, 1]: # Big enough to see on a small screen.
			girl.skeleton.set_bone_pose_scale(girl.skeleton.find_bone("tear%d_1" % side), Vector3(1.6, 1.0, 1.4))
	var friend := Pepita.new()
	girl.add_child(friend)
	friend.position = girl.perch() + Vector3(0, -0.055, 0.03)
	friend.posing = true
	_round_eyes(friend)
	friend.hold = {"leg-1_1": Vector3(1.35, 0.3, 0), "leg1_1": Vector3(1.35, -0.3, 0), "arm-1_1": Vector3(0, 0, -1.9), "arm1_1": Vector3(0, 0, 1.9), "chest": Vector3(0.22, 0, 0), "head": Vector3(-0.12, 0.08, 0)}
	friend.look_at_point(shot.from)
	# Her own fingertip, over one corner of the lens.
	var finger := _place(room, Node3D.new(), _before_lens(shot, Vector2(1.06, -1.06), 0.20), Vector3(-30, 0, 42))
	Felt.add(finger, Felt.pill(0.036, 0.14), Felt.material(BirthdayGirl.BONE_WHITE.lerp(Color("c23a5e"), 0.22), false))

	_heart(shot.stickers, Vector2(-0.66, 0.62), 0.12, 12)
	_heart(shot.stickers, Vector2(0.72, 0.44), 0.09, -14)
	_cupcake_sticker(shot.stickers, Vector2(-0.68, -0.56), 0.15, 8)


## Gingham walls and shelves of cupcakes.
func _kitchen(room: Node3D) -> void:
	Felt.add(room, Felt.box(Vector3(9, 6, 0.1)), Felt.patterned(Felt.Pattern.GINGHAM, Color("eec98a"), Color("4fa398"), 3.2), Vector3(0, 2, 2.2))
	Felt.add(room, Felt.box(Vector3(9, 0.1, 9)), Felt.material(Color("c98a5a"), false), Vector3(0, -0.05, 0))
	var facing := Vector3(0, 180, 0)
	var wood := Felt.material(Color("a9603a"))
	for y: float in [1.28, 1.98]:
		Felt.add(room, Felt.box(Vector3(5.0, 0.07, 0.5)), wood, Vector3(0, y, 1.92))
	for i in 5: # Cupcakes everywhere.
		_place(room, Decor.make(&"cupcakes", i), Vector3(1.7 - i * 0.85, 1.32, 1.85), facing, 1.05)
	for i in 4:
		_place(room, Decor.make([&"teacups", &"pan_dulce", &"candy_jar", &"vase"][i], i), Vector3(1.5 - i * 0.95, 2.02, 1.88), facing, 1.1)
	_bulb(room, Vector3(0.8, 1.9, 1.0), Color("ffc27a"), 0.7, 3.0)


# The other girls' posts.

## A plain phone photo: where from, at what, how wide, and how crooked.
func _snap(shot: Shot, from: Vector3, at: Vector3, fov: float, roll: float, focus: Vector3, lens: float) -> void:
	shot.size = 1200
	shot.from = from
	shot.at = at
	shot.fov = fov
	shot.roll = deg_to_rad(roll)
	shot.focus = focus
	shot.lens = lens


## Keeps something upright in a hand, wherever the pose puts it.
func _hold(girl: Puppet, bone_name: String, thing: Node3D, offset: Vector3) -> void:
	var hand := girl.skeleton.get_bone_global_pose(girl.skeleton.find_bone(bone_name))
	thing.position = girl.transform * girl.skeleton.transform * hand * Vector3(0, -0.075, -0.012) + offset


## How far up is up? This far. Her own feet, seen from where she lives.
func _brigida_feet(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(0.06, 5.0, -0.72), Vector3(0.02, 0.0, -0.34), 34.0, 186, Vector3(0, 1.0, -0.2), 0.014)
	_air(room, Color("cfe2ff"), 0.55, Color("8fbf6a"))
	_sun(room, Vector3(-62, -150, 0), Color("fff0cf"), 1.05)
	Felt.add(room, Felt.box(Vector3(9, 0.1, 9)), Felt.patterned(Felt.Pattern.DOTS, Color("6fa84f"), Color("86bd5c"), 3.0), Vector3(0, -0.05, 0))
	var girl := _sit(shot, Brigida.new()) as Brigida
	girl._spring_limit = 0.0
	for i in range(1, 5):
		girl.shift("neck%d" % i, Vector3(0, 0.95, 0))
	for side: int in [-1, 1]:
		girl.hold["front%d_1" % side] = Vector3(0.75, 0, 0.35 * side)
		girl.hold["front%d_2" % side] = Vector3(-0.6, 0, -0.3 * side)
	for cloud: Array in [[Vector3(0.62, 2.6, -0.78), 0.20], [Vector3(-0.66, 2.3, -0.20), 0.24], [Vector3(-0.46, 3.3, -0.92), 0.09], [Vector3(0.66, 1.9, 0.42), 0.22], [Vector3(0.30, 3.2, -0.40), 0.06]]:
		var puff := _place(room, Node3D.new(), cloud[0], Vector3(-90, 0, 0))
		_cloud(puff, Vector3.ZERO, cloud[1])
	_daisy_flower(room, Vector3(0.44, 0.0, -0.62), 1.5)


## A small flower growing straight up.
func _daisy_flower(parent: Node3D, at: Vector3, size: float) -> void:
	var flower := _place(parent, Node3D.new(), at, Vector3.ZERO, size)
	Felt.add(flower, Felt.pill(0.008, 0.10), Felt.material(Color("3f7a3a"), false), Vector3(0, 0.04, 0))
	for i in 7:
		var petal := Felt.add(flower, Felt.leaf(0.032, 0.095, 0.01), Felt.material(Color("fff8ee"), false), Vector3(0, 0.10, 0))
		petal.basis = Basis(Vector3.UP, TAU * i / 7.0) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI / 2)
	Felt.add(flower, _round(0.034), Felt.material(GOLD, false), Vector3(0, 0.108, 0), Vector3(1, 0.5, 1))


## Nine vases, dead straight, very elegant. There were nine flowers.
func _brigida_table(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(-0.78, 1.50, -1.62), Vector3(0.30, 1.13, 0.0), 56.0, -3, Vector3(0.05, 1.2, -0.05), 0.010)
	_air(room, Color("ffe1cf"), 0.40, Color("6d4a78"))
	_sun(room, Vector3(-38, 150, 0), Color("ffe0b8"), 0.65)
	_bulb(room, shot.from + Vector3(0.2, 0.5, 0.1), Color("fff1e2"), 0.9, 5.0, true)
	Felt.add(room, Felt.box(Vector3(12, 6, 0.1)), Felt.patterned(Felt.Pattern.FLORAL, Color("a9678f"), Color("c98aa8"), 3.0), Vector3(0, 2, 1.9))
	Felt.add(room, Felt.box(Vector3(12, 0.1, 9)), Felt.material(Color("7c4a3c"), false), Vector3(0, -0.05, 0))
	_place(room, HallThings.make(&"window"), Vector3(1.75, 1.45, 1.8), Vector3(0, 180, 0), 1.0)
	var linen := Felt.material(Color("fff3df"), false)
	Felt.add(room, Felt.box(Vector3(2.5, 0.05, 0.75)), linen, Vector3(1.02, 0.80, 0))
	Felt.add(room, Felt.box(Vector3(2.44, 0.55, 0.69)), linen, Vector3(1.02, 0.52, 0))
	Felt.add(room, Felt.box(Vector3(2.5, 0.006, 0.26)), Felt.patterned(Felt.Pattern.GINGHAM, Color("e9b7c8"), Color("f7dbe2"), 16.0), Vector3(1.02, 0.829, 0))
	var vase := Felt.lathe([Vector2(0.028, 0.165), Vector2(0.040, 0.170), Vector2(0.030, 0.135), Vector2(0.058, 0.075), Vector2(0.050, 0.02), Vector2(0.036, 0.0)], 0, 0.0, 40)
	for i in 9:
		var at := Vector3(0.02 + i * 0.235, 0.832, 0)
		Felt.add(room, vase, Felt.material(Color("3f9aa6") if i % 2 else Color("e0638b"), false), at)
		Felt.add(room, Felt.tube(0.027, 0.027, 0.01), Felt.material(Color("3a2036"), false), at + Vector3(0, 0.162, 0))
	var last := _place(room, Node3D.new(), Vector3(0.02, 1.0, 0), Vector3(0, 0, 5))
	Felt.add(last, Felt.pill(0.008, 0.22), Felt.material(Color("4f8a4c"), false), Vector3(0, 0.05, 0))
	_marigold(last, Vector3(0, 0.17, 0), 0.72, Color("ffad10"), 0)
	(last.get_child(-1) as Node3D).rotation_degrees = Vector3(-38, 0, 0)

	var girl := _sit(shot, Brigida.new()) as Brigida
	girl._spring_limit = 0.0
	girl.position = Vector3(-0.60, 0.0, 0.03)
	girl.rotation.y = -PI / 2
	girl.sleepy = 0.26
	girl.mouth = 0.75
	girl.hold = {"head": Vector3(0.10, 0.62, 0), "neck5": Vector3(0, 0.15, 0)}
	girl.look_at_point(Vector3(0.05, 1.15, -0.1))


## She held still for eleven minutes to get this.
func _brigida_stars(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(0.34, 2.14, -1.62), Vector3(0.0, 1.55, -0.46), 32.0, 5, Vector3(0.05, 1.63, -0.58), 0.008)
	_air(room, Color("8f9bea"), 0.55, Color("1b2150"))
	_sun(room, Vector3(-35, 165, 0), Color("a9c0ff"), 0.6)
	_bulb(room, shot.from + Vector3(0.1, 0.5, 0.0), Color("ffe6c4"), 1.0, 4.0)
	var sky := QuadMesh.new()
	sky.size = Vector2(26, 26)
	var back := Felt.add(room, sky, _flat(Color("141a47"), Color("2d2f78"), Color("6b4a9c")))
	back.look_at_from_position(shot.from + (shot.at - shot.from).normalized() * 13.0, shot.from, Vector3.UP, true)
	var random := RandomNumberGenerator.new()
	random.seed = 9
	for i in 26:
		var spot := Vector2(-0.95 + (i % 6) * 0.38, 0.92 - (i / 6) * 0.42) + Vector2(random.randf_range(-0.13, 0.13), random.randf_range(-0.14, 0.14))
		var away := random.randf_range(3.2, 6.5)
		_star(room, _before_lens(shot, spot, away), random.randf_range(0.10, 0.17) * away / 4.0, shot.from, random.randf_range(-25, 25), i % 4 == 0)
	var girl := _sit(shot, Brigida.new()) as Brigida
	girl._spring_limit = 0.0
	girl.sleepy = 0.22
	girl.hold = {"neck5": Vector3(0.05, 0, 0), "head": Vector3(0.12, 0, 0)}
	for i in 2: # The cookie. Both eyes on it.
		girl.eyes[i].target = Vector3(0, 1.72, -0.72)
	var cookie := _place(girl.holder_at_origin("head"), Node3D.new(), Vector3(0.0, 1.612, -0.660), Vector3(-14, 0, 0), 0.75)
	Felt.add(cookie, Cutout.extrude(Cutout.circle(0.076, 60, 9, 0.002), 0.022), Felt.material(Color("d99a52"), false))
	for i in 7:
		var way := Vector2.from_angle(i * 2.4) * (0.014 + 0.007 * i)
		Felt.add(cookie, _round(0.013), Felt.material(Color("5a2f22"), false), Vector3(way.x, 0.025, way.y), Vector3(1, 0.7, 1))


## A felt star on a thread, turned to the phone.
func _star(room: Node3D, at: Vector3, size: float, toward: Vector3, turn: float, big: bool) -> void:
	var outline := PackedVector2Array()
	for i in 10:
		outline.append(Vector2.from_angle(TAU * i / 10.0 - PI / 2) * size * (0.48 if i % 2 else 1.0))
	var star := _place(room, Node3D.new(), at)
	star.basis = Basis.looking_at(toward - at, Vector3.UP, true) * Basis(Vector3.BACK, deg_to_rad(turn)) * Basis(Vector3.RIGHT, PI / 2)
	var felt := StandardMaterial3D.new()
	felt.albedo_color = Color("ffd45e") if big else Color("fff0b8")
	felt.emission_enabled = true
	felt.emission = felt.albedo_color
	felt.emission_energy_multiplier = 0.55
	Felt.add(star, Cutout.extrude(outline, size * 0.22), felt)
	Felt.add(room, Felt.tube(0.0025, 0.0025, 5.0), Felt.material(Color("8d8fc9"), false), at + Vector3(0, 2.5 + size * 0.8, 0))


## Perfect. Symmetrical. Who touched the chair.
func _valentina_chairs(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(0, 1.45, -3.05), Vector3(0, 0.70, 0.0), 47.0, 0, Vector3(0, 0.6, -0.7), 0.008)
	_air(room, Color("ffe6ee"), 0.45, Color("2e7f86"))
	_sun(room, Vector3(-48, 180, 0), Color("fff0dc"), 0.75)
	_bulb(room, Vector3(0, 2.2, -1.6), Color("fff1e2"), 1.1, 5.0, true)
	Felt.add(room, Felt.box(Vector3(9, 6, 0.1)), Felt.patterned(Felt.Pattern.DOTS, Color("2e7f86"), Color("4a9aa0"), 4.0), Vector3(0, 2, 2.0))
	Felt.add(room, Felt.box(Vector3(9, 0.1, 9)), Felt.material(Color("e8c4a0"), false), Vector3(0, -0.05, 0))
	_place(room, HallThings.make(&"long_table"), Vector3(0, 0, 0.1), Vector3(0, 90, 0))
	var facing := Vector3(0, 180, 0)
	_place(room, Decor.make(&"cupcakes", 0), Vector3(0, 0.52, 0.1), facing)
	for side: int in [-1, 1]:
		_place(room, Decor.make(&"candy_jar", 0), Vector3(0.0, 0.52, 0.1 + 0.68 * side), facing, 0.62)
		_place(room, Decor.make(&"balloons", 0), Vector3(1.35 * side, 0, 1.5), Vector3(0, 180, 0), 1.1).scale.x *= side
		_place(room, Decor.make(&"paper_fans", 0), Vector3(0.85 * side, 1.68, 1.92), facing, 0.9).scale.x *= side
		for i in 3:
			var chair := _place(room, HallThings.make(&"chair"), Vector3(0.72 * side, 0, -0.62 + i * 0.66), Vector3(0, -90 * side, 0))
			if side < 0 and i == 0:
				chair.rotation_degrees.y += 52
				chair.position += Vector3(-0.03, 0, -0.06)
	_jam(room, Vector3(-0.22, 0.415, -1.005), 1.7)
	_jam(room, Vector3(-0.02, 0.395, -1.005), 1.3)


## Three small sticky toes.
func _jam(parent: Node3D, at: Vector3, size: float) -> void:
	var jam := Felt.shiny(Color("c4123f"), 0.12)
	var hand := _place(parent, Node3D.new(), at, Vector3(0, 0, -14), size)
	hand.scale.z *= 0.35 # Pressed flat into the cloth.
	Felt.add(hand, _round(0.036), jam, Vector3.ZERO, Vector3(1.05, 0.9, 0.35))
	for i in 3:
		Felt.add(hand, Felt.pill(0.013, 0.052), jam, Vector3((i - 1) * 0.031, 0.040 - 0.008 * absf(i - 1), 0), Vector3(1, 1, 0.5), Vector3(0, 0, -(i - 1) * 24))
	Felt.add(hand, Felt.pill(0.008, 0.042), jam, Vector3(-0.006, -0.040, 0), Vector3(1, 1, 0.6), Vector3(0, 0, 14))


## Coffee six. Five were for the sixth.
func _valentina_coffee(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(0.10, 1.12, -1.62), Vector3(-0.02, 0.99, 0), 38.0, -4, Vector3(0, 1.12, -0.28), 0.014)
	_air(room, Color("ffe4d2"), 0.42, Color("e2a85f"))
	_sun(room, Vector3(-40, 150, 0), Color("ffe0b0"), 0.6)
	_bulb(room, shot.from + Vector3(0.2, 0.4, -0.1), Color("fff1e2"), 0.95, 4.0, true)
	Felt.add(room, Felt.box(Vector3(9, 6, 0.1)), Felt.patterned(Felt.Pattern.GINGHAM, Color("e3a75c"), Color("efc078"), 3.0), Vector3(0, 2, 1.6))
	Felt.add(room, Felt.box(Vector3(4, 0.06, 0.6)), Felt.material(Color("7c4a3c")), Vector3(0, 0.90, 0.85))
	for i in 5: # Three, then two. Lids off, rinsed, aligned.
		var row := 0 if i < 3 else 1
		var x: float = [0.0, 1.0, 2.0, 0.5, 1.5][i]
		_empty_cup(room, Vector3(0.70 - x * 0.155, 0.93 + row * 0.165, 0.75))
	var girl := _sit(shot, Valentina.new()) as Valentina
	girl.composed = true
	girl.position = Vector3(0.02, 0, 0)
	girl.hold = {"arm-1_1": Vector3(1.45, 0, -0.22), "arm-1_2": Vector3(1.05, 0, 0.0), "head": Vector3(0, 0.05, 0.08), "arm1_1": Vector3(0.3, 0, 0.2), "arm1_2": Vector3(1.2, 0, -0.3)}
	girl.eyes[0].target = shot.from
	girl.eyes[1].target = shot.from
	var cup := _iced_coffee(room, Vector3.ZERO)
	shot.move = func(_t: float) -> void:
		_hold(girl, "arm-1_3", cup, Vector3(0, 0.03, -0.03))


func _empty_cup(parent: Node3D, at: Vector3) -> void:
	var cup := _place(parent, Node3D.new(), at)
	Felt.add(cup, Felt.lathe([Vector2(0.058, 0.155), Vector2(0.066, 0.165), Vector2(0.066, 0.150), Vector2(0.050, 0.0)], 0, 0.0, 40), Felt.material(Color("fff3e2"), false))
	Felt.add(cup, Felt.tube(0.060, 0.060, 0.004), Felt.material(Color("7a4a30"), false), Vector3(0, 0.15, 0))
	Felt.add(cup, Felt.tube(0.0590, 0.0640, 0.045), Felt.material(PINK, false), Vector3(0, 0.075, 0))


## Somebody else took this one. She has asked them to delete it twice.
func _valentina_laugh(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(0.30, 1.02, -1.62), Vector3(-0.02, 0.93, -0.05), 40.0, 14, Vector3(0, 1.0, -0.30), 0.008)
	shot.shake = 0.008
	_air(room, Color("ffe4d2"), 0.42, Color("7ab8b2"))
	_sun(room, Vector3(-40, 150, 0), Color("ffe0b0"), 0.6)
	_bulb(room, shot.from + Vector3(0.1, 0.3, -0.1), Color("fff1e2"), 1.05, 4.0, true)
	Felt.add(room, Felt.box(Vector3(9, 6, 0.1)), Felt.patterned(Felt.Pattern.GINGHAM, Color("6fb0ac"), Color("8fc9c0"), 3.0), Vector3(0, 2, 1.8))
	_place(room, Decor.make(&"fairy_lights", 0), Vector3(0.3, 1.75, 1.7), Vector3(0, 180, 0), 1.1)
	var girl := _sit(shot, Valentina.new()) as Valentina
	girl.composed = true
	girl.mouth = 0.55
	girl.hold = {"chest": Vector3(0.05, 0, 0.05), "neck1": Vector3(0.05, 0, 0.08), "head": Vector3(0.05, -0.15, 0.14),
		"arm-1_1": Vector3(0.9, 0, -0.9), "arm-1_2": Vector3(1.3, 0, 0), "arm1_1": Vector3(0.6, 0, 0.3), "arm1_2": Vector3(1.9, 0, -0.5),
		"crest0": Vector3(0.3, 0, 0.35), "crest1": Vector3(-0.3, 0, -0.30), "crest2": Vector3(-0.25, 0, 0.22), "crest3": Vector3(0.35, 0, 0.30), "crest4": Vector3(-0.2, 0, -0.45)}
	_laughing(girl, Color("2b6f7c"))
	girl.look_at_point(shot.from + Vector3(0, 1.2, 0))
	_spill(girl)
	var cup := _iced_coffee(room, Vector3.ZERO)
	cup.rotation_degrees = Vector3(-20, 0, 74)
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var feathers: Array[Node3D] = []
	var homes: Array[Vector3] = []
	var shades: Array[Color] = [Valentina.MAGENTA, Valentina.MANGO, Valentina.ORANGE]
	var spots: Array[Vector2] = [Vector2(-0.82, 0.62), Vector2(-0.62, -0.15), Vector2(0.80, 0.74), Vector2(0.86, 0.08), Vector2(-0.88, -0.66), Vector2(0.62, -0.72), Vector2(-0.30, 0.88), Vector2(0.45, 0.90)]
	for i in spots.size():
		homes.append(_before_lens(shot, spots[i], random.randf_range(1.15, 1.7)))
		feathers.append(_place(room, Valentina.loose_feather(shades[i % 3], 0.17), homes[i], Vector3(random.randf_range(-30, 30), random.randf_range(-40, 40), random.randf_range(0, 360))))
	shot.move = func(t: float) -> void:
		_hold(girl, "arm-1_3", cup, Vector3(0.02, 0.02, -0.03))
		for i in feathers.size():
			feathers[i].position = homes[i] + Vector3(0.01 * (i % 3 - 1), -0.03, 0) * t


## Cheeks pushed up by a grin, until only the tops of the eyes show.
func _laughing(girl: Puppet, color: Color) -> void:
	for eye in girl.eyes:
		var cheek := _round(eye.radius * 1.12)
		cheek.is_hemisphere = true
		cheek.height = eye.radius * 1.12
		Felt.add(eye, cheek, Felt.material(color, false), Vector3.ZERO, Vector3.ONE, Vector3(172, 0, 0))


## Coffee soaked into the wool of her chest, running down from her chin.
func _spill(girl: Valentina) -> void:
	const WIDE := 256
	var splash: Array[Vector3] = [Vector3(128, 168, 52), Vector3(88, 150, 34), Vector3(172, 148, 36), Vector3(112, 108, 22), Vector3(152, 104, 17),
		Vector3(112, 74, 15), Vector3(152, 78, 12), Vector3(113, 44, 17), Vector3(58, 196, 11), Vector3(206, 192, 9), Vector3(196, 84, 8)]
	var stain := Image.create_empty(WIDE, WIDE, true, Image.FORMAT_RGBA8)
	for y in WIDE:
		for x in WIDE:
			var pull := 0.0
			for drop in splash:
				pull += pow(drop.z / maxf(Vector2(x - drop.x, y - drop.y).length(), 1.0), 4.0)
			# Coffee dries darkest around the edge.
			var rim := 1.0 - smoothstep(1.0, 2.6, pull)
			stain.set_pixel(x, y, Color(Color("8a5530").lerp(Color("4c2814"), rim), smoothstep(0.75, 1.05, pull) * 0.93))
	stain.generate_mipmaps()
	var wet := Decal.new()
	wet.texture_albedo = ImageTexture.create_from_image(stain)
	wet.size = Vector3(0.27, 0.40, 0.34)
	wet.upper_fade = 0.01
	wet.lower_fade = 0.01
	_place(girl.holder_at_origin("chest"), wet, Vector3(0, 0.665, -0.36), Vector3(-90, 0, 0))


## One cupcake standing at the origin. A bite takes the side facing -Z.
func _cupcake(parent: Node3D, at: Vector3, color: Color, bitten := false) -> void:
	var cake := _place(parent, Node3D.new(), at)
	Felt.add(cake, Felt.lathe([Vector2(0.060, 0.070), Vector2(0.042, 0.0)], 18, 0.003, 90), Felt.material(Color("ffd27a") if color.g < 0.7 else Color("f47fa4"), false))
	Felt.add(cake, Felt.lathe([Vector2(0.0, 0.118), Vector2(0.030, 0.112), Vector2(0.050, 0.092), Vector2(0.058, 0.066)], 0, 0.0, 40), Felt.material(Color("e7b066"), false))
	var swirl: Array[Vector2] = []
	for i in 41: # Three soft rolls, each smaller than the last.
		var t := i / 40.0
		swirl.append(Vector2(lerpf(0.004, 0.066, pow(t, 0.75)) + 0.006 * absf(sin(t * PI * 3.0)) * minf(t * 6.0, 1.0), lerpf(0.158, 0.062, t)))
	var icing := Felt.lathe(swirl, 0, 0.0, 72)
	if bitten:
		icing = _bite(icing, Vector3(0.012, 0.128, -0.066), 0.046)
	Felt.add(cake, icing, Felt.material(color, false))
	Felt.add(cake, _round(0.015), Felt.material(Color("e8284f"), false), Vector3(0, 0.163, 0))


## Presses a round dent into a mesh, as a small and guilty mouth would.
func _bite(mesh: ArrayMesh, middle: Vector3, radius: float) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var off := points[i] - middle
		if off.length() < radius: # Slide back until it is out of the mouth.
			points[i].z = middle.z + sqrt(radius * radius - off.x * off.x - off.y * off.y)
	arrays[Mesh.ARRAY_VERTEX] = points
	var pressed := ArrayMesh.new()
	pressed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var tool := SurfaceTool.new()
	tool.create_from(pressed, 0)
	tool.generate_normals()
	return tool.commit()


## 48 cupcakes for the party. All of them are fine. Do not count.
func _renata_cupcakes(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(0.10, 1.60, -1.90), Vector3(0.0, 1.11, -0.50), 37.0, 4, Vector3(0, 1.12, -0.72), 0.006)
	_air(room, Color("ffe3c8"), 0.42, Color("f3c98b"))
	_sun(room, Vector3(-35, 150, 0), Color("ffd9a6"), 0.5)
	_bulb(room, shot.from + Vector3(0.25, 0.45, 0.0), Color("fff1e2"), 0.85, 4.0, true)
	_kitchen(room)
	Felt.add(room, Felt.box(Vector3(3.2, 0.06, 1.25)), Felt.patterned(Felt.Pattern.GINGHAM, Color("fff3df"), Color("f3b3c0"), 9.0), Vector3(0, 1.0, -0.87))
	var icings: Array[Color] = [Color("ff8fb8"), Color("fff0d0"), Color("8fdcc8")]
	for row in 6:
		for i in 9:
			var at := Vector3((i - 4 + 0.5 * (row % 2)) * 0.165, 1.03, -1.18 + row * 0.145)
			_cupcake(room, at, icings[(row + i) % 3], row == 0 and i == 4)
	var girl := _sit(shot, Renata.new()) as Renata
	girl.position = Vector3(0, -0.02, 0.20)
	girl.smile = -0.6
	girl.look_at_point(Vector3(2.4, 1.7, -1.6)) # Anywhere but the cupcake.


## She got here early. She waited for somebody to need her.
func _renata_door(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(-0.75, 0.60, -5.0), Vector3(0.40, 1.36, 0.0), 47.0, -3, Vector3(1.0, 0.5, -1.2), 0.008)
	_air(room, Color("9aa3e0"), 0.42, Color("3c3f7c"))
	_sun(room, Vector3(-40, 200, 0), Color("aab6ff"), 0.45)
	var wall := Felt.material(Color("7680b8"), false)
	for side: int in [-1, 1]:
		Felt.add(room, Felt.box(Vector3(4, 7, 0.2)), wall, Vector3(2.75 * side, 3.0, 0))
	Felt.add(room, Felt.box(Vector3(1.6, 3, 0.2)), wall, Vector3(0, 4.3, 0))
	Felt.add(room, Felt.box(Vector3(12, 0.1, 6)), Felt.patterned(Felt.Pattern.GINGHAM, Color("8a86ad"), Color("a29cc0"), 1.6), Vector3(0, -0.05, -2.9))
	Felt.add(room, Felt.box(Vector3(5, 0.1, 4)), Felt.material(Color("d98c4e"), false), Vector3(0, -0.05, 2.1))
	Felt.add(room, Felt.box(Vector3(6, 6, 0.1)), Felt.patterned(Felt.Pattern.DOTS, Color("ffc56b"), Color("ffdc98"), 4.0), Vector3(0, 2.5, 3.2))
	_place(room, Decor.make(&"fairy_lights", 0), Vector3(0, 2.3, 3.1), Vector3(0, 180, 0), 1.2)
	_place(room, HallThings.make(&"lamp"), Vector3(-0.10, 0, 2.3), Vector3.ZERO, 1.1)
	_bulb(room, Vector3(0.1, 1.9, 1.4), Color("ffb45a"), 3.2, 6.0, true)
	_bulb(room, shot.from + Vector3(0, 1.2, 0), Color("cdd2ff"), 0.6, 6.0)
	# The frame, with a fan of felt over the top.
	var trim := Felt.material(Color("ffe9c4"), false)
	for side: int in [-1, 1]:
		Felt.add(room, Felt.box(Vector3(0.20, 2.9, 0.30)), trim, Vector3(0.84 * side, 1.4, -0.05))
		for i in 5:
			Felt.add(room, _round(0.055), Felt.material(GOLD, false), Vector3(0.84 * side, 0.4 + i * 0.52, -0.205), Vector3(1, 1, 0.5))
	Felt.add(room, Felt.box(Vector3(2.1, 0.22, 0.34)), trim, Vector3(0, 2.90, -0.05))
	for i in 7:
		var angle := (i - 3) * 27.0
		Felt.add(room, Felt.leaf(0.17, 0.62, 0.06), Felt.material([Color("e0447f"), GOLD, Color("3f9aa6")][i % 3], false), Vector3(0, 3.0, -0.14), Vector3.ONE, Vector3(0, 90, 0)).basis = Basis(Vector3.BACK, deg_to_rad(-angle)) * Basis(Vector3.UP, PI / 2)
	# One enormous leaf, swung open toward us. Its knob is far too high up.
	var leaf := _place(room, Node3D.new(), Vector3(0.80, 0, -0.24), Vector3(0, -128, 0))
	Felt.add(leaf, Felt.box(Vector3(1.46, 2.76, 0.10)), Felt.material(Color("b23b5e")), Vector3(-0.73, 1.40, 0))
	for y: float in [0.55, 1.40, 2.25]:
		for face: int in [-1, 1]:
			Felt.add(leaf, Felt.box(Vector3(1.05, 0.62, 0.03)), Felt.material(Color("d4587a"), false), Vector3(-0.73, y, 0.055 * face))
			Felt.add(leaf, _round(0.09), Felt.material(GOLD, false), Vector3(-0.73, y, 0.075 * face), Vector3(1, 1, 0.5))
	for face: int in [-1, 1]:
		Felt.add(leaf, _round(0.075), Felt.shiny(GOLD, 0.25), Vector3(-1.34, 1.83, 0.10 * face))
	_step_stool(room, Vector3(1.12, 0, -1.55), Vector3(0, 14, 0), 1.5)
	_bulb(room, Vector3(0.7, 1.3, -2.3), Color("ffd9a0"), 0.9, 2.2)


## Two boards and four legs. Exactly the height of a little sister.
func _step_stool(room: Node3D, at: Vector3, angles: Vector3, size: float) -> void:
	var stool := _place(room, Node3D.new(), at, angles, size)
	var wood := Felt.material(Color("f2b33d"))
	Felt.add(stool, Felt.box(Vector3(0.34, 0.045, 0.22)), wood, Vector3(0, 0.215, 0))
	Felt.add(stool, Felt.box(Vector3(0.30, 0.035, 0.03)), wood, Vector3(0, 0.10, 0))
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			Felt.add(stool, Felt.box(Vector3(0.04, 0.20, 0.04)), wood, Vector3(0.13 * x, 0.10, 0.075 * z), Vector3.ONE, Vector3(-6 * z, 0, 6 * x))
	# Worn pale where the same small feet always go.
	for x: int in [-1, 1]:
		Felt.add(stool, _round(0.045), Felt.material(Color("fbe0a0"), false), Vector3(0.065 * x, 0.236, 0.0), Vector3(0.8, 0.12, 1.2))


## Her cousins invited Pepita to a spa. She gives it five stars.
func _renata_cousins(shot: Shot) -> void:
	var room := shot.room
	_snap(shot, Vector3(0.08, 1.88, -0.80), Vector3(0.0, 1.05, 0.02), 34.0, -5, Vector3(0, 1.14, 0.08), 0.006)
	_air(room, Color("ffe3c8"), 0.45, Color("f3c98b"))
	_sun(room, Vector3(-48, 150, 0), Color("ffd9a6"), 0.6)
	_bulb(room, shot.from + Vector3(0.35, 0.25, 0.0), Color("fff1e2"), 0.8, 4.0, true)
	_kitchen(room)
	Felt.add(room, Felt.box(Vector3(3.6, 0.06, 2.0)), Felt.patterned(Felt.Pattern.GINGHAM, Color("e88a9c"), Color("fbe0d8"), 7.0), Vector3(0, 0.95, 0.3))
	Felt.add(room, Felt.lathe([Vector2(0.0, 0.016), Vector2(0.25, 0.018), Vector2(0.36, 0.045), Vector2(0.37, 0.038), Vector2(0.26, 0.0), Vector2(0.0, 0.0)], 0, 0.0, 96), Felt.shiny(Color("5fb7b4"), 0.35), Vector3(0, 0.98, 0))
	var friend := _sit(shot, Pepita.new()) as Pepita
	friend.position = Vector3(0.0, 1.055, -0.20)
	friend.rotation.x = deg_to_rad(68)
	friend.mouth = 0.55
	friend.hold = {"head": Vector3(-0.26, 0.0, 0.14), "arm-1_1": Vector3(0, 0, -2.3), "arm1_1": Vector3(0, 0, 2.3)}
	friend.look_at_point(shot.from)
	var warm := _place(friend, Node3D.new(), Vector3(0, 0.074, 0.004))
	Felt.add(warm, _wrap(0.210, 0.102), Felt.patterned(Felt.Pattern.DOTS, Color("f6dda6"), Color("d9a05c"), 17.0))
	# Cut sides up and toward the phone, plumped behind her like pillows.
	for wedge: Array in [[Vector3(0.0, 1.04, 0.245), Vector3(48, 0, 0), 0.15], [Vector3(0.20, 1.02, 0.15), Vector3(55, 0, -38), 0.115], [Vector3(-0.20, 1.02, 0.15), Vector3(55, 0, 38), 0.115], [Vector3(0.24, 1.01, -0.06), Vector3(68, 0, -78), 0.10], [Vector3(-0.24, 1.01, -0.06), Vector3(68, 0, 78), 0.10]]:
		_lime(room, wedge[0], wedge[1], wedge[2])
	_place(room, Decor.make(&"candles", 1), Vector3(0.52, 0.98, 0.38), Vector3(0, 180, 0), 0.7)
	_place(room, Decor.make(&"vase", 0), Vector3(-0.55, 0.98, 0.42), Vector3(0, 180, 0), 0.6)


## A tortilla rolled around the Y axis, its loose edge lapping in front and its
## bottom tucked under.
func _wrap(half: float, girth: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 28
	const STEPS := 72
	for face in 2: # Outside, then inside.
		for row in ROWS + 1:
			var y := lerpf(-0.55, 0.55, row / float(ROWS))
			var tuck := clampf((-0.22 - y) / 0.33, 0.0, 1.0)
			var wide := (sqrt(1.0 - y * y) if y > 0.0 else 1.0) * PI * 1.22
			for i in STEPS + 1:
				var angle := lerpf(-wide, wide, i / float(STEPS))
				var out := girth * (1.0 + 0.055 * angle / PI) + 0.004 * sin(y * 14.0 + angle * 2.0) - 0.004 * face
				out *= sqrt(1.0 - tuck * tuck) * (1.0 + 0.05 * tuck * sin(angle * 9.0))
				tool.set_uv(Vector2(angle * girth, y * half))
				tool.add_vertex(Vector3(sin(angle + 0.5) * out, y * half, cos(angle + 0.5) * out))
		var first := face * (ROWS + 1) * (STEPS + 1)
		for row in ROWS:
			for i in STEPS:
				var k := first + row * (STEPS + 1) + i
				var up := k + STEPS + 1
				for corner: int in ([k, k + 1, up, up, k + 1, up + 1] if face else [k, up, k + 1, k + 1, up, up + 1]):
					tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


## A plump wedge of lime, its cut side toward -Z.
func _lime(parent: Node3D, at: Vector3, angles: Vector3, size: float) -> void:
	var lime := _place(parent, Node3D.new(), at, angles)
	var stand := _place(lime, Node3D.new(), Vector3.ZERO, Vector3(-90, 0, 0))
	for layer: Array in [[1.0, 0.0, 0.075, "5f9e3c"], [0.90, 0.004, 0.080, "f1f5cf"]]:
		var half := PackedVector2Array()
		for i in 33:
			half.append(Vector2.from_angle(PI * i / 32.0) * size * layer[0])
		Felt.add(stand, Cutout.extrude(half, layer[2]), Felt.material(Color(layer[3]), false), Vector3(0, layer[1], 0))
	for i in 4:
		var angle := (i + 0.5) / 4.0 * PI
		var middle := Vector2.from_angle(angle) * size * 0.46
		Felt.add(stand, _round(size * 0.30), Felt.material(Color("a9d65a"), false), Vector3(middle.x, 0.084, middle.y), Vector3(1.25, 0.12, 0.72), Vector3(0, -rad_to_deg(angle), 0))
