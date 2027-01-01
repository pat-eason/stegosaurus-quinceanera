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
			list.append([node.position, 0.6, 1.3])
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


## One turn on her mark. Her tail points along (sin, cos) of her angle.
func _spin(from: float, to: float, seconds: float, take: int) -> bool:
	_estela.cheering = false
	_estela.feel(&"laughing")
	Sounds.play(&"whoosh")
	var spin := _tween(_estela).set_parallel()
	spin.tween_property(_estela, "rotation:y", to, _secs(seconds)).from(from).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	spin.tween_property(_estela, "tail_swing", 0.0, _secs(seconds)).from(-0.3)
	return await _beat(seconds + 0.2, take)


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
	_estela.cheering = true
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
		if not await _beat(0.09, take):
			return
	if filmed: # The camera comes closer as the lens opens, so the room falls away.
		_close_up(struck, _estela.position - struck.position + Vector3(0, 0, 2.4), Vector2(3.4, 1.35), Vector2(17, 42), 0.75)
		if not await _beat(0.3, take):
			return
	struck.boing(-3.0) # Oh. Oh no.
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
		if _nodes[piece] != guest:
			_nodes[piece].boing(-3.5)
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
		Sounds.play(&"ah", 0.8 + swell * 0.4)
		_tween(primo).tween_property(primo, "sneeze", swell, _secs(0.4))
		guest.boing(2.0)
		if not await _beat(0.62, take):
			return
	if filmed:
		if not await _beat(0.45, take): # Maybe it went away.
			return
		_frame_on(points, 0.8, 2.6)
		stage().film.hit()
	primo.sneeze = -1.0
	Sounds.play(&"achoo")
	Controls.buzz(1.0, 0.3)
	guest.boing(-5.0)
	vase.go_bald()
	var here: Vector2i = plan[who]
	for piece in rules.pieces:
		if piece == who or not plan[piece] in rules.beside(here) or not _nodes[piece] is Guest:
			continue
		var blown: Guest = _nodes[piece]
		var away := (blown.position - guest.position).normalized()
		blown.boing(-3.0)
		_tween(blown).tween_property(blown, "position", blown.position + away * 0.85, _secs(0.4)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween(blown).tween_property(blown, "rotation:x", -0.35 * signf(away.z if absf(away.z) > 0.5 else 1.0), _secs(0.3))
	var recoil := (guest.position - vase.position).normalized() * 0.4
	if guest.position.y > 0.2: # Clean off his chair.
		recoil *= 1.9
		_tween(guest).tween_property(guest, "position:y", 0.0, _secs(0.5)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var back := _tween(guest).set_parallel()
	for axis: String in ["x", "z"]:
		back.tween_property(guest, "position:" + axis, guest.position[axis] + recoil[axis], _secs(0.35)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not await _beat(1.1, take):
		return
	primo.sneeze = 0.0
	if not await _beat(0.5, take):
		return
	_loose_thread(guest.position, vase.position)
	_trouble(&"sneeze", take)


func _climb(take: int) -> void:
	var abuela: Guest = _nodes[&"abuela"]
	var tall := _who(_found[0][2][0], plan)
	var blocker: Node3D = _nodes[tall]
	var points: Array[Vector3] = [abuela.position, blocker.position + Vector3(0, 1.0, 0), _estela.position]
	_frame_on(points, 0.8)
	for way: float in [0.4, -0.4]: # She leans. So do they.
		_tween(blocker).tween_property(blocker, "rotation:z", way * 0.7, _secs(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sounds.play(&"hmm", 1.0 if way > 0.0 else 1.15)
		if not await _beat(0.62, take):
			return
	_tween(blocker).tween_property(blocker, "rotation:z", 0.0, _secs(0.15))
	var top := blocker.position + Vector3(0, 1.0 if blocker is Balloons else 0.88, 0.05)
	var filmed := stage().film.rolling
	if filmed: # Up she goes.
		var both := blocker.position + Vector3(0, 1.0, 0)
		_look_in(both, Vector2(3.9, 3.5), [both, top + FACE], [abuela, blocker], Vector2(38, 36), 1.3)
	hop(abuela, top, _secs(0.55), 0.7)
	Sounds.play(&"boing")
	if not await _beat(0.58, take):
		return
	Sounds.play(&"deep_pat")
	blocker.boing(-6.0)
	abuela.boing(-3.0)
	if not await _beat(0.5, take):
		return
	abuela.feel(Puppet.Mood.MET)
	abuela.look(&"proud") # Finally. A good seat.
	if filmed:
		_close_up(abuela, Vector3(0.25, 0, 1), Vector2(3.3, 2.7), Vector2(30, 29), 2.0, 0.60)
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


## Papá tries every way out, then goes over the top. All four heels go up.
func _trip(take: int) -> void:
	var papa: Guest = _nodes[&"papa"]
	var home := room.center(plan[&"papa"])
	var closed: Array[Vector2i] = []
	closed.assign(_found[0][2])
	var points: Array[Vector3] = [papa.position, _estela.position, papa.position + Vector3(0, 1.2, -0.6)]
	_frame_on(points, 0.8, 1.8)
	var filmed := stage().film.rolling
	if filmed:
		var heart := home + Vector3(0, 0.72, 0)
		_look_in(heart, Vector2(3.5, 2.9), [heart, home + FACE], [papa], Vector2(36, 34), 2.4)
	_watched = Vector3.INF
	_flying = papa
	closed.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - rules.mark).length() > (b - rules.mark).length())
	for cell in closed:
		var way := room.center(cell) - home
		var go := _tween(papa)
		go.tween_property(papa, "rotation:y", lerp_angle(papa.rotation.y, atan2(-way.x, -way.z), 1.0), _secs(0.18))
		go.tween_property(papa, "position", home + way * 0.42, _secs(0.25))
		go.tween_property(papa, "position", home, _secs(0.25))
		if not await _beat(0.45, take):
			return
		Sounds.play(&"pat", 0.7)
		papa.boing(-3.0)
		if _nodes.get(_who(cell, plan)):
			_nodes[_who(cell, plan)].boing(-2.0)
		if not await _beat(0.4, take):
			return
	var blocker: Vector2i = closed[-1] if not closed.is_empty() else plan[&"papa"]
	var over := room.center(blocker) - home
	Sounds.play(&"hmm")
	if not await _beat(0.35, take):
		return
	hop(papa, home + over * 0.8 + Vector3(0, 0.45, 0), _secs(0.45), 0.55)
	Sounds.play(&"boing")
	if not await _beat(0.45, take):
		return
	Sounds.play(&"bonk", 1.2)
	papa.feel(Puppet.Mood.LIMP)
	var under: Node3D = _nodes.get(_who(blocker, plan))
	if under:
		under.boing(-6.0)
	_tween(papa).tween_property(papa, "rotation:x", -PI * 0.42, _secs(0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# One heel for every head in reach, the rest for the floor.
	var landings: Array[Vector3] = []
	var wearers: Array[Guest] = []
	var shoes: Array[Node3D] = []
	for piece: StringName in _nodes:
		if _nodes[piece] != papa and _nodes[piece] is Guest:
			wearers.append(_nodes[piece])
	wearers.sort_custom(func(a: Guest, b: Guest) -> bool: return a.position.distance_to(papa.position) < b.position.distance_to(papa.position))
	for guest in wearers:
		landings.append(_crown_of(guest))
	var gap := 0.62 if filmed else 0.24
	landings.append(_estela.position + Vector3(0, 1.22, 0.55))
	for i in range(landings.size(), 4):
		landings.append(home + Vector3(cos(i * 2.2) * 0.8, 0.0, 0.5 + sin(i * 2.2) * 0.4))
	# Smiling, and very nearly crying.
	_estela.feel(&"happy")
	_estela.face.also = &"sad"
	_estela.face.also_amount = 0.38
	for i in 4:
		var shoe := Node3D.new()
		_leftovers.add_child(shoe)
		shoes.append(shoe)
		(papa.puppet() as Papa)._add_shoe(shoe, Vector3.ZERO, Vector3(0, 40 + i * 70, 0), 3.0)
		var from := papa.position + Vector3(0, 0.6, 0)
		var to := landings[i]
		shoe.position = from
		_tween(shoe).tween_method(func(t: float) -> void:
			if shoe.get_parent() != _leftovers:
				return
			shoe.position = from.lerp(to, t) + Vector3(0, 4.0 * t * (1.0 - t) * 1.5, 0)
			shoe.rotation.x = t * TAU * 2.0, 0.0, 1.0, _secs(0.8 + i * gap))
	if not await _beat(0.55 if filmed else 0.8, take):
		return
	for i in 4:
		if filmed: # Who's next?
			if i < wearers.size():
				_close_up(wearers[i], Vector3(0.15, 0, 1), Vector2(2.5, 2.35), Vector2(30, 30), gap + 0.1, landings[i].y - wearers[i].position.y - 0.16)
			if not await _beat(0.25, take):
				return
		Sounds.play(&"pat", 1.0 + i * 0.12)
		if i < wearers.size(): # It's a hat now.
			wearers[i].boing(-4.0)
			wearers[i].look(&"startled")
			var head := wearers[i].puppet().holder("head")
			_stuck.append(head)
			shoes[i].position = _crown_of(wearers[i])
			shoes[i].reparent(head)
		if not await _beat(gap - 0.25 if filmed else gap, take):
			return
	_estela.sorry = true
	if not await _beat(0.8, take):
		return
	_leave_mark(home)
	_loose_thread(home, room.center(blocker))
	_trouble(&"tripped", take)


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
	for i in range(1, 5): # Marches straight over.
		hop(tia, home.lerp(beside, i / 4.0), _secs(0.17), 0.12)
		Sounds.play(&"pat", 1.2)
		if not await _beat(0.19, take):
			return
	tia.feel(Puppet.Mood.MET)
	_tween(tia).tween_property(tia, "rotation:y", PI, _secs(0.2))
	Sounds.play(&"chime")
	if not await _beat(0.8, take):
		return
	balloons.lift_off()
	Sounds.play(&"whoosh", 0.7)
	for node: Node3D in [tia, balloons]:
		_tween(node).tween_property(node, "position:y", 1.15, _secs(1.7)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _beat(1.0, take):
		return
	Sounds.play(&"gasp")
	tia.boing(-3.0)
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
		_tween(papa).tween_property(papa, "rotation:y", papa.rotation.y + angle_difference(papa.rotation.y, atan2(-way.x, -way.z)), _secs(0.2))
		hop(papa, to, _secs(0.5), 0.07)
		Sounds.play(&"pat", 0.8)
		if not await _beat(0.52, take):
			return false
	var facing := _estela.position - papa.position
	_tween(papa).tween_property(papa, "rotation:y", papa.rotation.y + angle_difference(papa.rotation.y, atan2(-facing.x, -facing.z)), _secs(0.25))
	_tween(_estela).tween_property(_estela, "rotation:y", PI + clampf(angle_difference(PI, atan2(facing.x, facing.z)), -1.0, 1.0), _secs(0.4))
	if not await _beat(0.5, take):
		return false
	_tween(papa).tween_property(papa, "rotation:x", -0.45, _secs(0.4)).set_trans(Tween.TRANS_SINE) # A bow.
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
	_tween(papa).tween_property(papa, "rotation:x", 0.0, _secs(0.3))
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
