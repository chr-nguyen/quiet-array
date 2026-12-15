extends Node
## Discovery uses emitter-space occlusion and camera visibility, never proximity alone.
var game: Node3D
var discovered := false
var message := ""
var message_time := 0.0

func _process(delta: float) -> void:
	message_time = maxf(0, message_time - delta)
	if message_time > 0:
		game.objective_label.text = message
	elif discovered:
		game.objective_label.text = "TAG 04: Pump shed lighting circuit.\nYour workspace is yours to rearrange.  F5 SAVE"
	else:
		game.objective_label.text = "STAFF NOTE: A brass tag slipped under the sofa.\nBackroom bulb is dim. Move sofa, light tag, X inspect."

func tell(words: String) -> void:
	message = words
	message_time = 5.0

func clear_path(from: Vector3, to: Vector3, excluded: Array[RID]) -> bool:
	var space := game.get_world_3d().direct_space_state
	# Glass remains a physical obstacle but transmits the inspection light.
	for i in range(12):
		var ray := PhysicsRayQueryParameters3D.create(from, to, 3, excluded)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			return true
		var mesh = hit.collider.get_parent()
		if mesh is MeshInstance3D and mesh.material_override is StandardMaterial3D and mesh.material_override.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			excluded.append(hit.rid)
		else:
			return false
	return false

func illuminated(item: PickupItem) -> bool:
	var sample := item.global_position
	for source in get_tree().get_nodes_in_group("investigation_lights"):
		if not source.is_visible_in_tree() or source.light_energy <= 0:
			continue
		var offset: Vector3 = sample - source.global_position
		var distance := offset.length()
		var reach: float = source.spot_range if source is SpotLight3D else source.omni_range
		if distance > reach or distance < 0.01:
			continue
		var angular := 1.0
		if source is SpotLight3D:
			var alignment: float = (-source.global_basis.z).dot(offset / distance)
			var edge := cos(deg_to_rad(source.spot_angle))
			angular = clampf((alignment - edge) / maxf(0.001, 1.0 - edge), 0, 1)
		if source.light_energy * angular * pow(1.0 - distance / reach, 2) < 0.08:
			continue
		var excluded: Array[RID] = [item.get_rid(), game.player.get_rid()]
		if source.get_parent() is PhysicsBody3D:
			excluded.append(source.get_parent().get_rid())
		if clear_path(source.global_position, sample, excluded):
			return true
	return false

func inspect() -> bool:
	var grabber = game.player.grabber
	grabber.update_focus()
	var item: PickupItem = grabber.held_item if is_instance_valid(grabber.held_item) else grabber.focused_item
	if not is_instance_valid(item) or not item.evidence:
		tell("Look at the brass maintenance tag, then press X.")
		return false
	if not clear_path(game.player.camera.global_position, item.global_position, [item.get_rid(), game.player.get_rid()]):
		tell("The tag is obscured. Move the obstruction first.")
		return false
	if not illuminated(item):
		tell("Too dark to read. Aim a flashlight or move a lamp.")
		return false
	discovered = true
	tell("BRASS TAG 04\nPump shed lighting circuit — keep access clear.")
	return true
