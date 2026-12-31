class_name StageLight
extends Node3D
## The studio around the play set: one big warm lamp up on the left with soft
## shadows, a rosy edge light from behind, and a softbox sky that fills the rest.
## Computers and consoles add contact shadows and light bouncing between cloths.
## Phones keep the same lamps without them.

const LAMP_WAY := Vector3(-0.70, 0.60, 0.30)

var lamp := DirectionalLight3D.new()
var edge := DirectionalLight3D.new()
var air := Environment.new()


## True where the renderer can afford contact shadows and bounced light.
static func rich() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


func _init(backdrop := Color("8a5a3c")) -> void:
	lamp.light_color = Color("ffe3bd")
	lamp.light_energy = 1.7
	lamp.light_specular = 0.7
	lamp.basis = Basis.looking_at(-LAMP_WAY)
	lamp.light_angular_distance = 1.5 # A softbox, so shadows start crisp and melt as they go.
	lamp.shadow_enabled = true
	lamp.shadow_opacity = 0.94
	lamp.shadow_blur = 1.0 if rich() else 2.4
	lamp.shadow_bias = 0.04
	lamp.shadow_normal_bias = 1.2
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	lamp.directional_shadow_fade_start = 1.0
	add_child(lamp)
	edge.light_color = Color("ffb59a")
	edge.light_energy = 0.42
	edge.rotation_degrees = Vector3(-24, 146, 0)
	edge.light_specular = 0.6
	add_child(edge)
	air.background_mode = Environment.BG_COLOR
	air.background_color = backdrop
	var sky := Sky.new()
	var studio := ShaderMaterial.new()
	studio.shader = preload("res://shaders/studio.gdshader")
	sky.sky_material = studio
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	air.sky = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.ambient_light_energy = 0.25
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 0.84
	air.tonemap_white = 2.2
	air.glow_enabled = true
	air.glow_intensity = 0.35
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 1.0
	air.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	if rich():
		air.ssao_enabled = true
		air.ssao_radius = 0.8
		air.ssao_intensity = 5.0
		air.ssao_power = 1.4
		air.ssao_light_affect = 0.55
		air.ssil_enabled = true
		air.ssil_radius = 1.8
		air.ssil_intensity = 0.6
	var holder := WorldEnvironment.new()
	holder.environment = air
	add_child(holder)


## Keeps the whole shadow map on what the camera can see of the set.
func reach(camera: Camera3D, at: Vector3, wide: float) -> void:
	lamp.directional_shadow_max_distance = camera.global_position.distance_to(at) + wide
