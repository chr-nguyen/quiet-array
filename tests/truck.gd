extends SceneTree
var failures := 0
var game: Node3D
var truck: CharacterBody3D
var player: CharacterBody3D
func _initialize() -> void:
	_run.call_deferred()
func frames(n: int) -> void:
	for i in range(n):
		await physics_frame
func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+message)
	if not ok:
		failures += 1
func stop() -> void:
	truck.test_throttle = 0
	truck.test_steer = 0
	truck.test_brake = true
	await frames(80)
func reset_at(at: Vector3, yaw: float) -> void:
	truck.position = at
	truck.rotation = Vector3(0,yaw,0)
	truck.velocity = Vector3.ZERO
	truck.speed = 0
	truck.steering = 0
	await stop()
func drive_to(target: Vector2, limit: int = 900) -> bool:
	truck.test_brake = false
	for i in range(limit):
		var offset := target-Vector2(truck.position.x,truck.position.z)
		if offset.length()<1.3:
			return true
		var desired := atan2(-offset.x,-offset.y)
		var angle := wrapf(desired-truck.rotation.y,-PI,PI)
		truck.test_steer = clampf(-angle*2.3,-1,1)
		truck.test_throttle = 1 if truck.speed<4.2 else 0
		await physics_frame
	print("Truck blocked at ", truck.position, " target ", target)
	return false
func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	truck = game.truck
	player = game.player
	player.test_mode = true
	player.mouse_captured = true
	truck.test_mode = true
	await frames(45)
	check(truck.is_on_floor(), "parked truck settles on forecourt")
	check(not truck.enter(player), "cannot enter truck from beyond door reach")
	player.position = truck.to_global(Vector3(1.35,0.05,-0.5))
	await frames(10)
	check(truck.enter(player), "enter from driver door")
	check(truck.camera.current and player.vehicle == truck and player.collision_layer == 0, "driver camera and on-foot collision switch correctly")
	truck.test_brake = false
	truck.test_throttle = 1
	await frames(200)
	check(truck.position.z > 22 and truck.is_on_floor(), "drive from actual parking spot across forecourt onto road")
	check(truck.speed_needle.rotation.z < deg_to_rad(100) and not truck.reverse_lenses[0].emission_enabled, "forward motion advances the analog speedometer without reversing lights")
	await reset_at(Vector3(35,0.2,17), PI)
	truck.test_brake = false
	truck.test_throttle = 1
	await frames(135)
	check(truck.position.z > 23, "climb low asphalt edge from roadside shoulder")
	await reset_at(Vector3(35,0.2,17), 0)
	truck.test_brake = false
	truck.test_throttle = -1
	await frames(160)
	check(truck.position.z > 23, "reverse over asphalt edge from shoulder")
	await reset_at(Vector3(35,0.2,17), -3*PI/4)
	truck.test_brake = false
	truck.test_throttle = 1
	await frames(145)
	check(truck.position.z > 23, "enter road diagonally across asphalt edge")
	await reset_at(Vector3(0,0.2,25), -PI/2)
	truck.test_brake = false
	truck.test_throttle = 1
	await frames(120)
	check(truck.position.x>5 and truck.speed>6, "accelerate forward with vehicle collision movement")
	check(not truck.try_exit() and player.vehicle == truck, "moving truck refuses exit")
	player.mouse_captured = false
	var before_pause := truck.position
	await frames(90)
	check(absf(truck.speed)<0.01 and truck.position.distance_to(before_pause)<5, "menu brakes truck and ignores held driving input")
	player.mouse_captured = true
	truck.test_throttle = -1
	await frames(90)
	check(truck.speed < -2, "S reverses after slowing to a stop")
	check(truck.reverse_lenses[0].emission_enabled and truck.reverse_lenses[1].emission_enabled, "both reversing lenses light while backing up")
	await stop()
	check(not truck.reverse_lenses[0].emission_enabled and truck.tail_lenses[0].emission_energy_multiplier > 1.0, "stopping turns off reversing lenses and brightens brake lamps")
	var yaw_before := truck.rotation.y
	truck.test_brake = false
	truck.test_throttle = 1
	truck.test_steer = 1
	await frames(70)
	check(truck.rotation.y<yaw_before-0.15, "steering turns a moving truck")
	await reset_at(Vector3(-75,0.2,25),PI/2)
	truck.test_brake = false
	truck.test_throttle = 1
	await frames(400)
	var tunnel_stop := truck.position
	await frames(120)
	check(truck.position.x < -106 and truck.position.x > -108 and Vector2(truck.position.x-tunnel_stop.x,truck.position.z-tunnel_stop.z).length()<0.05, "tunnel gate holds truck outside under sustained acceleration")
	await reset_at(Vector3(10.5,0.16,8),PI)
	var reached := await drive_to(Vector2(10.5,19))
	reached = await drive_to(Vector2(15,25)) and reached
	reached = await drive_to(Vector2(25,25)) and reached
	reached = await drive_to(Vector2(43,25)) and reached
	var lane: PackedVector3Array = game.hills.lane
	for i in range(3,lane.size(),3):
		if lane[i].z < -56:
			break
		if not await drive_to(Vector2(lane[i].x,lane[i].z),300):
			reached = false
			break
	for i in range(8,game.hills.driveway.size(),8):
		var point: Vector3 = game.hills.driveway[i]
		if not await drive_to(Vector2(point.x,point.z),400):
			reached = false
			break
	check(reached and truck.position.y>5.5, "drive street and separate gravel driveway to house")
	# Park inside after taking the driveway off the through road.
	reached = await drive_to(Vector2(118,-74)) and reached
	await stop()
	check(reached and absf(truck.position.x-118)<1 and truck.position.z < -72.5, "drive through garage opening and park")
	check(truck.try_exit(), "exit parked truck into clear space beside garage")
	check(player.camera.current and player.vehicle == null and player.collision_layer == 4, "exit restores walking camera and collision")
	# Surround both doors; exit must preserve driver state and avoid wall teleporting.
	await reset_at(Vector3(0,0.2,25),0)
	player.position = truck.to_global(Vector3(1.3,0.05,-0.5))
	await frames(10)
	check(truck.enter(player), "re-enter after driving")
	# The street continues beyond the house to the bridge, without a gate.
	await reset_at(Vector3(94,5.9,-62),0)
	var onward := true
	for i in range(0,lane.size(),3):
		if lane[i].z >= -65 or lane[i].x > 125:
			continue
		onward = await drive_to(Vector2(lane[i].x,lane[i].z),300) and onward
	onward = await drive_to(Vector2(132,-120),400) and onward
	check(onward, "through road continues past house toward relocated bridge")
	truck.test_steer = 0
	truck.test_brake = false
	truck.test_throttle = 1
	var saw_refusal := false
	var saw_slowdown := false
	var previous_speed := absf(truck.speed)
	for i in range(360):
		await physics_frame
		saw_refusal = saw_refusal or truck.prompt(player).contains("I don't want to go into town")
		saw_slowdown = saw_slowdown or (absf(truck.speed)<previous_speed-0.01 and absf(truck.speed)>0.1)
		previous_speed = absf(truck.speed)
	check(saw_refusal and saw_slowdown and absf(truck.speed)<0.05, "bridge approach gradually brakes and shows exact town refusal")
	check(truck.position.x>140 and truck.position.x<145, "truck stops before bridge deck without a barricade")
	var refusal_stop := truck.position
	await frames(120)
	check(truck.position.distance_to(refusal_stop)<0.05, "holding throttle cannot override town refusal")
	truck.test_throttle = -1
	await frames(100)
	check(truck.position.x<refusal_stop.x-3 and not truck.town_refusal, "driver can reverse away and refusal clears")
	await reset_at(Vector3(136,3.0,-120),PI/2)
	truck.test_brake = false
	truck.test_throttle = -1
	await frames(250)
	check(truck.position.x<145 and absf(truck.speed)<0.05 and truck.town_refusal, "reversing toward bridge also stops before entry")
	var clear_ray := PhysicsRayQueryParameters3D.create(Vector3(140,3.6,-120),Vector3(148,3.6,-120),1,[truck.get_rid()])
	check(game.get_world_3d().direct_space_state.intersect_ray(clear_ray).is_empty(), "bridge approach contains no physical gate or invisible collision wall")
	await reset_at(Vector3(0,0.2,25),0)
	var walls: Array[Node] = []
	for x in [-1.15,1.15]:
		walls.append(game._box("Exit test wall",Vector3(0.2,3,4),Vector3(x,1.5,25),"concrete"))
	await frames(5)
	check(not truck.try_exit() and player.vehicle == truck, "blocked doors prevent unsafe exit")
	for wall in walls:
		wall.queue_free()
	await frames(5)
	check(truck.try_exit(), "exit succeeds once door space clears")
	truck.toggle_lights()
	check(not truck.headlights[0].visible and not truck.headlights[1].visible, "headlights toggle together")
	print("TRUCK_RESULT: %d failures" % failures)
	player.set_physics_process(false)
	truck.set_physics_process(false)
	game.set_process(false)
	game._stop_capture_audio(game)
	OS.delay_msec(100)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 1)
