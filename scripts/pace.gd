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


## True when puppets should take a new pose this frame. The first puppet to ask
## each frame moves the clock, so nothing else has to drive it.
static func ticks(frame_delta: float) -> bool:
	if _frame != Engine.get_process_frames():
		_frame = Engine.get_process_frames()
		_waiting += frame_delta
		_ticked = _waiting > 0.0 and (poses_per_second == SMOOTH or _waiting >= 0.98 / poses_per_second)
		if _ticked:
			delta = minf(_waiting, 0.1)
			_waiting = 0.0
	return _ticked
