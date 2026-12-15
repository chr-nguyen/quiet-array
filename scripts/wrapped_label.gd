extends RefCounted
## Open tapered sleeve: UVs follow the circumference, with the seam at the back.
static func make(bottom: float, top: float, height: float, material: Material, segments: int = 32) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
			var u: float = (i+corner.x)/segments
			var angle := u*TAU-PI
			var radius := lerpf(bottom,top,corner.y)
			surface.set_normal(Vector3(sin(angle), (bottom-top)/height, cos(angle)).normalized())
			surface.set_uv(Vector2(u,1-corner.y))
			surface.add_vertex(Vector3(sin(angle)*radius,(corner.y-0.5)*height,cos(angle)*radius))
	var mesh := MeshInstance3D.new()
	mesh.name = "Wrapped label"
	mesh.mesh = surface.commit()
	mesh.material_override = material
	return mesh
