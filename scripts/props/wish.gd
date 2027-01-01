class_name Wish
extends Bubble
## What a guest wants, in two or three pictures over their head: who, how, and
## what about. No words, so it reads at a glance in any language.

## What each wish is about, as a kind of thing, or a guest.
const ABOUT := {
	"seat": "party_chair", "near:food": "pan_dulce", "near:cake": "cake_tower", "cake": "cake_tower", "near:balloons": "balloons", "near:sweets": "cupcakes",
	"far:music": "jukebox", "near:speaker": "jukebox", "far:speaker": "jukebox", "far:garland": "flower_column", "far:flowers": "flower_column",
	"near:flowers": "flower_column", "far:dots": "dots", "near:dots": "dots", "near:stripes": "stripes", "near:fan": "paper_fans", "far:fan": "paper_fans",
	"see": "estela", "walk": "estela", "near:dama": "dama", "near:abuela": "abuela", "far:abuela": "abuela", "far:tia": "tia", "far:cousins": "cousins",
}

static var _pictures := {}

## Off while there's a film to watch.
var allowed := true
var _wanted := false
var _now := []


func _init() -> void:
	super()
	visible = false


func _side() -> float:
	return 38.0 if Cloth.compact else 46.0


func show_wish(who: StringName, wish: String, met: bool) -> void:
	_wanted = true
	_now = [who, wish, met]
	var how := Sign.new(wish, met, _side())
	var row := Cloth.row(10 if Cloth.compact else 14)
	row.add_child(_face_of(String(who)))
	row.add_child(how)
	var what: String = ABOUT.get(wish, "")
	if Portraits.faces.has(what) or what in ["dama"] or StringName(what) in Portraits.WHO:
		row.add_child(_face_of(what))
	elif _pictures.has(what):
		row.add_child(Cloth.picture(_pictures[what], Vector2.ONE * _side()))
	elif DecorBox._pictures.has(what):
		row.add_child(Cloth.picture(DecorBox._pictures[what], Vector2.ONE * _side()))
	fill(row)
	refresh()
	visible = allowed
	if not Party.settings.calm:
		pivot_offset = Vector2(get_combined_minimum_size().x / 2.0, get_combined_minimum_size().y)
		scale = Vector2.ONE * 0.8
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _face_of(who: String) -> Portraits.Face:
	var face := Portraits.Face.new(who, _side())
	face.close = 0.5 if who in ["estela", "cousins"] else 0.36
	return face


func go_away() -> void:
	_wanted = false
	visible = false


func allow(on: bool) -> void:
	allowed = on
	visible = _wanted and on


## Photographs what these wishes are about, then shows them if they were asked
## for in the meantime.
func take_pictures(wishes: Array) -> void:
	Portraits.faces["estela"] = load("res://assets/profile/estela-face.jpg")
	var kinds := []
	for wish: String in wishes:
		var what: String = ABOUT.get(wish, "")
		if what != "" and not StringName(what) in Portraits.WHO and what not in ["estela", "dama"] and what not in kinds:
			kinds.append(what)
	var make := func(kind: String) -> Node3D:
		return Balloons.create(StringName(kind)) if kind in ["dots", "stripes"] else Studio.make_thing(kind)
	var aim := func(kind: String, camera: Camera3D) -> void:
		if kind == "flower_column": # The flowers alone, as big as the faces beside them.
			camera.rotation_degrees = Vector3(-14, 18, 0)
			camera.position = Vector3(0, 0.95, 0) + camera.basis.z * 5.0
			camera.size = 0.66
			return
		if kind not in ["dots", "stripes"]:
			Studio.aim_at_thing(kind, camera)
			return
		camera.rotation_degrees = Vector3(-12, 18, 0)
		camera.position = Vector3(0, 0.95, 0) + camera.basis.z * 5.0
		camera.size = 1.15
	if await Studio.take(self, _pictures, kinds, make, aim) and _wanted:
		show_wish(_now[0], _now[1], _now[2])


## The picture in the middle: closer, farther, sees, hides, walks, sits, alone.
## Jade when it's so, and tomato with a loose end when it isn't.
class Sign extends Control:
	var wish := ""
	var met := true

	func _init(of: String, is_met: bool, side: float) -> void:
		wish = of
		met = is_met
		custom_minimum_size = Vector2(side * (2.3 if of == "alone" else 1.0), side)
		mouse_filter = MOUSE_FILTER_IGNORE
		size_flags_vertical = SIZE_SHRINK_CENTER

	func _draw() -> void:
		var by := custom_minimum_size.y / 46.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * by)
		var ink := Cloth.color(&"jade" if met else &"tomato")
		if wish.begins_with("near:"): # Two arrows that meet.
			_arrow(Vector2(2, 23), Vector2(19, 23), ink)
			_arrow(Vector2(44, 23), Vector2(27, 23), ink)
		elif wish.begins_with("far:"): # One that pushes both ways.
			_arrow(Vector2(23, 23), Vector2(44, 23), ink)
			_arrow(Vector2(23, 23), Vector2(2, 23), ink)
		elif wish == "see" or wish == "cake":
			_eye(ink)
			if wish == "cake": # Must not.
				draw_line(Vector2(8, 38), Vector2(38, 8), Cloth.color(&"milk"), 10.0, true)
				draw_line(Vector2(8, 38), Vector2(38, 8), ink, 5.0, true)
		elif wish == "walk":
			for i in 2: # Two steps, each with three toes.
				var at := Vector2(9 + i * 21.0, 32 if i else 14)
				draw_set_transform(at * by, 0.0, Vector2(1.25, 1.0) * by)
				draw_circle(Vector2.ZERO, 6.0, ink, true, -1.0, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * by)
				for toe in 3:
					draw_circle(at + Vector2(10.5 - absf(toe - 1) * 2.5, (toe - 1) * 6.5), 3.1, ink, true, -1.0, true)
		elif wish == "seat":
			_arrow(Vector2(4, 23), Vector2(42, 23), ink)
		elif wish == "alone": # Nobody at either elbow.
			_arrow(Vector2(4, 23), Vector2(34, 23), ink)
			var grey := Color("b8a48e")
			for x: float in [56.0, 84.0]:
				draw_circle(Vector2(x, 17), 8.0, grey, true, -1.0, true)
				draw_circle(Vector2(x, 37), 12.0, grey, true, -1.0, true)
				draw_rect(Rect2(x - 14, 40, 28, 12), Cloth.color(&"milk"))
			draw_line(Vector2(52, 42), Vector2(88, 6), Cloth.color(&"milk"), 9.0, true)
			draw_line(Vector2(52, 42), Vector2(88, 6), ink, 5.0, true)

	func _arrow(from: Vector2, to: Vector2, ink: Color) -> void:
		var along := (to - from).normalized()
		draw_line(from, to - along * 4.0, ink, 5.5, true)
		var side := Vector2(-along.y, along.x)
		var tip := PackedVector2Array([to, to - along * 11.0 + side * 9.0, to - along * 11.0 - side * 9.0])
		draw_colored_polygon(tip, ink)
		tip.append(tip[0])
		draw_polyline(tip, ink, 2.5, true)

	func _eye(ink: Color) -> void:
		var lid := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			lid.append(Vector2(2 + 42 * t, 23 - sin(t * PI) * 14))
		for i in range(23, 0, -1):
			var t := i / 24.0
			lid.append(Vector2(2 + 42 * t, 23 + sin(t * PI) * 14))
		draw_colored_polygon(lid, Color.WHITE)
		draw_circle(Vector2(23, 23), 9.0, ink, true, -1.0, true)
		draw_circle(Vector2(26, 20), 3.0, Color.WHITE, true, -1.0, true)
		lid.append(lid[0])
		draw_polyline(lid, ink, 4.0, true)
