extends SceneTree
## Physical outcomes through the real ray selection and placement controller.

var failures: Array[String] = []
var game: Node3D
var player: CharacterBody3D
var grabber: Node

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func check(condition: bool, description: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + description)
	if not condition:
		failures.append(description)

func move_player(at: Vector3) -> void:
	player.position = at
	player.velocity = Vector3.ZERO
	player.test_direction = Vector2.ZERO

func aim_at(at: Vector3) -> void:
	var direction: Vector3 = at - player.camera.global_position
	player.rotation.y = atan2(-direction.x, -direction.z)
	player.pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())
	player.camera.rotation.x = player.pitch

func walk_to(at: Vector3) -> void:
	for i in range(300):
		var offset := at - player.position
		offset.y = 0
		if offset.length() < 0.09:
			break
		var local := player.basis.inverse() * offset.normalized()
		player.test_direction = Vector2(local.x, local.z)
		await frames(1)
	player.test_direction = Vector2.ZERO
	await frames(15)

func fixture(at: Vector3, size: Vector3 = Vector3(0.25, 0.30, 0.25)) -> PickupItem:
	var item := PickupItem.new()
	item.configure(false, size, game.materials["cream"], game.materials["crisps"])
	item.position = at
	game.add_child(item)
	return item

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	player = game.player
	player.test_mode = true
	grabber = player.grabber
	await frames(150)
	var items := get_nodes_in_group("pickup_items")
	check(items.size() == 96, "all 96 shelf products are physics items")
	var resting := true
	for item in items:
		if item.global_position.distance_to(item.home_transform.origin) > 0.06:
			resting = false
	check(resting, "stock stays supported on its shelves")
	var item: PickupItem
	for candidate in items:
		if candidate.home_transform.origin.distance_to(Vector3(2.04, 1.65, -4.92)) < 0.20:
			item = candidate
	check(is_instance_valid(item), "front top-shelf product exists")
	if not is_instance_valid(item):
		finish()
		return
	move_player(Vector3(2.04, 0.15, -3.2))
	await frames(15)
	aim_at(item.global_position)
	check(grabber.try_grab() and grabber.held_item == item, "aim and grab a real shelf item")
	grabber.hold_distance = 0.9
	await frames(90)
	check(item.global_position.z > -4.5 and item.held, "item pulls off shelf and remains held")
	await walk_to(Vector3(-3.35, 0.15, -2.15))
	check(grabber.held_item == item and item.global_position.distance_to(player.camera.global_position) < 2, "carry shelf item across the shop")
	aim_at(Vector3(-3.45, 1.245, -3.25))
	await frames(65)
	var counter_placed: bool = grabber.try_place()
	check(counter_placed, "place held item on clear counter surface")
	await frames(100)
	check(not item.held and absf(item.global_position.y - (1.245 + item.dimensions.y/2)) < 0.06, "placed item rests on counter with gravity restored")
	aim_at(item.global_position)
	check(grabber.try_grab(), "pick the placed item up again")
	grabber.hold_distance = 0.8
	aim_at(Vector3(-2.3, 0.07, -2.1))
	await frames(110)
	check(grabber.try_place(), "place item on shop floor")
	await frames(90)
	check(absf(item.global_position.y - (0.07 + item.dimensions.y/2)) < 0.06, "floor placement settles without falling through")
	move_player(Vector3(-2.3, 0.15, -3.0))
	await frames(10)
	aim_at(item.global_position)
	check(grabber.try_grab(), "pick floor item up to carry outside")
	await frames(45)
	aim_at(Vector3(0, 1.45, 8))
	await walk_to(Vector3(0, 0.15, -3))
	aim_at(Vector3(0, 1.45, 8))
	await walk_to(Vector3(0, 0.15, 4))
	check(player.position.z > 3.5 and item.global_position.z > 3 and grabber.held_item == item, "carry an item through the automatic doorway to the forecourt")

	# A product behind a glass window is visible but not reachable through it.
	grabber.drop()
	var behind_glass := fixture(Vector3(4, 1.6, -1.6))
	behind_glass.freeze = true
	move_player(Vector3(4, 0.15, 0.4))
	await frames(15)
	aim_at(behind_glass.global_position)
	check(not grabber.try_grab(), "window blocks grabbing a product behind it")
	behind_glass.global_position = Vector3(-10, 1.6, 0)
	move_player(Vector3(-10, 0.15, 4))
	await frames(10)
	aim_at(behind_glass.global_position)
	check(not grabber.try_grab(), "distant objects cannot be grabbed")
	behind_glass.queue_free()

	# Pull toward and beyond the solid side wall: carrying must not tunnel through.
	move_player(Vector3(9.5, 0.15, -6))
	var wall_item := fixture(Vector3(8.3, 1.1, -6))
	await frames(2)
	aim_at(wall_item.global_position)
	check(grabber.try_grab(), "grab physics fixture for wall collision test")
	grabber.hold_distance = 2.0
	await walk_to(Vector3(7.6, 0.15, -6))
	await frames(90)
	check(wall_item.global_position.x > 7.23, "held item cannot be pulled through solid wall")
	check(not grabber.try_place(), "vertical wall is not a valid placement surface")
	grabber.drop()
	await frames(150)
	check(not wall_item.held and wall_item.gravity_scale == 1 and wall_item.global_position.y < 0.45, "dropped item falls and settles naturally")
	check(not wall_item.get_collision_exceptions().has(player), "player collision is restored after release")

	# Two loose products on the forecourt can be stacked using surface placement.
	move_player(Vector3(12, 0.15, 6))
	var base := fixture(Vector3(12, 0.22, 4.1), Vector3(0.6, 0.30, 0.6))
	var top := fixture(Vector3(12, 0.6, 5.0))
	await frames(3)
	aim_at(top.global_position)
	check(grabber.try_grab() and grabber.held_item == top, "grab second loose item")
	grabber.hold_distance = 0.75
	await frames(60)
	grabber.queued_rotate = true
	await frames(90)
	check(absf(wrapf(top.global_rotation.y - PI/4, -PI, PI)) < 0.12, "rotate key turns the held rigid body")
	check(not grabber.can_place_at(Transform3D(Basis.IDENTITY, base.global_position)), "placement rejects an occupied volume")
	aim_at(base.global_position + Vector3.UP * 0.15)
	await frames(80)
	check(grabber.try_place(), "place one product on another product")
	await frames(180)
	check(absf(top.global_position.y - base.global_position.y - 0.30) < 0.07 and Vector2(top.global_position.x-base.global_position.x, top.global_position.z-base.global_position.z).length() < 0.25, "stack remains physically supported")
	move_player(Vector3(10, 0.15, 13))
	var loose := fixture(Vector3(10, 0.20, 11))
	await frames(30)
	aim_at(Vector3(10, 1.65, 0))
	player.test_direction = Vector2(0, -1)
	await frames(100)
	player.test_direction = Vector2.ZERO
	check(loose.global_position.z < 10.7, "walking into a loose product nudges it physically")
	finish()

func finish() -> void:
	print("INTERACTION_RESULT: %d failures" % failures.size())
	_stop_audio(game)
	OS.delay_msec(100)
	game.queue_free()
	quit.call_deferred(0 if failures.is_empty() else 1)

func _stop_audio(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
		node.stop()
	for child in node.get_children():
		_stop_audio(child)
