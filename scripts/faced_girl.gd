class_name FacedGirl
extends BirthdayGirl
## A birthday girl with the family's sculpted face, built by art/girls.py: lips, cheeks, brows
## and lids that FaceRig moves. Estela has her own.

var face := FaceRig.new()
## A feeling to show whatever her body is doing. Empty lets the body decide.
var feeling := &""
## How far her teeth come out from behind her lips.
var teeth_drop := 0.0


## Eyes where art/<who>.py put them, and a FaceRig to work everything around them.
func add_face(who: String, pupil: float, own: Dictionary) -> void:
	var notes := Character.read(who)
	var at := Character.place(notes.eyes)
	var eye: float = notes.eye
	looped = true
	var head := holder_at_origin("head")
	for side: int in [-1, 1]:
		add_eye(head, at * Vector3(side, 1, 1), eye, Vector3(0, -0.10 * side, 0), 1.0, pupil)
	face.moods.merge(Kin.MOODS, true)
	face.moods.merge(own, true)
	face.gathers = true
	face.pout = 0.0
	face.domed = true
	add_child(face)
	face.setup(self, [Vector3(-0.10, 0, -0.995), Vector3(0.10, 0, -0.995)])


func say(line: String, seconds := 0.0) -> float:
	return face.say(line, seconds)


## Says a line aloud, with a face to match. Empty keeps the one that is on.
func speak(line: String, with := &"") -> void:
	if with != &"":
		feeling = with
	face.say(line)


func pose(delta: float) -> void:
	super(delta)
	if feeling != &"" and not posing:
		face.mood = feeling
	face.act(delta)
	react(delta)


## Belongings that join in with her face: feathers, ribbons. Teeth are always there, tucked
## behind her lips, and slide out only for an open smile.
func react(_delta: float) -> void:
	Character.show_teeth(self, shows, teeth_drop)


## How strongly the face shows something right now: both sides, averaged.
func shows(key: String) -> float:
	if key in face._now:
		return face._now[key] + float(face.hold.get(key, 0.0))
	return 0.5 * (shows(key + "_l") + shows(key + "_r")) if key + "_l" in face._now else 0.0
