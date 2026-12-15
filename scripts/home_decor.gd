extends RefCounted
## A collected 1998 bedroom. Dimensions are metres; furniture faces local +Z.
const HOME := Vector3(118, 6, -76)
var host: Node3D
var origin := Vector3.ZERO
var facing := Basis.IDENTITY
var prints: Array[StandardMaterial3D] = []
var serial := 0

func build(station: Node3D) -> void:
	host = station
	_materials()
	_bed()
	_collection()
	_desk()
	_soft_furnishings()
	_wall_collection()
	_more_collectibles()
	_neon_lighting()
	_garage_storage()
	_kitchen_decor()

func _materials() -> void:
	for entry in [["walnut","393044"], ["plastic","c8becb"], ["ink","201c2c"], ["paper","d9cbd9"], ["teal","70577e"], ["rust","c45996"], ["gold","b58cb5"], ["wine","593252"], ["blue","4e729a"], ["cream","e6cddd"]]:
		host._mat("otaku_"+entry[0],entry[1])
	host._mat("otaku_led","76dce2","",0.8)
	host._mat("otaku_bulb","ffc0df","",1.1)
	host._mat("home_neon_pink","fa339b","",0.35).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	host._mat("home_neon_cyan","40c7df","",0.25).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var atlases := [(load("res://assets/source/home-otaku-print-atlas.png") as Texture2D).get_image(),(load("res://assets/source/home-neon-print-atlas.png") as Texture2D).get_image()]
	for i in range(12):
		var atlas: Image = atlases[0 if i<6 else 1]
		var cell := i%6
		var tile := atlas.get_region(Rect2i(cell%3*atlas.get_width()/3+3,cell/3*atlas.get_height()/2+3,atlas.get_width()/3-6,atlas.get_height()/2-6))
		tile.resize(128,192,Image.INTERPOLATE_LANCZOS)
		tile.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(tile)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		material.roughness = 1.0
		prints.append(material)

func _frame(at: Vector3, yaw: float = 0) -> void:
	origin = HOME+at
	facing = Basis(Vector3.UP,yaw)

func _box(title: String, size: Vector3, at: Vector3, material: String, solid: bool = false) -> MeshInstance3D:
	var mesh: MeshInstance3D = host._box(title,size,origin+facing*at,material,solid)
	mesh.basis = facing
	return mesh

func _cylinder(title: String, at: Vector3, radius: float, height: float, material: String, top: float = -1) -> MeshInstance3D:
	var mesh: MeshInstance3D = host._cylinder(origin+facing*at,radius,height,material,top,12)
	mesh.name = title
	mesh.basis = facing
	return mesh

func _rod(a: Vector3, b: Vector3, radius: float, material: String) -> void:
	host._rod(origin+facing*a,origin+facing*b,radius,material)

func _label(words: String, at: Vector3, scale: float = 0.0015, color: Color = Color("e4d4b4")) -> void:
	var label: Label3D = host._text(words,origin+facing*at,20,scale,color)
	label.basis = facing

func _art(at: Vector3, size: Vector2, index: int) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = "Original collector print"
	var quad := QuadMesh.new()
	quad.size = size
	mesh.mesh = quad
	mesh.material_override = prints[index]
	mesh.position = origin+facing*at
	mesh.basis = facing
	host.add_child(mesh)
	return mesh

func _prop(first: int, id: String, title: String, weight: float) -> PickupItem:
	return host._physicalize(first,id,title,weight)

func _bed() -> void:
	_frame(Vector3(0.40,3.03,3.20),PI/2)
	var first := host.get_child_count()
	_box("Wood bed frame",Vector3(1.15,0.28,2.05),Vector3(0,0.20,0),"otaku_walnut",true)
	_box("Clean mattress",Vector3(1.10,0.18,1.98),Vector3(0,0.43,0),"otaku_cream",true)
	_box("Wood headboard",Vector3(1.15,0.76,0.08),Vector3(0,0.52,-0.99),"otaku_walnut",true)
	_box("Lavender quilt",Vector3(1.12,0.11,1.35),Vector3(0,0.57,0.30),"otaku_teal",true)
	for z in range(8):
		_box("Quilt stitched seam",Vector3(1.115,0.008,0.012),Vector3(0,0.63,-0.29+z*0.16),"otaku_blue")
	_box("Folded wool throw",Vector3(1.13,0.035,0.36),Vector3(0,0.65,0.70),"otaku_rust")
	for x in range(12):
		_box("Throw woven stripe",Vector3(0.024,0.007,0.36),Vector3(-0.52+x*0.095,0.672,0.70),"otaku_gold")
	_box("Pillow",Vector3(0.77,0.14,0.39),Vector3(-0.05,0.59,-0.70),"otaku_cream",true)
	_box("Small reading pillow",Vector3(0.30,0.22,0.30),Vector3(0.32,0.62,-0.40),"otaku_wine",true)
	_prop(first,"home_bed","Studio bed",35)

func _books(at: Vector3, count: int, width: float, height: float, id: String, stacked: bool = false) -> void:
	var first := host.get_child_count()
	var colors := ["cream","rust","teal","blue","wine","gold"]
	for i in range(count):
		var h := height-0.018*(i%3)
		var p := at+Vector3(i*width,0,0)
		if stacked:
			p = at+Vector3(0,i*0.038,0)
			_box("Stacked manga cover",Vector3(height,0.034,0.15),p+Vector3(0,0.017,0),"otaku_"+colors[i%6],true)
			_box("Manga page edges",Vector3(height-0.012,0.024,0.153),p+Vector3(0,0.017,0),"otaku_paper")
		else:
			_box("Collected book",Vector3(width-0.006,h,0.19),p+Vector3(0,h/2,0),"otaku_"+colors[(i+serial)%6],true)
			_box("Printed spine label",Vector3(width*0.63,h*0.46,0.004),p+Vector3(0,h*0.53,0.097),"otaku_paper")
			_box("Spine series stripe",Vector3(width-0.008,0.02,0.006),p+Vector3(0,h*0.20,0.10),"otaku_ink")
			_label("%02d" % (i+1),p+Vector3(0,h*0.82,0.10),0.00065,Color("e8dec8"))
	serial += 1
	_prop(first,"home_books_"+id,"Collected manga / computer books",0.24*count)

func _figure(at: Vector3, color: String, id: String, robot: bool = true) -> void:
	var first := host.get_child_count()
	_cylinder("Figure display base",at+Vector3(0,0.012,0),0.095,0.024,"otaku_ink")
	# Use the assembled bounds for small figurines so their base supports the body.
	_box("Figure torso",Vector3(0.11,0.12,0.065),at+Vector3(0,0.18,0),color)
	_box("Figure head",Vector3(0.085,0.08,0.07),at+Vector3(0,0.28,0),"otaku_cream")
	_box("Figure visor",Vector3(0.065,0.018,0.01),at+Vector3(0,0.285,0.04),"otaku_teal")
	for side in [-1,1]:
		_box("Figure boots",Vector3(0.05,0.08,0.08),at+Vector3(side*0.035,0.066,0.015),"otaku_ink")
		var arm := _box("Figure arm",Vector3(0.04,0.12,0.055),at+Vector3(side*0.09,0.18,0),color)
		arm.rotate_object_local(Vector3.FORWARD,side*0.20)
		if robot:
			_box("Mecha shoulder armor",Vector3(0.075,0.055,0.08),at+Vector3(side*0.09,0.245,0),"otaku_cream")
			_rod(at+Vector3(0,0.31,0.025),at+Vector3(side*0.09,0.37,0.025),0.009,"otaku_gold")
		else:
			_box("Pilot hair",Vector3(0.025,0.10,0.078),at+Vector3(side*0.045,0.28,-0.005),"otaku_teal")
	_prop(first,"home_figure_"+id,"Mecha model" if robot else "Space pilot figure",0.22)

func _collection() -> void:
	_frame(Vector3(-1.88,3.03,0.60),PI/2)
	var first := host.get_child_count()
	for x in [-0.80,0.80]:
		_box("Wood collector shelf side",Vector3(0.055,2.34,0.46),Vector3(x,1.17,0),"otaku_walnut",true)
	_box("Wood collector backing",Vector3(1.65,2.34,0.035),Vector3(0,1.17,-0.215),"otaku_walnut",true)
	for y in [0.08,0.47,0.87,1.57,1.97,2.34]:
		_box("Wood collection shelf",Vector3(1.60,0.045,0.46),Vector3(0,y,0),"otaku_walnut",true)
	var shelf := _prop(first,"home_collection_shelf","Retro collection shelves",28)
	_books(Vector3(-0.71,0.105,0.03),16,0.09,0.28,"games")
	_books(Vector3(-0.70,0.495,0.03),7,0.075,0.28,"manga")
	_books(Vector3(0.03,0.495,0.04),5,0.06,0.31,"manuals",true)
	_crt(Vector3(-0.29,0.895,0.16),false,"home_game_crt")
	_console(Vector3(0.44,0.895,0.02))
	_books(Vector3(-0.69,1.595,-0.04),10,0.072,0.30,"upper")
	_figure(Vector3(0.20,1.595,0.04),"otaku_rust","red")
	_figure(Vector3(0.54,1.595,0.04),"otaku_blue","blue")
	for i in range(3):
		first = host.get_child_count()
		var at := Vector3(-0.58+i*0.46,1.995,0)
		_box("Big box game",Vector3(0.26,0.31,0.085),at+Vector3(0,0.155,0),"otaku_ink",true)
		_art(at+Vector3(0,0.155,0.046),Vector2(0.25,0.30),[3,5,1][i])
		_prop(first,"home_game_box_%d"%i,"Big box game",0.35)
	_books(Vector3(-0.60,2.365,0),5,0.055,0.24,"shelf_top",true)
	_books(Vector3(0.02,2.365,0),8,0.07,0.23,"shelf_top_series")
	var strip := _box("Warm shelf light",Vector3(1.42,0.018,0.026),Vector3(0,1.535,0.16),"home_neon_pink")
	strip.reparent(shelf)
	var light: OmniLight3D = host._light(origin+facing*Vector3(0,1.43,0.32),Color("ff7cc5"),0.60,2.0,true)
	light.name = "Collection shelf warm pool"
	light.reparent(shelf)
	for y in [0.44,1.94,2.30]:
		_box("Pink shelf edge",Vector3(1.42,0.012,0.018),Vector3(0,y,0.215),"home_neon_pink").reparent(shelf)

func _crt(at: Vector3, computer: bool, id: String) -> void:
	var first := host.get_child_count()
	var shell := "otaku_plastic" if computer else "otaku_ink"
	_box("CRT deep tube casing",Vector3(0.55,0.40,0.40),at+Vector3(0,0.24,-0.015),shell,true)
	_box("CRT rear taper",Vector3(0.37,0.29,0.16),at+Vector3(0,0.23,-0.25),shell,true)
	_box("CRT swivel stand",Vector3(0.28,0.065,0.24),at+Vector3(0,0.032,0),shell,true)
	_box("CRT dark bezel",Vector3(0.47,0.33,0.025),at+Vector3(-0.015,0.25,0.196),"otaku_ink")
	var screen := MeshInstance3D.new()
	screen.name = "Curved phosphor CRT screen"
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(8):
		for x in range(12):
			for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
				var uv := Vector2((x+corner.x)/12.0,(y+corner.y)/8.0)
				var v := uv*2-Vector2.ONE
				surface.set_uv(uv)
				surface.add_vertex(Vector3(v.x*0.206,-v.y*0.146,0.018*(1-v.x*v.x)*(1-v.y*v.y)))
	surface.generate_normals()
	screen.mesh = surface.commit()
	screen.position = origin+facing*(at+Vector3(-0.015,0.26,0.214))
	screen.basis = facing
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/home_crt.gdshader")
	material.set_shader_parameter("computer",computer)
	screen.material_override = material
	host.add_child(screen)
	for i in range(6):
		_box("CRT speaker slot",Vector3(0.027,0.003,0.003),at+Vector3(0.245,0.18+i*0.014,0.189),"black")
	_box("CRT power LED",Vector3(0.012,0.008,0.004),at+Vector3(0.22,0.08,0.189),"otaku_led")
	_box("CRT power switch",Vector3(0.035,0.018,0.01),at+Vector3(0.17,0.08,0.195),shell)
	var glow: OmniLight3D = host._light(origin+facing*(at+Vector3(0,0.28,0.35)),Color("8fc7bb") if computer else Color("809cda"),0.23,1.25)
	glow.name = "CRT phosphor spill"
	_prop(first,id,"Beige coding CRT" if computer else "Tube television",9)

func _console(at: Vector3) -> void:
	var first := host.get_child_count()
	_box("Disc console",Vector3(0.34,0.075,0.25),at+Vector3(0,0.038,0),"otaku_plastic",true)
	_cylinder("Circular disc lid",at+Vector3(0,0.079,0),0.10,0.008,"otaku_cream")
	for x in [-0.10,0.10]:
		_box("Controller port",Vector3(0.065,0.023,0.006),at+Vector3(x,0.035,0.128),"otaku_ink")
	_prop(first,"home_disc_console","1990s disc console",1.5)
	first = host.get_child_count()
	var pad := at+Vector3(0,-0.382,0.10)
	_box("Wired gamepad",Vector3(0.19,0.035,0.085),pad,"otaku_plastic",true)
	for x in [-0.07,0.07]:
		_box("Gamepad grip",Vector3(0.05,0.034,0.06),pad+Vector3(x,-0.002,0.04),"otaku_plastic")
	_box("D pad horizontal",Vector3(0.049,0.007,0.018),pad+Vector3(-0.05,0.021,0),"otaku_ink")
	_box("D pad vertical",Vector3(0.018,0.007,0.049),pad+Vector3(-0.05,0.022,0),"otaku_ink")
	for i in range(4):
		_cylinder("Controller button",pad+Vector3(0.05+cos(i*PI/2)*0.019,0.022,sin(i*PI/2)*0.019),0.007,0.009,"otaku_rust" if i%2==0 else "otaku_teal")
	_prop(first,"home_gamepad","Wired game controller",0.22)

func _desk() -> void:
	_frame(Vector3(3.25,3.03,1.0),-PI/2)
	var first := host.get_child_count()
	_box("Wood coding desktop",Vector3(3.00,0.07,0.76),Vector3(0.65,0.76,0),"laminate",true)
	for x in [-0.74,0.74,2.04]:
		for z in [-0.29,0.29]:
			_box("Wood desk leg",Vector3(0.065,0.73,0.065),Vector3(x,0.365,z),"otaku_walnut",true)
	_prop(first,"home_coding_desk","Computer and model-building desk",28)
	_crt(Vector3(-0.16,0.80,-0.08),true,"home_coding_crt")
	first = host.get_child_count()
	_box("Beige computer tower",Vector3(0.23,0.48,0.38),Vector3(0.56,1.04,-0.07),"otaku_plastic",true)
	for y in [1.13,1.20]:
		_box("Computer drive bay",Vector3(0.18,0.045,0.012),Vector3(0.56,y,0.126),"otaku_cream")
		_box("Floppy drive slot",Vector3(0.12,0.007,0.014),Vector3(0.55,y,0.135),"otaku_ink")
	for i in range(6):
		_box("Tower ventilation",Vector3(0.16,0.005,0.007),Vector3(0.56,0.85+i*0.022,0.125),"otaku_ink")
	_box("Computer power LED",Vector3(0.01,0.015,0.008),Vector3(0.62,1.03,0.127),"otaku_led")
	_prop(first,"home_computer_tower","Home computer tower",6)
	first = host.get_child_count()
	_box("Beige keyboard",Vector3(0.46,0.025,0.16),Vector3(-0.15,0.81,0.28),"otaku_plastic",true)
	for row in range(4):
		for column in range(13):
			_box("Keyboard key",Vector3(0.025,0.010,0.025),Vector3(-0.35+column*0.033,0.831,0.225+row*0.034),"otaku_cream" if column>0 else "otaku_teal")
	_box("Space bar",Vector3(0.16,0.01,0.018),Vector3(-0.15,0.835,0.346),"otaku_cream")
	_prop(first,"home_keyboard","Mechanical keyboard",0.7)
	first = host.get_child_count()
	_box("Mouse mat",Vector3(0.19,0.007,0.18),Vector3(0.25,0.800,0.27),"otaku_teal")
	_box("Wired mouse",Vector3(0.055,0.027,0.085),Vector3(0.25,0.819,0.27),"otaku_cream",true)
	_prop(first,"home_mouse","Mouse and mouse mat",0.2)
	_lamp(Vector3(-0.67,0.80,-0.05),"home_desk_lamp")
	first = host.get_child_count()
	_box("Floppy disk",Vector3(0.09,0.008,0.09),Vector3(0.56,0.808,0.25),"otaku_ink",true)
	_box("Disk handwritten label",Vector3(0.065,0.002,0.035),Vector3(0.56,0.814,0.26),"otaku_paper")
	_prop(first,"home_floppy","Backup floppy disk",0.08)
	# Wall-mounted storage above the work surface keeps the desktop usable.
	for y in [1.57,2.13]:
		_box("Wood desk wall shelf",Vector3(1.73,0.045,0.26),Vector3(0,y,-0.25),"otaku_walnut",true)
		for x in [-0.65,0.65]:
			_box("Shelf bracket",Vector3(0.025,0.20,0.20),Vector3(x,y-0.11,-0.27),"otaku_ink")
	_books(Vector3(-0.69,1.595,-0.25),7,0.075,0.33,"coding")
	_figure(Vector3(0.10,1.595,-0.22),"otaku_rust","pilot",false)
	_books(Vector3(0.47,1.595,-0.24),4,0.06,0.29,"desk_stack",true)
	_books(Vector3(-0.65,2.155,-0.25),10,0.075,0.26,"desk_top")
	_figure(Vector3(0.40,2.155,-0.24),"otaku_teal","green")
	_model_workspace()
	# A simple upholstered chair, with real leg gaps.
	_frame(Vector3(2.28,3.03,1.0),-PI/2)
	first = host.get_child_count()
	_box("Desk chair seat",Vector3(0.43,0.09,0.43),Vector3(0,0.46,0),"otaku_teal",true)
	_box("Desk chair back",Vector3(0.42,0.40,0.07),Vector3(0,0.73,0.18),"otaku_teal",true)
	for x in [-0.16,0.16]:
		for z in [-0.16,0.16]:
			_box("Chair steel leg",Vector3(0.035,0.42,0.035),Vector3(x,0.21,z),"metal",true)
	preload("res://scripts/seat_spot.gd").attach(_prop(first,"home_desk_chair","Violet desk chair",5),HOME+Vector3(2.28,3.535,1.0),-PI/2)

func _model_workspace() -> void:
	# Continue the coding desktop with a dedicated, usable cutting surface.
	var first := host.get_child_count()
	_box("Model cutting mat",Vector3(.86,.012,.50),Vector3(1.43,.802,.04),"otaku_teal",true)
	for i in range(15):
		_box("Cutting mat grid",Vector3(.002,.002,.46),Vector3(1.04+i*.055,.809,.04),"otaku_paper")
	for i in range(9):
		_box("Cutting mat grid",Vector3(.81,.002,.002),Vector3(1.43,.809,-.18+i*.055),"otaku_paper")
	_prop(first,"home_model_mat","Model-building cutting mat",.3)
	_lamp(Vector3(1.98,.80,-.18),"home_model_lamp")
	first = host.get_child_count()
	_box("Plastic model runner",Vector3(.25,.014,.014),Vector3(1.63,.824,.08),"otaku_cream",true)
	for x in [1.52,1.63,1.74]:
		_box("Sprue branch",Vector3(.012,.014,.19),Vector3(x,.824,.08),"otaku_cream",true)
		_box("Unassembled model armor",Vector3(.067,.025,.055),Vector3(x,.834,.15),"otaku_cream",true)
	_prop(first,"home_model_sprue","Plastic model sprue",.1)
	first = host.get_child_count()
	for x in [1.12,1.17]:
		_box("Nipper handle",Vector3(.025,.018,.13),Vector3(x,.824,.12),"otaku_rust",true)
		_box("Nipper steel jaw",Vector3(.018,.018,.045),Vector3(x,.824,.035),"metal",true)
	_prop(first,"home_model_nippers","Model nippers",.12)
	first = host.get_child_count()
	_box("Sanding stick",Vector3(.027,.012,.18),Vector3(1.27,.822,.10),"otaku_gold",true)
	_prop(first,"home_model_sanding","Model sanding stick",.08)
	first = host.get_child_count()
	_box("Model kit box",Vector3(.38,.12,.26),Vector3(1.32,.86,-.23),"otaku_blue",true)
	_label("1/144  ORBITAL",Vector3(1.32,.87,-.095),.0013,Color("e8dec8"))
	_prop(first,"home_model_kit","Orbital robot model kit",.4)
	first = host.get_child_count()
	for i in range(3):
		_cylinder("Model paint pot",Vector3(1.67+i*.07,.838,-.22),.025,.07,["otaku_cream","otaku_rust","otaku_blue"][i])
		_cylinder("Paint pot cap",Vector3(1.67+i*.07,.879,-.22),.027,.014,"otaku_ink")
	_prop(first,"home_model_paints","Model paint pots",.2)
	# Keep the handheld beside the keyboard after removing its bedside table.
	first = host.get_child_count()
	_box("Pocket handheld",Vector3(.085,.023,.14),Vector3(-.49,.813,.22),"otaku_rust",true)
	_box("Handheld LCD",Vector3(.057,.004,.047),Vector3(-.49,.827,.19),"otaku_led")
	_box("Handheld pad",Vector3(.025,.005,.013),Vector3(-.51,.828,.26),"otaku_ink")
	_prop(first,"home_handheld","Pocket game console",.18)

func _lamp(at: Vector3, id: String) -> void:
	var first := host.get_child_count()
	_cylinder("Desk lamp foot",at+Vector3(0,0.018,0),0.10,0.036,"otaku_ink")
	_rod(at+Vector3(0,0.03,0),at+Vector3(0,0.31,0),0.013,"otaku_gold")
	_cylinder("Pleated amber lampshade",at+Vector3(0,0.32,0),0.14,0.17,"otaku_gold",0.08)
	var lens := _cylinder("Warm lamp diffuser",at+Vector3(0,0.24,0),0.12,0.01,"otaku_bulb")
	var item := _prop(first,id,"Warm reading lamp",1.1)
	var light := SpotLight3D.new()
	light.position = item.to_local(origin+facing*(at+Vector3(0,0.23,0)))
	light.rotation.x = -PI/2
	light.spot_angle = 72
	light.spot_range = 3.0
	light.light_color = Color("ffd0e2")
	light.light_energy = 0.75
	light.shadow_enabled = true
	item.add_child(light)
	light.add_to_group("investigation_lights")
	item.lamp = light
	item.lens = lens.material_override
	item.set_light(true)

func _soft_furnishings() -> void:
	_frame(Vector3(0,3.03,0))
	# Flush, non-colliding textiles never catch the player's feet.
	var rug := _box("Woven plum bedroom rug",Vector3(2.0,0.012,2.05),Vector3(1.0,0.012,0.25),"otaku_wine")
	var weave := PlaneMesh.new()
	weave.size = Vector2(2.0,2.05)
	rug.mesh = weave
	rug.material_override = _rug_material()
	for z in [-0.795,1.295]:
		for x in range(26):
			_box("Rug fringe",Vector3(0.016,0.008,0.055),Vector3(0.04+x*0.077,0.013,z),"otaku_paper")
	for side in [-1,1]:
		for i in range(7):
			_box("Gathered velvet curtain",Vector3(0.075,1.55,0.055),Vector3(0.8+side*(1.73+i*0.065),1.54,3.84+0.032*sin(i*1.7)),"otaku_wine")
		_box("Curtain tie",Vector3(0.43,0.055,0.07),Vector3(0.8+side*1.925,1.20,3.89),"otaku_gold")
	_rod(Vector3(-1.48,2.40,3.82),Vector3(3.08,2.40,3.82),0.023,"otaku_walnut")

func _rug_material() -> StandardMaterial3D:
	# Woven geometry motifs, generated as a native material rather than a photo.
	var pixels := Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in range(128):
		for x in range(128):
			var edge := mini(mini(x,127-x),mini(y,127-y))
			var color := Color("482644")
			if edge < 4 or (edge >= 12 and edge < 15):
				color = Color("b878a8")
			elif edge < 12:
				color = Color("364b6a") if (x+y)%8<5 else Color("a65b91")
			elif edge > 18:
				var diamond := absf(x-63.5)*0.85+absf(y-63.5)
				if diamond < 41:
					color = Color("a65b91")
				if diamond < 35:
					color = Color("364b6a")
				if diamond < 20:
					color = Color("9e4e85")
				if diamond < 10:
					color = Color("d1a0cc")
				if abs((x%20)-10)+abs((y%20)-10)<3 and diamond>44:
					color = Color("b69ac6")
			color *= 0.89 if (x+y)%2 == 0 else 1.0
			pixels.set_pixel(x,y,color)
	pixels.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(pixels)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.roughness = 1.0
	return material

func _wall_collection() -> void:
	_frame(Vector3(-2.105,3.03,0.60),PI/2)
	_poster(Vector3(-0.20,1.88,0),Vector2(0.72,1.05),6)
	_poster(Vector3(0.56,2.02,0),Vector2(0.47,0.68),10)
	_frame(Vector3(-2.105,3.03,2.65),PI/2)
	_poster(Vector3(-0.55,1.16,0),Vector2(0.32,0.46),4)
	_poster(Vector3(0.55,1.83,0),Vector2(0.36,0.49),11)
	_frame(Vector3(3.705,3.03,2.65),-PI/2)
	for i in range(3):
		_poster(Vector3(-0.66+i*0.66,1.95,0),Vector2(0.58,0.85),[7,8,9][i])
	_poster(Vector3(-0.59,1.15,0),Vector2(0.42,0.55),1)
	_poster(Vector3(0.04,1.13,0),Vector2(0.48,0.60),5)
	_frame(Vector3(0,3.03,-1.238))
	_poster(Vector3(3.18,1.65,0),Vector2(0.85,1.23),8)
	_poster(Vector3(1.32,1.72,0),Vector2(0.42,0.62),10)
	_frame(Vector3(0.8,3.03,3.89),PI)
	_poster(Vector3(-2.50,1.65,0),Vector2(0.42,0.62),11)

func _neon_lighting() -> void:
	_frame(Vector3(0,3.03,0))
	# Small local lights supply the glow; emissive tubes remain readable in Compatibility.
	for x in [-2.02,3.62]:
		_box("Pink ceiling cove",Vector3(0.025,0.025,4.9),Vector3(x,2.52,1.20),"home_neon_pink")
	_box("Window pink cove",Vector3(5.63,0.025,0.025),Vector3(0.8,2.52,3.70),"home_neon_pink")
	for at in [Vector3(-1.60,5.20,1.4),Vector3(3.14,5.23,2.7)]:
		host._light(HOME+at,Color("f56bcb"),0.68,3.0,true)
	host._light(HOME+Vector3(0.40,4.85,3.45),Color("f49ccf"),0.48,2.4,true).name = "Window bed rose light"
	host._light(HOME+Vector3(2.75,4.72,1.1),Color("7aafe5"),0.45,2.1,true).name = "Desk cool contrast"
	# A low-output central source preserves navigation while leaving the corners moody.
	host._light(HOME+Vector3(0.8,5.32,0.10),Color("c1a2db"),0.32,4.0,true)
	_frame(Vector3(3.69,3.03,2.65),-PI/2)
	_box("Neon sign backing",Vector3(1.10,0.28,0.018),Vector3(0,2.52,0),"otaku_ink")
	_label("N I G H T   M O D E",Vector3(0,2.52,0.02),0.0031,Color("ff94dd"))
	_rod(Vector3(-0.52,2.38,0.025),Vector3(0.52,2.38,0.025),0.009,"home_neon_pink")
	_frame(Vector3(0,3.03,0))
	# Pin lights above the window and a short cyan accent behind the monitor.
	for i in range(22):
		var x := -0.80+i*0.15
		var y := 2.35-0.10*sin(float(i)/21*PI)
		if i>0:
			_rod(Vector3(x-0.15,2.35-0.10*sin(float(i-1)/21*PI),3.80),Vector3(x,y,3.80),0.004,"otaku_ink")
		_cylinder("Window fairy bulb",Vector3(x,y-0.02,3.80),0.013,0.028,"otaku_bulb")
	_box("Desk cyan wall tube",Vector3(0.018,0.018,1.45),Vector3(3.68,1.48,1.0),"home_neon_cyan")

func _more_collectibles() -> void:
	var first: int
	# Low media shelving by the lounge table on the east wall.
	_frame(Vector3(3.47,3.03,-0.65),-PI/2)
	first = host.get_child_count()
	for x in [-0.59,0.59]:
		_box("Media shelf side",Vector3(0.045,0.74,0.38),Vector3(x,0.37,0),"otaku_walnut",true)
	for y in [0.055,0.38,0.74]:
		_box("Media shelf board",Vector3(1.22,0.04,0.38),Vector3(0,y,0),"otaku_walnut",true)
	_prop(first,"home_media_shelf","Game and music shelves",12)
	_books(Vector3(-0.50,0.078,0),13,0.075,0.27,"music_guides")
	_books(Vector3(-0.50,0.402,0),8,0.075,0.26,"vhs")
	_books(Vector3(0.29,0.402,0),5,0.05,0.23,"cds",true)
	first = host.get_child_count()
	_box("Stereo receiver",Vector3(0.44,0.13,0.28),Vector3(0,0.825,0),"otaku_ink",true)
	_box("Stereo blue display",Vector3(0.17,0.035,0.008),Vector3(-0.05,0.84,0.145),"home_neon_cyan")
	_label("FM  88.4",Vector3(-0.05,0.84,0.151),0.00065,Color("204454"))
	_prop(first,"home_stereo","Cassette stereo",2.1)
	for side in [-1,1]:
		first=host.get_child_count()
		_box("Compact speaker",Vector3(0.18,0.27,0.23),Vector3(side*0.43,0.895,0),"otaku_ink",true)
		_box("Speaker grille",Vector3(0.13,0.19,0.01),Vector3(side*0.43,0.90,0.12),"otaku_wine")
		_prop(first,"home_speaker_%d"%side,"Stereo speaker",0.7)

func _garage_storage() -> void:
	# Added width creates a storage aisle beside the original central parking bay.
	_frame(Vector3(3.43,0.10,0.45),-PI/2)
	var first := host.get_child_count()
	for x in [-1.34,1.34]:
		for z in [-0.25,0.25]:
			_box("Garage steel upright",Vector3(0.045,2.27,0.045),Vector3(x,1.135,z),"metal",true)
	for y in [0.10,0.72,1.35,1.99]:
		_box("Garage storage deck",Vector3(2.75,0.055,0.57),Vector3(0,y,0),"laminate",true)
	_prop(first,"home_garage_shelves","Garage storage rack",38)
	for level in range(3):
		for column in range(3):
			first=host.get_child_count()
			var at:=Vector3(-0.90+column*0.87,[0.13,0.75,1.38][level],0)
			var mat: String = "otaku_walnut" if level==1 else "otaku_blue"
			_box("Storage box",Vector3(0.69,0.39,0.43),at+Vector3(0,0.195,0),mat,true)
			_box("Storage lid",Vector3(0.71,0.025,0.45),at+Vector3(0,0.40,0),"otaku_ink")
			_box("Storage label",Vector3(0.40,0.105,0.005),at+Vector3(0,0.23,0.219),"otaku_paper")
			_label(["CABLES","SPARES","TOOLS","BOOKS","DISCS","ARCHIVE","PARTS","WINTER","CAMPING"][level*3+column],at+Vector3(0,0.23,0.224),0.0016,Color("38303e"))
			_prop(first,"home_storage_%d_%d"%[level,column],"Labeled storage box",3.0)
	first=host.get_child_count()
	_box("Spare monitor shell",Vector3(0.46,0.35,0.36),Vector3(-0.73,2.195,0),"otaku_plastic",true)
	_box("Spare monitor glass",Vector3(0.36,0.26,0.012),Vector3(-0.73,2.20,0.185),"otaku_ink")
	_prop(first,"home_spare_monitor","Spare CRT monitor",8)
	first=host.get_child_count()
	_box("Hardware carton",Vector3(0.63,0.27,0.40),Vector3(0.50,2.155,0),"otaku_gold",true)
	_label("OLD HARDWARE",Vector3(0.50,2.16,0.205),0.002,Color("302c35"))
	_prop(first,"home_hardware_carton","Old hardware carton",3)
	host._light(HOME+Vector3(2.6,2.45,0.5),Color("c5cadb"),0.48,3.4,true)

func _poster(at: Vector3, size: Vector2, index: int) -> void:
	_box("Poster paper backing",Vector3(size.x+0.025,size.y+0.025,0.012),at,"otaku_paper")
	_art(at+Vector3(0,0,0.009),size,index)
	for side in [-1,1]:
		_box("Poster masking tape",Vector3(0.085,0.035,0.005),at+Vector3(side*size.x*0.40,size.y*0.49,0.015),"otaku_gold")

func _kitchen_decor() -> void:
	_frame(Vector3(0,3.03,0))
	# Rose light and charcoal tile tie the kitchenette to the studio palette.
	for x in range(12):
		_box("Kitchen tile vertical grout",Vector3(.006,.56,.003),Vector3(-1.90+x*.24,1.21,-3.887),"otaku_ink")
	for y in [.95,1.14,1.33,1.50]:
		_box("Kitchen tile horizontal grout",Vector3(2.72,.006,.003),Vector3(-.55,y,-3.887),"otaku_ink")
	_box("Kitchen pink undercabinet strip",Vector3(1.73,.018,.025),Vector3(-.97,1.694,-3.55),"home_neon_pink")
	host._light(HOME+Vector3(-.60,4.58,-3.22),Color("ff80c0"),.48,2.1,true)
	_box("Kitchen display ledge",Vector3(.91,.045,.28),Vector3(.36,1.82,-3.73),"otaku_walnut",true)
	_books(Vector3(.02,1.845,-3.73),4,.06,.25,"kitchen_recipes")
	_figure(Vector3(.52,1.845,-3.73),"otaku_rust","kitchen_robot")
	var first := host.get_child_count()
	_cylinder("Black electric kettle",Vector3(-.68,1.025,-3.63),.095,.20,"otaku_ink")
	_cylinder("Kettle lid",Vector3(-.68,1.131,-3.63),.08,.018,"otaku_wine")
	_box("Kettle handle",Vector3(.035,.15,.04),Vector3(-.56,1.055,-3.63),"otaku_rust")
	_box("Kettle spout",Vector3(.065,.06,.06),Vector3(-.79,1.08,-3.63),"otaku_ink")
	_prop(first,"home_kitchen_kettle","Midnight tea kettle",.8)
	first = host.get_child_count()
	_cylinder("Ramen bowl",Vector3(-.33,.966,-3.39),.12,.095,"otaku_wine",.145)
	_cylinder("Ramen broth",Vector3(-.33,1.016,-3.39),.125,.008,"otaku_gold")
	for i in range(5):
		_rod(Vector3(-.41+i*.035,1.022,-3.44),Vector3(-.40+i*.035,1.022,-3.34),.007,"otaku_cream")
	for x in [-.38,-.34]:
		_rod(Vector3(x,1.035,-3.53),Vector3(x+.08,1.035,-3.25),.006,"otaku_rust")
	_prop(first,"home_kitchen_ramen","Late-night ramen bowl",.6)
	first = host.get_child_count()
	_cylinder("Pixel mug",Vector3(-.69,.978,-3.28),.045,.095,"otaku_blue")
	_box("Mug pixel decal",Vector3(.042,.035,.005),Vector3(-.69,.985,-3.232),"otaku_paper")
	_prop(first,"home_kitchen_mug","Pixel coffee mug",.25)
	# Tea tins on top of the fridge leave the sink and hob free.
	for i in range(2):
		first = host.get_child_count()
		_box("Tea tin",Vector3(.12,.17,.12),Vector3(-1.82+i*.18,.925,-2.45),"otaku_wine" if i==0 else "otaku_blue",true)
		_box("Tea tin label",Vector3(.09,.075,.004),Vector3(-1.82+i*.18,.93,-2.388),"otaku_paper")
		_prop(first,"home_kitchen_tea_%d"%i,"Tea tin",.3)
	_frame(Vector3(-2.105,3.03,-2.43),PI/2)
	_poster(Vector3(0,1.66,0),Vector2(.49,.63),10)
	_label("MIDNIGHT / KITCHEN",Vector3(0,1.22,.012),.0016,Color("ff9ccc"))
