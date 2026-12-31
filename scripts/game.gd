class_name Game
extends Control
## The frame around every activity: the quilt, the stage, the tray of choices,
## the buttons, and moving a highlight between them all with keys or a pad.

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
var _settings := FeltButton.small("settings", "Settings", &"settings")
var _tray := FeltPatch.new(&"milk")
var _choices: VBoxContainer
var _wishes := Cloth.row(12)
var _side := FeltButton.make("", &"sky")
var _main := FeltButton.make("", &"marigold", "", &"main", &"big").set_lift(9.0)
var _prompts := FeltPatch.new(&"milk")
var _note := FeltPatch.new(&"milk")
var _note_timer := 0.0
var _hand := Vector2.INF
var _hand_there := 0.0
var _speed: Label
var _modal: Control
var _focus_before: Control
var _main_words: Array = []
var _side_words: Array = []
var _changing := false
var _tray_room := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	theme = Theme.new()
	_size_for_device()
	stage.world.add_child(CraftTable.new())
	for child: Control in [_quilt, stage, _tray, _wishes, _side, _main, _back, _heading, _undo, _hint, _settings, _prompts, _note]:
		add_child(child)
	for button: FeltButton in [_back, _undo, _hint, _settings, _main, _side]:
		button.z_index = 2 # Above the stage's felt frame.
	_tray.stitch = &"none"
	_prompts.lift = 2.0
	_prompts.corner = 15.0
	_note.lift = 5.0
	_note.visible = false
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
	if _note.visible and not is_equal_approx(_note.size.y, _note.get_combined_minimum_size().y):
		_place_floating()
	if _note.visible and _note_timer > 0.0:
		_note_timer -= delta
		if _note_timer <= 0.0:
			_note.visible = false
			_place_floating()
	if stage.activity and get_window().has_focus():
		PlayLog.spend(stage.activity.job(), delta)
	if _note.visible:
		var hidden := _note.get_rect().grow(18.0).has_point(_hand) and _hand_there > 0.0
		_note.modulate.a = move_toward(_note.modulate.a, 0.2 if hidden else 1.0, delta * 5.0)
	_hand_there -= delta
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
	_back.visible = to != &"title"
	_hint.visible = to != &"title"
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

func say(who: String, words: String, mood := &"plain", seconds := 6.0) -> void:
	_note.stitch = {&"fix": &"baste", &"done": &"cross"}.get(mood, &"running")
	_note.padding = Vector4(18, 9, 16, 11) if Cloth.compact else Vector4(24, 13, 22, 15)
	var row := Cloth.row(12)
	var speaker := Cloth.label(who, &"label" if Cloth.compact else &"heading", Cloth.color(&"tomato" if mood == &"fix" else &"rosa"))
	speaker.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(speaker)
	var speech := Cloth.words(words, &"body" if Cloth.compact else &"speech")
	speech.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(speech)
	_note.fill(row)
	_note.visible = true
	_note_timer = seconds
	_note.refresh()
	_place_floating.call_deferred()
	if not Party.settings.calm:
		_note.pivot_offset = Vector2(60, 0)
		_note.rotation_degrees = -3.0
		_note.create_tween().tween_property(_note, "rotation_degrees", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Speech fades out of the way of a hand that is working under it.
func hand_at(at: Vector2) -> void:
	_hand = at + stage.position
	_hand_there = 0.3


func quiet() -> void:
	_note.visible = false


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
	var words := now.main_button()
	if words.slice(0, 2) != _main_words:
		_main_words = words.slice(0, 2)
		_main.wear(&"sky" if watching else &"marigold", 5.0 if watching else 9.0)
		_main.write(words[0], words[1], &"label" if watching else &"big")
	_main.disabled = not words[2]
	_main.visible = words[0] != ""
	var quieter := now.side_button()
	if quieter.slice(0, 2) != _side_words:
		_side_words = quieter.slice(0, 2)
		_side.wear(&"marigold" if part == &"title" else &"sky", 9.0 if part == &"title" else 5.0)
		_side.write(quieter[0], quieter[1], &"big" if part == &"title" else &"label")
	_side.disabled = not quieter[2]
	_side.visible = quieter[0] != ""
	_undo.visible = part not in [&"title", &"table"] and not watching
	_back.visible = part != &"title" and not watching
	_hint.visible = _back.visible
	_settings.visible = not watching
	_undo.disabled = not now.can_undo()
	_show_prompts()
	_layout_buttons.call_deferred()


func _show_prompts() -> void:
	var list := stage.activity.prompts() if stage.activity else []
	_prompts.visible = Controls.steers() and not list.is_empty() and stage.has_focus()
	if not _prompts.visible:
		_place_floating()
		return
	_prompts.padding = Vector4(12, 5, 14, 7)
	var row := Cloth.row(16)
	for prompt: Array in list:
		var pair := Cloth.row(5)
		for action: StringName in (prompt[0] if prompt[0] is Array else [prompt[0]]):
			pair.add_child(Glyph.new(action, 24))
		pair.add_child(Cloth.label(prompt[1], &"small"))
		row.add_child(pair)
	_prompts.fill(row)
	_prompts.refresh()
	_place_floating.call_deferred()


func _show_wishes() -> void:
	for old in _wishes.get_children():
		_wishes.remove_child(old)
		old.queue_free()
	if not stage.activity: # Between two of them.
		return
	_wishes.visible = not stage.activity.wide and not _note.visible
	for wish: Array in WISHES:
		_wishes.add_child(Kit.wish(wish[2 if Cloth.compact else 1], Party.wished(wish[0])))


# --- Layout -----------------------------------------------------------------

## Space to leave for notches and home bars on phones, and for TV edges.
func _margins() -> Vector4:
	var edge := Vector4(24, 18, 24, 20)
	if Cloth.compact:
		edge = Vector4(26, 24, 26, 18)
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
		stage.inset = edge + Vector4(0, 0.0 if part == &"title" else 6.0 if Cloth.compact else 56.0, 0, stage.activity.shelf)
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
	stage.inset.w = _margins().w + stage.activity.shelf
	stage.frame(0.5)
	_place_floating()


## The strip along the bottom that the big buttons leave free.
func floor_area() -> Rect2:
	var edge := _margins()
	var first := _side if _side.visible else _main
	return Rect2(edge.x, 0, first.position.x - edge.x - 18.0, size.y - edge.w)


const FRAME_ROOM := 12.0


func _layout_buttons() -> void:
	if not stage.activity:
		return
	var edge := _margins()
	var right := size.x - edge.z
	var top := edge.y
	for button: FeltButton in [_settings, _hint, _undo]:
		button.size = button.get_combined_minimum_size()
		if button.visible:
			right -= button.size.x
			button.position = Vector2(right, top)
			right -= 14.0
	_back.size = _back.get_combined_minimum_size()
	_back.position = Vector2(edge.x, top) + (Vector2(26, 24) if Cloth.compact and not stage.activity.wide else Vector2.ZERO)
	_heading.padding = Vector4(18, 8, 18, 10) if Cloth.compact else Vector4(26, 11, 26, 14)
	_heading.visible = part != &"title" and not Cloth.compact and not watching
	_heading.size = _heading.get_combined_minimum_size()
	_heading.position = _back.position + Vector2(_back.size.x + 16.0, 3.0)
	var bottom := size.y - edge.w
	var alone := part == &"title"
	var on_stage := stage.activity.wide and not alone
	_main.size = _main.get_combined_minimum_size()
	_side.size = _side.get_combined_minimum_size()
	if alone:
		# Two choices of one size, so neither looks like the right one.
		var wide := maxf(_main.size.x, _side.size.x)
		_main.size.x = wide
		_side.size = _main.size
		_main.position = Vector2(size.x / 2.0 - wide - 14.0, bottom - _main.size.y - (34.0 if Cloth.compact else 56.0))
		_side.position = Vector2(size.x / 2.0 + 14.0, _main.position.y)
	elif on_stage: # In the bottom corner.
		_main.position = Vector2(size.x - edge.z - _main.size.x, bottom - _main.size.y - 6.0)
		if watching: # Down in the black bar, off the picture.
			_main.position.y = size.y - _main.size.y - 5.0
		_side.position = Vector2(_main.position.x - _side.size.x - 16.0, _main.position.y + (_main.size.y - _side.size.y) / 2.0)
	else:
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
	_speed.position = Vector2(size.x / 2.0, 2)
	_place_floating()


func _place_floating() -> void:
	if not stage.activity:
		return
	var left := stage.position.x + 24.0
	var bottom := stage.position.y + stage.size.y - 18.0
	if stage.activity.wide:
		left = _margins().x
		bottom = size.y - _margins().w - 6.0 - stage.activity.shelf - stage.activity.clutter
	if _prompts.visible:
		_prompts.size = _prompts.get_combined_minimum_size()
		_prompts.position = Vector2(left, bottom - _prompts.size.y)
		bottom -= _prompts.size.y + 12.0
	# Speech takes the wishes' place under the stage, so it never hides the work.
	_wishes.visible = not stage.activity.wide and not _note.visible
	if _note.visible:
		var room := stage.size.x + FRAME_ROOM
		if _side.visible: # Two long buttons can reach past the tray.
			room = minf(room, _side.position.x - 14.0 - stage.position.x + FRAME_ROOM / 2.0)
		if stage.activity.wide:
			room = minf(_main.position.x if not _side.visible else _side.position.x, 720.0) - left - 16.0
		_note.size.x = room
		_note.size.y = _note.get_combined_minimum_size().y
		_note.position = Vector2(stage.position.x - FRAME_ROOM / 2.0, size.y - _margins().w - _note.size.y + 6.0)
		if stage.activity.wide:
			_note.position = Vector2(left, bottom - _note.size.y)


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
		if action == &"back" or action == &"settings":
			close_modal()
		return
	match action:
		&"back": go_back()
		&"undo": _undo.press()
		&"hint": _hint.press()
		&"main": _main.press()
		&"settings": open_settings()
		&"prev": stage.activity.turn(-1)
		&"next": stage.activity.turn(1)
		&"reset":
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
		return _hint if way.y < 0 or _main.disabled else _main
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


func _focus_moved(_to: Control) -> void:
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
	_layout_buttons.call_deferred()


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
	shade.color = Color(Cloth.color(&"ink"), 0.55)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	_modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	_modal.add_child(center)
	var panel := FeltPatch.new(&"milk")
	panel.padding = Vector4(30, 18, 30, 24) if Cloth.compact else Vector4(40, 28, 40, 36)
	panel.custom_minimum_size.x = 560
	var list := Cloth.column(8 if Cloth.compact else 14)
	list.add_child(Cloth.label(title, &"title", Cloth.color(&"rosa")))
	fill.call(list)
	panel.fill(list)
	center.add_child(panel)
	_find_focus()


func close_modal() -> void:
	if not _modal:
		return
	remove_child(_modal)
	_modal.queue_free()
	_modal = null
	if Controls.steers():
		if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
			_focus_before.grab_focus()
		else:
			_find_focus()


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
