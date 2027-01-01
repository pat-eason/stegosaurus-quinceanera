class_name Scrapbook
extends RefCounted
## A photo of each disaster the first time it happens. Kept between parties.

const FOLDER := "user://scrapbook"
const WIDE := 560
## One page for everything that can go wrong at Estela's party.
const PAGES := {
	&"punch_primo": "Primo in the punch", &"punch_abuela": "Abuela in the punch", &"punch_papa": "Papá in the punch", &"punch_tia": "Tía in the punch",
	&"punch_madrina": "Madrina in the punch", &"punch_cousins": "Three in the punch", &"primo_sneeze": "Achú", &"papa_trips": "Four heels, four heads",
	&"abuela_blocked": "The back of a head", &"abuela_standing": "Nowhere to sit", &"papa_hungry": "Papá, unfed", &"tia_floats": "Tía beside nothing",
	&"tio_nap": "Asleep on somebody", &"cake_eaten": "What cake?", &"madrina_photobomb": "Madrina, no cake", &"madrina_shouting": "Louder than a toast",
}
## What only the quick game can show.
const EXTRAS := {
	&"placing_petals": "The bald bouquet", &"placing_pop": "Very nice balloons", &"placing_clash": "Dots on dots", &"placing_missing_stripes": "Gone with the balloons",
}
## The same disasters, caught in the quick game.
const SAME := {
	&"punch_primo": &"placing_bonk", &"punch_abuela": &"placing_bonk_abuela", &"punch_papa": &"placing_bonk_papa", &"punch_tia": &"placing_bonk_tia",
	&"primo_sneeze": &"placing_sneeze", &"papa_trips": &"placing_tripped", &"abuela_blocked": &"placing_cannot_see",
}

static var _photos := {}
static var _read := false


static func photos() -> Dictionary:
	if not _read:
		_read = true
		if Party.keep:
			for disaster: StringName in BigDay.LINES.keys() + PartyShow.photo_names() + PAGES.keys():
				var image := Image.new()
				var file := "%s/%s.jpg" % [FOLDER, disaster]
				if FileAccess.file_exists(file) and image.load(file) == OK:
					_photos[disaster] = ImageTexture.create_from_image(image)
	return _photos


static func page(named: StringName) -> Texture2D:
	return photos().get(named, photos().get(SAME.get(named, &"")))


static func count() -> int:
	return PAGES.keys().filter(func(named: StringName) -> bool: return page(named) != null).size()


## Adds a photo unless this disaster already has one. True if it was new.
static func paste(disaster: StringName, photo: Image) -> bool:
	if photos().has(disaster) or not photo or photo.is_empty():
		return false
	photo.resize(WIDE, roundi(float(WIDE) * photo.get_height() / photo.get_width()), Image.INTERPOLATE_LANCZOS)
	_photos[disaster] = ImageTexture.create_from_image(photo)
	if Party.keep:
		DirAccess.make_dir_recursive_absolute(FOLDER)
		photo.save_jpg("%s/%s.jpg" % [FOLDER, disaster], 0.85)
	return true
