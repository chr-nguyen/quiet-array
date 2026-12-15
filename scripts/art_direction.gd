extends RefCounted
## Original moodboard atlas. All detail remains diffuse and responds to game lights.
static var textures: Array[Texture2D] = []
const SURFACES := {
	"asphalt":[0,"b8bbc0",0.40,0.94], "plaster":[1,"cec8b6",0.42,0.94],
	"tile":[2,"d9d4c4",0.56,0.80], "red":[3,"b7a39b",0.65,0.75],
	"cream":[4,"d3cbb4",0.70,0.78], "metal":[5,"b1b5b0",0.85,0.60],
	"bark":[6,"a9a18d",0.6,1.0], "dirt":[7,"9b9c83",0.30,1.0],
	"roof":[8,"a2a3a1",0.55,0.90], "concrete":[9,"b8b7a6",0.42,0.96],
	"siding":[10,"c9cabc",0.52,0.90], "home_liner":[1,"302936",0.5,0.95],
	"home_wall":[1,"3a333f",0.5,0.95], "home_floor":[11,"51424e",0.7,0.90],
	"home_ceiling":[1,"292632",0.5,0.98], "home_slate":[2,"41414b",0.65,0.86],
	"laminate":[11,"c1b198",0.7,0.86], "trim":[5,"798a83",1.0,0.76],
	"white":[4,"d9dacc",0.9,0.82], "yellow":[4,"b2a167",0.9,0.82],
	"green":[4,"637362",0.9,0.85], "dark":[15,"505a57",1.2,0.95],
	"black":[15,"34383a",1.2,0.95], "rubber":[15,"727876",1.6,0.97],
	"pine":[12,"818c73",0.6,1.0], "pine2":[12,"939d7b",0.6,1.0],
	"sofa_fabric":[13,"a9b2ab",1.8,0.98], "gravel":[9,"a3a28c",0.65,1.0]
}

static func prepare() -> void:
	if not textures.is_empty():
		return
	var atlas := (load("res://assets/source/moodboard-materials-v1.png") as Texture2D).get_image()
	for i in range(16):
		var size := atlas.get_width()/4
		var tile := atlas.get_region(Rect2i((i%4)*size+2,(i/4)*size+2,size-4,size-4))
		tile.resize(128,128,Image.INTERPOLATE_LANCZOS)
		tile.generate_mipmaps()
		textures.append(ImageTexture.create_from_image(tile))

static func decorate(key: String, material: StandardMaterial3D) -> void:
	if not SURFACES.has(key):
		return
	prepare()
	var spec: Array = SURFACES[key]
	set_surface(material,spec[0],Color(spec[1]),spec[2],spec[3])

static func set_surface(material: StandardMaterial3D, index: int, tint: Color, scale: float, roughness: float) -> void:
	prepare()
	material.albedo_texture = textures[index]
	material.albedo_color = tint
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.uv1_triplanar = true
	material.uv1_world_triplanar = false
	material.uv1_scale = Vector3.ONE*scale
	material.roughness = roughness
	material.metallic_specular = 0.22

static func apply(materials: Dictionary) -> void:
	for key in materials:
		decorate(key,materials[key])

static func truck_materials(materials: Dictionary) -> void:
	for key in materials:
		if key == "glass" or key in ["lens","red","indicator","reverse"]:
			continue
		var index := 14
		var tint := Color("d4d7cf")
		var scale := 0.85
		if key in ["rubber","dash"]:
			index = 15
			tint = Color("454b50") if key == "dash" else Color("55585a")
			scale = 3
		elif key == "seat":
			index = 13
			tint = Color("909b98")
			scale = 2
		elif key in ["steel","edge","bed"]:
			index = 5 if key == "steel" else 14
			tint = Color("929c9b") if key == "steel" else Color("9a9e96")
		elif key == "plate":
			index = 4
			tint = Color("d2bd70")
		set_surface(materials[key],index,tint,scale,0.75)
