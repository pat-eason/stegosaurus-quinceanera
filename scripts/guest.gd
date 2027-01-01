class_name Guest
extends Node3D
## Moves a guest, the three cousins or the cake around the room. Faces -Z.

## Who says what when the cousins talk: CHISPA plans, BETÚN looks out, MIGAJA has crumbs on.
const COUSINS := {"CHISPA": 0, "BETÚN": 1, "MIGAJA": 2}

var kind: StringName
var dancing := false
var running := false
var asleep := false
var sulking := false
## While a finger is holding it, it follows the finger every frame.
var carried := false
## Lying down, so a squash flattens it front to back.
var flat := false

var _dangle: Dangle
var _shape := Transform3D.IDENTITY
var _mood := Puppet.Mood.WAITING
var _cause := Vector3.INF
var _body: Node3D
var _held := Transform3D.IDENTITY
var _parts: Array[Node3D] = []
var _puppets: Array[Puppet] = []
var _clock := 0.0
var _bounce := 0.0
var _bounce_speed := 0.0
var _turns: Array[Array] = [] # [cousin, words] still to be said.
var _turn_left := 0.0


static func create(guest_kind: StringName) -> Guest:
	var guest := Guest.new()
	guest.kind = guest_kind
	guest.name = String(guest_kind).capitalize()
	return guest


func _ready() -> void:
	_body = Node3D.new()
	_body.visible = false # Until the first pose. Before that they aren't even standing in the right place.
	add_child(_body)
	match kind:
		&"cake":
			var cake := Cake.new()
			_body.add_child(cake)
			_parts.assign(cake.tiers)
			Felt.contact_shadow(self, 0.52)
		&"cousins":
			for i in 3:
				var cousin := Cousin.create(i)
				_body.add_child(cousin)
				Felt.contact_shadow(cousin, 0.17)
				_parts.append(cousin)
				_puppets.append(cousin)
		&"tia", &"papa", &"madrina", &"primo":
			_puppets.append({&"tia": Tia, &"papa": Papa, &"madrina": Madrina, &"primo": Primo}[kind].new())
			_body.add_child(_puppets[0])
			Felt.contact_shadow(self, 0.44)
		&"abuela":
			_puppets.append(Abuela.new())
			_body.add_child(_puppets[0])
			Felt.contact_shadow(self, 0.48)
		&"tio":
			_puppets.append(Tio.new())
			_body.add_child(_puppets[0])
			Felt.contact_shadow(self, 0.5)
	_clock = kind.hash() % 100


## Sets how a guest feels, and where the thing that is wrong stands. The puppet
## acts it out.
func feel(mood: Puppet.Mood, cause := Vector3.INF) -> void:
	_mood = mood
	_cause = cause
	if mood == Puppet.Mood.LIMP and _dangle and _dangle.busy_hands(): # Too proud to go limp.
		mood = Puppet.Mood.WAITING
	for puppet in _puppets:
		puppet.mood = mood
		puppet.cause = cause


## The puppet inside, for scenes that need its own tricks. Null for the cake.
func puppet() -> Puppet:
	return _puppets[0] if not _puppets.is_empty() else null


## Says a line with lips and brows. False for those who can't yet.
func speak(words: String, with := &"") -> bool:
	var who := puppet() as Kin
	if kind == &"cousins":
		_turns.clear()
		_turn_left = 0.0
		for word in words.split(" ", false):
			var named: int = COUSINS.get(word.trim_suffix(":"), -1) if word.ends_with(":") else -1
			if named >= 0:
				_turns.append([named, ""])
			else:
				if _turns.is_empty():
					_turns.append([0, ""])
				_turns[-1][1] += word + " "
	elif who:
		who.speak(words, with)
	return who != null


## Only the face: the body goes on with what it was doing.
func look(with: StringName, tears := false) -> void:
	for who: Puppet in _puppets:
		if who is Kin:
			who.feel(with)
			who.weeping = tears


## How high the face is, for cameras.
func face_height() -> float:
	return {&"cousins": 0.38, &"tio": 0.52, &"abuela": 0.74}.get(kind, 0.86)


func look_at_point(point: Vector3) -> void:
	for puppet in _puppets:
		puppet.look_at_point(point)


## Strikes a pose over whatever the mood was doing, bone by bone. Empty lets go of it.
## Each joint gets there in its own time, so ask for the big poses and nothing between.
func gesture(pose := {}) -> void:
	for puppet in _puppets:
		if puppet is Relative:
			puppet.gesture = pose
			if pose.is_empty():
				puppet.unwind()


## A push to the top of the body. It rocks over its feet and comes back.
func shove(push: Vector3) -> void:
	for puppet in _puppets:
		if puppet is Relative:
			puppet.tread.shove(push)


func pedal(hard: float) -> void:
	for puppet in _puppets:
		if puppet is Relative:
			puppet.pedal = hard


func loosen(much: float) -> void:
	for puppet in _puppets:
		if puppet is Relative:
			puppet.loose = much


func hold_feet(off_the_ground: bool) -> void:
	for puppet in _puppets:
		if puppet is Relative:
			puppet.tread.airborne = off_the_ground


## Give the felt a squash. Positive stretches up, negative squashes down.
func boing(amount := -3.0) -> void:
	_bounce_speed += amount
	for part in _body.get_children():
		if part is Cake:
			part.wobble(amount)


func calm() -> void:
	if _dangle:
		_dangle.stop()
	dancing = false
	running = false
	asleep = false
	sulking = false
	flat = false
	gesture()
	hold_feet(false)
	pedal(0.0)
	for puppet in _puppets:
		if puppet is Papa:
			puppet.dropped = false
	rotation = Vector3(0, rotation.y, 0)
	for part in _parts:
		part.visible = true


## The cousins leave only the bottom tier.
func get_eaten() -> void:
	for i in range(1, _parts.size()):
		_parts[i].visible = false
	boing()


## Picked up by the scruff, and put down again. See dangle.gd.
func raise() -> void:
	carried = true
	if not _puppets.is_empty():
		if not _dangle:
			_dangle = Dangle.new(self)
		_dangle.raise()
		feel(_mood, _cause)


func put_down() -> void:
	carried = false
	if _dangle:
		_dangle.drop()


## Still swinging, falling or getting over it.
func up_in_the_air() -> bool:
	return _dangle != null and _dangle.stage != Dangle.OVER


func _process(delta: float) -> void:
	if not _turns.is_empty():
		_turn_left -= delta
		if _turn_left <= 0.0:
			var turn: Array = _turns.pop_front()
			_turn_left = (_puppets[turn[0]] as Kin).say(turn[1]) + 0.12
	if up_in_the_air():
		if Pace.ticks(delta):
			_dangle.act(_mood)
			_move_body(Pace.delta)
			_shape = _body.transform
			_body.visible = true
		if up_in_the_air():
			_body.global_transform = _dangle.carry(delta) * _shape
			_held = _body.global_transform
			if not up_in_the_air(): # Only just landed after a tap.
				feel(_mood, _cause)
		else:
			feel(_mood, _cause)
			_held = _body.global_transform
		return
	if not Pace.ticks(delta):
		if not carried:
			_body.global_transform = _held
	else:
		_move_body(Pace.delta)
		_held = _body.global_transform
		_body.visible = true


func _move_body(delta: float) -> void:
	_body.transform = Transform3D.IDENTITY
	_clock += delta
	var steps := ceili(delta / 0.02)
	for i in steps:
		_bounce_speed += (-_bounce * 220.0 - _bounce_speed * 7.0) * delta / steps
		_bounce = clampf(_bounce + _bounce_speed * delta / steps, -0.45, 0.5)
	var stretch := 1.0 + _bounce
	var lift := 0.0
	var tilt := 0.0
	if dancing and _puppets.is_empty(): # The cake has no feet.
		lift = absf(sin(_clock * 6.0)) * 0.16
		tilt = sin(_clock * 6.0) * 0.14
	for i in _puppets.size():
		var dancer := _puppets[i] as Relative
		if dancer: # Everybody hears the same beat, and half of them start on the other foot.
			dancer.groove = _clock - kind.hash() % 100 + PI / 5.6 * (kind.hash() / 100 % 2 + i) if dancing and dancer.gesture.is_empty() else -1.0
	if asleep:
		stretch += sin(_clock * 2.6) * 0.09
	if sulking:
		stretch -= 0.12
	if kind == &"tio":
		(_puppets[0] as Tio).asleep = asleep
	_body.position.y = lift
	_body.rotation.z = tilt
	var thin := 1.0 / sqrt(stretch)
	_body.scale = Vector3(thin, thin, stretch) if flat else Vector3(thin, stretch, thin)
	if kind == &"cousins":
		for i in _parts.size():
			var rest := Vector3((i - 1) * 0.29, 0, 0.14 if i == 1 else -0.10)
			(_parts[i] as Cousin).wild = running or dancing
			if running:
				var angle := _clock * 7.0 + TAU * i / 3.0
				rest = Vector3(sin(angle), 0, cos(angle)) * 0.33
				_parts[i].rotation.y = angle - PI / 2.0
			else:
				_parts[i].rotation.y = 0.0
			rest.y = absf(sin(_clock * (9.0 if running else 3.0) + i * 1.3)) * (0.13 if running else 0.035)
			_parts[i].position = rest
			_parts[i].rotation.x = 0.0
			_parts[i].rotation.z = 0.0
			if up_in_the_air():
				_parts[i].transform *= _dangle.bunch(i)
