extends Node
## Takes screenshots of the game. Run with:
## godot --path . --resolution 1280x720 res://tools/shots.tscn -- --no-save --out=<folder> --open=dress [steps...]
## Each step is an action name to press (such as confirm), "shot:name", "plan:piece=column,row;…",
## "sweep:x,y,x,y", "put:decoration=x,y", "clean", or
## "wait:seconds". --pad=xbox, playstation, ps4 or nintendo shows that pad's prompts.
## --puzzle=3 opens that puzzle. --set=calm flips a setting.

var _game: Game


var _hidden := 0


## macOS stops drawing a window that is covered up, which would freeze a film.
func _process(_delta: float) -> void:
	if DisplayServer.get_name() != "headless" and not DisplayServer.window_can_draw():
		_hidden += 1
		RenderingServer.force_draw(false)


func _exit_tree() -> void:
	if _hidden:
		print("Drew %d frames while the window was covered." % _hidden)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var out := "."
	var steps: Array[String] = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument.begins_with("--pad="):
			var family: Controls.Family = {"xbox": Controls.Family.XBOX, "playstation": Controls.Family.PLAYSTATION,
				"ps4": Controls.Family.PLAYSTATION, "nintendo": Controls.Family.NINTENDO, "keys": Controls.Family.KEYS}[argument.trim_prefix("--pad=")]
			Controls.family = family
			Controls.classic = argument.ends_with("ps4")
			Controls.set_process_input(false) # A bump of the real mouse would change it back.
			if family != Controls.Family.KEYS:
				Party.settings.prompts = family
		elif argument.begins_with("--set="): # --set=calm or --set=tilt flips a setting.
			var key := argument.trim_prefix("--set=")
			Party.settings[key] = not Party.settings[key]
		elif argument == "--old-props": # The props as they were, built from parts.
			Plush.old_ones = true
		elif argument.begins_with("--puzzle="):
			Party.made.puzzle = int(argument.trim_prefix("--puzzle="))
		elif not argument.begins_with("--"):
			steps.append(argument)
	DirAccess.make_dir_recursive_absolute(out)
	_game = load("res://scenes/game.tscn").instantiate()
	_game.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_game)
	await get_tree().create_timer(1.6).timeout
	for step in steps:
		if step.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, step.trim_prefix("shot:")])
		elif step.begins_with("pair:"): # pair:name, the same moment with all its UI and with none
			await _pair("%s/%s" % [out, step.trim_prefix("pair:")])
		elif step.begins_with("wish:"): # Somebody floats what they want.
			_game.stage.activity._think(StringName(step.trim_prefix("wish:")), 30.0)
		elif step == "hand": # The hand rests in the middle of the room.
			_game.stage.activity._hand = _game.stage.size * Vector2(0.5, 0.5)
		elif step == "quiet":
			_game.quiet()
		elif step.begins_with("fabric:"): # Takes one in hand, over a spot in the room.
			_game.stage.activity._unpack(step)
			_game.stage.activity._hand = _game.stage.to_screen(Vector3(-1.5, 0, 2.5))
			_game.stage.activity.changed.emit()
		elif step.begins_with("drawer:"): # drawer:1, the second drawer while decorating
			_game.stage.activity._box_of().open_tab(int(step.trim_prefix("drawer:")))
			_game.stage.activity.changed.emit()
		elif step.begins_with("go:"): # go:run_plan, with everything made so far
			_game.go(StringName(step.trim_prefix("go:")))
		elif step.begins_with("wait:"):
			await get_tree().create_timer(float(step.trim_prefix("wait:"))).timeout
		elif step.begins_with("plan:"): # plan:primo=2,3;flowers=3,3 as column,row
			var plan := {}
			for pair in step.trim_prefix("plan:").split(";"):
				var cell := pair.get_slice("=", 1).split(",")
				plan[StringName(pair.get_slice("=", 0))] = Vector2i(int(cell[0]), int(cell[1]))
			_game.stage.activity.plan = plan
			_game.stage.activity._arrange()
		elif step.begins_with("sweep:"): # sweep:200,400,700,500 in pixels
			var at := step.trim_prefix("sweep:").split_floats(",")
			_game.stage.activity.press(Vector2(at[0], at[1]))
			for i in 12:
				_game.stage.activity.drag(Vector2(at[0], at[1]).lerp(Vector2(at[2], at[3]), (i + 1) / 12.0))
				await get_tree().process_frame
		elif step.begins_with("ask:"): # ask:5, the sixth thing anybody says in the interviews
			_game.stage.activity._at = int(step.trim_prefix("ask:"))
			_game.stage.activity._show()
		elif step.begins_with("pick:"): # pick:dress=gown, as answered in the interviews
			Run.choose(step.trim_prefix("pick:").get_slice("=", 0), step.get_slice("=", 1))
		elif step.begins_with("tool:"): # tool:3, the fourth on the rack
			_game.stage.activity.use_tool(int(step.trim_prefix("tool:")))
			await get_tree().create_timer(0.8).timeout
		elif step.begins_with("work"): # work, or work:40 strokes
			await _work(_game.stage.activity, int(step.trim_prefix("work:")) if ":" in step else 999)
		elif step.begins_with("look:"): # look:2.4,-20,1.5,0,-2 closer this many times, turned, onto a point
			var to := step.trim_prefix("look:").split_floats(",")
			var explore: Explore = _game.stage.explore
			explore.home()
			explore._near = to[0]
			explore._turn = to[1]
			explore._off = Vector3(to[2], to[3], to[4]) - explore._resting()
		elif step.begins_with("stroke:"): # stroke:1.5,0.9,-2.5,2,0,0 from one point in the room to another, as a mouse
			var to := step.trim_prefix("stroke:").split_floats(",")
			for i in 31:
				_game.stage.hand = _game.stage.to_screen(Vector3(to[0], to[1], to[2]).lerp(Vector3(to[3], to[4], to[5]), i / 30.0))
				await get_tree().process_frame
		elif step == "list": # What's left to do, while decorating.
			_game.stage.activity.open_list()
		elif step.begins_with("bubble:"): # bubble:vase, what can be done with the first one
			for thing: Dictionary in _game.stage.activity.things:
				if thing.kind == step.trim_prefix("bubble:"):
					_game.stage.activity._open_bubble(thing.id)
					break
		elif step.begins_with("down:"): # down:confirm, held until up:confirm
			Controls.down[StringName(step.trim_prefix("down:"))] = true
			Controls.acted.emit(StringName(step.trim_prefix("down:")))
		elif step.begins_with("up:"):
			Controls.down.erase(StringName(step.trim_prefix("up:")))
		elif step == "sink": # The main button, under a finger.
			_game._main._down = true
			Controls.down[&"main"] = true
			_game._main.sink = _game._main.lift - 1.0
		elif step.begins_with("clean:"): # clean:2, the first two jobs done
			for i in int(step.trim_prefix("clean:")):
				_game.stage.activity.chores[i].complete()
			_game.stage.activity._show_rack()
		elif step == "clean": # Every job in the hall, done.
			for chore: Chore in _game.stage.activity.chores:
				chore.complete()
			_game.stage.activity._show_rack()
		elif step.begins_with("put:"): # put:vase=400,300 in pixels
			var kind := step.trim_prefix("put:").get_slice("=", 0)
			var to := step.get_slice("=", 1).split_floats(",")
			_game.stage.activity._pull(kind, Vector2(to[0], to[1]))
			_game.stage.activity._put_down()
		else:
			Controls.acted.emit(StringName(step))
			await get_tree().create_timer(0.12).timeout
	get_tree().quit()


## Everything stands still and nothing is laid out again, so the two line up.
func _pair(path: String) -> void:
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + "-ui.png")
	var faded := {}
	for holder: Node in [_game, _game.stage]:
		for child in holder.get_children():
			if child is CanvasItem and child != _game.stage and child != _game._quilt:
				faded[child] = child.modulate
				child.modulate = Color.TRANSPARENT
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + "-bare.png")
	for child: CanvasItem in faded:
		child.modulate = faded[child]
	get_tree().paused = false


## Carries on with the job in hand for this many strokes.
func _work(hall: FixUp, strokes: int) -> void:
	var chore := hall.chore()
	while strokes > 0 and not chore.done():
		var way := chore.next_stroke()
		await get_tree().process_frame
		if way.is_empty():
			continue
		strokes -= 1
		for i in 9:
			var at := hall.stage().to_screen((way[0] as Vector3).lerp(way[1], i / 8.0))
			hall._stroke(at)
			await get_tree().process_frame
		if strokes % 3 == 0:
			hall._last = Vector2.INF
			chore.lift()
