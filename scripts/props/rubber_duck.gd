class_name RubberDuck
extends Node3D
## Nobody knows how it got into the punch. It faces -Z, like everybody else.

## Where to sit from now on, asked every frame. Until then it stays put.
var perch := Callable()

var _lag := 0.0
var _last := Vector3.ZERO


func _ready() -> void:
	var yellow := Pantry.plain("ffc928")
	var orange := Pantry.plain("f0641e")
	Felt.add(self, Felt.ball(0.15), yellow, Vector3(0, 0.10, 0.02), Vector3(0.92, 0.74, 1.16))
	Felt.add(self, Felt.ball(0.07), yellow, Vector3(0, 0.165, 0.175), Vector3(0.8, 0.7, 1.2), Vector3(-42, 0, 0))
	Felt.add(self, Felt.ball(0.112), yellow, Vector3(0, 0.275, -0.065))
	Felt.add(self, Felt.ball(0.052), orange, Vector3(0, 0.262, -0.175), Vector3(1.25, 0.42, 1.1))
	for side: int in [-1, 1]:
		Felt.add(self, Felt.ball(0.075), Pantry.plain("f3ae12"), Vector3(0.132 * side, 0.125, 0.05), Vector3(0.36, 0.72, 1.15), Vector3(-14, 0, 0))
	Felt.merge(self)
	for side: int in [-1, 1]:
		var eye := GooglyEye.create(0.036)
		eye.position = Vector3(0.066 * side, 0.312, -0.142)
		eye.rotation.y = -0.45 * side
		add_child(eye)


func _process(delta: float) -> void:
	if not Pace.ticks(delta) or not perch.is_valid():
		return
	var to: Vector3 = perch.call()
	_lag = lerpf(_lag, clampf((_last.x - to.x) * 4.0, -0.4, 0.4), 0.4) # It wobbles, but it never falls off.
	_last = to
	global_position = to
	rotation = Vector3(0, PI + 0.3, _lag)
