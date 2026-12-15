extends CharacterBody3D
## Deliberately forgiving arcade handling, with a seated first-person camera.
const TownBoundary = preload("res://scripts/town_boundary.gd")
var town_refusal := false
const MAX_SPEED := 11.0
const REVERSE_SPEED := 4.0
const WHEELBASE := 1.9
const MAX_STEP_HEIGHT := 0.20
const SEAT := Vector3(0.39, 1.43, -0.48)
const LOOK_LIMIT := PI
var driver: CharacterBody3D
var camera: Camera3D
var rear_mirror: Node3D
var speed := 0.0
var steering := 0.0
var look_yaw := 0.0
var look_pitch := -0.08
var headlights_on := true
var headlights: Array[SpotLight3D] = []
var wheels: Array[Node3D] = []
var steering_wheel: Node3D
var cab_doors: Array[AnimatableBody3D] = []
var speed_label: Label3D
var speed_needle: Node3D
var tail_lenses: Array[StandardMaterial3D] = []
var reverse_lenses: Array[StandardMaterial3D] = []
var engine: AudioStreamPlayer3D
var test_mode := false
var test_throttle := 0.0
var test_steer := 0.0
var test_brake := false
var exit_message := ""
var mats: Dictionary = {}
var collider: CollisionShape3D

func _ready() -> void:
	name = "IvoryKeiTruck"
	collision_layer = 1
	collision_mask = 7
	floor_snap_length = 0.65
	floor_max_angle = deg_to_rad(35)
	floor_constant_speed = true
	floor_stop_on_slope = true
	collider = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.42, 1.73, 3.18)
	collider.shape = shape
	collider.position.y = 0.875
	add_child(collider)
	for entry in [["paint", "d8d9cf"], ["edge", "8b9290"], ["rubber", "171c1d"], ["dash", "343c3b"], ["seat", "52605b"], ["steel", "8a9693"], ["white", "ddd9be"], ["red", "ce513b"], ["bed", "a7aea5"], ["plate", "d9b94b"], ["lens", "c4d8dc"]]:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(entry[1])
		material.roughness = 0.85
		mats[entry[0]] = material
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.34,0.48,0.50,0.10)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["glass"] = glass
	mats["paint"].cull_mode = BaseMaterial3D.CULL_DISABLED
	preload("res://scripts/art_direction.gd").truck_materials(mats)
	_build_body()
	camera = Camera3D.new()
	camera.name = "DriverCamera"
	camera.position = SEAT
	camera.near = 0.04
	camera.far = 220
	camera.fov = 82
	add_child(camera)
	camera.rotation.x = look_pitch
	rear_mirror = preload("res://scripts/rear_view_mirror.gd").new()
	rear_mirror.name = "RearViewMirror"
	add_child(rear_mirror)
	engine = AudioStreamPlayer3D.new()
	engine.stream = load("res://assets/audio/kei-engine.wav")
	engine.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	engine.stream.loop_end = engine.stream.data.size() / 2
	engine.position = Vector3(0, 0.5, -0.6)
	engine.bus = "Effects"
	engine.unit_size = 3
	engine.max_distance = 35
	engine.volume_db = -18
	add_child(engine)

func _box(label: String, size: Vector3, at: Vector3, mat: String, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mats[mat]
	node.position = at
	parent.add_child(node)
	return node

func _panel(label: String, points: PackedVector3Array, mat: String) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,1,2,0,2,3]:
		surface.add_vertex(points[i])
	surface.generate_normals()
	var panel := MeshInstance3D.new()
	panel.name = label
	panel.mesh = surface.commit()
	panel.material_override = mats[mat]
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	return panel

func _cab_side(x: float) -> void:
	# Sheet metal wraps around the front wheel, rather than covering its upper half.
	var outline := PackedVector2Array([Vector2(-1.61,0.39),Vector2(-1.61,1.16),Vector2(-0.18,1.16),Vector2(-0.18,0.39),Vector2(-0.68,0.39)])
	for i in range(9):
		var angle := i*PI/8
		outline.append(Vector2(-1.03+cos(angle)*0.35,0.30+sin(angle)*0.35))
	outline.append(Vector2(-1.38,0.39))
	var indices := Geometry2D.triangulate_polygon(outline)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in indices:
		surface.add_vertex(Vector3(x,outline[i].y,outline[i].x))
	surface.generate_normals()
	var panel := MeshInstance3D.new()
	panel.name = "Pressed cab side with wheel arch"
	panel.mesh = surface.commit()
	panel.material_override = mats["paint"]
	add_child(panel)
	for i in range(8):
		var a := i*PI/8
		var b := (i+1)*PI/8
		var start := Vector3(x,0.30+sin(a)*0.35,-1.03+cos(a)*0.35)
		var end := Vector3(x,0.30+sin(b)*0.35,-1.03+cos(b)*0.35)
		var trim := _box("Wheel arch lip",Vector3(0.045,start.distance_to(end)+0.015,0.045),(start+end)*0.5,"edge")
		trim.quaternion = Quaternion(Vector3.UP,(end-start).normalized())

func _build_body() -> void:
	# Original compact delivery kei: ivory panels, dark bumpers and a pressed steel bed.
	# Inspired by the proportions and restrained detail in Easy Delivery Co.
	_box("Chassis", Vector3(1.30, 0.18, 3.16), Vector3(0, 0.34, 0), "rubber")
	_box("Cab floor pan", Vector3(1.38, 0.12, 1.42), Vector3(0, 0.65, -0.87), "paint")
	# Chamfered front corners give the cab a formed-metal silhouette.
	_box("Cab front press",Vector3(1.29,0.59,0.09),Vector3(0,0.88,-1.60),"paint")
	for side in [-1,1]:
		_panel("Cab corner fold",PackedVector3Array([Vector3(side*0.645,0.585,-1.645),Vector3(side*0.73,0.585,-1.49),Vector3(side*0.73,1.175,-1.49),Vector3(side*0.645,1.175,-1.645)]),"paint")
	_box("Black impact bumper",Vector3(1.47,0.17,0.18),Vector3(0,0.46,-1.63),"rubber")
	_box("Bumper upper seam",Vector3(1.44,0.025,0.19),Vector3(0,0.56,-1.63),"edge")
	_box("Recessed grille surround",Vector3(0.76,0.16,0.03),Vector3(0,0.95,-1.66),"rubber")
	for y in [0.90,0.94,0.98]:
		_box("Grille horizontal slat",Vector3(0.72,0.013,0.025),Vector3(0,y,-1.68),"steel")
	_box("Kei license plate",Vector3(0.29,0.15,0.03),Vector3(0,0.45,-1.735),"plate")
	_label("09 · 17",Vector3(0,0.45,-1.754),PI,0.0025,Color("303c3d"))
	_box("Cab roof", Vector3(1.49, 0.065, 1.32), Vector3(0, 1.80, -0.78), "paint")
	_box("Cab headliner", Vector3(1.36, 0.025, 1.18), Vector3(0, 1.75, -0.77), "seat")
	_box("Cab back lower", Vector3(1.48, 0.82, 0.09), Vector3(0, 0.91, -0.15), "paint")
	_box("Cab back header", Vector3(1.48, 0.14, 0.09), Vector3(0, 1.70, -0.15), "paint")
	for x in [-0.72, 0.72]:
		var first_piece := get_child_count()
		_cab_side(x)
		var pillar := _box("Raked windshield pillar", Vector3(0.075, 0.69, 0.075), Vector3(x, 1.46, -1.465), "paint")
		pillar.rotation.x = 0.39
		_box("B pillar", Vector3(0.09, 0.76, 0.09), Vector3(x, 1.42, -0.15), "paint")
		_box("Door swage shadow",Vector3(0.014,0.018,1.05),Vector3(x+signf(x)*0.01,0.96,-0.83),"edge")
		_box("Door lower pressing",Vector3(0.018,0.11,0.47),Vector3(x+signf(x)*0.012,0.75,-0.44),"paint")
		_box("Upper door drip rail",Vector3(0.075,0.032,1.13),Vector3(x,1.77,-0.77),"edge")
		_label("LAST LIGHT\nSERVICE 09",Vector3(x+signf(x)*0.018,0.84,-0.68),signf(x)*PI/2,0.0017,Color("56635e"))
		_panel("Cab side glazing",PackedVector3Array([Vector3(x,1.16,-1.55),Vector3(x,1.16,-0.22),Vector3(x,1.74,-0.22),Vector3(x,1.74,-1.31)]),"glass")
		_box("Door inner panel", Vector3(0.025, 0.37, 1.18), Vector3(x-signf(x)*0.05, 0.91, -0.84), "dash")
		_box("Window sill", Vector3(0.09, 0.035, 1.32), Vector3(x, 1.13, -0.84), "rubber")
		_box("Door handle", Vector3(0.035, 0.035, 0.17), Vector3(x+signf(x)*0.055, 1.02, -0.40), "rubber")
		_box("Mirror arm", Vector3(0.19, 0.025, 0.025), Vector3(x+signf(x)*0.08, 1.24, -1.30), "rubber")
		_box("Wing mirror", Vector3(0.08, 0.23, 0.15), Vector3(x+signf(x)*0.18, 1.27, -1.30), "dash")
		_box("Mirror face", Vector3(0.075, 0.16, 0.02), Vector3(x+signf(x)*0.18, 1.27, -1.20), "steel")
		var pieces: Array[Node3D] = []
		for index in range(first_piece,get_child_count()):
			var piece := get_child(index) as Node3D
			if not String(piece.name).begins_with("Raked windshield pillar") and not String(piece.name).begins_with("B pillar"):
				pieces.append(piece)
		var leaf := preload("res://scripts/interactive_door.gd").create(self,"truck_door_"+str(signf(x)),"Truck door",Vector3(x+signf(x)*0.025,0,-1.51),Vector3(0.07,1.12,1.22),Vector3(0,1.14,0.64),mats["glass"],signf(x)*deg_to_rad(68))
		# Replace the factory pane with the shaped cab skin and attached fittings.
		leaf.visuals.get_child(0).free()
		for piece in pieces:
			piece.reparent(leaf.visuals,true)
		leaf.ignored.append(get_rid())
		add_collision_exception_with(leaf)
		leaf.add_collision_exception_with(self)
		cab_doors.append(leaf)
	_panel("Sloped one-piece windshield",PackedVector3Array([Vector3(-0.68,1.16,-1.60),Vector3(0.68,1.16,-1.60),Vector3(0.68,1.76,-1.35),Vector3(-0.68,1.76,-1.35)]),"glass")
	_panel("Cab rear window",PackedVector3Array([Vector3(-0.62,1.32,-0.145),Vector3(0.62,1.32,-0.145),Vector3(0.62,1.63,-0.145),Vector3(-0.62,1.63,-0.145)]),"glass")
	_box("Lower intake",Vector3(0.53,0.075,0.03),Vector3(0,0.68,-1.66),"rubber")
	_box("Small maker badge",Vector3(0.09,0.025,0.025),Vector3(0,1.10,-1.66),"steel")
	# Thin windshield seals and wipers retain a clear seated view.
	_box("Windshield rubber base", Vector3(1.40, 0.045, 0.04), Vector3(0, 1.13, -1.54), "rubber")
	for x in [-0.34, 0.34]:
		_box("Wiper", Vector3(0.38, 0.018, 0.018), Vector3(x, 1.16, -1.55), "rubber").rotation.z = 0.10
		_box("Seat cushion", Vector3(0.55, 0.15, 0.50), Vector3(x, 0.73, -0.60), "seat")
		_box("Seat back", Vector3(0.55, 0.63, 0.14), Vector3(x, 1.03, -0.29), "seat")
		_box("Headrest", Vector3(0.29, 0.21, 0.10), Vector3(x, 1.40, -0.28), "seat")
	_box("Dashboard", Vector3(1.33, 0.19, 0.30), Vector3(0, 1.04, -1.31), "dash")
	_box("Glove box", Vector3(0.46, 0.14, 0.015), Vector3(-0.37, 1.02, -1.15), "rubber")
	_box("Instrument binnacle",Vector3(0.40,0.20,0.08),Vector3(0.39,1.15,-1.21),"rubber")
	_build_instruments()
	speed_label = Label3D.new()
	speed_label.position = Vector3(0.50, 1.15, -1.158)
	speed_label.font_size = 28
	speed_label.pixel_size = 0.0014
	speed_label.modulate = Color("c4dca4")
	speed_label.outline_size = 0
	add_child(speed_label)
	_box("Radio", Vector3(0.20, 0.08, 0.02), Vector3(0, 1.06, -1.145), "rubber")
	_box("Gear stick", Vector3(0.035, 0.29, 0.035), Vector3(0, 0.81, -0.75), "steel")
	_box("Gear knob", Vector3(0.075, 0.065, 0.075), Vector3(0, 0.97, -0.75), "rubber")
	var column := Node3D.new()
	column.name = "Steering column"
	column.position = Vector3(0.39, 1.05, -0.98)
	column.rotation.x = deg_to_rad(65)
	add_child(column)
	steering_wheel = Node3D.new()
	column.add_child(steering_wheel)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.155
	torus.outer_radius = 0.185
	torus.rings = 16
	torus.ring_segments = 6
	rim.mesh = torus
	rim.material_override = mats["rubber"]
	steering_wheel.add_child(rim)
	_box("Wheel spoke", Vector3(0.33, 0.025, 0.035), Vector3.ZERO, "rubber", steering_wheel)
	_box("Wheel hub", Vector3(0.09, 0.04, 0.08), Vector3.ZERO, "rubber", steering_wheel)
	_box("Cargo bed floor",Vector3(1.45,0.09,1.69),Vector3(0,0.64,0.78),"bed")
	for i in range(11):
		_box("Pressed bed channel",Vector3(0.025,0.014,1.55),Vector3(-0.60+i*0.12,0.692,0.79),"edge")
	for x in [-0.72,0.72]:
		_box("Bed lower sill",Vector3(0.075,0.075,1.75),Vector3(x,0.65,0.77),"edge")
		_box("Rear wheel splash guard",Vector3(0.10,0.075,0.74),Vector3(x,0.61,1.03),"paint")
	for x in [-0.72, 0.72]:
		_box("Drop side", Vector3(0.065, 0.36, 1.75), Vector3(x, 0.85, 0.77), "paint")
		_box("Bed top rail", Vector3(0.08, 0.05, 1.76), Vector3(x, 1.05, 0.77), "paint")
		for z in [0.05, 1.48]:
			_box("Bed latch", Vector3(0.035, 0.12, 0.08), Vector3(x+signf(x)*0.04, 0.88, z), "steel")
	for x in [-0.62,0.62]:
		_box("Cab cargo guard upright",Vector3(0.045,0.65,0.045),Vector3(x,1.30,-0.03),"paint")
	_box("Cab cargo guard rail",Vector3(1.30,0.05,0.05),Vector3(0,1.62,-0.03),"paint")
	for z in [0.25,0.75,1.25]:
		for x in [-0.74,0.74]:
			_box("Drop-side pressed rib",Vector3(0.025,0.22,0.045),Vector3(x,0.85,z),"edge")
	for x in [-0.50,0.50]:
		_box("Tailgate hinge",Vector3(0.18,0.055,0.07),Vector3(x,0.69,1.67),"steel")
	for x in [-0.7,0.7]:
		_box("Rear mud flap",Vector3(0.23,0.27,0.035),Vector3(x,0.24,1.38),"rubber")
	_box("Rear kei plate",Vector3(0.30,0.15,0.025),Vector3(0,0.46,1.73),"plate")
	_box("Tailgate", Vector3(1.46, 0.36, 0.07), Vector3(0, 0.85, 1.62), "paint")
	_box("Rear bumper", Vector3(1.44, 0.12, 0.09), Vector3(0, 0.40, 1.67), "rubber")
	for x in [-0.50, 0.50]:
		_box("Headlamp black gasket",Vector3(0.34,0.23,0.028),Vector3(x,0.98,-1.655),"rubber")
		var headlamp := _box("Square headlamp",Vector3(0.28,0.18,0.035),Vector3(x,0.98,-1.68),"lens")
		var head_material := mats["lens"].duplicate() as StandardMaterial3D
		head_material.emission_enabled = true
		head_material.emission = Color("ffe8b4")
		head_material.emission_energy_multiplier = 0.65
		headlamp.material_override = head_material
		headlamp.set_meta("headlamp_lens",true)
		_box("Amber indicator",Vector3(0.21,0.065,0.03),Vector3(x,0.79,-1.68),"plate")
		_box("Rear lamp gasket",Vector3(0.30,0.14,0.035),Vector3(x,0.53,1.68),"rubber")
		var tail := _box("Tail lamp",Vector3(0.18,0.10,0.04),Vector3(x+signf(x)*0.035,0.53,1.70),"red")
		var tail_material := mats["red"].duplicate() as StandardMaterial3D
		tail_material.emission_enabled = true
		tail_material.emission = Color("ff3720")
		tail.material_override = tail_material
		tail_lenses.append(tail_material)
		var reversing := _box("Reverse lamp",Vector3(0.07,0.10,0.04),Vector3(x-signf(x)*0.10,0.53,1.70),"white")
		var reverse_material := mats["white"].duplicate() as StandardMaterial3D
		reverse_material.emission = Color("fff0d2")
		reverse_material.emission_energy_multiplier = 0.8
		reversing.material_override = reverse_material
		reverse_lenses.append(reverse_material)
		var light := SpotLight3D.new()
		light.position = Vector3(x, 0.94, -1.72)
		light.rotation.x = -0.06
		light.light_color = Color("ffe9b7")
		light.light_energy = 2.5
		light.spot_range = 38
		light.spot_angle = 32
		light.shadow_enabled = true
		light.add_to_group("investigation_lights")
		add_child(light)
		headlights.append(light)
	for z in [-1.03, 1.03]:
		for x in [-0.72, 0.72]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, 0.30, z)
			add_child(pivot)
			wheels.append(pivot)
			var tire := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.29
			cylinder.bottom_radius = 0.29
			cylinder.height = 0.21
			cylinder.radial_segments = 12
			tire.mesh = cylinder
			tire.material_override = mats["rubber"]
			tire.rotation.z = PI/2
			pivot.add_child(tire)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.145
			hub_mesh.bottom_radius = 0.145
			hub_mesh.height = 0.22
			hub_mesh.radial_segments = 8
			hub.mesh = hub_mesh
			hub.material_override = mats["steel"]
			hub.rotation.z = PI/2
			pivot.add_child(hub)
			for bolt in range(6):
				var a := bolt*TAU/6
				_box("Steel wheel vent",Vector3(0.012,0.045,0.045),Vector3(signf(x)*0.12,sin(a)*0.10,cos(a)*0.10),"rubber",pivot)

func near_door(person: CharacterBody3D) -> bool:
	if is_instance_valid(driver) or absf(speed) > 0.3:
		return false
	var door_at := to_global(Vector3(0.9, 1.15, -0.55))
	if person.camera.global_position.distance_to(door_at) > 2.1:
		return false
	var query := PhysicsRayQueryParameters3D.create(person.camera.global_position, door_at, 3, door_exclusions(person))
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func enter(person: CharacterBody3D) -> bool:
	if person.posture.active() or not near_door(person) or is_instance_valid(person.grabber.held_item):
		return false
	for leaf in cab_doors:
		leaf.target_open = false
	driver = person
	driver.vehicle = self
	driver.velocity = Vector3.ZERO
	driver.collision_layer = 0
	driver.collision_mask = 0
	driver.grabber.set_physics_process(false)
	driver.grabber.ghost.visible = false
	driver.footstep.stop()
	driver.flashlight.visible = false
	center_view()
	camera.make_current()
	engine.play()
	exit_message = ""
	return true

func try_exit() -> bool:
	if not is_instance_valid(driver):
		return false
	if absf(speed) > 0.3 or not is_on_floor():
		exit_message = "Stop the truck before getting out"
		return false
	var space := get_world_3d().direct_space_state
	for side in [1.0, -1.0]:
		var at := to_global(Vector3(side*1.28, 0.6, -0.50))
		var ground_query := PhysicsRayQueryParameters3D.create(at+Vector3.UP, at-Vector3.UP*2, 1, door_exclusions(driver))
		var hit := space.intersect_ray(ground_query)
		if hit.is_empty() or hit.normal.y < 0.75:
			continue
		var feet: Vector3 = hit.position+Vector3.UP*0.04
		var path := PhysicsRayQueryParameters3D.create(camera.global_position, feet+Vector3.UP*1.0, 3, door_exclusions(driver))
		if not space.intersect_ray(path).is_empty():
			continue
		var clearance := PhysicsShapeQueryParameters3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.29
		capsule.height = 1.75
		clearance.shape = capsule
		clearance.transform.origin = feet+Vector3.UP*0.9
		clearance.collision_mask = 3
		clearance.exclude = [driver.get_rid()]
		if not space.intersect_shape(clearance).is_empty():
			continue
		driver.global_position = feet
		driver.rotation = Vector3(0, rotation.y, 0)
		driver.pitch = 0
		driver.velocity = Vector3.ZERO
		driver.collision_layer = 4
		driver.collision_mask = 3
		driver.vehicle = null
		driver.grabber.set_physics_process(true)
		driver.camera.make_current()
		driver = null
		engine.stop()
		speed = 0
		exit_message = ""
		return true
	exit_message = "Both doors are blocked — move to a clear space"
	return false

func center_view() -> void:
	look_yaw = 0
	look_pitch = -0.08
	camera.position = SEAT
	camera.rotation = Vector3(look_pitch, 0, 0)

func look(relative: Vector2) -> void:
	look_yaw = clampf(look_yaw-relative.x*0.0025, -LOOK_LIMIT, LOOK_LIMIT)
	look_pitch = clampf(look_pitch-relative.y*0.0025, -0.85, 0.55)
	camera.rotation = Vector3(look_pitch, look_yaw, 0)
	# A small shoulder lean clears the headrest while keeping the eye in the cab.
	var lean := smoothstep(deg_to_rad(75),deg_to_rad(145),absf(look_yaw))
	camera.position = SEAT + Vector3(-0.30*lean if look_yaw > 0 else 0,0.14*lean,0)

func toggle_lights() -> void:
	headlights_on = not headlights_on
	for light in headlights:
		light.visible = headlights_on

func prompt(person: CharacterBody3D) -> String:
	if is_instance_valid(driver):
		return (TownBoundary.MESSAGE+"\n" if town_refusal else (exit_message + "\n" if not exit_message.is_empty() else "")) + "W / S  DRIVE / REVERSE   A / D  STEER   SPACE  BRAKE   V  EXIT\nMOUSE  LOOK / CHECK BEHIND   R  LOOK FORWARD   F  HEADLIGHTS"
	if near_door(person):
		return "Put down the held item before driving" if is_instance_valid(person.grabber.held_item) else "V  DRIVE KEI TRUCK"
	return ""

func _try_low_step(motion: Vector3) -> bool:
	# Sweep up, forward and down: tires can mount a shallow pavement lip,
	# but the whole truck must clear the obstacle and find supported ground.
	if not is_on_floor() or motion.length_squared() < 0.000001:
		return false
	var obstacle := KinematicCollision3D.new()
	if not test_move(global_transform, motion, obstacle, 0.001):
		return false
	if obstacle.get_normal().y > 0.45:
		return false
	var rise := Vector3.UP * MAX_STEP_HEIGHT
	if test_move(global_transform, rise, null, 0.001):
		return false
	var raised := global_transform
	raised.origin += rise
	if test_move(raised, motion, null, 0.001):
		return false
	raised.origin += motion
	var landing := KinematicCollision3D.new()
	if not test_move(raised, -rise-Vector3.UP*0.04, landing, 0.001):
		return false
	if landing.get_normal().y < cos(floor_max_angle):
		return false
	var destination := raised.origin + landing.get_travel()
	var height_gain := destination.y-global_position.y
	if height_gain <= 0.001 or height_gain > MAX_STEP_HEIGHT:
		return false
	global_position = destination
	velocity.y = 0
	apply_floor_snap()
	return true

func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var turn := 0.0
	var brake := true
	if is_instance_valid(driver) and driver.mouse_captured:
		if test_mode:
			throttle = test_throttle
			turn = test_steer
			brake = test_brake
		else:
			throttle = float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
			turn = float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
			brake = Input.is_physical_key_pressed(KEY_SPACE)
	if is_instance_valid(driver):
		for leaf in cab_doors:
			leaf.target_open = false
			if leaf.openness > 0.01:
				brake = true
	if brake:
		speed = move_toward(speed, 0, 13*delta)
	elif absf(throttle) > 0.1:
		var acceleration := 9.0 if speed*throttle < 0 else 3.8
		speed = move_toward(speed, MAX_SPEED if throttle > 0 else -REVERSE_SPEED, acceleration*delta)
	else:
		speed = move_toward(speed, 0, 1.6*delta)
	steering = move_toward(steering, turn*0.52, delta*1.6)
	# Test a proposed turn before rotating the collision body into a wall.
	var yaw_delta := -speed/WHEELBASE*tan(steering)*delta if is_on_floor() else 0.0
	if absf(yaw_delta) > 0.00001:
		var query := PhysicsShapeQueryParameters3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = Vector3(1.42, 1.15, 3.18)
		query.shape = bounds
		query.transform = Transform3D(Basis(Vector3.UP, rotation.y+yaw_delta), position+Vector3.UP*1.17)
		query.collision_mask = 3
		var excluded: Array[RID] = [get_rid()]
		for leaf in cab_doors:
			excluded.append(leaf.get_rid())
		query.exclude = excluded
		if not TownBoundary.overlaps(position,TownBoundary.truck_extent(rotation.y+yaw_delta)) and get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			rotation.y += yaw_delta
	var forward := -global_basis.z
	var travel_sign := signf(speed) if absf(speed)>0.01 else (signf(throttle) if absf(throttle)>0.01 else 1.0)
	var town_distance := TownBoundary.distance_ahead(position,forward*travel_sign,TownBoundary.truck_extent(rotation.y))
	town_refusal = is_instance_valid(driver) and town_distance<TownBoundary.APPROACH_DISTANCE
	if town_refusal:
		# Constant comfortable braking to a standstill before the deck. Reversing
		# away and steering out of the approach remain available at all times.
		var remaining := maxf(0,town_distance-0.35)
		var approach_limit := minf(sqrt(2.0*2.8*remaining),remaining/maxf(delta,0.001))
		if remaining<0.04:
			approach_limit = 0
		speed = signf(speed)*minf(absf(speed),approach_limit)
	velocity.x = forward.x*speed
	velocity.z = forward.z*speed
	velocity.y = -0.5 if is_on_floor() else velocity.y-18*delta
	var stepped := _try_low_step(Vector3(velocity.x, 0, velocity.z)*delta)
	if not stepped:
		move_and_slide()
	# Frontal impacts stop propulsion; floor slopes and gentle side contacts do not.
	for i in range(0 if stepped else get_slide_collision_count()):
		var contact := get_slide_collision(i)
		if contact.get_normal().y < 0.45 and contact.get_normal().dot(forward*signf(speed)) < -0.35:
			speed = 0
	for i in range(wheels.size()):
		wheels[i].rotation.y = -steering if i < 2 else 0.0
		for wheel in wheels[i].get_children():
			if wheel.mesh is CylinderMesh:
				wheel.rotate_object_local(Vector3.UP, -speed*delta/0.29)
	steering_wheel.rotation.y = -steering * 15.0
	speed_needle.rotation.z = deg_to_rad(125 - clampf(absf(speed)*3.6/60.0,0,1)*250)
	for lens in tail_lenses:
		lens.emission_energy_multiplier = 1.3 if brake and is_instance_valid(driver) else (0.45 if headlights_on else 0.0)
	for lens in reverse_lenses:
		lens.emission_enabled = speed < -0.1
	for child in get_children():
		if child.has_meta("headlamp_lens"):
			child.material_override.emission_enabled = headlights_on
	speed_label.text = "%02d\n%s" % [roundi(absf(speed)*3.6), "R" if speed < -0.1 else "km/h"]
	if is_instance_valid(driver):
		driver.global_position = camera.global_position-Vector3.UP*1.62
		engine.pitch_scale = 0.8+absf(speed)*0.065
		engine.volume_db = -18+absf(speed)*0.35
	if position.y < -12:
		position = Vector3(10, 0.2, 10)
		rotation = Vector3.ZERO
		speed = 0

func door_exclusions(person: PhysicsBody3D) -> Array[RID]:
	var excluded: Array[RID] = [get_rid(),person.get_rid()]
	for leaf in cab_doors:
		excluded.append(leaf.get_rid())
	return excluded

func _label(words: String, at: Vector3, yaw: float, pixel_size: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = words
	label.position = at
	label.rotation.y = yaw
	label.font_size = 24
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 0
	label.no_depth_test = false
	add_child(label)

func _build_instruments() -> void:
	var center := Vector3(0.31,1.15,-1.157)
	var dial := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.075
	disc.bottom_radius = 0.075
	disc.height = 0.006
	disc.radial_segments = 24
	dial.mesh = disc
	dial.position = center
	dial.rotation.x = PI/2
	dial.material_override = mats["dash"]
	add_child(dial)
	for tick in range(13):
		var a := deg_to_rad(-125+tick*250.0/12)
		var dash := _box("Speedometer tick",Vector3(0.003,0.010,0.003),center+Vector3(sin(a)*0.063,cos(a)*0.063,0.006),"white")
		dash.rotation.z = -a
	speed_needle = Node3D.new()
	speed_needle.position = center+Vector3(0,0,0.01)
	add_child(speed_needle)
	_box("Speedometer needle",Vector3(0.003,0.056,0.003),Vector3(0,0.021,0),"red",speed_needle)
	for x in [-0.43,-0.16,0.05]:
		_box("Dash vent inset",Vector3(0.15,0.065,0.01),Vector3(x,1.06,-1.15),"rubber")
		for slit in range(4):
			_box("Vent louver",Vector3(0.009,0.052,0.012),Vector3(x-0.045+slit*0.03,1.06,-1.14),"steel")
