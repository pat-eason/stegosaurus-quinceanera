class_name Scrapbook
extends RefCounted
## A photo of each disaster the first time it happens. Kept between parties.

const FOLDER := "user://scrapbook"
const WIDE := 560

static var _photos := {}
static var _read := false


static func photos() -> Dictionary:
	if not _read:
		_read = true
		if Party.keep:
			for disaster: StringName in BigDay.LINES.keys() + Placement.TOLD.keys().map(func(d: StringName) -> StringName: return StringName("placing_%s" % d)):
				var image := Image.new()
				var file := "%s/%s.jpg" % [FOLDER, disaster]
				if FileAccess.file_exists(file) and image.load(file) == OK:
					_photos[disaster] = ImageTexture.create_from_image(image)
	return _photos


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
