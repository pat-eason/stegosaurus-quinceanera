extends Node
## Everything the player has made for Estela's party. Saved after each change.

signal changed

const FILE := "user://estela.json"
const PARTS: Array[StringName] = [&"location", &"dress", &"food", &"decorations"]
const FRESH := {
	"done": [], "wishes": [], "partied": false, "tries": 0,
	"flaps": [], "set": "room", "walls": 0, "floor": 0,
	"skirt": "slim", "cloth": 0, "trim": 0, "bow": 0, "crown": 0,
	"dish": "cake", "icing": 0, "topper": 0,
	"banner": "garland", "paper": 0, "snips": [],
	"seats": {},
	"puzzle": 1, "places": {}, "taped": false, "solved": [],
	"hall": {},
	"run": {},
}
const SETTINGS := {
	"tilt": true, "fuzz": 0, "poses": Pace.ON_TWOS, "clear": false, "calm": false, "sound": true, "prompts": -1, "fps": false, "snap": true, "taps": false,
}

var made := FRESH.duplicate(true)
var settings := SETTINGS.duplicate()
## Tests and screenshots leave the player's own save alone.
var keep := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	keep = not ("--no-save" in args)
	if keep and FileAccess.file_exists(FILE):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if saved is Dictionary:
			_copy(saved.get("made", {}), made)
			_copy(saved.get("settings", {}), settings)
	if "--ready" in args: # Skip to the big day with everything made.
		made.snips = CraftRules.PATTERN.duplicate(true)
		for part in PARTS:
			finish(part)


func has(part: StringName) -> bool:
	return String(part) in made.done


func ready_to_party() -> bool:
	return PARTS.all(has)


func finish(part: StringName) -> void:
	if not has(part):
		made.done.append(String(part))
	save()


func wished(wish: StringName) -> bool:
	return String(wish) in made.wishes


func grant(wish: StringName) -> void:
	if not wished(wish):
		made.wishes.append(String(wish))
	save()


## Changing the set, skirt, dish or banner changes the room, so the old seats go.
func choose(what: String, value: Variant) -> void:
	if made[what] == value:
		return
	made[what] = value
	if what in ["set", "skirt", "dish", "banner"]:
		made.seats = {}
	save()


func start_over() -> void:
	made = FRESH.duplicate(true)
	save()


func save() -> void:
	changed.emit()
	if not keep:
		return
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"made": made, "settings": settings}))


## Takes only the values this version knows, so an old or damaged save can't
## break the game. JSON turns whole numbers into decimals, so turn them back.
func _copy(from: Variant, to: Dictionary) -> void:
	if not from is Dictionary:
		return
	for key: String in to:
		if not from.has(key):
			continue
		var value: Variant = from[key]
		if to[key] is int and value is float:
			value = int(value)
		if typeof(value) == typeof(to[key]):
			to[key] = value
