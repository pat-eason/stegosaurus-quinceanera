extends Activity
## The hub: Estela's room with everything made so far, and what is left to do.

const JOBS := [
	[&"location", "Place", "Stand up the pop-up set", "Set up and papered"],
	[&"dress", "Dress", "Cut a gown from two scraps", "Sewn and twirled"],
	[&"food", "Food", "Work out a lost recipe", "Cooked and tasted"],
	[&"decorations", "Décor", "Fold, snip and unfold", "Cut and ready to hang"],
]

var _estela: Estela


func _init() -> void:
	middle = Vector3(-0.15, 0.3, 0.1)
	reach = Vector2(5.9, 5.0)


func _ready() -> void:
	add_child(PartyRoom.create(Party.made, not Party.has(&"location")))
	_estela = dressed_estela()
	_estela.position = PlaySet.tile_center(RoomRules.TWIRL)
	_estela.rotation.y = PI * 0.8
	if Party.has(&"food"):
		Cake.icing_choice = Party.made.icing
		Cake.topper_choice = Party.made.topper
		_stand(&"cake", Vector2i(3, 1))
		if Party.made.dish == "tacos":
			_stand(&"tacos", Vector2i(3, 2))
	if Party.has(&"decorations") and Party.made.banner == "banner":
		var banner := PartyRoom.banner(Party.made)
		banner.position = Vector3(-1.4, 0, -1.2)
		add_child(banner)
	if Party.made.done.is_empty():
		say("Estela", "I'm turning fifteen! We need a place, a dress, food and decorations. Where shall we start?", &"plain", 9.0)
	elif Party.ready_to_party() and not Party.made.partied:
		say("Abuela", "Everything is ready, mija. Now, where do we put everybody?")


func _stand(kind: StringName, cell: Vector2i) -> void:
	var guest: Guest = TacoGuest.new() if kind == &"tacos" else Guest.create(kind)
	add_child(guest)
	guest.position = PlaySet.tile_center(cell)
	guest.rotation.y = PI


func heading() -> String:
	return "Estela's quince"


func fill_tray(tray: VBoxContainer) -> void:
	if not Cloth.compact:
		tray.add_child(Cloth.words("Make each part in any order.", &"body"))
	for job: Array in JOBS:
		var done := Party.has(job[0])
		var button := FeltButton.new(&"petal")
		button.padding = Vector4(14, 5, 14, 7) if Cloth.compact else Vector4(18, 11, 18, 13)
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.accessibility_name = "%s. %s" % [job[1], job[3 if done else 2]]
		var row := Cloth.row(14)
		row.add_child(Cloth.icon(job[0], 34 if Cloth.compact else 52))
		var words := Cloth.column(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_child(Cloth.label(job[1], &"label" if Cloth.compact else &"heading"))
		if not Cloth.compact:
			words.add_child(Cloth.words(job[3 if done else 2], &"small"))
		row.add_child(words)
		if done:
			row.add_child(Cloth.icon("done", 26 if Cloth.compact else 32))
		button.fill(row)
		button.pressed.connect(game.go.bind(job[0]))
		tray.add_child(button)


func main_button() -> Array:
	return ["The big day", "bigday", Party.ready_to_party()]


func main() -> void:
	game.go(&"bigday")


func hint() -> String:
	return "Start wherever you like. The room on the table changes as you make things."
