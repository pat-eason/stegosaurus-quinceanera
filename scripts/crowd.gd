class_name Crowd
extends Node3D
## Hundreds of background guests for the price of a few main ones. Give it
## places to stand, tell it what to watch, and call startle() when it all goes
## wrong: the shock spreads outward and every pupil swings toward the trouble.

const Act := CrowdPuppet.Act
const COLORS := [ # Neighbors share cloth, but have different felt and trim.
	[Color("85ab85"), Color("f5c677"), Color("79baa4")], [Color("cd9079"), Color("b5e1be"), Color("41978f")],
	[Color("72aba5"), Color("faad73"), Color("ce6881")], [Color("ba86a6"), Color("ac536c"), Color("f1a786")],
	[Color("c99a61"), Color("e1e9bc"), Color("7fb8d3")], [Color("84ad94"), Color("99d3dc"), Color("527fa7")],
	[Color("9694bd"), Color("cf7754"), Color("efd082")], [Color("74a6a2"), Color("f6c788"), Color("db8564")],
	[Color("cd807c"), Color("daa6ce"), Color("836398")], [Color("d9ac65"), Color("efb888"), Color("af89bb")],
]

static var _cast: Array = [] # Four outfits per shape.
static var _poses: ImageTexture

## Real shadows cost a second drawing of everyone. A soft patch is always there.
var casts_shadows := true:
	set(on):
		casts_shadows = on
		for group in _groups:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var _groups: Array[MultiMeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _now := 0.0


## Forget the recordings when a scene closes for good.
static func clear() -> void:
	_cast.clear()
	_poses = null


## Puts a guest on every place. They face -Z of the place.
func fill(places: Array[Transform3D], chance := 7) -> void:
	_prepare()
	for child in get_children():
		child.free()
	_groups.clear()
	_materials.clear()
	var random := RandomNumberGenerator.new()
	random.seed = chance
	var rows := []
	for kind in _cast.size() * CrowdPuppet.OUTFITS:
		rows.append([])
	var neighbors := {}
	var pairs := {}
	var uncles: Array[Vector3] = []
	var styles: Array[int] = []
	var falls: Array[Vector3] = []
	var last := -1
	for place in places:
		var shape := random.randi() % _cast.size()
		if shape == last: # Neighbors look different.
			shape = (shape + 1) % _cast.size()
		last = shape
		var outfit := random.randi() % CrowdPuppet.OUTFITS
		# Break up runs of hats. Sometimes two neighbors have a secret.
		var cell := Vector2i(roundi(place.origin.x / 0.62), roundi(place.origin.z / 0.60))
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not neighbors.has(cell + step):
				continue
			var other: Transform3D = neighbors[cell + step][0]
			var local := place.basis.inverse() * (other.origin - place.origin)
			var next: int = neighbors[cell + step][1]
			if next == 2 and absf(local.x) > 0.41 and not pairs.has(other) and random.randf() < 0.42:
				pairs[other] = place.origin
				pairs[place] = other.origin
				outfit = 2
				break
			if next == outfit:
				outfit = (outfit + 1) % CrowdPuppet.OUTFITS
		neighbors[cell] = [place, outfit]
		rows[shape * CrowdPuppet.OUTFITS + outfit].append(place)
	for kind in rows.size():
		var shape := kind / CrowdPuppet.OUTFITS
		var outfit := kind % CrowdPuppet.OUTFITS
		if outfit == 0:
			_materials.append(_material(shape))
		if rows[kind].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = _cast[shape][outfit]
		many.instance_count = rows[kind].size()
		for i in rows[kind].size():
			var place: Transform3D = rows[kind][i]
			var kid := outfit == 0 and random.randf() < 0.58
			var size := random.randf_range(0.9, 1.09) * (0.64 if kid else 1.0)
			var facing := Basis(Vector3.UP, random.randf_range(-0.36, 0.36))
			var person := _person(random, outfit + 1, place.origin, kid)
			if outfit == 1:
				# Nearby uncles pick different hats and whiskers.
				var available := [0, 1, 2, 3]
				for j in uncles.size():
					if place.origin.distance_squared_to(uncles[j]) < 1.0 and available.size() > 1:
						available.erase(styles[j])
				var style: int = available[int(person.r) % available.size()]
				uncles.append(place.origin)
				styles.append(style)
				person.b += style * 100
			if person.g == Act.FAINT:
				# Long necks and near neighbors need more room than a seat.
				if shape == 0:
					person.g = Act.GASP
				for seat in falls:
					if seat.distance_squared_to(place.origin) < 1.1:
						person.g = Act.GASP
						break
				if person.g == Act.FAINT:
					falls.append(place.origin)
			if pairs.has(place):
				var friend: Vector3 = place.basis.inverse() * (pairs[place] - place.origin)
				facing = Basis(Vector3.UP, -signf(friend.x) * 0.52)
				person.a = Act.WHISPER if friend.x < 0 else Act.CHAT
			many.set_instance_transform(i, place * Transform3D(facing.scaled(Vector3.ONE * size), Vector3.ZERO))
			many.set_instance_custom_data(i, person)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = _materials[-1]
		add_child(node)
		_groups.append(node)
	_ground(places)
	casts_shadows = casts_shadows
	_tell(&"now", _now)


func _material(shape: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/crowd.gdshader")
	mat.set_shader_parameter(&"fibers", Felt.fibers())
	mat.set_shader_parameter(&"wool_scan", preload("res://models/crowd/wool.png"))
	mat.set_shader_parameter(&"poses", _poses)
	for column: Array in [[&"skins", 0], [&"accents", 1], [&"cloths", 2]]:
		mat.set_shader_parameter(column[0], COLORS.map(func(set_of: Array) -> Color: return set_of[column[1]]))
	mat.set_shader_parameter(&"first_row", shape * CrowdPuppet.Act.size() * CrowdPuppet.POSES)
	return mat


## Everyone keeps an eye on this spot, in world space.
func watch(point: Vector3) -> void:
	_tell(&"interest", point)


## Something went wrong here. The news travels outward from the spot.
func startle(point: Vector3) -> void:
	_tell(&"cause", point)
	_tell(&"cause_at", floorf(_now))


func calm() -> void:
	_tell(&"cause_at", -1.0)


func _process(delta: float) -> void:
	if not Pace.ticks(delta) or _materials.is_empty():
		return
	if Pace.poses_per_second == Pace.SMOOTH:
		_now += Pace.delta * Pace.ON_TWOS
	else:
		_now = floorf(_now) + 1.0
	_tell(&"now", _now)


func _tell(what: StringName, value: Variant) -> void:
	for mat in _materials:
		mat.set_shader_parameter(what, value)


## Phase, reaction, clothing and everyday act. The hundreds digit picks a hat.
func _person(random: RandomNumberGenerator, outfit: int, at: Vector3, kid: bool) -> Color:
	var usual: Array
	var shock := [Act.GASP, Act.GASP, Act.LAUGH, Act.FAINT]
	match outfit:
		1:
			usual = [Act.CHEER, Act.CHEER, Act.DANCE] if kid else [Act.SULK, Act.SULK, Act.DOZE]
			shock = [Act.LAUGH, Act.LAUGH, Act.GASP]
		2:
			usual = [Act.FOLD, Act.FOLD, Act.DOZE, Act.DANCE]
		3:
			usual = [Act.WHISPER, Act.WHISPER, Act.CHAT, Act.DANCE]
		4:
			usual = [Act.DOZE, Act.CHAT, Act.CHEER]
	var family := posmod(floori(at.x / 2.0) + 3 * floori(at.z / 1.8), 5)
	var palette := family * 2 + random.randi() % 2
	return Color(random.randi() % CrowdPuppet.POSES, shock[random.randi() % shock.size()],
		palette + 10 * outfit + (100 if kid else 0), usual[random.randi() % usual.size()])


## One soft patch under each guest, all in one call.
func _ground(places: Array[Transform3D]) -> void:
	var holder := Node3D.new()
	Felt.contact_shadow(holder, 0.27)
	var one: MeshInstance3D = holder.get_child(0)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one.mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i].translated(Vector3.UP * 0.014))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = one.material_override
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	holder.free()


## Builds each shape once, records its acts and throws the puppet away.
func _prepare() -> void:
	if not _cast.is_empty():
		return
	var film: Image
	var tall := CrowdPuppet.Act.size() * CrowdPuppet.POSES
	for shape in CrowdPuppet.SHAPES.size():
		var puppet := CrowdPuppet.create(shape)
		add_child(puppet)
		if not film:
			film = Image.create_empty(96, tall * CrowdPuppet.SHAPES.size(), false, Image.FORMAT_RGBAH)
		film.blit_rect(puppet.recording, Rect2i(Vector2i.ZERO, puppet.recording.get_size()), Vector2i(0, shape * tall))
		_cast.append(puppet.meshes)
		puppet.free()
	_poses = ImageTexture.create_from_image(film)
