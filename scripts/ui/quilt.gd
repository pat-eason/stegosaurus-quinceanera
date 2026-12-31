class_name Quilt
extends Control
## The patchwork backdrop behind every screen.

const SQUARE := 150.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_repeat = TEXTURE_REPEAT_ENABLED
	set_anchors_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 15
	# A little dustier than the buttons, so they stand out from it.
	var pale := Cloth.color(&"petal").lerp(Color("e8c4bd"), 0.4)
	var deep := Cloth.color(&"petal-deep").lerp(Color("dcaeb0"), 0.45)
	var thread := PackedVector2Array()
	for row in ceili(size.y / SQUARE):
		for column in ceili(size.x / SQUARE):
			var at := Vector2(column, row) * SQUARE
			var odd := (row + column) % 2 == 1
			draw_rect(Rect2(at, Vector2.ONE * (SQUARE + 0.5)), deep if odd else pale)
			if odd and random.randf() > 0.45:
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, SQUARE), at + Vector2(SQUARE, 0),
					at + Vector2.ONE * SQUARE]), pale.lerp(deep, 0.45))
			if not odd and random.randf() > 0.6:
				var middle := at + Vector2.ONE * SQUARE / 2.0
				for i in 4:
					_dashes(thread, middle + Vector2.from_angle(i * PI / 2.0) * SQUARE * 0.3,
						middle + Vector2.from_angle((i + 1) * PI / 2.0) * SQUARE * 0.3)
	if Party.settings.clear:
		return
	draw_texture_rect_region(Cloth.TILE, Rect2(Vector2.ZERO, size), Rect2(Vector2.ZERO, size * 256.0 / 190.0))
	var seam := Color(Cloth.color(&"ink"), 0.14)
	for row in range(1, ceili(size.y / SQUARE)):
		draw_line(Vector2(0, row * SQUARE), Vector2(size.x, row * SQUARE), seam, 2.5)
	for column in range(1, ceili(size.x / SQUARE)):
		draw_line(Vector2(column * SQUARE, 0), Vector2(column * SQUARE, size.y), seam, 2.5)
	draw_multiline(thread, Color(Cloth.color(&"milk"), 0.55), 2.2)


func _dashes(into: PackedVector2Array, from: Vector2, to: Vector2) -> void:
	var count := int(from.distance_to(to) / 13.0)
	for i in count:
		into.append(from.lerp(to, float(i) / count))
		into.append(from.lerp(to, (i + 0.55) / count))
