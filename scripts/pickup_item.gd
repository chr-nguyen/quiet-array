class_name PickupItem
extends RigidBody3D
## Remains a simulated rigid body while held: the solver still resolves obstacles.

var display_name := "Shelf item"
var dimensions := Vector3(0.25, 0.32, 0.23)
var body_shape: Shape3D
var held := false
var hold_target := Vector3.ZERO
var hold_yaw := 0.0
var home_transform := Transform3D.IDENTITY
var placement_pending := false
var placement_transform := Transform3D.IDENTITY
var ignored_player: PhysicsBody3D
var ignore_timer := 0.0
var impact: AudioStreamPlayer3D
var impact_cooldown := 0.0
var previous_speed := 0.0
var is_tin := false
var is_product := false
var persistent_id := ""
var local_bounds := AABB()
var hold_basis := Basis.IDENTITY
var grab_local := Vector3.ZERO
var dragging := false
var safe_transform := Transform3D.IDENTITY
var pending_velocity := Vector3.ZERO
var pending_angular := Vector3.ZERO
var pending_sleep := false
var safe_time := 0.0
var lamp: SpotLight3D
var lens: StandardMaterial3D
var evidence := false

func collision_shapes() -> Array[CollisionShape3D]:
	var result: Array[CollisionShape3D] = []
	for child in get_children():
		if child is CollisionShape3D:
			result.append(child)
	return result

func heavy() -> bool:
	return mass >= 18.0

func toggle_light() -> void:
	if is_instance_valid(lamp):
		set_light(not lamp.visible)

func set_light(on: bool) -> void:
	if is_instance_valid(lamp):
		lamp.visible = on
	if is_instance_valid(lens):
		lens.emission_enabled = on
		lens.albedo_color = Color("fff2ce") if on else Color("737b73")

func configure(tin: bool, size: Vector3, body_material: StandardMaterial3D, label_material: Material) -> void:
	is_tin = tin
	is_product = true
	display_name = "Tomato soup" if tin else "Crisps"
	dimensions = size
	local_bounds = AABB(-size * 0.5, size)
	mass = 0.45 if tin else 0.12
	var body_mesh := MeshInstance3D.new()
	var paint := body_material.duplicate() as StandardMaterial3D
	# Texture coordinates move with the object, not with the shop.
	paint.uv1_world_triplanar = false
	body_mesh.material_override = paint
	if tin:
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = size.x * 0.5
		cylinder.bottom_radius = size.x * 0.5
		cylinder.height = size.y
		cylinder.radial_segments = 32
		cylinder.rings = 1
		body_mesh.mesh = cylinder
		var shape := CylinderShape3D.new()
		shape.height = size.y
		shape.radius = size.x * 0.5
		body_shape = shape
	else:
		var box := BoxMesh.new()
		box.size = size
		body_mesh.mesh = box
		var shape := BoxShape3D.new()
		shape.size = size
		body_shape = shape
	body_shape.margin = 0.005
	add_child(body_mesh)
	var collider := CollisionShape3D.new()
	collider.shape = body_shape
	add_child(collider)
	if tin:
		add_child(preload("res://scripts/wrapped_label.gd").make(size.x*0.5+0.001, size.x*0.5+0.001, size.y*0.88, label_material))
		return
	for side in [-1, 1]:
		var label := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(size.x * 0.90, size.y * 0.88)
		label.mesh = quad
		label.material_override = label_material
		label.position.z = side * (size.z * 0.5 + 0.002)
		label.rotation.y = 0 if side == 1 else PI
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(label)

func _ready() -> void:
	add_to_group("physical_props")
	if is_product:
		add_to_group("pickup_items")
	collision_layer = 2
	collision_mask = 7
	continuous_cd = true
	linear_damp = 0.3
	angular_damp = 1.8
	var material := PhysicsMaterial.new()
	material.friction = 0.85
	material.bounce = 0.06 if is_tin else 0.02
	physics_material_override = material
	contact_monitor = true
	max_contacts_reported = 4
	home_transform = global_transform
	safe_transform = home_transform
	if persistent_id.is_empty():
		persistent_id = "stock_%.3f_%.3f_%.3f" % [position.x, position.y, position.z]
	impact = AudioStreamPlayer3D.new()
	impact.stream = load("res://assets/audio/step_tile.wav" if is_tin else "res://assets/audio/step_asphalt.wav")
	impact.bus = "Effects"
	impact.max_distance = 12
	impact.volume_db = -19
	add_child(impact)
	body_entered.connect(_on_impact)

func begin_hold(player: PhysicsBody3D) -> void:
	held = true
	dragging = heavy()
	gravity_scale = 1 if heavy() else 0
	sleeping = false
	hold_target = global_position
	hold_yaw = global_rotation.y
	hold_basis = global_basis.orthonormalized()
	grab_local = Vector3.ZERO
	# Large objects retain player collision so a held sofa cannot be walked through.
	if not heavy():
		ignored_player = player
		ignore_timer = 0
		add_collision_exception_with(player)
		player.add_collision_exception_with(self)

func release() -> void:
	held = false
	gravity_scale = 1
	sleeping = false
	# Give a released object a moment to clear the capsule before restoring contact.
	ignore_timer = 0.3
	linear_velocity = linear_velocity.limit_length(3.0)
	angular_velocity = angular_velocity.limit_length(4.0)

func place_at(at: Transform3D) -> void:
	release()
	placement_transform = at
	placement_pending = true
	pending_velocity = Vector3.ZERO
	pending_angular = Vector3.ZERO
	pending_sleep = false
	safe_transform = at
	sleeping = false

func _physics_process(delta: float) -> void:
	impact_cooldown = maxf(0, impact_cooldown - delta)
	if not held and not placement_pending and global_position.y > -7 and linear_velocity.length() < 0.08 and angular_velocity.length() < 0.08:
		safe_time += delta
		if safe_time > 1.0:
			safe_transform = global_transform
	else:
		safe_time = 0
	if not held and is_instance_valid(ignored_player):
		ignore_timer -= delta
		if ignore_timer <= 0:
			remove_collision_exception_with(ignored_player)
			ignored_player.remove_collision_exception_with(self)
			ignored_player = null

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	previous_speed = state.linear_velocity.length()
	if placement_pending:
		state.transform = placement_transform
		state.linear_velocity = pending_velocity
		state.angular_velocity = pending_angular
		state.sleeping = pending_sleep
		placement_pending = false
		return
	if state.transform.origin.y < -8:
		state.transform = safe_transform
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		return
	if held:
		var arm := state.transform.basis * grab_local
		var error := hold_target - (state.transform.origin + arm)
		if heavy():
			var force := error * mass * 35.0 - state.linear_velocity * mass * 11.0
			if dragging:
				force.y = 0
			else:
				force.y += mass * 9.8
			state.apply_force(force.limit_length(1100.0), arm)
		else:
			var response := clampf(1.0 / sqrt(maxf(mass, 1.0)), 0.35, 1.0)
			var acceleration := (error * 95.0 * response - state.linear_velocity * 19.0).limit_length(65 * response)
			state.linear_velocity = (state.linear_velocity + acceleration * state.step).limit_length(6.5 * response)
		var desired := hold_basis.get_rotation_quaternion()
		var current := state.transform.basis.orthonormalized().get_rotation_quaternion()
		var rotation_error := (desired * current.inverse()).normalized()
		if rotation_error.w < 0:
			rotation_error = -rotation_error
		var angle := rotation_error.get_angle()
		var target_angular := Vector3.ZERO
		if angle > 0.005:
			target_angular = rotation_error.get_axis() * minf(angle * 10, 1.5 if heavy() else 5.0)
		state.angular_velocity = state.angular_velocity.lerp(target_angular, minf(1, state.step * 12))

func _on_impact(_body: Node) -> void:
	if previous_speed > 0.8 and impact_cooldown <= 0:
		impact_cooldown = 0.2
		impact.volume_db = clampf(-24 + previous_speed * 2, -23, -12)
		impact.pitch_scale = 1.25 if is_tin else 0.82
		impact.play()
