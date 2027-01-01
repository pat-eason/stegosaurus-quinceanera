class_name Chore
extends Node3D
## One kind of cleaning. Each has its own mess, its own tool, and its own way
## of being finished. The hall passes on where the hand is and what it does.

## One job out of a few is done, here. Something turns up under it.
signal finished_one(at: Vector3)

var hall: FixUp
var jobs := 0
var finished := 0
## How far the camera leans in while this tool is out.
var lean := 1.3
var held := false
var _told := {}


func title() -> String:
	return ""


func done() -> bool:
	return finished >= jobs


## The tool is picked up or put away.
func take(up: bool) -> void:
	held = up
	if not up:
		lift()


## The hand passes over a point on the screen without working.
func hover(_at: Vector2) -> void:
	pass


## The hand works from one point on the screen to another.
func stroke(_from: Vector2, _to: Vector2) -> void:
	pass


## The hand comes off, so the stroke is over.
func lift() -> void:
	pass


## Shows what is left for a moment, from 0 to 1.
func glow(_amount: float) -> void:
	pass


## What Abuela says about it when asked.
func advice() -> String:
	return ""


## A stroke worth making next, as two points in the room. For the tests.
func next_stroke() -> Array:
	return []


func to_save() -> Dictionary:
	return {"finished": finished}


func from_save(_saved: Dictionary) -> void:
	pass


## Everything done at once: for old saves and screenshots.
func complete() -> void:
	pass


func _finish_one(at: Vector3) -> void:
	finished += 1
	finished_one.emit(at)


func _floor(at: Vector2) -> Vector3:
	return hall.stage().to_table(at)


## Abuela mentions something once and never again.
func _once(key: String, words: String, seconds := 6.0) -> void:
	if not _told.has(key):
		_told[key] = true
		hall.say("Abuela", words, &"plain", seconds)


func _inside(point: Vector3, edge := 0.15) -> Vector3:
	return Vector3(clampf(point.x, -Hall.HALF.x + edge, Hall.HALF.x - edge), 0, clampf(point.z, -Hall.HALF.y + edge + 0.1, Hall.HALF.y - edge))
