extends RefCounted
const HOME := Vector3(118,6,-76)
const Seat = preload("res://scripts/seat_spot.gd")
var host: Node3D
func box(title: String, size: Vector3, at: Vector3, material: String, solid: bool = true) -> MeshInstance3D:
	return host._box(title,size,HOME+at,material,solid)
func rod(a: Vector3, b: Vector3, radius: float, material: String) -> void:
	host._rod(HOME+a,HOME+b,radius,material)
func build(station: Node3D) -> void:
	host = station
	host._mat("roof_cushion","79506e")
	host._mat("roof_pink_bulb","ff69b5","",2.0)
	for i in range(24):
		box("Weathered roof deck plank",Vector3(6.04,0.06,0.32),Vector3(0.8,5.92,-3.96+i*0.344),"laminate")
	# Rail opening meets the ladder, leaving the plumbing vent clear.
	for x in [-2.28,3.88]:
		for z in [-4.04,-1.55,1.25,4.04]:
			box("Roof railing post",Vector3(0.09,1.05,0.09),Vector3(x,6.47,z),"bark")
		for y in [6.42,6.98]:
			if x < 0:
				box("Roof rail beside ladder",Vector3(0.07,0.07,1.08),Vector3(x,y,-3.50),"bark")
				box("Roof long rail",Vector3(0.07,0.07,5.59),Vector3(x,y,1.245),"bark")
			else:
				box("Roof long rail",Vector3(0.07,0.07,8.08),Vector3(x,y,0),"bark")
	for z in [-4.04,4.04]:
		for y in [6.42,6.98]:
			box("Roof end rail",Vector3(6.16,0.07,0.07),Vector3(.8,y,z),"bark")
	for z in [-2.69,-2.01]:
		rod(Vector3(-2.57,3.05,z),Vector3(-2.57,7.0,z),.035,"metal")
	for i in range(11):
		rod(Vector3(-2.57,3.22+i*.28,-2.69),Vector3(-2.57,3.22+i*.28,-2.01),.026,"metal")
	var ladder := Area3D.new()
	ladder.name = "RoofLadder"
	ladder.collision_layer = 8
	ladder.collision_mask = 0
	host.add_child(ladder)
	ladder.position = HOME+Vector3(-2.57,4.96,-2.35)
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(.22,3.9,.8)
	shape.shape = bounds
	ladder.add_child(shape)
	ladder.add_to_group("roof_ladders")
	ladder.set_meta("bottom",HOME+Vector3(-3.0,3.07,-2.35))
	ladder.set_meta("top",HOME+Vector3(-3.0,5.99,-2.35))
	ladder.set_meta("exit",HOME+Vector3(-1.65,5.99,-2.35))
	# Small hand-built lounge, assembled from timber and mismatched cushions.
	chair(Vector3(-.55,5.96,.9),-PI/2,0)
	chair(Vector3(2.15,5.96,.9),PI/2,1)
	chair(Vector3(.8,5.96,-1.05),PI,2)
	var first: int = host.get_child_count()
	for x in [-.49,.49]:
		for z in [-.35,.35]:
			box("Lounge table leg",Vector3(.09,.61,.09),Vector3(.8+x,6.255,.35+z),"bark")
	for i in range(5):
		box("Lounge table slat",Vector3(1.2,.08,.16),Vector3(.8,6.60,.35+(i-2)*.18),"laminate")
	host._physicalize(first,"home_roof_table","Handmade rooftop table",12)
	var corners: Array[Vector3] = [Vector3(-1.95,8.2,-3.5),Vector3(3.5,8.2,-3.5),Vector3(3.5,8.2,3.5),Vector3(-1.95,8.2,3.5)]
	for corner in corners:
		rod(Vector3(corner.x,5.95,corner.z),corner,.045,"bark")
	for edge in range(4):
		var a := corners[edge]
		var b := corners[(edge+1)%4]
		var previous := a
		for i in range(1,17):
			var t := i/16.0
			var point := a.lerp(b,t)-Vector3.UP*sin(t*PI)*.35
			rod(previous,point,.009,"metal")
			if i%2 == 0:
				rod(point,point-Vector3.UP*.12,.009,"metal")
				box("Christmas fairy bulb",Vector3(.065,.09,.065),point-Vector3.UP*.15,"roof_pink_bulb" if i%4 == 0 else "lamp",false)
			previous = point
	host._light(HOME+Vector3(.8,7.65,.5),Color("ffc58c"),1.5,7,false)
	host._light(HOME+Vector3(-1.7,7.5,2.9),Color("ff65b9"),1.1,5,false)
	host._light(HOME+Vector3(3.3,7.5,-2.8),Color("8bbaff"),.65,4,false)

func chair(at: Vector3, yaw: float, index: int) -> void:
	var first: int = host.get_child_count()
	var basis := Basis(Vector3.UP,yaw)
	for x in [-.26,.26]:
		for z in [-.24,.24]:
			var mesh := box("DIY chair leg",Vector3(.085,.45,.085),at+basis*Vector3(x,.225,z),"bark")
			mesh.basis = basis
	for part in [[Vector3(.63,.10,.61),Vector3(0,.47,0),"laminate"],[Vector3(.56,.09,.53),Vector3(0,.565,0),"roof_cushion"],[Vector3(.63,.43,.08),Vector3(0,.79,.27),"laminate"]]:
		var mesh := box("Lounge chair",part[0],at+basis*part[1],part[2])
		mesh.basis = basis
	var body: PickupItem = host._physicalize(first,"home_roof_chair_%d"%index,"Rooftop lounge chair",7)
	Seat.attach(body,HOME+at+Vector3.UP*.61,yaw)
