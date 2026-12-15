extends SceneTree
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+message)
	if not ok:
		failures += 1
func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var player = game.player
	player.test_mode = true
	player.rotation = Vector3.ZERO
	for approach in [Vector3(143,2.2,-120), Vector3(-105,0.2,25), Vector3(187,2.2,-120)]:
		player.position = approach
		player.velocity = Vector3.ZERO
		player.test_direction = Vector2.ZERO
		await frames(20)
		player.test_direction = Vector2(1 if approach.x == 143 else -1,0)
		await frames(110)
		player.test_direction = Vector2.ZERO
		if approach.x == 143:
			check(player.position.x > 145 and player.position.x < 146 and player.town_refusal, "walking also respects the closed town route without a gate")
		elif approach.x < 0:
			check(player.position.x < -108 and player.position.x > -109, "tunnel remains closed")
		else:
			check(player.position.x < 185 and player.position.x > 184, "bridge cannot be entered from its far end")
	player.position = Vector3(119.80,9.1,-73)
	player.velocity = Vector3.ZERO
	player.test_direction = Vector2(0,1)
	await frames(80)
	player.test_direction = Vector2.ZERO
	check(player.position.z < -72.3 and player.position.y > 8.9, "upstairs front is a solid window, not an entry")
	var river_x: float = preload("res://scripts/road_landmarks.gd").river_x(50)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(river_x,20,50),Vector3(river_x,-10,50),1)
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty() and hit.position.y < -3.5, "riverbed is carved below the water surface")
	print("LANDMARK_RESULT: %d failures" % failures)
	player.set_physics_process(false)
	game.truck.set_physics_process(false)
	game.set_process(false)
	game._stop_capture_audio(game)
	OS.delay_msec(100)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures == 0 else 1)
