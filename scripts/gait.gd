class_name Gait
extends RefCounted
## Gives a puppet on two feet its weight. Feet stay where they were put down until
## it's their turn to step. The body rides over them: down as a foot lands, up as the
## legs pass, hips one way and shoulders the other. And the top of the body is a
## weight on a spring, so it's late to leave, late to stop, and sways when shoved.

## How big everybody's moves are at the party: crouches, leans, leaps and shoves.
## 0.7 is well behaved, 1.3 is a cartoon.
const BIG := 1.0
const LIFT := 0.085
## Seconds from one footfall to the next: four poses on twos.
const BEAT := 0.32
const SHORTEST := 0.17
const REACH := 0.26
## How loosely the weight up top follows, in swings a second, and how soon it settles.
const SWAY := 2.1
const SETTLE := 0.34

var body: Relative
## From 0, standing, to 1, walking.
var stride := 0.0
## Off the ground: the feet hang and wait.
var airborne := false
## How far the weight up top has been left behind, in the puppet's own space.
var lag := Vector3.ZERO
## Where the hips should go for this pose, and how they turn.
var hips_at := Vector3.ZERO
var hips_turn := Vector3.ZERO

var _phase := 0.0 # Through this step.
var _swinging := 1
var _feet := {}
var _weight := Vector3.INF
var _rush := Vector3.ZERO
var _was := Transform3D.IDENTITY
var _speed := Vector3.ZERO


func _init(of: Relative) -> void:
	body = of


func act(delta: float) -> void:
	var here := body.global_transform
	var size := here.basis.get_scale().x
	var jumped := _weight == Vector3.INF or _was.origin.distance_to(here.origin) > 0.62
	if jumped:
		_was = here
		_weight = _top(here)
		_rush = Vector3.ZERO
		_speed = Vector3.ZERO
		_plant(here)
	var moved := here.origin - _was.origin
	_sway(here, delta)
	_was = here
	_speed = _speed.lerp(moved / maxf(delta, 0.001), 1.0 - exp(-18.0 * delta))
	var flat := Vector3(_speed.x, 0, _speed.z)
	var aloft := airborne or absf(moved.y) / maxf(delta, 0.001) > 0.5 or here.basis.y.normalized().y < 0.85
	var going := not aloft and flat.length() > 0.10 * size
	stride = move_toward(stride, clampf(flat.length() / (0.5 * size), 0.0, 1.0) if going else 0.0, delta * 7.0)
	if aloft:
		_plant(here)
	elif going:
		_walk(here, flat, Vector3(moved.x, 0, moved.z).length(), size)
	else:
		_shuffle(here, delta, size)
	_ride(size)


## A push to the top of the body. The feet stay put.
func shove(push: Vector3) -> void:
	_rush += push * BIG


func _top(here: Transform3D) -> Vector3:
	return here * Vector3(0, 0.6, 0)


func _sway(here: Transform3D, delta: float) -> void:
	var from := _top(_was)
	var to := _top(here)
	var steps := ceili(delta / 0.008)
	var tight := TAU * SWAY
	for i in steps:
		var hand := from.lerp(to, (i + 1.0) / steps)
		_rush += ((hand - _weight) * tight * tight - _rush * 2.0 * SETTLE * tight) * delta / steps
		_weight += _rush * delta / steps
	_weight = to + (_weight - to).limit_length(0.34)
	lag = here.basis.orthonormalized().inverse() * (_weight - to)


func _home(here: Transform3D, side: int) -> Vector3:
	var at: Vector3 = body._rest.get("foot%d" % side, Vector3.ZERO) # On four feet, a side is a pair.
	return here * at


func _plant(here: Transform3D) -> void:
	for side: int in [-1, 1]:
		_feet[side] = {"at": _home(here, side), "from": _home(here, side), "yaw": _facing(here), "was": _facing(here), "t": 1.0, "up": 0.0, "tip": 0.0}
	_phase = 0.0


func _facing(here: Transform3D) -> float:
	return here.basis.get_euler().y


## One foot swings while the other holds, by distance covered, so nothing slides.
func _walk(here: Transform3D, flat: Vector3, moved: float, size: float) -> void:
	var length := maxf(flat.length() * BEAT, SHORTEST * size)
	_phase += moved / length
	if _phase >= 1.0:
		_land(_swinging, here)
		_swinging = -_swinging
		_phase = fmod(_phase, 1.0)
	var foot: Dictionary = _feet[_swinging]
	if foot.t >= 1.0:
		foot.from = foot.at
		foot.was = foot.yaw
	foot.t = _phase
	var ahead := flat.normalized() * minf(length * (1.5 - _phase), REACH * size + length * (1.0 - _phase))
	var t := smoothstep(0.0, 1.0, _phase)
	foot.at = (foot.from as Vector3).lerp(_home(here, _swinging) + ahead, t)
	foot.yaw = lerp_angle(foot.was, _facing(here), t)
	_swing(foot, size * (0.8 + 0.5 * stride))


## Standing: finish the step, then bring home whichever foot is out of place.
func _shuffle(here: Transform3D, delta: float, size: float) -> void:
	var other: Dictionary = _feet[-_swinging]
	var foot: Dictionary = _feet[_swinging]
	if foot.t >= 1.0 and (_away(other, here, -_swinging) > 0.055 * size or absf(angle_difference(other.yaw, _facing(here))) > 0.35):
		_swinging = -_swinging
		foot = other
		foot.t = 0.0
		foot.from = foot.at
		foot.was = foot.yaw
	elif foot.t >= 1.0 and (_away(foot, here, _swinging) > 0.055 * size or absf(angle_difference(foot.yaw, _facing(here))) > 0.35):
		foot.t = 0.0
		foot.from = foot.at
		foot.was = foot.yaw
	_phase = 0.0
	if foot.t >= 1.0:
		return
	foot.t = minf(foot.t + delta / 0.26, 1.0)
	var t := smoothstep(0.0, 1.0, foot.t)
	foot.at = (foot.from as Vector3).lerp(_home(here, _swinging), t)
	foot.yaw = lerp_angle(foot.was, _facing(here), t)
	_swing(foot, size * 0.6)


func _away(foot: Dictionary, here: Transform3D, side: int) -> float:
	return ((foot.at as Vector3) - _home(here, side)).length()


func _land(side: int, _here: Transform3D) -> void:
	_feet[side].merge({"t": 1.0, "up": 0.0, "tip": 0.0}, true)


## Heel first off the ground, toes up as it reaches.
func _swing(foot: Dictionary, size: float) -> void:
	var t: float = foot.t
	foot.up = sin(PI * pow(t, 0.8)) * LIFT * size
	foot.tip = -0.75 * sin(PI * minf(t / 0.55, 1.0)) + 0.45 * sin(PI * clampf((t - 0.45) / 0.55, 0.0, 1.0))


## What the hips do about it. In the puppet's own measures.
func _ride(_size: float) -> void:
	var w := float(_swinging)
	var half := -cos(PI * _phase)
	var over := sin(PI * _phase)
	hips_at = Vector3(-w * 0.034 * over, -0.040 * cos(TAU * (_phase - 0.10)) - 0.016, 0.0) * stride
	hips_turn = Vector3(0, w * half * 0.16, -w * over * 0.07) * stride


## Shoulders and arms against the hips, the head steady over them.
func carry(arms: float) -> Dictionary:
	var w := float(_swinging)
	var half := -cos(PI * _phase)
	var nod := cos(TAU * (_phase - 0.22))
	var out := {
		"chest": Vector3(-0.07 - 0.035 * nod, -w * half * 0.30, w * sin(PI * _phase) * 0.10) * stride,
		"neck": Vector3(0.03 * nod, w * half * 0.10, -w * sin(PI * _phase) * 0.04) * stride,
		"head": Vector3(0.05 + 0.05 * nod, w * half * 0.05, 0) * stride,
		"tail1": Vector3(0, w * half * 0.30, 0) * stride,
	}
	for side: int in [-1, 1]:
		var swing := -side * w * half
		out["arm%d_1" % side] = Vector3(swing * 0.62, 0, 0.05 * side) * stride * arms
		out["arm%d_2" % side] = Vector3(0.18 + 0.22 * swing, 0, 0) * stride * arms
	return out


## Where a pair of feet stands, in the world, for somebody on four.
func pair(side: int) -> Transform3D:
	var put: Dictionary = _feet[side]
	var turned := clampf(angle_difference(_facing(body.global_transform), put.yaw), -0.6, 0.6) + _facing(body.global_transform)
	var off: Vector3 = (put.at - body.global_position).limit_length(0.34)
	return Transform3D(Basis(Vector3.UP, turned), body.global_position + off)


func raised(side: int) -> float:
	return _feet[side].up


## Where a foot belongs, in the puppet's own space.
func foot(side: int) -> Transform3D:
	var back := body.global_transform.affine_inverse()
	var put: Dictionary = _feet[side]
	var at: Vector3 = back * (put.at + Vector3(0, put.up, 0))
	var home: Vector3 = body._rest["foot%d" % side]
	var off := at - home
	var reach := Vector3(off.x, 0, off.z).limit_length(REACH * 1.5)
	var yaw := angle_difference(_facing(body.global_transform), put.yaw)
	return Transform3D(Basis.from_euler(Vector3(put.tip, yaw, 0)), home + Vector3(reach.x, maxf(off.y, -0.02), reach.z))
