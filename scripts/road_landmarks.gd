extends RefCounted
## Closed onward routes: an Appalachian rock tunnel and a timber covered bridge.
const TUNNEL_GATE_X := -109.0
const BRIDGE_OFFSET := Vector3(32,2,-145)
var host: Node3D

static func river_x(z: float) -> float:
	return 132.0 + sin(z*0.022)*5.0 + maxf(0, -z)*0.30

func build(station: Node3D, hills: RefCounted) -> void:
	host = station
	host._mat("bridge_red", "763f32")
	host._mat("bridge_timber", "a38c61")
	host._mat("river_water", "355d69", "", 0.12)
	host._mat("river_ripple", "62828a")
	host._mat("tunnel_stone", "797d76", "concrete")
	# Extend both ends of Route 09. The existing forecourt junction is retained.
	for ends in [Vector2(-112,-85)]:
		var center: float = (ends.x+ends.y)*0.5
		var length: float = ends.y-ends.x
		host._box("Route 09 continuation", Vector3(length,0.08,8),Vector3(center,0,25),"asphalt")
		for z in [21.3,28.7]:
			host._box("Continued road edge",Vector3(length,0.008,0.08),Vector3(center,0.046,z),"white",false)
		for x in range(ceili(ends.x/7)*7, int(ends.y),7):
			host._box("Continued center dash",Vector3(3,0.008,0.09),Vector3(x,0.046,25),"yellow",false)
	var water := PackedVector3Array()
	for z in range(-156,141,4):
		water.append(Vector3(river_x(z),-2.3,z))
	hills._ribbon(water,20,0,"river_water",false)
	for i in range(55):
		var z := -140.0+i*5.0
		var x := river_x(z)+sin(i*2.1)*5.5
		host._box("River current glint",Vector3(0.07,0.012,1.5+fmod(i,3)),Vector3(x,-2.285,z),"river_ripple",false).rotation.y = 0.15
	_tunnel()
	# Build the bridge once, then move its complete structure onto the onward road.
	var first_bridge_child := host.get_child_count()
	_bridge()
	for index in range(first_bridge_child,host.get_child_count()):
		var part := host.get_child(index) as Node3D
		part.position += BRIDGE_OFFSET
	_gate(TUNNEL_GATE_X, "TUNNEL CLOSED", PI/2)
	# Small reflective warning boards announce the closures before the entrance.
	for entry in [[-90.0,"TUNNEL AHEAD",PI/2]]:
		host._box("Route warning post",Vector3(0.12,2.2,0.12),Vector3(entry[0],1.1,30),"bark")
		var board: MeshInstance3D = host._box("Route warning board",Vector3(3.4,0.65,0.12),Vector3(entry[0],2.0,30),"green")
		board.rotation.y = entry[2]
		host._text(entry[1],Vector3(entry[0]+(0.08 if entry[2]>0 else -0.08),2,30),25,0.011,Color("e6d8b2"),entry[2])

func _gate(x: float, words: String, yaw: float) -> void:
	# A full collision panel prevents slipping through gaps between the visible bars.
	host._boundary(Vector3(x,1.5,25),Vector3(0.28,3.0,9))
	for z in [20.5,29.5]:
		host._box("Closure gate post",Vector3(0.25,2.8,0.25),Vector3(x,1.4,z),"metal")
	for y in [0.55,1.25,2.1]:
		host._box("Closure gate beam",Vector3(0.16,0.16,9),Vector3(x,y,25),"metal",false)
	for z in range(21,30):
		host._box("Closure gate bar",Vector3(0.10,2.1,0.06),Vector3(x,1.15,z),"metal",false)
	var board: MeshInstance3D = host._box("Road closure sign",Vector3(3.1,0.65,0.10),Vector3(x,1.6,25),"yellow",false)
	board.rotation.y = yaw
	host._text(words,Vector3(x+sin(yaw)*0.07,1.6,25),29,0.009,Color("252e2d"),yaw)
	for z in [20.6,29.4]:
		host._box("Amber closure beacon",Vector3(0.2,0.15,0.2),Vector3(x,2.86,z),"amber",false)
		host._light(Vector3(x,2.6,z),Color("ffbc72"),0.7,6)

func _tunnel() -> void:
	# Masonry portal, with rock continuing above and behind the arch.
	for z in [20.1,29.9]:
		host._box("Tunnel portal pier",Vector3(1.8,2.7,1.4),Vector3(-110,1.35,z),"tunnel_stone")
	for i in range(13):
		var a := (i+0.5)*PI/13
		var stone: MeshInstance3D = host._box("Tunnel arch voussoir",Vector3(1.8,1.4,1.25),Vector3(-110,2.7+sin(a)*4.9,25+cos(a)*4.9),"tunnel_stone")
		stone.rotation.x = -a-PI/2
	for z in [14.5,35.5]:
		host._box("Tunnel retaining wing",Vector3(2.2,5,10),Vector3(-110,2.4,z),"tunnel_stone")
	# Irregular rock face around the opening, merging into the terrain ridge.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(3,47,2):
		var column: Array[Vector3] = []
		for zz in [z,z+2]:
			var distance: float = absf(zz-25)
			var bottom := 2.7+sqrt(maxf(0,4.3*4.3-distance*distance)) if distance<4.3 else 0.0
			var top := maxf(bottom+1.0,15.0-distance*0.36+sin(zz*0.7)*0.7)
			var x := -112.0-distance*0.12
			column.append(Vector3(x,bottom,zz))
			column.append(Vector3(x,top,zz))
		for i in [0,2,1,1,2,3]:
			surface.add_vertex(column[i])
	surface.generate_normals()
	var cliff := MeshInstance3D.new()
	cliff.name = "Tunnel natural rock face"
	cliff.mesh = surface.commit()
	cliff.material_override = host.materials["dirt"]
	host.add_child(cliff)
	cliff.create_trimesh_collision()
	# Recessed dark end is behind the gate; this is intentionally not a playable tunnel.
	host._box("Tunnel dark recess",Vector3(0.2,7.2,8.4),Vector3(-113,3.6,25),"black")
	host._text("LAUREL RIDGE",Vector3(-109.05,8.4,25),32,0.017,Color("d9d7c1"),PI/2)
	for z in [21,29]:
		host._light(Vector3(-108.5,3.6,z),Color("e7cda4"),1.3,8)

func _beam(a: Vector3, b: Vector3, thickness: float) -> void:
	var beam: MeshInstance3D = host._box("Bridge timber brace",Vector3(thickness,a.distance_to(b),thickness),(a+b)*0.5,"bridge_timber",false)
	beam.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _bridge() -> void:
	for x in [114,152]:
		host._box("Bridge stone abutment",Vector3(3,5,9),Vector3(x,-2.4,25),"tunnel_stone")
	host._box("Covered bridge deck",Vector3(38,0.28,7),Vector3(133,-0.10,25),"bark")
	for x in range(115,152):
		host._box("Deck plank joint",Vector3(0.025,0.01,6.8),Vector3(x,0.045,25),"dark",false)
	for z in [21.5,28.5]:
		host._box("Covered bridge side",Vector3(38,2.0,0.17),Vector3(133,1.05,z),"bridge_red")
		for x in range(114,153,3):
			host._box("Bridge upright",Vector3(0.2,3.6,0.24),Vector3(x,1.8,z),"bridge_timber")
			if x<150:
				_beam(Vector3(x,0.3,z),Vector3(x+3,3.5,z),0.15)
		for y in [0.3,3.5]:
			host._box("Bridge long beam",Vector3(38,0.22,0.24),Vector3(133,y,z),"bridge_timber")
		for x in range(114,152):
			host._box("Bridge vertical siding",Vector3(0.035,1.95,0.04),Vector3(x,1.05,z+signf(z-25)*0.1),"red",false)
	for side in [-1,1]:
		var roof: MeshInstance3D = host._box("Covered bridge pitched roof",Vector3(40,0.18,4.5),Vector3(133,4.55,25+side*2.0),"roof")
		roof.rotation.x = side*atan2(2.0,4.0)
	for x in [114,152]:
		_beam(Vector3(x,3.5,21.5),Vector3(x,5.55,25),0.22)
		_beam(Vector3(x,5.55,25),Vector3(x,3.5,28.5),0.22)
		host._box("Bridge portal lintel",Vector3(0.25,0.25,7),Vector3(x,3.5,25),"bridge_timber")
	# No gate or barricade: the character refuses the onward town route.
	host._text("LAUREL CREEK",Vector3(113.8,3.65,25),30,0.015,Color("e3d8b9"),-PI/2)
	for x in [113,153]:
		host._light(Vector3(x,3.0,25),Color("ffdaa0"),1.6,10)
	for z in [20,30]:
		for x in range(98,114,3):
			host._box("Bridge approach guard post",Vector3(0.16,1.1,0.16),Vector3(x,0.55,z),"bark")
		host._box("Bridge approach guardrail",Vector3(16,0.22,0.12),Vector3(106,0.85,z),"metal")
