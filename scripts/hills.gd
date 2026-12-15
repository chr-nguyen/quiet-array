extends RefCounted
## Rural extension. Road and terrain share the same sampled elevation profile.
const RoadLandmarks = preload("res://scripts/road_landmarks.gd")
const InteractiveDoor = preload("res://scripts/interactive_door.gd")
const Roadside = preload("res://scripts/roadside.gd")
var roadside := Roadside.new()
const HOME := Vector3(118, 6, -76)
var station: Node3D
var lane := PackedVector3Array()
var driveway := PackedVector3Array()
var street_outline := PackedVector2Array()
var town_road := PackedVector3Array([Vector3(184,2.04,-120),Vector3(209,2.04,-120)])

static func is_indoors(at: Vector3) -> bool:
	return at.x > HOME.x-2.12 and at.x < HOME.x+3.72 and absf(at.z-HOME.z) < 3.95 and at.y > HOME.y and at.y < HOME.y+5.7

func build(host: Node3D) -> void:
	station = host
	station._mat("siding", "b4bcae")
	station._mat("trim", "60746b")
	station._mat("gravel", "939386", "dirt")
	station._mat("home_liner", "302936")
	station._mat("home_wall", "292631")
	station._mat("home_floor", "30242e")
	station._mat("home_ceiling", "23212b")
	station._mat("home_slate", "333640")
	station._mat("laminate", "9e8768")
	var curve := Curve3D.new()
	curve.bake_interval = 2.0
	curve.add_point(Vector3(43, 0.04, 25), Vector3.ZERO, Vector3(18, 0, 0))
	curve.add_point(Vector3(78, 1.5, 4), Vector3(-9, -0.6, 12), Vector3(9, 0.6, -12))
	curve.add_point(Vector3(92, 3.7, -32), Vector3(-3, -0.6, 12), Vector3(3, 0.6, -12))
	curve.add_point(Vector3(94, 5.7, -56), Vector3(0, -0.4, 8), Vector3(0, 0, -4))
	curve.add_point(Vector3(94, 5.7, -68), Vector3(0, 0, 4), Vector3(0, 0.1, -8))
	curve.add_point(Vector3(94, 6.0, -90), Vector3(-2, 0.2, 10), Vector3(2, -0.2, -10))
	curve.add_point(Vector3(110, 4.5, -115), Vector3(-10, 0.7, 4), Vector3(10, -0.7, -4))
	curve.add_point(Vector3(135, 2.5, -120), Vector3(-8, 0.6, 0), Vector3(5, -0.2, 0))
	curve.add_point(Vector3(146, 2.04, -120), Vector3(-4, 0.1, 0), Vector3.ZERO)
	lane = curve.get_baked_points()
	var street_right := PackedVector2Array()
	for i in range(lane.size()):
		var tangent := lane[mini(i+1, lane.size()-1)] - lane[maxi(i-1, 0)]
		var side := Vector3(-tangent.z, 0, tangent.x).normalized() * 3.3
		street_outline.append(Vector2(lane[i].x-side.x, lane[i].z-side.z))
		street_right.append(Vector2(lane[i].x+side.x, lane[i].z+side.z))
	street_right.reverse()
	street_outline.append_array(street_right)
	var drive := Curve3D.new()
	drive.bake_interval = 1.0
	drive.add_point(Vector3(94,5.70,-62),Vector3.ZERO,Vector3(8,0.2,0))
	drive.add_point(Vector3(113,6.08,-64),Vector3(-5,0,2),Vector3(4,0,-2))
	drive.add_point(Vector3(118,6.08,-73),Vector3(0,0,4),Vector3.ZERO)
	driveway = drive.get_baked_points()
	roadside.plan(self)
	_terrain()
	_ribbon(lane, 9.0, -0.045, "gravel", false)
	_ribbon(lane, 6.6, 0, "asphalt", true)
	for side in [-1.0, 1.0]:
		var edge := PackedVector3Array()
		for i in range(lane.size()):
			var tangent := lane[mini(i+1, lane.size()-1)] - lane[maxi(i-1, 0)]
			edge.append(lane[i] + Vector3(-tangent.z, 0, tangent.x).normalized() * side * 3.0)
		_ribbon(edge, 0.08, 0.015, "white", false)
	for i in range(3, lane.size()-2, 5):
		_ribbon(PackedVector3Array([lane[i], lane[i+1]]), 0.10, 0.018, "yellow", false)
	_ribbon(driveway,4.8,0,"gravel",true,true)
	_ribbon(PackedVector3Array([Vector3(118,5.90,-59),Vector3(118,6.08,-62),Vector3(118,6.08,-75)]),14,0,"gravel",true)
	_ribbon(town_road,6.6,0,"asphalt",true)
	roadside.build(station)
	_house()
	_trees()
	RoadLandmarks.new().build(station, self)
	station._box("Hollow sign post", Vector3(0.12, 2.1, 0.12), Vector3(43, 1.05, 19), "bark")
	station._box("Hollow road sign", Vector3(3.3, 0.65, 0.12), Vector3(43, 1.9, 19), "green")
	station._text("LAUREL HOLLOW →", Vector3(43, 1.9, 19.08), 28, 0.009)

func _profile(x: float, z: float) -> Vector2:
	var best := Vector2(INF, 0)
	var p := Vector2(x, z)
	for path in [lane,driveway,town_road]:
		for i in range(path.size()-1):
			var a := Vector2(path[i].x, path[i].z)
			var b := Vector2(path[i+1].x, path[i+1].z)
			var t := clampf((p-a).dot(b-a) / (b-a).length_squared(), 0, 1)
			var distance := p.distance_to(a.lerp(b, t))
			if distance < best.x:
				best = Vector2(distance, lerpf(path[i].y, path[i+1].y, t)-0.12)
	return best

func height_at(x: float, z: float) -> float:
	var hills := 3.0 + 8.0 * pow(sin(x*0.025 + z*0.016), 2) + 5.0 * pow(sin(z*0.035-0.8), 2)
	var profile := _profile(x, z)
	var height := lerpf(profile.y, hills, smoothstep(6, 25, profile.x))
	var clearing := maxf(absf(x)-27, maxf(-z-21, z-34))
	height = lerpf(-0.07, height, smoothstep(0, 23, clearing))
	var highway := maxf(maxf(-112-x, x-43), absf(z-25)-5)
	height = lerpf(-0.07, height, smoothstep(0, 12, highway))
	var tunnel_ridge := 20.0*exp(-pow((x+127)/20.0,2)-pow((z-25)/30.0,2))
	height = maxf(height, tunnel_ridge*smoothstep(0,10,-x-110))
	# The eastern road crosses a carved riverbed rather than floating over flat dirt.
	var river_distance := absf(x-RoadLandmarks.river_x(z))
	height = lerpf(-4.5, height, smoothstep(6,15,river_distance))
	var home_distance := maxf(absf(x-118)-9, absf(z+75)-13)
	height = lerpf(5.88, height, smoothstep(0, 12, home_distance))
	var access := roadside.profile(x,z)
	height = lerpf(access.y,height,smoothstep(2.5,8,access.x))
	# Preserve a graded roadbed after blending the house clearing and creek banks.
	height = lerpf(profile.y,height,smoothstep(4.5,14,profile.x))
	# A shallow uphill ditch drains through the pipe beneath the driveway.
	if z > -84 and z < -40 and (z < -65 or z > -59):
		var ditch_weight := (1.0-smoothstep(0.4,2.0,absf(x-100)))*smoothstep(4.5,5.5,profile.x)
		height -= 0.5*ditch_weight
	return height

func _terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-140, 220, 2):
		for z in range(-160, 140, 2):
			var a := Vector3(x, height_at(x,z), z)
			var b := Vector3(x+2, height_at(x+2,z), z)
			var c := Vector3(x, height_at(x,z+2), z+2)
			var d := Vector3(x+2, height_at(x+2,z+2), z+2)
			for p in [a,b,c,b,d,c]:
				surface.set_uv(Vector2(p.x, p.z)*0.15)
				surface.add_vertex(p)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "Appalachian hills"
	mesh.mesh = surface.commit()
	mesh.material_override = station.materials["dirt"]
	station.add_child(mesh)
	mesh.create_trimesh_collision()
	for x in [-138, 218]:
		station._boundary(Vector3(x, 20, -10), Vector3(1, 70, 300))
	for z in [-158, 138]:
		station._boundary(Vector3(40, 20, z), Vector3(360, 70, 1))

func _ribbon(points: PackedVector3Array, width: float, lift: float, mat: String, solid: bool, clip_street: bool = false) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in range(points.size()):
		var tangent := points[mini(i+1, points.size()-1)] - points[maxi(i-1, 0)]
		var side := Vector3(-tangent.z, 0, tangent.x).normalized()*width*0.5
		left.append(points[i]-side+Vector3.UP*lift)
		right.append(points[i]+side+Vector3.UP*lift)
	for i in range(points.size()-1):
		var vertices := [left[i], left[i+1], right[i], right[i], left[i+1], right[i+1]]
		for triangle in range(2):
			var a: Vector3 = vertices[triangle*3]
			var b: Vector3 = vertices[triangle*3+1]
			var c: Vector3 = vertices[triangle*3+2]
			var polygon := PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])
			var pieces: Array[PackedVector2Array] = [polygon]
			if clip_street:
				pieces = Geometry2D.clip_polygons(polygon, street_outline)
			var plane := Plane(a,b,c)
			for piece in pieces:
				var indices := Geometry2D.triangulate_polygon(piece)
				for j in range(0, indices.size(), 3):
					var tri: Array[Vector3] = []
					for k in range(3):
						var uv := piece[indices[j+k]]
						var y := (plane.d - plane.normal.x*uv.x - plane.normal.z*uv.y) / plane.normal.y
						if clip_street:
							var road := street_profile(uv)
							y = lerpf(road.y, y, smoothstep(3.3, 5.8, road.x))
						tri.append(Vector3(uv.x,y,uv.y))
					# Godot's front faces wind clockwise as viewed from above.
					if (tri[1]-tri[0]).cross(tri[2]-tri[0]).y > 0:
						tri.reverse()
					for p in tri:
						surface.set_uv(Vector2(p.x,p.z)*0.3)
						surface.add_vertex(p)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "Hollow lane " + mat
	mesh.mesh = surface.commit()
	mesh.material_override = station.materials[mat]
	station.add_child(mesh)
	if solid:
		mesh.create_trimesh_collision()

func box(label: String, size: Vector3, at: Vector3, mat: String, solid: bool = true) -> MeshInstance3D:
	return station._box(label, size, HOME+at, mat, solid)

func _house() -> void:
	# Widened 6 x 8 m modules; the west stair and garage opening stay aligned.
	box("Garage slab", Vector3(6.4, 0.16, 8.4), Vector3(0.8, 0, 0), "home_slate")
	box("Studio floor", Vector3(6.0, 0.18, 8), Vector3(0.8, 2.94, 0), "home_floor")
	box("Container flat roof", Vector3(6.3, 0.18, 8.3), Vector3(0.8, 5.8, 0), "roof")
	for x in [-2.2, 3.8]:
		box("Garage side", Vector3(0.15, 2.8, 8), Vector3(x, 1.48, 0), "siding")
		if x > 0:
			box("Studio side", Vector3(0.15, 2.75, 8), Vector3(x, 4.4, 0), "siding")
		else:
			box("Side entry rear wall", Vector3(0.15, 2.75, 2.6), Vector3(x, 4.4, -2.7), "siding")
			box("Side entry front wall", Vector3(0.15, 2.75, 4.3), Vector3(x, 4.4, 1.85), "siding")
			box("Side entry lintel", Vector3(0.15, 0.58, 1.1), Vector3(x, 5.485, -0.85), "siding")
		for z in range(-19, 20):
			var beside_door: bool = x < 0 and z*0.20 > -1.4 and z*0.20 < -0.3
			box("Corrugated steel rib", Vector3(0.065, 2.8 if beside_door else 5.55, 0.065), Vector3(x+signf(x)*0.09, 1.48 if beside_door else 2.95, z*0.20), "siding", false)
		for z in [-4, 4]:
			box("Container corner casting", Vector3(0.21, 5.7, 0.20), Vector3(x, 2.9, z), "trim")
	for y in [0.17, 2.88, 5.7]:
		box("Container perimeter rail", Vector3(6.1, 0.13, 8.12), Vector3(0.8, y, 0), "trim", false)
	box("Container back wall", Vector3(6.0, 5.6, 0.16), Vector3(0.8, 2.9, -4), "siding")
	box("Garage left jamb", Vector3(0.6, 2.8, 0.18), Vector3(-1.9, 1.48, 4), "trim")
	box("Garage right storage wall", Vector3(2.2, 2.8, 0.18), Vector3(2.7, 1.48, 4), "siding")
	var garage := InteractiveDoor.create(station,"garage_door","Garage roller door",HOME+Vector3(0,0.12,4),Vector3(3.12,2.48,0.09),Vector3(0,1.24,0),station.materials["metal"],0,Vector3.ZERO,true)
	garage.roller = true
	garage.restore(1,true)
	box("Garage workbench", Vector3(2.1, 0.12, 0.6), Vector3(0, 0.88, -3.45), "laminate")
	for x in [-0.9, 0.9]:
		box("Workbench leg", Vector3(0.08, 0.8, 0.45), Vector3(x, 0.44, -3.45), "metal")
	box("Tool chest", Vector3(0.65, 0.55, 0.45), Vector3(1.6, 0.36, -3.4), "red")
	_interior_finishes()
	# One centered front window; the only entrance is on the west side.
	box("Front window sill wall", Vector3(6.0, 1.0, 0.16), Vector3(0.8, 3.53, 4), "siding")
	box("Front window header", Vector3(6.0, 0.55, 0.16), Vector3(0.8, 5.5, 4), "siding")
	for x in [-1.55, 3.15]:
		box("Front window jamb", Vector3(1.30, 1.2, 0.16), Vector3(x, 4.63, 4), "siding")
	box("Single studio window", Vector3(3.4, 1.2, 0.04), Vector3(0.8, 4.63, 4), "glass")
	for x in [-0.92, 2.52]:
		box("Window frame upright", Vector3(0.06, 1.26, 0.10), Vector3(x, 4.63, 4.03), "trim")
	for y in [4.01, 5.25]:
		box("Window frame rail", Vector3(3.5, 0.06, 0.10), Vector3(0.8, y, 4.03), "trim")
	var entry := InteractiveDoor.create(station,"home_entry","Studio entry door",HOME+Vector3(-2.2,3.07,-0.36),Vector3(0.98,2.08,0.06),Vector3(0.49,1.04,0),station.materials["home_liner"],-PI/2,Vector3.ZERO,true)
	entry.closed_transform.basis = Basis(Vector3.UP,PI/2)
	entry.restore(1,true)
	station._box("Entry handle",Vector3(0.12,0.04,0.13),Vector3(0.87,1.0,0),"metal",false,entry.visuals)
	# Straight stair flight beside the long wall, landing at the side doorway.
	box("Side stair landing", Vector3(1.5, 0.12, 2.75), Vector3(-2.95, 2.97, -1.775), "metal", false)
	for i in range(16):
		box("Steel stair tread", Vector3(1.15, 0.08, 0.34), Vector3(-3.0, 0.15+i*0.185, 4.40-i*0.3125), "metal", false)
	_ribbon(PackedVector3Array([HOME+Vector3(-3,0.08,4.6), HOME+Vector3(-3,3.03,-0.4), HOME+Vector3(-3,3.03,-1.4)]), 1.15, 0, "metal", true)
	station.get_child(station.get_child_count()-1).visible = false
	_ribbon(PackedVector3Array([HOME+Vector3(-2.95,3.03,-0.4), HOME+Vector3(-2.95,3.03,-3.15)]), 1.5, 0, "metal", true)
	for x in [-3.58, -2.42]:
		for lift in [0.5, 0.95]:
			station._rod(HOME+Vector3(x, 0.08+lift, 4.6), HOME+Vector3(x, 3.03+lift, -0.4), 0.03, "metal")
		for i in range(5):
			box("Stair rail post", Vector3(0.05, 0.95, 0.05), Vector3(x, 0.555+i*0.7375, 4.6-i*1.25), "metal")
		var guard := box("Stair guard", Vector3(0.06, 0.85, 5.81), Vector3(x, 2.02, 2.1), "glass")
		guard.rotation.x = atan2(2.95, 5.0)
		guard.visible = false
	for z in [-3.13, -1.75, -0.45]:
		box("Landing outside post", Vector3(0.06, 0.95, 0.06), Vector3(-3.67, 3.51, z), "metal")
	for y in [3.5, 3.98]:
		box("Landing outer rail", Vector3(0.06, 0.06, 2.75), Vector3(-3.67, y, -1.775), "metal")
		box("Landing end rail", Vector3(1.5, 0.06, 0.06), Vector3(-2.95, y, -3.13), "metal")
	box("Landing outer guard", Vector3(0.06, 0.9, 2.75), Vector3(-3.67, 3.5, -1.775), "glass").visible = false
	box("Landing end guard", Vector3(1.5, 0.9, 0.06), Vector3(-2.95, 3.5, -3.13), "glass").visible = false
	preload("res://scripts/roof_lounge.gd").new().build(station)
	preload("res://scripts/home_services.gd").new().build(station)
	preload("res://scripts/home_decor.gd").new().build(station)
	box("Garage ceiling light", Vector3(0.5,0.06,0.3), Vector3(0,2.6,0), "lamp", false)
	station._light(HOME+Vector3(0,2.45,0),Color("ffe3c5"),0.8,5,true)
	station._light(HOME+Vector3(-2.65, 5.2, -0.85), Color("ffd69a"), 1.3, 9, true)
	box("Porch light", Vector3(0.20, 0.25, 0.15), Vector3(-2.35, 5.1, -0.85), "lamp", false)
	station._text("12", HOME+Vector3(1.9, 2.2, 4.12), 32, 0.009)

func _trees() -> void:
	preload("res://scripts/woodland.gd").build(station,self)

func street_profile(p: Vector2) -> Vector2:
	var best := Vector2(INF, 0)
	for i in range(lane.size()-1):
		var a := Vector2(lane[i].x,lane[i].z)
		var b := Vector2(lane[i+1].x,lane[i+1].z)
		var t := clampf((p-a).dot(b-a)/(b-a).length_squared(),0,1)
		var distance := p.distance_to(a.lerp(b,t))
		if distance < best.x:
			best = Vector2(distance,lerpf(lane[i].y,lane[i+1].y,t))
	return best

func _interior_finishes() -> void:
	# Thin interior linings follow the existing openings without changing collision.
	box("Charcoal east studio lining",Vector3(.008,2.59,7.82),Vector3(3.722,4.325,0),"home_wall",false)
	box("Charcoal west rear lining",Vector3(.008,2.59,2.5),Vector3(-2.122,4.325,-2.66),"home_wall",false)
	box("Charcoal west front lining",Vector3(.008,2.59,4.21),Vector3(-2.122,4.325,1.805),"home_wall",false)
	box("Charcoal entry lintel lining",Vector3(.008,.47,1.1),Vector3(-2.122,5.385,-.85),"home_wall",false)
	box("Charcoal rear wall lining",Vector3(5.84,2.59,.008),Vector3(.8,4.325,-3.912),"home_wall",false)
	box("Dark front sill lining",Vector3(5.84,1,.008),Vector3(.8,3.53,3.912),"home_wall",false)
	box("Dark front header lining",Vector3(5.84,.395,.008),Vector3(.8,5.4225,3.912),"home_wall",false)
	for x in [-1.51,3.11]:
		box("Dark window jamb lining",Vector3(1.22,1.2,.008),Vector3(x,4.63,3.912),"home_wall",false)
	box("Dark studio ceiling",Vector3(5.84,.008,7.82),Vector3(.8,5.627,0),"home_ceiling",false)
	for x in [-2.122,3.722]:
		box("Charcoal garage lining",Vector3(.008,2.70,7.82),Vector3(x,1.48,0),"home_wall",false)
	box("Charcoal garage rear lining",Vector3(5.84,2.70,.008),Vector3(.8,1.48,-3.912),"home_wall",false)
	box("Charcoal garage front storage lining",Vector3(2.12,2.70,.008),Vector3(2.66,1.48,3.902),"home_wall",false)
	box("Charcoal garage front jamb lining",Vector3(.52,2.70,.008),Vector3(-1.86,1.48,3.902),"home_wall",false)
