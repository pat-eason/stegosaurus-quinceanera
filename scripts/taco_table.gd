class_name TacoTable
extends Node3D
## Abuela's taco spread on a skirted table.

## The first plate stays when the rest have been eaten.
var plates: Array[Node3D] = []

var _tilt := 0.0
var _speed := 0.0


func _ready() -> void:
	var cloth := Felt.patterned(Felt.Pattern.GINGHAM, Pantry.CREAM, Pantry.BERRY, 9.0)
	Felt.add(self, Pantry.turned([0, 270, 300, 270, 345, 255, 360, 140, 385, 10], 13, 30), cloth)
	var topper := Felt.patterned(Felt.Pattern.FLORAL, Color("f6ab29"), Pantry.CREAM, 9.0, false, Pantry.BERRY)
	Felt.add(self, Pantry.turned([0, 285, 330, 283, 375, 250, 390, 200], 18, 14), topper)
	Felt.stitch_ring(self, Vector3.UP * 0.216, 0.392, 36, Vector3(0.031, 0.014, 0.014))
	var plate_mesh := Pantry.turned([0, 15, 97, 16, 129, 32, 143, 30, 145, 21, 100, 0])
	var glaze := Pantry.plain("227c83")
	var tortilla := Felt.patterned(Felt.Pattern.DOTS, Color("ffd064"), Color("db8e37"), 29.0)
	var shell := Pantry.turned([0, 12, 118, 10, 134, 0, 118, -10, 0, -12], 7, 3)
	var greens := Felt.patterned(Felt.Pattern.DOTS, Color("7eb832"), Color("b5df44"), 34.0)
	var ruffle := Pantry.turned([0, 11, 33, 12, 43, 0, 32, -10, 0, -9], 6, 10)
	var tomato := Pantry.plain("ee3021")
	var cheddar := Pantry.plain("fff298")
	var dice := Felt.box(Vector3(0.039, 0.037, 0.041))
	var strip := Felt.box(Vector3(0.066, 0.013, 0.017))
	for i in 4:
		var plate := Node3D.new()
		plate.position = Vector3(-0.147 if i % 2 == 0 else 0.147, 0.285, 0.147 if i < 2 else -0.147)
		plate.rotation_degrees.y = [-12, 26, -22, 15][i]
		add_child(plate)
		plates.append(plate)
		Felt.add(plate, plate_mesh, glaze)
		Felt.stitch_ring(plate, Vector3.UP * 0.032, 0.135, 20, Vector3(0.024, 0.008, 0.008))
		if i == 0:
			_crumbs(plate, tortilla, tomato)
			continue
		# Two curved flaps flare apart around the filling.
		Pantry.batch(plate, shell, tortilla, [
			Pantry.pose(Vector3(0, 0.075, 0.052), Vector3(68, 0, 0), Vector3(1, 1, 0.58)),
			Pantry.pose(Vector3(0, 0.075, -0.052), Vector3(-68, 0, 0), Vector3(1, 1, 0.58)),
			Pantry.pose(Vector3(0, 0.032, 0), Vector3.ZERO, Vector3(0.83, 1.4, 0.47))])
		var seam: Array[Transform3D] = []
		var flap := Pantry.pose(Vector3(0, 0.075, 0.052), Vector3(68, 0, 0))
		for j in 13:
			var angle := j * PI / 12
			var edge := Vector3(0.117 * cos(angle), 0.011, -0.066 * sin(angle))
			seam.append(flap * Pantry.pose(edge, Vector3(0, 90 + rad_to_deg(angle), 0)))
		Felt.stitches(plate, seam, Vector3(0.018, 0.007, 0.007))
		var leaves: Array[Transform3D] = []
		var cubes: Array[Transform3D] = []
		var shreds: Array[Transform3D] = []
		for k in 9:
			var x := (k - 4) * 0.029
			var y := 0.143 - 2.9 * x * x + 0.007 * sin(k * 3.4 + i)
			var side := 1 if k % 2 else -1
			leaves.append(Pantry.pose(Vector3(x, y, side * 0.031), Vector3(side * 34, k * 55, k * 8 - 29)))
			cubes.append(Pantry.pose(Vector3(x, y + 0.024, -side * 0.024), Vector3(16, k * 46 + i * 47, 19)))
			shreds.append(Pantry.pose(Vector3(x, y + 0.042, side * 0.015), Vector3(k * 11, side * 49 + k * 14 + i * 17, 9)))
		Pantry.batch(plate, ruffle, greens, leaves)
		Pantry.batch(plate, dice, tomato, cubes)
		Pantry.batch(plate, strip, cheddar, shreds)
	var salsa := Pantry.make(&"salsa")
	salsa.position.y = 0.285
	salsa.scale = Vector3.ONE * 0.248
	add_child(salsa)
	_limes()


func _crumbs(plate: Node3D, tortilla: Material, tomato: Material) -> void:
	var crumbs: Array[Transform3D] = []
	for i in 8:
		var p := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (0.028 + i * 0.01)
		crumbs.append(Pantry.pose(p + Vector3.UP * 0.023, Vector3(0, i * 67, 0), Vector3(1 + i % 3, 1, 1)))
	Pantry.batch(plate, Felt.box(Vector3(0.01, 0.012, 0.017)), tortilla, crumbs)
	Felt.add(plate, Felt.ball(0.034), tomato, Vector3(-0.032, 0.017, 0.019), Vector3(1.5, 0.12, 0.58), Vector3(0, 27, 0))


func _limes() -> void:
	var rind := Pantry.plain("49952f")
	var flesh := Pantry.plain("c3e950")
	var wedge := PrismMesh.new()
	wedge.size = Vector3(0.084, 0.055, 0.063)
	var skins: Array[Transform3D] = []
	var centers: Array[Transform3D] = []
	var pith: Array[Transform3D] = []
	for side: int in [-1, 1]:
		var at := Vector3(0, 0.321, side * 0.282)
		var turn := Vector3(-32, side * 17, 0)
		var skin := Pantry.pose(at, turn)
		skins.append(skin)
		for half: int in [-1, 1]:
			pith.append(skin * Pantry.pose(Vector3(half * 0.007, -0.005, 0.033), Vector3(0, 0, 90 + half * 25)))
		centers.append(Pantry.pose(at, turn, Vector3(0.79, 0.8, 1.04)))
	Pantry.batch(self, wedge, rind, skins)
	Pantry.batch(self, wedge, flesh, centers)
	Felt.stitches(self, pith, Vector3(0.033, 0.005, 0.005))


## Sets the plates rattling.
func wobble(_amount: float) -> void:
	_speed += _amount


func _process(delta: float) -> void:
	if not Pace.ticks(delta) or Pace.delta <= 0.0 or (_tilt == 0.0 and _speed == 0.0):
		return
	var step := minf(Pace.delta, 0.034)
	_speed -= (_tilt * 178.0 + _speed * 6.0) * step
	_tilt = clampf(_tilt + _speed * step, -0.19, 0.19)
	if absf(_tilt) + absf(_speed) < 0.001:
		_tilt = 0.0
		_speed = 0.0
	for i in plates.size():
		plates[i].rotation.z = _tilt if i % 2 else -_tilt
		plates[i].rotation.x = _tilt * (0.45 if i < 2 else -0.45)
		plates[i].position.y = 0.285 + absf(_tilt) * 0.123
