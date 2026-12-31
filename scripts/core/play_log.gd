class_name PlayLog
extends RefCounted
## Notes how long each version was played and how it ended, so the puzzles and
## the hall can be compared. The file never leaves this computer:
## user://play_log.txt, one line for each sitting.

const FILE := "user://play_log.txt"

static var _version := ""
static var _started := ""
static var _seconds := {}


static func open(version: String) -> void:
	_version = version
	_started = Time.get_datetime_string_from_system(false, true)
	_seconds = {}


## Counts time spent on one job, such as cleaning.
static func spend(on: String, seconds: float) -> void:
	_seconds[on] = _seconds.get(on, 0.0) + seconds


static func close(reached: String, ended: String) -> void:
	if _version == "":
		return
	var total := 0.0
	var parts := {}
	for job: String in _seconds:
		total += _seconds[job]
		parts[job] = roundi(_seconds[job])
	var line := {"started": _started, "version": _version, "seconds": roundi(total), "spent": parts, "reached": reached, "ended": ended}
	_version = ""
	if not Party.keep or total < 3.0:
		return
	var file := FileAccess.open(FILE, FileAccess.READ_WRITE if FileAccess.file_exists(FILE) else FileAccess.WRITE)
	if file:
		file.seek_end()
		file.store_line(JSON.stringify(line))
