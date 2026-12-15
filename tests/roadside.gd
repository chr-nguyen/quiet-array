extends "res://tests/truck.gd"

func walk_to(target: Vector2) -> bool:
	for i in range(600):
		var offset := target-Vector2(player.position.x,player.position.z)
		if offset.length() < 0.2:
			player.test_direction = Vector2.ZERO
			return true
		player.test_direction = offset.normalized()
		await physics_frame
	print("Path blocked at ",player.position," toward ",target)
	return false

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	truck = game.truck
	player = game.player
	player.test_mode = true
	truck.test_mode = true
	await frames(30)
	player.position = truck.to_global(Vector3(1.35,0.05,-0.5))
	check(truck.enter(player),"enter truck for roadside route checks")
	for index in [0,1,3]:
		var route: Dictionary = game.hills.roadside.routes[index]
		var points: PackedVector3Array = route.points
		var heading := points[1]-points[0]
		await reset_at(points[0]+Vector3.UP*0.2,atan2(-heading.x,-heading.z))
		var accessible := await drive_to(Vector2(points[1].x,points[1].z),450)
		if index != 3:
			accessible = await drive_to(Vector2(points[2].x,points[2].z),450) and accessible
		await stop()
		check(accessible and truck.is_on_floor(),route.label+" is reachable from the street in the kei truck")
		# Back out along the route: the truck must not snag on the pavement seam.
		truck.test_brake = false
		truck.test_steer = 0
		truck.test_throttle = -1
		var before := truck.position
		await frames(110)
		check(truck.position.distance_to(before)>3 and truck.is_on_floor(),route.label+" allows reversing")
		await stop()
	# The footpath must work in both directions, including its steeper creek-bank section.
	truck.try_exit()
	player.rotation = Vector3.ZERO
	var path: PackedVector3Array = game.hills.roadside.routes[2].points
	player.position = path[0]+Vector3.UP*0.2
	player.velocity = Vector3.ZERO
	await frames(30)
	var walkable := true
	for p in path:
		walkable = await walk_to(Vector2(p.x,p.z)) and walkable
	for i in range(path.size()-1,-1,-1):
		walkable = await walk_to(Vector2(path[i].x,path[i].z)) and walkable
	check(walkable,"creek footpath can be walked down and back up")
	print("ROADSIDE_RESULT: %d failures" % failures)
	player.set_physics_process(false)
	truck.set_physics_process(false)
	game.set_process(false)
	game._stop_capture_audio(game)
	OS.delay_msec(100)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures == 0 else 1)
