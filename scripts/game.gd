class_name Game
extends Control
## What lies over every activity, and moving a highlight between it all with
## keys or a pad. While nothing needs saying or choosing, that is one small menu
## button. The older parts at the planning table still have a quilt around the
## stage, a tray of choices beside it and a row of round buttons.

const ACTIVITIES := {
	&"title": preload("res://scripts/activities/title.gd"),
	&"puzzle": preload("res://scripts/activities/party_show.gd"),
	&"hall": preload("res://scripts/activities/hall_party.gd"),
	&"table": preload("res://scripts/activities/planning_table.gd"),
	&"location": preload("res://scripts/activities/pop_up_set.gd"),
	&"dress": preload("res://scripts/activities/dressmaking.gd"),
	&"food": preload("res://scripts/activities/lost_recipe.gd"),
	&"decorations": preload("res://scripts/activities/paper_cutting.gd"),
	&"bigday": preload("res://scripts/activities/big_day.gd"),
	&"run_profile": preload("res://scripts/run/run_profile.gd"),
	&"run_clean": preload("res://scripts/run/run_clean.gd"),
	&"run_interview": preload("res://scripts/run/run_interview.gd"),
	&"run_decorate": preload("res://scripts/run/run_decorate.gd"),
	&"run_plan": preload("res://scripts/run/run_plan.gd"),
	&"run_feed": preload("res://scripts/run/run_feed.gd"),
}
const WISHES := [
	[&"twirl", "A twirl to remember", "The twirl"], [&"recipe", "Abuela's real recipe", "The recipe"],
	[&"pattern", "Mamá's banner", "The banner"],
]

var stage := StageView.new()
var part: StringName
## While a film plays, only the button to skip it stays on screen.
var watching := false:
	set(value):
		if watching != value:
			watching = value
			_refresh()

var _quilt := Quilt.new()
var _heading := FeltPatch.new(&"rosa")
var _back := FeltButton.small("back", "Back", &"back")
var _undo := FeltButton.small("undo", "Undo", &"undo")
var _hint := FeltButton.small("hint", "Ask Abuela", &"hint")
var _settings := FeltButton.small("settings", "Settings", &"menu")
var _tray := FeltPatch.new(&"milk")
var _choices: VBoxContainer
var _wishes := Cloth.row(12)
var _side := FeltButton.make("", &"sky", "", &"side")
var _main := FeltButton.make("", &"marigold", "", &"main", &"big").set_lift(9.0)
var _menu := FeltButton.disc(Bars.new(), "Menu", 44.0)
var _first := FeltPatch.soft(&"milk", &"blob") # Under the two choices on the title.
var _pills := Cloth.row(8)
var _talk := Talk.new()
var _talk_left := 0.0
var _talk_age := 0.0
var _speed: Label
var _modal: Control
var _focus_before: Control
var _main_words: Array = []
var _whole := FeltButton.disc(Corners.new(), "See the whole room", 44.0)
var _closer := HBoxContainer.new() # What the camera does, for pads and keys.
var _camera_says := ""
var _side_words: Array = []
var _changing := false
var _tray_room := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	theme = Theme.new()
	_size_for_device()
	stage.world.add_child(CraftTable.new())
	for child: Control in [_quilt, stage, _tray, _wishes, _first, _side, _main, _back, _heading, _undo, _hint, _settings, _menu, _whole, _closer, _pills, _talk]:
		add_child(child)
	for button: FeltButton in [_back, _undo, _hint, _settings, _main, _side]:
		button.z_index = 2 # Above the stage's felt frame.
	_tray.stitch = &"none"
	_talk.visible = false
	_talk.pressed.connect(quiet)
	_menu.custom_minimum_size = Vector2.ONE * (48.0 if Cloth.compact else 44.0)
	_menu.pressed.connect(open_menu)
	_whole.custom_minimum_size = _menu.custom_minimum_size
	_whole.focus_mode = FOCUS_NONE # Pads and keys have a button for it.
	_whole.visible = false
	_whole.pressed.connect(stage.explore.home)
	_wishes.alignment = BoxContainer.ALIGNMENT_BEGIN
	_back.pressed.connect(go_back)
	_undo.pressed.connect(func() -> void: stage.activity.undo())
	_hint.pressed.connect(ask_abuela)
	_settings.pressed.connect(open_settings)
	_main.pressed.connect(func() -> void: stage.activity.main())
	_side.pressed.connect(func() -> void: stage.activity.side())
	_speed = Cloth.label("", &"small")
	add_child(_speed)
	Controls.acted.connect(_acted)
	Controls.device_changed.connect(_device_changed)
	Controls.pad_lost.connect(_pad_lost)
	Party.changed.connect(_show_wishes)
	resized.connect(_layout)
	get_viewport().gui_focus_changed.connect(_focus_moved)
	apply_settings()
	var first := &"title"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--open="):
			first = StringName(argument.trim_prefix("--open="))
	go(first)


## Phones get a tighter layout, so felt buttons stay finger sized.
func _size_for_device() -> void:
	var glass := DisplayServer.screen_get_size()
	var inches := minf(glass.x, glass.y) / maxf(DisplayServer.screen_get_dpi(), 1.0)
	Cloth.compact = "--phone" in OS.get_cmdline_user_args() or (OS.has_feature("mobile") and inches < 4.2)
	if Cloth.compact:
		get_window().content_scale_size = Vector2i(780, 430)


func _process(delta: float) -> void:
	# Wrapped text only knows its height a moment after its width is set.
	if _tray.size != _tray_room:
		_tray.size = _tray_room
	if _talk.visible:
		_talk_age += delta
		_place_floating()
		if _talk_left > 0.0:
			_talk_left -= delta
			if _talk_left <= 0.0:
				quiet()
	_show_camera()
	if stage.activity and get_window().has_focus():
		PlayLog.spend(stage.activity.job(), delta)
	if _speed.visible:
		_speed.text = "%d fps" % Engine.get_frames_per_second()


# --- Moving between activities ----------------------------------------------

## Parts that go back to the title, not to the old planning table.
static func _alone(what: StringName) -> bool:
	return what in [&"puzzle", &"hall"] or String(what).begins_with("run_")


func go(to: StringName) -> void:
	if _changing:
		return
	if to == &"run": # Wherever Estela's party was left.
		to = Run.part()
	_changing = true
	part = to
	var old := stage.activity
	if old:
		if old.get_script() != ACTIVITIES[to]: # The next puzzle is the same sitting.
			PlayLog.close(old.progress(), "went back to the title")
		stage.activity = null
		old.queue_free()
	stage.film.finish()
	watching = false
	stage.clear_tags()
	quiet()
	Sounds.party(false)
	var next: Activity = ACTIVITIES[to].new()
	next.game = self
	stage.world.add_child(next)
	stage.activity = next
	if _alone(to) and (not old or old.get_script() != ACTIVITIES[to]):
		PlayLog.open(String(to))
	next.changed.connect(_refresh)
	next.rebuild.connect(_fill_tray)
	next.left.connect(go.bind(&"title" if _alone(to) else &"table"))
	_heading.fill(Cloth.label(next.heading(), &"title", Cloth.on(&"rosa")))
	_fill_tray()
	_show_wishes()
	_layout()
	stage.frame(0.0)
	if not Party.settings.calm: # The set pops up onto the table.
		next.position.y = -0.5
		next.scale = Vector3(1, 0.4, 1)
		var tween := next.create_tween().set_parallel()
		tween.tween_property(next, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(next, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sounds.play(&"fold")
	_changing = false
	_find_focus()
	_focus_moved(null) # The highlight may already have been there.


## Closing the window ends the sitting too.
func _exit_tree() -> void:
	if stage.activity:
		PlayLog.close(stage.activity.progress(), "quit")
	Things.clear()


func retitle(words: String) -> void:
	_heading.fill(Cloth.label(words, &"title", Cloth.on(&"rosa")))
	_layout_buttons.call_deferred()


func go_back() -> void:
	if stage.activity.back():
		return
	if part == &"table" or _alone(part):
		go(&"title")
	elif part != &"title":
		go(&"table")


func ask_abuela() -> void:
	var words := stage.activity.hint()
	if words != "":
		say("Abuela", words)


# --- What is on screen ------------------------------------------------------

func say(who: String, words: String, _mood := &"plain", seconds := 6.0) -> void:
	_talk.tell(who, words, who == "Estela")
	_talk.visible = true
	_talk_left = seconds
	_talk_age = 0.0
	_place_floating()
	_show_prompts()
	if not Party.settings.calm:
		_talk.pivot_offset = Vector2(_talk.size.x / 2.0, _talk.size.y)
		_talk.scale = Vector2(0.97, 0.9)
		_talk.create_tween().tween_property(_talk, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Somebody is talking, so whatever else lies along the bottom steps aside.
func talking() -> bool:
	return _talk.visible


## A hand went to work, so whoever was talking lets them. Not before there was
## time to notice that somebody said something.
func carry_on() -> void:
	if _talk.visible and _talk_age > 1.2:
		quiet()


func talking() -> bool:
	return _talk.visible


func quiet() -> void:
	if _talk.visible:
		_talk.visible = false
		_show_prompts()


## A camera flash over everything.
func flash() -> void:
	if Party.settings.calm:
		return
	var light := ColorRect.new()
	light.color = Color("fff8e6")
	light.mouse_filter = MOUSE_FILTER_IGNORE
	light.set_anchors_preset(PRESET_FULL_RECT)
	add_child(light)
	var fade := light.create_tween()
	fade.tween_property(light, "color:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	fade.tween_callback(light.queue_free)


func apply_settings() -> void:
	Felt.set_fuzz(Felt.FUZZ_LEVELS[Party.settings.fuzz])
	Pace.poses_per_second = int(Party.settings.poses)
	Controls.forced = Party.settings.prompts
	_speed.visible = Party.settings.fps
	Sounds.refresh()
	stage.refresh()
	_quilt.queue_redraw()
	for patch: FeltPatch in find_children("*", "FeltPatch", true, false):
		patch.refresh()


func _fill_tray() -> void:
	var spot := -1
	var focus := get_viewport().gui_get_focus_owner()
	if focus and _choices and _choices.is_ancestor_of(focus):
		spot = _reachable(_choices).find(focus)
	_choices = Cloth.column(10 if Cloth.compact else 15)
	_tray.padding = Vector4(18, 14, 18, 16) if Cloth.compact else Vector4(26, 22, 26, 26)
	_tray.fill(_choices)
	_tray.refresh()
	stage.activity.fill_tray(_choices)
	_refresh()
	if spot >= 0:
		var now := _reachable(_choices)
		if not now.is_empty():
			now[mini(spot, now.size() - 1)].grab_focus()
		else:
			_find_focus()


func _refresh() -> void:
	var now := stage.activity
	var old := not now.wide # The planning table and its games.
	var words := now.main_button()
	var role := &"old" if old else &"line" if part == &"title" else &"cream" if watching else &"gold"
	if words.slice(0, 2) + [role] != _main_words:
		_main_words = words.slice(0, 2) + [role]
		_wear(_main, role, words)
	_main.disabled = not words[2]
	_main.visible = words[0] != "" and (words[2] or old) # Only once the step can be finished.
	var quieter := now.side_button()
	role = &"old" if old else &"line" if part == &"title" else &"cream"
	if quieter.slice(0, 2) + [role] != _side_words:
		_side_words = quieter.slice(0, 2) + [role]
		_wear(_side, role, quieter)
	_side.disabled = not quieter[2]
	_side.visible = quieter[0] != ""
	if part == &"title" and _main.group.is_empty():
		FeltButton.gather([_main, _side])
	_undo.visible = old and part != &"table"
	_back.visible = old
	_hint.visible = old
	_settings.visible = old
	_menu.visible = not old and not watching and not Controls.uses_pad()
	_first.visible = part == &"title"
	_undo.disabled = not now.can_undo()
	_show_prompts()
	_layout_buttons.call_deferred()


## The same two buttons are words on the title, marigold or cream felt on the
## stage, and thick stitched felt beside the old tray.
func _wear(button: FeltButton, role: StringName, words: Array) -> void:
	var main := button == _main
	button.bare = role == &"line"
	button.manner = &"line" if button.bare else &""
	button.group = []
	button.marked = false
	button.custom_minimum_size = Vector2(52, 52)
	button.size = Vector2.ZERO
	if role == &"old":
		button.quiet = false
		button.edge = &"cut"
		button.corner = 22.0
		button.padding = Vector4(18, 8, 18, 10) if Cloth.compact else Vector4(22, 12, 22, 14)
		button.wear(&"marigold" if main else &"sky", 9.0 if main else 5.0)
		button.write(words[0], words[1], &"big" if main else &"label")
		return
	if role == &"line":
		button.padding = Vector4(34, 6, 14, 9) if Cloth.compact else Vector4(36, 8, 16, 11)
		button.say_line(words[0], &"label" if Cloth.compact else &"longer")
	else:
		button.soften()
		button.cloth = &"marigold" if role == &"gold" else &"milk"
		button.padding = Vector4(20, 7, 20, 9) if Cloth.compact else Vector4(26, 9, 26, 11)
		button.custom_minimum_size = Vector2(96, 48)
		button.write(words[0], "", &"big")
	button._dress()


func _show_prompts() -> void:
	for old in _pills.get_children():
		_pills.remove_child(old)
		old.queue_free()
	var list := stage.activity.prompts() if stage.activity else []
	if _talk.visible and stage.activity and not stage.activity.hands_full():
		list = [[&"confirm", "Go on"]]
	_pills.visible = Controls.steers() and not list.is_empty() and not watching and not _modal
	if _pills.visible:
		for prompt: Array in list:
			_pills.add_child(Pill.new(prompt[0] if prompt[0] is Array else [prompt[0]], prompt[1]))
	_layout_buttons.call_deferred()


## A way back to the whole room, only when there's somewhere to come back from.
func _show_camera() -> void:
	var can := stage.explore.allowed() and not _modal and not watching
	var away := can and stage.explore.away()
	_whole.visible = away and not Controls.steers()
	_closer.visible = can and Controls.steers()
	var says := "%s %d %s" % [away, Controls.family, Controls.classic]
	if says != _camera_says:
		_camera_says = says
		for old in _closer.get_children():
			_closer.remove_child(old)
			old.queue_free()
		_closer.add_child(Pill.new([&"center"], "Whole room") if away else Pill.new([&"camera"], "Look closer"))
	var edge := _margins()
	var top := _menu.position.y + _menu.size.y + 12.0 if _menu.visible else edge.y
	_whole.size = _whole.custom_minimum_size
	_whole.position = Vector2(_menu.position.x, top)
	_closer.size = _closer.get_combined_minimum_size()
	_closer.position = Vector2(size.x - edge.z - _closer.size.x, top)


func _show_wishes() -> void:
	for old in _wishes.get_children():
		_wishes.remove_child(old)
		old.queue_free()
	if not stage.activity: # Between two of them.
		return
	_wishes.visible = not stage.activity.wide and not _talk.visible
	for wish: Array in WISHES:
		_wishes.add_child(Kit.wish(wish[2 if Cloth.compact else 1], Party.wished(wish[0])))


# --- Layout -----------------------------------------------------------------

## Space to leave for notches and home bars on phones, and for TV edges.
func _margins() -> Vector4:
	var edge := Vector4(26, 18, 26, 22)
	if Cloth.compact:
		edge = Vector4(52, 18, 52, 24)
	return _clear_of_notches(edge)


## How much of that the scene itself keeps clear of.
func _scene_margins() -> Vector4:
	return _clear_of_notches(Vector4(26, 24, 26, 18) if Cloth.compact else Vector4(24, 18, 24, 20))


func _clear_of_notches(edge: Vector4) -> Vector4:
	var window := Vector2(get_window().size)
	if OS.has_feature("mobile") and window.x > 0.0:
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var ratio := size / window
		edge.x = maxf(edge.x, safe.position.x * ratio.x)
		edge.y = maxf(edge.y, safe.position.y * ratio.y)
		edge.z = maxf(edge.z, (window.x - safe.end.x) * ratio.x)
		edge.w = maxf(edge.w, (window.y - safe.end.y) * ratio.y)
	return edge


func _layout() -> void:
	if not stage.activity or size.x < 100.0:
		return
	var edge := _margins()
	var inner := Rect2(edge.x, edge.y, size.x - edge.x - edge.z, size.y - edge.y - edge.w)
	var alone := stage.activity.wide
	var top := 0.0 if Cloth.compact or part == &"title" else 78.0
	var foot := 66.0 if Cloth.compact else 82.0
	var wide := clampf(inner.size.x * 0.33, 300.0, 460.0)
	var gap := 22.0 if not Cloth.compact else 18.0
	stage.framed = not alone
	_quilt.visible = not alone
	if alone: # The play set is the whole screen, and the buttons float over it.
		stage.inset = _scene_margins() + Vector4(0, 0.0 if part == &"title" else 6.0 if Cloth.compact else 56.0, 0, stage.activity.shelf)
		stage.position = Vector2.ZERO
		stage.size = size
	else:
		stage.inset = Vector4.ZERO
		stage.position = inner.position + Vector2(FRAME_ROOM, top + FRAME_ROOM)
		stage.size = Vector2(inner.size.x - wide - gap, inner.size.y - top - foot) - Vector2.ONE * FRAME_ROOM * 2.0
	stage.refresh()
	_tray.visible = not alone
	_tray.position = Vector2(inner.end.x - wide, inner.position.y + (62.0 if Cloth.compact else top))
	_tray_room = Vector2(wide, inner.size.y - foot - (62.0 if Cloth.compact else top) - 6.0)
	_tray.size = _tray_room
	_layout_buttons()
	_place_floating()


## The activity put something along the bottom, or took it away.
func make_room() -> void:
	stage.inset.w = _scene_margins().w + stage.activity.shelf
	stage.frame(0.5)
	_place_floating()


## The bottom of the screen that a strip or a speech can use. What's right of
## it is kept for the one marigold button.
func floor_area() -> Rect2:
	var edge := _margins()
	var kept := maxf(186.0 if Cloth.compact else 238.0, _main.get_combined_minimum_size().x + (48.0 if Cloth.compact else 18.0))
	if Controls.steers() and stage.activity is FixUp: # As much as its longest row of prompts, so nothing jumps.
		kept = maxf(kept, _pills.get_combined_minimum_size().x + 14.0)
		kept = maxf(kept, 384.0)
	return Rect2(edge.x, 0, size.x - edge.x - edge.z - kept, size.y - edge.w)


## Where the marigold button goes, for whatever lies there until it's ready.
func corner_for(button: Control) -> Vector2:
	var edge := _margins()
	var low := size.y - edge.w - (3.0 if Cloth.compact else 14.0)
	if _pills.visible:
		low = _pills.position.y - 12.0
	return Vector2(size.x - edge.z - button.size.x, low - button.size.y)


const FRAME_ROOM := 12.0


func _layout_buttons() -> void:
	if not stage.activity:
		return
	var edge := _margins()
	var bottom := size.y - edge.w
	_speed.position = Vector2(size.x / 2.0, 2)
	_main.size = _main.get_combined_minimum_size()
	_side.size = _side.get_combined_minimum_size()
	_pills.size = _pills.get_combined_minimum_size()
	_pills.position = Vector2(size.x - edge.z, bottom) - _pills.size
	_menu.size = _menu.custom_minimum_size
	_menu.position = Vector2(size.x - edge.z - _menu.size.x + (0.0 if Cloth.compact else 6.0), edge.y)
	_heading.visible = not stage.activity.wide and not Cloth.compact
	_wishes.visible = not stage.activity.wide and not _talk.visible
	if not stage.activity.wide:
		_layout_old_buttons(edge, bottom)
	elif part == &"title": # Two choices of one size, so neither looks like the right one.
		var wide := maxf(_main.size.x, _side.size.x)
		_main.size.x = wide
		_side.size.x = wide
		var high := _main.size.y + _side.size.y
		_first.size = Vector2(wide + (60.0 if Cloth.compact else 72.0), high + (20.0 if Cloth.compact else 28.0))
		_first.position = Vector2((size.x - _first.size.x) / 2.0, bottom - 6.0 - _first.size.y).round()
		_main.position = _first.position + (_first.size - Vector2(wide, high)) / 2.0
		_side.position = _main.position + Vector2(0, _main.size.y)
	else:
		_main.position = corner_for(_main)
		if watching: # Down in the black bar, off the picture.
			_main.position.y = size.y - _main.size.y - 7.0
		_side.position = corner_for(_side)
		if watching: # Beside the other one, off the picture too.
			_side.position = Vector2(_main.position.x - _side.size.x - 12.0, _main.position.y)
		elif _main.visible:
			_side.position.y = _main.position.y - _side.size.y - 12.0
	_place_floating()


## The row along the top and the two buttons under the tray.
func _layout_old_buttons(edge: Vector4, bottom: float) -> void:
	var right := size.x - edge.z
	for button: FeltButton in [_settings, _hint, _undo]:
		button.size = button.get_combined_minimum_size()
		if button.visible:
			right -= button.size.x
			button.position = Vector2(right, edge.y)
			right -= 14.0
	_back.size = _back.get_combined_minimum_size()
	_back.position = Vector2(edge.x, edge.y) + (Vector2(26, 24) if Cloth.compact else Vector2.ZERO)
	_heading.padding = Vector4(26, 11, 26, 14)
	_heading.size = _heading.get_combined_minimum_size()
	_heading.position = _back.position + Vector2(_back.size.x + 16.0, 3.0)
	var tray_wide := _tray.size.x
	if _side.visible:
		_side.size.x = maxf(_side.size.x, 90.0)
		_main.size.x = maxf(_main.size.x, tray_wide - _side.size.x - 16.0)
	else:
		_main.size.x = maxf(_main.size.x, tray_wide)
	_main.position = Vector2(size.x - edge.z - _main.size.x, bottom - _main.size.y - 8.0)
	_side.position = Vector2(_main.position.x - _side.size.x - 16.0, _main.position.y + (_main.size.y - _side.size.y) / 2.0)
	_wishes.size = _wishes.get_combined_minimum_size()
	_wishes.position = Vector2(edge.x + 4.0, bottom - _wishes.size.y - 12.0)
	_pills.position = Vector2(stage.position.x + 24.0, stage.position.y + stage.size.y - 18.0 - _pills.size.y)


func _place_floating() -> void:
	if not stage.activity or not _talk.visible:
		return
	if stage.activity.wide:
		seat(_talk, stage.activity.room_to_talk())
	else:
		_talk.fit(Rect2(stage.position.x, 0, stage.size.x, size.y - _margins().w))


## Puts a speech low in the middle, clear of any button that is already there.
func seat(talk: Talk, within := Rect2()) -> void:
	var edge := _margins()
	var area := within if within.has_area() else Rect2(edge.x, 0, size.x - edge.x - edge.z, size.y - edge.w - (26.0 if watching else 0.0))
	talk.fit(area)
	var limit := area.end.x
	for other: Control in [_main, _pills]:
		if other.visible and other.position.y + other.size.y > talk.position.y and not watching:
			limit = minf(limit, other.position.x - 14.0)
	if talk.position.x + talk.size.x > limit:
		talk.position.x = maxf(limit - talk.size.x, area.position.x)
	if talk.position.x + talk.size.x > limit:
		talk.fit(Rect2(area.position.x, 0, limit - area.position.x, area.end.y))


# --- Keys and pads ----------------------------------------------------------

func _acted(action: StringName) -> void:
	if not stage.activity:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if Controls.DIRECTIONS.has(action):
		var way: Vector2i = Controls.DIRECTIONS[action]
		if not focus:
			_find_focus()
		elif focus == stage and stage.activity.move(way):
			_show_prompts()
		else:
			var next := _beside(focus, way)
			if next:
				next.grab_focus()
				Sounds.play(&"move")
		return
	if action == &"confirm" and _talk.visible and not _modal and not (focus == stage and stage.activity.hands_full()):
		if _talk_age > 0.3:
			quiet()
		return
	if not _modal:
		carry_on()
	if action == &"confirm":
		if focus == stage:
			stage.activity.confirm()
			_show_prompts()
		elif focus is FeltButton:
			focus.press()
		else:
			_find_focus()
		return
	if _modal:
		if action in [&"back", &"menu"]:
			close_modal()
		return
	match action:
		&"back":
			if not stage.activity.wide:
				go_back()
			elif not stage.activity.back() and not watching:
				open_menu()
		&"undo":
			if stage.activity.can_undo() and not watching:
				stage.activity.undo()
		&"hint":
			if part != &"title" and not watching:
				ask_abuela()
		&"main":
			if _main.visible:
				_main.press()
			elif stage.activity.main_button()[2]:
				stage.activity.main()
		&"look":
			if not watching:
				stage.activity.look()
		&"menu":
			if not watching:
				open_menu()
		&"tool":
			if not stage.activity.tool() and part != &"title" and not watching:
				ask_abuela()
		&"center": stage.explore.home()
		&"prev": stage.activity.turn(-1)
		&"next": stage.activity.turn(1)
		&"side":
			if _side.visible:
				_side.press()


## Everything the highlight can land on inside a part of the screen.
func _reachable(under: Node) -> Array[Control]:
	var found: Array[Control] = []
	for child in under.get_children(true):
		if child is Control and child.is_visible_in_tree():
			if child.focus_mode == FOCUS_ALL:
				found.append(child)
		if child is CanvasItem:
			found.append_array(_reachable(child))
	return found


## The closest control in a direction, or null.
func _beside(from: Control, way: Vector2i) -> Control:
	var asked := stage.activity.next_to(from, way) if not _modal else null
	if asked:
		return asked
	if from == stage and way.x > 0: # Into the tray, not onto whatever is widest.
		var tray := _reachable(_choices)
		if not tray.is_empty():
			return tray[0]
	if stage.activity.wide and not _modal and from == stage:
		return _main if _main.visible else _side if _side.visible else null
	var here := from.get_global_rect()
	var best: Control
	var least := INF
	for other in _reachable(_modal if _modal else self):
		if other == from:
			continue
		var there := other.get_global_rect()
		var ahead := 0.0
		var aside := 0.0
		if way.x != 0:
			ahead = (there.position.x - here.end.x) if way.x > 0 else (here.position.x - there.end.x)
			aside = maxf(maxf(there.position.y - here.end.y, here.position.y - there.end.y), 0.0)
		else:
			ahead = (there.position.y - here.end.y) if way.y > 0 else (here.position.y - there.end.y)
			aside = maxf(maxf(there.position.x - here.end.x, here.position.x - there.end.x), 0.0)
		if ahead < -14.0:
			continue
		var drift := absf((there.get_center() - here.get_center()).dot(Vector2(way).orthogonal()))
		var cost := maxf(ahead, 0.0) + (aside * 4.0 + 300.0 if aside > 0.0 else 0.0) + drift * 0.12
		if cost < least:
			least = cost
			best = other
	return stage if not best and stage.activity.wide and not _modal else best


func _find_focus() -> void:
	if not Controls.steers():
		return
	if _modal:
		var inside := _reachable(_modal)
		if not inside.is_empty():
			inside[0].grab_focus()
	elif part == &"title":
		_main.grab_focus()
	elif part == &"table":
		var tray := _reachable(_choices)
		(tray[0] if not tray.is_empty() else _main).grab_focus()
	else:
		stage.grab_focus()


func _focus_moved(to: Control) -> void:
	if _modal and to and not _modal.is_ancestor_of(to): # Nothing behind it gets to steal the highlight.
		_find_focus.call_deferred()
		return
	if stage.activity:
		stage.activity.watch(stage.has_focus() and Controls.steers())
		_show_prompts()


func _device_changed() -> void:
	if Controls.steers():
		if not get_viewport().gui_get_focus_owner():
			_find_focus()
	else:
		get_viewport().gui_release_focus()
	_focus_moved(null)
	if stage.activity:
		_refresh()


func _pad_lost() -> void:
	open_modal("Where did the controller go?", func(list: VBoxContainer) -> void:
		list.add_child(Cloth.words("Reconnect it, or carry on with something else. The party waits for you.", &"body"))
		var button := FeltButton.make("Carry on", &"marigold")
		button.pressed.connect(close_modal)
		list.add_child(button))


# --- Panels over everything -------------------------------------------------

func open_modal(title: String, fill: Callable) -> void:
	if _modal:
		close_modal()
	_focus_before = get_viewport().gui_get_focus_owner()
	_modal = Control.new()
	_modal.set_anchors_preset(PRESET_FULL_RECT)
	_modal.z_index = 5
	add_child(_modal)
	var shade := ColorRect.new()
	shade.color = Color(Cloth.color(&"ink"), 0.45)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	_modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	_modal.add_child(center)
	var panel := FeltPatch.new(&"milk")
	panel.padding = Vector4(30, 18, 30, 24) if Cloth.compact else Vector4(40, 28, 40, 36)
	panel.custom_minimum_size.x = 560
	var list := Cloth.column(8 if Cloth.compact else 14)
	list.add_child(Cloth.label(title, &"speech", Cloth.color(&"rosa")))
	fill.call(list)
	panel.fill(list)
	center.add_child(panel)
	_show_prompts()
	_find_focus()


func close_modal() -> void:
	if not _modal:
		return
	remove_child(_modal)
	_modal.queue_free()
	_modal = null
	_show_prompts()
	if Controls.steers():
		if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
			_focus_before.grab_focus()
		else:
			_find_focus()


## Everything that isn't needed while playing: help, sound, settings, leaving.
func open_menu() -> void:
	if _modal:
		close_modal()
		return
	if not stage.activity:
		return
	quiet()
	_focus_before = get_viewport().gui_get_focus_owner()
	_modal = Control.new()
	_modal.set_anchors_preset(PRESET_FULL_RECT)
	_modal.z_index = 5
	_modal.gui_input.connect(func(event: InputEvent) -> void: # Anywhere else closes it.
		if event is InputEventMouseButton and event.pressed:
			close_modal.call_deferred())
	add_child(_modal)
	var panel := FeltPatch.soft(&"milk")
	panel.corner = 46.0
	panel.mouse_filter = MOUSE_FILTER_STOP
	panel.padding = Vector4(22, 16, 30, 18) if Cloth.compact else Vector4(26, 22, 38, 26)
	var list := Cloth.column(0 if Cloth.compact else 4)
	var lines: Array[FeltButton] = []
	var add := func(words: String, does: Callable) -> FeltButton:
		var button := FeltButton.line(words)
		button.pressed.connect(does)
		list.add_child(button)
		lines.append(button)
		return button
	if part != &"title" and not stage.activity.silent_hint():
		add.call("Ask Abuela", func() -> void:
			close_modal()
			ask_abuela())
	if Scrapbook.count() > 0:
		add.call("Scrapbook, %d of %d" % [Scrapbook.count(), Scrapbook.PAGES.size()], open_scrapbook)
	if stage.activity.can_undo():
		add.call(stage.activity.undo_words(), func() -> void:
			close_modal()
			stage.activity.undo())
	var hush: FeltButton = add.call(_sound_words(), func() -> void:
		Party.settings.sound = not Party.settings.sound
		Party.save()
		apply_settings())
	hush.pressed.connect(func() -> void: hush.say_line(_sound_words()))
	add.call("Settings", open_settings)
	if part != &"title":
		add.call("Back to the title", func() -> void:
			close_modal()
			go(&"title"))
	FeltButton.gather(lines)
	panel.fill(list)
	_modal.add_child(panel)
	panel.size = panel.get_combined_minimum_size()
	var edge := _margins()
	panel.position = Vector2(size.x - edge.z - panel.size.x, edge.y + (_menu.size.y + 12.0 if _menu.visible else 0.0))
	_show_prompts()
	_find_focus()


func _sound_words() -> String:
	return "Sound is on" if Party.settings.sound else "Sound is off"


## Every disaster so far, a photo of each. The ones still to come are blank.
func open_scrapbook() -> void:
	open_modal("Disasters we survived", func(list: VBoxContainer) -> void:
		var pages := Scrapbook.PAGES.duplicate()
		for extra: StringName in Scrapbook.EXTRAS: # From the quick game, once they've happened.
			if Scrapbook.page(extra):
				pages[extra] = Scrapbook.EXTRAS[extra]
		var across := ceili(pages.size() / 2.0)
		var side := minf((size.x - 150.0) / across - 8.0, 86.0 if Cloth.compact else 136.0)
		var grid := Cloth.grid(across, 8)
		for named: StringName in pages:
			var photo := Scrapbook.page(named)
			var column := Cloth.column(2)
			column.custom_minimum_size.x = side
			var picture := Cloth.picture(photo if photo else load("res://assets/icons/mishap.svg"), Vector2(side, side if photo else side * 0.5))
			var frame := CenterContainer.new()
			frame.custom_minimum_size = Vector2(side, side)
			frame.add_child(picture)
			picture.modulate.a = 1.0 if photo else 0.2
			column.add_child(frame)
			var title := Cloth.words(pages[named] if photo else "", &"small")
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title.custom_minimum_size = Vector2(side, 40)
			column.add_child(title)
			grid.add_child(column)
		list.add_child(grid)
		var done := FeltButton.make("Close the book", &"marigold")
		done.size_flags_horizontal = SIZE_SHRINK_CENTER
		done.pressed.connect(close_modal)
		list.add_child(done))


## The two shorter games from the comparison, as equals.
func open_games() -> void:
	open_modal("Quick games", func(list: VBoxContainer) -> void:
		for game_of: Array in [["Seat the family", &"puzzle", "guests"], ["Fix up the hall", &"hall", "location"]]:
			var button := FeltButton.make(game_of[0], &"marigold", game_of[2])
			button.size_flags_horizontal = SIZE_EXPAND_FILL
			button.pressed.connect(func() -> void:
				close_modal()
				go(game_of[1]))
			list.add_child(button)
		var back := FeltButton.make("Back", &"petal")
		back.size_flags_horizontal = SIZE_EXPAND_FILL
		back.pressed.connect(close_modal)
		list.add_child(back))


func open_settings() -> void:
	open_modal("Settings", func(list: VBoxContainer) -> void:
		var grid := Cloth.grid(2, 14)
		list.add_child(grid)
		var on_off := ["Off", "On"]
		_setting(grid, "Tilt-shift blur", "tilt", on_off, [false, true])
		_setting(grid, "Puppets move", "poses", ["On twos", "Smooth"], [Pace.ON_TWOS, Pace.SMOOTH])
		_setting(grid, "Fuzz", "fuzz", ["Off", "Light", "Full"], [0, 1, 2])
		_setting(grid, "Easy to read", "clear", on_off, [false, true])
		_setting(grid, "Less motion", "calm", on_off, [false, true])
		_setting(grid, "Sound", "sound", on_off, [false, true])
		_setting(grid, "Button prompts", "prompts", ["Auto", "Xbox", "PlayStation", "Nintendo"],
			[-1, Controls.Family.XBOX, Controls.Family.PLAYSTATION, Controls.Family.NINTENDO])
		_setting(grid, "Holding a button", "taps", ["Hold", "Tap instead"], [false, true])
		_setting(grid, "Snap into place", "snap", on_off, [false, true])
		_setting(grid, "Frame rate", "fps", on_off, [false, true])
		var again := FeltButton.make("Start over", &"petal")
		again.size_flags_horizontal = SIZE_EXPAND_FILL
		again.pressed.connect(_ask_start_over)
		grid.add_child(again)
		var row := Cloth.row(16)
		list.add_child(row)
		var done := FeltButton.make("Done", &"marigold")
		done.size_flags_horizontal = SIZE_EXPAND_FILL
		done.pressed.connect(close_modal)
		row.add_child(done)
		if OS.has_feature("pc"):
			var leave := FeltButton.make("Quit game", &"sky")
			leave.pressed.connect(get_tree().quit)
			row.add_child(leave))


func _setting(grid: GridContainer, named: String, key: String, words: Array, values: Array) -> void:
	var button := FeltButton.new(&"petal")
	button.padding = Vector4(16, 8, 16, 10)
	button.custom_minimum_size = Vector2(236, 50)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	var write := func() -> void:
		var row := Cloth.row(10)
		var name_label := Cloth.label(named, &"label")
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(Cloth.label(words[maxi(values.find(Party.settings[key]), 0)], &"label", Cloth.color(&"rosa")))
		button.fill(row)
	write.call()
	button.pressed.connect(func() -> void:
		Party.settings[key] = values[(values.find(Party.settings[key]) + 1) % values.size()]
		Party.save()
		apply_settings()
		write.call())
	grid.add_child(button)


func _ask_start_over() -> void:
	open_modal("Start a new party?", func(list: VBoxContainer) -> void:
		list.add_child(Cloth.words("This clears the puzzles and the hall, ready for somebody new.", &"body"))
		var row := Cloth.row(16)
		list.add_child(row)
		var keep := FeltButton.make("Keep this party", &"marigold")
		keep.pressed.connect(close_modal)
		row.add_child(keep)
		var fresh := FeltButton.make("Start over", &"sky")
		fresh.pressed.connect(func() -> void:
			Party.start_over()
			close_modal()
			go(&"title"))
		row.add_child(fresh))


## The four corners of a room, for seeing all of it.
class Corners extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(16, 16) * (1.15 if Cloth.compact else 1.0)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var by := custom_minimum_size.x / 16.0
		for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var tip := Vector2(8, 8) + way * 6.0
			draw_polyline(PackedVector2Array([(tip - Vector2(way.x * 4.5, 0)) * by, tip * by, (tip - Vector2(0, way.y * 4.5)) * by]), Cloth.color(&"words"), 2.4 * by, true)


## Three short lines, the picture everybody knows for a menu.
class Bars extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(16, 16) * (1.15 if Cloth.compact else 1.0)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var by := custom_minimum_size.x / 16.0
		for y: float in [4.0, 8.0, 12.0]:
			draw_line(Vector2(2, y) * by, Vector2(14, y) * by, Cloth.color(&"words"), 2.4 * by, true)
