class_name HallParty
extends FixUp
## The payoff: the hall before and after, then the family comes through the
## doors one by one and finds the things this player put there.

## Who loves what, and what they say when they find it. The first match wins,
## so everyone tries to talk about something different.
const LOVES := {
	&"abuela": {
		"photo_frame": "That's Estela at three weeks. She bit the photographer.",
		"photo_string": "All of us! Even the cousin we don't talk about.",
		"wall_quilt": "Every square is somebody. That one is me. The good one.",
		"marigold_pot": "Marigolds. Now it smells like a real party.",
		"vase": "Real roses! I checked. I ate one.",
		"teacups": "Finally, somebody put out the good cups.",
		"armchair": "This chair and I have an understanding.",
	},
	&"papa": {
		"heels_box": "Her first heels. I'm not crying. It's the dust. There is no dust.",
		"last_doll": "Her last doll. She was this big. She was THIS big.",
		"guitar": "I know three songs. She has asked me not to.",
		"tiara_cushion": "I polished it myself. Nine times.",
		"stage": "I will give a short speech. It is forty pages.",
	},
	&"tia": {
		"sun_mirror": "Who is that? Oh, it's me. Hello, gorgeous.",
		"mirror": "Who is that? Oh, it's me. Hello, gorgeous.",
		"paper_fans": "Fans! Plural! Somebody here has taste.",
		"ribbon_swag": "Bows. Yes. More bows. Is there a bigger bow?",
		"flower_arch": "I'll be entering through this. Repeatedly.",
		"fairy_lights": "This lighting takes ten years off. Nobody move the lights.",
	},
	&"primo": {
		"cake_tower": "I'm only guarding it. With my face.",
		"cupcakes": "There were seven when I got here. Nobody count.",
		"pan_dulce": "Conchas! I'll take the one in front. And the ones behind it.",
		"candy_jar": "The lid was already open. By me.",
		"punch_cups": "I can balance ten of these. I've done four.",
		"pinata": "I would never hit a star. I would hug it very fast.",
	},
	&"cousins": {
		"plush_dino": "He's ours now. We named him Kevin.",
		"balloons": "If all three of us hold on, do we fly?",
		"cushion_pile": "It's not a pile. It's a castle.",
		"gift_pile": "This one rattles. This one also rattles.",
		"gift_big": "We think it's another cousin.",
		"trunk": "One of us is inside. Guess which.",
	},
	&"madrina": {
		"tiara_cushion": "I chose this crown the day she was born.",
		"candle_stand": "Fifteen candles, fifteen people she loves. This is a fine start.",
		"candles": "Fifteen candles, fifteen people she loves. This is a fine start.",
		"xv_medallion": "Quince años. Where did they go?",
		"bouquet": "She'll carry these. And drop them. And carry them.",
		"flower_hoop": "Every petal stitched by hand. I can tell. I counted.",
	},
	&"tio": {
		"armchair": "I'll just rest my eyes. For the whole party.",
		"jukebox": "Does it play the slow ones? It should only play the slow ones.",
		"rug_round": "A rug. Soft. Good. Good night.",
		"lamp": "Could somebody turn it down? Lower. Lower. Perfect.",
		"cactus": "We have the same haircut.",
	},
}
const ORDER: Array[StringName] = [&"abuela", &"papa", &"tia", &"primo", &"cousins", &"madrina", &"tio"]
const CALLED := {&"abuela": "Abuela", &"papa": "Papá", &"tia": "Tía", &"primo": "Primo", &"cousins": "The cousins", &"madrina": "Madrina", &"tio": "Tío"}
const BEFORE := "user://hall_before.jpg"

static var _before: Image

var _guests := {}
var _estela: Estela
var _bowl: PunchBowl
var _confetti: CPUParticles3D
var _watched := Vector3.INF
var _take := 0
var _tweens: Array[Tween] = []
var _finale := false
var _cards: Array[Control] = []


func _ready() -> void:
	super()
	_photograph_before()


## The very first look at the dust, kept until the family comes.
func _photograph_before() -> void:
	if cleaned() > 0:
		if not _before and Party.keep and FileAccess.file_exists(BEFORE):
			_before = Image.load_from_file(BEFORE)
		return
	await wait(0.65) # Once the hall has finished popping up.
	if cleaned() == 0 and doing == Job.CLEAN:
		_before = stage().photo()
		if _before and Party.keep:
			_before.save_jpg(BEFORE, 0.85)


func focus_point() -> Vector3:
	return _watched if _watched != Vector3.INF else super()


# --- Buttons ----------------------------------------------------------------

func main_button() -> Array:
	if doing != Job.PARTY:
		return super()
	return ["Next hall", "location", true] if _finale else ["Skip ahead", "play", true]


func side_button() -> Array:
	return ["Keep decorating", "decorations", true] if doing == Job.PARTY else super()


func main() -> void:
	if doing != Job.PARTY:
		_welcome()
	elif _finale:
		Party.made.hall = {"number": (hall.number + 1) % Hall.NAMES.size(), "box": _box, "things": [], "clean": []}
		_before = null
		Party.save()
		game.go(&"hall")
	else:
		_skip()


func side() -> void:
	if doing == Job.PARTY:
		_send_home()
		switch_to(Job.DECORATE)
	else:
		super()


func confirm() -> void:
	if doing == Job.PARTY:
		main()
	else:
		super()


func back() -> bool:
	if doing == Job.PARTY:
		side()
		return true
	return super()


func hint() -> String:
	return "Shh. I'm enjoying myself." if doing == Job.PARTY else super()


func prompts() -> Array:
	return [] if doing == Job.PARTY else super()


func press(at: Vector2) -> void:
	if doing == Job.PARTY: # Everybody likes being poked.
		var places := {}
		for who: StringName in _guests:
			places[who] = _guests[who].position + Vector3(0, 0.5, 0)
		var who: Variant = pick(places, at, 0.1)
		if who:
			_guests[who].boing(4.0)
			Sounds.play(&"boing", 1.2)
		return
	super(at)


func drag(at: Vector2) -> void:
	if doing != Job.PARTY:
		super(at)


func release(at: Vector2) -> void:
	if doing != Job.PARTY:
		super(at)


# --- Waiting and moving -----------------------------------------------------

## Waits for a moment of the party. False once it was skipped or ended.
func _beat(seconds: float, take: int) -> bool:
	await wait(seconds)
	return is_inside_tree() and take == _take


func _tween(node: Node) -> Tween:
	var tween := node.create_tween()
	_tweens.append(tween)
	return tween


func _halt() -> void:
	_take += 1
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	for card in _cards:
		card.queue_free()
	_cards.clear()
	_watched = Vector3.INF


func _look_at(points: Array[Vector3], margin: float, seconds := 0.9) -> void:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	middle = box.get_center()
	pitch = -36.0
	reach = Vector2(box.size.x + margin * 1.6, box.size.z * 0.5 + box.size.y + margin)
	stage().frame(seconds)


func _wide_shot(seconds := 0.9) -> void:
	_frame_hall()
	reach = Vector2(8.9, 6.4)
	middle += Vector3(0, -0.1, 0.45) # The punch bowl stands out in front.
	stage().frame(seconds)


# --- The party --------------------------------------------------------------

func _welcome() -> void:
	switch_to(Job.PARTY)
	_zoom = 1.0
	stage().zoom = 1.0
	_take += 1
	var take := _take
	_finale = false
	changed.emit()
	game.quiet()
	_frame_hall()
	stage().frame(0.0)
	if not await _beat(0.25, take):
		return
	await _before_and_after(take)
	if take != _take:
		return
	_bowl = PunchBowl.new()
	add_child(_bowl)
	_bowl.position = Vector3(-3.0, -0.1, 3.95)
	Sounds.party(true)
	_open_doors(1.35)
	Sounds.play(&"fold", 0.7)
	if not await _beat(0.6, take):
		return
	var spoken := []
	for who in ORDER:
		await _arrive(who, spoken, take)
		if take != _take:
			return
	await _entrance(take)


## Two photos from the same spot, laid side by side on the table.
func _before_and_after(take: int) -> void:
	var after := stage().photo()
	if not _before or not after:
		return
	Sounds.play(&"snip", 0.6)
	game.flash()
	for i in 2:
		var picture: Image = [_before, after][i].duplicate()
		picture.resize(720, roundi(720.0 * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
		var card := FeltPatch.new(&"milk")
		var wide := stage().size.x * 0.42
		var list := Cloth.column(4)
		list.add_child(Cloth.picture(ImageTexture.create_from_image(picture), Vector2(wide, wide * picture.get_height() / picture.get_width())))
		var words := Cloth.label(["Before", "After"][i], &"heading", Cloth.color(&"rosa"))
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(words)
		card.padding = Vector4(12, 12, 12, 10)
		card.fill(list)
		stage().add_child(card)
		_cards.append(card)
		card.size = card.get_combined_minimum_size()
		var room := stage().size
		var to := Vector2(room.x * (0.27 if i == 0 else 0.73) - card.size.x / 2, (room.y - card.size.y) / 2)
		card.pivot_offset = card.size / 2
		card.rotation_degrees = -2.5 if i == 0 else 2.0
		card.position = to + Vector2(0, room.y)
		_tween(card).tween_property(card, "position", to, 0.5).set_delay(0.15 + i * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 2:
		if not await _beat(0.45 if i == 0 else 0.7, take):
			return
		Sounds.play(&"paper", 1.0 + i * 0.15)
	if not await _beat(3.2, take):
		return
	for card in _cards:
		_tween(card).tween_property(card, "position:y", stage().size.y * 1.1, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	await _beat(0.4, take)
	if take == _take:
		for card in _cards:
			card.queue_free()
		_cards.clear()


func _open_doors(angle: float) -> void:
	for thing in things:
		if thing.kind == "door":
			for side: Array in [["left", 1.0], ["right", -1.0]]:
				var leaf := _nodes[thing.id].find_child(side[0], true, false) as Node3D
				if leaf:
					leaf.create_tween().tween_property(leaf, "rotation:y", -angle * side[1], 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Something they love that nobody has talked about yet, or anything the player
## put up, or nothing at all. Returns [the thing or null, what they say].
func _favorite(who: StringName, spoken: Array) -> Array:
	for wants_new: bool in [true, false]:
		for kind: String in LOVES[who]:
			for thing in things:
				var from_player: bool = thing.family == "decor"
				if thing.kind == kind and from_player == wants_new and thing.id not in spoken and (from_player or _dusty[thing.id].done if _dusty.has(thing.id) else true):
					return [thing, LOVES[who][kind]]
	var left := decorations().filter(func(thing: Dictionary) -> bool: return thing.id not in spoken)
	if not left.is_empty():
		var thing: Dictionary = left.pick_random()
		return [thing, ["Look at that! %s! Right there!", "%s. I have no notes.", "Who put this here? %s? I love them."].pick_random() % Decor.LIST[thing.kind].name]
	return [null, ["So much room. We could dance. We could ALL dance.", "It's very honest, this hall.", "I like it. It echoes. Hello! Hello!"].pick_random()]


func _guest(who: StringName) -> Guest:
	var guest := Guest.create(who)
	add_child(guest)
	guest.position = Vector3(0, 0, -2.75)
	guest.rotation.y = PI
	_guests[who] = guest
	return guest


## Hops across the floor, facing the way they go.
func _hop_to(node: Node3D, to: Vector3, take: int, step := 0.75) -> bool:
	var from := node.position
	var count := maxi(ceili(from.distance_to(to) / step), 1)
	var facing := atan2(-(to - from).x, -(to - from).z)
	if from.distance_to(to) > 0.1:
		_tween(node).tween_property(node, "rotation:y", node.rotation.y + angle_difference(node.rotation.y, facing), 0.12)
	for i in count:
		_tweens.append(hop(node, from.lerp(to, (i + 1.0) / count), 0.2, 0.22))
		if i % 2 == 0:
			Sounds.play(&"pat", 1.15)
		if not await _beat(0.22, take):
			return false
	return true


func _face(node: Node3D, at: Vector3, share := 1.0) -> void:
	var way := at - node.position
	var facing := lerp_angle(PI, atan2(-way.x, -way.z), share)
	_tween(node).tween_property(node, "rotation:y", node.rotation.y + angle_difference(node.rotation.y, facing), 0.2)


func _taken(but: StringName = &"") -> Array:
	var spots := []
	for who: StringName in _guests:
		if who != but:
			spots.append(_guests[who].get_meta(&"spot", _guests[who].position))
	return spots


func _arrive(who: StringName, spoken: Array, take: int) -> void:
	var guest := _guest(who)
	guest.boing(3.0)
	var found := _favorite(who, spoken)
	var there := Vector3(0, 0, 0.8)
	if found[0]:
		spoken.append(found[0].id)
		there = _nodes[found[0].id].global_position
	var beside := Vector3(there.x + (1.05 if there.x < 0 else -1.05), 0, clampf(there.z + 0.55, -2.0, 2.5))
	var spot := free_spot(beside, 0.42, _taken())
	guest.set_meta(&"spot", spot)
	_watched = there
	_look_at([there + Vector3(0, 0.5, 0), spot + Vector3(0, 0.9, 0), spot], 1.9)
	if not await _hop_to(guest, spot, take, 0.9):
		return
	_face(guest, there, 0.55)
	guest.look_at_point(there)
	if found[0]:
		pop(_nodes[found[0].id], 0.14)
	guest.boing(3.5)
	Sounds.play(&"chime" if found[0] else &"hmm", 1.1)
	guest.feel(Puppet.Mood.MET)
	say(CALLED[who], found[1], &"plain", 4.0)
	await _beat(2.7, take)


## The widest bit of open floor, for a very big twirl.
func _dance_spot() -> Vector3:
	var best := Vector3(0, 0, 0.8)
	var widest := -INF
	for i in 13:
		for j in 9:
			var spot := Vector3(-2.7 + i * 0.45, 0, -1.4 + j * 0.42)
			var gap := 3.0
			for thing in things:
				gap = minf(gap, _gap(thing, spot))
			gap -= spot.distance_to(Vector3(0, 0, 0.7)) * 0.12
			if gap > widest:
				widest = gap
				best = spot
	return best


func _entrance(take: int) -> void:
	var spot := _dance_spot()
	var points: Array[Vector3] = [spot, Vector3(0, 0.8, -2.6)]
	_look_at(points, 2.6)
	_watched = spot
	Sounds.play(&"fanfare")
	_estela = dressed_estela()
	_estela.position = Vector3(0, 0, -2.75)
	_estela.rotation.y = PI
	for who: StringName in _guests: # Everybody clears the dance floor.
		var guest: Guest = _guests[who]
		if guest.position.distance_to(spot) < 1.7 and who != &"primo":
			var aside := free_spot(spot + (guest.position - spot + Vector3(0.01, 0, 0)).normalized() * 2.0, 0.42, _taken(who) + [spot, spot])
			guest.set_meta(&"spot", aside)
			_hop_to(guest, aside, take)
		guest.look_at_point(spot + Vector3(0, 0.9, 0))
	if not await _hop_to(_estela, spot, take, 0.7):
		return
	_estela.cheering = true
	_tween(_estela).tween_property(_estela, "rotation:y", PI, 0.3)
	say("Estela", ["You did all this? For ME? I'm going to twirl. I'm twirling!", "It's perfect. It's PERFECT. Everybody watch this!"].pick_random(), &"done", 5.0)
	if not await _beat(2.2, take):
		return
	await _gag(spot, take)
	if take == _take:
		_celebrate()


## Primo gets a front row seat. It ends the way it always ends, and he loves it.
func _gag(spot: Vector3, take: int) -> void:
	var primo: Guest = _guests[&"primo"]
	var doll := primo.puppet() as Primo
	var beside := spot + Vector3(1.05, 0, 0.35)
	var points: Array[Vector3] = [spot, beside, _bowl.position, spot + Vector3(0, 1.7, 0)]
	_look_at(points, 1.3)
	primo.set_meta(&"spot", beside)
	if not await _hop_to(primo, beside, take):
		return
	_face(primo, spot, 0.5)
	say("Primo", "Best spot in the house!", &"plain", 2.5)
	if not await _beat(1.1, take):
		return
	Sounds.play(&"whoosh")
	var contact := atan2(beside.x - spot.x, beside.z - spot.z) + TAU
	_tween(_estela).tween_property(_estela, "rotation:y", PI + TAU, 0.9).set_trans(Tween.TRANS_SINE)
	if not await _beat(0.9, take):
		return
	_estela.rotation.y = PI
	_estela.cheering = false
	_estela.striking = true
	Sounds.play(&"whoosh", 1.2)
	_tween(_estela).tween_property(_estela, "rotation:y", contact, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _beat(0.42, take):
		return
	Sounds.play(&"bonk")
	Controls.buzz(1.0, 0.25)
	doll.flung = true
	primo.feel(Puppet.Mood.LIMP)
	primo.carried = true
	_estela.striking = false
	_tween(_estela).tween_property(_estela, "rotation:y", PI + TAU, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var from := primo.position
	var to := _bowl.position + Vector3(0, PunchBowl.SURFACE - 0.25, 0)
	var way := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	_watched = _bowl.position
	_tween(primo).tween_method(func(t: float) -> void:
		var tip := Basis(Vector3.UP.cross(way), 0.35 + t * (TAU + PI - 0.35)) * Basis(Vector3.UP, PI)
		var hips := Vector3(0, 0.4, 0)
		primo.transform = Transform3D(tip, from.lerp(to, t) + Vector3(0, 6.0 * t * (1.0 - t), 0) + hips - tip * hips), 0.0, 1.0, 0.95)
	if not await _beat(0.95, take):
		return
	Sounds.play(&"splash")
	Controls.buzz(1.0, 0.4)
	_bowl.splash(1.0)
	primo.visible = false
	for who: StringName in _guests:
		_guests[who].boing(-3.5)
	if not await _beat(1.0, take):
		return
	_bowl.bubble()
	Sounds.play(&"blub")
	if not await _beat(0.6, take):
		return
	_soak(primo)
	Sounds.play(&"pop", 0.7)
	if not await _beat(0.7, take):
		return
	say("Primo", "AGAIN!", &"done", 4.0)
	await _beat(1.3, take)


## Primo sitting happily in the punch, where he stays.
func _soak(primo: Guest) -> void:
	var doll := primo.puppet() as Primo
	doll.flung = false
	doll.soaked = true
	primo.visible = true
	primo.feel(Puppet.Mood.MET)
	primo.transform = Transform3D(Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.UP, PI * 0.96), _bowl.position + Vector3(0, PunchBowl.SURFACE - 0.5, 0.22))
	_bowl.splash(0.12)


func _celebrate() -> void:
	_finale = true
	_watched = Vector3.INF
	_wide_shot(1.2)
	Sounds.play(&"fanfare")
	if not _confetti:
		_confetti = make_confetti(Vector3(0, 2.6, 0.4), Vector3(3.6, 0.2, 2.6))
	_confetti.restart()
	_estela.cheering = true
	for who: StringName in _guests:
		_guests[who].look_at_point(_estela.position + Vector3(0, 0.9, 0))
		if who != &"primo":
			_guests[who].dancing = true
			_face(_guests[who], _estela.position, 0.4)
	for thing in things:
		if thing.on < 0 and randf() < 0.6:
			pop(_nodes[thing.id], 0.08)
	say("Estela", "Best. Quinceañera. EVER. Nobody touch anything. I want to live here.", &"done", 14.0)
	changed.emit()


## Everybody straight to their place, and the dancing.
func _skip() -> void:
	_halt()
	if not _bowl:
		_bowl = PunchBowl.new()
		add_child(_bowl)
		_bowl.position = Vector3(-3.0, -0.1, 3.95)
	Sounds.party(true)
	_open_doors(1.35)
	var spot := _dance_spot()
	if not _estela:
		_estela = dressed_estela()
	_estela.striking = false
	_estela.position = spot
	_estela.rotation.y = PI
	for who in ORDER:
		var guest: Guest = _guests[who] if _guests.has(who) else _guest(who)
		guest.feel(Puppet.Mood.MET)
		if who == &"primo":
			guest.carried = false
			_soak(guest)
			continue
		var near: Vector3 = guest.get_meta(&"spot", spot + Vector3(2.0, 0, 0).rotated(Vector3.UP, ORDER.find(who) * 0.9))
		if near.distance_to(spot) < 1.5:
			near = spot + (near - spot + Vector3(0.01, 0, 0)).normalized() * 1.8
		guest.position = free_spot(near, 0.42, _taken(who) + [spot, spot])
		guest.set_meta(&"spot", guest.position)
	_celebrate()


func _send_home() -> void:
	_halt()
	for who: StringName in _guests:
		_guests[who].queue_free()
	_guests.clear()
	for node: Node in [_estela, _bowl]:
		if node:
			node.queue_free()
	_estela = null
	_bowl = null
	_finale = false
	_open_doors(0.0)
	Sounds.party(false)
	game.quiet()
	_frame_hall()
