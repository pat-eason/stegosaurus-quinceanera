class_name Dangle
extends RefCounted
## A guest picked up by the scruff. They hang from the hand like a weight on a string,
## so moving the hand swings them, and everybody has their own opinion about it.
## They fall when let go, and land in character. Nobody waits for any of this: the next
## guest can be picked up before the last one has finished being offended.

enum { HELD, FALLING, LANDED, OVER }

## How each of them takes it. swing: how freely they swing. legs: how loosely the legs
## trail, and loose: the arms and head. raise: how big the fright is. busy: they go on with what they were doing.
const MANNERS := {
	&"abuela": {"swing": 0.62, "legs": 0.35, "loose": 0.0, "raise": 0.25, "busy": true, "face": &"unimpressed"},
	&"primo": {"swing": 1.15, "legs": 1.0, "loose": 0.55, "raise": 1.3, "busy": false, "face": &"startled"},
	&"tia": {"swing": 0.9, "legs": 0.7, "loose": 0.3, "raise": 0.8, "busy": true, "face": &"affronted"},
}
const ANYBODY := {"swing": 1.0, "legs": 1.0, "loose": 0.5, "raise": 0.9, "busy": false, "face": &"startled"}
const FALL := 0.22 # As long as placement.gd takes to put them down.

var guest: Guest
var stage := OVER
var ways: Dictionary
## How far the feet have swung out, and how fast, along the floor.
var _tilt := Vector2.ZERO
var _rate := Vector2.ZERO
var _hand := Vector3.INF
var _speed := Vector3.ZERO
var _time := 0.0
var _from := Vector3.ZERO
var _far := 0.0
var _said := 0
var _near := 0.0 # Held up to the player, face first.


func _init(of: Guest) -> void:
	guest = of
	ways = MANNERS.get(of.kind, ANYBODY)


func raise() -> void:
	if _hand == Vector3.INF or stage == OVER:
		_hand = guest.global_position
		_tilt = Vector2.ZERO
		_rate = Vector2.ZERO
	_speed = Vector3.ZERO
	_from = guest.global_position
	_far = 0.0
	_time = 0.0
	stage = HELD
	guest.hold_feet(true)
	guest.loosen(ways.loose)


func drop() -> void:
	if stage == HELD:
		_time = 0.0
		stage = FALLING


func stop() -> void:
	_near = 0.0
	guest.loosen(1.0)
	stage = OVER
	_hand = Vector3.INF


func busy_hands() -> bool:
	return stage != OVER and ways.busy


## Where the whole body is this frame, in the world. The hand is smooth, so this runs
## every frame even when the puppet poses on twos.
func carry(delta: float) -> Transform3D:
	_time += delta
	var to := guest.global_position
	if stage == HELD:
		to += Vector3(0, 0.10, 0)
	elif stage == FALLING:
		_hand = _hand.lerp(to, clampf(_time / FALL, 0.0, 1.0))
		if _time >= FALL:
			_touch_down()
	var steps := ceili(delta / 0.008)
	var step := delta / steps
	var freely: float = ways.swing * Gait.BIG * (0.2 if Party.settings.calm else 1.0)
	for i in steps:
		var before := _speed
		if stage == HELD:
			_speed += ((to - _hand) * 625.0 - _speed * 50.0) * step
			_hand += _speed * step
			var push := Vector2(_speed.x - before.x, _speed.z - before.z)
			_rate -= push * 0.95 * freely
			_rate += (-_tilt * 46.0 * (1.0 + 2.0 * _tilt.length_squared()) - _rate * 1.7) * step
		else:
			_rate += (-_tilt * 420.0 - _rate * 34.0) * step
		_tilt = (_tilt + _rate * step).limit_length(1.05)
	_far = maxf(_far, _from.distance_to(_hand))
	if stage == LANDED:
		_hand = to
	_near = move_toward(_near, 1.0 if stage == HELD else 0.0, delta / (0.2 if stage == HELD else FALL * 0.8))
	var basis := guest.global_basis
	var high := Vector3(0, guest.face_height() + 0.08, 0)
	var swung := Basis(Vector3.BACK, _tilt.x) * Basis(Vector3.RIGHT, -_tilt.y)
	swung = Basis(Vector3.RIGHT, -0.34 * smoothstep(0.0, 1.0, _near)) * swung * Basis.from_scale(Vector3.ONE * (1.0 + 0.28 * smoothstep(0.0, 1.0, _near)))
	return Transform3D(swung * basis, _hand + high - swung * high)


func _touch_down() -> void:
	stage = LANDED
	_time = 0.0
	guest.hold_feet(false)
	guest.pedal(0.0)
	if _far < 0.25: # Only a tap.
		_finish()
		return
	_said = 0
	guest.boing(-1.2 if guest.kind == &"abuela" else -4.0)
	var along := Vector3(_rate.x, 0, _rate.y) * 0.16
	guest.shove(along + Vector3(0.5 if guest.kind == &"primo" else 0.0, 0, 0))
	Sounds.play(&"deep_pat", {&"abuela": 0.85, &"primo": 1.15}.get(guest.kind, 1.0))


func _finish() -> void:
	guest.gesture()
	guest.pedal(0.0)
	guest.look(&"")
	stop()


## Takes the pose for now. mood is what they think of the spot under them.
func act(mood: Puppet.Mood) -> void:
	var nowhere := mood == Puppet.Mood.LIMP or mood == Puppet.Mood.WAITING
	match stage:
		HELD: _hang(nowhere, mood)
		FALLING:
			guest.look(ways.face if nowhere else &"")
			guest.gesture(_dropping())
		LANDED: _land(nowhere, mood)


## Energy, from hanging still to being swung about.
func _wild() -> float:
	return clampf(_rate.length() / 3.5 + _tilt.length() * 0.6, 0.0, 1.0)


func _inside(way: Vector3) -> Vector3:
	return guest.global_basis.orthonormalized().inverse() * way


func _hang(nowhere: bool, mood: Puppet.Mood) -> void:
	var wild := _wild()
	var trail := _inside(Vector3(_rate.x, 0, _rate.y)) * -0.045 * float(ways.legs)
	trail = trail.limit_length(0.17)
	var pose := {}
	for side: int in [-1, 1]:
		pose["foot%d_at" % side] = trail * (1.0 + 0.25 * side) + Vector3(-0.02 * side, 0.0, 0.01)
		pose["foot%d" % side] = Vector3(-0.55, 0, 0) # Toes hang.
	pose["tail1"] = Vector3(-0.45, trail.x * 3.0, 0)
	guest.look(ways.face if nowhere else &"")
	match guest.kind:
		&"abuela": _stoic(pose)
		&"primo": _panicky(pose, wild, nowhere, mood)
		&"tia": _annoyed(pose, nowhere)
		_:
			if nowhere:
				for side: int in [-1, 1]:
					pose["arm%d_1" % side] = Vector3(0.2, 0, side * (0.7 + 0.7 * wild + 0.1 * sin(_time * 5.0)))
	var fright: float = (1.0 - smoothstep(0.12, 0.42, _time)) * float(ways.raise) * (0.3 if Party.settings.calm else 1.0)
	if fright > 0.01: # Up! Knees and arms find out last.
		for side: int in [-1, 1]:
			pose["foot%d_at" % side] += Vector3(0.03 * side, 0.10, -0.05) * fright
			if not ways.busy or fright > 0.4:
				pose["arm%d_1" % side] = Vector3(0.3, 0, side * (0.3 + 1.5 * fright))
		pose["chest"] = Vector3(0.22, 0, 0) * fright
	guest.gesture(pose)


## She goes on with her knitting. Whatever the rest of her does, the head stays level.
func _stoic(pose: Dictionary) -> void:
	var level := _inside(Vector3(_tilt.y, 0, -_tilt.x)) * 0.48
	pose["neck"] = Vector3(0.03, 0, 0) + level
	pose["head"] = Vector3(0.04, 0, 0) + level
	pose["foot1"] = Vector3(-0.15, 0, 0)
	pose["foot-1"] = Vector3(-0.15, 0, 0)


## He runs, he flaps, he looks for the floor. Over a spot he likes, he calms right down.
func _panicky(pose: Dictionary, wild: float, nowhere: bool, mood: Puppet.Mood) -> void:
	var fuss := 0.6 + 0.4 * wild
	if Party.settings.calm:
		fuss = 0.0
	elif mood == Puppet.Mood.MET:
		fuss = 0.25 * wild
	guest.pedal(fuss * 1.5)
	if not nowhere:
		return
	for side: int in [-1, 1]:
		pose["arm%d_1" % side] = Vector3(0.35 + 0.75 * fuss * sin(_time * 15.0 + side * 1.3), 0, side * (1.45 + 0.55 * fuss * sin(_time * 12.0 + side)))
		pose["arm%d_2" % side] = Vector3(0.35 + 0.4 * sin(_time * 15.0 + side), 0, 0)
	pose["chest"] = Vector3(-0.10, 0.22 * sin(_time * 7.0) * fuss, 0)
	pose["neck"] = Vector3(-0.12, 0.65 * sin(_time * 5.2), 0.12 * sin(_time * 9.0) * fuss)
	pose["head"] = Vector3(-0.22 + 0.1 * sin(_time * 10.0) * fuss, 0.35 * sin(_time * 5.2 - 0.6), 0)


## She fans herself with her nose in the air, ankles crossed, one foot tapping on nothing.
## Now and then she checks whether whoever is doing this has noticed.
func _annoyed(pose: Dictionary, nowhere: bool) -> void:
	var beat := fmod(_time, 2.4)
	pose["foot1_at"] += Vector3(-0.07, 0.02, -0.05)
	pose["foot-1_at"] += Vector3(0.05, 0, 0.03)
	if beat < 1.5: # Tap, tap, tap.
		pose["foot1"] = Vector3(0.45 * sin(beat * 20.0), 0, 0)
	if not nowhere:
		return
	var glance := smoothstep(1.5, 1.65, beat) * (1.0 - smoothstep(2.1, 2.3, beat))
	pose["neck"] = Vector3(0.20, 0.50 - 0.55 * glance, 0.05)
	pose["head"] = Vector3(0.20 - 0.38 * glance, 0.40 - 0.45 * glance, 0.16 * glance)
	pose["chest"] = Vector3(0.10, 0.18 - 0.12 * glance, 0)
	if glance > 0.5:
		guest.look(&"suspicious")


func _dropping() -> Dictionary:
	var much := float(ways.raise)
	var pose := {"chest": Vector3(0.08, 0, 0) * much, "tail1": Vector3(0.5, 0, 0) * much}
	for side: int in [-1, 1]:
		pose["foot%d_at" % side] = Vector3(0.03 * side, -0.02, -0.02)
		pose["foot%d" % side] = Vector3(0.15, 0, 0)
		if much > 0.5:
			pose["arm%d_1" % side] = Vector3(0.2, 0, side * 2.1 * minf(much, 1.0))
	return pose


## Short, and shorter still when there's something wrong with the spot, so that shows.
func _land(nowhere: bool, mood: Puppet.Mood) -> void:
	var left := _time
	if left > (0.26 if mood == Puppet.Mood.UNMET else 0.95):
		_finish()
		return
	guest.look(ways.face if nowhere or left < 0.2 else &"")
	var pose := {}
	match guest.kind:
		&"abuela": # Nothing happened.
			if left < 0.12:
				pose = {"hips_at": Vector3(0, -0.03, 0)}
			else:
				pose = {"head": Vector3(0.05, 0, 0), "neck": Vector3(0.03, 0, 0)}
		&"primo":
			if left < 0.17:
				pose = {"hips_at": Vector3(0, -0.14, 0.03), "chest": Vector3(-0.45, 0, 0), "neck": Vector3(-0.30, 0, 0), "arm1_1": Vector3(0.3, 0, 1.3), "arm-1_1": Vector3(0.3, 0, -1.3)}
			elif left < 0.52: # Is it the floor? It is the floor.
				var sway := sin((left - 0.17) * 18.0) * (0.7 - left)
				pose = {"hips_at": Vector3(0.10 * sway, -0.05, 0), "chest": Vector3(0, 0, 0.5 * sway), "neck": Vector3(-0.25, 0, -0.4 * sway), "arm1_1": Vector3(0.2, 0, 1.5 + sway), "arm-1_1": Vector3(0.2, 0, -1.5 + sway)}
			else: # Phew.
				if _said == 0:
					_said = 1
					guest.boing(-1.6)
				pose = {"hips_at": Vector3(0, -0.03, 0), "chest": Vector3(-0.22, 0, 0), "neck": Vector3(0.10, 0, 0.12), "arm1_1": Vector3(0.1, 0, 0.1), "arm-1_1": Vector3(1.1, 0, 0.25), "arm-1_2": Vector3(1.2, 0, 0)}
		&"tia":
			if left < 0.16:
				pose = {"hips_at": Vector3(0, -0.08, 0.02), "chest": Vector3(-0.25, 0, 0), "arm1_1": Vector3(0.2, 0, 1.0), "arm-1_1": Vector3(0.2, 0, -1.0)}
			elif left < 0.55: # Brushes it off.
				var wipe := sin((left - 0.16) * 24.0)
				pose = {"hips_at": Vector3(0, -0.02, 0), "chest": Vector3(-0.12, 0.10 * wipe, 0), "neck": Vector3(-0.05, 0, 0), "head": Vector3(-0.05, 0.15, 0), "arm-1_1": Vector3(0.55 + 0.35 * wipe, 0, -0.15), "arm-1_2": Vector3(0.4, 0, 0)}
			else: # Hmph.
				pose = {"chest": Vector3(0.14, 0.15, 0), "neck": Vector3(0.22, 0.45, 0), "head": Vector3(0.18, 0.35, 0)}
		_:
			if left < 0.17:
				pose = {"hips_at": Vector3(0, -0.10, 0.03), "chest": Vector3(-0.30, 0, 0), "neck": Vector3(-0.2, 0, 0), "arm1_1": Vector3(0.2, 0, 0.9), "arm-1_1": Vector3(0.2, 0, -0.9)}
			elif left > 0.4:
				_finish()
				return
	guest.gesture(pose)
