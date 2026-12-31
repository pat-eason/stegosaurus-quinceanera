class_name Activity
extends Node3D
## One thing to do at the craft table. The game asks it what to show and tells
## it which named actions were pressed. Each activity also handles pointing.

## The buttons or prompts need another look.
signal changed
## The choices beside the stage need to be built again.
signal rebuild
## Finished, so go back to the planning table.
signal left

var game: Game
## What the camera looks at, and how much of the table fits around it.
var middle := Vector3(0, 0.2, 0)
var reach := Vector2(6.6, 5.4)
var pitch := -46.0
var turned := -9.0
## How much of the picture stays in focus, as a share of its height from the
## middle. Work laid out flat needs all of it sharp.
var sharp := 0.42
## How shallow the lens is, for portraits. At 0 only the tilt-shift blurs.
var depth := 0.0
## Fills the screen with the stage, with no tray beside it.
var wide := false
## Room at the bottom of the screen for things the activity floats there itself.
var shelf := 0.0
## How much higher still speech has to float to clear them.
var clutter := 0.0


func heading() -> String:
	return ""


func area() -> Rect2:
	return Rect2(Vector2.ZERO, reach)


## How far the player got and what they are busy with, for the play log.
func progress() -> String:
	return ""


func job() -> String:
	return "playing"


func focus_point() -> Vector3:
	return middle


## Fills the panel beside the stage.
func fill_tray(_tray: VBoxContainer) -> void:
	pass


## The marigold button: words, icon, and whether it can be pressed.
func main_button() -> Array:
	return ["", "", false]


func main() -> void:
	pass


## The quieter button beside it, or an empty text for none.
func side_button() -> Array:
	return ["", "", false]


func side() -> void:
	pass


## What the buttons do on the stage right now, as [action, words].
func prompts() -> Array:
	return []


## Handles a direction. False lets the highlight move off the stage.
func move(_way: Vector2i) -> bool:
	return false


## Where the highlight goes from a control, for activities with buttons of their
## own on the stage. Null leaves it to the game.
func next_to(_from: Control, _way: Vector2i) -> Control:
	return null


func confirm() -> void:
	pass


func turn(_way: int) -> void:
	pass


## True if backing out meant something here, such as putting a piece down.
func back() -> bool:
	return false


func can_undo() -> bool:
	return false


func undo() -> void:
	pass


## Abuela's next hint. She starts vague and ends up simply telling you.
func hint() -> String:
	return ""


## The highlight arrived on the stage or left it.
func watch(_steering: bool) -> void:
	pass


func press(_at: Vector2) -> void:
	pass


func drag(_at: Vector2) -> void:
	pass


func release(_at: Vector2) -> void:
	pass


## The mouse wheel or a trackpad. Down is positive.
func wheel(_by: float) -> void:
	pass


# --- Shared helpers ---------------------------------------------------------

## Estela in whatever the player has sewn for her.
func dressed_estela() -> Estela:
	var estela := Estela.new()
	add_child(estela)
	if Party.has(&"dress"):
		var gown := Gown.new()
		estela.add_child(gown)
		gown.wear(estela, Party.made)
	return estela


## The entry closest to a screen point, or null if none is within reach.
## Reach is a share of the stage's height, so fingers get the same help anywhere.
func pick(places: Dictionary, at: Vector2, within := 0.1) -> Variant:
	var found: Variant = null
	var least := maxf(within * stage().size.y, 30.0)
	for key: Variant in places:
		var gap := stage().to_screen(places[key]).distance_to(at)
		if gap < least:
			least = gap
			found = key
	return found


## A stitched hoop that shows where the highlight is.
func make_hoop(radius: float) -> Node3D:
	var hoop := Node3D.new()
	add_child(hoop)
	var ring := TorusMesh.new()
	ring.inner_radius = radius * 0.9
	ring.outer_radius = radius * 1.08
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Cloth.color(&"rosa")
	Felt.add(hoop, ring, mat, Vector3(0, 0.03, 0), Vector3(1, 0.5, 1))
	Felt.stitch_ring(hoop, Vector3(0, 0.05, 0), radius * 0.99, 18, Vector3(radius * 0.17, 0.028, 0.028))
	hoop.visible = false
	return hoop


## Slides something to a new spot with a little hop.
func hop(node: Node3D, to: Vector3, seconds := 0.35, height := 0.3) -> Tween:
	if Party.settings.calm:
		height = 0.0
	var from := node.position
	var tween := node.create_tween()
	tween.tween_method(func(t: float) -> void:
		node.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * height, 0), 0.0, 1.0, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween


func pop(node: Node3D, amount := 0.25) -> void:
	if Party.settings.calm:
		return
	node.scale = Vector3(1.0 + amount, 1.0 - amount, 1.0 + amount)
	node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Paper confetti over an area, thrown with restart().
func make_confetti(at: Vector3, over: Vector3) -> CPUParticles3D:
	var confetti := CPUParticles3D.new()
	confetti.emitting = false
	confetti.one_shot = true
	confetti.amount = 220
	confetti.lifetime = 3.2
	confetti.explosiveness = 0.9
	confetti.position = at
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confetti.emission_box_extents = over
	confetti.spread = 60.0
	confetti.initial_velocity_min = 1.0
	confetti.initial_velocity_max = 2.6
	confetti.gravity = Vector3(0, -2.6, 0)
	confetti.angular_velocity_min = -300.0
	confetti.angular_velocity_max = 300.0
	var paper := BoxMesh.new()
	paper.size = Vector3(0.10, 0.014, 0.07)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	paper.material = mat
	confetti.mesh = paper
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray([PlaySet.CORAL, PlaySet.GOLD, PlaySet.TEAL, PlaySet.LILAC])
	confetti.color_initial_ramp = colors
	add_child(confetti)
	return confetti


func stage() -> StageView:
	return game.stage


func say(who: String, words: String, mood := &"plain", seconds := 6.0) -> void:
	game.say(who, words, mood, seconds)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## The entry nearest in a direction, for snapping a highlight between spots.
static func nearest(spots: Array, from: int, way: Vector2i) -> int:
	var best := from
	var least := INF
	for i in spots.size():
		if i == from:
			continue
		var gap: Vector2 = spots[i] - spots[from]
		var along := gap.dot(Vector2(way))
		if along <= 0.05:
			continue
		var cost := along + absf(gap.dot(Vector2(way).orthogonal())) * 2.2
		if cost < least:
			least = cost
			best = i
	return best
