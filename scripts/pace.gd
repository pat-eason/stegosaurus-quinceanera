class_name Pace
extends RefCounted
## One shared clock for every puppet. At 0 poses move every frame. At 12 they
## hold and jump together, like a puppet film shot "on twos". The camera,
## dragging and controls never use this, so the game still feels smooth.

const SMOOTH := 0
const ON_TWOS := 12

## Players can switch this in the settings.
static var poses_per_second := ON_TWOS
## Time since the last pose, on frames that take a new one.
static var delta := 0.0

static var _ticked := true
static var _waiting := 0.0
static var _frame := -1
static var _rate := -1


## True when puppets should take a new pose this frame. The first puppet to ask
## each frame moves the clock, so nothing else has to drive it.
static func ticks(frame_delta: float) -> bool:
	if _frame == Engine.get_process_frames():
		return _ticked
	_frame = Engine.get_process_frames()
	_ticked = frame_delta > 0.0
	if not _ticked:
		return false
	# Start on a real pose, including when the player flips the switch.
	if poses_per_second == SMOOTH or _rate != poses_per_second:
		_rate = poses_per_second
		_waiting = 0.0
		delta = minf(frame_delta, 0.1)
		return true

	# Allow a slightly early frame, but carry the error either way. This
	# keeps five-frame holds at 60 Hz even when frame times vary a little.
	var interval := 1.0 / poses_per_second
	_waiting += frame_delta
	_ticked = _waiting >= interval * 0.98
	if _ticked:
		_waiting = fmod(_waiting - interval, interval)
		delta = minf(interval, 0.1)
	return _ticked
