extends SceneTree
## Exercise doors, terrain steps, jumping, stock access and axial steering in physics.
var failures: Array[String] = []
var game: Node3D
var player: CharacterBody3D

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok:
		failures.append(description)

func aim(at: Vector3) -> void:
	var direction: Vector3 = at-player.camera.global_position
	player.rotation.y = atan2(-direction.x,-direction.z)
	player.pitch = atan2(direction.y,Vector2(direction.x,direction.z).length())
	player.camera.rotation.x = player.pitch

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	player = game.player
	player.test_mode = true
	await frames(100)
	var leaves := get_nodes_in_group("usable_doors")
	check(leaves.size() == 15,"all room, garage, cooler, appliance, shed and truck doors are interactive")
	for leaf in leaves:
		leaf.target_open = false
	await frames(110)
	for leaf in leaves:
		check(leaf.openness < 0.01,"door closes: "+leaf.persistent_id+" (%.3f %s)" % [leaf.openness,leaf.blocked_by])
	for leaf in leaves:
		leaf.target_open = true
	await frames(110)
	for leaf in leaves:
		check(leaf.openness > 0.99,"door opens: "+leaf.persistent_id+" (%.3f %s)" % [leaf.openness,leaf.blocked_by])
	var staff: AnimatableBody3D
	var cooler: AnimatableBody3D
	for leaf in leaves:
		if leaf.persistent_id == "staff_door":
			staff = leaf
		if leaf.persistent_id == "cooler_0_-1":
			cooler = leaf
	# A physical obstacle must stop the real door, then allow it to resume.
	var obstacle_at: Vector3 = (staff.pose(0.5)*staff.collider.transform).origin
	var obstacle: MeshInstance3D = game._box("Door obstruction test",Vector3(0.3,0.4,0.3),obstacle_at,"red")
	staff.target_open = false
	await frames(110)
	check(staff.blocked and staff.openness > 0.1,"closing door stops against an obstacle")
	obstacle.free()
	await frames(110)
	check(staff.openness < 0.01,"door resumes after obstruction is removed")
	staff.target_open = true
	# Closed glass must intercept the same ray used to pick up stock.
	for leaf in leaves:
		if leaf.persistent_id.begins_with("cooler_"):
			leaf.target_open = false
	await frames(110)
	player.position = Vector3(-3.93,0.15,-8.25)
	player.velocity = Vector3.ZERO
	await frames(20)
	var bottle: PickupItem
	for item in get_nodes_in_group("physical_props"):
		if item.persistent_id.begins_with("drink_") and item.home_transform.origin.distance_to(Vector3(-3.93,1.81,-9.83)) < 0.1:
			bottle = item
	check(is_instance_valid(bottle),"physical top-shelf drink exists")
	if is_instance_valid(bottle):
		check(bottle.global_position.distance_to(bottle.home_transform.origin) < 0.04,"drinks remain supported on cooler shelves")
		aim(bottle.global_position)
		await frames(2)
		check(player.grabber.focused_door == cooler and not player.grabber.try_grab(),"closed glass blocks bottle selection and offers door control")
		player.grabber.queued_interact = true
		await frames(110)
		check(cooler.openness > 0.99,"E slides the aimed cooler panel open")
		aim(bottle.global_position)
		check(player.grabber.try_grab(),"open panel exposes the bottle to pickup")
		player.grabber.hold_distance = 0.85
		await frames(90)
		check(bottle.position.z > -9.2,"bottle physically clears the open cooler")
		player.grabber.drop()
	# Full-capsule step sweeps must cross curbs but preserve walls.
	player.position = Vector3(-10,0.15,12)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	var curb: MeshInstance3D = game._box("Step fixture",Vector3(3,0.22,1.5),Vector3(-10,0.15,9),"concrete")
	await frames(20)
	player.test_direction = Vector2(0,-1)
	await frames(90)
	player.test_direction = Vector2.ZERO
	check(player.position.z < 8,"walking steps over a 22 cm terrain lip: "+str(player.position))
	curb.free()
	player.position = Vector3(-10,0.15,12)
	player.velocity = Vector3.ZERO
	await frames(20)
	var ground: float = player.position.y
	player.request_jump()
	await frames(16)
	var height: float = player.position.y-ground
	check(height > 0.8 and not player.is_on_floor(),"Space launches a grounded jump")
	player.request_jump()
	await frames(8)
	check(player.velocity.y < 0,"pressing jump in midair does not launch again")
	await frames(45)
	check(player.is_on_floor() and absf(player.position.y-ground) < 0.03,"jump lands back on supported ground")
	var wall: MeshInstance3D = game._box("Wall fixture",Vector3(3,2,0.2),Vector3(-10,1.04,10),"concrete")
	player.test_direction = Vector2(0,-1)
	await frames(65)
	player.test_direction = Vector2.ZERO
	check(player.position.z > 10.3,"step assistance cannot climb a full wall")
	wall.free()
	# Steering rotates within the rim plane, keeping its tilted axle stationary.
	var wheel: Node3D = game.truck.steering_wheel
	var axle := wheel.global_basis.y
	var spoke := wheel.global_basis.x
	wheel.rotation.y = 2.4
	check(wheel.global_basis.y.distance_to(axle)<0.0001 and wheel.global_basis.x.distance_to(spoke)>1,"steering wheel turns about its fixed column axis")
	# Side-road mesh triangles cannot cover any part of the public asphalt.
	var overlap := false
	for route in game.hills.roadside.routes:
		var mesh: MeshInstance3D = game.get_node(NodePath(route.label))
		var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,vertices.size(),3):
			var center := (vertices[i]+vertices[i+1]+vertices[i+2])/3
			if Geometry2D.is_point_in_polygon(Vector2(center.x,center.z),game.hills.street_outline):
				overlap = true
	check(not overlap,"side-road surfaces leave main asphalt uninterrupted")
	game._stop_capture_audio(game)
	await create_timer(0.2).timeout
	print("WORLD_FIXES_RESULT: %d failures" % failures.size())
	quit(1 if not failures.is_empty() else 0)
