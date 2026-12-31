class_name TacoGuest
extends Guest
## The taco table, which moves around the room like any other guest.


func _init() -> void:
	kind = &"tacos"
	name = "Tacos"


func _ready() -> void:
	super()
	var table := TacoTable.new()
	_body.add_child(table)
	_parts.assign(table.plates)
	Felt.contact_shadow(self, 0.5)


func boing(amount := -3.0) -> void:
	super(amount)
	(_body.get_child(0) as TacoTable).wobble(amount)
