class_name Cutout
extends RefCounted
## Turns flat outlines into thin pieces of cloth, card or paper lying on the
## table. Outline points are (x, z).


## The outside of a group of squares, with rounded corners.
static func around(squares: Array[Vector2i], side: float, inset := 0.02, bend := 0.12) -> PackedVector2Array:
	var next := {}
	for square in squares:
		var corners: Array[Vector2i] = [square, square + Vector2i.RIGHT, square + Vector2i.ONE, square + Vector2i.DOWN]
		for i in 4:
			var beyond: Vector2i = square + [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][i]
			if beyond not in squares:
				next[corners[i]] = corners[(i + 1) % 4]
	var corners: Array[Vector2i] = []
	var here: Vector2i = next.keys()[0]
	for i in next.size():
		var before := corners[-1] if not corners.is_empty() else Vector2i.MAX
		corners.append(here)
		here = next[here]
		# Drop points in the middle of a straight side.
		if before != Vector2i.MAX and (corners[-1] - before).sign() == (here - corners[-1]).sign():
			corners.pop_back()
	if (corners[0] - corners[-1]).sign() == (corners[1] - corners[0]).sign():
		corners.pop_front()
	var outline := PackedVector2Array()
	for i in corners.size():
		var into := Vector2(corners[i] - corners[i - 1]).normalized()
		var out := Vector2(corners[(i + 1) % corners.size()] - corners[i]).normalized()
		# Squares are walked clockwise, so inside is to the right.
		var point := Vector2(corners[i]) * side + (into.orthogonal() + out.orthogonal()) * -inset
		for step in 5:
			var t := step / 4.0
			outline.append((point - into * bend).lerp(point, t).lerp(point.lerp(point + out * bend, t), t))
	return outline


static func circle(radius: float, points := 40, waves := 0, depth := 0.0) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in points:
		var angle := TAU * i / points
		outline.append(Vector2.from_angle(angle) * (radius + cos(angle * waves) * depth))
	return outline


static func extrude(outline: PackedVector2Array, thick: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var order := Geometry2D.triangulate_polygon(outline)
	for i in range(0, order.size(), 3):
		var a := outline[order[i]]
		var b := outline[order[i + 1]]
		var c := outline[order[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var swap := b
			b = c
			c = swap
		tool.set_normal(Vector3.UP)
		for point: Vector2 in [a, b, c]:
			tool.set_uv(point)
			tool.add_vertex(Vector3(point.x, thick, point.y))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var out := (b - a).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.004, outline):
			out = -out
			var swap := a
			a = b
			b = swap
		tool.set_normal(Vector3(out.x, 0, out.y))
		tool.set_uv(a)
		for point: Vector3 in [Vector3(a.x, thick, a.y), Vector3(a.x, 0, a.y), Vector3(b.x, thick, b.y),
				Vector3(b.x, thick, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)]:
			tool.add_vertex(point)
	return tool.commit()


## Running stitches just inside an outline.
static func sew(parent: Node, outline: PackedVector2Array, height: float, color := Felt.THREAD_COLOR,
		inset := 0.06, size := Vector3(0.09, 0.02, 0.022)) -> void:
	var inner := Geometry2D.offset_polygon(outline, -inset)
	if inner.is_empty():
		return
	var places: Array[Transform3D] = []
	var path := inner[0]
	var gap := size.x * 1.7
	var until := gap / 2.0
	for i in path.size():
		var a := path[i]
		var b := path[(i + 1) % path.size()]
		var length := a.distance_to(b)
		while until < length:
			var at := a.lerp(b, until / length)
			places.append(Transform3D(Basis(Vector3.UP, -(b - a).angle()), Vector3(at.x, height, at.y)))
			until += gap
		until -= length
	Felt.stitches(parent, places, size, color)
