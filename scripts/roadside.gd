extends RefCounted
## Small rural destinations, with graded access kept clear of procedural trees.
var host: Node3D
var _hills: WeakRef
var hills: RefCounted:
	get:
		return _hills.get_ref()
var routes: Array[Dictionary] = []

func plan(map: RefCounted) -> void:
	_hills = weakref(map)
	_add_route("Ridge turnout", [Vector3(94,6,-88),Vector3(84,6,-89),Vector3(76,6,-94)], 10.0, "gravel")
	_add_route("Creek pull-off", [Vector3(120,3.5,-118),Vector3(121,3.5,-109),Vector3(129,3.5,-103)], 7.0, "gravel")
	_add_route("Creek footpath", [Vector3(130,3.5,-103),Vector3(138,2.2,-101),Vector3(144,0.2,-97),Vector3(148,-0.8,-91)], 1.5, "dirt")
	_add_route("Forestry access", [Vector3(85,2.5,-13),Vector3(76,2.5,-17),Vector3(65,3,-23),Vector3(57,4,-33)], 4.4, "dirt")
	# Match each junction to the existing road instead of approximating its height.
	for index in [0,1,3]:
		var points: PackedVector3Array = routes[index].points
		var closest := Vector3.INF
		for p in hills.lane:
			if Vector2(p.x,p.z).distance_to(Vector2(points[0].x,points[0].z)) < Vector2(closest.x,closest.z).distance_to(Vector2(points[0].x,points[0].z)):
				closest = p
		points[0] = closest
		points[1].y = closest.y
		routes[index].points = points

func _add_route(label: String, points: Array, width: float, material: String) -> void:
	routes.append({"label":label,"points":PackedVector3Array(points),"width":width,"material":material})

func profile(x: float, z: float) -> Vector2:
	var best := Vector2(INF,0)
	var p := Vector2(x,z)
	for route in routes:
		var points: PackedVector3Array = route.points
		for i in range(points.size()-1):
			var a := Vector2(points[i].x,points[i].z)
			var b := Vector2(points[i+1].x,points[i+1].z)
			var t := clampf((p-a).dot(b-a)/(b-a).length_squared(),0,1)
			var distance := p.distance_to(a.lerp(b,t))-float(route.width)*0.5
			if distance < best.x:
				best = Vector2(distance,lerpf(points[i].y,points[i+1].y,t)-0.15)
	return best

func build(station: Node3D) -> void:
	host = station
	host._mat("ditch", "444a3d", "dirt")
	host._mat("repair", "343a3b", "asphalt")
	for route in routes:
		hills._ribbon(route.points,route.width,0,route.material,true,true)
		host.get_child(host.get_child_count()-1).name = route.label
	_drainage()
	_utilities()
	_landmarks()
	_details()

func _post(at: Vector3, height: float, material: String = "bark") -> void:
	host._box("Roadside post",Vector3(0.13,height,0.13),at+Vector3.UP*height*0.5,material)

func _bench(at: Vector3) -> void:
	var first: int = host.get_child_count()
	for x in [-0.7,0.7]:
		host._box("Bench legs",Vector3(0.1,0.48,0.48),at+Vector3(x,0.24,0),"metal")
	for z in [-0.19,0,0.19]:
		host._box("Bench seat slat",Vector3(1.9,0.08,0.16),at+Vector3(0,0.51,z),"laminate")
	for x in [-0.7,0.7]:
		host._box("Bench back upright",Vector3(0.07,0.48,0.07),at+Vector3(x,0.75,-0.23),"metal")
	host._box("Bench back",Vector3(1.9,0.24,0.07),at+Vector3(0,0.87,-0.23),"laminate")
	for i in range(first,host.get_child_count()):
		preload("res://scripts/seat_spot.gd").attach(host.get_child(i),at+Vector3(0,.55,0),PI)

func _sign(words: String, at: Vector3, width: float = 1.6) -> void:
	_post(at,1.9)
	host._box("Rural notice",Vector3(width,0.55,0.08),at+Vector3(0,1.65,0),"green")
	host._text(words,at+Vector3(0,1.65,0.05),24,0.007)

func _landmarks() -> void:
	_bench(Vector3(74,6,-97))
	_sign("LAUREL RIDGE",Vector3(79,6,-98),2.1)
	# A short timber rail only on the exposed edge; both ends remain open.
	for x in [71,74,77,80]:
		_post(Vector3(x,6,-99),1.0)
	host._box("Overlook timber rail",Vector3(9.3,0.15,0.15),Vector3(75.5,6.8,-99),"bark")
	_bench(Vector3(146,-0.65,-91))
	_sign("CREEK ACCESS\nPACK IT OUT",Vector3(127,3.5,-107),1.9)
	# Gate is on the forestry spur, never across the public road or bridge.
	var gate := Vector3(65,3,-23)
	for z in [-2.4,2.4]:
		_post(gate+Vector3(0,0,z),1.4,"metal")
	host._box("Forestry gate",Vector3(0.12,0.14,4.8),gate+Vector3(0,1,0),"yellow")
	host._rod(gate+Vector3(0,0.3,-2.4),gate+Vector3(0,1,2.4),0.045,"metal")
	_sign("FOREST SERVICE\nAUTHORIZED ACCESS",Vector3(68,3,-26),2.5)
	# Compact pump shed beyond the yard, off the driveway and stairs.
	var shed := Vector3(128,5.88,-89)
	for dx in [-1.2,1.2]:
		for dz in [-1.2,1.2]:
			shed.y = maxf(shed.y,hills.height_at(shed.x+dx,shed.z+dz)+0.04)
	host._box("Pump shed footing",Vector3(2,0.15,2),shed,"concrete")
	for x in [-0.86,0.86]:
		host._box("Pump shed side",Vector3(0.08,1.8,1.8),shed+Vector3(x,0.95,0),"trim")
	host._box("Pump shed back",Vector3(1.8,1.8,0.08),shed+Vector3(0,0.95,-0.86),"trim")
	for x in [-0.65,0.65]:
		host._box("Shed door jamb",Vector3(0.5,1.8,0.08),shed+Vector3(x,0.95,0.86),"trim")
	host._box("Shed header",Vector3(0.8,0.25,0.08),shed+Vector3(0,1.725,0.86),"trim")
	host._box("Water pump",Vector3(0.55,0.6,0.55),shed+Vector3(0,0.4,-0.25),"metal")
	var roof: MeshInstance3D = host._box("Pump shed roof",Vector3(2.15,0.12,2.15),shed+Vector3(0,1.94,0),"roof")
	roof.rotation.z = 0.08
	preload("res://scripts/interactive_door.gd").create(host,"pump_shed_door","Pump shed door",shed+Vector3(-0.35,0.12,0.93),Vector3(0.70,1.46,0.06),Vector3(0.35,0.73,0),host.materials["siding"],-PI*0.55)
	for y in [1.25,1.36,1.47]:
		host._box("Pump vent",Vector3(0.5,0.035,0.03),shed+Vector3(0,y,0.97),"dark",false)

func _drainage() -> void:
	# V-shaped stone-lined drainage sits beyond the shoulder. Split at the driveway.
	for ends in [[-82.0,-66.0],[-58.0,-42.0]]:
		var edge := PackedVector3Array()
		for z in range(int(ends[0]),int(ends[1])+1,2):
			edge.append(Vector3(100,hills.height_at(100,z)+0.035,z))
		hills._ribbon(edge,1.15,0,"ditch",false)
		for p in edge:
			for side in [-0.6,0.6]:
				host._box("Drainage stone",Vector3(0.32,0.18,0.5),p+Vector3(side,0.05,0),"concrete",false)
	# Two visible pipe mouths; the buried section runs beneath the drive.
	for z in [-65.2,-58.8]:
		var at := Vector3(100,5.49,z)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.29
		torus.outer_radius = 0.43
		ring.mesh = torus
		ring.material_override = host.materials["concrete"]
		ring.position = at
		ring.rotation.x = PI/2
		host.add_child(ring)
		var opening: MeshInstance3D = host._cylinder(at,0.29,0.06,"black",-1,16)
		opening.rotation.x = PI/2
		host._box("Culvert headwall",Vector3(1.5,0.14,0.3),at+Vector3(0,0.43,0),"concrete")
	_post(Vector3(102,5.9,-58.3),1.05)
	host._box("Mailbox",Vector3(0.32,0.30,0.55),Vector3(102,7.06,-58.3),"metal")
	host._box("Mailbox flag",Vector3(0.04,0.20,0.11),Vector3(102.19,7.15,-58.2),"red",false)
	host._text("12",Vector3(102,6.65,-57.99),32,0.008)

func _wire(a: Vector3, b: Vector3) -> void:
	var previous := a
	for i in range(1,9):
		var t := float(i)/8
		var p := a.lerp(b,t)-Vector3.UP*sin(t*PI)*0.65
		host._rod(previous,p,0.022,"dark")
		previous = p

func _utilities() -> void:
	var previous := Vector3(20,8.2,18)
	var house_pole := Vector3.ZERO
	for index in range(0,hills.lane.size()-20,14):
		var p: Vector3 = hills.lane[index]
		var tangent: Vector3 = hills.lane[mini(index+1,hills.lane.size()-1)]-p
		p += Vector3(tangent.z,0,-tangent.x).normalized()*7.5
		p.y = hills.height_at(p.x,p.z)
		# Keep the upper turnout clear: service line ends beside the house junction.
		if p.z < -72:
			break
		host._box("Utility pole",Vector3(0.23,8.6,0.23),p+Vector3.UP*4.3,"bark")
		host._box("Utility crossarm",Vector3(1.6,0.12,0.14),p+Vector3.UP*8.1,"bark",false)
		for x in [-0.65,0.65]:
			host._cylinder(p+Vector3(x,8.3,0),0.08,0.20,"cream")
		_wire(previous,p+Vector3.UP*8.3)
		previous = p+Vector3.UP*8.3
		house_pole = previous
	_wire(house_pole,Vector3(120.5,11.5,-79))
	host._box("House service mast",Vector3(0.06,2.7,0.06),Vector3(120.5,10.2,-79),"metal",false)
	host._box("Electric meter",Vector3(0.2,0.4,0.3),Vector3(120.4,7.6,-79),"metal")
	host._box("House utility cabinet",Vector3(0.8,0.9,0.5),Vector3(121.2,6.4,-78.8),"trim")
	for row in range(3):
		for column in range(5-row):
			var log_piece: MeshInstance3D = host._cylinder(Vector3(117+column*0.24+row*0.12,6.14+row*0.21,-81),0.13,0.6,"bark",-1,7)
			log_piece.rotation.x = PI/2

func _details() -> void:
	for index in range(9,hills.lane.size()-2,12):
		var p: Vector3 = hills.lane[index]
		var tangent: Vector3 = hills.lane[index+1]-p
		var side := Vector3(-tangent.z,0,tangent.x).normalized()
		for direction in [-1,1]:
			var at: Vector3 = p+side*4.4*direction
			# Leave driveway and turnout mouths unobstructed.
			if profile(at.x,at.z).x < 1 or (at.z > -68 and at.z < -56):
				continue
			at.y = hills.height_at(at.x,at.z)
			_post(at,0.8,"white")
			host._box("Road reflector",Vector3(0.14,0.13,0.15),at+Vector3.UP*0.7,"amber",false)
	# Sparse chevrons mark the tighter bend approaching the bridge.
	for point in [Vector2(106,-103),Vector2(112,-110)]:
		var at := Vector3(point.x,hills.height_at(point.x,point.y),point.y)
		_post(at,1.6,"metal")
		host._box("Bend chevron",Vector3(0.65,0.65,0.08),at+Vector3.UP*1.45,"yellow")
		host._text("›",at+Vector3(0,1.45,0.05),52,0.014,Color("17201c"))
	for index in [18,44,72]:
		var p: Vector3 = hills.lane[index]
		hills._ribbon(PackedVector3Array([p,hills.lane[index+1]]),1.4,0.007,"repair",false)
