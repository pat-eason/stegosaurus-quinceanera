extends Node
## Takes screenshots of the game. Run with:
## godot --path . --resolution 1280x720 res://tools/shots.tscn -- --no-save --out=<folder> --open=dress [steps...]
## Each step is an action name to press (such as confirm), "shot:name", "plan:piece=column,row;…", or
## "wait:seconds". --pad=xbox, playstation or nintendo shows that pad's prompts.
## --puzzle=3 opens that puzzle.

var _game: Game


func _ready() -> void:
	var out := "."
	var steps: Array[String] = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument.begins_with("--pad="):
			var family: Controls.Family = {"xbox": Controls.Family.XBOX, "playstation": Controls.Family.PLAYSTATION,
				"nintendo": Controls.Family.NINTENDO, "keys": Controls.Family.KEYS}[argument.trim_prefix("--pad=")]
			Controls.family = family
			if family != Controls.Family.KEYS:
				Party.settings.prompts = family
		elif argument.begins_with("--puzzle="):
			Party.made.puzzle = int(argument.trim_prefix("--puzzle="))
		elif not argument.begins_with("--"):
			steps.append(argument)
	DirAccess.make_dir_recursive_absolute(out)
	_game = load("res://scenes/game.tscn").instantiate()
	add_child(_game)
	await get_tree().create_timer(1.6).timeout
	for step in steps:
		if step.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, step.trim_prefix("shot:")])
		elif step.begins_with("wait:"):
			await get_tree().create_timer(float(step.trim_prefix("wait:"))).timeout
		elif step.begins_with("plan:"): # plan:primo=2,3;flowers=3,3 as column,row
			var plan := {}
			for pair in step.trim_prefix("plan:").split(";"):
				var cell := pair.get_slice("=", 1).split(",")
				plan[StringName(pair.get_slice("=", 0))] = Vector2i(int(cell[0]), int(cell[1]))
			_game.stage.activity.plan = plan
			_game.stage.activity._arrange()
		else:
			Controls.acted.emit(StringName(step))
			await get_tree().create_timer(0.12).timeout
	get_tree().quit()
