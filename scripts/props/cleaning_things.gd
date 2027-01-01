class_name CleaningThings
extends HallThings
## Tools with a job each, and the mess left by the last party.


static func build(id: String, look := 0) -> Node3D:
	if Plush.has(id):
		return Plush.make(id, look)
	var kit := CleaningThings.new()
	kit.part.name = id
	kit.call("_build_" + id, look)
	Felt.merge(kit.part)
	for child: Node3D in kit.part.get_children():
		child.show()
	return kit.part


# --- Rubbish ----------------------------------------------------------------

const PARTY_COLORS := [ROSE, JADE, GOLD, "a05aca", "f28a5b"]


func _build_cup(look: int) -> void:
	var c: String = PARTY_COLORS[look % 5]
	_tube(c, Vector3(0, .085, 0), .085, .062, .2, Vector3(86, 0, look * 40), 12)
	_tube(MILK, Vector3(0, .085, .01), .088, .084, .03, Vector3(86, 0, look * 40), 12)


func _build_plate(look: int) -> void:
	_running(Vector3(0, .04, 0), .153, 12, Vector3(.041, .011, .014), ROSE)
	_put(MILK, Felt.lathe([Vector2(0, .02), Vector2(.12, .02), Vector2(.17, .045), Vector2(.175, .02), Vector2(0, 0)], 12, .008, 28), Vector3.ZERO)
	_oval(HONEY, Vector3(.03, .04, 0), Vector3(.12, .06, .09), 0, 8)
	_oval(PARTY_COLORS[look % 5], Vector3(-.05, .035, .04), Vector3(.06, .035, .05), 0, 6)


func _build_napkin(look: int) -> void:
	for i in 5:
		_oval([MILK, "f7d5dc"][i % 2], Vector3(sin(i * 2.3 + look) * .05, .06 + .02 * (i % 3), cos(i * 2.3) * .05), Vector3(.13, .1, .12), i * 40, 6 if i%2 else 5)


func _build_streamer(look: int) -> void:
	var c: String = PARTY_COLORS[(look + 2) % 5]
	for i in 22:
		var a := i * .62
		_box(c if i % 4 else MILK, Vector3((i - 11) * .02, .05 + sin(a) * .045, cos(a) * .07), Vector3(.05, .012, .05), rad_to_deg(sin(a)))


func _build_balloon_skin(look: int) -> void:
	var c: String = PARTY_COLORS[(look + 1) % 5]
	_oval(c, Vector3(0, .02, 0), Vector3(.24, .035, .14), 0, 10)
	_oval(c, Vector3(.13, .025, .03), Vector3(.12, .04, .08), 0, 8)
	_tube(MILK, Vector3(-.14, .02, 0), .018, .03, .04, Vector3(0, 0, 90), 8)
	for i in 6:
		_box(MILK, Vector3(-.18 - i * .03, .012, sin(i * 1.3) * .025), Vector3(.034, .01, .01))


func _build_bag(_look: int) -> void:
	_put("4c4560", Felt.lathe([Vector2(.22, .52), Vector2(.2, .47), Vector2(.256, .34), Vector2(.27, .21), Vector2(.254, .105), Vector2(.188, .026), Vector2(0, 0)], 9, .014, 32), Vector3.ZERO)
	_put("6a6184", Felt.lathe([Vector2(.17, .49), Vector2(.24, .54), Vector2(.25, .5), Vector2(.21, .46)], 9, .012, 27), Vector3.ZERO)
	_put("2c2638", Felt.lathe([Vector2(0, .44), Vector2(.218, .47)], 0, 0, 20), Vector3.ZERO)
	_running(Vector3(0, .502, 0), .243, 14, Vector3(.016, .044, .028))
	_soft(JADE, Vector3(0, .236, .259), Vector3(.22, .176, .034), -10)
	_stud(Vector3(0, .24, .278), .056)


func _build_tied_bag(_look: int) -> void:
	_put("4c4560", Felt.lathe([Vector2(0, .5), Vector2(.05, .5), Vector2(.17, .43), Vector2(.28, .27), Vector2(.29, .14), Vector2(.2, .02), Vector2(0, 0)], 9, .016, 36), Vector3.ZERO)
	_tube(GOLD, Vector3(0, .5, 0), .05, .05, .04, Vector3.ZERO, 10)
	for s in [-1, 1]:
		_oval("6a6184", Vector3(s * .09, .57, 0), Vector3(.17, .1, .06), s * 32, 10)
	_soft(JADE, Vector3(0, .2, .296), Vector3(.2, .15, .034), -10)
	_stud(Vector3(0, .2, .315), .05)


# --- Tools ------------------------------------------------------------------

func _build_dustpan(_look: int) -> void:
	_box(JADE, Vector3(0, .012, 0), Vector3(.62, .024, .42))
	_soft(MINT, Vector3(0, .09, -.2), Vector3(.62, .16, .04))
	for s in [-1, 1]:
		_box(MINT, Vector3(s * .3, .06, -.02), Vector3(.03, .11, .4))
	_tube(HONEY, Vector3(0, .145, -.34), .035, .03, .32, Vector3(70, 0, 0), 10)
	_sew(Vector3(0, .13, -.178), .52, 9)


func _build_mop(_look: int) -> void:
	_handle(.2)
	_joint("head", Vector3(0, .2, 0), func() -> void:
		_oval(ROSE, Vector3.ZERO, Vector3(.28, .13, .19), 0, 14)
		_stud(Vector3(0, .023, .115), .044)
		Felt.stitch_ring(part, Vector3(0, .0, 0), .118, 14, Vector3(.035, .01, .01), true)
		for i in 21:
			var a := i * 2.4
			var out := .06 + .012 * (i % 9)
			_hank([MILK, "ebc7a1", "ffffff"][i % 3], Vector3(sin(a) * out * 1.5, -.1, cos(a) * out), Vector3(.076, .207+.014*sin(i), .074), sin(a)*35)
	)


func _build_bucket(_look: int) -> void:
	_put(GOLD, Felt.lathe([Vector2(.25, .34), Vector2(.27, .37), Vector2(.29, .35), Vector2(.22, .02), Vector2(0, 0)], 0, 0, 28), Vector3.ZERO)
	_put(JADE, Felt.lathe([Vector2(.287, .3), Vector2(.292, .26), Vector2(.28, .22)], 0, 0, 28), Vector3.ZERO)
	Felt.stitch_ring(part, Vector3(0, .26, 0), .295, 26, Vector3(.045, .012, .012))
	_flower(Vector3(0, .15, .262), .07, ROSE)
	for i in 18: # The handle.
		var a := PI * i / 17.0
		_oval(MILK, Vector3(cos(a) * .28, .36 + sin(a) * .1, .12 + sin(a) * .16), Vector3(.066, .055, .076), 0, 6)


func _build_vacuum_head(_look: int) -> void:
	_box(WINE, Vector3(0, .05, 0), Vector3(.5, .08, .2))
	_oval(ROSE, Vector3(0, .095, 0), Vector3(.46, .055, .17), 0, 6)
	_box(GOLD, Vector3(0, .06, -.105), Vector3(.46, .03, .02))
	_tube(JADE, Vector3(0, .3, .16), .034, .03, .5, Vector3(35, 0, 0), 10)


## A small round animal with a long nose, more or less.
func _build_vacuum(_look: int) -> void:
	_oval(ROSE, Vector3(0, .25, 0), Vector3(.46, .4, .56), 0, 16)
	_oval(MILK, Vector3(0, .24, 0), Vector3(.475, .09, .575), 0, 14)
	_oval(WINE, Vector3(0, .43, .06), Vector3(.2, .07, .2), 0, 10)
	Felt.stitch_ring(part, Vector3(0, .248, 0), .235, 22, Vector3(.046, .016, .016), true, Color(WINE))
	var seam := part.get_child(-1) as MultiMeshInstance3D
	seam.scale.z = 1.2
	_tube(DARK, Vector3(0, .09, .12), .038, .038, .38, Vector3(0, 0, 90), 8)
	_oval(MINT, Vector3(.13, .4, .1), Vector3(.17, .07, .17), -32, 10)
	Felt.button(part, Vector3(-.12, .41, .13), Vector3(20, 0, 24), .045, Color(GOLD))
	Finery.bow(part, Vector3(0, .32, .3), .2, Color(GOLD))
	for s in [-1, 1]:
		_tube(DARK, Vector3(s * .2, .09, .12), .09, .09, .06, Vector3(0, 0, 90), 12)
		_tube(GOLD, Vector3(s * .235, .09, .12), .04, .04, .02, Vector3(0, 0, 90), 8)
		_oval("ffffff", Vector3(s * .1, .378, -.192), Vector3(.15, .155, .121), 0, 10)
		_oval("2b1a2c", Vector3(s * .1 - .012, .395, -.248), Vector3(.077, .085, .046), 0, 8)
		_oval(MILK, Vector3(s*.1-.023, .412, -.27), Vector3(.024, .024, .012), 0, 6)
		_oval("ff9979", Vector3(s*.142, .304, -.209), Vector3(.072, .038, .029), s*12)
	_oval(MINT, Vector3(0, .24, -.303), Vector3(.159, .153, .085), 0, 10)
	_tube(DARK, Vector3(0, .24, -.345), .045, .045, .012, FACE, 10)
	_tube(JADE, Vector3(0, .24, -.29), .06, .05, .08, FACE, 10)


func _build_sock(_look: int) -> void:
	_oval(GOLD, Vector3(0, .03, 0), Vector3(.13, .06, .26), 0, 8)
	_oval(GOLD, Vector3(.06, .03, .13), Vector3(.19, .06, .12), 0, 8)
	for i in 3:
		_oval(ROSE, Vector3(0, .039, -.078 + i * .06), Vector3(.129, .047, .033), 0, 6)


func _build_spray(_look: int) -> void:
	_put(MINT, Felt.lathe([Vector2(.04, .3), Vector2(.05, .27), Vector2(.11, .2), Vector2(.11, .02), Vector2(0, 0)], 0, 0, 16), Vector3.ZERO)
	_soft(ROSE, Vector3(0, .34, .02), Vector3(.07, .07, .16))
	_box(ROSE, Vector3(0, .28, .07), Vector3(.03, .1, .03), 10)
	_flower(Vector3(0, .12, .112), .06, ROSE)


## The old carpet, which was a nice one once.
func _build_carpet(_look: int) -> void:
	_box(WINE, Vector3(0, .008, 0), Vector3(3.0, .016, 2.1))
	_box("d98a2e", Vector3(0, .014, 0), Vector3(2.86, .012, 1.96))
	_box("0f7a78", Vector3(0, .017, 0), Vector3(2.66, .012, 1.76))
	for i in 9:
		for s in [-1, 1]:
			_flower_flat(Vector3((i - 4) * .33, .026, s * .74), .085, ROSE if i % 2 else MILK)
	for i in 4:
		for s in [-1, 1]:
			_flower_flat(Vector3(s * 1.2, .026, (i - 1.5) * .34), .085, MILK if i % 2 else GOLD)
	for ring: Array in [[.62, GOLD], [.54, ROSE], [.36, MILK]]:
		_put(ring[1], Cutout.extrude(Cutout.circle(ring[0], 48, 10, ring[0] * .09), .012), Vector3(0, .019 + .003 * (.62 - ring[0]) * 10, 0))
	_flower_flat(Vector3(0, .042, 0), .26, "a05aca")
	for s in [-1, 1]:
		for i in 26:
			_box(MILK, Vector3(s * 1.54, .008, (i - 12.5) * .08), Vector3(.1, .01, .03))


func _flower_flat(p: Vector3, r: float, c: String) -> void:
	for i in 6:
		var a := TAU * i / 6
		_oval(c, p + Vector3(sin(a), 0, cos(a)) * r * .55, Vector3(r * .7, .012, r * .7), 0, 8)
	_oval(GOLD, p + Vector3(0, .004, 0), Vector3(r * .5, .014, r * .5), 0, 8)
