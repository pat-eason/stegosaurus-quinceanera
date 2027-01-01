extends Activity
## The front of the box: Estela practicing in her room.

var _estela: Estela
var _sign: TextureRect
var _clock := 0.0


func _init() -> void:
	wide = true
	middle = Vector3(-0.1, 0.45, -0.75)
	reach = Vector2(6.4, 6.6)
	pitch = -34.0
	turned = -14.0


func _ready() -> void:
	add_child(PartyRoom.create(Party.made))
	_estela = dressed_estela()
	_estela.position = PlaySet.tile_center(RoomRules.TWIRL) + Vector3(0.3, 0, 0.4)
	_estela.rotation.y = PI * 0.85
	for spec: Array in [[&"cousins", Vector3(1.4, 0, 0.7)], [&"abuela", Vector3(1.4, 0, -0.9)], [&"tio", Vector3(-1.45, 0, 1.0)]]:
		var guest := Guest.create(spec[0])
		add_child(guest)
		guest.position = spec[1]
		guest.rotation.y = PI
		guest.dancing = Party.made.partied or spec[0] == &"cousins"
		guest.look_at_point(_estela.position + Vector3(0, 0.9, 0))
	_sign = Cloth.picture(preload("res://assets/brand/logo.png"), Vector2(1757, 677) * (0.187 if Cloth.compact else 0.296))
	_sign.size = _sign.custom_minimum_size
	stage().add_child(_sign)
	tree_exiting.connect(_sign.queue_free)


func _process(delta: float) -> void:
	_clock += delta
	_sign.position = Vector2((stage().size.x - _sign.size.x) / 2.0, stage().size.y * 0.03)
	if not Party.settings.calm:
		_sign.pivot_offset = _sign.size / 2.0
		_sign.rotation = sin(_clock * 1.4) * 0.012
		_estela.rotation.y = PI * 0.85 + sin(_clock * 0.9) * 0.5


func main_button() -> Array:
	return ["Keep planning" if not Run.made().is_empty() else "Estela’s party", "play", true]


func main() -> void:
	game.go(&"run")


## The two halves of the comparison, side by side behind one button.
func side_button() -> Array:
	return ["Quick games", "scrapbook", true]


func side() -> void:
	game.open_games()


func confirm() -> void:
	main()
