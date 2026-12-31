class_name Gown
extends Node
## Estela's quinceañera gown in the player's colors. Its pieces are cut by
## art/estela_dress.py, hang from her bones and flare when she spins.

const CLOTHS: Array[Color] = [Color("ee7f9f"), Color("f3b63f"), Color("58b3b0"), Color("9272bd"), Color("e2694f")]
const TRIMS: Array[Color] = [Color("fff3dc"), Color("f3b63f"), Color("b91d62"), Color("8fd0e6")]
const BOWS := 3
const CROWNS := 3

var _actor: Estela


## Dresses Estela. Call it again to change the look. `look` has: skirt "slim"
## or "bell", and cloth, trim, bow and crown as positions in the lists above.
func wear(estela: Estela, look: Dictionary) -> void:
	_actor = estela
	_actor.dress({
		"skirt": look.get("skirt", "slim"),
		"cloth": CLOTHS[look.get("cloth", 0)],
		"trim": TRIMS[look.get("trim", 0)],
		"bow": int(look.get("bow", 0)),
		"crown": int(look.get("crown", 0)),
	})


func _exit_tree() -> void:
	if is_instance_valid(_actor) and not _actor.is_queued_for_deletion():
		_actor.dress(null)
