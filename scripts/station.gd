extends Node3D
## Original, deliberately small, low-poly roadside scene. Distances are in metres.

const PlayerController = preload("res://scripts/player.gd")
const InteractiveDoor = preload("res://scripts/interactive_door.gd")
const SlidingDoor = preload("res://scripts/sliding_door.gd")
const ArtDirection = preload("res://scripts/art_direction.gd")
const SurfaceLibrary = preload("res://scripts/surface_library.gd")
const Soundscape = preload("res://scripts/soundscape.gd")
const KeiTruck = preload("res://scripts/kei_truck.gd")
var truck: CharacterBody3D
const Hills = preload("res://scripts/hills.gd")
var hills: RefCounted
var soundscape: Node
var player: CharacterBody3D
var door: Node3D
var materials: Dictionary = {}
var random := RandomNumberGenerator.new()
var pause_panel: PanelContainer
var location_label: Label
var interaction_label: Label
var flicker_light: OmniLight3D
var elapsed := 0.0
const PhysicalProps = preload("res://scripts/physical_props.gd")
var world_state: Node
var investigation: Node
var objective_label: Label

func _physicalize(first: int, id: String, title: String, weight: float) -> PickupItem:
	return PhysicalProps.assemble(self, first, id, title, weight)


func _ready() -> void:
	random.seed = 1709
	_materials()
	SurfaceLibrary.apply(materials)
	ArtDirection.apply(materials)
	_environment()
	_ground()
	_building()
	_canopy()
	_pumps()
	_interior()
	_backroom()
	_details()
	_surface_details()
	hills = Hills.new()
	hills.build(self)
	_setup_physical_world()
	_audio()
	player = PlayerController.new()
	player.position = Vector3(9, 0.15, 14.5)
	player.rotation.y = 0.52
	add_child(player)
	truck = KeiTruck.new()
	truck.position = Vector3(10.5, 0.16, 8)
	truck.rotation.y = PI
	add_child(truck)
	SurfaceLibrary.finish_scene(self,materials)
	_hud()
	investigation = preload("res://scripts/investigation.gd").new()
	investigation.game = self
	add_child(investigation)
	world_state = preload("res://scripts/world_state.gd").new()
	world_state.game = self
	add_child(world_state)
	get_tree().auto_accept_quit = false
	if "--capture-physics" in OS.get_cmdline_user_args():
		_capture_physics.call_deferred()
	if "--capture-landmarks" in OS.get_cmdline_user_args():
		_capture_landmarks.call_deferred()
	if "--capture-truck" in OS.get_cmdline_user_args():
		_capture_truck.call_deferred()
	if "--capture" in OS.get_cmdline_user_args():
		_capture.call_deferred()

func _mat(key: String, color: String, texture_name: String = "", emission: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	material.roughness = 0.95
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if not texture_name.is_empty():
		material.albedo_texture = load("res://assets/textures/" + texture_name + ".png")
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.55
	if emission > 0:
		material.emission_enabled = true
		material.emission = Color(color)
		material.emission_energy_multiplier = emission
	ArtDirection.decorate(key,material)
	materials[key] = material
	return material

func _materials() -> void:
	_mat("asphalt", "a5acb0", "asphalt")
	_mat("concrete", "b3b8a4", "concrete")
	_mat("plaster", "dad6ac", "plaster")
	_mat("tile", "c8d0b0", "tile")
	_mat("roof", "858d86", "roof")
	_mat("dirt", "6a7059", "dirt")
	_mat("bark", "9b947b", "bark")
	_mat("red", "934c36")
	_mat("cream", "d3c9a2")
	_mat("dark", "172522")
	_mat("metal", "53605a")
	_mat("white", "b5c2ac")
	_mat("yellow", "b5a36b")
	_mat("green", "374d3e")
	_mat("pine", "1d302d")
	_mat("pine2", "263c35")
	_mat("lamp", "ffe0a0", "", 2.5)
	_mat("fluorescent", "c9f7d4", "", 1.7)
	_mat("amber", "ffb15f", "", 1.1)
	_mat("screen", "416a59", "", 0.5)
	_mat("black", "111916")
	var glass := _mat("glass", "678c79")
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.16
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _box(label_text: String, size: Vector3, at: Vector3, mat: String, solid: bool = true, parent: Node3D = self) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label_text
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = materials[mat]
	mesh.position = at
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = size
		shape.shape = bounds
		body.add_child(shape)
		mesh.add_child(body)
	return mesh

func _cylinder(at: Vector3, radius: float, height: float, mat: String, top_radius: float = -1, sides: int = 8) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = radius
	cylinder.top_radius = radius if top_radius < 0 else top_radius
	cylinder.height = height
	cylinder.radial_segments = sides
	cylinder.rings = 1
	mesh.mesh = cylinder
	mesh.material_override = materials[mat]
	mesh.position = at
	add_child(mesh)
	return mesh

func _text(words: String, at: Vector3, size: int, pixel_size: float, color: Color = Color("e6d8b2"), yaw: float = 0) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = size
	label.pixel_size = pixel_size
	label.position = at
	label.rotation.y = yaw
	label.modulate = color
	label.outline_size = 0
	label.no_depth_test = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	add_child(label)
	return label

func _light(at: Vector3, color: Color, energy: float, distance: float, shadows: bool = false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = distance
	light.omni_attenuation = 1.2
	light.shadow_enabled = shadows
	if shadows:
		light.add_to_group("investigation_lights")
	add_child(light)
	return light

func _downlight(at: Vector3, color: Color, energy: float, distance: float) -> void:
	var light := SpotLight3D.new()
	light.position = at
	light.rotation_degrees.x = -90
	light.light_color = color
	light.light_energy = energy
	light.spot_range = distance
	light.spot_angle = 66
	light.spot_angle_attenuation = 0.7
	light.spot_attenuation = 1.2
	light.shadow_enabled = true
	light.add_to_group("investigation_lights")
	add_child(light)

func _decal(title: String, at: Vector3, size: Vector2, mat: String, yaw: float = 0) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	var quad := QuadMesh.new()
	quad.size = size
	node.mesh = quad
	node.material_override = materials[mat]
	node.position = at
	node.rotation.y = yaw
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/dusk_sky.gdshader")
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b0aabb")
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color("6b6378")
	env.fog_light_energy = 0.65
	env.fog_density = 0.009
	env.fog_height = -1.0
	env.fog_height_density = 0.035
	env.fog_sky_affect = 0.15
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, -25, 0)
	moon.light_color = Color("a4adc9")
	moon.light_energy = 0.32
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 55
	add_child(moon)

func _ground() -> void:
	_box("Forecourt", Vector3(33, 0.10, 32), Vector3(0, -0.01, 5), "asphalt")
	_box("Road", Vector3(128, 0.08, 8), Vector3(-21, 0, 25), "asphalt")
	for x in range(-80, 44, 7):
		_box("Road dash", Vector3(3, 0.008, 0.09), Vector3(x, 0.046, 25), "yellow", false)
	for z in [21.3, 28.7]:
		_box("Road edge", Vector3(128, 0.008, 0.08), Vector3(-21, 0.046, z), "white", false)
	for x in [-13.5, -10.5, -7.5, 7.5, 10.5, 13.5]:
		_box("Parking stripe", Vector3(0.10, 0.012, 4), Vector3(x, 0.048, -0.2), "cream", false)
	for x in [-16.5, 16.5]:
		_box("Curb", Vector3(0.22, 0.16, 24), Vector3(x, 0.04, 1), "concrete")

func _boundary(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	add_child(body)

func _building() -> void:
	_box("Shop floor", Vector3(14, 0.14, 10), Vector3(0, 0, -6), "tile")
	# Staff passage: 1.4 m opening, continuous floor and a solid lintel.
	_box("Back wall west", Vector3(12.2, 3.7, 0.3), Vector3(-1.1, 1.8, -11), "plaster")
	_box("Back wall east", Vector3(0.8, 3.7, 0.3), Vector3(6.8, 1.8, -11), "plaster")
	_box("Staff passage lintel", Vector3(1.4, 1.12, 0.3), Vector3(5.7, 3.09, -11), "plaster")
	for x in [-7, 7]:
		_box("Side wall", Vector3(0.3, 3.7, 10), Vector3(x, 1.8, -6), "plaster")
		_box("Side trim", Vector3(0.34, 0.35, 10.2), Vector3(x, 0.7, -6), "red")
	_box("Roof", Vector3(14.7, 0.25, 10.7), Vector3(0, 3.68, -6), "roof")
	_box("Interior ceiling", Vector3(13.7, 0.1, 9.7), Vector3(0, 3.5, -6), "cream", false)
	for x in [-4.35, 4.35]:
		_box("Window sill wall", Vector3(5.3, 0.62, 0.24), Vector3(x, 0.31, -1), "plaster")
		_box("Window", Vector3(5.3, 2.1, 0.045), Vector3(x, 1.69, -1), "glass")
		_box("Window bottom frame", Vector3(5.4, 0.075, 0.14), Vector3(x, 0.68, -0.96), "metal")
		for dx in [-2.66, 0, 2.66]:
			_box("Window mullion", Vector3(0.08, 2.25, 0.16), Vector3(x + dx, 1.67, -0.96), "metal")
		_box("Red facade stripe", Vector3(5.35, 0.19, 0.28), Vector3(x, 0.4, -0.97), "red", false)
	_box("Lintel", Vector3(14.4, 0.78, 0.32), Vector3(0, 3.12, -1), "cream")
	_box("Fascia", Vector3(14.9, 0.59, 0.26), Vector3(0, 3.85, -0.75), "red")
	_text("L A S T   L I G H T", Vector3(0, 3.88, -0.60), 56, 0.010)
	_text("FUEL  /  COFFEE  /  PROVISIONS", Vector3(0, 3.23, -0.80), 30, 0.008, Color("3e4d40"))
	for x in [-1.52, 1.52]:
		_box("Door jamb", Vector3(0.14, 2.74, 0.22), Vector3(x, 1.37, -1), "metal")
	_box("Door motor housing", Vector3(3.15, 0.19, 0.30), Vector3(0, 2.77, -1), "metal")
	_box("Door sensor", Vector3(0.18, 0.08, 0.09), Vector3(0, 2.79, -0.80), "black", false)
	_box("Sensor LED", Vector3(0.025, 0.025, 0.012), Vector3(0, 2.79, -0.749), "fluorescent", false)
	_box("Entry mat", Vector3(2.9, 0.025, 1.7), Vector3(0, 0.087, -1.5), "rubber", false)
	door = SlidingDoor.new()
	door.name = "AutomaticDoors"
	door.position = Vector3(0, 0.08, -1)
	add_child(door)
	_box("Open sign panel", Vector3(1.3, 0.55, 0.07), Vector3(4.4, 2.13, -0.9), "dark", false)
	_text("OPEN", Vector3(4.4, 2.13, -0.85), 52, 0.009, Color("edb976"))
	_light(Vector3(4.4, 2.1, -0.4), Color("f2b06f"), 0.7, 2.8)
	# Exterior notice, deliberately tiny and diegetic.
	_box("Notice", Vector3(0.8, 0.48, 0.03), Vector3(-2.7, 1.55, -0.89), "cream", false)
	_text("NO SIGNAL\nCASH ONLY", Vector3(-2.7, 1.55, -0.865), 24, 0.006, Color("394b40"))

func _canopy() -> void:
	_box("Canopy top", Vector3(15.2, 0.28, 7.8), Vector3(0, 4.35, 4.9), "roof")
	_box("Canopy underside", Vector3(15, 0.12, 7.6), Vector3(0, 4.16, 4.9), "cream", false)
	for z in [1.0, 8.8]:
		_box("Canopy red fascia", Vector3(15.4, 0.57, 0.17), Vector3(0, 4.34, z), "red")
		_box("Canopy pinstripe", Vector3(15.5, 0.07, 0.18), Vector3(0, 4.16, z + 0.012), "yellow", false)
	for x in [-7.65, 7.65]:
		_box("Canopy side fascia", Vector3(0.17, 0.57, 7.85), Vector3(x, 4.34, 4.9), "red")
	for x in [-6.6, 6.6]:
		_box("Canopy post", Vector3(0.27, 4.2, 0.27), Vector3(x, 2.1, 5), "cream")
		_box("Post foot", Vector3(0.38, 0.7, 0.38), Vector3(x, 0.35, 5), "red")
	for x in [-4, 4]:
		for z in [3.0, 7.0]:
			_box("Canopy light", Vector3(1.45, 0.05, 0.45), Vector3(x, 4.07, z), "lamp", false)
			_downlight(Vector3(x, 3.86, z), Color("ffd098"), 2.8, 8.5)
			_light(Vector3(x, 3.90, z), Color("ffe0b5"), 0.45, 4.0)
	_text("24 HOUR", Vector3(0, 4.36, 8.91), 42, 0.010)

func _pumps() -> void:
	for x in [-4.5, 4.5]:
		_box("Pump island", Vector3(2.5, 0.16, 3.5), Vector3(x, 0.08, 4.6), "concrete")
		_box("Pump base", Vector3(0.98, 1.0, 0.64), Vector3(x, 0.66, 4.6), "red")
		_box("Pump head", Vector3(1.12, 1.0, 0.73), Vector3(x, 1.66, 4.6), "cream")
		_box("Pump cap", Vector3(1.17, 0.09, 0.78), Vector3(x, 2.20, 4.6), "red")
		for z in [4.22, 4.98]:
			_box("Pump display", Vector3(0.79, 0.40, 0.025), Vector3(x, 1.76, z), "black", false)
			_box("Pump keys", Vector3(0.48, 0.18, 0.025), Vector3(x, 1.34, z), "metal", false)
			var yaw := PI if z < 4.6 else 0.0
			var face := -0.02 if z < 4.6 else 0.02
			_text("038.90", Vector3(x, 1.81, z + face), 32, 0.0048, Color("bdd6a2"), yaw)
			_text("UNLEADED", Vector3(x, 2.08, z + face), 20, 0.0044, Color("3a4e40"), yaw)
		_box("Pump number", Vector3(0.38, 0.31, 0.08), Vector3(x, 2.39, 4.6), "dark", false)
		_text("01" if x < 0 else "02", Vector3(x, 2.39, 4.65), 30, 0.007)
		# A coarse segmented hose hangs down the outside of each pump.
		var side := -1 if x < 0 else 1
		var points: Array[Vector3] = [Vector3(x + side * 0.57, 1.92, 4.6), Vector3(x + side * 0.88, 1.72, 4.6), Vector3(x + side * 1.0, 0.54, 4.6), Vector3(x + side * 0.76, 0.39, 4.6), Vector3(x + side * 0.62, 1.35, 4.6)]
		for i in range(points.size() - 1):
			_rod(points[i], points[i+1], 0.035, "black")
		_box("Nozzle", Vector3(0.11, 0.32, 0.14), Vector3(x + side * 0.63, 1.43, 4.6), "metal", false).rotation.z = side * -0.3
		for z in [3.3, 5.9]:
			_cylinder(Vector3(x, 0.48, z), 0.08, 0.80, "yellow")

func _rod(a: Vector3, b: Vector3, radius: float, mat: String) -> void:
	var rod := _cylinder((a + b) * 0.5, radius, a.distance_to(b), mat, -1, 6)
	var direction := (b-a).normalized()
	if absf(direction.dot(Vector3.UP)) < 0.999:
		rod.quaternion = Quaternion(Vector3.UP, direction)

func _interior() -> void:
	for x in [-4.5, 0.0, 4.5]:
		_box("Ceiling tube housing", Vector3(0.42, 0.09, 2.0), Vector3(x, 3.38, -6.2), "metal", false)
		_box("Ceiling tube", Vector3(0.23, 0.04, 1.8), Vector3(x, 3.32, -6.2), "fluorescent", false)
		var lamp := _light(Vector3(x, 3.08, -6.2), Color("c9d3c2"), 1.25, 5.4, true)
		if x == -4.5:
			flicker_light = lamp
	# Counter to the left of the entrance leaves the middle aisle clear.
	_box("Counter", Vector3(3.4, 1.03, 1.1), Vector3(-4.75, 0.60, -3.5), "red")
	_box("Countertop", Vector3(3.6, 0.13, 1.25), Vector3(-4.75, 1.18, -3.5), "cream")
	_box("Register base", Vector3(0.60, 0.18, 0.48), Vector3(-4.5, 1.33, -3.5), "metal", false)
	_box("Register", Vector3(0.52, 0.38, 0.36), Vector3(-4.5, 1.55, -3.7), "cream", false)
	_box("Register screen", Vector3(0.36, 0.18, 0.025), Vector3(-4.5, 1.58, -3.50), "screen", false)
	_text("0.00", Vector3(-4.5, 1.58, -3.48), 25, 0.003, Color("bfddae"))
	_box("Counter service mat", Vector3(0.9, 0.02, 0.5), Vector3(-3.8, 1.26, -3.25), "dark", false)
	# Coffee station along the left wall.
	_box("Coffee cabinet", Vector3(1.0, 0.94, 2.2), Vector3(-6.15, 0.56, -8.1), "metal")
	_box("Coffee worktop", Vector3(1.14, 0.10, 2.35), Vector3(-6.15, 1.08, -8.1), "cream")
	_box("Coffee machine", Vector3(0.60, 0.85, 0.65), Vector3(-6.15, 1.55, -8.65), "dark", false)
	_cylinder(Vector3(-6.1, 1.38, -7.65), 0.17, 0.5, "cream")
	_text("FRESH COFFEE\nALL NIGHT", Vector3(-6.8, 2.15, -8.0), 35, 0.008, Color("ddd0a0"), PI/2)
	# Hollow cabinets, supported stock, and two glass leaves on separate tracks.
	for unit in range(3):
		var x: float = [-3.5, -1.85, -0.2][unit]
		_box("Cooler back", Vector3(1.50,2.55,0.08),Vector3(x,1.35,-10.72),"white")
		for side in [-1,1]:
			_box("Cooler side",Vector3(0.09,2.55,1.22),Vector3(x+side*0.705,1.35,-10.15),"metal")
		for y in [0.13,2.57]:
			_box("Cooler base and header",Vector3(1.5,0.12,1.22),Vector3(x,y,-10.15),"metal")
		for y in [0.48,1.04,1.60]:
			_box("Cooler shelf",Vector3(1.30,0.035,1.06),Vector3(x,y,-10.14),"white")
			_box("Shelf price rail",Vector3(1.30,0.055,0.025),Vector3(x,y,-9.60),"cream",false)
			for dx in [-0.43,-0.14,0.14,0.43]:
				var kind := (int(round((dx+0.43)/0.29))+int(y*2))%4
				_drink(Vector3(x+dx,y+0.021,-9.83),kind)
		for side in [-1,1]:
			var leaf := InteractiveDoor.create(self,"cooler_%d_%d" % [unit,side],"Cooler sliding door",Vector3(x+side*0.325,0.235,-9.49+side*0.026),Vector3(0.66,2.17,0.025),Vector3(0,1.085,0),materials["glass"],0,Vector3(-side*0.63,0,0))
			for edge in [-1,1]:
				_box("Glass upright",Vector3(0.024,2.17,0.04),Vector3(edge*0.318,1.085,0),"metal",false,leaf.visuals)
			for y in [0.018,2.152]:
				_box("Glass rail",Vector3(0.66,0.036,0.04),Vector3(0,y,0),"metal",false,leaf.visuals)
			_box("Sliding handle",Vector3(0.035,0.37,0.065),Vector3(side*0.23,1.06,0.045),"white",false,leaf.visuals)
		for y in [0.20,2.44]:
			_box("Cooler door track",Vector3(1.39,0.04,0.15),Vector3(x,y,-9.49),"dark")
		_box("Cooler light",Vector3(1.22,0.065,0.06),Vector3(x,2.47,-9.78),"fluorescent",false)
	_text("C O L D   D R I N K S", Vector3(-1.9, 2.96, -10.76), 38, 0.011, Color("bccdae"))
	_light(Vector3(-1.9, 1.7, -9.2), Color("a5cfce"), 1.25, 4)
	# Two low aisles: compact enough to see the door from anywhere.
	for z in [-5.2, -7.6]:
		var shelf_start := get_child_count()
		_box("Aisle plinth", Vector3(3.2, 0.18, 0.9), Vector3(3.4, 0.17, z), "red")
		_box("Aisle back", Vector3(3.1, 1.45, 0.09), Vector3(3.4, 0.97, z), "cream")
		for x in [1.85, 4.95]:
			_box("Aisle upright", Vector3(0.07, 1.5, 0.85), Vector3(x, 0.99, z), "metal")
		for y in [0.35, 0.90, 1.45]:
			_box("Shelf", Vector3(3.2, 0.07, 0.92), Vector3(3.4, y, z), "cream")
		_physicalize(shelf_start, "shop_shelf_" + str(z), "Pantry shelving", 55.0)
		for y in [0.35, 0.90, 1.45]:
			for x in range(8):
				for side in [-1, 1]:
					var px := 2.04 + x * 0.38
					var mat: String = ["red", "yellow", "green", "cream"][(x + int(y*3)) % 4]
					var tin := x % 2 == 1
					var height := 0.27 if tin else random.randf_range(0.28, 0.36)
					var item := PickupItem.new()
					item.name = "Soup" if tin else "Crisps"
					item.configure(tin, Vector3(0.23, height, 0.23), materials[mat], materials["soup" if tin else "crisps"])
					item.position = Vector3(px, y+height/2+0.044, z+side*0.28)
					item.rotation.y = 0 if side == 1 else PI
					add_child(item)
		_text("PANTRY  /  SUPPLIES", Vector3(3.4, 0.22, z+0.46), 20, 0.005, Color("d8caa0"))
	var staff := InteractiveDoor.create(self,"staff_door","Staff door",Vector3(6.35,0.08,-11),Vector3(1.30,2.43,0.07),Vector3(-0.65,1.215,0),materials["green"],-PI/2,Vector3.ZERO,true)
	_box("Staff door handle",Vector3(0.12,0.045,0.12),Vector3(-1.18,1.15,0),"metal",false,staff.visuals)
	for x in [4.96, 6.44]:
		_box("Staff door jamb", Vector3(0.08, 2.5, 0.36), Vector3(x, 1.32, -11), "bark")
	_box("Staff door frame", Vector3(1.56, 0.09, 0.36), Vector3(5.7, 2.57, -11), "bark")
	_text("STAFF ONLY", Vector3(5.7, 2.85, -10.80), 27, 0.005)
	_box("Clock", Vector3(0.75, 0.48, 0.10), Vector3(3.4, 2.85, -10.75), "dark", false)
	_text("19:42", Vector3(3.4, 2.85, -10.68), 40, 0.007, Color("b5c69a"))

func _drink(at: Vector3, kind: int) -> void:
	var colors := ["dark", "green", "white", "yellow"]
	var labels := ["cola_label", "citrus_label", "water_label", "orange_label"]
	var first := get_child_count()
	_cylinder(at+Vector3(0,0.15,0),0.085,0.30,colors[kind],0.065,32)
	_cylinder(at+Vector3(0,0.32,0),0.034,0.07,colors[kind],-1,16)
	_cylinder(at+Vector3(0,0.365,0),0.039,0.025,"red" if kind == 0 else "cream",-1,16)
	var label := preload("res://scripts/wrapped_label.gd").make(0.0817,0.0703,0.17,materials[labels[kind]])
	label.position = at+Vector3(0,0.15,0)
	add_child(label)
	var bottle := _physicalize(first,"drink_%.3f_%.3f_%.3f" % [at.x,at.y,at.z],["Cola","Citrus soda","Spring water","Orange soda"][kind],0.48)
	for old in bottle.collision_shapes():
		old.free()
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.085
	shape.height = 0.38
	collision.shape = shape
	collision.position = bottle.to_local(at+Vector3(0,0.19,0))
	bottle.add_child(collision)
	bottle.body_shape = shape

func _backroom() -> void:
	# Six-by-five metre extension, entered through the existing staff doorway.
	_box("Staff room floor", Vector3(6, 0.14, 5.15), Vector3(4, 0, -13.425), "tile")
	_box("Staff rear wall", Vector3(6.3, 3.7, 0.3), Vector3(4, 1.8, -16), "plaster")
	for x in [1, 7]:
		_box("Staff side wall", Vector3(0.3, 3.7, 5), Vector3(x, 1.8, -13.5), "plaster")
		_box("Staff skirting", Vector3(0.06, 0.16, 4.7), Vector3(x + (0.18 if x == 1 else -0.18), 0.15, -13.5), "bark", false)
	_box("Staff roof", Vector3(6.4, 0.25, 5.3), Vector3(4, 3.68, -13.5), "roof")
	_box("Staff ceiling", Vector3(5.7, 0.10, 4.7), Vector3(4, 3.5, -13.5), "cream", false)
	_box("Breakroom ceiling lamp", Vector3(0.7, 0.08, 0.7), Vector3(4.3, 3.35, -13.1), "lamp", false)
	# A weak ceiling bulb leaves task illumination to the flashlight and work lamp.
	_light(Vector3(4.3, 3.05, -13.1), Color("ffe1b1"), 0.35, 6, true)
	# Blue woven sofa and patterned rug, with a modest laminate coffee table.
	var backroom_sofa_start := get_child_count()
	_box("Sofa base", Vector3(2.25, 0.3, 0.85), Vector3(2.65, 0.35, -15.12), "sofa_fabric")
	_box("Sofa back", Vector3(2.25, 0.76, 0.24), Vector3(2.65, 0.72, -15.55), "sofa_fabric")
	for x in [1.58, 3.72]:
		_box("Sofa arm", Vector3(0.24, 0.54, 0.90), Vector3(x, 0.58, -15.1), "sofa_fabric")
	for x in [2.12, 3.17]:
		_box("Sofa cushion", Vector3(0.98, 0.20, 0.68), Vector3(x, 0.59, -15.03), "sofa_fabric")
	for x in [1.75, 3.55]:
		for z in [-15.4, -14.85]:
			_box("Sofa foot", Vector3(0.12, 0.13, 0.12), Vector3(x, 0.135, z), "bark")
	preload("res://scripts/seat_spot.gd").attach(_physicalize(backroom_sofa_start, "backroom_sofa", "Blue sofa", 48.0),Vector3(2.65,.69,-15.03),PI)
	var rug := _box("Geometric rug", Vector3(2.7, 0.012, 1.8), Vector3(2.8, 0.078, -13.75), "rug", false)
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var coffee_table_start := get_child_count()
	_box("Coffee table", Vector3(1.35, 0.09, 0.65), Vector3(2.8, 0.58, -13.8), "bark")
	for x in [2.25, 3.35]:
		for z in [-14.02, -13.58]:
			_box("Table leg", Vector3(0.08, 0.46, 0.08), Vector3(x, 0.31, z), "bark")
	_physicalize(coffee_table_start, "coffee_table", "Coffee table", 12.0)
	var cd_case_start := get_child_count()
	_box("CD jewel case", Vector3(0.22, 0.018, 0.20), Vector3(2.65, 0.64, -13.8), "screen", false)
	_physicalize(cd_case_start, "cd_case", "CD jewel case", 0.08)
	var magazine_start := get_child_count()
	_box("Music magazine", Vector3(0.28, 0.025, 0.36), Vector3(3.1, 0.64, -13.8), "music_poster", false).rotation.y = 0.15
	_physicalize(magazine_start, "magazine", "Music magazine", 0.2)
	# Beige tower PC, chunky CRT, keyboard, wired mouse and little speakers.
	_box("Computer desk", Vector3(1.8, 0.10, 0.82), Vector3(5.25, 0.84, -15.3), "bark")
	for x in [4.45, 6.05]:
		_box("Desk support", Vector3(0.12, 0.72, 0.68), Vector3(x, 0.43, -15.3), "metal")
	_box("PC tower", Vector3(0.26, 0.53, 0.52), Vector3(5.85, 0.34, -15.3), "cream")
	for y in [0.48, 0.54]:
		_box("PC drive bay", Vector3(0.20, 0.045, 0.012), Vector3(5.85, y, -15.032), "metal", false)
	_box("PC power LED", Vector3(0.02, 0.02, 0.01), Vector3(5.9, 0.32, -15.02), "fluorescent", false)
	_box("CRT stand", Vector3(0.27, 0.09, 0.25), Vector3(5.1, 0.93, -15.45), "cream", false)
	_box("CRT monitor", Vector3(0.60, 0.48, 0.50), Vector3(5.1, 1.20, -15.45), "cream")
	_box("CRT bezel", Vector3(0.51, 0.37, 0.015), Vector3(5.1, 1.23, -15.19), "dark", false)
	_box("CRT desktop", Vector3(0.46, 0.32, 0.018), Vector3(5.1, 1.23, -15.175), "screen", false)
	_box("Desktop taskbar", Vector3(0.46, 0.035, 0.01), Vector3(5.1, 1.09, -15.16), "white", false)
	_box("Desktop window", Vector3(0.27, 0.20, 0.01), Vector3(5.14, 1.25, -15.16), "cream", false)
	_text("SHIFT LOG\n19:42", Vector3(5.14, 1.25, -15.15), 20, 0.0017, Color("253d45"))
	_box("Keyboard", Vector3(0.49, 0.035, 0.16), Vector3(5.0, 0.912, -15.01), "cream", false)
	for row in range(3):
		for key in range(10):
			_box("Keyboard key", Vector3(0.033, 0.009, 0.027), Vector3(4.80+key*0.042, 0.935, -15.055+row*0.037), "white", false)
	_box("Mouse mat", Vector3(0.23, 0.008, 0.21), Vector3(5.55, 0.898, -15.05), "sofa_fabric", false)
	_box("Wired mouse", Vector3(0.065, 0.035, 0.10), Vector3(5.55, 0.92, -15.05), "cream", false)
	_rod(Vector3(5.55, 0.92, -15.1), Vector3(5.42, 0.91, -15.45), 0.006, "black")
	for x in [4.55, 5.75]:
		_box("PC speaker", Vector3(0.13, 0.23, 0.14), Vector3(x, 1.0, -15.5), "cream", false)
		_box("Speaker grille", Vector3(0.09, 0.16, 0.012), Vector3(x, 1.0, -15.42), "dark", false)
	var office_chair_start := get_child_count()
	_box("Office chair seat", Vector3(0.48, 0.10, 0.47), Vector3(5.15, 0.53, -14.35), "sofa_fabric")
	_box("Office chair back", Vector3(0.48, 0.47, 0.09), Vector3(5.15, 0.85, -14.1), "sofa_fabric")
	_box("Chair pedestal", Vector3(0.12, 0.40, 0.12), Vector3(5.15, 0.28, -14.35), "metal")
	_box("Chair base", Vector3(0.53, 0.06, 0.53), Vector3(5.15, 0.10, -14.35), "metal")
	preload("res://scripts/seat_spot.gd").attach(_physicalize(office_chair_start, "office_chair", "Office chair", 8.0),Vector3(5.15,.58,-14.35),0)
	# Compact kitchenette against the west wall, appliances facing the open room.
	var kitchen_start := get_child_count()
	_small_fridge("staff_fridge",Vector3(1.6,0.07,-12.15),Vector3(0.68,0.85,0.65))
	_box("Microwave", Vector3(0.61, 0.35, 0.43), Vector3(1.6, 1.10, -12.12), "cream")
	_box("Microwave window", Vector3(0.39, 0.23, 0.018), Vector3(1.52, 1.10, -11.896), "black", false)
	_box("Microwave display", Vector3(0.09, 0.05, 0.02), Vector3(1.83, 1.19, -11.895), "screen", false)
	_text("12:00", Vector3(1.83, 1.19, -11.88), 18, 0.0016, Color("b7eaa4"))
	for y in [1.04, 1.10]:
		_box("Microwave button", Vector3(0.055, 0.025, 0.02), Vector3(1.83, y, -11.89), "metal", false)
	# Turn the appliance fronts toward the room's clear central aisle.
	var kitchen_pivot := Vector3(1.6, 0, -12.15)
	var kitchen_rotation := Basis(Vector3.UP, PI/2)
	for i in range(kitchen_start, get_child_count()):
		var appliance := get_child(i) as Node3D
		appliance.position = kitchen_pivot + kitchen_rotation * (appliance.position - kitchen_pivot)
		appliance.basis = kitchen_rotation * appliance.basis
	# Period decoration: calendar, music poster, cork rota and CD/radio shelf.
	_decal("2002 calendar", Vector3(6.82, 2.05, -13.1), Vector2(0.68, 0.84), "calendar", -PI/2)
	_decal("Night Radio poster", Vector3(2.6, 2.20, -15.83), Vector2(1.0, 1.15), "music_poster")
	_decal("Staff rota", Vector3(1.17, 2.1, -12.4), Vector2(0.95, 0.85), "noticeboard", PI/2)
	_box("CD radio shelf", Vector3(0.35, 0.08, 1.15), Vector3(1.37, 1.35, -14.05), "bark")
	_box("CD radio", Vector3(0.27, 0.25, 0.62), Vector3(1.4, 1.515, -14.05), "metal", false)
	for z in [-14.25, -13.85]:
		_box("Radio speaker", Vector3(0.012, 0.17, 0.16), Vector3(1.545, 1.52, z), "black", false)
	_text("BREAK ROOM", Vector3(5.7, 2.83, -11.20), 27, 0.005, Color("e6d8b2"), PI)
	# A small movable task lamp gives the desk its own warm pool of light.
	var desk_lamp_start := get_child_count()
	_box("Desk lamp foot", Vector3(0.22,0.04,0.19), Vector3(4.51,0.91,-15.15), "green", false)
	_cylinder(Vector3(4.51,1.08,-15.15), 0.018, 0.31, "metal")
	_cylinder(Vector3(4.51,1.29,-15.15), 0.16, 0.17, "green", 0.08)
	var desk_light := SpotLight3D.new()
	desk_light.position = Vector3(4.51,1.18,-15.15)
	desk_light.rotation.x = -PI/2
	desk_light.light_color = Color("ffc78a")
	desk_light.light_energy = 1.6
	desk_light.spot_range = 2.2
	desk_light.spot_angle = 65
	desk_light.shadow_enabled = true
	add_child(desk_light)
	var desk_lamp := _physicalize(desk_lamp_start,"desk_lamp","Desk lamp",1.2)
	desk_lamp.lamp = desk_light
	desk_light.add_to_group("investigation_lights")
	desk_lamp.set_light(true)

func _details() -> void:
	# Roadside pylon and prices.
	for x in [-12.8, -10.4]:
		_box("Sign post", Vector3(0.18, 6.5, 0.18), Vector3(x, 3.25, 9), "metal")
	_box("Pylon top", Vector3(3.7, 1.7, 0.32), Vector3(-11.6, 5.6, 9), "red")
	_text("LAST\nLIGHT", Vector3(-11.6, 5.65, 9.18), 56, 0.017)
	_box("Price board", Vector3(3.4, 1.5, 0.22), Vector3(-11.6, 3.8, 9), "dark")
	_text("REG   3.89\nDSL   4.09", Vector3(-11.6, 3.88, 9.13), 36, 0.011, Color("c4c9a0"))
	_text("OPEN ALL NIGHT", Vector3(-11.6, 3.25, 9.13), 24, 0.008, Color("d8a76b"))
	_light(Vector3(-11.6, 5.4, 9.7), Color("ffd99f"), 1.4, 7)
	# Bin and outdoor payphone.
	_box("Bin", Vector3(0.75, 1.15, 0.75), Vector3(6, 0.63, 0), "green")
	_box("Bin lid", Vector3(0.84, 0.14, 0.84), Vector3(6, 1.24, 0), "dark")
	_box("Bin slot", Vector3(0.43, 0.14, 0.025), Vector3(6, 1.03, 0.39), "black", false)
	_box("Payphone stand", Vector3(0.18, 1.4, 0.18), Vector3(-8.4, 0.7, -1.0), "metal")
	_box("Payphone cabinet", Vector3(0.75, 1.1, 0.4), Vector3(-8.4, 1.7, -1), "red")
	_box("Payphone face", Vector3(0.6, 0.72, 0.04), Vector3(-8.4, 1.66, -0.78), "metal", false)
	_box("Payphone handset", Vector3(0.13, 0.42, 0.10), Vector3(-8.57, 1.75, -0.73), "black", false)
	_text("PHONE", Vector3(-8.4, 2.17, -0.77), 26, 0.006)
	for y in range(3):
		for x in range(3):
			_box("Phone keypad", Vector3(0.04, 0.04, 0.02), Vector3(-8.31+x*0.06, 1.78-y*0.07, -0.75), "cream", false)
	# Utility pole and an angular overhead wire.
	_cylinder(Vector3(20, 4.4, 18), 0.18, 8.8, "bark")
	_box("Pole crossarm", Vector3(2.3, 0.16, 0.18), Vector3(20, 8.2, 18), "bark", false)
	_rod(Vector3(19,8.2,18), Vector3(3,7,18), 0.026, "black")
	_rod(Vector3(3,7,18), Vector3(-20,8.2,18), 0.026, "black")
	# The forecourt is kept swept; age is visible in materials, not litter.
	# Wooden fence behind the property.
	for x in range(-22, 23, 3):
		_box("Fence post", Vector3(0.14, 1.4, 0.14), Vector3(x, 0.7, -17), "bark")
	for y in [0.42, 1.07]:
		_box("Fence rail", Vector3(45, 0.15, 0.10), Vector3(0, y, -17), "bark")

func _forest() -> void:
	for i in range(110):
		var x := random.randf_range(-65, 65)
		var z := random.randf_range(-58, 56)
		if (absf(x) < 22 and z > -19 and z < 32) or (z > 19 and z < 32):
			continue
		var height := random.randf_range(5.5, 11)
		_cylinder(Vector3(x, height*0.28, z), 0.16, height*0.56, "bark", 0.10, 5)
		for layer in range(3):
			var y := height * (0.39 + layer * 0.20)
			var radius := height * (0.27 - layer * 0.055)
			_cylinder(Vector3(x, y, z), radius, height*0.49, "pine" if i % 2 == 0 else "pine2", 0, 5)
	for i in range(16):
		var x := random.randf_range(-45, 45)
		var z := random.randf_range(-35, -20)
		var rock := _cylinder(Vector3(x, 0.25, z), random.randf_range(0.5, 1.2), 0.9, "metal", 0.3, 5)
		rock.rotation_degrees = Vector3(12, random.randf_range(0, 360), 15)

func _surface_details() -> void:
	_decal("Weathered coffee advertisement", Vector3(-5.7, 1.70, -0.90), Vector2(1.06, 1.32), "coffee_poster")
	_decal("Trail notice", Vector3(6.81, 1.90, -8.3), Vector2(1.0, 1.25), "forest_poster", -PI/2)
	_decal("Coffee menu", Vector3(-6.81, 2.2, -6.0), Vector2(1.05, 1.35), "coffee_poster", PI/2)
	_decal("Wall air vent", Vector3(1.8, 2.8, -10.82), Vector2(0.9, 0.55), "vent")
	# Warm counter lamp: a small competing pool of color in the cool shop.
	_box("Counter lamp foot", Vector3(0.24, 0.045, 0.24), Vector3(-5.7, 1.27, -3.6), "metal", false)
	_cylinder(Vector3(-5.7, 1.54, -3.6), 0.025, 0.5, "metal")
	_cylinder(Vector3(-5.7, 1.86, -3.6), 0.25, 0.28, "red", 0.13)
	_light(Vector3(-5.7, 1.71, -3.6), Color("ffb773"), 1.2, 3.5, true)
	# Small footings give the fixtures contact with the floor.
	for x in [-1.85, -3.5, -0.2]:
		_decal("Fridge lower vent", Vector3(x, 0.28, -9.885), Vector2(1.24, 0.23), "vent")

func _audio() -> void:
	soundscape = Soundscape.new()
	add_child(soundscape)
	var hum := AudioStreamPlayer3D.new()
	var hum_sound: AudioStreamWAV = load("res://assets/audio/hum.wav")
	hum_sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hum_sound.loop_end = hum_sound.data.size() / 2
	hum.stream = hum_sound
	hum.position = Vector3(0, 3, -5)
	hum.volume_db = -18
	hum.bus = "Interior"
	hum.max_distance = 18
	add_child(hum)
	hum.play()

func _hud() -> void:
	var post_layer := CanvasLayer.new()
	post_layer.layer = 2
	add_child(post_layer)
	var effect := ColorRect.new()
	effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := ShaderMaterial.new()
	shader.shader = load("res://shaders/retro.gdshader")
	effect.material = shader
	post_layer.add_child(effect)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var title := Label.new()
	title.text = "LAST LIGHT"
	title.position = Vector2(22, 16)
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("e0d5b6"))
	root.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "ROUTE 09  /  BLUE HOUR"
	subtitle.position = Vector2(23, 36)
	subtitle.add_theme_font_size_override("font_size", 9)
	subtitle.add_theme_color_override("font_color", Color("91a89a"))
	root.add_child(subtitle)
	var controls := Label.new()
	controls.text = "WASD MOVE   SPACE JUMP   E USE / MOVE   V DRIVE   F LIGHT   ESC MENU"
	controls.position = Vector2(22, 330)
	controls.add_theme_font_size_override("font_size", 9)
	controls.add_theme_color_override("font_color", Color("a9b3a1"))
	root.add_child(controls)
	interaction_label = Label.new()
	interaction_label.position = Vector2(100, 280)
	interaction_label.size = Vector2(440, 36)
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_label.add_theme_font_size_override("font_size", 10)
	interaction_label.add_theme_color_override("font_color", Color("e2e5cb"))
	interaction_label.add_theme_color_override("font_shadow_color", Color("10201b"))
	interaction_label.add_theme_constant_override("shadow_offset_x", 1)
	interaction_label.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(interaction_label)
	location_label = Label.new()
	location_label.position = Vector2(460, 20)
	location_label.size.x = 158
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	location_label.add_theme_font_size_override("font_size", 9)
	location_label.add_theme_color_override("font_color", Color("a9b3a1"))
	root.add_child(location_label)
	objective_label = Label.new()
	objective_label.position = Vector2(23, 53)
	objective_label.add_theme_font_size_override("font_size", 10)
	objective_label.add_theme_color_override("font_color", Color("c7c9aa"))
	root.add_child(objective_label)
	var crosshair := ColorRect.new()
	crosshair.color = Color(0.85, 0.9, 0.76, 0.65)
	crosshair.position = Vector2(319, 179)
	crosshair.size = Vector2(2, 2)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)
	pause_panel = PanelContainer.new()
	pause_panel.position = Vector2(150, 28)
	pause_panel.size = Vector2(340, 300)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.065, 0.06, 0.96)
	style.border_color = Color("68796b")
	style.set_border_width_all(1)
	style.content_margin_left = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	style.content_margin_right = 24
	pause_panel.add_theme_stylebox_override("panel", style)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	pause_panel.add_child(menu)
	var heading := Label.new()
	heading.text = "TAKE YOUR TIME."
	heading.add_theme_font_size_override("font_size", 17)
	menu.add_child(heading)
	var info := Label.new()
	info.text = "Space jump · E open / move / place\nG drop · R turn · T upright\nRMB + mouse: rotate · Wheel: distance\nC drag/lift · L work light · X inspect\nF flashlight · B focus · F5 save arrangement\nTruck: V enter/exit · Space brake · F headlights"
	info.add_theme_font_size_override("font_size", 11)
	menu.add_child(info)
	for bus in ["Music", "Effects"]:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = bus.to_upper()
		label.custom_minimum_size.x = 65
		label.add_theme_font_size_override("font_size", 11)
		row.add_child(label)
		var slider := HSlider.new()
		slider.name = bus + "Volume"
		slider.min_value = 0
		slider.max_value = 1
		slider.step = 0.01
		slider.value = soundscape.get_level(bus)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(value: float): soundscape.set_level(bus, value))
		row.add_child(slider)
		menu.add_child(row)
	var save_button := Button.new()
	save_button.text = "SAVE ARRANGEMENT"
	save_button.pressed.connect(func(): world_state.save_world())
	menu.add_child(save_button)
	var resume := Button.new()
	resume.text = "RESUME"
	resume.add_theme_font_size_override("font_size", 12)
	resume.pressed.connect(func(): player.capture_mouse(true))
	menu.add_child(resume)
	var quit_button := Button.new()
	quit_button.text = "QUIT TO DESKTOP"
	quit_button.add_theme_font_size_override("font_size", 12)
	quit_button.pressed.connect(quit_game)
	menu.add_child(quit_button)
	root.add_child(pause_panel)
	pause_panel.visible = false

func _process(delta: float) -> void:
	elapsed += delta
	if is_instance_valid(player):
		pause_panel.visible = not player.mouse_captured
		var inside := player.position.z < -1 and absf(player.position.x) < 7 and player.position.z > -11
		var in_backroom := player.position.x > 1 and player.position.x < 7 and player.position.z <= -11 and player.position.z > -16
		location_label.text = "STAFF BACKROOM" if in_backroom else ("CONVENIENCE STORE" if inside else "FORECOURT")
		if player.position.x > 105 and player.position.z < -53:
			location_label.text = "LAUREL HOLLOW / STUDIO" if player.position.y > 8.5 else "LAUREL HOLLOW / GARAGE"
			if player.position.y > 11.3:
				location_label.text = "LAUREL HOLLOW / ROOF LOUNGE"
		elif player.position.x > 30 or player.position.z < -25:
			location_label.text = "LAUREL HOLLOW ROAD"
		var truck_prompt: String = truck.prompt(player)
		var use_prompt: String = player.grabber.prompt()
		interaction_label.text = (use_prompt if is_instance_valid(player.grabber.focused_door) and not is_instance_valid(player.vehicle) else (truck_prompt if not truck_prompt.is_empty() else use_prompt)) if player.mouse_captured else ""
		if player.posture.active() and player.mouse_captured:
			interaction_label.text = player.posture.prompt()
		if player.town_refusal and not is_instance_valid(player.vehicle) and player.mouse_captured:
			interaction_label.text = preload("res://scripts/town_boundary.gd").MESSAGE
		if is_instance_valid(player.vehicle):
			location_label.text = "KEI TRUCK  /  %02d KM/H" % roundi(absf(truck.speed)*3.6)
		soundscape.update_listener(player.position, delta)
	if is_instance_valid(flicker_light):
		# Infrequent gentle fluorescent flutter, not a strobe.
		flicker_light.light_energy = 0.91 if fmod(elapsed, 17.0) > 16.86 else 1.12

func _capture() -> void:
	player.test_mode = true
	player.capture_mouse(false)
	pause_panel.get_parent().visible = false
	await get_tree().create_timer(2).timeout
	var out := "res://artifacts"
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().get_texture().get_image().save_png(out + "/exterior.png")
	player.position = Vector3(0.4, 0.12, -2.8)
	player.rotation.y = -0.18
	player.pitch = -0.08
	await get_tree().create_timer(1).timeout
	get_viewport().get_texture().get_image().save_png(out + "/interior.png")
	player.position = Vector3(-2.0, 0.12, -2.1)
	player.rotation.y = 0.92
	player.pitch = -0.08
	await get_tree().create_timer(1).timeout
	get_viewport().get_texture().get_image().save_png(out + "/counter.png")
	# A real ray-selected shelf item, shown with the in-game interaction prompt.
	player.position = Vector3(2.04, 0.15, -3.2)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0
	await get_tree().create_timer(0.3).timeout
	for item in get_tree().get_nodes_in_group("pickup_items"):
		if item.home_transform.origin.distance_to(Vector3(2.04, 1.65, -4.92)) < 0.2:
			var direction: Vector3 = item.global_position - player.camera.global_position
			player.pitch = atan2(direction.y, -direction.z)
			break
	await get_tree().create_timer(0.2).timeout
	if player.grabber.try_grab():
		player.grabber.hold_distance = 0.80
		await get_tree().create_timer(1.0).timeout
		player.mouse_captured = true
		pause_panel.get_parent().visible = true
		await get_tree().create_timer(0.1).timeout
		get_viewport().get_texture().get_image().save_png(out + "/carrying.png")
	player.grabber.drop()
	pause_panel.get_parent().visible = false
	player.position = Vector3(6.0, 0.15, -11.8)
	player.rotation.y = 0.48
	player.pitch = -0.12
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(out + "/backroom.png")
	player.position = Vector3(3.7, 0.15, -11.7)
	player.rotation.y = 1.30
	player.pitch = -0.25
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(out + "/kitchenette.png")
	player.position = Vector3(-1.85, 0.15, -8.0)
	player.rotation.y = 0
	player.pitch = -0.12
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(out + "/drinks.png")
	for shot in [
		["hollow-road", Vector3(66, 1.3, 18), -0.7, -0.05],
		["container-home", Vector3(108, 6.15, -57), -0.45, 0.10],
		["home-studio", Vector3(119.8, 9.1, -74.4), -0.3, -0.15],
		["home-bathroom", Vector3(120.05, 9.1, -78.0), -0.5, -0.4],
		["home-garage", Vector3(118, 6.15, -70), 0.0, -0.05]]:
		player.position = shot[1]
		player.velocity = Vector3.ZERO
		player.rotation.y = shot[2]
		player.pitch = shot[3]
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/" + shot[0] + ".png")
	print("RENDER_FPS: ", Engine.get_frames_per_second())
	print("CAPTURE_OK")
	_stop_capture_audio(self)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _stop_capture_audio(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
		node.stop()
	for child in node.get_children():
		_stop_capture_audio(child)

func _capture_truck() -> void:
	player.test_mode = true
	player.capture_mouse(false)
	pause_panel.get_parent().visible = false
	var preview := Camera3D.new()
	add_child(preview)
	preview.position = truck.position+Vector3(-2.8, 1.9, 3.4)
	preview.look_at(truck.position+Vector3(0,0.9,0))
	preview.make_current()
	DirAccess.make_dir_recursive_absolute("res://artifacts")
	await get_tree().create_timer(2).timeout
	get_viewport().get_texture().get_image().save_png("res://artifacts/kei-truck.png")
	player.position = truck.to_global(Vector3(1.35, 0.05, -0.5))
	await get_tree().create_timer(0.2).timeout
	truck.enter(player)
	await get_tree().create_timer(1).timeout
	get_viewport().get_texture().get_image().save_png("res://artifacts/kei-driver.png")
	truck.look(Vector2(-620,130))
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("res://artifacts/kei-passenger.png")
	print("TRUCK_CAPTURE_OK")
	_stop_capture_audio(self)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _capture_landmarks() -> void:
	player.test_mode = true
	player.capture_mouse(false)
	pause_panel.get_parent().visible = false
	var preview := Camera3D.new()
	preview.far = 240
	add_child(preview)
	preview.make_current()
	DirAccess.make_dir_recursive_absolute("res://artifacts")
	for shot in [
		["ridge-turnout",Vector3(89,11,-78),Vector3(76,6,-94)],
		["creek-access",Vector3(126,7,-113),Vector3(142,0,-95)],
		["forestry-track",Vector3(84,7,-9),Vector3(65,3,-23)],
		["driveway-details",Vector3(96,8,-54),Vector3(102,6,-63)],
		["house-setback",Vector3(88,13,-51),Vector3(113,7,-72)],
		["house-side-entry",Vector3(108,10,-66),Vector3(118,9,-76)],
		["house-front-window",Vector3(118,8.5,-63),Vector3(118,9,-75)],
		["tunnel",Vector3(-89,3,29),Vector3(-110,3.4,25)],
		["covered-bridge",Vector3(129,5,-119),Vector3(159,4.7,-120)],
		["bridge-river",Vector3(166,7,-96),Vector3(165,2,-120)]]:
		preview.position = shot[1]
		preview.look_at(shot[2])
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("res://artifacts/"+shot[0]+".png")
	# Capture the actual driver-facing refusal, with the normal in-game HUD.
	truck.position = Vector3(132,3.1,-120)
	truck.rotation = Vector3(0,-PI/2,0)
	truck.speed = 0
	truck.velocity = Vector3.ZERO
	truck.test_mode = true
	truck.test_brake = true
	await get_tree().create_timer(0.6).timeout
	player.position = truck.to_global(Vector3(1.35,0.05,-0.5))
	await get_tree().create_timer(0.2).timeout
	if truck.enter(player):
		player.mouse_captured = true
		pause_panel.get_parent().visible = true
		truck.test_brake = false
		truck.test_throttle = 1
		await get_tree().create_timer(6.5).timeout
		get_viewport().get_texture().get_image().save_png("res://artifacts/town-refusal.png")
	print("LANDMARK_CAPTURE_OK")
	_stop_capture_audio(self)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _setup_physical_world() -> void:
	PhysicalProps.crate(self, Vector3(4.3, 0.08, -12.9))
	PhysicalProps.work_light(self, Vector3(2.25, 0.64, -13.8))
	for i in range(3):
		var item := PickupItem.new()
		item.configure(i == 1, Vector3(0.16, 0.18, 0.16), materials["cream"], materials["soup"])
		item.is_product = false
		item.display_name = "Spare supplies"
		item.persistent_id = "crate_supplies_" + str(i)
		item.position = Vector3(4.08 + i * 0.20, 0.26, -12.9)
		add_child(item)
	var first := get_child_count()
	_box("Brass maintenance tag", Vector3(0.24, 0.025, 0.16), Vector3(2.65, 0.10, -15.1), "yellow")
	var mark := _text("04", Vector3(2.65, 0.115, -15.1), 32, 0.004, Color("252b25"))
	mark.rotation.x = -PI/2
	var tag := _physicalize(first, "maintenance_tag", "Brass maintenance tag", 0.15)
	tag.evidence = true

func quit_game() -> void:
	if is_instance_valid(world_state) and world_state.enabled:
		if not world_state.save_world():
			return
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

func _capture_physics() -> void:
	player.test_mode = true
	player.capture_mouse(false)
	player.position = Vector3(5.6, 0.15, -12.1)
	player.rotation.y = 0.8
	player.pitch = -0.20
	pause_panel.get_parent().visible = false
	await get_tree().create_timer(3).timeout
	DirAccess.make_dir_recursive_absolute("res://artifacts")
	get_viewport().get_texture().get_image().save_png("res://artifacts/physical-backroom.png")
	player.position = Vector3(4.4, 0.15, -13.1)
	player.rotation.y = 0.8
	player.pitch = -0.52
	for item in get_tree().get_nodes_in_group("physical_props"):
		if item.persistent_id == "backroom_sofa":
			item.place_at(Transform3D(Basis(Vector3.UP, 0.2), Vector3(3.1, 0.65, -12.0)))
	player.flashlight.visible = true
	await get_tree().create_timer(2).timeout
	get_viewport().get_texture().get_image().save_png("res://artifacts/physical-investigation.png")
	pause_panel.get_parent().visible = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://artifacts/physical-menu.png")
	_stop_capture_audio(self)
	await get_tree().create_timer(0.2).timeout
	print("PHYSICS_CAPTURE_OK")
	get_tree().quit()

func _small_fridge(id: String, at: Vector3, size: Vector3, yaw: float = 0) -> void:
	var frame := Node3D.new()
	frame.name = id
	frame.position = at
	frame.rotation.y = yaw
	add_child(frame)
	for side in [-1,1]:
		_box("Fridge side",Vector3(0.05,size.y,size.z),Vector3(side*(size.x-0.05)*0.5,size.y*0.5,0),"cream",true,frame)
	for y in [0.025,size.y-0.025]:
		_box("Fridge case",Vector3(size.x,0.05,size.z),Vector3(0,y,0),"white",true,frame)
	_box("Fridge back",Vector3(size.x,size.y,0.05),Vector3(0,size.y*0.5,-size.z*0.5+0.025),"white",true,frame)
	_box("Fridge shelf",Vector3(size.x-0.10,0.025,size.z-0.08),Vector3(0,size.y*0.46,0),"white",true,frame)
	var leaf := InteractiveDoor.create(frame,id+"_door","Refrigerator door",Vector3(-size.x*0.5+0.04,0.04,size.z*0.5+0.035),Vector3(size.x-0.08,size.y-0.08,0.045),Vector3((size.x-0.08)*0.5,(size.y-0.08)*0.5,0),materials["white"],-PI*0.55)
	_box("Fridge handle",Vector3(0.035,0.22,0.065),Vector3(size.x-0.16,size.y*0.65,0.04),"metal",false,leaf.visuals)
