extends SceneTree
## ./run.sh --audio-driver Dummy --script res://tools/capture_home.gd -- --capture-home
var game: Node3D
var camera: Camera3D

func _initialize() -> void:
	_run.call_deferred()

func shot(title: String, eye: Vector3, target: Vector3, fov: float = 68) -> void:
	camera.fov = fov
	camera.global_position = Vector3(118,6,-76)+eye
	camera.look_at(Vector3(118,6,-76)+target)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/"+title+".png")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.world_state.enabled = false
	game.player.test_mode = true
	game.player.position = Vector3(118,9.1,-76)
	game.player.capture_mouse(false)
	game.pause_panel.get_parent().visible = false
	camera = Camera3D.new()
	game.add_child(camera)
	camera.make_current()
	DirAccess.make_dir_recursive_absolute("res://artifacts")
	await create_timer(3).timeout
	await shot("home-roof-lounge",Vector3(-5.8,9.2,6.6),Vector3(.8,6.55,0),70)
	await shot("home-roof-ladder",Vector3(-5.4,5.3,-.4),Vector3(-2.55,4.8,-2.25),78)
	await shot("home-neon-studio",Vector3(1.7,4.75,3.55),Vector3(0.65,4.15,-0.35),86)
	await shot("home-neon-window",Vector3(-0.4,4.65,-0.65),Vector3(0.8,4.05,2.8),80)
	await shot("home-neon-collection",Vector3(0.2,4.60,1.75),Vector3(-1.88,4.20,.6),70)
	await shot("home-otaku-desk",Vector3(1.2,4.7,1.1),Vector3(3.25,4.05,1.85),65)
	await shot("home-neon-bed",Vector3(1.95,4.65,1.15),Vector3(0.40,3.94,3.10),72)
	await shot("home-rear-kitchen",Vector3(-0.15,4.60,0.55),Vector3(-0.48,4.12,-3.3),70)
	await shot("home-rear-bathroom",Vector3(2.08,4.65,-2.00),Vector3(2.30,4.0,-3.4),86)
	await shot("home-garage-storage",Vector3(0.35,1.70,3.15),Vector3(2.35,1.24,-0.65),75)
	await shot("home-plumbing",Vector3(1.8,1.70,-1.30),Vector3(2.0,1.85,-3.80),78)
	await shot("home-widened-exterior",Vector3(8.0,5.0,13.0),Vector3(0.8,3.0,0),65)
	game._stop_capture_audio(game)
	await create_timer(0.2).timeout
	print("HOME_CAPTURE_OK")
	quit()
