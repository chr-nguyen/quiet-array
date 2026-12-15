extends Node
## Ray selection, physical carrying, and validated placement on supporting surfaces.

const REACH := 2.7
var player: CharacterBody3D
var camera: Camera3D
var held_item: PickupItem
var focused_item: PickupItem
var focused_door: AnimatableBody3D
var hold_distance := 1.15
var hold_yaw := 0.0
var placement_valid := false
var placement_transform := Transform3D.IDENTITY
var ghost: Node3D
var hold_basis := Basis.IDENTITY
var drag_height := 0.0
var queued_interact := false
var queued_drop := false
var queued_rotate := false

func _ready() -> void:
	ghost = Node3D.new()
	ghost.name = "PlacementPreview"
	ghost.top_level = true
	ghost.visible = false
	add_child(ghost)

func build_preview() -> void:
	for child in ghost.get_children():
		child.free()
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.56, 0.86, 0.64, 0.28)
	for child in held_item.get_children():
		if child is MeshInstance3D:
			var preview := MeshInstance3D.new()
			preview.mesh = child.mesh
			preview.transform = child.transform
			preview.material_override = material
			preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost.add_child(preview)

func rotate_held(motion: Vector2) -> void:
	if not is_instance_valid(held_item):
		return
	hold_basis = Basis(Vector3.UP, -motion.x * 0.008) * hold_basis
	hold_basis = Basis(camera.global_basis.x.normalized(), -motion.y * 0.008) * hold_basis
	hold_basis = hold_basis.orthonormalized()

func _unhandled_input(event: InputEvent) -> void:
	if not player.mouse_captured or player.test_mode or is_instance_valid(player.vehicle):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			queued_interact = true
		if event.physical_keycode == KEY_G:
			queued_drop = true
		if event.physical_keycode == KEY_R:
			queued_rotate = true
		if event.physical_keycode == KEY_T and is_instance_valid(held_item):
			hold_basis = Basis(Vector3.UP, held_item.global_rotation.y)
		if event.physical_keycode == KEY_C and is_instance_valid(held_item) and held_item.heavy():
			held_item.dragging = not held_item.dragging
			drag_height = held_item.to_global(held_item.grab_local).y
		if event.physical_keycode == KEY_L:
			var target: PickupItem = held_item if is_instance_valid(held_item) else focused_item
			if is_instance_valid(target):
				target.toggle_light()
	if event is InputEventMouseButton and event.pressed and is_instance_valid(held_item):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			hold_distance = clampf(hold_distance + 0.12, 0.65, 2.0)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			hold_distance = clampf(hold_distance - 0.12, 0.65, 2.0)

func _physics_process(_delta: float) -> void:
	if player.posture.active():
		queued_interact = false
		queued_drop = false
		queued_rotate = false
		return
	update_focus()
	if queued_rotate and is_instance_valid(held_item):
		hold_yaw += PI / 4
		hold_basis = Basis(Vector3.UP, PI / 4) * hold_basis
	if queued_drop:
		drop()
	if is_instance_valid(held_item):
		# Pulling is performed in the rigid body's integrator, never by teleporting.
		held_item.hold_target = camera.global_position - camera.global_basis.z * hold_distance
		held_item.hold_yaw = hold_yaw
		held_item.hold_basis = hold_basis
		if held_item.dragging:
			held_item.hold_target.y = drag_height
		if held_item.to_global(held_item.grab_local).distance_to(camera.global_position) > REACH + 0.6:
			drop()
	update_placement()
	if queued_interact:
		if player.posture.mount():
			pass
		elif is_instance_valid(focused_door):
			focused_door.interact()
		elif is_instance_valid(held_item):
			try_place()
		else:
			try_grab()
	queued_interact = false
	queued_drop = false
	queued_rotate = false

func view_hit() -> Dictionary:
	var excluded: Array[RID] = [player.get_rid()]
	if is_instance_valid(held_item):
		excluded.append(held_item.get_rid())
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * REACH, 3, excluded)
	return player.get_world_3d().direct_space_state.intersect_ray(query)

func update_focus() -> void:
	focused_item = null
	focused_door = null
	var hit := view_hit()
	if not hit.is_empty() and hit.collider.is_in_group("usable_doors"):
		focused_door = hit.collider
	if is_instance_valid(held_item):
		return
	if not hit.is_empty() and hit.collider is PickupItem:
		focused_item = hit.collider

func try_grab() -> bool:
	if player.posture.active():
		return false
	if is_instance_valid(held_item):
		return false
	update_focus()
	if not is_instance_valid(focused_item):
		return false
	held_item = focused_item
	held_item.begin_hold(player)
	hold_yaw = held_item.global_rotation.y
	hold_basis = held_item.global_basis.orthonormalized()
	var hit := view_hit_for_grab()
	if held_item.heavy() and not hit.is_empty():
		held_item.grab_local = held_item.to_local(hit.position)
	var anchor := held_item.to_global(held_item.grab_local)
	drag_height = anchor.y
	hold_distance = clampf(camera.global_position.distance_to(anchor), 0.65, 2.0)
	build_preview()
	focused_item = null
	return true

func view_hit_for_grab() -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * REACH, 3, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(query)

func drop() -> void:
	if is_instance_valid(held_item):
		held_item.release()
	held_item = null
	placement_valid = false
	ghost.visible = false

func update_placement() -> void:
	placement_valid = false
	ghost.visible = false
	if not is_instance_valid(held_item):
		return
	var hit := view_hit()
	if hit.is_empty() or hit.normal.dot(Vector3.UP) < 0.85:
		return
	var lowest := INF
	for i in range(8):
		lowest = minf(lowest, (hold_basis * held_item.local_bounds.get_endpoint(i)).y)
	var candidate := Transform3D(hold_basis, hit.position + Vector3.UP * (-lowest + 0.018))
	if not can_place_at(candidate):
		return
	placement_valid = true
	placement_transform = candidate
	ghost.global_transform = candidate
	ghost.visible = player.mouse_captured and not player.test_mode

func can_place_at(candidate: Transform3D) -> bool:
	if not is_instance_valid(held_item):
		return false
	var space := player.get_world_3d().direct_space_state
	var start := held_item.global_transform
	var angle := start.basis.get_rotation_quaternion().angle_to(candidate.basis.get_rotation_quaternion())
	var steps := maxi(1, ceili(angle / 0.06))
	# Sweeps cover translation; an inflated shape conservatively covers each rotation arc.
	var arc_margin := held_item.dimensions.length() * 0.5 * angle / steps
	for collider in held_item.collision_shapes():
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = collider.shape
		query.collision_mask = 7
		query.exclude = [held_item.get_rid()]
		query.margin = 0.004
		query.transform = candidate * collider.transform
		if not space.intersect_shape(query, 1).is_empty():
			return false
		for step in range(steps):
			var a := start.interpolate_with(candidate, float(step) / steps) * collider.transform
			var b := start.interpolate_with(candidate, float(step + 1) / steps) * collider.transform
			query.transform = a
			query.margin = 0.004 + arc_margin
			query.motion = b.origin - a.origin
			if arc_margin > 0.01 and not space.intersect_shape(query, 1).is_empty():
				return false
			var safe := space.cast_motion(query)
			if safe[0] < 0.995:
				return false
	return true

func try_place() -> bool:
	update_placement()
	if not placement_valid:
		return false
	held_item.place_at(placement_transform)
	held_item = null
	placement_valid = false
	ghost.visible = false
	return true

func prompt() -> String:
	var posture_prompt: String = player.posture.prompt()
	if not posture_prompt.is_empty():
		return posture_prompt
	if is_instance_valid(focused_door):
		return focused_door.prompt()
	if is_instance_valid(held_item):
		var action := "E  PLACE" if placement_valid else "AIM AT A CLEAR SURFACE"
		var mode := "  /  " + ("DRAG" if held_item.dragging else "LIFT") if held_item.heavy() else ""
		var extra := "  C DRAG/LIFT" if held_item.heavy() else ("  L LIGHT" if is_instance_valid(held_item.lamp) else "")
		return held_item.display_name.to_upper() + mode + "  /  " + action + "\nG DROP  R TURN  RMB+MOUSE ROTATE  T UPRIGHT" + extra
	if is_instance_valid(focused_item):
		var extra := "  /  L LIGHT" if is_instance_valid(focused_item.lamp) else ("  /  X INSPECT" if focused_item.evidence else "")
		return "E  " + ("MOVE" if focused_item.heavy() else "PICK UP") + "  /  " + focused_item.display_name.to_upper() + extra
	return ""
