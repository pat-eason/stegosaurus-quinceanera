class_name Studio
extends RefCounted
## A tiny photo studio: takes one picture of each thing against nothing, for
## the strips along the bottom and the bubbles over the guests.


## Photographs every kind that has no picture yet. "make" builds one and "aim"
## points the camera at it. Trimmed ones have no empty edges. True when there is something new to show.
static func take(host: Node, into: Dictionary, kinds: Array, make: Callable, aim: Callable, trim := false) -> bool:
	if DisplayServer.get_name() == "headless" or kinds.all(func(kind: String) -> bool: return into.has(kind)):
		return false
	var studio := SubViewport.new()
	studio.size = Vector2i.ONE * (512 if trim else 224)
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(studio)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-50, -38, 0)
	studio.add_child(lamp)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("e6e0ee")
	air.environment.ambient_light_energy = 0.5
	studio.add_child(air)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(camera)
	for kind: String in kinds:
		if into.has(kind):
			continue
		var piece: Node3D = make.call(kind)
		studio.add_child(piece)
		aim.call(kind, camera)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_instance_valid(host) or not host.is_inside_tree():
			return false
		var photo := studio.get_texture().get_image()
		if trim:
			photo = photo.get_region(photo.get_used_rect())
		photo.generate_mipmaps()
		into[kind] = ImageTexture.create_from_image(photo)
		piece.free()
	studio.queue_free()
	return true


static func make_thing(kind: String) -> Node3D:
	return Things.make(Things.family_of(kind), kind, 0)


static func aim_at_thing(kind: String, camera: Camera3D) -> void:
	var family := Things.family_of(kind)
	var size_of: Vector3 = Things.facts(family, kind).size
	var on_wall := Things.on_wall(family, kind)
	var middle := Vector3.ZERO if on_wall else Vector3(0, size_of.y / 2 * (-1.0 if Things.hangs(family, kind) else 1.0), 0)
	camera.rotation_degrees = Vector3.ZERO if on_wall else Vector3(-55 if size_of.y < 0.1 else -24, 18, 0)
	camera.position = middle + camera.basis.z * 5.0
	camera.size = maxf(size_of.x, maxf(size_of.y, size_of.z * 0.7)) * 1.22
	if on_wall and size_of.x > size_of.y * 2.2: # A garland shows its middle, or it would be a hair.
		camera.size = maxf(size_of.y * 1.9, size_of.x * 0.42)
		camera.position.y += (size_of.y - camera.size * 0.5) * 0.1
