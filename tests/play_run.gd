extends "res://tests/play_hall.gd"
## Estela's whole stage through real input: her profile, cleaning, the
## interviews, decorating, a plan that goes wrong, the party, the posts, one
## complaint mended, and the party everybody wanted.
## godot --headless --path . res://tests/play_run.tscn -- --no-save --with=mouse
## --film plays it slowly, furnishes everything by hand and prints a line at the
## start of each part, for cutting. --skip-cleaning starts after the cleaning.

## Fabrics painted by hand: on the wall, the fabric, and the patches dragged through.
const PAINT := [
	[false, 2, [[0, 0], [7, 0]]], [false, 3, [[0, 1], [7, 1]]], [false, 13, [[0, 2], [2, 2], [2, 3], [0, 3]]], [false, 6, [[6, 2], [7, 2], [7, 3], [6, 3]]],
	[false, 7, [[0, 4], [2, 4]]], [false, 10, [[6, 4], [7, 4]]], [false, 12, [[0, 5], [7, 5]]],
	[true, 4, [[0, 0], [2, 0]]], [true, 9, [[3, 0], [4, 0]]], [true, 10, [[5, 0], [7, 0]]], [true, 5, [[0, 1], [3, 1]]], [true, 8, [[4, 1], [7, 1]]],
]
## Everything on the list, in the order somebody might think of it: kind, place, quarter turns.
const FURNITURE := [
	["dance_floor", Vector3(0.5, 0, 0.5)], ["feast_table", Vector3(-3.0, 0, -2.5)], ["cake_tower", Vector3(-3.45, 0.54, -2.5)], ["pan_dulce", Vector3(-2.5, 0.54, -2.5)],
	["guest_table", Vector3(-2.5, 0, 0.5)], ["guest_table", Vector3(3.5, 0, 0.5)],
	["party_chair", Vector3(-1.5, 0, 0.5)], ["party_chair", Vector3(2.5, 0, 0.5)], ["party_chair", Vector3(-1.5, 0, -0.5)], ["party_chair", Vector3(2.5, 0, -0.5)],
	["party_chair", Vector3(-3.5, 0, 0.5)], ["party_chair", Vector3(3.5, 0, 1.5)],
	["vase", Vector3(-2.5, 0.5, 0.5)], ["vase", Vector3(3.5, 0.5, 0.5)],
	["flower_column", Vector3(-1.5, 0, -2.5)], ["flower_column", Vector3(1.5, 0, -2.5)], ["balloons", Vector3(3.5, 0, -1.5)], ["jukebox", Vector3(2.5, 0, -2.5)],
	["pinata_star", Vector3(0.5, 2.55, 0.5)], ["papel_picado", Vector3(-2.4, 2.15, -2.9)], ["fairy_lights", Vector3(2.4, 2.15, -2.9)], ["xv_medallion", Vector3(0, 2.15, -2.9)],
]

var _began := 0
var _by_hand := "--film" in OS.get_cmdline_user_args() or "--by-hand" in OS.get_cmdline_user_args() # Everything, without Abuela.


## macOS stops drawing a covered window, which would freeze the film.
func _process(_delta: float) -> void:
	if film and DisplayServer.get_name() != "headless" and not DisplayServer.window_can_draw():
		RenderingServer.force_draw(false)


func _mark(named: String) -> void:
	print("PART %s %d" % [named, Engine.get_process_frames() - _began])


func _whole_stage() -> void:
	if film and DisplayServer.get_name() != "headless": # The real mouse has nothing to do with this.
		get_window().mouse_passthrough = true
		# Nearly off the screen, on top of everything: never in the way, never covered.
		var screen := DisplayServer.window_get_current_screen()
		get_window().position = DisplayServer.screen_get_position(screen) + DisplayServer.screen_get_size(screen) - Vector2i(6, 6)
	if not _points():
		Engine.time_scale = 1.0 if film else 2.0
		await _act(&"down")
	Party.settings.taps = "--taps" in OS.get_cmdline_user_args()
	var clean := "--skip-cleaning" not in OS.get_cmdline_user_args()
	_mark("title")
	await _pause(1.5 if film else 0.1)
	await _press_main()
	await _until(func() -> bool: return game.part == &"run_profile", "her profile")
	_mark("profile")
	await _read_profile()
	await _press_main()
	await _until(func() -> bool: return game.part == &"run_clean", "the dirty hall")
	_mark("clean")
	if clean:
		await _pause(4.5 if film else 1.0)
		await _sweep_all(game.stage.activity)
		await _pause(3.0 if film else 0.3)
		await _press_main()
	else:
		Run.next(game)
	await _until(func() -> bool: return game.part == &"run_interview", "the interviews")
	_mark("interview")
	if "--only-cleaning" in OS.get_cmdline_user_args(): # The first half of a film, made next to the second.
		await _pause(0.5)
		get_tree().quit()
		return
	await _listen()
	await _until(func() -> bool: return game.part == &"run_decorate", "the empty hall")
	_mark("decorate")
	await _furnish(game.stage.activity)
	await _invite()
	_mark("plan")
	await _first_try(game.stage.activity)
	_mark("feed")
	await _read_feed()
	_mark("fix")
	await _mend_it()
	await _press_main()
	await _until(func() -> bool: return game.part == &"title", "the title at the end")
	_check(Party.made.run.is_empty(), "the next party should start from nothing")
	await _pause(2.0 if film else 0.1)
	_mark("end")


func _read_profile() -> void:
	var page := game.stage.activity as RunProfile
	await _until(func() -> bool: return page._phone.cards.size() == 5, "her posts")
	await _pause(3.0 if film else 0.5)
	await _show_post(page._phone, 4)
	await _pause(1.5 if film else 0.1)
	await _touch_post(page._phone, 4)
	_check(not Run.made().get("pins", []).is_empty(), "a post should be pinned")
	await _pause(1.5 if film else 0.1)


## Drags the page, or steps through it, until a post is the one being read.
func _show_post(phone: Phone, which: int) -> void:
	if film and device == "mouse": # A wheel, a notch at a time.
		await _glide(phone.get_global_rect().get_center())
		for i in 400:
			var top := phone.cards[which].get_global_rect().position.y - phone._glass.get_global_rect().position.y - Phone.BAR
			if absf(top - 20.0) < 32.0 or (top > 0.0 and phone.at_end()) or (top < 0.0 and phone._goal <= 0.0):
				break
			game.stage.activity.wheel(clampf((top - 20.0) / 90.0, -0.7, 0.7))
			await _pause(0.07 if top > 0.0 else 0.03)
		await _pause(0.4)
		return
	for i in 60:
		if phone.current == which and (not _points() or i > 0):
			break
		if _points():
			var middle := phone.get_global_rect().get_center()
			var way := -1.0 if phone.current < which else 1.0
			await _drag(middle - Vector2(0, 120 * way), middle + Vector2(0, 100 * way))
			await _pause(1.1 if film else 0.25)
		else:
			if get_viewport().gui_get_focus_owner() != game.stage:
				await _to_stage()
			await _act(&"next" if phone.current < which else &"prev")
			await _pause(0.4)
	_check(phone.current == which or phone.at_end(), "post %d never came by, stuck at %d" % [which, phone.current])


func _touch_post(phone: Phone, which: int) -> void:
	if _points():
		var window: Rect2 = phone._glass.get_global_rect().grow_individual(0, -Phone.BAR - 8, 0, -8)
		var spot := phone.cards[which].get_global_rect().intersection(window)
		_check(spot.size.y > 8, "post %d should be in sight" % which)
		await _tap(spot.get_center())
	else:
		await _hush()
		await _act(&"confirm")
	await _pause(0.2)


func _listen() -> void:
	var talk := game.stage.activity as RunInterview
	await _pause(1.0)
	var steps := talk._steps.size()
	for i in steps:
		_check(talk._at == i, "should be hearing %d, not %d" % [i, talk._at])
		var step: Dictionary = talk._steps[i]
		if step.has("ask"):
			await _pause(3.4 if film else 0.3)
			var wanted: String = RunInterview.ASKED[step.ask][2][1] # What her tail says.
			if step.ask == RunInterview.CARD: # A wrong guess only makes the card easier to read.
				await _choose(RunInterview.ASKED[step.ask][3][1], talk._answers)
				_check(talk._at == i and talk._under.visible, "the card should be readable now")
				await _pause(2.5 if film else 0.3)
			await _choose(wanted, talk._answers)
			await _pause(0.9 if film else 0.1)
			if not film and i == 2: # Somebody always changes their mind.
				await _take_back()
				await _pause(0.2)
				_check(talk._at == 2, "back should ask again")
				await _choose(wanted, talk._answers)
		else:
			await _pause(clampf(String(step.words).length() * 0.045, 1.8, 4.6) if film else 0.4)
			if i == steps - 1:
				await _press_main()
			elif _points(): # Anywhere will do, on the words or off them.
				await _tap(talk._line.get_global_rect().get_center() if i % 2 else game.stage.size * Vector2(0.3, 0.3))
			else:
				await _act(&"confirm")
			await _pause(0.3 if film else 0.1)
	for pair: Array in [["dress", "gown"], ["music", "records"], ["flowers", "marigolds"], ["tail", "ribbon"], ["food", "pan_dulce"]]:
		_check(Run.pick(pair[0]) == pair[1], "%s should be %s" % pair)


# --- Decorating -------------------------------------------------------------

func _tab_of(kind: String) -> int:
	for i in range(1, RunShelf.TABS.size()):
		if kind in RunShelf.TABS[i][2]:
			return i
	return 0


func _open_tab(hall: RunDecorate, which: int) -> void:
	var box := hall._box_of()
	await _hush()
	await _pause(0.1)
	if box.tab == which:
		return
	if _points():
		await _tap(box._tab_buttons[which].get_global_rect().get_center())
	else:
		hall._choose(-1)
		for i in 12:
			if box.tab == which:
				break
			await _act(&"next")
	await _pause(0.3 if film else 0.1)
	_check(box.tab == which, "should be looking in box %d, not %d" % [which, box.tab])


func _button_for(hall: RunDecorate, kind: String) -> FeltButton:
	await _open_tab(hall, _tab_of(kind))
	var box := hall._shelf
	var page: int = box.kinds.find(kind) / box._per_page()
	if box.page != page:
		box.page = page
		box._show()
		await _pause(0.4 if film else 0.1)
	for button: FeltButton in box.choices():
		if button.get_meta(&"kind") == kind:
			return button
	_check(false, "no %s in the box" % kind)
	return null


func _patch(on_wall: bool, x: int, y: int) -> Vector2:
	return _on_stage(Vector3(x - 3.5, 1.5 if y == 0 else 0.3, Hall.WALL) if on_wall else Vector3(x - 3.5, 0, y - 2.5))


## Leans on the stick in little taps until the highlight is on the right patch.
func _glide_to_patch(hall: RunDecorate, on_wall: bool, x: int, y: int) -> void:
	await _glide_to(hall, _patch(on_wall, x, y))
	for i in 60:
		var here := hall._patch_at(hall._cursor)
		if here == [on_wall, x + y * 8]:
			return
		var gap := _patch(on_wall, x, y) - hall._cursor
		var way: StringName = (&"right" if gap.x > 0 else &"left") if absf(gap.x) > absf(gap.y) else (&"down" if gap.y > 0 else &"up")
		await _lean(way, true)
		await _lean(way, false)
		await _pause(0.1)
	_check(false, "couldn't point at patch %d, %d" % [x, y])


func _paint(hall: RunDecorate, on_wall: bool, fabric: int, through: Array) -> void:
	var button: FeltButton = await _button_for(hall, "fabric:%d" % fabric)
	if _points():
		await _tap(button.get_global_rect().get_center())
	else:
		button.grab_focus()
		await _act(&"confirm")
	_check(hall._box_of().brush == fabric, "fabric %d should be in hand" % fabric)
	var stops := through.map(func(p: Array) -> Vector2: return _patch(on_wall, p[0], p[1]))
	if _points():
		if film:
			await _glide(stops[0])
		await _point_at(stops[0], true)
		for i in range(1, stops.size()):
			var many := maxi(int(stops[i].distance_to(stops[i - 1]) / 16.0), 2)
			for j in many:
				var at: Vector2 = stops[i - 1].lerp(stops[i], (j + 1.0) / many)
				if film:
					_finger.position = at
				await _point_at(at, true, true)
		await _point_at(stops[-1], false)
	else:
		await _glide_to_patch(hall, on_wall, through[0][0], through[0][1])
		var hold := func(on: bool) -> void:
			if not Party.settings.taps:
				await _lean(&"confirm", on)
			else:
				await _act(&"confirm") # Once to start, once to stop.
		await hold.call(true) # Held down, it sews all the way along.
		for stop: Vector2 in stops.slice(1):
			await _glide_to(hall, stop)
		await hold.call(false)
	await _pause(0.3 if film else 0.1)
	var y: int = through[0][1]
	var x: int = through[0][0]
	var sewn: int = hall._floor().walls[x + y * 8] if on_wall else hall._floor().floors[x + y * 8]
	_check(sewn == fabric, "patch %s should be fabric %d, not %d" % [through[0], fabric, sewn])


func _bring(hall: RunDecorate, kind: String, to: Vector3) -> void:
	var before := hall.things.size()
	var button: FeltButton = await _button_for(hall, kind)
	var spot := _on_stage(to)
	if _points():
		await _drag(button.get_global_rect().get_center(), spot)
	else:
		button.grab_focus()
		await _act(&"confirm")
		await _glide_to(hall, spot)
		await _act(&"confirm")
	await _pause(0.35 if film else 0.15)
	if hall._held >= 0 and _points(): # Dropped it. A tap lets go, and then once more.
		await _tap(spot)
		await _pause(0.3)
		await _drag((await _button_for(hall, kind)).get_global_rect().get_center(), spot)
		await _pause(0.35)
	_check(hall.things.size() == before + 1, "%s should be up" % kind)
	_check(hall._held < 0, "%s should be let go" % kind)


func _ask_abuela() -> void:
	if _points():
		await _hush()
		await _from_menu("Ask Abuela")
	else:
		if Controls.uses_pad():
			(game.stage.activity as RunDecorate).back() # Hands empty, or it turns what they hold.
		await _act(&"tool" if device != "keys" else &"hint")
	await _pause(0.15)


func _furnish(hall: RunDecorate) -> void:
	await _pause(3.0 if film else 1.2)
	_check(not game._main.visible, "nobody comes to an empty hall")
	if _by_hand:
		for of: Array in PAINT:
			await _paint(hall, of[0], of[1], of[2])
	else:
		await _paint(hall, false, 6, [[1, 3], [5, 3]])
		await _paint(hall, true, 9, [[2, 0], [5, 0]])
		var was := hall._floor().walls.duplicate()
		await _take_back()
		await _pause(0.1)
		_check(hall._floor().walls != was, "undo should unpick the wall")
		if _points():
			await _tap(hall._shelf._buttons[&"redo"].get_global_rect().get_center())
			await _pause(0.1)
			_check(hall._floor().walls == was, "redo should sew it back")
		await _copy_cloth(hall)
		await _sew_a_row(hall)
		await _read_list(hall)
	for of: Array in FURNITURE if _by_hand else FURNITURE.slice(0, 5):
		await _bring(hall, of[0], of[1])
	if _by_hand:
		for i in 12: # Anything still on the list, Abuela's way.
			if not hall.ready_for_guests():
				print("Abuela helps with ", hall.needs().filter(func(n: Array) -> bool: return n[2] < n[3]))
				await _ask_abuela()
	else:
		for i in 40:
			if hall.ready_for_guests():
				break
			await _ask_abuela()
	_check(hall.ready_for_guests(), "still missing %s" % [hall.needs().filter(func(n: Array) -> bool: return n[2] < n[3])])
	await _pause(2.0 if film else 0.2)


## Holds on the lilac floor to copy it, with something else in hand.
func _copy_cloth(hall: RunDecorate) -> void:
	_check(hall._box_of().brush == 9, "night floral should still be in hand")
	await _ask_about(hall, _patch(false, 1, 3))
	_check(hall._bubble.visible and hall._about == [false, 25], "the bubble should be about the lilac patch, not %s" % [hall._about])
	_check(hall._floor().floors[25] == 6, "holding still shouldn't sew anything")
	await _use_bubble(hall, &"copy")
	_check(hall._box_of().brush == 6, "should have picked up lilac dots, not %d" % hall._box_of().brush)


## Row by row matters here, so a near miss isn't good enough.
func _settle_on(hall: FixUp, at: Vector2) -> void:
	var patch: Array = (hall as RunDecorate)._patch_at(at) if hall is RunDecorate else []
	for i in 8:
		if patch.is_empty() or patch[0]:
			await super(hall, at)
		else:
			await _glide_to_patch(hall, false, patch[1] % 8, patch[1] / 8)
		await _pause(0.3)
		if patch.is_empty() or hall._patch_at(hall._cursor) == patch:
			return


func _sew_a_row(hall: RunDecorate) -> void:
	if _points():
		await _tap(hall._shelf._buttons[&"brush"].get_global_rect().get_center())
	else:
		await _act(&"tool")
	_check(hall._box_of().size_of_brush == 1, "one tap should cover a whole row")
	if _points():
		await _tap(_patch(false, 2, 5))
	else:
		await _settle_on(hall, _patch(false, 2, 5))
		await _act(&"confirm")
		if Party.settings.taps:
			await _act(&"confirm")
	await _pause(0.2)
	_check(hall._floor().floors.slice(40, 48).all(func(f: int) -> bool: return f == 6), "the whole front row should be lilac: %s" % [hall._floor().floors.slice(40, 48)])
	hall._box_of().next_size()
	hall._box_of().next_size()


func _read_list(hall: RunDecorate) -> void:
	for open: bool in [true, false]:
		if _points():
			await _tap(hall._count.get_global_rect().get_center())
		else:
			await _act(&"look")
		await _pause(0.2)
		_check(hall._list.visible == open and hall._shelf.visible != open, "the list should %s" % ["close", "open"][int(open)])


func _invite() -> void:
	await _press_main()
	await _pause(0.5)
	if game.part == &"run_decorate": # Abuela has a word first.
		print("Abuela warns: ", HallRules.of(Run.made().decor).puzzle.gone)
		await _press_main()
	await _until(func() -> bool: return game.part == &"run_plan", "the family")


# --- The plan and the party -------------------------------------------------

func _seat(activity: Variant, piece: StringName, cell: Variant) -> void:
	if not activity is RunPlan:
		await super(activity, piece, cell)
		return
	var node: Node3D = activity._nodes[piece]
	if _points():
		await _drag(_on_stage(node.position + Vector3(0, 0.45, 0)), _on_stage(activity.room.center(cell)))
	else:
		await _walk(activity, node.position)
		await _seek(func() -> StringName: return activity._under(), piece)
		await _act(&"confirm")
		await _walk(activity, activity.room.center(cell))
		await _seek(func() -> Vector2i: return activity._stop_cell(), cell)
		await _act(&"confirm")
	await _pause(0.9 if film else 0.4)


func _seat_everybody(activity: RunPlan, to: Dictionary) -> void:
	# From the front row back, so nobody stands in front of somebody's place.
	for round_ in 3: # Somebody may be sitting where somebody else should.
		for piece: StringName in to:
			if activity.plan.get(piece) != to[piece]:
				await _seat(activity, piece, to[piece])
	_check(activity.plan == to, "wanted %s, got %s" % [to, activity.plan])


func _hold_party(activity: RunPlan) -> void:
	await _press_main()
	await _pause(1.0)
	_check(activity.side_button()[0] == "", "nothing to rewind before it goes wrong")
	if not film:
		await _press_main() # Skip.
	await _until(func() -> bool: return activity.state == Placement.State.PARTY, "the end of the party", 150.0)
	await _pause(3.0 if film else 0.3)


## Primo within reach of her tail, Abuela standing, the cake in plain sight.
func _first_try(activity: RunPlan) -> void:
	await _pause(3.0 if film else 1.0)
	var rules := activity._hall()
	var plan: Dictionary = rules.answer()[0].duplicate()
	print("The answer: ", plan)
	for change: Array in [[&"primo", func(c: Vector2i) -> bool: return rules.in_tail_reach(c)], [&"abuela", func(c: Vector2i) -> bool: return not rules.chairs.has(c) and not rules.in_tail_reach(c) and c.y > 2],
			[&"cousins", func(c: Vector2i) -> bool: return not rules.in_tail_reach(c) and rules.blockers({}, c, rules.cake).is_empty()]]:
		for cell in rules.spots:
			if cell not in plan.values() and change[1].call(cell):
				plan[change[0]] = cell
				break
	await _seat_everybody(activity, plan)
	_check(rules.let_down(plan).has("primo"), "Primo should be in the way")
	await _pause(1.2 if film else 0.1)
	_mark("party")
	await _hold_party(activity)
	var party: Dictionary = Run.made().party
	_check(party.landing.get("primo", "") == "punch" or not film, "Primo should land in the punch, not %s" % [party.landing])
	_check(party.upset.has("primo"), "Primo should be upset")
	_check(Scrapbook.count() >= 2, "the disasters should be in the scrapbook, not %d" % Scrapbook.count())
	await _press_main()
	await _until(func() -> bool: return game.part == &"run_feed", "the posts")


func _read_feed() -> void:
	var page := game.stage.activity as RunFeed
	await _until(func() -> bool: return page._phone.cards.size() > 10, "ten posts")
	_check(page._feed.stars < 3, "that was not a perfect party")
	await _pause(2.5 if film else 0.3)
	var which := -1
	for i in page._abouts.size():
		if page._abouts[i].get("guest", "") == "primo":
			which = i
	_check(which >= 0, "somebody should mention Primo")
	if film:
		for i in page._phone.cards.size():
			await _show_post(page._phone, i)
			await _pause(2.6 if page._phone.cards[i] is Clip else 1.2)
	await _show_post(page._phone, which)
	await _pause(1.2 if film else 0.1)
	await _touch_post(page._phone, which)
	await _until(func() -> bool: return game.part == &"run_plan", "the plan again")


func _mend_it() -> void:
	var activity := game.stage.activity as RunPlan
	await _pause(2.5 if film else 1.0)
	_check(activity.plan.size() == 7, "everybody should still be where they were")
	# The same plan again goes wrong again, and this time it can be rewound.
	_check(Scrapbook.page(&"punch_primo") != null or Party.settings.calm, "Primo in the punch should be in the scrapbook: %s" % [Scrapbook.photos().keys()])
	var before := activity.plan.duplicate()
	var kept := JSON.stringify(Run.made().party)
	await _press_main()
	await _until(activity.can_rewind, "something to go wrong", 60.0)
	await _press_side()
	_check(activity._rewinding, "everything should be flying back")
	await _until(func() -> bool: return activity.state == Placement.State.PLANNING, "the plan after rewinding", 20.0)
	_check(activity.plan == before and not game.watching, "everybody should be back where they were")
	_check(JSON.stringify(Run.made().party) == kept, "a party nobody finished shouldn't be posted about")
	_check(activity._thinker == &"primo", "Primo should say what he wants, not %s" % activity._thinker)
	await _pause(1.5 if film else 0.5)
	await _seat_everybody(activity, activity._hall().answer(activity.plan)[0])
	await _pause(1.2 if film else 0.1)
	_mark("party2")
	await _hold_party(activity)
	await _press_main()
	await _until(func() -> bool: return game.part == &"run_feed", "the good posts")
	_mark("feed2")
	var page := game.stage.activity as RunFeed
	await _until(func() -> bool: return page._phone.cards.size() > 10, "ten posts")
	_check(page._feed.stars == 3, "everybody should be happy, but %s" % [Run.made().party.upset])
	await _pause(2.5 if film else 0.1)
	if film:
		for i in page._phone.cards.size():
			await _show_post(page._phone, i)
			await _pause(2.6 if page._phone.cards[i] is Clip else 1.2)


## Straight there with the directions, the way somebody who can see would go.
func _walk(activity: Placement, to: Vector3) -> void:
	if get_viewport().gui_get_focus_owner() != game.stage:
		await _to_stage()
	var goal: Vector2 = game.stage.to_screen(Vector3(to.x, 0, to.z))
	var been := {}
	for i in 30:
		var here: Vector2 = game.stage.to_screen(Vector3(activity._stops[activity._at].x, 0, activity._stops[activity._at].y))
		var gap: Vector2 = goal - here
		if gap.length() < 24.0 or been.get(activity._at, 0) > 1:
			return
		been[activity._at] = been.get(activity._at, 0) + 1
		var sideways := absf(gap.x) > absf(gap.y) if been[activity._at] == 1 else absf(gap.x) <= absf(gap.y)
		await _act((&"right" if gap.x > 0 else &"left") if sideways else (&"down" if gap.y > 0 else &"up"))
		await _pause(0.12)
