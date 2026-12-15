extends SceneTree
## Actual settling, shelf interactions, light controls, and studio circulation.
var failures := 0
var game: Node3D
var player: CharacterBody3D

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+description)
	if not ok:
		failures += 1

func prop(id: String) -> PickupItem:
	for item in get_nodes_in_group("physical_props"):
		if item.persistent_id == id:
			return item
	return null

func walk_to(target: Vector2) -> bool:
	for i in range(320):
		var delta := target-Vector2(player.position.x,player.position.z)
		if delta.length()<0.13:
			player.test_direction = Vector2.ZERO
			return true
		player.test_direction = delta.normalized()
		await physics_frame
	player.test_direction = Vector2.ZERO
	print("Blocked at ",player.position," heading to ",target)
	return false

func pipe_connected(start: Vector3, end: Vector3) -> bool:
	# Follow actual rod endpoints/intersections, including tees into the stack.
	var segments: Array = []
	for node in get_nodes_in_group("home_plumbing"):
		if node.get_meta("system") == "home_drain":
			segments.append(node.get_meta("ends"))
	var frontier: Array[Vector3] = [start]
	var visited := {}
	while not frontier.is_empty():
		var point: Vector3 = frontier.pop_back()
		if point.distance_to(end)<0.001:
			return true
		for i in range(segments.size()):
			if visited.has(i):
				continue
			var a: Vector3 = segments[i][0]
			var b: Vector3 = segments[i][1]
			if Geometry3D.get_closest_point_to_segment(point,a,b).distance_to(point)>0.001:
				continue
			visited[i]=true
			frontier.append(a)
			frontier.append(b)
			# Discover other junctions lying anywhere on this segment.
			for segment in segments:
				for junction in segment:
					if Geometry3D.get_closest_point_to_segment(junction,a,b).distance_to(junction)<0.001:
						frontier.append(junction)
	return false

func check_save_migration() -> void:
	var state = game.world_state
	state.save_path = "/tmp/quiet-array-home-remodel-%d.json"%OS.get_process_id()
	state.enabled = true
	check(state.save_world(false),"save remodeled house to isolated test file")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.save_path))
	check(data.home_layout==3,"new saves record the remodeled house layout")
	# Simulate a previous house arrangement, while preserving a customized shop chair.
	data.home_layout = 2
	data.objects.home_bed.position = [116.65,9.5,-78.65]
	data.objects.office_chair.position = [17,0.6,14]
	data.objects.home_roof_chair_0.position = [118,12.5,-74]
	data.objects.home_storage_0_0.position = [120,6.5,-75]
	data.player.position = [118.4,9.2,-78]
	var file := FileAccess.open(state.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check(state.load_world(),"legacy save remains readable after the remodel")
	check(prop("home_bed").placement_transform.origin.is_equal_approx(prop("home_bed").home_transform.origin),"old bedroom furniture starts in the new window layout")
	check(prop("office_chair").placement_transform.origin.is_equal_approx(Vector3(17,0.6,14)),"house migration preserves furniture elsewhere in the world")
	check(player.global_position.is_equal_approx(Vector3(117.4,9.10,-76.85)),"legacy upstairs player starts safely clear of new fixtures")
	check(prop("home_roof_chair_0").placement_transform.origin.is_equal_approx(Vector3(118,12.5,-74)),"bedroom migration preserves roof furniture")
	check(prop("home_storage_0_0").placement_transform.origin.is_equal_approx(Vector3(120,6.5,-75)),"bedroom migration preserves garage storage")
	await frames(3)
	var handheld := prop("home_handheld")
	var rearranged := handheld.global_transform
	rearranged.origin = Vector3(120.7,9.9,-73.1)
	handheld.place_at(rearranged)
	var saved_again: bool = state.save_world(false)
	var restored_again: bool = state.load_world()
	if not saved_again or not restored_again or not handheld.placement_transform.origin.is_equal_approx(rearranged.origin):
		print("Remodel roundtrip: saved=",saved_again," loaded=",restored_again," desired=",rearranged.origin," restored=",handheld.placement_transform.origin," enabled=",state.enabled)
	check(saved_again and restored_again and handheld.placement_transform.origin.is_equal_approx(rearranged.origin),"new-layout saves preserve subsequent house rearrangements")
	state.enabled = false
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(state.save_path+suffix):
			DirAccess.remove_absolute(state.save_path+suffix)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.world_state.enabled = false
	player = game.player
	player.test_mode = true
	# Ten simulated seconds catch interpenetration, unsupported props, and tipping.
	await frames(600)
	var stable := true
	var identities := {}
	var unique := true
	for item in get_nodes_in_group("physical_props"):
		unique = unique and not identities.has(item.persistent_id)
		identities[item.persistent_id] = true
		if not item.persistent_id.begins_with("home_"):
			continue
		var drift: float = item.global_position.distance_to(item.home_transform.origin)
		if drift>0.10 or item.linear_velocity.length()>0.10:
			print("Unsettled ",item.persistent_id," drift=",drift," velocity=",item.linear_velocity.length())
			stable = false
	check(stable,"bedroom furniture, CRTs, books and figures stay supported")
	check(unique,"decor uses unique save identities")
	var home := Vector3(118,6,-76)
	for source in [Vector3(0.25,3.90,-3.48),Vector3(2.20,3.81,-3.60),Vector3(1.60,3.20,-3.39),Vector3(3.06,3.10,-3.54)]:
		check(pipe_connected(home+source,home+Vector3(3.55,-0.35,-4.65)),"fixture drain connects to the shared rear stack: "+str(source))
	check(pipe_connected(home+Vector3(0.25,3.90,-3.48),home+Vector3(3.55,6.36,-3.83)),"wet wall has a continuous vent route above the roof")
	for id in ["home_model_lamp","home_desk_lamp"]:
		var lamp := prop(id)
		lamp.toggle_light()
		var off := not lamp.lamp.visible and not lamp.lens.emission_enabled
		lamp.toggle_light()
		check(off and lamp.lamp.visible and lamp.lens.emission_enabled,id+" switches both light and diffuser")
	player.position = Vector3(117.4,9.10,-76.85)
	player.rotation = Vector3.ZERO
	await frames(30)
	var routes := await walk_to(Vector2(118.8,-76.0))
	routes = await walk_to(Vector2(120.05,-74.5)) and routes
	routes = await walk_to(Vector2(120.05,-72.9)) and routes
	check(routes,"front window bed has a clear approach and bedside aisle")
	await walk_to(Vector2(120.05,-75.0))
	await walk_to(Vector2(118,-76.5))
	check(await walk_to(Vector2(118,-78.70)),"rear kitchen is accessible from the entry")
	await walk_to(Vector2(118,-76.6))
	await walk_to(Vector2(120.05,-76.6))
	check(await walk_to(Vector2(120.05,-78.2)),"rear bathroom has a clear doorway and fixture aisle")
	await walk_to(Vector2(120.05,-76.6))
	await walk_to(Vector2(118,-75.2))
	# Lift an actual shelf model with the existing interaction ray.
	var model := prop("home_figure_red")
	var direction: Vector3 = model.global_position-player.camera.global_position
	player.rotation.y = atan2(-direction.x,-direction.z)
	player.pitch = atan2(direction.y,Vector2(direction.x,direction.z).length())
	player.camera.rotation.x = player.pitch
	var grabbed: bool = player.grabber.try_grab() and player.grabber.held_item == model
	check(grabbed,"collector figure can be picked up from its shelf")
	if grabbed:
		player.grabber.drop()
	# Storage remains accessible alongside the unchanged parking bay.
	player.rotation = Vector3.ZERO
	player.position = Vector3(120.55,6.15,-73.0)
	player.velocity = Vector3.ZERO
	await frames(30)
	check(await walk_to(Vector2(120.55,-77.5)),"walk down the garage storage aisle beside the parking bay")
	check(preload("res://scripts/hills.gd").is_indoors(Vector3(121.4,9.5,-75)),"widened east wing receives indoor sound treatment")
	# Move the cabinet after circulation checks; its fitted light must follow it.
	var shelf := prop("home_collection_shelf")
	var strip: Node3D = shelf.get_node("Warm shelf light")
	var pool: Node3D = shelf.get_node("Collection shelf warm pool")
	var strip_local := strip.position
	var pool_local := pool.position
	var previous_strip := strip.global_position
	var moved := shelf.global_transform
	moved.origin += Vector3(8,0,0)
	shelf.place_at(moved)
	await frames(3)
	check(strip.global_position.distance_to(previous_strip)>7.5 and strip.position.is_equal_approx(strip_local) and pool.position.is_equal_approx(pool_local),"fitted shelf lighting follows the movable cabinet")
	await check_save_migration()
	print("HOME_DECOR_RESULT: %d failures"%failures)
	game._stop_capture_audio(game)
	# Match the existing suite: let the audio thread release stopped streams.
	OS.delay_msec(100)
	game.queue_free()
	await process_frame
	await process_frame
	finish.call_deferred()

func finish() -> void:
	quit(0 if failures == 0 else 1)
