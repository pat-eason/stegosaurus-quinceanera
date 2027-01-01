class_name GooglyEye
extends Node3D
## A craft-store googly eye. The pupil is loose: it lags, rattles and sags, but
## drifts toward whatever its owner is interested in. The eye faces local -Z.

const STIFFNESS := 90.0
const DAMPING := 5.0

var radius := 0.1
## World position to look at. Vector3.INF means nothing in particular.
var target := Vector3.INF

## Share of the eye that is pupil, and how much the white glows by itself.
var pupil := 0.52
var glow := 1.0

## How round the ball is from front to back.
var deep := 0.75
## Points the pupil by hand, across and up from -1 to 1. INF follows the target.
var gaze := Vector2.INF
## Makes the pupil smaller or bigger, for a fright or a delight.
var squeeze := 1.0

## How far a sleepy felt lid is pulled down, from 0 to 1. Needs add_lid first.
var droop := 0.0

var _pupil: MeshInstance3D
var _lid: MeshInstance3D
var _gleam: MeshInstance3D
var _offset := Vector2.ZERO
var _velocity := Vector2.ZERO
var _last_position := Vector3.INF
var _last_motion := Vector3.ZERO


static func create(eye_radius: float) -> GooglyEye:
	var eye := GooglyEye.new()
	eye.radius = eye_radius
	return eye


func _ready() -> void:
	var white := Felt.shiny(Color(0.98, 0.97, 0.94), 0.15)
	white.emission_enabled = true
	white.emission = Color(0.62, 0.62, 0.6) * glow
	var black := Felt.shiny(Color(0.03, 0.03, 0.04), 0.2)
	var ball := Felt.ball(radius)
	var dot := Felt.ball(radius * pupil)
	if pupil < 0.5: # The birthday girls get close-ups.
		for mesh: SphereMesh in [ball, dot]:
			mesh.radial_segments = 48
			mesh.rings = 24
	Felt.add(self, ball, white, Vector3.ZERO, Vector3(1, 1, deep))
	_pupil = Felt.add(self, dot, black, Vector3.ZERO, Vector3(1, 1, 0.35))
	if deep >= 1.0: # A window's reflection, for life.
		var gleam := StandardMaterial3D.new()
		gleam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gleam.albedo_color = Color(1.0, 0.99, 0.96)
		_gleam = Felt.add(self, Felt.ball(radius * 0.085), gleam)
		_gleam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pupil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A roll lowers the outer corner, for a kinder or sadder face.
func add_lid(mat: Material, lowered: float, roll := 0.0) -> void:
	var dome := Felt.ball(radius * 1.16)
	dome.is_hemisphere = true
	dome.height = radius * 1.16
	_lid = Felt.add(self, dome, mat, Vector3.ZERO, Vector3(1, 1, 1))
	_lid.rotation.z = roll
	droop = lowered


func _process(frame_delta: float) -> void:
	if not Pace.ticks(frame_delta):
		return
	var delta := minf(Pace.delta, 0.05)
	if _lid:
		_lid.rotation.x = lerp_angle(_lid.rotation.x, lerpf(1.0, -1.65, droop), 1.0 - exp(-8.0 * delta))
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
	if gaze != Vector2.INF:
		look = gaze.limit_length(1.0)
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
	_pupil.position = Vector3(spot.x, spot.y, -depth * radius * (deep if deep < 1.0 else 0.90))
	if deep >= 1.0: # Lie flat on a round eye.
		# A small pupil sits further out, so it never sinks into the white.
		_pupil.position = Vector3(spot.x, spot.y, -depth * radius) * (1.0 - 0.086 * squeeze * squeeze + 0.228 * maxf(0.40 - pupil, 0.0))
		_pupil.basis = Basis(Quaternion(Vector3.FORWARD, _pupil.position.normalized()))
	if _gleam:
		_gleam.position = (Vector3(spot.x, spot.y, -depth * radius) + Vector3(0.15, 0.17, 0) * radius * squeeze).normalized() * radius * (1.006 - 0.016 * squeeze)
	_pupil.scale = Vector3(squeeze, squeeze, 0.35 if deep < 1.0 else 0.21 * squeeze * squeeze + 0.018)
