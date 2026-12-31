class_name Run
extends RefCounted
## Estela's whole party, one step after another: her profile, cleaning the
## hall, the interviews, decorating, planning who goes where, the party, and
## what everybody posted about it. Remembers what the player chose on the way.

const STEPS: Array[StringName] = [&"run_profile", &"run_clean", &"run_interview", &"run_decorate", &"run_plan", &"run_feed"]
const NAMES := ["Estela’s profile", "Clean the hall", "Meet the family", "Decorate", "Who goes where", "What they posted"]
const FOLDER := "user://party_photos"
const WIDE := 640

static var _files := {}
static var _photos := {}


static func made() -> Dictionary:
	return Party.made.run


static func part() -> StringName:
	return STEPS[clampi(int(made().get("step", 0)), 0, STEPS.size() - 1)]


static func open(game: Game, step: StringName) -> void:
	made()["step"] = STEPS.find(step)
	Party.save()
	game.go(step)


static func next(game: Game) -> void:
	open(game, STEPS[mini(STEPS.find(game.part) + 1, STEPS.size() - 1)])


static func start_over() -> void:
	Party.made.run = {}
	_photos.clear()
	Party.save()


## What was decided in the interviews.
static func pick(what: String, otherwise := "") -> String:
	return made().get("picks", {}).get(what, otherwise)


static func choose(what: String, value: String) -> void:
	if not made().has("picks"):
		made()["picks"] = {}
	made().picks[what] = value
	Party.save()


## One of the text files in data/, read once.
static func text(file: String) -> Dictionary:
	if not _files.has(file):
		_files[file] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))
	return _files[file]


## Puts Estela in the dress that was chosen, and a ribbon on her tail if
## somebody noticed that she wanted one.
static func dress(estela: Estela) -> void:
	if pick("dress") == "gown":
		estela.gown = true # The one everybody pictures: her round 1 gown.
	else:
		var small := Gown.new()
		estela.add_child(small)
		small.wear(estela, {"skirt": "slim", "cloth": 0, "trim": 0, "bow": 0, "crown": 0})
	if pick("tail") == "ribbon":
		var bow := ribbon()
		estela.holder("tail4").add_child(bow)
		bow.position = Vector3(0, 0.12, 0.04)
		bow.rotation_degrees = Vector3(-25, 180, 0)


static func ribbon(scale := 1.0) -> Node3D:
	var bow := Node3D.new()
	var satin := Felt.material(Color("f06fa4"), false)
	for side: int in [-1, 1]:
		Felt.add(bow, Felt.ball(0.12), satin, Vector3(side * 0.13, 0.02, 0), Vector3(1.15, 0.85, 0.45), Vector3(0, 0, side * 18))
		Felt.add(bow, Felt.ball(0.07), satin, Vector3(side * 0.06, -0.13, 0.01), Vector3(0.6, 1.5, 0.25), Vector3(0, 0, side * 16))
	Felt.add(bow, Felt.ball(0.055), Felt.material(Color("c92f72"), false), Vector3(0, 0.01, 0.05))
	bow.scale = Vector3.ONE * scale
	return bow


# --- Photos taken during the party ------------------------------------------

## Keeps a picture of the stage under a name, cut square like a post.
static func keep(photo_name: String, image: Image) -> void:
	if not image or image.is_empty():
		return
	var side := mini(image.get_width(), image.get_height())
	var square := image.get_region(Rect2i((image.get_width() - side) / 2, (image.get_height() - side) / 2, side, side))
	square.resize(WIDE, WIDE, Image.INTERPOLATE_LANCZOS)
	_photos[photo_name] = ImageTexture.create_from_image(square)
	if Party.keep:
		DirAccess.make_dir_recursive_absolute(FOLDER)
		square.save_jpg("%s/%s.jpg" % [FOLDER, photo_name], 0.88)


static func photo(photo_name: String) -> Texture2D:
	if not _photos.has(photo_name) and Party.keep:
		var image := Image.new()
		var file := "%s/%s.jpg" % [FOLDER, photo_name]
		if FileAccess.file_exists(file) and image.load(file) == OK:
			_photos[photo_name] = ImageTexture.create_from_image(image)
	return _photos.get(photo_name)


static func forget_photos() -> void:
	_photos.clear()
	if Party.keep and DirAccess.dir_exists_absolute(FOLDER):
		for file in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute("%s/%s" % [FOLDER, file])


# --- The furnished hall -----------------------------------------------------

const SQUARES := Vector2i(8, 6)


## Pieces that fill whole squares and snap to them.
static func squares(kind: String, turn := 0) -> Vector2i:
	var room := Vector2i.ZERO
	if PartyPieces.PIECES.has(kind):
		room = PartyPieces.PIECES[kind].get("squares", Vector2i.ZERO)
	elif kind in ["balloons", "jukebox"]:
		room = Vector2i.ONE
	return Vector2i(room.y, room.x) if (turn / 2) % 2 else room


static func corner(at: Vector3, room: Vector2i) -> Vector2i:
	return Vector2i(roundi(at.x + SQUARES.x / 2.0 - room.x / 2.0), roundi(at.z + SQUARES.y / 2.0 - room.y / 2.0))


static func cells(kind: String, at: Vector3, turn := 0) -> Array[Vector2i]:
	var room := squares(kind, turn)
	var found: Array[Vector2i] = []
	if room == Vector2i.ZERO:
		var cell := Vector2i(floori(at.x + SQUARES.x / 2.0), floori(at.z + SQUARES.y / 2.0))
		return [cell.clamp(Vector2i.ZERO, SQUARES - Vector2i.ONE)]
	var first := corner(at, room)
	for y in room.y:
		for x in room.x:
			found.append(first + Vector2i(x, y))
	return found


## Stands in the way of somebody walking.
static func is_solid(family: String, kind: String) -> bool:
	if kind in ["dance_floor", "party_chair", "flower_arch"] or Things.on_wall(family, kind) or Things.hangs(family, kind):
		return false
	return Things.facts(family, kind).size.y > 0.1 and Things.facts(family, kind).get("where", "floor") == "floor"
