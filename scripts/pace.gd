class_name Pace
extends RefCounted
## One shared clock for every puppet. At 0 poses move every frame. At 12 they
## hold and jump together, like a puppet film shot "on twos". The camera,
## dragging and controls never use this, so the game still feels smooth.

const SMOOTH := 0
const ON_TWOS := 12

static var poses_per_second := SMOOTH
## True on frames when puppets should take a new pose.
static var ticked := true
## Time since the last pose.
static var delta := 0.0

static var _waiting := 0.0


## Called once per frame, before any puppet moves.
static func advance(frame_delta: float) -> void:
	_waiting += frame_delta
	ticked = poses_per_second == SMOOTH or _waiting >= 1.0 / poses_per_second
	if ticked:
		delta = minf(_waiting, 0.1)
		_waiting = 0.0
