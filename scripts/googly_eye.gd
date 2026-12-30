class_name GooglyEye
extends Node3D
## A craft-store googly eye. The pupil is loose: it lags, rattles and sags, but
## drifts toward whatever its owner is interested in. The eye faces local -Z.

const STIFFNESS := 90.0
const DAMPING := 5.0

var radius := 0.1
## World position to look at. Vector3.INF means nothing in particular.
var target := Vector3.INF

var _pupil: MeshInstance3D
var _offset := Vector2.ZERO
var _velocity := Vector2.ZERO
var _last_position := Vector3.INF
var _last_motion := Vector3.ZERO


static func create(eye_radius: float) -> GooglyEye:
	var eye := GooglyEye.new()
	eye.radius = eye_radius
	return eye


func _ready() -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.98, 0.97, 0.94)
	white.roughness = 0.15
	white.emission_enabled = true
	white.emission = Color(0.5, 0.5, 0.48)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.03, 0.03, 0.04)
	black.roughness = 0.2
	Felt.add(self, Felt.ball(radius), white, Vector3.ZERO, Vector3(1, 1, 0.75))
	_pupil = Felt.add(self, Felt.ball(radius * 0.52), black, Vector3.ZERO, Vector3(1, 1, 0.35))


func _process(delta: float) -> void:
	delta = minf(delta, 0.033)
	if delta <= 0.0:
		return
	var here := global_position
	if _last_position == Vector3.INF:
		_last_position = here
	var motion := (here - _last_position) / delta
	var shove := (motion - _last_motion).limit_length(3.0)
	_last_position = here
	_last_motion = motion

	var look := Vector2(0, -0.35) # With nothing to look at, gravity wins.
	if target != Vector3.INF:
		var toward := to_local(target).normalized()
		look = Vector2(toward.x, toward.y).limit_length(1.0)
	var side := global_basis.orthonormalized().inverse() * shove
	_velocity -= Vector2(side.x, side.y) * 4.0
	_velocity += (look - _offset) * STIFFNESS * delta
	_velocity *= exp(-DAMPING * delta)
	_offset += _velocity * delta
	if _offset.length() > 1.0: # The pupil bounces off the rim.
		_offset = _offset.normalized()
		_velocity = _velocity.bounce(-_offset) * 0.5
	var spot := _offset * radius * 0.46
	var depth := sqrt(maxf(1.0 - spot.length_squared() / (radius * radius), 0.0))
	_pupil.position = Vector3(spot.x, spot.y, -depth * radius * 0.75)
