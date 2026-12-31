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

	for i in 90: # Let the pupils stop rattling.
		await process_frame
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


## A felt phone in a quilted case, seen from the back. No screen, no brand.
func _phone() -> Node3D:
	var phone := Node3D.new()
	Felt.add(phone, _slab(Vector2(0.13, 0.23), 0.05, 0.05), Felt.patterned(Felt.Pattern.GINGHAM, Color("fff0dc"), Color("7fd0c4"), 14.0))
	Cutout.sew(phone, _rounded(Vector2(0.13, 0.23), 0.05), 0.052, PINK, 0.018, Vector3(0.034, 0.008, 0.010))
	for z: float in [-0.155, -0.075]:
		Felt.button(phone, Vector3(-0.065, 0.055, z), Vector3.ZERO, 0.034, Color("4a2b45"))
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
	for eye in girl.eyes: # Round enough for a close-up.
		for part: MeshInstance3D in eye.get_children():
			if part.mesh is SphereMesh:
				part.mesh.radial_segments = 64
				part.mesh.rings = 32


# The girls.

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
		girl.turn("tail1", Vector3(-0.80, 0.80 + 0.05 * (t * 2.0 - 1.0), 0))
		girl.turn("tail2", Vector3(-0.42, 0.15, 0))
		girl.turn("tail3", Vector3(-0.22, 0, 0))
		girl.turn("tail4", Vector3(0.25, 0.3, 0))
		lamp.rotation_degrees = Vector3(0, 0, 27 + 1.6 * t)
	shot.move.call(0.5)
	_grab_ribbon(shot.room, girl, Vector3(-0.12, 1.24, 2.44))


## The last post of her stage: the same mirror, the tail on purpose.
func _estela_proud(shot: Shot) -> void:
	var girl := _mirror(shot)
	shot.size = 1200
	shot.lens = 0.009 # Nothing in this one is hiding, so keep the tail sharp.
	var lamp := _place(shot.room, HallThings.make(&"lamp"), Vector3(-1.02, 0.0, 1.0), Vector3(0, 0, 4))
	_bandage(lamp, Vector3(0, 0.46, 0))
	_bandage(lamp, Vector3(0, 0.74, 0))
	girl.turn("tail1", Vector3(-0.62, 1.25, 0))
	girl.turn("tail2", Vector3(-0.62, 0.45, 0))
	girl.turn("tail3", Vector3(-0.32, 0.10, 0))
	girl.turn("tail4", Vector3(0.05, 0, 0))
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
	# The game's nostrils have eight sides, which shows this close.
	var nose := girl.holder("head")
	for side: int in [-1, 1]:
		Felt.add(nose, _round(0.0168), Felt.material(Color("4c5f3f"), false), Vector3(0.05 * side, 0.09, -0.34))
	_place(girl.holder("leg_fr"), _phone(), Vector3(0.0, -0.335, -0.28), Vector3(180, 180, 0), 0.82)

	_bedroom(room)
	var facing := Vector3(0, 180, 0)
	_place(room, Decor.make(&"paper_fans", 1), Vector3(1.22, 1.0, 2.5), facing, 1.15)
	_bulb(room, Vector3(-1.0, 1.0, 0.9), Color("ffa850"), 1.3, 2.6)

	_bulb(room, shot.from + Vector3(0.25, 0.25, 0.1), Color("fff1e2"), 1.0, 5.0, true)

	_heart(shot.stickers, Vector2(0.71, -0.50), 0.13, -12)
	_daisy(shot.stickers, Vector2(0.52, -0.74), 0.09, 40)
	_daisy(shot.stickers, Vector2(-0.60, 0.79), 0.10, 10)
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
	shot.fov = 38.0
	shot.focus = Vector3(0, 1.0, -0.35)
	shot.lens = 0.02
	_bedroom(room)
	_bulb(room, shot.from + Vector3(0.3, 0.3, 0.1), Color("fff1e2"), 1.3, 6.0, true)

	# The game's gown on nobody: an unseen Estela, stood up straight.
	var nobody := Estela.new()
	room.add_child(nobody)
	_pose_for_photo(nobody)
	nobody.position = Vector3(0, 0.03, -0.12)
	nobody.scale = Vector3.ONE * 0.82
	nobody.skeleton.set_bone_pose_position(nobody.skeleton.find_bone("chest"), Vector3(0, 0.46, 0.06))
	nobody.turn("chest", Vector3(PI / 2, 0, 0))
	for side: int in [-1, 1]: # Empty sleeves hang down and out.
		nobody.turn("leg_fl" if side < 0 else "leg_fr", Vector3(-PI / 2, 0, 0.75 * side))
	for part in nobody.skeleton.get_children():
		if part is Node3D:
			part.visible = false
	var gown := Gown.new()
	nobody.add_child(gown)
	gown.wear(nobody, {"skirt": "bell", "cloth": 0, "trim": 0, "bow": 0, "crown": 0})
	for part in nobody.skeleton.get_children():
		if part is BoneAttachment3D and part.bone_name == "head":
			part.visible = false
	var wood := Felt.shiny(Color("a8643c"))
	Felt.add(room, Felt.tube(0.03, 0.03, 2.3), wood, Vector3(0, 1.72, -0.1), Vector3.ONE, Vector3(0, 0, 90))
	for side: int in [-1, 1]:
		Felt.add(room, Felt.tube(0.03, 0.03, 1.74), wood, Vector3(side * 1.1, 0.86, -0.1))
		Felt.add(room, _round(0.055), wood, Vector3(side * 1.16, 1.72, -0.1))
		Felt.add(room, Felt.pill(0.018, 0.30), wood, Vector3(side * 0.11, 1.20, -0.1), Vector3.ONE, Vector3(0, 0, 62 * side))
	Felt.add(room, Felt.tube(0.012, 0.012, 0.47), Felt.shiny(GOLD, 0.25), Vector3(0, 1.48, -0.1))

	var girl := Estela.new()
	room.add_child(girl)
	_pose_for_photo(girl)
	girl.position = Vector3(0.19, 0, 0.40)
	girl.rotation.y = PI / 2
	girl.turn("neck1", Vector3(-0.25, 0.05, 0))
	girl.turn("neck2", Vector3(-0.10, -0.25, 0))
	girl.turn("head", Vector3(0.38, -1.0, 0.10))
	girl.turn("jaw", Vector3(-0.12, 0, 0))
	girl.look_at_point(Vector3(-4.0, 4.0, -2.0)) # Whistling, basically.
	shot.move = func(t: float) -> void:
		girl.turn("tail1", Vector3(-0.72, 0.42, 0))
		girl.turn("tail2", Vector3(-0.15, 0.80, 0))
		girl.turn("tail3", Vector3(0.20, 0.85, 0))
		girl.turn("tail4", Vector3(0.15, 0.75 + 0.06 * t, 0))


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
	girl.position = Vector3(-1.30, 0.10, -0.04)
	girl.rotation.y = PI / 2
	shot.move = func(t: float) -> void:
		record.rotation.y = 0.5 * t
		girl.turn("tail1", Vector3(-0.45, 0.15, 0))
		girl.turn("tail2", Vector3(-0.05, 0.10, 0))
		girl.turn("tail3", Vector3(-0.30, 0.10, 0))
		girl.turn("tail4", Vector3(-0.60 - 0.30 * t, 0, 0))


## A felt gramophone facing -Z. Returns the record, so it can spin.
func _record_player(parent: Node3D, at: Vector3) -> Node3D:
	var player := _place(parent, Node3D.new(), at)
	var brown := Felt.material(Color("9a4f35"))
	var gold := Felt.material(GOLD, false)
	Felt.add(player, _slab(Vector2(0.27, 0.23), 0.04, 0.16), brown)
	Felt.add(player, _slab(Vector2(0.285, 0.245), 0.05, 0.03), gold)
	Cutout.sew(player, _rounded(Vector2(0.27, 0.23), 0.04), 0.162, CREAM, 0.02, Vector3(0.04, 0.01, 0.012))
	for x: float in [-0.14, 0.0, 0.14]:
		Felt.button(player, Vector3(x, 0.095, -0.232), Vector3(-90, 0, 0), 0.034, [PINK, Color("58b3b0"), GOLD][int(x * 7.2) + 1])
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
	Felt.stitch_ring(bell, Vector3(0, 0.36, 0), 0.268, 44, Vector3(0.028, 0.012, 0.012), true)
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
	shot.focus = Vector3(0, 1.12, -0.85)
	shot.lens = 0.024
	_bedroom(room)
	_bulb(room, shot.from + Vector3(0.3, 0.35, 0.1), Color("fff1e2"), 1.1, 5.0, true)
	_place(room, Decor.make(&"marigold_garland", 0), Vector3(0.2, 1.5, 2.45), Vector3(0, 180, 0), 1.2)

	var girl := Estela.new()
	room.add_child(girl)
	_pose_for_photo(girl)
	girl.look_at_point(shot.from)
	girl.turn("head", Vector3(-0.10, 0.05, -0.10))
	girl.turn("jaw", Vector3(-0.05, 0, 0))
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
