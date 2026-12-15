extends SceneTree
## ./run.sh --audio-driver Dummy --script res://tools/capture_fixes.gd -- --capture-fixes
var game: Node3D
var camera: Camera3D

func _initialize() -> void:
	_run.call_deferred()

func shot(title: String, eye: Vector3, target: Vector3) -> void:
	camera.global_position = eye
	camera.look_at(target)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/"+title+".png")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.world_state.enabled = false
	game.player.test_mode = true
	game.player.position = Vector3(0,0.15,12)
	game.player.capture_mouse(false)
	game.pause_panel.get_parent().visible = false
	camera = Camera3D.new()
	camera.fov = 65
	game.add_child(camera)
	camera.make_current()
	DirAccess.make_dir_recursive_absolute("res://artifacts")
	await create_timer(1).timeout
	for leaf in get_nodes_in_group("usable_doors"):
		if leaf.persistent_id == "cooler_0_-1":
			leaf.target_open = true
	await create_timer(1.4).timeout
	await shot("fixes-cooler-open",Vector3(-3.8,1.65,-7.8),Vector3(-3.5,1.35,-9.9))
	await shot("fixes-street-junction",Vector3(87,12,-54),Vector3(97,5.7,-64))
	for leaf in game.truck.cab_doors:
		leaf.target_open = true
	await create_timer(1.4).timeout
	await shot("fixes-truck-doors",game.truck.to_global(Vector3(3,2.3,-3.8)),game.truck.to_global(Vector3(0,1,-0.7)))
	game._stop_capture_audio(game)
	await create_timer(0.2).timeout
	print("FIXES_CAPTURE_OK")
	quit()
