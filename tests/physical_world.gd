extends SceneTree
## End-to-end furniture, light occlusion, container and restart persistence checks.
var failures := 0
var game: Node3D
var player: CharacterBody3D
var grabber: Node
var path := "/tmp/quiet-array-world-test-%d.json" % OS.get_process_id()

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func prop(id: String) -> PickupItem:
	for item in get_nodes_in_group("physical_props"):
		if item.persistent_id == id:
			return item
	return null

func aim(at: Vector3) -> void:
	var direction: Vector3 = at - player.camera.global_position
	player.rotation.y = atan2(-direction.x, -direction.z)
	player.pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())
	player.camera.rotation.x = player.pitch

func start_world() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	player = game.player
	player.test_mode = true
	grabber = player.grabber
	game.world_state.save_path = path
	await frames(90)

func _run() -> void:
	await start_world()
	var count := get_nodes_in_group("physical_props").size()
	check(count >= 110, "furniture, loose contents and shelf products share physical interaction")
	var sofa := prop("backroom_sofa")
	var chair := prop("office_chair")
	var bed := prop("home_bed")
	var crate := prop("backroom_crate")
	var lamp := prop("portable_work_light")
	check(sofa.mass > chair.mass and bed.heavy() and sofa.collision_shapes().size() > 4, "heavy furniture has mass and compound collision")
	var original := sofa.global_position
	await frames(240)
	check(sofa.global_position.distance_to(original) < 0.06, "sofa stays stable at rest")
	var contained := true
	for i in range(3):
		var local := crate.to_local(prop("crate_supplies_" + str(i)).global_position)
		contained = contained and absf(local.x) < 0.36 and absf(local.z) < 0.275 and local.y > -0.20
	check(contained, "open crate physically contains its three loose supplies")
	# A ray through the empty space above the crate floor does not hit a solid box.
	var opening := PhysicsRayQueryParameters3D.create(crate.global_position + Vector3(0, 1, 0), crate.global_position, 2, [prop("crate_supplies_0").get_rid(), prop("crate_supplies_1").get_rid(), prop("crate_supplies_2").get_rid()])
	check(game.get_world_3d().direct_space_state.intersect_ray(opening).is_empty(), "crate opening is an actual cavity")
	player.position = Vector3(3.65, 0.15, -13.6)
	await frames(10)
	aim(sofa.global_position + Vector3(0.65, 0.1, 0.35))
	check(grabber.try_grab() and grabber.held_item == sofa, "grab the sofa through the normal interaction ray")
	check(sofa.dragging and sofa.gravity_scale == 1 and not sofa.get_collision_exceptions().has(player), "heavy dragging retains gravity and player collision")
	var anchor := sofa.to_global(sofa.grab_local)
	# Exercise the actual body controller with a reachable lateral target.
	grabber.set_physics_process(false)
	sofa.hold_target = anchor + Vector3(0.35, 0, 0.5)
	await frames(100)
	check(sofa.global_position.distance_to(original) > 0.15 and sofa.global_position.y < original.y + 0.25, "sofa can be dragged without floating")
	sofa.dragging = false
	sofa.hold_target = sofa.to_global(sofa.grab_local) + Vector3.UP * 0.6
	await frames(100)
	check(sofa.global_position.y > original.y + 0.25, "bounded lifting assistance can lift heavy furniture")
	grabber.drop()
	grabber.set_physics_process(true)
	await frames(120)
	# Inspect an unobstructed evidence object with an isolated source.
	var tag := prop("maintenance_tag")
	tag.place_at(Transform3D(Basis.IDENTITY, Vector3(15, 0.2, 12)))
	player.position = Vector3(15, 0.15, 13.3)
	await frames(60)
	for light in get_nodes_in_group("investigation_lights"):
		light.visible = false
	aim(tag.global_position)
	check(not game.investigation.inspect(), "unlit evidence cannot be read")
	player.flashlight.visible = true
	check(game.investigation.inspect(), "flashlight illumination permits inspection")
	game.investigation.discovered = false
	var blocker := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 1.5, 0.1)
	collision.shape = box
	blocker.add_child(collision)
	blocker.position = Vector3(15, 0.8, 12.65)
	game.add_child(blocker)
	await frames(3)
	check(not game.investigation.illuminated(tag) and not game.investigation.inspect(), "opaque obstruction blocks both light and inspection")
	blocker.queue_free()
	await frames(3)
	player.flashlight.visible = false
	lamp.place_at(Transform3D(Basis.IDENTITY, Vector3(15, 0.6, 13)))
	await frames(1)
	# Freeze only the test fixture so the source position remains controlled.
	lamp.freeze = true
	lamp.global_position = Vector3(15, 0.6, 13)
	lamp.lamp.look_at(tag.global_position, Vector3.UP)
	lamp.lamp.visible = true
	check(game.investigation.inspect(), "a placed work light can reveal the same evidence")
	lamp.toggle_light()
	check(not game.investigation.illuminated(tag), "switching off the placed light removes illumination")
	lamp.freeze = false
	lamp.lamp.rotation = Vector3.ZERO
	# Move and rotate an actual chair through the shared controller.
	chair.place_at(Transform3D(Basis.IDENTITY, Vector3(17, 0.65, 14)))
	player.position = Vector3(17, 0.15, 15.4)
	await frames(90)
	aim(chair.global_position)
	check(grabber.try_grab() and grabber.held_item == chair, "chair is liftable using the shelf-item controls")
	aim(player.camera.global_position + Vector3(0, 0, -2))
	grabber.hold_distance = 1.3
	await frames(90)
	grabber.rotate_held(Vector2(20, 70))
	await frames(90)
	check(absf(chair.global_basis.y.dot(Vector3.UP)) < 0.97, "free rotation tilts the held furniture")
	check(not grabber.can_place_at(Transform3D(Basis.IDENTITY, Vector3(7, 1, -6))), "compound furniture placement rejects a wall")
	grabber.drop()
	chair.place_at(Transform3D(Basis(Vector3.UP, 0.65), Vector3(17, 0.65, 13)))
	await frames(120)
	game.world_state.enabled = true
	game.investigation.discovered = true
	var saved_chair := chair.global_transform
	var saved_count := get_nodes_in_group("physical_props").size()
	for leaf in get_nodes_in_group("usable_doors"):
		if leaf.persistent_id in ["cooler_0_-1","home_entry"]:
			leaf.restore(0.42,true)
	check(game.world_state.save_world(), "save the rearranged physical world")
	check(FileAccess.file_exists(path), "world save was written to the isolated test path")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	legacy.erase("doors")
	check(game.world_state.valid_save(legacy),"older arrangements without door states remain valid")
	game.world_state.enabled = false
	game._stop_capture_audio(game)
	OS.delay_msec(100)
	game.queue_free()
	await frames(3)
	await start_world()
	game.world_state.enabled = true
	check(game.world_state.load_world(), "load arrangement into a newly constructed world")
	for leaf in get_nodes_in_group("usable_doors"):
		if leaf.persistent_id in ["cooler_0_-1","home_entry"]:
			check(absf(leaf.openness-0.42)<0.001 and leaf.target_open,"door position and target survive scene restart: "+leaf.persistent_id)
	await frames(5)
	check(prop("office_chair").global_position.distance_to(saved_chair.origin) < 0.06, "furniture position survives an actual scene restart")
	check(prop("office_chair").global_basis.get_rotation_quaternion().angle_to(saved_chair.basis.get_rotation_quaternion()) < 0.1, "furniture orientation survives restart")
	check(not prop("portable_work_light").lamp.visible and game.investigation.discovered, "light switch and investigation progress survive restart")
	check(get_nodes_in_group("physical_props").size() == saved_count, "restoration does not duplicate stock or furniture")
	var damaged := FileAccess.open(path, FileAccess.WRITE)
	damaged.store_string('{"version":1,"objects":{}}')
	damaged.close()
	var before := prop("office_chair").global_position
	check(not game.world_state.load_world() and not game.world_state.enabled, "malformed save is rejected without enabling overwrite")
	check(prop("office_chair").global_position.is_equal_approx(before), "invalid save does not partially mutate the world")
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("PHYSICAL_WORLD_RESULT: %d failures" % failures)
	game._stop_capture_audio(game)
	OS.delay_msec(100)
	game.queue_free()
	await process_frame
	await process_frame
	finish.call_deferred()

func finish() -> void:
	quit(0 if failures == 0 else 1)
