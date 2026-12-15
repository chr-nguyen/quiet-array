extends RefCounted
## Turns existing original geometry into coherent rigid bodies, preserving cavities.

static func assemble(host: Node3D, first: int, id: String, title: String, weight: float) -> PickupItem:
	var pieces: Array[Node3D] = []
	var bounds := AABB()
	var initialized := false
	for i in range(first, host.get_child_count()):
		var piece = host.get_child(i)
		if not piece is Node3D:
			continue
		pieces.append(piece)
		if piece is MeshInstance3D:
			var box: AABB = piece.transform * piece.mesh.get_aabb()
			bounds = bounds.merge(box) if initialized else box
			initialized = true
	var item := PickupItem.new()
	item.name = id
	item.persistent_id = id
	item.display_name = title
	item.mass = weight
	item.position = bounds.get_center()
	item.dimensions = bounds.size
	item.local_bounds = AABB(-bounds.size * 0.5, bounds.size)
	for piece in pieces:
		for body in piece.get_children():
			if body is StaticBody3D:
				for shape in body.get_children():
					if shape is CollisionShape3D:
						var collision := CollisionShape3D.new()
						collision.shape = shape.shape.duplicate()
						collision.shape.margin = 0.005
						collision.transform = Transform3D(Basis.IDENTITY, -item.position) * piece.transform * body.transform * shape.transform
						item.add_child(collision)
				body.free()
		if piece is MeshInstance3D and piece.material_override is StandardMaterial3D:
			piece.material_override = piece.material_override.duplicate()
			piece.material_override.uv1_world_triplanar = false
		host.remove_child(piece)
		piece.position -= item.position
		item.add_child(piece)
	if item.collision_shapes().is_empty():
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		collision.shape = shape
		item.add_child(collision)
	item.body_shape = item.collision_shapes()[0].shape
	host.add_child(item)
	return item

static func crate(host: Node3D, at: Vector3) -> PickupItem:
	var start := host.get_child_count()
	host._box("Crate floor", Vector3(0.72, 0.07, 0.55), at + Vector3(0, 0.035, 0), "bark")
	for x in [-0.325, 0.325]:
		host._box("Crate side", Vector3(0.07, 0.43, 0.55), at + Vector3(x, 0.25, 0), "bark")
	for z in [-0.24, 0.24]:
		host._box("Crate end", Vector3(0.58, 0.43, 0.07), at + Vector3(0, 0.25, z), "bark")
	return assemble(host, start, "backroom_crate", "Open wooden crate", 4.0)

static func work_light(host: Node3D, at: Vector3) -> PickupItem:
	var start := host.get_child_count()
	host._box("Work light foot", Vector3(0.40, 0.07, 0.34), at + Vector3(0, 0.035, 0), "metal")
	host._box("Work light stem", Vector3(0.07, 0.25, 0.07), at + Vector3(0, 0.19, 0), "metal")
	host._box("Work light housing", Vector3(0.38, 0.28, 0.13), at + Vector3(0, 0.37, 0), "yellow")
	host._box("Work light lens", Vector3(0.30, 0.20, 0.015), at + Vector3(0, 0.37, -0.075), "lamp", false)
	var item := assemble(host, start, "portable_work_light", "Portable work light", 2.5)
	var light := SpotLight3D.new()
	light.position = Vector3(0, 0.37, -0.10) + at - item.position
	light.spot_range = 12
	light.spot_angle = 42
	light.spot_angle_attenuation = 1.2
	light.light_energy = 2.2
	light.light_color = Color("ffe3b5")
	light.shadow_enabled = true
	item.add_child(light)
	light.add_to_group("investigation_lights")
	item.lamp = light
	for child in item.get_children():
		if child is MeshInstance3D and child.name == "Work light lens":
			item.lens = child.material_override
	item.set_light(false)
	return item
