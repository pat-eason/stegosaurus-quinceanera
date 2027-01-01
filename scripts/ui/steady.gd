class_name Steady
extends Node
## Keeps the picture at 60 frames a second on whatever it's running on. It times
## the play set, and while that takes too long it gives up a little sharpness,
## then the softest shadows, then the light bouncing between cloths. It never
## climbs back by itself, so the picture doesn't pulse. A new size starts over.

const ENOUGH := 13.0 # Milliseconds, which leaves some of the 16.7 for the rest.
const LOOK_FOR := 0.6

## How much of the full size is drawn, soft shadows, bounced light.
const STEPS := [[1.0, true, true], [0.85, true, true], [0.85, false, true], [0.72, false, true], [0.72, false, false], [0.6, false, false]]

var step := 0
var _port: SubViewport
var _light: StageLight
var _size := Vector2i.ZERO
var _spent := 0.0
var _frames := 0
var _time := -1.5 # The first moments are spent loading.


func _init(port: SubViewport, light: StageLight) -> void:
	_port = port
	_light = light


func _ready() -> void:
	if OS.has_feature("movie") or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	RenderingServer.viewport_set_measure_render_time(_port.get_viewport_rid(), true)
	_take()


func _process(delta: float) -> void:
	if _port.size != _size:
		_size = _port.size
		step = 0
		_take()
		return
	_time += delta
	if _time < 0.0:
		return
	_spent += RenderingServer.viewport_get_measured_render_time_gpu(_port.get_viewport_rid())
	_frames += 1
	if _time < LOOK_FOR or _frames < 10:
		return
	if _spent / _frames > ENOUGH and step < STEPS.size() - 1:
		step += 1
		_take()
	else:
		_start_again(0.0)


func _take() -> void:
	var now: Array = STEPS[step]
	_port.scaling_3d_scale = now[0]
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH if now[1] and StageLight.rich() else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	_light.air.ssil_enabled = now[2] and StageLight.rich()
	_start_again(-0.4 if step else -1.5)


func _start_again(from: float) -> void:
	_time = from
	_spent = 0.0
	_frames = 0
