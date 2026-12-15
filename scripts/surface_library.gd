extends RefCounted
## Slice the source atlas at load time; each surface becomes a 128px game texture.
## Keeping the source intact makes the low-resolution import reproducible.

static func apply(materials: Dictionary) -> void:
	var source: Texture2D = load("res://assets/source/station-atlas-clean.png")
	var atlas := source.get_image()
	# The generated sheet's last row begins slightly above the mathematical grid.
	var rows := [0.0, 0.25, 0.5, 0.734, 1.0]
	var names := ["asphalt", "plaster", "tile", "red", "cream", "metal", "bark", "dirt", "roof", "concrete", "vent", "rubber", "coffee_poster", "forest_poster", "crisps", "soup"]
	var scales := [0.32, 0.5, 0.72, 0.6, 0.65, 0.7, 0.7, 0.3, 0.5, 0.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
	for index in range(16):
		var row := index / 4
		var col := index % 4
		var rect := Rect2i(int(col * atlas.get_width() / 4.0) + 2, int(rows[row] * atlas.get_height()) + 2, int(atlas.get_width() / 4.0) - 4, int((rows[row+1] - rows[row]) * atlas.get_height()) - 4)
		var surface := atlas.get_region(rect)
		surface.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		surface.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(surface)
		material.albedo_color = Color(0.88, 0.90, 0.88)
		material.roughness = 1.0
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		material.uv1_triplanar = index < 10
		material.uv1_world_triplanar = index < 10
		material.uv1_scale = Vector3.ONE * scales[index] if index < 10 else Vector3.ONE
		if index == 0:
			material.albedo_color = Color(0.64, 0.69, 0.72)
		if index == 7:
			material.albedo_color = Color(0.36, 0.43, 0.38)
		materials[names[index]] = material

	_apply_backroom(materials)

static func _apply_backroom(materials: Dictionary) -> void:
	var atlas := (load("res://assets/source/backroom-drinks-atlas.png") as Texture2D).get_image()
	var names := ["cola_label", "citrus_label", "water_label", "orange_label", "sofa_fabric", "rug", "calendar", "music_poster", "noticeboard"]
	# Generated sheet's middle row is shorter than its poster row.
	var rows := [0.0, 0.333, 0.627, 1.0]
	for i in range(names.size()):
		var row := i / 3
		var rect := Rect2i(int(i % 3 * atlas.get_width() / 3.0) + 2, int(rows[row] * atlas.get_height()) + 2, int(atlas.get_width() / 3.0) - 4, int((rows[row+1] - rows[row]) * atlas.get_height()) - 4)
		var tile := atlas.get_region(rect)
		tile.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		tile.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(tile)
		material.roughness = 1.0
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		if names[i] == "sofa_fabric":
			material.uv1_triplanar = true
			material.uv1_scale = Vector3.ONE * 2
		materials[names[i]] = material

static func finish_scene(root: Node3D, materials: Dictionary) -> void:
	# Neutral, tileable detail supplements the painted source atlases. Fine surface
	# variation remains readable under a flashlight without baking light into it.
	var textures := {}
	for kind in ["paint", "wood", "fabric", "rubber", "foliage", "steel"]:
		var pixels := Image.create(128,128,false,Image.FORMAT_RGB8)
		var noise := FastNoiseLite.new()
		noise.seed = 1709
		noise.frequency = 0.12
		for y in range(128):
			for x in range(128):
				# Periodic coordinates keep opposite edges continuous.
				var sx := sin(x*TAU/128.0)
				var cx := cos(x*TAU/128.0)
				var sy := sin(y*TAU/128.0)
				var cy := cos(y*TAU/128.0)
				var grain := noise.get_noise_3d(sx*32, cx*32+sy*18,cy*18)
				var shade := 0.90+grain*0.12
				if kind == "wood":
					shade = 0.78 + 0.10*sin(x*TAU/16.0+sin(y*TAU/128.0)*1.5+sin(x*TAU/128.0)*2.0) + grain*0.08
				elif kind == "fabric":
					shade = 0.81 + 0.065*cos(x*PI/2)*cos(y*PI/2) + grain*0.09
				elif kind == "rubber":
					shade = 0.86 + grain*0.16
				elif kind == "foliage":
					shade = 0.78+grain*0.35
				elif kind == "steel":
					shade = 0.86+sin(y*TAU/4.0)*0.025+grain*0.07
				pixels.set_pixel(x,y,Color(shade,shade,shade))
		pixels.generate_mipmaps()
		textures[kind] = ImageTexture.create_from_image(pixels)
	for key in ["home_wall","home_floor","home_ceiling","home_slate","siding","trim","home_liner","laminate","white","yellow","green","dark","black","pine","pine2"]:
		if not materials.has(key) or materials[key].albedo_texture != null:
			continue
		var kind := "wood" if key in ["laminate","home_floor"] else ("foliage" if key.begins_with("pine") else "paint")
		_detail(materials[key],textures[kind],1.5 if kind == "wood" else 2.0,0.82)
	for key in root.truck.mats:
		if key == "glass" or root.truck.mats[key].albedo_texture != null or root.truck.mats[key].emission_enabled:
			continue
		var kind := "fabric" if key == "seat" else ("rubber" if key in ["rubber","dash"] else ("steel" if key == "steel" else "paint"))
		_detail(root.truck.mats[key],textures[kind],4.0 if kind == "fabric" else 2.0,0.44 if kind == "steel" else 0.85)
	_finish_node(root,textures)

static func _detail(material: StandardMaterial3D, texture: Texture2D, scale: float, rough: float) -> void:
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.uv1_triplanar = true
	material.uv1_world_triplanar = false
	material.uv1_scale = Vector3.ONE*scale
	material.roughness = rough
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	material.metallic_specular = 0.25

static func _finish_node(node: Node, textures: Dictionary) -> void:
	if node is MeshInstance3D and node.material_override is StandardMaterial3D:
		var mat: StandardMaterial3D = node.material_override
		if "Pillow" in String(node.name) or "mattress" in String(node.name):
			mat = mat.duplicate()
			node.material_override = mat
			_detail(mat,textures["fabric"],4.0,0.96)
		if mat.albedo_texture == null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not mat.emission_enabled:
			var title := String(node.name).to_lower()
			var kind := "paint"
			if "seat" in title or "pillow" in title or "mattress" in title or "headrest" in title:
				kind = "fabric"
			elif "wood" in title or "table" in title or "stool" in title:
				kind = "wood"
			elif "tire" in title or "rubber" in title or "wheel" in title or "dash" in title:
				kind = "rubber"
			elif "steel" in title or "metal" in title or "handle" in title or "mirror face" in title:
				kind = "steel"
			_detail(mat,textures[kind],3.0 if kind == "fabric" else 2.0,0.44 if kind == "steel" else 0.85)
	for child in node.get_children():
		_finish_node(child,textures)
