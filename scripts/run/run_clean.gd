class_name RunClean
extends FixUp
## The first real job: five kinds of mess, and then the family can come in.


func _slot() -> Dictionary:
	return Run.made().get("hall", {})


func _store(state: Dictionary) -> void:
	Run.made()["hall"] = state


func _open() -> void:
	await wait(0.9)
	Run.keep("hall_dirty", stage().photo())
	super()


func main_button() -> Array:
	return ["Meet the family", "guests", _jobs > 0 and cleaned() == _jobs]


func main() -> void:
	if cleaned() < _jobs:
		return
	Run.next(game)


## Nobody has to finish. Abuela will remember, but nobody has to.
func side_button() -> Array:
	return ["Good enough", "done", true] if cleaned() * 2 >= _jobs and cleaned() < _jobs else ["", "", false]


func side() -> void:
	for one in chores:
		if not one.done():
			one.complete()
	_save()
	Run.next(game)


func progress() -> String:
	return "%d of %d cleaned" % [cleaned(), _jobs]
