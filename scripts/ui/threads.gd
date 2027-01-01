class_name Threads
extends Control
## Thread rings sewn around things in the scene, drawn over the picture so they
## stay crisp. A thread always means "this one".

var _edges := PackedVector3Array() # Corners of one stretch of cloth.
var _rings: Array = [] # Each is [middle in the world, radius in the world, color].


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


## Puts a ring around each of these places, and takes away any others.
func around(places: Array[Vector3], radius: float, color: Color) -> void:
	_rings.clear()
	for place in places:
		_rings.append([place, radius, color])
	queue_redraw()


## Sews around a stretch of floor or wall. Nothing for none.
func border(corners: PackedVector3Array) -> void:
	if corners != _edges:
		_edges = corners
		queue_redraw()


func clear() -> void:
	_rings.clear()
	_edges.clear()
	queue_redraw()


func _process(_delta: float) -> void:
	if not _rings.is_empty() or not _edges.is_empty():
		queue_redraw()


func _draw() -> void:
	var stage := get_parent() as StageView
	for i in _edges.size():
		var from := stage.to_screen(_edges[i])
		var to := stage.to_screen(_edges[(i + 1) % _edges.size()])
		draw_line(from, to, Color(Cloth.color(&"ink"), 0.3), 6.0, true)
		dashes(self, from, to, Cloth.color(&"marigold"), 3.6, 11.0, 8.0)
	for ring: Array in _rings:
		var middle := stage.to_screen(ring[0])
		var side: Vector3 = ring[0] + stage.camera.global_basis.x * ring[1]
		var radius := maxf(stage.to_screen(side).distance_to(middle), 16.0)
		draw_arc(middle, radius, 0.0, TAU, 48, Color(Cloth.color(&"ink"), 0.33), 5.5, true)
		var many := maxi(roundi(TAU * radius / 15.0), 8)
		for i in many:
			var from := TAU * i / many
			draw_arc(middle, radius, from, from + TAU / many * 0.58, 6, ring[2], 3.5, true)


## A row of stitches between two points.
static func dashes(on: CanvasItem, from: Vector2, to: Vector2, color: Color, thick: float, long: float, gap: float) -> void:
	var length := from.distance_to(to)
	var many := maxi(roundi((length + gap) / (long + gap)), 1)
	var step := (length + gap) / many
	var along := (to - from).normalized()
	for i in many:
		var start := from + along * step * i
		var end := start + along * (step - gap)
		on.draw_line(start, end, color, thick, true)
		for tip: Vector2 in [start, end]:
			on.draw_circle(tip, thick / 2.0, color, true, -1.0, true)
