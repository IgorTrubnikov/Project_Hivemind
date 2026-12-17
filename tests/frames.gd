extends SceneTree
# Capture fixed poses in the actual viewport for side-by-side lighting reviews.
# godot --script tests/frames.gd -- /tmp/frames battle nurse choir title refuge
const Arena := preload("res://arena.gd")
var game: Arena

func _initialize():
	go.call_deferred()

func go():
	var args := OS.get_cmdline_user_args()
	if args.size()<2 or DisplayServer.get_name()=="headless":
		printerr("Expected a graphical display, destination and one or more scene names")
		quit(1)
		return
	var folder := args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	game = Arena.new()
	root.add_child(game)
	game.set_process(false)
	game.campaign.enabled = false
	game.audio.muted = true
	game.shake_enabled = false
	game.clock = 4.2
	Input.warp_mouse(root.get_final_transform()*Vector2(830,406))
	for name in args.slice(1):
		seed(20)
		game.shard_rng.seed = 77
		game.start()
		game.invuln = 0
		match name:
			"title": game.mode = Arena.Mode.TITLE
			"refuge": game.mode = Arena.Mode.HUB
			"shop": game.mode = Arena.Mode.SHOP
			"archive": game.mode = Arena.Mode.ARCHIVE
			"armory": game.mode = Arena.Mode.ARMORY
			"cocoon": game.mode = Arena.Mode.COCOON
			"cards":
				game.level = 2
				game.choices = game.rig.hand(game)
				game.mode = Arena.Mode.PICK
			"choir":
				game.enter_temple(0)
				game.chapter_clock = 120
				for i in 150:
					game.tick(.01,Vector2.ZERO,Vector2(800,400),false)
			"nurse":
				game.pick(0)
				game.pick(4)
				game.pick(10)
				game.pick(11)
				game.elapsed = 181
				game.direct_encounter(.01)
				game.nurse.pos = Vector2(950,370)
				game.nurse.cooldown = 0.0
				game.energy = 100
				game.pos = Vector2(457,439)
				for i in 9:
					game.spawn(Arena.Kind.CRAWLER)
				for i in 112:
					game.tick(.01,Vector2.ZERO,Vector2(937,340),true)
				game.mode = Arena.Mode.LIVE
			_:
				game.enemies.clear()
				var roster := [0,0,3,1,0,0,1,0,0,5]
				var points := [Vector2(285,290),Vector2(781,249),Vector2(1012,365),Vector2(404,429),Vector2(540,174),Vector2(333,308),Vector2(897,482),Vector2(802,194),Vector2(640,502),Vector2(182,509)]
				for i in roster.size():
					game.spawn(roster[i],i==6)
					game.enemies.back().pos = points[i]
					game.enemies.back().face = points[i].direction_to(game.pos)
				game.elapsed = 8.4
				for i in 19:
					game.tick(.01,Vector2.RIGHT,Vector2(978,342),true)
				game.mode = Arena.Mode.PAUSE if name=="pause" else Arena.Mode.LIVE
		if name in ["title","refuge","shop"]:
			for step in 44:
				game.stage.shrine.animate(game,.03)
		for i in 3:
			game._process(0)
			await RenderingServer.frame_post_draw
		if name=="battle":
			for point in [Arena.CENTER,Arena.FIELD.position,Arena.FIELD.end]:
				if game.stage.ground(game.stage.screen(point)).distance_to(point)>.05:
					push_error("Aim and ground projection disagree")
					quit(1)
					return
		var path := folder.path_join(name+".png")
		if root.get_texture().get_image().save_png(path)!=OK:
			quit(1)
			return
		print(path)
	quit()
