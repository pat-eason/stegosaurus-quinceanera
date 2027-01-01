extends Node
## Plays the small felt sounds and the waltz. The files are made by
## tools/make_sounds.py.

const QUIET := -20.0
const PARTY := -7.0

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _loaded := {}
var _music := AudioStreamPlayer.new()
var _fade: Tween
var _bend := 1.0
var _motor := AudioStreamPlayer.new()


func _ready() -> void:
	for i in 8:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	add_child(_music)
	var waltz: AudioStreamWAV = load("res://assets/sounds/waltz.wav")
	waltz.loop_mode = AudioStreamWAV.LOOP_FORWARD
	waltz.loop_end = int(waltz.get_length() * waltz.mix_rate)
	_music.stream = waltz
	_music.volume_db = QUIET
	add_child(_motor)
	var running: AudioStreamWAV = load("res://assets/sounds/motor.wav")
	running.loop_mode = AudioStreamWAV.LOOP_FORWARD
	running.loop_end = int(running.get_length() * running.mix_rate)
	_motor.stream = running
	_motor.volume_db = -17.0
	refresh()


func play(sound: StringName, pitch := 1.0, loud := -8.0) -> void:
	if not Party.settings.sound:
		return
	if not _loaded.has(sound):
		_loaded[sound] = load("res://assets/sounds/%s.wav" % sound)
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = _loaded[sound]
	voice.pitch_scale = pitch * _bend * randf_range(0.95, 1.05)
	voice.volume_db = loud
	voice.play()


## Turns the music up for the party, and back down for planning.
func party(on: bool) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", PARTY if on else QUIET, 0.8)


## The band stops dead, until the next call to party().
func hush() -> void:
	if _fade:
		_fade.kill()
	_music.volume_db = -60.0


## A vacuum cleaner, for as long as it runs. Harder work is a higher note.
func motor(on: bool, pitch := 1.0) -> void:
	on = on and Party.settings.sound
	if on:
		_motor.pitch_scale = pitch
	if on != _motor.playing:
		_motor.playing = on


## Slow motion drags the music down with it, like a finger on a record.
func bend(pitch: float) -> void:
	_bend = pitch
	_music.pitch_scale = pitch


func refresh() -> void:
	if Party.settings.sound and not _music.playing:
		_music.play()
	elif not Party.settings.sound:
		_music.stop()
		_motor.stop()
