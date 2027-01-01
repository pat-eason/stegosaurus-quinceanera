class_name Explore
extends Node
## Lets somebody look around the play set like a toy on a table: closer, along,
## and a little to each side. Where the activity put the camera is home, and
## one press goes back there.

const CLOSEST := 3.4
const SIDEWAYS := 38.0
const TIPPED := 9.0 # Up close it looks less from above.
const EDGE := 0.17 # How near the edge a hand takes the view along.

var view: StageView

# What's asked for, and what's shown while it glides there.
var _near := 1.0
var _turn := 0.0
var _tip := 0.0
var _off := Vector3.ZERO # How far the middle has moved across the room.
var _now := [1.0, 0.0, 0.0, Vector3.ZERO]
var _lean := Vector2.ZERO


func _init(of: StageView) -> void:
	view = of


func home() -> void:
	_near = 1.0
	_turn = 0.0
	_tip = 0.0
	_off = Vector3.ZERO


## Straight home, for when something else comes on.
func reset() -> void:
	home()
	_now = [1.0, 0.0, 0.0, Vector3.ZERO]
	_lean = Vector2.ZERO


func away() -> bool:
	return _near > 1.04 or absf(_turn) > 2.0 or absf(_tip) > 2.0


func closeness() -> float:
	return _now[0]


func allowed() -> bool:
	return view.activity != null and not view.film.rolling and view.activity.explorable().has_volume()


## Closer or farther, around what's under a point on the screen.
func zoom_by(factor: float, point: Vector2) -> void:
	if not allowed():
		return
	var then := clampf(_near * factor, 1.0, CLOSEST)
	if is_equal_approx(then, _near):
		return
	var middle := _resting() + _off
	var under := view.activity.point_at(point)
	# Coming closer also brings it toward the middle, where there's room around it.
	_off += (under - middle) * minf((1.0 - _near / then) * (1.7 if factor > 1.0 else 1.0), 1.0)
	_near = then
	_keep_inside()


## Slides the room along by this many points on the screen.
func pan_by(way: Vector2) -> void:
	if not allowed():
		return
	var point := 2.0 * tan(deg_to_rad(StageView.LENS / 2.0)) * _distance() / _near / view.size.y
	var turned := _basis(_turn, _tip, _near)
	_off += (-turned.x * way.x + turned.y * way.y) * point
	_keep_inside()


func turn_by(degrees: float, tipped := 0.0) -> void:
	if not allowed():
		return
	_turn = clampf(_turn + degrees, -SIDEWAYS, SIDEWAYS)
	_tip = clampf(_tip + tipped, -14.0, 12.0)


## Where the camera goes, from where the activity put it.
func placed() -> Transform3D:
	if _now[0] <= 1.0001 and absf(_now[1]) < 0.01 and absf(_now[2]) < 0.01 and _lean.length() < 0.001 and _now[3].length() < 0.001:
		return view.home
	var turned := _basis(_now[1] + _lean.x, _now[2] + _lean.y, _now[0])
	# A turned set is wider than it was, so step back a little to fit it.
	var far: float = _distance() / _now[0] * (1.0 + 0.16 * absf(_now[1]) / SIDEWAYS)
	return Transform3D(turned, _resting() + _now[3] + turned.z * far)


## What the lens should be sharp on.
func looking_at() -> Vector3:
	return _resting() + _now[3]


func _basis(turn: float, tip: float, near: float) -> Basis:
	var closer := (near - 1.0) / (CLOSEST - 1.0)
	return Basis(Vector3.UP, deg_to_rad(turn)) * view.home.basis * Basis(Vector3.RIGHT, deg_to_rad(tip + TIPPED * closer))


func _distance() -> float:
	return (view.activity.middle - view.home.origin).dot(-view.home.basis.z)


func _resting() -> Vector3:
	return view.home.origin - view.home.basis.z * _distance()


## The closer it is, the farther it may wander, but never off the set.
func _keep_inside() -> void:
	var room := view.activity.explorable()
	var middle := _resting()
	var free := clampf((_near - 1.0) / 0.9, 0.0, 1.0)
	_off = (middle + _off).clamp(middle.lerp(middle.min(room.position), free), middle.lerp(middle.max(room.end), free)) - middle


func _process(delta: float) -> void:
	if not view.activity or view.film.rolling:
		return
	if not allowed():
		home()
	else:
		_follow_hands(delta)
	var calm: bool = Party.settings.calm
	var ease_in := 1.0 if calm else 1.0 - exp(-8.0 * delta)
	_now = [lerpf(_now[0], _near, ease_in), lerpf(_now[1], _turn, ease_in), lerpf(_now[2], _tip, ease_in), (_now[3] as Vector3).lerp(_off, ease_in)]
	# It leans with the hand, so light slides over the cloth. Not while
	# something's being put down, which wants a steady table.
	var lean := Vector2.ZERO
	if not calm and allowed() and view.hand != Vector2.INF:
		var at := (view.hand / view.size - Vector2(0.5, 0.5)) * 2.0
		lean = Vector2(at.x * 3.2, -at.y * 1.6) * clampf(_near - 1.0, 0.0, 1.0)
	if calm or not view.activity.busy():
		_lean = _lean.lerp(lean, 1.0 if calm else 1.0 - exp(-2.5 * delta))
	view.place_camera()


func _follow_hands(delta: float) -> void:
	var stick := Controls.looking()
	if stick != Vector2.ZERO:
		turn_by(stick.x * 55.0 * delta)
		zoom_by(exp(-stick.y * 1.5 * delta), view.hand if view.hand != Vector2.INF else view.size / 2.0)
	if _near < 1.05 or view.hand == Vector2.INF or not (Controls.steers() or view.activity.busy()):
		return
	var at := view.hand / view.size - Vector2(0.5, 0.5)
	var push := Vector2.ZERO
	for axis in 2:
		push[axis] = signf(at[axis]) * smoothstep(0.5 - EDGE, 0.48, absf(at[axis]))
	if push != Vector2.ZERO:
		pan_by(-push * view.size.y * 0.75 * delta)
		if not Controls.steers():
			view.activity.drag(view.hand)
