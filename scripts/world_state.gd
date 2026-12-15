extends Node
## Versioned, atomic world saves. Tests and capture runs never touch the player's save.
const VERSION := 1
const HOME_LAYOUT := 3
var game: Node3D
var enabled := false
var save_path := "user://arrangement-v1.json"
var elapsed := 0.0

func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture") or arg == "--fresh-world":
			enabled = false
	if enabled:
		load_world.call_deferred()

func _process(delta: float) -> void:
	if not enabled:
		return
	elapsed += delta
	if elapsed >= 30 and not game.player.posture.active() and not is_instance_valid(game.player.grabber.held_item) and not is_instance_valid(game.player.vehicle):
		elapsed = 0
		save_world(false)

func vector_data(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func transform_data(value: Transform3D) -> Dictionary:
	var q := value.basis.orthonormalized().get_rotation_quaternion()
	return {"position": vector_data(value.origin), "rotation": [q.x, q.y, q.z, q.w]}

func valid_numbers(value: Variant, count: int) -> bool:
	if not value is Array or value.size() != count:
		return false
	for number in value:
		if not (number is float or number is int) or not is_finite(float(number)) or absf(float(number)) > 10000:
			return false
	return true

func valid_transform(value: Variant) -> bool:
	if not value is Dictionary or not valid_numbers(value.get("position"), 3) or not valid_numbers(value.get("rotation"), 4):
		return false
	var q: Array = value.rotation
	return absf(Quaternion(q[0], q[1], q[2], q[3]).length_squared() - 1) < 0.01

func read_vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])

func read_transform(value: Dictionary) -> Transform3D:
	var q: Array = value.rotation
	return Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()), read_vector(value.position))

func save_world(announce: bool = true) -> bool:
	if game.player.posture.active():
		game.investigation.tell("Stand up or step off the ladder before saving.")
		return false
	if not enabled:
		return false
	if is_instance_valid(game.player.grabber.held_item):
		game.investigation.tell("Put down the held object before saving.")
		return false
	if is_instance_valid(game.player.vehicle):
		game.investigation.tell("Park and exit the truck before saving.")
		return false
	var objects := {}
	for item in get_tree().get_nodes_in_group("physical_props"):
		if objects.has(item.persistent_id):
			game.investigation.tell("Could not save: duplicate object identity.")
			return false
		var entry := transform_data(item.placement_transform if item.placement_pending else item.global_transform)
		entry["velocity"] = vector_data(item.linear_velocity)
		entry["angular"] = vector_data(item.angular_velocity)
		entry["sleeping"] = item.sleeping
		entry["safe"] = transform_data(item.safe_transform)
		if is_instance_valid(item.lamp):
			entry["light"] = item.lamp.visible
		objects[item.persistent_id] = entry
	var data := {"version": VERSION, "objects": objects, "player": transform_data(game.player.global_transform), "pitch": game.player.pitch, "flashlight": game.player.flashlight.visible, "focus": game.player.flashlight.spot_angle, "truck": transform_data(game.truck.global_transform), "headlights": game.truck.headlights_on, "discovered": game.investigation.discovered}
	data["home_layout"] = HOME_LAYOUT
	data["doors"] = {}
	for leaf in get_tree().get_nodes_in_group("usable_doors"):
		data.doors[leaf.persistent_id] = {"openness":leaf.openness,"open":leaf.target_open}
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		game.investigation.tell("Could not write the arrangement. Try saving again.")
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return false
	if FileAccess.file_exists(save_path):
		if DirAccess.copy_absolute(save_path, save_path + ".bak") != OK:
			return false
	if DirAccess.rename_absolute(save_path + ".tmp", save_path) != OK:
		game.investigation.tell("Could not replace the save. Your previous save is intact.")
		return false
	if announce:
		game.investigation.tell("Arrangement saved — furniture, contents and lights.")
	return true

func bedroom_prop(id: String) -> bool:
	# This furniture-only revision preserves garage storage and the rooftop lounge.
	for prefix in ["home_roof_","home_garage_","home_storage_","home_spare_","home_hardware_"]:
		if id.begins_with(prefix):
			return false
	return true

func load_world() -> bool:
	if game.player.posture.active():
		return false
	if not enabled or not FileAccess.file_exists(save_path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not valid_save(data):
		# Preserve the bad file and backup for recovery; never autosave over them.
		enabled = false
		game.investigation.tell("Save could not be read. Original file preserved; saving disabled.")
		return false
	game.player.grabber.drop()
	# The remodel replaces the old bedroom footprint. Keep other world arrangements,
	# and initialize only house furniture whose old positions now intersect fixtures.
	var remodeled: bool = data.get("home_layout",1) < HOME_LAYOUT
	for item in get_tree().get_nodes_in_group("physical_props"):
		if remodeled and item.persistent_id.begins_with("home_") and (data.get("home_layout",1)<2 or bedroom_prop(item.persistent_id)):
			item.place_at(item.home_transform)
			continue
		if not data.objects.has(item.persistent_id):
			continue
		var entry: Dictionary = data.objects[item.persistent_id]
		item.place_at(read_transform(entry))
		item.safe_transform = read_transform(entry.safe)
		item.pending_velocity = read_vector(entry.velocity)
		item.pending_angular = read_vector(entry.angular)
		item.pending_sleep = entry.sleeping
		if is_instance_valid(item.lamp):
			item.set_light(entry.get("light", true))
	game.player.global_transform = read_transform(data.player)
	if remodeled and preload("res://scripts/hills.gd").is_indoors(game.player.global_position) and game.player.global_position.y > 8.8:
		game.player.global_position = Vector3(117.4,9.10,-76.85)
	game.player.velocity = Vector3.ZERO
	game.player.pitch = clampf(data.pitch, -1.4, 1.4)
	game.player.flashlight.visible = data.flashlight
	game.player.flashlight.spot_angle = clampf(data.focus, 15, 30)
	game.truck.global_transform = read_transform(data.truck)
	game.truck.velocity = Vector3.ZERO
	game.truck.speed = 0
	game.truck.headlights_on = data.headlights
	for light in game.truck.headlights:
		light.visible = data.headlights
	for leaf in get_tree().get_nodes_in_group("usable_doors"):
		if data.get("doors",{}).has(leaf.persistent_id):
			var entry: Dictionary = data.doors[leaf.persistent_id]
			leaf.restore(entry.openness,entry.open)
	game.investigation.discovered = data.discovered
	game.investigation.tell("House remodel ready; other arrangements restored." if remodeled else "Your arrangement has been restored.")
	return true

func valid_save(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != VERSION or not data.get("objects") is Dictionary:
		return false
	var layout: Variant = data.get("home_layout",1)
	if not (layout is int or layout is float):
		return false
	# JSON numbers are floats; numeric comparison accepts an integral 2.0 too.
	if layout != 1 and layout != 2 and layout != HOME_LAYOUT:
		return false
	if not valid_transform(data.get("player")) or not valid_transform(data.get("truck")):
		return false
	if not valid_numbers([data.get("pitch"), data.get("focus")], 2):
		return false
	for key in ["flashlight", "headlights", "discovered"]:
		if not data.get(key) is bool:
			return false
	if not data.get("doors",{}) is Dictionary:
		return false
	for entry in data.get("doors",{}).values():
		if not entry is Dictionary or not valid_numbers([entry.get("openness")],1) or not entry.get("open") is bool:
			return false
		if entry.openness < 0 or entry.openness > 1:
			return false
	for entry in data.objects.values():
		if not valid_transform(entry) or not valid_transform(entry.get("safe")):
			return false
		if not valid_numbers(entry.get("velocity"), 3) or not valid_numbers(entry.get("angular"), 3) or not entry.get("sleeping") is bool:
			return false
		if entry.has("light") and not entry.light is bool:
			return false
	return true
