extends RefCounted
## Batched crossed foliage cards: irregular silhouettes without hundreds of draws.
static func build(host: Node3D, map: RefCounted) -> void:
	var atlas := (load("res://assets/source/woodland-foliage-v1.png") as Texture2D).get_image()
	var edges := [0.0,0.221,0.529,0.771,1.0]
	var batches: Array[Array] = [[],[],[],[]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 6621
	for i in range(1050):
		var x := rng.randf_range(-130,210)
		var z := rng.randf_range(-150,130)
		if (absf(x)<25 and z>-22 and z<35) or (x>-130 and x<48 and absf(z-25)<11):
			continue
		if map.roadside.profile(x,z).x<3 or map._profile(x,z).x<8 or (absf(x-118)<17 and absf(z+73)<24):
			continue
		if absf(x-preload("res://scripts/road_landmarks.gd").river_x(z))<15:
			continue
		var kind := i%3
		var height := rng.randf_range(8,16)
		batches[kind].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*height),Vector3(x,map.height_at(x,z),z)))
		if i%3 == 0:
			batches[3].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*rng.randf_range(1.0,2.3)),Vector3(x+1,map.height_at(x+1,z+1),z+1)))
	for kind in range(4):
		var left: int = roundi(edges[kind]*atlas.get_width())
		var right: int = roundi(edges[kind+1]*atlas.get_width())
		var tile := atlas.get_region(Rect2i(left,0,right-left,atlas.get_height()))
		tile = tile.get_region(tile.get_used_rect())
		var aspect := float(tile.get_width())/tile.get_height()
		tile.resize(128,256 if kind<3 else 128,Image.INTERPOLATE_LANCZOS)
		tile.generate_mipmaps()
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(tile)
		mat.albedo_color = Color("a0b298")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.45
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.roughness = 1.0
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for angle in [0.0,PI/2]:
			for uv in [Vector2(0,1),Vector2(0,0),Vector2(1,1),Vector2(1,1),Vector2(0,0),Vector2(1,0)]:
				surface.set_uv(uv)
				surface.set_normal(Vector3.UP)
				surface.add_vertex(Basis(Vector3.UP,angle)*Vector3((uv.x-0.5)*aspect,1-uv.y,0))
		var mesh := surface.commit()
		mesh.surface_set_material(0,mat)
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		instances.instance_count = batches[kind].size()
		for i in range(batches[kind].size()):
			instances.set_instance_transform(i,batches[kind][i])
		var node := MultiMeshInstance3D.new()
		node.name = "Woodland silhouettes " + str(kind)
		node.multimesh = instances
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(node)
