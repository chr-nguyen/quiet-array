extends SceneTree
var failures := 0
var game: Node3D
var player: CharacterBody3D
func _initialize() -> void:
	_run.call_deferred()
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1
func walk_to(target: Vector2, limit: int = 500) -> bool:
	for i in range(limit):
		var offset := target - Vector2(player.position.x, player.position.z)
		if offset.length() < 0.15:
			player.test_direction = Vector2.ZERO
			return true
		player.test_direction = offset.normalized()
		await physics_frame
	player.test_direction = Vector2.ZERO
	print("Blocked at ", player.position, " heading to ", target)
	return false
func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	player = game.player
	player.test_mode = true
	player.rotation = Vector3.ZERO
	player.position = Vector3(15, 0.2, 25)
	await frames(30)
	var road_ok := await walk_to(Vector2(43,25), 700)
	for point in game.hills.lane:
		if point.z < -62:
			break
		if not await walk_to(Vector2(point.x, point.z), 100):
			road_ok = false
			break
	for point in game.hills.driveway:
		road_ok = await walk_to(Vector2(point.x,point.z),100) and road_ok
	check(road_ok and player.position.y > 5.7, "walk from station along street and separate house driveway")
	check(await walk_to(Vector2(118,-73)), "enter open one-car garage from apron")
	await frames(15)
	check(player.is_on_floor() and player.position.y < 6.2, "garage slab supports player")
	await walk_to(Vector2(118,-70))
	await walk_to(Vector2(115,-70.6))
	check(await walk_to(Vector2(115,-76.85)), "climb exterior stairs without jumping")
	await frames(20)
	check(player.position.y > 8.9 and player.is_on_floor(), "stair landing supports player upstairs")
	check(await walk_to(Vector2(116.7,-76.85)), "cross landing to studio entrance")
	check(await walk_to(Vector2(117.4,-76.85)) and player.position.y > 8.9, "walk through studio doorway")
	await walk_to(Vector2(120.05,-76.5))
	check(await walk_to(Vector2(120.05,-78.2)) and player.position.y > 8.9, "enter separated toilet and shower room")
	await walk_to(Vector2(120.05,-76.5))
	await walk_to(Vector2(117.4,-76.85))
	await walk_to(Vector2(116.7,-76.85))
	await walk_to(Vector2(115,-76.85))
	check(await walk_to(Vector2(115,-70.6)), "descend stairs back to driveway")
	check(player.position.y < 6.3, "return to ground elevation")
	print("HILLS_RESULT: %d failures" % failures)
	player.set_physics_process(false)
	game.set_process(false)
	game._stop_capture_audio(game)
	# Fixed-FPS traversal outruns the audio thread; drain stop commands.
	OS.delay_msec(100)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures == 0 else 1)
