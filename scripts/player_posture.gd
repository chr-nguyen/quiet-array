extends Node
## Shared seated and ladder movement; exits require supported capsule clearance.
var player: CharacterBody3D
var seat: Marker3D
var ladder: Area3D
var previous_freeze := false
var fallback := Vector3.ZERO
var test_climb := 0.0

func active() -> bool:
	return is_instance_valid(seat) or is_instance_valid(ladder)

func focus() -> Node:
	var camera: Camera3D = player.camera
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position-camera.global_basis.z*2.7, 11, [player.get_rid()])
	query.collide_with_areas = true
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var node: Node = hit.collider
	if node.is_in_group("roof_ladders"):
		return node
	while node != player.get_parent() and node != null:
		for child in node.get_children():
			if child.is_in_group("seats"):
				return child
		node = node.get_parent()
	return null

func available() -> bool:
	return not active() and not is_instance_valid(player.vehicle) and not is_instance_valid(player.grabber.held_item)

func sit() -> bool:
	if not available():
		return false
	var target := focus()
	if target == null or not target.is_in_group("seats") or target.global_basis.y.dot(Vector3.UP) < 0.85:
		return false
	var body: Node3D = target.get_parent()
	if body is RigidBody3D and (body.linear_velocity.length() > 0.4 or body.angular_velocity.length() > 0.4):
		return false
	seat = target
	fallback = player.global_position
	if body is RigidBody3D:
		previous_freeze = body.freeze
		body.freeze = true
	_enter()
	player.rotation.y = seat.global_rotation.y
	player.pitch = 0
	tick(0)
	return true

func mount() -> bool:
	if not available():
		return false
	var target := focus()
	if target == null or not target.is_in_group("roof_ladders"):
		return false
	var bottom: Vector3 = target.get_meta("bottom")
	var top: Vector3 = target.get_meta("top")
	var feet := player.global_position
	if minf(feet.distance_to(bottom), feet.distance_to(top)) > 1.8:
		return false
	var start := bottom if feet.y < (bottom.y+top.y)*0.5 else top
	if not clear_at(start) or not clear_path(feet+Vector3.UP*.04,start):
		return false
	ladder = target
	fallback = feet
	_enter()
	player.global_position = start
	player.rotation.y = -PI/2
	player.pitch = -0.2
	return true

func _enter() -> void:
	player.velocity = Vector3.ZERO
	player.jump_buffer = 0
	player.collision_layer = 0
	player.collision_mask = 0
	player.footstep.stop()

func clear_at(feet: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.75
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = feet+Vector3.UP*0.9
	query.collision_mask = 3
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query).is_empty()

func clear_path(start: Vector3, finish: Vector3, ignored: CollisionObject3D = null) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.75
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = start+Vector3.UP*0.9
	query.motion = finish-start
	query.collision_mask = 3
	query.exclude = [player.get_rid()]
	if ignored != null:
		query.exclude = [player.get_rid(),ignored.get_rid()]
	var result := player.get_world_3d().direct_space_state.cast_motion(query)
	return result[0] >= 0.999

func supported(at: Vector3) -> Variant:
	var query := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.4, at-Vector3.UP*0.7, 3, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y < 0.85:
		return null
	var feet: Vector3 = hit.position+Vector3.UP*0.035
	return feet if clear_at(feet) else null

func stand() -> bool:
	if not is_instance_valid(seat):
		return false
	var origin := seat.global_position
	for radius in [0.75, 1.05, 1.35]:
		for direction in [Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK]:
			var at: Vector3 = origin+seat.global_basis*direction*radius
			at.y = origin.y-0.5
			var destination: Variant = supported(at)
			if destination == null:
				continue
			var exclusions: Array[RID] = [player.get_rid()]
			if seat.get_parent() is CollisionObject3D:
				exclusions.append(seat.get_parent().get_rid())
			var ray := PhysicsRayQueryParameters3D.create(origin+Vector3.UP*0.4, destination+Vector3.UP*0.9, 3, exclusions)
			if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			var ignored: CollisionObject3D = seat.get_parent() if seat.get_parent() is CollisionObject3D else null
			var start := Vector3(origin.x,maxf(origin.y-.5,destination.y),origin.z)
			if not clear_path(start,destination,ignored):
				continue
			if seat.get_parent() is RigidBody3D:
				seat.get_parent().freeze = previous_freeze
			seat = null
			_leave(destination)
			return true
	return false

func _leave(at: Vector3) -> void:
	ladder = null
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.collision_layer = 4
	player.collision_mask = 3
	player.camera.position.y = 1.62

func tick(delta: float) -> void:
	player.camera.rotation.x = player.pitch
	player.camera.position.y = 1.62
	if is_instance_valid(seat):
		player.global_position = seat.global_position-Vector3.UP*0.79
		return
	if not is_instance_valid(ladder):
		return
	var direction := test_climb if player.test_mode else float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
	if not player.mouse_captured:
		direction = 0
	var bottom: Vector3 = ladder.get_meta("bottom")
	var top: Vector3 = ladder.get_meta("top")
	var next := player.global_position
	next.y = clampf(next.y+direction*1.4*delta, bottom.y, top.y)
	if clear_at(next):
		player.global_position = next
	if direction > 0 and next.y >= top.y:
		var exit_at: Variant = supported(ladder.get_meta("exit"))
		if exit_at != null and clear_path(player.global_position,exit_at):
			_leave(exit_at)
	elif direction < 0 and next.y <= bottom.y:
		var exit_at: Variant = supported(bottom)
		if exit_at != null and clear_path(player.global_position,exit_at):
			_leave(exit_at)

func prompt() -> String:
	if is_instance_valid(seat):
		return "Z / SPACE  STAND UP"
	if is_instance_valid(ladder):
		return "W / S  CLIMB — continue to either end to step off"
	if not available():
		return ""
	var target := focus()
	if target != null:
		return "E  CLIMB TO ROOF / LANDING" if target.is_in_group("roof_ladders") else "Z  SIT   /   E  MOVE FURNITURE"
	return ""
