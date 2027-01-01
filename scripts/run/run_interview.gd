class_name RunInterview
extends Activity
## Everybody drops by the clean hall to say what they want. Estela says one
## thing and her tail says another. The family says exactly what it wants, at
## length.

const HAND := Vector3(0, 0, -0.9)
## What Estela is asked: the word in her file, where the choice is kept, and
## the two things on offer. The first is what her tail wants.
const ASKED := [
	["Dress", "dress", ["gown", "The big gown"], ["short", "The small dress"]],
	["Music", "music", ["records", "Abuelo’s records"], ["dj", "A DJ"]],
	["Flowers", "flowers", ["marigolds", "Marigolds"], ["none", "No flowers"]],
	["Her tail", "tail", ["ribbon", "A ribbon"], ["coat", "A little coat"]],
	["The food", "food", ["pan_dulce", "Pan dulce"], ["cupcakes", "Cupcakes"], ["candy_jar", "A jar of candy"]],
]
## Her face for each question: brave, too bright, letting it go, ashamed.
const FACES: Array[StringName] = [&"apologetic", &"happy", &"sad", &"embarrassed"]
## And the family's, for those with a face that can show it.
const FEELINGS := {
	&"abuela": {"opener": &"sly", "seat": &"unimpressed", "see": &"sad", "ask": &"embarrassed", "right": &"proud"},
	&"papa": {"opener": &"startled", "walk": &"teary", "near:food": &"embarrassed"},
	&"tia": {"opener": &"suspicious", "near:stripes": &"smug"},
	&"primo": {"opener": &"embarrassed", "far:flowers": &"itching"},
	&"madrina": {"opener": &"gracious", "near:cake": &"modest", "far:music": &"expectant"},
	&"tio": {"opener": &"one_eye", "alone": &"bashful"},
}
const CARD := 4 # Abuela's question, off a card she put her coffee on.
const CARD_SAYS := "Beside the cake:\n\n1. It’s sweet, but\n    it’s bread\n2. A shell on top\n3. "
const CARD_ASKS := "I wrote down what goes beside the cake. Then I put my coffee on it. You have young eyes. What does it say?"
const CARD_WRONG := "No. Look at the third one. What do you think I was doing with the coffee?"
const CARD_RIGHT := "Pan dulce. That’s it. One for everybody, and two for whoever wrote the card."
const FAMILY: Array[StringName] = [&"abuela", &"papa", &"tia", &"primo", &"cousins", &"madrina", &"tio"]
const COLORS := {&"abuela": &"petal", &"papa": &"sky", &"tia": &"petal", &"primo": &"sky", &"cousins": &"marigold", &"madrina": &"petal", &"tio": &"sky"}

var _steps: Array = []
var _at := 0
var _who: Node3D
var _estela: Estela
var _props := Node3D.new()
var _line := Talk.new()
var _answers := FeltPatch.soft(&"milk", &"blob")
var _since := 0.0
var _choices: Array[FeltButton] = []
var _wide_in := 0.0 # Until the camera backs away from her face.
var _talking := 0.0
var _clock := 0.0
var _true_side := 0
var _was_reading := false
var _relieved := false # She just got what her tail wanted.
var _stain: Node3D
var _under: Label3D


func _init() -> void:
	wide = true
	pitch = -13.0
	turned = 0.0
	middle = Vector3(0, 0.62, 0)
	reach = Vector2(4.6, 2.35)
	sharp = 0.6
	shelf = 150.0


func _ready() -> void:
	add_child(RunHall.open(Run.made().get("decor", {})))
	add_child(_props)
	for over: Control in [_line, _answers]:
		stage().add_child(over)
		tree_exiting.connect(over.queue_free)
	_answers.mouse_filter = Control.MOUSE_FILTER_STOP
	_answers.visible = false
	_line.pressed.connect(_carry_on)
	shelf = 118.0 if Cloth.compact else 176.0
	var cast := Run.text("estela_cast")
	for i in CARD:
		_steps.append({"who": &"estela", "ask": i, "words": cast.estela.wants[i][1]})
	for guest in FAMILY:
		var facts := _facts(guest)
		_steps.append({"who": guest, "words": facts.opener, "wish": "opener"})
		for wish: String in HallRules.WISHES[String(guest)]:
			_steps.append({"who": guest, "words": clue(guest, wish), "wish": wish})
		if guest == &"abuela":
			_steps.append({"who": guest, "ask": CARD, "words": CARD_ASKS, "wish": "ask"})
			_steps.append({"who": guest, "words": CARD_RIGHT, "wish": "right"})
	_steps.append({"who": &"estela", "words": cast.estela.lines[2]})
	_at = clampi(int(Run.made().get("asked", 0)), 0, _steps.size() - 1)
	_show.call_deferred()


static func _facts(who: StringName) -> Dictionary:
	for guest: Dictionary in Run.text("estela_cast").guests:
		if guest.id == String(who):
			return guest
	return {}


## A guest's own words for one of their wishes.
static func clue(who: StringName, wish: String) -> String:
	var cast := Run.text("estela_cast")
	var key := "%s:%s" % [who, wish]
	if cast.hall_clues.has(key):
		return cast.hall_clues[key]
	var facts := _facts(who)
	if facts.is_empty():
		return ""
	var old: String = {"near:balloons": "near:stripes", "far:garland": "far:flowers"}.get(wish, wish)
	return facts.clues.get(old, facts.opener)


func heading() -> String:
	return "Meet the family"


func progress() -> String:
	return "%d of %d heard" % [_at, _steps.size()]


func job() -> String:
	return "interviewing"


func focus_point() -> Vector3:
	return Vector3(0, middle.y, 0.25)


# --- One question at a time -------------------------------------------------

func _show() -> void:
	var step: Dictionary = _steps[_at]
	var new_face: bool = _at == 0 or not _who or _who.get_meta(&"who") != step.who
	if new_face:
		_welcome(step.who)
	var reading: bool = step.get("ask", -1) == CARD
	if reading:
		_wide_in = 0.0
		depth = 0.6
		middle = Vector3(-0.35, 0.72, 0.1)
		reach = Vector2(3.0, 1.75)
		pitch = -6.0
		turned = 0.0
		stage().frame(0.7)
	elif new_face or step.who == &"estela" or _was_reading:
		_look_closer(step.who)
	_was_reading = reading
	_talking = float(String(step.words).length()) / 30.0
	if _who is Guest and _who.speak(step.words, FEELINGS.get(step.who, {}).get(step.get("wish", ""), &"")):
		_talking = 0.0
	for old in _props.get_children():
		old.queue_free()
	_choices.clear()
	_true_side = 0
	var asking := step.has("ask")
	if reading:
		_read_card()
	elif asking:
		_offer(ASKED[step.ask])
	elif _who is Guest:
		_who.boing(3.0)
	if _estela:
		_estela.cheering = false
		_estela.speak(step.words, FACES[step.ask] if asking else &"happy")
		if _relieved:
			_estela.flash(&"delighted", 1.2)
	_relieved = false
	Sounds.play(&"pop", 1.1)
	_write(step, asking)
	Run.made()["asked"] = _at
	Party.save()
	changed.emit()
	rebuild.emit()


## Close enough to read a face. Estela says her line in close-up too, and then
## the camera backs away and shows what her tail thinks of it.
func _look_closer(who: StringName) -> void:
	var small := who == &"cousins"
	depth = 1.0
	if who == &"estela":
		_wide_in = 0.0 if Party.settings.calm else 2.3
		if _wide_in > 0.0:
			middle = Vector3(0, 0.74, 0.3)
			reach = Vector2(1.7, 0.92)
			pitch = -5.0
			turned = -7.0
		else:
			_back_away(0.0)
			return
	else:
		_wide_in = 0.0
		middle = Vector3(0, {&"cousins": 0.36, &"tio": 0.50, &"abuela": 0.74}.get(who, 0.88), 0)
		reach = Vector2(1.15, 0.56) if small else Vector2(1.25, 0.78)
		pitch = -5.0
		turned = -8.0 if hash(who) % 2 else 8.0 # Nobody is filmed square on.
	stage().frame(0.7)


func _back_away(seconds := 1.1) -> void:
	depth = 0.35
	middle = Vector3(0, 0.62, 0)
	reach = Vector2(4.6, 2.35)
	pitch = -11.0
	turned = 0.0
	stage().frame(seconds)


## Hops in from the door, and whoever was there hops off.
func _welcome(who: StringName) -> void:
	if _who:
		var old := _who
		hop(old, Vector3(5.2, 0, 0.4), 0.7, 0.5).tween_callback(old.queue_free)
	_estela = null
	if who == &"estela":
		_estela = Estela.new()
		_who = _estela
	else:
		_who = Guest.create(who)
	add_child(_who)
	_who.set_meta(&"who", who)
	if who == &"estela" and Run.pick("tail") == "ribbon":
		Run.dress(_estela)
	_who.rotation.y = PI
	_who.position = Vector3(-4.8, 0, -0.4)
	hop(_who, Vector3.ZERO, 0.75, 0.45)
	if _who is Guest:
		_who.asleep = false


func _write(step: Dictionary, asking: bool) -> void:
	var named: String = "Estela" if step.who == &"estela" else "Primo Chuy" if step.who == &"primo" else _facts(step.who).get("name", Placement.NAMES[step.who])
	_since = 0.0
	_line.more = not asking and _at < _steps.size() - 1
	_line.tell(named, step.words, step.who == &"estela")
	_answers.visible = asking
	if asking:
		var column := Cloth.column(0)
		var of: Array = ASKED[step.ask]
		for i: int in ([3, 2, 4] if step.ask == CARD else [2, 3] if step.ask % 2 else [3, 2]):
			var button := FeltButton.line(of[i][1], &"longer")
			button.pressed.connect(_choose.bind(of[1], of[i][0], i == 2))
			column.add_child(button)
			_choices.append(button)
		FeltButton.gather(_choices.duplicate())
		_answers.padding = Vector4(22, 10, 34, 12) if Cloth.compact else Vector4(28, 14, 44, 16)
		_answers.fill(column)
		_answers.refresh()
	if Controls.steers() and asking:
		_choices[0].grab_focus.call_deferred()
	elif Controls.steers():
		stage().grab_focus.call_deferred()
	_lay_out()


## What is said lies low in the middle, and the answers just over its right end.
func _lay_out() -> void:
	var hushed := game.talking()
	_line.visible = not hushed
	_answers.visible = not hushed and not _choices.is_empty()
	game.seat(_line)
	_answers.size = _answers.get_combined_minimum_size()
	_answers.position = Vector2(_line.position.x + _line.size.x - _answers.size.x * 0.66, _line.position.y - _answers.size.y + (2.0 if Cloth.compact else 6.0)).round()
	_answers.position.x = minf(_answers.position.x, stage().size.x - _answers.size.x - 20.0)


func _process(delta: float) -> void:
	_since += delta
	_lay_out()
	var eye := stage().camera.global_position
	if _wide_in > 0.0:
		_wide_in -= delta
		if _wide_in <= 0.0:
			_back_away()
	if _talking > 0.0:
		_talking -= delta
		if _who is Guest and int(_talking * 6.0) != int((_talking + delta) * 6.0):
			_who.boing(1.1 if int(_talking * 6.0) % 2 else -0.9)
	if _who is Guest:
		_who.look_at_point(eye)
	if not _estela:
		return
	_clock += delta
	if _true_side == 0:
		_estela.look_at_point(eye)
		_estela.tail_swing = sin(_clock * 5.0) * 0.18
		return
	# Her face stays polite and turns to the other one. Her tail does not.
	_estela.look_at_point(Vector3(-_true_side * 1.6, 0.6, 1.8))
	var giving_in := smoothstep(0.8, 1.6, _clock)
	_estela.rotation.y = PI + _true_side * -0.62 * giving_in
	# Now and then her eyes slip over to what she wants.
	var peeking := giving_in >= 1.0 and fmod(_clock, 3.4) < 0.9
	if peeking:
		_estela.face.watching = Vector3(_true_side * 1.55, 0.6, -0.4)
	_estela.tail_swing = _true_side * -0.10 + sin(_clock * 9.0) * 0.16 * giving_in


func _choose(what: String, value: String, right: bool) -> void:
	if what == "food" and not right: # She doesn't mind. She helps.
		Sounds.play(&"pat")
		_line.tell(_facts(&"abuela").name, CARD_WRONG, false)
		_talking = 0.0 if _who is Guest and _who.speak(CARD_WRONG, &"unimpressed") else CARD_WRONG.length() / 30.0
		_wipe_card()
		_lay_out()
		return
	Run.choose(what, value)
	Sounds.play(&"chime" if right else &"pat")
	if right:
		Controls.buzz(0.4)
	_relieved = right
	_go_on()


func _go_on() -> void:
	if _at >= _steps.size() - 1:
		Run.made()["asked"] = 0
		Run.next(game)
		return
	_at += 1
	_show()


func main_button() -> Array:
	return ["Decorate", "decorations", true] if not _steps.is_empty() and _at == _steps.size() - 1 else ["", "", false]


func main() -> void:
	if _choices.is_empty():
		_go_on()


## A tap anywhere, or the button, once there was time to see who it is.
func _carry_on() -> void:
	if _choices.is_empty() and _since > 0.25 and _at < _steps.size() - 1:
		_go_on()


func side_button() -> Array:
	return ["", "", false]


func can_undo() -> bool:
	return _at > 0


func undo_words() -> String:
	return "Hear the last one again"


func undo() -> void:
	_at -= 1
	_show()


func confirm() -> void:
	if _at == _steps.size() - 1:
		main()
	else:
		_carry_on()


func move(_way: Vector2i) -> bool:
	return false


func next_to(from: Control, way: Vector2i) -> Control:
	if _choices.is_empty():
		return null
	if from == stage():
		return _choices[0]
	var here := _choices.find(from)
	return _choices[clampi(here + way.y, 0, _choices.size() - 1)] if here >= 0 else null


func prompts() -> Array:
	return [[&"confirm", "Choose" if not _choices.is_empty() else "Decorate" if _at == _steps.size() - 1 else "Go on"]]


func press(_point: Vector2) -> void:
	_carry_on()


func hint() -> String:
	if _steps[_at].get("ask", -1) == CARD:
		return "It’s bread, it has a shell, and I was drinking coffee. I’m not saying another word."
	if _steps[_at].has("ask"):
		return "Don’t listen to her. Watch the other end."
	return "Remember what they say. You’ll be the one finding them a place."


# --- What Estela is offered -------------------------------------------------

func _offer(of: Array) -> void:
	_clock = 0.0
	# The buttons are in the same order as the things: left, then right.
	var first := ASKED.find(of) % 2 == 1
	for i in 2:
		var right_one := (i == 0) == first
		var side := -1 if i == 0 else 1
		var piece := _prop(of[1], (of[2] if right_one else of[3])[0])
		_props.add_child(piece)
		piece.position = Vector3(side * 1.55, 0, -0.75)
		pop(piece, 0.4)
		if right_one:
			_true_side = side


## Her recipe card on a little easel. The last line is under the coffee.
func _read_card() -> void:
	var card := Node3D.new()
	_props.add_child(card)
	card.position = Vector3(-1.35, 0, 0.25)
	card.rotation_degrees.y = 10.0
	var wood := Felt.material(Color("bd8d5c"), false)
	for side: int in [-1, 1]:
		Felt.add(card, Felt.pill(0.03, 1.5), wood, Vector3(side * 0.42, 0.7, -0.07), Vector3.ONE, Vector3(-8, 0, side * 6))
	Felt.add(card, Felt.pill(0.035, 1.25), wood, Vector3(0, 0.31, 0.03), Vector3.ONE, Vector3(0, 0, 90))
	var page := Node3D.new()
	page.position = Vector3(0, 0.89, 0)
	page.rotation_degrees.x = -6.0
	card.add_child(page)
	Felt.add(page, Felt.box(Vector3(1.3, 1.1, 0.03)), Felt.material(Color("fbf0d6"), false), Vector3.ZERO)
	_handwrite(page, CARD_SAYS, Vector3(-0.57, 0.46, 0.022))
	_under = _handwrite(page, "Dunk it in coffee", Vector3(-0.42, -0.155, 0.022))
	_under.visible = false
	_stain = Node3D.new()
	page.add_child(_stain)
	for blot: Array in [[Vector2(0.02, -0.265), 0.095], [Vector2(-0.27, -0.26), 0.09], [Vector2(-0.13, -0.275), 0.1], [Vector2(0.28, -0.26), 0.095], [Vector2(0.15, -0.28), 0.1], [Vector2(0.43, -0.34), 0.045], [Vector2(0.54, -0.44), 0.06]]:
		Felt.add(_stain, Cutout.extrude(Cutout.circle(blot[1], 40), 0.012), Felt.material(Color("8a5a38"), false), Vector3(blot[0].x, blot[0].y, 0.02), Vector3.ONE, Vector3(90, 0, 0))
	pop(card, 0.4)


func _handwrite(page: Node3D, words: String, at: Vector3) -> Label3D:
	var line := Label3D.new()
	line.text = words
	line.font = Cloth.PUFF
	line.font_size = 80
	line.pixel_size = 0.0016
	line.outline_size = 0
	line.modulate = Cloth.color(&"words")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	line.offset = Vector2.ZERO
	line.position = at
	page.add_child(line)
	return line


## The coffee thins out enough to read through.
func _wipe_card() -> void:
	if not is_instance_valid(_stain):
		return
	_stain.visible = false
	_under.visible = true


func _prop(what: String, value: String) -> Node3D:
	match what:
		"music":
			if value == "records":
				return Things.make("hall", "jukebox", 0)
			return _speakers()
		"flowers":
			return Things.make("decor", "marigold_pot" if value == "marigolds" else "cactus", 0)
		"tail":
			var piece := Node3D.new()
			var stand := Things.make("decor", "stool", 0)
			piece.add_child(stand)
			if value == "ribbon":
				var bow := Run.ribbon(2.3)
				bow.position.y = 0.78
				bow.rotation.y = 0.0
				piece.add_child(bow)
			else:
				Felt.add(piece, Felt.lathe([Vector2(0.0, 0.42), Vector2(0.13, 0.42), Vector2(0.2, 0.2), Vector2(0.26, 0.0)], 7, 0.02), Felt.patterned(Felt.Pattern.GINGHAM, Color("8a8f98"), Color("6e737d"), 5.0), Vector3(0, 0.45, 0))
				for i in 3:
					Felt.add(piece, Felt.ball(0.028), Felt.material(Color("3a1733"), false), Vector3(0, 0.56 + i * 0.1, 0.24 - i * 0.03))
			return piece
	return _dress(value == "gown")


## Her two dresses on wooden stands. The big one has the tiers she wears.
func _dress(big: bool) -> Node3D:
	var piece := Node3D.new()
	var wood := Felt.material(Color("bd8d5c"), false)
	var main := Color("ee86a4") if big else Color("7fd0ba")
	var gold := Color("f0a52a")
	Felt.add(piece, Felt.pill(0.025, 1.3), wood, Vector3(0, 0.65, -0.05))
	Felt.add(piece, Felt.pill(0.022, 0.5), wood, Vector3(0, 1.2, 0), Vector3.ONE, Vector3(0, 0, 90))
	Felt.add(piece, Felt.lathe([Vector2(0.03, 0.05), Vector2(0.24, 0.03), Vector2(0.25, 0.0)], 0, 0, 24), wood, Vector3.ZERO)
	# The bodice, whipped at the waist.
	Felt.add(piece, Felt.lathe([Vector2(0.11, 1.2), Vector2(0.17, 1.08), Vector2(0.18, 0.98), Vector2(0.13, 0.82)], 0, 0, 28), Felt.material(main, false), Vector3.ZERO)
	Felt.stitch_ring(piece, Vector3(0, 0.98, 0), 0.182, 16, Vector3(0.045, 0.011, 0.011), true)
	var waist := Finery.edge(Vector2(0.13, 0.13), 0.13, 160)
	if big:
		Finery.skirt(piece, "tulle", Color("f7a9bd"), waist, 0.62, 0.03, 0.62, 26, 0.03)
		Finery.skirt(piece, "satin", gold, waist, 0.72, 0.15, 0.50, 16, 0.03, 8, 0.05)
		Finery.hem_sequins(piece, waist, 0.72, 0.15, 0.50, 16, 0.03, 8, 0.05, 1, 0.012)
		Finery.skirt(piece, "tulle", Color("f7a9bd"), waist, 0.76, 0.30, 0.44, 26, 0.03)
		Finery.skirt(piece, "satin", gold, waist, 0.80, 0.42, 0.34, 14, 0.026, 7, 0.05)
		Finery.hem_sequins(piece, waist, 0.80, 0.42, 0.34, 14, 0.026, 7, 0.05, 1, 0.012)
		Finery.skirt(piece, "satin", main, waist, 0.85, 0.62, 0.22, 12, 0.02, 6, 0.05)
		Finery.hem_sequins(piece, waist, 0.85, 0.62, 0.22, 12, 0.02, 6, 0.05, 1, 0.012)
	else:
		Finery.skirt(piece, "tulle", Color("d9f4ea"), waist, 0.70, 0.42, 0.24, 18, 0.02)
		Finery.skirt(piece, "satin", main, waist, 0.84, 0.50, 0.20, 12, 0.02)
		Finery.hem_sequins(piece, waist, 0.84, 0.50, 0.20, 12, 0.02, 0, 0.0, 2, 0.011)
	for side: int in [-1, 1]:
		Felt.add(piece, Felt.ball(0.11 if big else 0.07), Felt.material(main.lightened(0.12), false), Vector3(side * 0.2, 1.1, 0), Vector3(1.0, 0.85, 1.0))
	Finery.bow(piece, Vector3(0, 0.86, 0.16), 0.26 if big else 0.17, main.lightened(0.2) if big else gold)
	return piece


func _speakers() -> Node3D:
	return Plush.make("speaker")
