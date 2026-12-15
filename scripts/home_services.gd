extends RefCounted
## Rear wet wall: kitchen, bathroom and visible garage service runs share one stack.
const HOME := Vector3(118,6,-76)
var host: Node3D

func box(title: String, size: Vector3, at: Vector3, mat: String, solid: bool = true) -> MeshInstance3D:
	return host._box(title,size,HOME+at,mat,solid)

func pipe(title: String, points: Array[Vector3], radius: float, mat: String) -> void:
	for i in range(points.size()-1):
		var first := host.get_child_count()
		host._rod(HOME+points[i],HOME+points[i+1],radius,mat)
		var mesh := host.get_child(first)
		mesh.name = title
		mesh.add_to_group("home_plumbing")
		mesh.set_meta("ends",[HOME+points[i],HOME+points[i+1]])
		mesh.set_meta("system",mat)

func build(station: Node3D) -> void:
	host = station
	host._mat("home_copper","b87967")
	host._mat("home_cold","7399aa")
	host._mat("home_drain","b8b6b8")
	host._mat("home_service_dark","35323e")
	_kitchen()
	_bathroom()
	_plumbing()

func _kitchen() -> void:
	for x in [-1.45,-0.50]:
		box("Rear kitchen cabinet",Vector3(0.9,0.82,0.66),Vector3(x,3.46,-3.53),"home_service_dark")
		box("Kitchen drawer front",Vector3(0.82,0.17,0.025),Vector3(x,3.73,-3.185),"home_liner",false)
		box("Kitchen drawer pull",Vector3(0.22,0.025,0.035),Vector3(x,3.73,-3.16),"metal",false)
	box("Rear kitchen worktop",Vector3(2.76,0.07,0.75),Vector3(-0.55,3.91,-3.52),"home_slate")
	box("Sink cabinet support",Vector3(0.07,0.82,0.66),Vector3(0.77,3.46,-3.53),"home_service_dark")
	box("Kitchen sink rim",Vector3(0.55,0.025,0.49),Vector3(0.25,3.96,-3.48),"metal",false)
	box("Kitchen sink basin",Vector3(0.45,0.027,0.39),Vector3(0.25,3.97,-3.48),"dark",false)
	pipe("Kitchen faucet",[Vector3(0.25,3.94,-3.77),Vector3(0.25,4.23,-3.77),Vector3(0.25,4.23,-3.48)],0.021,"metal")
	box("Rear two burner hob",Vector3(0.66,0.035,0.47),Vector3(-1.28,3.97,-3.52),"black",false)
	for x in [-1.47,-1.09]:
		host._cylinder(HOME+Vector3(x,3.998,-3.52),0.115,0.014,"metal")
	box("Kitchen tile splashback",Vector3(2.76,0.58,0.02),Vector3(-0.55,4.24,-3.90),"home_slate",false)
	for x in [-1.42,-0.52]:
		box("Wall kitchen cupboard",Vector3(0.84,0.58,0.31),Vector3(x,5.03,-3.73),"home_liner")
		box("Cupboard handle",Vector3(0.025,0.17,0.025),Vector3(x+0.31,4.98,-3.56),"metal",false)
	host._small_fridge("home_fridge",HOME+Vector3(-1.76,3.07,-2.38),Vector3(0.64,0.80,0.65),PI/2)
	box("Kitchen task light",Vector3(1.6,0.018,0.035),Vector3(-0.95,4.72,-3.51),"lamp",false)
	host._light(HOME+Vector3(-0.45,4.55,-3.12),Color("ffd4d8"),0.65,2.5,true)

func _bathroom() -> void:
	box("Bathroom partition",Vector3(0.10,2.65,2.65),Vector3(1.05,4.35,-2.625),"home_liner")
	box("Bathroom front left",Vector3(0.55,2.65,0.10),Vector3(1.325,4.35,-1.30),"home_liner")
	box("Bathroom front right",Vector3(1.25,2.65,0.10),Vector3(3.175,4.35,-1.30),"home_liner")
	box("Bathroom lintel",Vector3(0.95,0.50,0.10),Vector3(2.075,5.42,-1.30),"home_liner")
	# Leave room for the leaf's thickness throughout its swing at both jambs.
	var door := preload("res://scripts/interactive_door.gd").create(host,"bathroom_door","Bathroom door",HOME+Vector3(2.50,3.07,-1.30),Vector3(0.86,2.08,0.06),Vector3(-0.43,1.04,0),host.materials["home_liner"],-PI/2,Vector3.ZERO,true)
	host._box("Bathroom handle",Vector3(0.12,0.04,0.13),Vector3(-0.80,1.0,0),"metal",false,door.visuals)
	box("Wet room floor",Vector3(2.6,0.025,2.6),Vector3(2.40,3.045,-2.625),"home_slate",false)
	box("Rear toilet pedestal",Vector3(0.39,0.35,0.55),Vector3(1.60,3.23,-3.39),"white")
	box("Rear toilet seat",Vector3(0.47,0.07,0.60),Vector3(1.60,3.44,-3.36),"white")
	box("Rear toilet cistern",Vector3(0.49,0.61,0.18),Vector3(1.60,3.39,-3.77),"white")
	box("Hand basin",Vector3(0.46,0.12,0.43),Vector3(2.20,3.87,-3.62),"white")
	box("Hand basin bowl",Vector3(0.34,0.015,0.30),Vector3(2.20,3.935,-3.60),"metal",false)
	pipe("Basin faucet",[Vector3(2.20,3.94,-3.79),Vector3(2.20,4.10,-3.79),Vector3(2.20,4.10,-3.60)],0.015,"metal")
	box("Bathroom mirror",Vector3(0.46,0.62,0.025),Vector3(2.20,4.54,-3.90),"metal",false)
	box("Shower tray",Vector3(1.14,0.07,1.15),Vector3(3.06,3.075,-3.30),"white",false)
	box("Shower drain",Vector3(0.12,0.01,0.12),Vector3(3.06,3.115,-3.54),"metal",false)
	pipe("Shower riser",[Vector3(3.06,3.85,-3.84),Vector3(3.06,5.12,-3.84),Vector3(3.06,5.12,-3.56)],0.022,"metal")
	box("Shower head",Vector3(0.22,0.04,0.23),Vector3(3.06,5.12,-3.56),"metal",false)
	box("Shower screen",Vector3(0.035,1.95,1.14),Vector3(2.46,4.05,-3.30),"glass")
	box("Bathroom ceiling lamp",Vector3(0.4,0.035,0.26),Vector3(2.35,5.48,-2.55),"lamp",false)
	host._light(HOME+Vector3(2.35,5.28,-2.55),Color("d4d8f0"),0.6,2.8,true)

func _plumbing() -> void:
	# One rear service band. Drain branches fall eastward to a common 110 mm stack.
	var stack_x := 3.55
	var rear := -3.83
	pipe("Shared soil and vent stack",[Vector3(stack_x,0.18,rear),Vector3(stack_x,6.36,rear)],0.055,"home_drain")
	pipe("Building drain to rear ground",[Vector3(stack_x,0.18,rear),Vector3(stack_x,0.08,-4.40),Vector3(stack_x,-0.35,-4.65)],0.055,"home_drain")
	pipe("Cleanout access",[Vector3(stack_x,0.55,rear),Vector3(stack_x,0.55,rear+0.19)],0.06,"home_drain")
	box("Cleanout cap",Vector3(0.12,0.12,0.025),Vector3(stack_x,0.55,rear+0.20),"home_service_dark",false)
	box("Vent roof flashing",Vector3(0.32,0.035,0.32),Vector3(stack_x,5.91,rear),"black",false)
	# Local fixture trap arms are vented before the drain drops into the garage band.
	for entry in [[0.25,-3.48,3.90],[2.20,-3.60,3.81]]:
		var x: float = entry[0]
		var z: float = entry[1]
		var y: float = entry[2]
		var arm := y-0.37
		pipe("Sink P trap",[Vector3(x,y,z),Vector3(x,y-0.46,z),Vector3(x,y-0.46,z-0.15),Vector3(x,arm,z-0.15),Vector3(x,arm,rear)],0.024,"home_drain")
		var fall := 2.70+(stack_x-x)*0.02
		pipe("Vented sink waste branch",[Vector3(x,arm,rear),Vector3(x,fall,rear),Vector3(stack_x,2.70,rear)],0.027,"home_drain")
		pipe("Sink dry vent",[Vector3(x,arm,rear),Vector3(x,5.14,rear),Vector3(stack_x,5.20,rear)],0.024,"home_drain")
	pipe("Toilet soil branch",[Vector3(1.60,3.20,-3.39),Vector3(1.60,2.74,-3.39),Vector3(1.60,2.74,rear),Vector3(stack_x,2.70,rear)],0.055,"home_drain")
	pipe("Toilet vent takeoff",[Vector3(1.60,2.74,rear),Vector3(1.60,5.16,rear),Vector3(stack_x,5.20,rear)],0.027,"home_drain")
	pipe("Shower trapped waste",[Vector3(3.06,3.10,-3.54),Vector3(3.06,2.82,-3.54),Vector3(3.06,2.82,-3.70),Vector3(3.06,2.90,-3.70),Vector3(3.06,2.90,rear),Vector3(stack_x,2.89,rear)],0.025,"home_drain")
	pipe("Shower dry vent",[Vector3(3.06,2.90,rear),Vector3(3.06,5.19,rear),Vector3(stack_x,5.20,rear)],0.024,"home_drain")
	# A service heater and shut-off feed parallel hot/cold copper runs in the garage.
	box("Wall water heater",Vector3(0.46,0.68,0.25),Vector3(2.58,1.78,-3.72),"home_liner")
	box("Heater service face",Vector3(0.36,0.50,0.02),Vector3(2.58,1.78,-3.58),"metal",false)
	pipe("Cold service inlet",[Vector3(2.90,0.10,rear),Vector3(2.90,2.43,rear)],0.013,"home_cold")
	pipe("Heater cold feed",[Vector3(2.90,1.38,rear),Vector3(2.72,1.38,rear),Vector3(2.72,1.44,-3.72)],0.013,"home_cold")
	pipe("Heater hot outlet",[Vector3(2.44,1.44,-3.72),Vector3(2.44,1.36,rear),Vector3(2.44,2.34,rear)],0.013,"home_copper")
	for hot in [false,true]:
		var y := 2.34 if hot else 2.43
		var mat := "home_copper" if hot else "home_cold"
		pipe("Hot manifold" if hot else "Cold manifold",[Vector3(0.18,y,rear),Vector3(3.12,y,rear)],0.013,mat)
		for fixture in [[0.25,-3.77,3.94],[2.20,-3.79,3.94],[3.06,-3.84,3.85]]:
			var x: float = fixture[0]+(-0.06 if hot else 0.06)
			pipe("Fixture supply",[Vector3(x,y,rear),Vector3(x,fixture[2]-0.08,rear),Vector3(fixture[0],fixture[2],fixture[1])],0.010,mat)
			box("Fixture isolation valve",Vector3(0.055,0.018,0.04),Vector3(x,3.31,rear+0.02),mat,false)
	pipe("Toilet cold supply",[Vector3(1.75,2.43,rear),Vector3(1.75,3.40,rear),Vector3(1.75,3.40,-3.77)],0.010,"home_cold")
	box("Service shutoff wheel",Vector3(0.12,0.025,0.12),Vector3(2.90,1.18,rear),"home_cold",false)
	for x in [0.25,1.6,2.2,3.55]:
		box("Pipe support bracket",Vector3(0.14,0.035,0.10),Vector3(x,2.57,-3.87),"metal",false)
	host._text("WATER / SERVICE",HOME+Vector3(2.58,2.21,-3.57),18,0.003)
