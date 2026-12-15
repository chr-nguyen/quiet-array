extends SceneTree
var game: Node3D
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func aim(at: Vector3) -> void:
	game.player.camera.look_at(at)
	game.player.pitch = game.player.camera.rotation.x
func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.world_state.enabled = false
	var p = game.player
	p.test_mode = true
	p.position = Vector3(115,9.08,-78.35)
	for i in range(180):
		await physics_frame
	aim(Vector3(115.43,10.4,-78.35))
	check(p.posture.mount(),"Ladder must mount from extended landing")
	var mounted: Vector3 = p.position
	p.capture_mouse(false)
	p.posture.test_climb = 1
	for i in range(10):
		await physics_frame
	check(p.position.distance_to(mounted)<.01,"Menu must stop ladder movement")
	p.capture_mouse(true)
	p.posture.test_climb = 1
	for i in range(150):
		await physics_frame
	check(not p.posture.active() and p.position.y > 11.9,"Ladder must deliver player to roof")
	var chair: Node3D
	for item in get_nodes_in_group("physical_props"):
		if item.persistent_id == "home_roof_chair_0":
			chair = item
	p.position = Vector3(118.3,12,-75.1)
	for i in range(20):
		await physics_frame
	aim(chair.get_node("SeatSpot").global_position)
	check(p.posture.sit(),"Roof chair must be sittable by ray selection")
	var seated: Vector3 = p.position
	p.test_direction = Vector2(1,1)
	for i in range(20):
		await physics_frame
	check(p.position.distance_to(seated)<.02,"Walking must not move a seated player")
	check(not p.grabber.try_grab(),"Seated player must not pick up occupied furniture")
	check(not game.truck.enter(p),"Seating and driving must not overlap")
	check(not game.world_state.save_world(false),"Saving must not persist an invalid seated capsule")
	var blocker := StaticBody3D.new()
	game.add_child(blocker)
	blocker.global_position = chair.global_position
	var obstacle := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4,3,4)
	obstacle.shape = shape
	blocker.add_child(obstacle)
	for i in range(2):
		await physics_frame
	check(not p.posture.stand(),"Blocked exits must keep player safely seated")
	blocker.queue_free()
	for i in range(2):
		await physics_frame
	check(p.posture.stand(),"Chair must provide a clear supported stand-up position")
	check(not chair.freeze,"Standing must restore movable chair physics")
	p.test_direction = Vector2.ZERO
	check(p.collision_layer == 4 and p.collision_mask == 3,"Standing must restore collisions")
	p.position = Vector3(118,12,-73)
	chair.freeze = true
	chair.position += Vector3(-.15,0,.2)
	chair.rotate_y(PI/2)
	for i in range(30):
		await physics_frame
	var spot: Marker3D = chair.get_node("SeatSpot")
	p.position = spot.global_position-spot.global_basis.z*.95
	p.position.y = 12
	for i in range(10):
		await physics_frame
	aim(spot.global_position)
	p.grabber.held_item = chair
	check(not p.posture.sit(),"Carried objects must prevent sitting")
	p.grabber.held_item = null
	check(p.posture.sit(),"Moved and rotated chairs must retain sitting interaction")
	check(p.posture.stand(),"Moved chairs must still provide safe stand-up exits")
	check(chair.freeze,"Standing must preserve a previously frozen chair")
	chair.freeze = false
	p.position = Vector3(116.35,12,-78.35)
	for i in range(10):
		await physics_frame
	aim(Vector3(115.43,12.7,-78.35))
	check(p.posture.mount(),"Ladder must mount from roof")
	p.posture.test_climb = -1
	for i in range(150):
		await physics_frame
	check(not p.posture.active() and p.position.y < 9.2 and p.position.y > 8.9,"Ladder must return player to landing")
	print("ROOF_LOUNGE_OK" if failures == 0 else "ROOF_LOUNGE_FAILED: %d"%failures)
	game._stop_capture_audio(game)
	game.queue_free()
	await process_frame
	await process_frame
	quit(failures)
