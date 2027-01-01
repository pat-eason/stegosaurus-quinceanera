class_name Things
extends RefCounted
## Makes furniture and decorations. The first of a kind is built part by part,
## and every later one shares its meshes.

static var _first := {}


static func make(family: String, kind: String, look: int) -> Node3D:
	var key := "%s %s %d" % [family, kind, look]
	if not _first.has(key):
		match family:
			"decor": _first[key] = Decor.make(StringName(kind), look)
			"party": _first[key] = PartyPieces.build(kind, look)
			_: _first[key] = CleaningThings.build(kind) if kind == "carpet" else HallThings.make(StringName(kind))
	return (_first[key] as Node3D).duplicate()


static func every(family: String) -> Dictionary:
	return {"decor": Decor.LIST, "party": PartyPieces.PIECES}.get(family, HallThings.LIST)


## Which list a piece from the box is on.
static func family_of(kind: String) -> String:
	return "party" if PartyPieces.PIECES.has(kind) else "decor" if Decor.LIST.has(kind) else "hall"


static func facts(family: String, kind: String) -> Dictionary:
	return every(family)[kind]


static func on_wall(family: String, kind: String) -> bool:
	return facts(family, kind).get("where", "") == "wall"


## Hangs in the air from a thread, by its top end.
static func hangs(family: String, kind: String) -> bool:
	return kind == "pinata" or facts(family, kind).get("where", "") == "ceiling"


## The flat places other things can stand on, as [area, height].
static func tops(family: String, kind: String) -> Array:
	if family == "hall":
		return HallThings.LIST[kind].tops.map(func(top: Dictionary) -> Array: return [top.rect, top.y])
	var of := facts(family, kind)
	if of.top <= 0.0:
		return []
	var room := Vector2(of.size.x, of.size.z) * 0.8
	return [[Rect2(-room / 2, room), of.top]]


## Frees the shared originals when the game closes.
static func clear() -> void:
	for key: String in _first:
		_first[key].free()
	_first.clear()
