class_name Apps
extends RefCounted
## How the three made-up apps look. Their names and words are in
## data/estela_feed.json, so a name can change there alone. A logo is used as
## soon as assets/apps/<id>.png exists, and its lettering as <id>-name.png.

const LOOKS := {
	"extinctagram": {"ground": Color("5b3788"), "color": Color("b91d62"), "pale": Color("fde3ec")},
	"facebones": {"ground": Color("2b4d6b"), "color": Color("3f6f95"), "pale": Color("e3edf5")},
	"triceratok": {"ground": Color("3a1733"), "color": Color("14625a"), "pale": Color("dff0ea")},
}


static func facts(app: String) -> Dictionary:
	return Run.text("estela_feed").apps[app]


static func named(app: String) -> String:
	return facts(app).name


static func word(app: String, which: String) -> String:
	return facts(app).words.get(which, which)


static func color(app: String) -> Color:
	return LOOKS[app].color


## A picture from assets/apps, or null while it isn't painted yet.
static func picture(called: String) -> Texture2D:
	var file := "res://assets/apps/%s.png" % called
	return load(file) if ResourceLoader.exists(file) else null


## Somebody's account: at, name, app.
static func account(who: String) -> Dictionary:
	var all: Dictionary = Run.text("estela_feed").accounts
	return all.get(who, {"at": who, "name": who.capitalize(), "app": "extinctagram"})
