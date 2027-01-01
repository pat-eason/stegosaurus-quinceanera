class_name PartyShow
extends Placement
## Acts out the plan: Estela's entrance, her twirl, and every way it can go
## wrong. The rules decide what happens. This only makes it worth watching.

const TOLD := {
	&"bonk": ["Estela", "%s! I'm so sorry! My tail does that!"],
	&"petals": ["Estela", "The flowers! I can put them back. Can I put them back?"],
	&"sneeze": ["Primo", "Ah… ah… ACHÚ! …Sorry, everyone."],
	&"cannot_see": ["Abuela", "Ah, much better. Best seat in the house."],
	&"pop": ["Estela", "They were very nice balloons. They were."],
	&"clash": ["Tía", "I am POLKA. I am a POLKA DOT."],
	&"tripped": ["Papá", "I'm fine! The shoes are fine! Has anybody seen the shoes?"],
	&"missing_stripes": ["Tía", "I regret nothing. The view is lovely."],
}


## What Abuela says when it all goes right, one for each puzzle.
const WINS := [
	"She missed me! I saw everything. Every single second.",
	"She missed everybody. I'm not crying, you're crying.",
	"Her first heels. Look at him. Look at her. Pass me a tissue.",
	"That one goes over the fireplace. Nobody blinked. Nobody popped.",
]

## Where the camera's height sits on somebody's face.
const FACE := Vector3(0, 0.82, 0)

## The very top of a head of hair, or a hat, where a duck could sit.
const TOPS := {&"papa": Vector3(0, 1.19, 0.03), &"abuela": Vector3(0.02, 1.11, 0), &"tia": Vector3(0, 1.165, 0.07),
	&"madrina": Vector3(0, 1.13, -0.06), &"tio": Vector3(0, 0.63, -0.22)}

## Bits stuck to somebody, to be picked off afterwards.
var _stuck: Array[Node] = []


## Acts out the plan. The same plan always goes the same way, and only the
## first thing to go wrong plays in full.
func _perform() -> void:
	if not _full() or state != State.PLANNING:
		return
	_let_go()
	_arrange(false)
	_take += 1
	var take := _take
	state = State.PLAYING
	_found = rules.mishaps(plan)
	_point()
	Party.made.tries += 1
	Party.save()
	Sounds.party(true)
	_thinking = 0.01
	game.quiet()
	rebuild.emit()
	_clear(_threads)
	var first: StringName = _found[0][0] if not _found.is_empty() else &""
	if first == &"sneeze":
		await _sneeze(_found[0][1], take)
		return
	if first == &"clash":
		await _clash(take)
		return
	stage().film.roll(room.bounds().position.y)
	game.watching = stage().film.rolling
	_thought.allow(not stage().film.rolling)
	if stage().film.rolling and _nodes.has(&"flowers"): # No pollen across the lens.
		var none: Array[Vector3] = []
		(_nodes[&"flowers"] as FlowerVase).puffing = none
	if not await _entrance(take):
		return
	if first != &"bonk": # Only this one is a whole film so far.
		_wrap()
	if first in [&"bonk", &"petals", &"pop"]:
		await _twirl(_found[0][1], take)
		return
	if not await _spin(PI, PI + TAU, 1.5, take):
		return
	match first:
		&"cannot_see": await _climb(take)
		&"tripped": await _trip(take)
		&"missing_stripes": await _float_away(take)
		_: await _party(take)


## Something worth a photo is happening right now.
func _caught(_moment: StringName) -> void:
	pass


func _wrap() -> void:
	_thought.allow(true)
	stage().film.finish()
	game.watching = false
	stage().frame(0.0)


## Everything that could stand between the camera and somebody.
func _in_the_way(except: Array) -> Array:
	var list := []
	for node: Node3D in _nodes.values() + [_estela, _bowl]:
		if node in except:
			continue
		if node == _bowl:
			list.append([node.position, 0.85, 0.6])
		elif node == _estela:
			list.append([node.position, 0.9, 1.3]) # And all that gown.
		else:
			list.append([node.position, 0.65 if node == _nodes.get(&"tia") else 0.45, 1.3]) # All that hair.
	return list


## A close-up that creeps in on somebody's face.
func _close_up(who: Node3D, wanted: Vector3, far := Vector2(2.1, 1.7), lens := Vector2(28, 28), seconds := 1.2, height := 0.82) -> void:
	var face := who.position + Vector3(0, height, 0)
	var eye := stage().film.stand(face, far.x, face.y + 0.12, wanted, [face], _in_the_way([who]), 1.6)
	stage().film.shot(func(t: float) -> Vector3: return face + (eye - face) * lerpf(1.0, far.y / far.x, t),
		func(_t: float) -> Vector3: return face, lens, seconds)


## A wider one on a spot, from wherever everything in `see` can be seen.
func _look_in(heart: Vector3, far: Vector2, see: Array, stars: Array, lens := Vector2(36, 33), seconds := 2.5) -> void:
	var eye := stage().film.stand(heart, far.x, heart.y + 0.45, Vector3(0.2, 0, 1), see, _in_the_way(stars), 0.5)
	stage().film.shot(func(t: float) -> Vector3: return heart + (eye - heart) * lerpf(1.0, far.y / far.x, t),
		func(_t: float) -> Vector3: return heart, lens, seconds)


## Shows the final picture, with a thread from cause to victim, until the
## player is ready to fix it.
func _trouble(disaster: StringName, take: int) -> void:
	state = State.TROUBLE
	Controls.buzz(0.4, 0.2)
	var told: Array = TOLD.get(disaster, ["Estela", "Oh no."])
	var victim: StringName = _found[0][1]
	var words: String = told[1]
	if disaster == &"bonk":
		words = words % String(NAMES[victim]).to_upper()
	rebuild.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	if take != _take:
		return
	var fresh := Scrapbook.paste(photo_name(disaster, victim), stage().photo())
	Sounds.play(&"snip", 0.6) # The camera.
	say(told[0], words + ("  (New scrapbook photo!)" if fresh else ""), &"fix", 60.0)


## Each guest in the punch is a photo of its own.
static func photo_name(disaster: StringName, victim: StringName) -> StringName:
	if disaster == &"bonk" and victim != &"primo":
		return StringName("placing_bonk_%s" % victim)
	return StringName("placing_%s" % disaster)


static func photo_names() -> Array:
	var names: Array = TOLD.keys().map(func(d: StringName) -> StringName: return StringName("placing_%s" % d))
	for guest: StringName in [&"abuela", &"papa", &"tia"]:
		names.append(photo_name(&"bonk", guest))
	return names


func stop() -> void:
	_take += 1
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_wrap()
	Sounds.play(&"fold", 0.8)
	game.quiet()
	state = State.PLANNING
	Sounds.party(false)
	_flying = null
	_watched = Vector3.INF
	_clear(_leftovers)
	_estela.gesture = {}
	for bit in _stuck:
		bit.queue_free()
	_stuck.clear()
	_bowl.dry()
	for piece: StringName in _nodes:
		var node: Node3D = _nodes[piece]
		node.transform = Transform3D(Basis(Vector3.UP, PI), node.position)
		if node is Guest:
			node.calm()
			if node.puppet() is Primo:
				var primo: Primo = node.puppet()
				primo.flung = false
				primo.soaked = false
				primo.hanging = false
				primo.sneeze = 0.0
				primo.sniff = 0.0
				primo.hat_lift = 0.0
		else:
			node.regrow()
			node.visible = true
		node.boing(4.0) # Shaking it off.
	_moods.clear()
	for piece in rules.pieces:
		_moods[piece] = [-1, Vector2i(-1, -1)]
	_estela_waits()
	_frame_room()
	_arrange()
	_point()
	rebuild.emit()
	if Controls.steers():
		if not _found.is_empty() and plan.has(_found[0][1]):
			_at = rules.spots.find(plan[_found[0][1]])
		stage().grab_focus()


func _entrance(take: int) -> bool:
	var path := room.carpet()
	var filmed := stage().film.rolling
	var stroll := 0.55 if filmed else 0.42
	if filmed: # Over her shoulder, as the party opens up ahead of her.
		var ahead := (path[-1] - path[0]).normalized() if path.size() > 1 else Vector3.FORWARD
		var side := Vector3(-ahead.z, 0, ahead.x)
		stage().film.shot(func(t: float) -> Vector3: return _estela.position - ahead * lerpf(3.4, 2.7, t) + side * lerpf(1.5, 0.7, t) + Vector3(0, lerpf(0.75, 1.5, t), 0),
			func(_t: float) -> Vector3: return _estela.position + ahead * 0.9 + Vector3(0, 0.65, 0), Vector2(36, 32), 3.0,
			{"loose": 0.22, "focus": func(_t: float) -> Vector3: return _estela.position + Vector3(0, 0.7, 0)})
	_estela.feel(&"hopeful")
	hop(_estela, path[0], _secs(0.6), 0.35)
	_tween(_estela).tween_property(_estela, "rotation:y", 0.0, _secs(0.5))
	if not await _beat(0.75, take):
		return false
	for i in range(1, path.size()):
		var way := path[i] - path[i - 1]
		var walk := _tween(_estela).set_parallel()
		walk.tween_property(_estela, "position", path[i], _secs(stroll * way.length()))
		var angle := _estela.rotation.y + angle_difference(_estela.rotation.y, atan2(-way.x, -way.z))
		walk.tween_property(_estela, "rotation:y", angle, _secs(0.25))
		if not await _beat(stroll * way.length(), take):
			return false
	# Turns to beam at everyone.
	_tween(_estela).tween_property(_estela, "rotation:y", PI, _secs(0.45)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_estela.cheering = true
	Sounds.play(&"chime")
	if filmed:
		_close_up(_estela, Vector3(0.35, 0, 1), Vector2(3.4, 2.6), Vector2(30, 27), 1.4, 0.84)
	return await _beat(1.35 if filmed else 0.8, take)


## One turn on her mark: she winds up the other way, whips round on her toes, goes a little
## past it and sinks back. Her tail points along (sin, cos) of her angle.
func _spin(from: float, to: float, seconds: float, take: int) -> bool:
	_estela.cheering = false
	_estela.feel(&"hopeful")
	var windup := minf(0.46, seconds * 0.25)
	var settle := minf(0.55, seconds * 0.25)
	var way := signf(to - from)
	_estela.gesture = {"hips_at": Vector3(0, -0.115, 0.03), "chest": Vector3(-0.06, 0, 0.05 * way), "neck1": Vector3(-0.10, -0.16 * way, 0), "head": Vector3(0.10, -0.20 * way, 0.10 * way)}
	_estela.rotation.y = from
	var ready := _tween(_estela).set_parallel()
	ready.tween_property(_estela, "rotation:y", from - 0.42 * way, _secs(windup)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ready.tween_property(_estela, "tail_swing", 0.24 * way, _secs(windup)).set_trans(Tween.TRANS_SINE)
	if not await _beat(windup, take):
		return false
	_estela.feel(&"laughing")
	Sounds.play(&"whoosh")
	_estela.gesture = {"hips_at": Vector3(0, 0.055, 0), "neck1": Vector3(0.14, 0, 0), "head": Vector3(0.10, 0, 0)}
	var round_ := seconds + 0.2 - windup - settle
	var spin := _tween(_estela).set_parallel()
	spin.tween_property(_estela, "rotation:y", to + 0.20 * way, _secs(round_)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	spin.tween_property(_estela, "tail_swing", 0.0, _secs(round_ * 0.5))
	if not await _beat(round_, take):
		return false
	_estela.gesture = {"hips_at": Vector3(0, -0.10, 0), "chest": Vector3(-0.05, 0, 0), "neck1": Vector3(-0.12, 0, 0)}
	_tween(_estela).tween_property(_estela, "rotation:y", to, _secs(settle * 0.8)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _beat(settle * 0.45, take):
		return false
	_estela.gesture = {}
	return await _beat(settle * 0.55, take)


## The angle she must reach for her tail to touch a cell.
func _angle_to(cell: Vector2i) -> float:
	return _angle_of(room.center(cell) - room.center(rules.mark))


func _angle_of(way: Vector3) -> float:
	return fposmod(atan2(way.x, way.z), TAU)


func _twirl(victim: StringName, take: int) -> void:
	var struck: Node3D = _nodes[victim]
	var contact := _angle_to(plan[victim])
	while contact < PI + 0.5:
		contact += TAU
	var over := struck.position.lerp(_bowl.position, 0.5)
	var points: Array[Vector3] = [_estela.position, struck.position, _bowl.position, Vector3(over.x, 1.85, over.z)]
	var film := stage().film
	var filmed := film.rolling
	var toward := (struck.position - _estela.position).normalized()
	if filmed:
		pass
	elif struck is Guest:
		_frame_on(points, 0.75, 0.9, -34.0)
	else: # Nothing here goes in the punch, so come closer and look over her.
		_frame_on([_estela.position, struck.position, struck.position + Vector3(0, 0.9, 0)] as Array[Vector3], 0.75, 1.7, -46.0)
	# Build-up: the tail is slow to stop. The victim follows it, left and right.
	_flying = null
	_estela.cheering = not filmed
	_estela.gesture = {"hips_at": Vector3(0, -0.09, 0.02), "neck1": Vector3(0.08, 0.10, 0)}
	var drift := _tween(_estela)
	for way: float in [0.28, -0.38]:
		drift.tween_property(_estela, "tail_swing", way, _secs(0.45)).set_trans(Tween.TRANS_SINE)
	drift.parallel().tween_property(_estela, "rotation:y", PI - 0.95, _secs(0.45)).set_trans(Tween.TRANS_SINE)
	var tail := _estela.skeleton.find_bone("tail4")
	var tip := func(_t := 0.0) -> Vector3: return _estela.skeleton.global_transform * _estela.skeleton.get_bone_global_pose(tail).origin
	if filmed: # Over the shoulder of the one who has noticed.
		var head := struck.position + FACE + Vector3(0, 0.14, 0)
		var back := struck.position - _estela.position - Vector3(0, 0, 0.35)
		var eye := head + back.normalized() * 1.55 + Vector3(0, 0.12, 0)
		if eye.z < film.wall + 0.6: # No room behind them, so see both from the front.
			head = struck.position.lerp(_estela.position, 0.4) + Vector3(0, 0.7, 0)
			eye = film.stand(head, 3.3, 1.0, Vector3(-toward.z, 0, 1), [struck.position + FACE, tip.call()], _in_the_way([struck]))
		film.shot(func(t: float) -> Vector3: return eye.lerp(head, 0.18 * t), func(t: float) -> Vector3: return head.lerp(tip.call() + Vector3(0, 0.25, 0), 0.62),
			Vector2(40, 36), 1.0, {"loose": 0.25, "focus": func(_t: float) -> Vector3: return tip.call()})
	for i in 11:
		_watched = tip.call()
		if struck is Guest: # The eyes, then the head, then the shoulders, and the hips want to leave.
			var there: Vector3 = tip.call() - struck.position
			var look := clampf(angle_difference(struck.rotation.y, atan2(-there.x, -there.z)), -1.1, 1.1)
			struck.gesture({"neck": Vector3(0.05, look * 0.55, 0), "head": Vector3(0, look * 0.45, 0), "chest": Vector3(0, look * 0.25, 0) + _bent(struck, there, -0.02 * i),
				"hips_at": Vector3(0, -0.004 * i, 0)})
		if not await _beat(0.09, take):
			return
	if filmed: # The camera comes closer as the lens opens, so the room falls away.
		_close_up(struck, _estela.position - struck.position + Vector3(0, 0, 2.4), Vector2(3.4, 1.35), Vector2(17, 42), 0.75)
		if not await _beat(0.3, take):
			return
	struck.boing(-3.0) # Oh. Oh no.
	if struck is Guest: # Everything that can get away from it does, except the feet.
		struck.gesture({"hips_at": Vector3(0, -0.085, 0), "chest": _bent(struck, -toward, -0.34), "neck": _bent(struck, -toward, -0.28), "head": Vector3(0.1, 0, 0),
			"arm1_1": Vector3(1.5, 0, 0.7), "arm-1_1": Vector3(1.5, 0, -0.7), "arm1_2": Vector3(0.9, 0, 0), "arm-1_2": Vector3(0.9, 0, 0)})
		struck.shove(toward * 1.2)
	Sounds.play(&"gasp")
	if not await _beat(0.62 if filmed else 0.34, take):
		return
	# Hit: the tail comes all the way round, and holds on contact.
	_estela.cheering = false
	Sounds.play(&"whoosh")
	var strike := maxf(0.32, 0.12 * (contact - PI + 0.95))
	if filmed: # Low and from the side, so the gap between them is the picture.
		var between := (_estela.position + struck.position) / 2.0 + Vector3(0, 0.62, 0)
		var side := Vector3(-toward.z, 0, toward.x)
		var eye := film.stand(between, 4.3, 0.42, side if side.z > 0.0 else -side, [_estela.position + FACE, struck.position + FACE, struck.position], _in_the_way([struck, _estela]))
		film.shot(func(t: float) -> Vector3: return eye.lerp(between, 0.12 * t), func(_t: float) -> Vector3: return between, Vector2(33, 31), strike)
	_estela.striking = true # A straight tail, so it plainly touches him.
	_estela.gesture = {"hips_at": Vector3(0, 0.05, 0), "neck1": Vector3(0.10, 0.20, 0), "head": Vector3(0.05, 0.15, 0)}
	_tween(_estela).tween_property(_estela, "tail_swing", 0.0, _secs(0.12)).set_delay(_secs(strike - 0.12))
	_tween(_estela).tween_property(_estela, "rotation:y", contact, _secs(strike)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _beat(strike, take):
		return
	# On twos she may still hold the pose before the hit. Nothing gets bonked
	# until the frame where her tail is seen to land.
	while true:
		await get_tree().process_frame
		if take != _take:
			return
		if Pace.ticks(get_process_delta_time()):
			break
	_caught(&"hit")
	Sounds.play(&"bonk")
	Controls.buzz(1.0, 0.25)
	film.hit()
	_estela.gesture = {}
	_estela.tread.shove(-toward * 1.4) # It knocks her back a little, too.
	film.speed(0.35)
	if struck is FlowerVase:
		await _petals(struck, take)
		return
	if struck is Balloons:
		await _burst(struck, take)
		return
	var guest: Guest = struck
	var out := Vector3(plan[victim].x - rules.mark.x, 0, plan[victim].y - rules.mark.y).normalized()
	guest.feel(Puppet.Mood.LIMP)
	if guest.puppet() is Primo:
		(guest.puppet() as Primo).flung = true
	_flying = guest
	guest.carried = true
	# His middle goes first. Head, hands and feet stay behind, folded round her tail.
	guest.gesture({"chest": _bent(guest, -out, 0.75), "neck": _bent(guest, -out, 0.70), "head": _bent(guest, -out, 0.45)})
	guest.hold_feet(true)
	guest.transform = _tumble(guest.position + out * 0.05, guest.basis * Basis.from_scale(Vector3(1.2, 0.75, 1.2)), out, 0.35)
	if not await _beat(0.23, take):
		return
	guest.scale = Vector3.ONE
	film.speed(1.0)
	# Anyone hit on the far side rides her tail round until it points at the punch.
	var letting_go := _angle_of(_bowl.position - _estela.position)
	var ride := fposmod(letting_go - contact, TAU)
	if ride > 0.7 and ride < TAU - 0.7:
		if filmed: # From above, for the full circle.
			var center := _estela.position + Vector3(0, 0.4, 0)
			film.shot(func(t: float) -> Vector3: return center + Vector3(0.0, 5.2, 3.0) * lerpf(1.0, 0.88, t), func(_t: float) -> Vector3: return center,
				Vector2(34, 34), 0.8, {"roll": -5.0})
		guest.carried = false # On the same beat as her tail.
		var facing := guest.rotation.y
		Sounds.play(&"whoosh", 1.2)
		var seconds := 0.25 + ride * 0.12
		_tween(_estela).tween_property(_estela, "rotation:y", contact + ride, _secs(seconds))
		_tween(guest).tween_method(func(angle: float) -> void:
			var aside := Vector3(sin(angle), 0, cos(angle))
			guest.transform = _tumble(_estela.position + aside * 1.05 + Vector3(0, 0.12, 0), Basis(Vector3.UP, facing + angle - contact), aside, 0.6),
			contact, contact + ride, _secs(seconds))
		if not await _beat(seconds, take):
			return
		contact += ride
		guest.carried = true
	_estela.striking = false
	_tween(_estela).tween_property(_estela, "rotation:y", ceilf((contact - PI) / TAU) * TAU + PI, _secs(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sounds.play(&"boing", 1.3)
	_ripple(guest.position, 1.2, [guest], 0.35)
	guest.pedal(1.0)
	guest.gesture({"chest": _bent(guest, out, 0.35), "neck": _bent(guest, out, 0.3)}) # And now they overtake him.
	await _fly_to_punch(guest, take)


## A turn about the hips, tipping over in the direction of travel.
func _tumble(at: Vector3, facing: Basis, way: Vector3, angle: float) -> Transform3D:
	var tip := Basis(Vector3.UP.cross(way).normalized(), angle) * facing
	return Transform3D(tip, at + HIPS - tip * HIPS)


func _fly_to_punch(guest: Guest, take: int) -> void:
	var from := guest.position
	var facing := Basis(Vector3.UP, PI)
	var to := _bowl.position + Vector3(0, PunchBowl.SURFACE - 0.25, 0)
	var way := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var film := stage().film
	var filmed := film.rolling
	if filmed: # Alongside him, in slow motion.
		var side := Vector3(-way.z, 0, way.x) * (1.0 if way.x < 0.0 else -1.0)
		if side.z < 0.0:
			side = -side
		film.speed(0.34)
		film.smear_along(way)
		film.shot(func(t: float) -> Vector3: return guest.global_transform * HIPS + side * lerpf(3.3, 2.7, t) + way * 0.5 + Vector3(0, 0.1, 0),
			func(_t: float) -> Vector3: return guest.global_transform * HIPS + way * 0.12, Vector2(30, 30), 0.5, {"smear": 0.035, "roll": 4.0})
	var arc := func(t: float) -> Vector3: return from.lerp(to, t) + Vector3(0, 4.0 * t * (1.0 - t) * 1.10, 0)
	if filmed:
		if not await _hang(guest, facing, way, arc, take):
			return
		_tween(guest).tween_method(func(t: float) -> void:
			guest.transform = _tumble(arc.call(t), facing, way, TAU + PI * (t * 2.0 - 1.0)), 0.5, 1.0, _secs(0.38)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var under := _bowl.position + way * 1.15 + Vector3(0, 0.62, 0)
		film.shot(func(_t: float) -> Vector3: return under, func(t: float) -> Vector3: return (guest.global_transform * HIPS).lerp(to + Vector3(0, 0.5, 0), t * 0.5),
			Vector2(50, 58), 0.38, {"roll": -6.0})
	else:
		_tween(guest).tween_method(func(t: float) -> void:
			guest.transform = _tumble(arc.call(t), facing, way, 0.35 + t * (TAU + PI - 0.35)), 0.0, 1.0, _secs(0.88))
	if not await _beat(0.38 if filmed else 0.88, take):
		return
	if filmed:
		var rim := _bowl.position + Vector3(0, 0.75, 0)
		var eye := film.stand(rim, 4.4, 0.95, Vector3(-0.35, 0, 1), [rim], _in_the_way([_bowl, guest]))
		film.shot(func(t: float) -> Vector3: return eye.lerp(rim, 0.25 * t), func(_t: float) -> Vector3: return rim, Vector2(32, 30), 1.6)
		film.speed(0.4)
		film.hit(0.8)
		film.splash_lens()
		Sounds.hush()
	Sounds.play(&"splash")
	Controls.buzz(1.0, 0.4)
	_bowl.splash(1.0)
	for piece: StringName in _nodes:
		if _nodes[piece] != guest and not _nodes[piece] is Guest:
			_nodes[piece].boing(-3.5)
	_ripple(_bowl.position, 1.9, [guest], 0.7)
	guest.gesture()
	guest.pedal(1.5)
	_estela.sorry = true
	var guilt := atan2(_estela.position.x - to.x, _estela.position.z - to.z)
	_tween(_estela).tween_property(_estela, "rotation:y", _estela.rotation.y + clampf(angle_difference(_estela.rotation.y, guilt), -0.85, 0.85), _secs(0.28)).set_trans(Tween.TRANS_SINE)
	# Only his feet show, kicking.
	var dive := Basis(Vector3.RIGHT, PI) * facing
	var above := _bowl.position + Vector3(0, PunchBowl.SURFACE + 0.55, 0.1)
	for i in 11:
		guest.transform = Transform3D(Basis(Vector3.BACK, sin(i * 2.4) * 0.30) * dive, above - Vector3(0, maxf(i - 4, 0) * 0.14, 0))
		if i == 5:
			film.speed(1.0)
		if not await _beat(0.085, take):
			return
	guest.visible = false
	guest.pedal(0.0)
	guest.hold_feet(false)
	if filmed: # Everybody holds their breath, and so does she.
		_bowl.screen_off(true)
		_close_up(_estela, -_estela.global_basis.z + Vector3(0, 0, 0.35), Vector2(2.7, 2.35), Vector2(28, 27), 1.1, 0.74)
	if not await _beat(1.3 if filmed else 0.55, take): # Nothing at all.
		return
	if filmed:
		_bowl.screen_off(false)
		var top := _bowl.position + Vector3(0, 0.78, 0)
		var eye := film.stand(top, 3.3, 1.12, Vector3(0.1, 0, 1), [top], _in_the_way([_bowl, guest]))
		film.shot(func(t: float) -> Vector3: return eye.lerp(top, 0.22 * t), func(t: float) -> Vector3: return top + Vector3(0, 0.30 * smoothstep(0.45, 0.6, t), 0), Vector2(27, 33), 4.4)
	_bowl.bubble()
	Sounds.play(&"blub")
	if not await _beat(0.95 if filmed else 0.65, take):
		return
	var duck := _duck()
	if not await _beat(1.25 if filmed else 0.5, take):
		return
	# And up he comes, underneath it.
	guest.visible = true
	duck.perch = func() -> Vector3: return _crown_of(guest)
	var seat := _bowl.position + Vector3(0, PunchBowl.SURFACE - 0.50, 0.22)
	guest.transform = Transform3D(Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.UP, PI * 0.96), seat - Vector3(0, 0.9, 0))
	if guest.puppet() is Primo:
		(guest.puppet() as Primo).flung = false
		(guest.puppet() as Primo).soaked = true
	else: # Goes straight back to knitting, or polishing. In the punch.
		guest.feel(Puppet.Mood.WAITING)
	_bowl.splash(0.12)
	_caught.call_deferred(&"punch")
	Sounds.play(&"pop", 0.7)
	_tween(guest).tween_property(guest, "position", seat, _secs(0.24)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _beat(1.0 if filmed else 0.64, take):
		return
	if guest.puppet() is Primo:
		var primo := guest.puppet() as Primo
		primo.blink()
		if filmed:
			# The duck rides his cap through a stifled sneeze.
			var hop_hat := _tween(primo)
			hop_hat.tween_property(primo, "hat_lift", 0.235, _secs(0.19)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			hop_hat.tween_property(primo, "hat_lift", 0.0, _secs(0.32)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if not await _beat(0.9 if filmed else 0.35, take):
		return
	if filmed:
		_wrap()
		Sounds.party(false)
	_react_nearest(guest)
	var points: Array[Vector3] = [_bowl.position, _estela.position + Vector3(0, 1.0, 0)]
	_frame_on(points, 0.65, 1.7, -35.0)
	if not await _beat(1.2, take):
		return
	var home := room.center(plan[_found[0][1]])
	_leave_mark(home)
	_loose_thread(home, _estela.position)
	_tape_it()
	_trouble(&"bonk", take)


## Up to the top of the arc, where falling is only a matter of noticing.
func _hang(guest: Guest, facing: Basis, way: Vector3, arc: Callable, take: int) -> bool:
	var film := stage().film
	_tween(guest).tween_method(func(t: float) -> void:
		guest.transform = _tumble(arc.call(t * 0.5), facing, way, lerpf(0.35, TAU, t)), 0.0, 1.0, _secs(0.42)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	if not await _beat(0.42, take):
		return false
	guest.gesture()
	guest.pedal(0.35)
	var top: Vector3 = arc.call(0.5)
	var side := Vector3(way.z, 0, -way.x)
	if side.z < 0.0:
		side = -side
	var middle := top + HIPS + Vector3(0, 0.18 if guest != _nodes.get(&"cousins") else -0.2, 0)
	var eye := middle + (side + way * 0.25).normalized() * 3.0
	guest.transform = Transform3D(Basis.looking_at(Vector3(eye.x - top.x, 0, eye.z - top.z).normalized()), top)
	film.speed(1.0)
	Sounds.hush()
	film.shot(func(t: float) -> Vector3: return eye.lerp(middle, 0.08 * t), func(_t: float) -> Vector3: return middle, Vector2(27, 27), 1.7)
	var primo := guest.puppet() as Primo
	if not primo: # Nobody faints before they've noticed.
		guest.feel(Puppet.Mood.MET)
		guest.look(&"startled")
	if primo:
		primo.hanging = true
		var sniff := _tween(primo)
		sniff.tween_property(primo, "sniff", 1.0, _secs(0.17)).set_delay(_secs(0.43)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sniff.tween_property(primo, "sniff", 0.0, _secs(0.21)).set_delay(_secs(0.36)).set_trans(Tween.TRANS_SINE)
	# At us. Down. At us again.
	_caught(&"flight")
	for look: Array in [[eye, 0.55], [top - Vector3(0, 2.0, 0) + (eye - top).normalized() * 0.6, 0.5], [eye, 0.6]]:
		guest.look_at_point(look[0])
		if not await _beat(look[1], take):
			return false
		if primo and look[0] != eye:
			primo.blink()
	if primo:
		primo.hanging = false
	else:
		guest.feel(Puppet.Mood.LIMP)
		guest.look(&"startled")
	guest.pedal(1.6)
	Sounds.play(&"whistle")
	film.speed(0.6)
	return true


## Surfaces first, as if this happens all the time.
func _duck() -> RubberDuck:
	var duck := RubberDuck.new()
	_leftovers.add_child(duck)
	var afloat := _bowl.position + Vector3(0, PunchBowl.SURFACE - 0.03, 0.22)
	duck.position = afloat - Vector3(0, 0.5, 0)
	duck.rotation.y = PI + 0.5
	var rise := _tween(duck)
	rise.tween_property(duck, "position", afloat, _secs(0.28)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(duck, "rotation:y", PI - 0.25, _secs(0.5)).set_trans(Tween.TRANS_SINE)
	Sounds.play(&"quack")
	return duck


## The top of somebody's head, hat and all.
func _crown_of(guest: Guest) -> Vector3:
	var bones := guest.puppet().skeleton
	if guest.kind in TOPS:
		return bones.global_transform * bones.get_bone_global_pose(bones.find_bone("head")) * (TOPS[guest.kind] - guest.puppet()._rest["head"])
	for bone_name: String in ["cap", "bun", "head"]:
		var bone := bones.find_bone(bone_name)
		if bone >= 0:
			return bones.global_transform * bones.get_bone_global_pose(bone).origin + Vector3(0, 0.1, 0)
	return guest.global_position + FACE + Vector3(0, 0.25, 0)


func _react_nearest(guest: Node3D) -> void:
	var best: Node3D
	for piece: StringName in _nodes:
		var other: Node3D = _nodes[piece]
		if other is Guest and other != guest and (not best or other.position.distance_to(guest.position) < best.position.distance_to(guest.position)):
			best = other
	if best:
		var way := guest.position - best.position
		_tween(best).tween_property(best, "rotation:y", lerp_angle(PI, atan2(-way.x, -way.z), 0.6), 0.25)
		best.boing(3.0)
		if best is Guest: # Leans in for a look.
			best.gesture({"chest": Vector3(-0.28, 0, 0), "neck": Vector3(0.15, 0, 0), "hips_at": Vector3(0, -0.02, 0.03)})


## A faded cut-out of felt where somebody used to stand.
func _leave_mark(at: Vector3) -> void:
	var gone := Felt.material(Color("a9c9c4"), false)
	Felt.add(_leftovers, Cutout.extrude(Cutout.circle(0.33, 30, 7, 0.02), 0.012), gone, at + Vector3(0, 0.004, 0))
	Felt.stitch_ring(_leftovers, at + Vector3(0, 0.022, 0), 0.27, 16, Vector3(0.06, 0.016, 0.02))
	for side: int in [-1, 1]: # Two little footprints.
		Felt.add(_leftovers, Felt.ball(0.075), Felt.material(Color("7fa8a4"), false), at + Vector3(0.1 * side, 0.018, 0.02), Vector3(0.8, 0.12, 1.35))


func _petals(vase: FlowerVase, take: int) -> void:
	vase.boing(-4.0)
	if not await _beat(0.17, take):
		return
	vase.burst()
	_estela.striking = false
	Sounds.play(&"boing", 1.4)
	_tween(_estela).tween_property(_estela, "rotation:y", ceilf((_estela.rotation.y - PI) / TAU) * TAU + PI, _secs(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not await _beat(1.0, take):
		return
	_estela.sorry = true
	Sounds.play(&"gasp")
	if not await _beat(1.0, take):
		return
	_loose_thread(vase.position, _estela.position)
	_tape_it()
	_trouble(&"petals", take)


## The first time her tail surprises everyone, she marks how far it reaches.
func _tape_it() -> void:
	if not Party.made.taped:
		Party.made.taped = true
		Party.save()
		_lay_tape()
		Sounds.play(&"paper")


## One balloon after another, everybody flinching each time.
func _burst(balloons: Balloons, take: int) -> void:
	balloons.boing(-4.0)
	if not await _beat(0.2, take):
		return
	while balloons.pop_next():
		Sounds.play(&"pop", 0.6)
		Controls.buzz(0.6, 0.1)
		for piece: StringName in _nodes:
			if _nodes[piece] is Guest:
				_nodes[piece].boing(-3.0)
		if not await _beat(0.42, take):
			return
	_estela.striking = false
	_tween(_estela).tween_property(_estela, "rotation:y", ceilf((_estela.rotation.y - PI) / TAU) * TAU + PI, _secs(0.7)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not await _beat(0.8, take):
		return
	_estela.sorry = true
	Sounds.play(&"gasp")
	if not await _beat(0.9, take):
		return
	_loose_thread(balloons.position, _estela.position)
	_tape_it()
	_trouble(&"pop", take)


func _sneeze(who: StringName, take: int) -> void:
	var guest: Guest = _nodes[who]
	var vase: FlowerVase = _nodes[&"flowers"]
	var points: Array[Vector3] = [guest.position + Vector3(0, 0.6, 0), vase.position + Vector3(0, 0.3, 0)]
	_frame_on(points, 0.8, 2.6)
	var primo := guest.puppet() as Primo
	var filmed := stage().film.rolling
	_watched = guest.position + Vector3(0, 0.9, 0)
	vase.puff_toward(guest.position + Vector3(0, 0.85, 0.2))
	if not await _beat(0.9, take):
		return
	if filmed: # Closer and closer to that nose.
		_close_up(guest, guest.global_basis * Vector3(-0.35, 0, -1), Vector2(2.3, 1.35), Vector2(30, 26), 1.7, 0.95)
	for swell: float in [0.5, 1.0]:
		# Up onto his toes, a bit more each time, and a little down in between.
		guest.gesture({"hips_at": Vector3(0, 0.05 * swell, 0.02), "chest": Vector3(0.42 * swell, 0, 0), "head": Vector3(0.22 * swell, 0, 0), "foot1": Vector3(-0.5 * swell, 0, 0), "foot-1": Vector3(-0.5 * swell, 0, 0)})
		guest.shove(-guest.global_basis.z.normalized() * -0.9 * swell)
		Sounds.play(&"ah", 0.8 + swell * 0.4)
		_tween(primo).tween_property(primo, "sneeze", swell, _secs(0.4))
		guest.boing(2.0)
		if not await _beat(0.62, take):
			return
	if filmed:
		guest.gesture({"hips_at": Vector3(0, -0.01, 0), "chest": Vector3(0.14, 0, 0)})
		if not await _beat(0.45, take): # Maybe it went away.
			return
		guest.gesture({"hips_at": Vector3(0, 0.04, 0.03), "chest": Vector3(0.5, 0, 0), "head": Vector3(0.3, 0, 0)}) # It did not.
		if not await _beat(0.2, take):
			return
		_frame_on(points, 0.8, 2.6)
		stage().film.hit()
	primo.sneeze = -1.0
	Sounds.play(&"achoo")
	Controls.buzz(1.0, 0.3)
	guest.gesture({"hips_at": Vector3(0, -0.07, 0.06), "tail1": Vector3(0.7, 0, 0)}) # The chest and neck are the sneeze's own.
	guest.boing(-5.0)
	vase.go_bald()
	var here: Vector2i = plan[who]
	var near: Array = [guest]
	for piece in rules.pieces:
		if piece == who or not plan[piece] in rules.beside(here) or not _nodes[piece] is Guest:
			continue
		near.append(_nodes[piece])
		_blown(_nodes[piece], (_nodes[piece].position - guest.position).normalized(), take)
	_ripple(guest.position, 1.5, near)
	# It takes him with it: off his feet, backward, down on his heels, and a stagger.
	var recoil := (guest.position - vase.position).normalized() * (0.76 if guest.position.y > 0.2 else 0.45)
	recoil.y = 0.0
	var from := guest.position
	guest.hold_feet(true)
	_tween(guest).tween_method(func(t: float) -> void:
		guest.position = from + recoil * t + Vector3(0, 4.0 * t * (1.0 - t) * 0.20 * Gait.BIG - from.y * t * t, 0), 0.0, 1.0, _secs(0.36))
	if not await _beat(0.36, take):
		return
	guest.hold_feet(false)
	guest.boing(-3.5)
	guest.shove(recoil.normalized() * 2.0)
	Sounds.play(&"deep_pat", 1.2)
	guest.gesture({"hips_at": Vector3(0, -0.10, 0.04), "tail1": Vector3(-0.5, 0, 0)})
	_tween(guest).tween_property(guest, "position", guest.position + recoil * 0.4, _secs(0.45)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not await _beat(0.3, take):
		return
	guest.gesture()
	if not await _beat(0.5, take):
		return
	primo.sneeze = 0.0
	if not await _beat(0.5, take):
		return
	_loose_thread(guest.position, vase.position)
	_trouble(&"sneeze", take)


## Caught in somebody else's sneeze: bent backward, arms round and round, little steps, saved.
func _blown(guest: Guest, away: Vector3, take: int) -> void:
	guest.look(&"startled")
	guest.boing(-3.0)
	guest.shove(away * 2.4)
	_tween(guest).tween_property(guest, "position", guest.position + away * 0.85, _secs(0.75)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween(guest).tween_method(func(t: float) -> void:
		var sway := sin(t * PI * 3.0) * (1.0 - t)
		guest.gesture({"chest": _bent(guest, away, 0.50 * (1.0 - t)) + Vector3(0, 0, 0.14 * sway), "neck": _bent(guest, away, -0.25 * (1.0 - t)), "hips_at": Vector3(0, -0.05, 0),
			"arm1_1": Vector3(0.6 - t * TAU * 2.0, 0, 1.0), "arm-1_1": Vector3(-0.9 - t * TAU * 2.0, 0, -1.0)}), 0.0, 1.0, _secs(0.85))
	if await _beat(0.88, take):
		guest.gesture()


func _climb(take: int) -> void:
	var abuela: Guest = _nodes[&"abuela"]
	var tall := _who(_found[0][2][0], plan)
	var blocker: Node3D = _nodes[tall]
	var points: Array[Vector3] = [abuela.position, blocker.position + Vector3(0, 1.0, 0), _estela.position]
	_frame_on(points, 0.8)
	var filmed := stage().film.rolling
	# Between them and Estela, so neither hides the other and her back stays out of it.
	var pair := abuela.position.lerp(blocker.position, 0.5)
	pair.y = 0.62
	var stand := Vector3.INF
	if filmed:
		var film := stage().film
		var gap := blocker.position - abuela.position
		var aside := Vector3(-gap.z, 0, gap.x).normalized()
		var others := _in_the_way([abuela, blocker, _estela]) + [[_estela.position, 1.35, 1.9]]
		var clearest := INF
		for hand: float in [1.0, -1.0]:
			var eye := film.stand(pair, 2.9, 0.85, aside * hand + Vector3(0, 0, 0.55), [abuela.position + FACE, blocker.position + FACE, blocker.position + Vector3(0, 0.2, 0)], others, 1.0)
			var blocked := maxf(0.0, 2.3 - _flat(eye).distance_to(_flat(_estela.position))) + absf(angle_difference(atan2(eye.x - pair.x, eye.z - pair.z), atan2(aside.x * hand, aside.z * hand + 0.55)))
			if blocked < clearest:
				clearest = blocked
				stand = eye
		film.shot(func(t: float) -> Vector3: return stand.lerp(pair, 0.10 * t), func(_t: float) -> Vector3: return pair + Vector3(0, 0.06, 0), Vector2(37, 35), 2.4)
	for way: float in [1.0, -1.0]: # She leans. So do they.
		abuela.gesture({"hips_at": Vector3(0.05 * way, -0.01, 0), "chest": Vector3(0, 0, -0.34 * way), "neck": Vector3(0.05, 0, -0.30 * way), "head": Vector3(0, 0, 0.25 * way),
			"foot%d" % -int(way): Vector3(-0.4, 0, 0), "foot%d_at" % -int(way): Vector3(0, 0.05, 0)})
		if not await _beat(0.14, take): # They only mean to get out of her way.
			return
		if blocker is Guest:
			blocker.gesture({"hips_at": Vector3(0.055 * way, -0.02, 0), "chest": Vector3(0, 0, -0.26 * way), "neck": Vector3(0, 0, -0.16 * way), "head": Vector3(0, 0, 0.20 * way)})
			blocker.shove(Vector3(-0.9 * way, 0, 0))
		else:
			_tween(blocker).tween_property(blocker, "rotation:z", way * 0.28, _secs(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sounds.play(&"hmm", 1.0 if way > 0.0 else 1.15)
		if not await _beat(0.56, take):
			return
	# She stops. She looks them up and down. Mostly up.
	abuela.look(&"unimpressed" if abuela.puppet().face.moods.has(&"unimpressed") else &"proud")
	abuela.gesture({"chest": Vector3(0.10, 0, 0), "neck": Vector3(0.26, 0, 0), "head": Vector3(0.18, 0, 0)})
	if blocker is Guest:
		blocker.gesture()
	_tween(blocker).tween_property(blocker, "rotation:z", 0.0, _secs(0.15))
	var top := blocker.position + Vector3(0, 1.0 if blocker is Balloons else 0.88, 0.05)
	if filmed: # Up she goes, and the camera has to look up too.
		stage().film.shot(func(_t: float) -> Vector3: return stand.lerp(pair, 0.10), func(t: float) -> Vector3: return pair.lerp(blocker.position + Vector3(0, 1.02, 0), smoothstep(0.15, 0.5, t)), Vector2(36, 45), 1.6)
	if not await _beat(0.35, take):
		return
	Sounds.play(&"boing")
	if not await _leap(abuela, top, 0.55, 0.7, take, 0.34):
		return
	Sounds.play(&"deep_pat")
	Controls.buzz(0.6, 0.15)
	blocker.boing(-6.0)
	if blocker is Guest: # It all goes down through them to the floor.
		blocker.look(&"startled")
		blocker.gesture({"hips_at": Vector3(0, -0.12, 0), "chest": Vector3(-0.16, 0, 0), "neck": Vector3(-0.30, 0, 0), "head": Vector3(-0.2, 0, 0),
			"arm1_1": Vector3(0.2, 0, 1.5), "arm-1_1": Vector3(0.2, 0, -1.5), "foot1_at": Vector3(0.05, 0, 0), "foot-1_at": Vector3(-0.05, 0, 0)})
		var ride := _tween(abuela) # She goes down with them, and comes up again when they do.
		ride.tween_property(abuela, "position:y", top.y - 0.15 * Gait.BIG, _secs(0.12)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		ride.tween_interval(_secs(0.10))
		ride.tween_property(abuela, "position:y", top.y - 0.03 * Gait.BIG, _secs(0.5)).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_jolt(blocker.position, 1.0, [blocker, abuela])
	if not await _beat(0.24, take):
		return
	# Not there yet. Over one way, over the other, and both of them working at it.
	for way: float in [1.0, -0.7, 0.3]:
		abuela.gesture({"hips_at": Vector3(-0.04 * way, -0.03, 0), "chest": Vector3(0, 0, 0.40 * way), "neck": Vector3(0, 0, -0.30 * way),
			"arm1_1": Vector3(0.3, 0, 1.4 + 0.9 * way), "arm-1_1": Vector3(0.3, 0, -1.4 + 0.9 * way)})
		if blocker is Guest:
			blocker.gesture({"hips_at": Vector3(0.05 * way, -0.07, 0), "chest": Vector3(0, 0, -0.16 * way), "neck": Vector3(-0.22, 0, 0),
				"arm1_1": Vector3(0.2, 0, 1.3 - 0.4 * way), "arm-1_1": Vector3(0.2, 0, -1.3 - 0.4 * way)})
		if not await _beat(0.26, take):
			return
	abuela.gesture()
	if blocker is Guest: # Resigned to it.
		blocker.gesture({"hips_at": Vector3(0, -0.045, 0), "neck": Vector3(-0.24, 0, 0)})
	if not await _beat(0.3, take):
		return
	abuela.feel(Puppet.Mood.MET)
	abuela.look(&"proud") # Finally. A good seat.
	if filmed:
		_close_up(abuela, Vector3(0.25, 0, 1), Vector2(3.0, 2.6), Vector2(36, 34), 2.0, 0.34) # And who she is sitting on.
	abuela.dancing = true
	_leave_mark(room.center(plan[&"abuela"]))
	_loose_thread(room.center(plan[&"abuela"]), blocker.position)
	if not await _beat(1.7 if filmed else 0.9, take):
		return
	_trouble(&"cannot_see", take)


## The dots leave the balloons for the one dress in the room that can't have
## them. She faints, gets up, checks again, and faints again.
func _clash(take: int) -> void:
	var tia: Guest = _nodes[&"tia"]
	var balloons: Balloons = _nodes[&"dots"]
	var points: Array[Vector3] = [tia.position, balloons.position]
	_frame_on(points, 0.8, 2.2)
	_watched = balloons.position + Vector3(0, 0.8, 0)
	var way := balloons.position - tia.position
	var toward := lerp_angle(PI, atan2(-way.x, -way.z), 0.55)
	_tween(tia).tween_property(tia, "rotation:y", toward, _secs(0.3))
	tia.boing(3.0)
	Sounds.play(&"gasp")
	if not await _beat(0.7, take):
		return
	_tween(balloons).tween_property(balloons, "position", balloons.position - way * 0.22, _secs(0.5)).set_trans(Tween.TRANS_SINE)
	Sounds.play(&"hmm", 1.3)
	if not await _beat(0.75, take):
		return
	balloons.shed_dots(tia.position + Vector3(0, 0.45, 0))
	Sounds.play(&"whoosh")
	if not await _beat(0.55, take):
		return
	# Stuck fast, all over the stripes.
	var body := tia.puppet().holder_at_origin("chest")
	for i in 11:
		var angle := i * 2.4
		var high := 0.12 + 0.052 * i
		var wide := lerpf(0.46, 0.25, clampf(high / 0.55, 0.0, 1.0))
		var dot := Felt.add(body, Felt.ball(0.105), Felt.material(PlaySet.CREAM if i % 3 else PlaySet.GOLD, false),
			Vector3(sin(angle) * wide, high, cos(angle) * wide), Vector3(1, 1, 0.3))
		dot.rotation.y = angle
		_stuck.append(dot)
		Sounds.play(&"pat", 1.0 + i * 0.05)
		tia.boing(-0.8)
		if not await _beat(0.05, take):
			return
	if not await _beat(0.5, take):
		return
	for last: bool in [false, true]:
		Sounds.play(&"gasp", 1.2)
		tia.feel(Puppet.Mood.LIMP)
		var fall := _tween(tia).set_parallel()
		fall.tween_property(tia, "rotation:x", PI * 0.46, _secs(0.45)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		fall.tween_property(tia, "position:y", 0.12, _secs(0.4))
		if not await _beat(0.45, take):
			return
		Sounds.play(&"deep_pat")
		tia.boing(-4.0)
		if last:
			break
		if not await _beat(0.6, take):
			return
		tia.feel(Puppet.Mood.UNMET, balloons.position)
		var rise := _tween(tia).set_parallel()
		rise.tween_property(tia, "rotation:x", 0.0, _secs(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.tween_property(tia, "position:y", 0.0, _secs(0.3))
		if not await _beat(0.75, take):
			return
	if not await _beat(0.8, take):
		return
	_loose_thread(room.center(plan[&"tia"]), room.center(plan[&"dots"]))
	_trouble(&"clash", take)


## Sets off, gets there, and leans into both ends of it.
func _walk(guest: Guest, to: Vector3, seconds: float, turn := true) -> void:
	var way := to - guest.position
	if turn:
		_tween(guest).tween_property(guest, "rotation:y", guest.rotation.y + angle_difference(guest.rotation.y, atan2(-way.x, -way.z)), _secs(0.22)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween(guest).tween_property(guest, "position", to, _secs(seconds)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


const CROUCH := {"hips_at": Vector3(0, -0.085, 0.03), "chest": Vector3(-0.34, 0, 0), "neck": Vector3(0.22, 0, 0), "head": Vector3(0.20, 0, 0),
	"arm1_1": Vector3(-0.9, 0, 0.35), "arm-1_1": Vector3(-0.9, 0, -0.35), "arm1_2": Vector3(0.3, 0, 0), "arm-1_2": Vector3(0.3, 0, 0)}
const SOAR := {"chest": Vector3(0.16, 0, 0), "neck": Vector3(0.10, 0, 0), "arm1_1": Vector3(0.3, 0, 2.3), "arm-1_1": Vector3(0.3, 0, -2.3),
	"foot1_at": Vector3(0.06, 0.03, 0.04), "foot-1_at": Vector3(-0.06, 0.05, -0.05), "foot1": Vector3(-0.5, 0, 0.3), "foot-1": Vector3(-0.3, 0, -0.3)}
const ABSORB := {"hips_at": Vector3(0, -0.10, 0.02), "chest": Vector3(-0.30, 0, 0), "neck": Vector3(-0.10, 0, 0), "arm1_1": Vector3(0.5, 0, 0.9), "arm-1_1": Vector3(0.5, 0, -0.9)}


## Down, up, over and down again: knees first, and the arms last.
func _leap(guest: Guest, to: Vector3, seconds: float, height: float, take: int, windup := 0.24) -> bool:
	guest.gesture(CROUCH)
	if not await _beat(windup, take):
		return false
	guest.hold_feet(true)
	guest.gesture(SOAR)
	guest.boing(2.4)
	var from := guest.position
	_tween(guest).tween_method(func(t: float) -> void:
		guest.position = from.lerp(to, t) + Vector3(0, 4.0 * t * (1.0 - t) * height * Gait.BIG, 0), 0.0, 1.0, _secs(seconds))
	if not await _beat(seconds, take):
		return false
	guest.hold_feet(false)
	guest.gesture(ABSORB)
	guest.boing(-3.4)
	return true


## Everybody near a thump feels it, and the nearest feel it most.
func _jolt(at: Vector3, force: float, except: Array = []) -> void:
	for piece: StringName in _nodes:
		var who: Node3D = _nodes[piece]
		if who in except:
			continue
		var way := who.position - at
		way.y = 0.0
		var much := force / maxf(way.length(), 0.7)
		if who is Guest:
			who.shove(way.normalized() * much)
		who.boing(-1.4 * much)


const FLINCH := {"hips_at": Vector3(0, -0.055, 0.03), "chest": Vector3(0.24, 0, 0), "neck": Vector3(0.20, 0, 0), "head": Vector3(-0.15, 0, 0),
	"arm1_1": Vector3(1.0, 0, 0.9), "arm-1_1": Vector3(1.0, 0, -0.9), "arm1_2": Vector3(0.7, 0, 0), "arm-1_2": Vector3(0.7, 0, 0)}


## Something went off at `at`. It reaches the near ones first and hardest, goes round the
## room like a wave, and lets go of them in the same order.
func _ripple(at: Vector3, force: float, except: Array = [], hold := 0.5) -> void:
	for piece: StringName in _nodes:
		var who := _nodes[piece] as Guest
		if not who or who in except or who.asleep:
			continue
		var way := who.position - at
		way.y = 0.0
		var much := clampf(force / maxf(way.length(), 0.8), 0.25, 1.4)
		var wave := _tween(who)
		wave.tween_interval(_secs(0.04 + way.length() * 0.055))
		wave.tween_callback(func() -> void:
			var pose := {}
			for key: String in FLINCH:
				pose[key] = FLINCH[key] * minf(much, 1.0)
			who.gesture(pose)
			who.shove(way.normalized() * 1.5 * much)
			who.boing(-3.2 * much))
		wave.tween_interval(_secs(hold * (0.7 + 0.5 * much)))
		wave.tween_callback(func() -> void: who.gesture())


## Bends the top of the body toward somewhere in the world, as far as `much`.
func _bent(guest: Guest, toward: Vector3, much: float) -> Vector3:
	var way := (guest.global_basis.orthonormalized().inverse() * Vector3(toward.x, 0, toward.z)).normalized()
	return Vector3(way.z, 0, -way.x) * much


## Tipped over their own toes, `angle` toward `way`, having slid a bit.
func _toppled(toes: Vector3, facing: Basis, way: Vector3, angle: float, slide: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(way).normalized(), angle) * facing, toes + way * slide + Vector3(0, sin(angle) * 0.20, 0))


## Papá tries every way out, takes a run at it, catches a toe, and nearly saves it.
## All four heels go up.
func _trip(take: int) -> void:
	var papa: Guest = _nodes[&"papa"]
	var home := room.center(plan[&"papa"])
	var closed: Array[Vector2i] = []
	closed.assign(_found[0][2])
	var points: Array[Vector3] = [papa.position, _estela.position, papa.position + Vector3(0, 1.2, -0.6)]
	_frame_on(points, 0.8, 1.8)
	var film := stage().film
	var filmed := film.rolling
	closed.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - rules.mark).length() > (b - rules.mark).length())
	var blocker: Vector2i = closed[-1] if not closed.is_empty() else plan[&"papa"] + Vector2i(0, 1)
	var over := room.center(blocker) - home
	over.y = 0.0
	var way := over.normalized()
	var heart := home + way * 0.25 + Vector3(0, 0.56, 0)
	if filmed:
		_look_in(heart, Vector2(4.0, 3.6), [home + FACE, home + Vector3(0, 0.1, 0)], [papa], Vector2(35, 34), 3.6)
	_watched = Vector3.INF
	_flying = papa
	# There she is. He fills up.
	papa.look(&"moved", true)
	papa.gesture({"chest": Vector3(0.16, 0, 0), "neck": Vector3(0.14, 0, 0), "hips_at": Vector3(0, 0.012, 0)})
	if not await _beat(0.55, take):
		return
	papa.gesture()
	for cell: Vector2i in closed.slice(maxi(closed.size() - 3, 0), closed.size() - 1) if closed.size() > 1 else closed.slice(0, 1):
		var toward := room.center(cell) - home
		toward.y = 0.0
		var look := angle_difference(papa.rotation.y, atan2(-toward.x, -toward.z))
		papa.gesture({"neck": Vector3(0, clampf(look, -0.7, 0.7), 0), "head": Vector3(0.1, clampf(look, -0.4, 0.4), 0)}) # Eyes, head, then the rest of him.
		if not await _beat(0.2, take):
			return
		papa.gesture()
		_walk(papa, home + toward * 0.40, 0.5)
		if not await _beat(0.46, take):
			return
		# Bump. His feet stop and the rest of him doesn't.
		Sounds.play(&"pat", 0.7)
		papa.boing(-1.6)
		papa.shove(toward.normalized() * 1.5)
		papa.look(&"startled")
		var there: Node3D = _nodes.get(_who(cell, plan))
		if there is Guest:
			there.shove(toward.normalized() * 1.9)
		elif there:
			there.boing(-2.0)
		if not await _beat(0.24, take):
			return
		_walk(papa, home, 0.5, false)
		if not await _beat(0.42, take):
			return
	# Only one thing for it. He backs up as far as he can.
	papa.look(&"proud")
	_tween(papa).tween_property(papa, "rotation:y", papa.rotation.y + angle_difference(papa.rotation.y, atan2(-way.x, -way.z)), _secs(0.3)).set_trans(Tween.TRANS_SINE)
	if not await _beat(0.34, take):
		return
	var back := home - way * 0.55
	var room_for := room.bounds().grow(-0.35)
	back.x = clampf(back.x, room_for.position.x, room_for.end.x)
	back.z = clampf(back.z, room_for.position.y, room_for.end.y)
	_walk(papa, back, 0.62, false)
	if not await _beat(0.70, take):
		return
	Sounds.play(&"hmm")
	papa.gesture(CROUCH.merged({"hips_at": Vector3(0, -0.10, 0.06)}, true))
	papa.boing(-0.8)
	if filmed: # Nearly side on, and low enough to see his feet.
		var side := Vector3(-way.z, 0, way.x)
		var middle := home + way * 0.42 + Vector3(0, 0.52, 0)
		var best := Vector3.INF
		for hand: float in [1.0, -1.0]: # From whichever side is clearer.
			var wanted := side * hand + Vector3(0, 0, 0.45)
			var eye := film.stand(middle, 3.9, 0.95, wanted, [back + FACE, home + Vector3(0, 0.15, 0), home + FACE], _in_the_way([papa]), 3.0)
			var off := (eye - middle).normalized().dot(wanted.normalized()) - (0.4 if eye.y > 1.3 else 0.0)
			if best == Vector3.INF or off > (best - middle).normalized().dot((side * -hand + Vector3(0, 0, 0.45)).normalized()) - (0.4 if best.y > 1.3 else 0.0):
				best = eye
		film.shot(func(t: float) -> Vector3: return best.lerp(middle, 0.12 * t), func(t: float) -> Vector3: return middle + way * 0.15 * t, Vector2(36, 35), 2.6)
	if not await _beat(0.52, take):
		return
	# The run-up, three steps long.
	(papa.puppet() as Relative).arm_swing = 1.0
	papa.gesture({"chest": Vector3(-0.20, 0, 0)})
	papa.look(&"delighted")
	Sounds.play(&"whoosh", 1.2)
	var toes := home - way * 0.08
	_tween(papa).tween_property(papa, "position", toes, _secs(0.44)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _beat(0.44, take):
		return
	# The toe stays. He doesn't. Round go the arms.
	Sounds.play(&"pat", 0.6)
	Controls.buzz(0.4, 0.1)
	papa.look(&"startled")
	papa.shove(way * 2.2)
	(papa.puppet() as Papa).dropped = true
	film.speed(0.6)
	var facing := Basis(Vector3.UP, atan2(-way.x, -way.z))
	var shoes := _heels(papa, way)
	papa.hold_feet(true)
	_tween(papa).tween_method(func(t: float) -> void:
		var sway := sin(t * PI * 3.0) * (1.0 - t)
		papa.transform = _toppled(toes, facing, way, 0.10 + 0.13 * sway + 0.26 * t * t * t, 0.0)
		papa.gesture({"chest": Vector3(0.28 * (1.0 - t) - 0.1, 0, 0.16 * sway), "neck": Vector3(0.3, 0, -0.2 * sway), "hips_at": Vector3(0, -0.03, 0),
			"arm1_1": Vector3(0.6 + t * TAU * 2.0, 0, 1.0), "arm-1_1": Vector3(t * TAU * 2.0 - 0.9, 0, -1.0), "arm1_2": Vector3(0.1, 0, 0), "arm-1_2": Vector3(0.1, 0, 0),
			"foot1_at": Vector3(0, 0.02 + 0.05 * t, 0.10 * t), "foot1": Vector3(-0.9 * t, 0, 0), "foot-1": Vector3(-0.3, 0, 0)}), 0.0, 1.0, _secs(0.72))
	if not await _beat(0.72, take):
		return
	# Down he goes, flat as a tamal.
	var lower := papa.puppet() as Relative
	lower.unwind()
	film.speed(1.0)
	papa.gesture({"chest": Vector3(0.10, 0, 0), "neck": Vector3(0.45, 0, 0), "arm1_1": Vector3(2.5, 0, 0.35), "arm-1_1": Vector3(2.5, 0, -0.35),
		"tail1": Vector3(-0.5, 0, 0), "foot1_at": Vector3(0.03, 0.03, 0.05), "foot-1_at": Vector3(-0.03, 0.0, 0.05)})
	_tween(papa).tween_method(func(t: float) -> void:
		papa.transform = _toppled(toes, facing, way, lerpf(0.36, PI / 2.0, t * t), 0.05 * t), 0.0, 1.0, _secs(0.25))
	if not await _beat(0.25, take):
		return
	Sounds.play(&"deep_pat", 0.8)
	Sounds.play(&"bonk", 1.2)
	Controls.buzz(1.0, 0.3)
	film.hit()
	papa.flat = true
	papa.boing(-5.0)
	# Arms, tail and feet bounce after the rest of him has stopped.
	papa.gesture({"chest": Vector3(-0.05, 0, 0), "neck": Vector3(-0.15, 0, 0), "head": Vector3(-0.1, 0, 0), "arm1_1": Vector3(2.9, 0, 0.7), "arm-1_1": Vector3(2.9, 0, -0.7),
		"tail1": Vector3(0.6, 0, 0), "foot1_at": Vector3(0.05, 0.02, 0.13), "foot-1_at": Vector3(-0.05, 0.02, 0.10), "foot1": Vector3(-0.9, 0, 0), "foot-1": Vector3(-0.9, 0, 0)})
	_tween(papa).tween_method(func(t: float) -> void:
		papa.transform = _toppled(toes, facing, way, PI / 2.0 - 0.10 * sin(minf(t * 2.2, 1.0) * PI), lerpf(0.05, 0.24, 1.0 - pow(1.0 - t, 3.0)))
		papa.position.y += 0.07 * sin(minf(t * 2.2, 1.0) * PI), 0.0, 1.0, _secs(0.55))
	var under: Node3D = _nodes.get(_who(blocker, plan))
	_jolt(papa.position + way * 0.6, 1.9, [papa, under])
	_estela.flash(&"startled", 1.6)
	if under is Guest and under.position.y < 0.2: # Straight up, and there's only one place to come down.
		under.look(&"startled")
		Sounds.play(&"gasp", 1.2)
		if not await _leap(under, toes + way * (0.24 + 0.55) + Vector3(0, 0.33, 0), 0.5, 0.62, take, 0.12):
			return
		Sounds.play(&"boing", 0.8)
		papa.boing(-5.0)
		papa.look(&"stuffed" if papa.puppet().face.moods.has(&"stuffed") else &"startled")
		papa.gesture({"chest": Vector3(0.16, 0, 0), "neck": Vector3(0.5, 0, 0), "head": Vector3(0.3, 0, 0), "arm1_1": Vector3(2.4, 0, 1.2), "arm-1_1": Vector3(2.4, 0, -1.2),
			"tail1": Vector3(-0.5, 0, 0), "foot1_at": Vector3(0.06, 0.02, 0.16), "foot-1_at": Vector3(-0.06, 0.02, 0.16)})
		film.hit(0.5)
		if not await _beat(0.22, take):
			return
		under.gesture()
		under.shove(way * 1.3)
	elif under:
		under.boing(-5.0)
		if not await _beat(0.84, take):
			return
	papa.gesture({"chest": Vector3(-0.05, 0, 0), "neck": Vector3(-0.25, 0, 0), "arm1_1": Vector3(2.7, 0, 0.9), "arm-1_1": Vector3(2.7, 0, -0.9)})
	# One heel for every head in reach, the rest for the floor.
	_estela.feel(&"happy") # Smiling, and very nearly crying.
	_estela.face.also = &"sad"
	_estela.face.also_amount = 0.38
	var wearers: Array = shoes[1]
	_flying = null
	for i in 4:
		var shoe: Node3D = shoes[0][i]
		var wearer: Guest = wearers[i] if i < wearers.size() else null
		if wearer:
			_watched = shoe.position
			if filmed: # Who's next? They've seen it coming.
				_close_up(wearer, Vector3(0.15, 0, 1), Vector2(2.7, 2.5), Vector2(31, 30), HEEL_GAP + 0.1, _crown_of(wearer).y - wearer.position.y - 0.22)
				wearer.look(&"startled")
				wearer.gesture({"neck": Vector3(0.22, 0, 0), "head": Vector3(0.22, 0, 0)})
		var left: float = shoe.get_meta(&"due") - _shoe_clock
		while left > 0.0:
			_watched = shoe.position
			if not await _beat(minf(left, 0.05), take):
				return
			left = shoe.get_meta(&"due") - _shoe_clock
		Sounds.play(&"pat", 1.0 + i * 0.12)
		if wearer: # It's a hat now. Down goes the head, then up it comes.
			wearer.boing(-2.6)
			wearer.gesture({"hips_at": Vector3(0, -0.07, 0), "chest": Vector3(-0.14, 0, 0), "neck": Vector3(-0.34, 0, 0.10), "head": Vector3(-0.20, 0, 0)})
			var head := wearer.puppet().holder("head")
			_stuck.append(head)
			shoe.position = _crown_of(wearer)
			shoe.rotation = Vector3(0, 0, 0.12)
			shoe.reparent(head)
			if not await _beat(0.16, take):
				return
			wearer.gesture()
	_watched = Vector3.INF
	if not await _beat(0.45, take):
		return
	# Up comes one hand, and then the face.
	_estela.sorry = true
	if filmed:
		var chin := papa.global_transform * Vector3(0, 0.95, 0) + Vector3(0, 0.12, 0)
		var both := chin.lerp(under.position, 0.35) + Vector3(0, 0.48, 0) if under is Guest else chin + Vector3(0, 0.2, 0)
		var across := Vector3(-way.z, 0, way.x)
		var eye := film.stand(both, 3.7, 0.85, way * 0.8 + across * (0.9 if across.dot(Vector3(-_estela.position.x + papa.position.x, 0, 1)) > 0.0 else -0.9) + Vector3(0, 0, 0.3),
			[chin, both], _in_the_way([papa, under]))
		film.shot(func(t: float) -> Vector3: return eye.lerp(both, 0.16 * t), func(_t: float) -> Vector3: return both, Vector2(34, 32), 2.0)
	papa.gesture({"chest": Vector3(0.34, 0, 0), "neck": Vector3(0.55, 0, 0), "head": Vector3(0.42, 0, 0), "arm-1_1": Vector3(1.9, 0, -0.5), "arm1_1": Vector3(3.0, 0, 0.4), "arm1_2": Vector3(0.2, 0, 0)})
	papa.look(&"moved", true)
	if not await _beat(0.5, take):
		return
	for wave in 2:
		for lean: float in [0.75, 0.1]:
			papa.puppet().gesture["arm1_1"] = Vector3(3.0, 0, lean)
			if not await _beat(0.2, take):
				return
	if not await _beat(0.5, take):
		return
	_leave_mark(home)
	_loose_thread(home, room.center(blocker))
	_trouble(&"tripped", take)


const HEEL_GAP := 0.78
var _shoe_clock := 0.0


## Sends up four heels, one for each head in reach. Each says when it's due back.
func _heels(papa: Guest, way: Vector3) -> Array:
	var wearers: Array[Guest] = []
	for piece: StringName in _nodes:
		if _nodes[piece] != papa and _nodes[piece] is Guest:
			wearers.append(_nodes[piece])
	wearers.sort_custom(func(a: Guest, b: Guest) -> bool: return a.position.distance_to(papa.position) < b.position.distance_to(papa.position))
	_shoe_clock = 0.0
	var shoes: Array[Node3D] = []
	var clock := _tween(_leftovers)
	clock.tween_property(self, "_shoe_clock", 8.0, 8.0)
	for i in 4:
		var shoe := Node3D.new()
		_leftovers.add_child(shoe)
		shoes.append(shoe)
		(papa.puppet() as Papa)._add_shoe(shoe, Vector3.ZERO, Vector3(0, 40 + i * 70, 0), 3.0)
		var from := papa.position + Vector3(0, 0.55, 0) + way * 0.25
		var spare := _estela.position + Vector3(0, 1.22, 0.55) if i == wearers.size() else papa.position + Vector3(cos(i * 2.2) * 0.8, 0.0, 0.5 + sin(i * 2.2) * 0.4)
		var due := 2.35 + i * HEEL_GAP
		shoe.set_meta(&"due", due)
		shoe.position = from
		_tween(shoe).tween_method(func(t: float) -> void:
			if shoe.get_parent() != _leftovers:
				return
			var to := _crown_of(wearers[i]) if i < wearers.size() else spare
			shoe.position = from.lerp(to, smoothstep(0.1, 0.9, t)) + Vector3(0, 4.0 * t * (1.0 - t) * 2.4, 0)
			shoe.rotation.x = t * TAU * (2.0 + i), 0.0, 1.0, _secs(due))
	return [shoes, wearers]


## Tía fetches the striped balloons herself. They have other plans.
func _float_away(take: int) -> void:
	var tia: Guest = _nodes[&"tia"]
	var balloons: Balloons = _nodes[&"stripes"]
	var home := room.center(plan[&"tia"])
	var points: Array[Vector3] = [tia.position, balloons.position, balloons.position + Vector3(0, 1.9, 0)]
	_frame_on(points, 0.9, 1.2, -36.0)
	_watched = Vector3.INF
	tia.boing(3.0)
	Sounds.play(&"hmm", 1.3)
	if not await _beat(0.9, take):
		return
	_flying = tia
	var way := balloons.position - home
	var beside := balloons.position - way.normalized() * 0.42
	tia.rotation.y = atan2(-way.x, -way.z)
	(tia.puppet() as Relative).arm_swing = 0.8
	_walk(tia, beside, 0.95, false) # Marches straight over.
	for i in 4:
		Sounds.play(&"pat", 1.2)
		if not await _beat(0.24, take):
			return
	tia.feel(Puppet.Mood.MET)
	_tween(tia).tween_property(tia, "rotation:y", PI, _secs(0.2))
	Sounds.play(&"chime")
	if not await _beat(0.8, take):
		return
	balloons.lift_off()
	tia.hold_feet(true)
	Sounds.play(&"whoosh", 0.7)
	for node: Node3D in [tia, balloons]:
		_tween(node).tween_property(node, "position:y", 1.15, _secs(1.7)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _beat(1.0, take):
		return
	Sounds.play(&"gasp")
	tia.boing(-3.0)
	tia.pedal(1.2) # Somebody has looked down.
	if not await _beat(1.2, take):
		return
	_estela.sorry = true
	_leave_mark(home)
	_loose_thread(home, room.center(plan[&"stripes"]))
	_trouble(&"missing_stripes", take)


# --- When it goes right -----------------------------------------------------

func _party(take: int) -> void:
	match String(rules.puzzle.moment):
		"The changing of the shoes":
			if not await _shoes(take):
				return
		"The family photo":
			if not await _family_photo(take):
				return
	_celebrate()


## Papá walks to her along the way that was kept open. Nobody jokes about this.
func _shoes(take: int) -> bool:
	var papa: Guest = _nodes[&"papa"]
	var points: Array[Vector3] = [papa.position, _estela.position + Vector3(0, 0.8, 0)]
	_frame_on(points, 1.0, 1.6)
	_estela.cheering = false
	_estela.feel(&"hopeful")
	papa.feel(Puppet.Mood.WAITING) # The slipper on its cushion, not the handkerchief.
	papa.look(&"moved", true)
	for cell in rules.way_to_her(plan, plan[&"papa"]).slice(1):
		var to := room.center(cell)
		var way := to - papa.position
		_tween(papa).tween_property(papa, "rotation:y", papa.rotation.y + angle_difference(papa.rotation.y, atan2(-way.x, -way.z)), _secs(0.3)).set_trans(Tween.TRANS_SINE)
		_tween(papa).tween_property(papa, "position", to, _secs(0.52))
		Sounds.play(&"pat", 0.8)
		if not await _beat(0.52, take):
			return false
	var facing := _estela.position - papa.position
	_tween(papa).tween_property(papa, "rotation:y", papa.rotation.y + angle_difference(papa.rotation.y, atan2(-facing.x, -facing.z)), _secs(0.25))
	_tween(_estela).tween_property(_estela, "rotation:y", PI + clampf(angle_difference(PI, atan2(facing.x, facing.z)), -1.0, 1.0), _secs(0.4))
	if not await _beat(0.5, take):
		return false
	papa.gesture({"hips_at": Vector3(0, -0.10, 0.07), "chest": Vector3(-0.50, 0, 0), "neck": Vector3(-0.10, 0, 0), "head": Vector3(0.25, 0, 0), "tail1": Vector3(0.3, 0, 0)}) # A bow, knees and all.
	if not await _beat(0.5, take):
		return false
	for i in 4:
		var shoe := Node3D.new()
		_leftovers.add_child(shoe)
		(papa.puppet() as Papa)._add_shoe(shoe, Vector3.ZERO, Vector3.ZERO, 2.2)
		shoe.position = papa.position + Vector3(0, 0.5, 0)
		var foot := _estela.to_global(Vector3(0.2 if i % 2 else -0.2, 0.0, -0.35 if i < 2 else 0.3))
		shoe.rotation.y = _estela.rotation.y
		hop(shoe, foot, _secs(0.35), 0.3)
		if not await _beat(0.4, take):
			return false
		Sounds.play(&"chime", 0.8 + i * 0.12)
	papa.gesture()
	if not await _beat(0.5, take):
		return false
	papa.feel(Puppet.Mood.MET)
	papa.look(&"moved", true)
	return true


## Everybody holds still, for once.
func _family_photo(take: int) -> bool:
	var points: Array[Vector3] = [_estela.position + Vector3(0, 1.0, 0)]
	for piece: StringName in _nodes:
		points.append(_nodes[piece].position)
	_frame_on(points, 0.9, 1.0, -36.0)
	_watched = stage().camera.global_position
	for count in 3:
		Sounds.play(&"pat", 1.0 + count * 0.2)
		if not await _beat(0.5, take):
			return false
	Sounds.play(&"snip", 0.6)
	game.flash()
	_watched = Vector3.INF
	return await _beat(0.6, take)


func _celebrate() -> void:
	state = State.PARTY
	var number := int(Party.made.puzzle)
	if number not in Party.made.solved:
		Party.made.solved.append(number)
	Party.save()
	Sounds.play(&"fanfare")
	Controls.buzz(0.8, 0.5)
	_confetti.restart()
	_estela.cheering = true
	var points: Array[Vector3] = [_estela.position + Vector3(0, 1.2, 0)]
	for piece: StringName in _nodes:
		points.append(_nodes[piece].position)
		_nodes[piece].boing(4.0)
		if _nodes[piece] is Guest:
			_nodes[piece].dancing = true
	_frame_on(points, 1.1, 1.0, -37.0)
	_sew_feelings(plan)
	var words: String = WINS[clampi(int(rules.puzzle.number) - 1, 0, WINS.size() - 1)]
	say("Abuela", words, &"done", 12.0)
	rebuild.emit()
