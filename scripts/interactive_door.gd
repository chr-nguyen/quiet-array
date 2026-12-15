extends AnimatableBody3D
## A hinged or sliding leaf. Small swept steps stop the motor at obstructions.
var persistent_id := ""
var display_name := "Door"
var closed_transform := Transform3D.IDENTITY
var open_angle := 0.0
var slide := Vector3.ZERO
var openness := 0.0
var target_open := false
var blocked := false
var blocked_by := ""
var ignored: Array[RID] = []
var leaf_size := Vector3.ONE
var leaf_center := Vector3.ZERO
var collider: CollisionShape3D
var roller := false
var visuals: Node3D

static func create(parent: Node3D, id: String, title: String, at: Vector3, size: Vector3, center: Vector3, material: Material, angle: float = 0, travel: Vector3 = Vector3.ZERO, initially_open: bool = false) -> AnimatableBody3D:
	var door := preload("res://scripts/interactive_door.gd").new()
	door.name = title
	door.persistent_id = id
	door.display_name = title
	door.position = at
	door.closed_transform = door.transform
	door.open_angle = angle
	door.slide = travel
	door.leaf_size = size
	door.leaf_center = center
	door.target_open = initially_open
	door.openness = 1.0 if initially_open else 0.0
	door.collider = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	door.collider.shape = shape
	door.collider.position = center
	door.add_child(door.collider)
	door.visuals = Node3D.new()
	door.add_child(door.visuals)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = center
	door.visuals.add_child(mesh)
	parent.add_child(door)
	door.restore(door.openness, initially_open)
	return door

func _ready() -> void:
	add_to_group("usable_doors")
	collision_layer = 1
	collision_mask = 7
	sync_to_physics = false

func pose(amount: float) -> Transform3D:
	var result := closed_transform
	result.basis = closed_transform.basis * Basis(Vector3.UP, open_angle * amount)
	result.origin += closed_transform.basis * slide * amount
	return result

func interact() -> void:
	target_open = not target_open
	blocked = false

func prompt() -> String:
	return "E  " + ("CLOSE" if target_open else "OPEN") + " / " + display_name.to_upper() + (" — BLOCKED" if blocked else "")

func restore(amount: float, opened: bool) -> void:
	openness = clampf(amount, 0, 1)
	target_open = opened
	transform = pose(openness)
	if roller:
		var fraction := lerpf(1.0, 0.12, openness)
		collider.shape.size.y = leaf_size.y * fraction
		collider.position.y = leaf_center.y + leaf_size.y * (1-fraction)*0.5
		visuals.scale.y = fraction
		visuals.position.y = (leaf_center.y + leaf_size.y*0.5) * (1-fraction)

func _physics_process(delta: float) -> void:
	var target := 1.0 if target_open else 0.0
	if is_equal_approx(openness, target):
		return
	var next := move_toward(openness, target, delta * 0.85)
	var parent_pose := get_parent_node_3d().global_transform
	var start := global_transform * collider.transform
	var end := parent_pose * pose(next) * collider.transform
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.collision_mask = 7
	var excluded: Array[RID] = ignored.duplicate()
	excluded.append(get_rid())
	query.exclude = excluded
	query.margin = 0.001
	# A roller retracts into its header; test the newly occupied strip when closing.
	if roller:
		var shape := BoxShape3D.new()
		var fraction := lerpf(1.0, 0.12, next)
		shape.size = Vector3(leaf_size.x, leaf_size.y*fraction, leaf_size.z)
		query.shape = shape
		end.origin = to_global(Vector3(leaf_center.x, leaf_center.y+leaf_size.y*(1-fraction)*0.5, leaf_center.z))
	query.transform = end
	var space := get_world_3d().direct_space_state
	var contacts := space.intersect_shape(query, 1)
	blocked = not contacts.is_empty()
	blocked_by = str(contacts[0].collider.get_path()) if blocked else ""
	if not blocked and not roller:
		query.transform = start
		query.motion = end.origin-start.origin
		blocked = space.cast_motion(query)[0] < 0.999
		if blocked:
			blocked_by = "motion sweep"
	if not blocked:
		restore(next, target_open)
