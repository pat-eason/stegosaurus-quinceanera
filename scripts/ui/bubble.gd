class_name Bubble
extends FeltPatch
## A small cream bubble whose tail points at somebody or something.

const TAIL := 15.0


func _init() -> void:
	super(&"milk")
	hush()
	alive = true
	padding = Vector4(14, 7, 14, 8) if Cloth.compact else Vector4(18, 9, 18, 11)


## Hangs over a point on the screen, and under it where there's no room.
func point_at(at: Vector2, within: Rect2, below := Vector2.INF) -> void:
	size = get_combined_minimum_size()
	var under := at.y - size.y - TAIL < within.position.y and below != Vector2.INF
	if under:
		at = below
	var to := Vector2(at.x - size.x / 2.0, at.y + TAIL if under else at.y - size.y - TAIL)
	to = to.clamp(within.position, (within.end - size).max(within.position)).round()
	position = to
	var x := clampf(at.x - to.x, minf(30.0, size.x / 2.0), maxf(size.x - 30.0, size.x / 2.0))
	var root := 3.0 if under else size.y - 4.0
	var was := tail
	tail = PackedVector2Array([Vector2(x - 11.0, root), Vector2(x + 11.0, root), Vector2(x, -TAIL + 2.0 if under else size.y + TAIL - 3.0)])
	if was != tail:
		queue_redraw()
		_face.queue_redraw()
