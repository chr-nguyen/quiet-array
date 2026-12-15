extends Node3D
## Live cab mirror. Share the world, reverse image handedness, avoid feedback.
const MIRROR_LAYER := 1 << 19
var truck: CharacterBody3D
var viewport: SubViewport
var camera: Camera3D
var face: MeshInstance3D

func _ready() -> void:
	truck = get_parent()
	viewport = SubViewport.new()
	viewport.name = "MirrorView"
	viewport.size = Vector2i(256,96)
	viewport.world_3d = truck.get_world_3d()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	camera = Camera3D.new()
	camera.near = 0.04
	camera.far = 160
	camera.fov = 16
	camera.cull_mask = camera.cull_mask & ~MIRROR_LAYER
	viewport.add_child(camera)
	camera.current = true
	truck._box("Rear mirror stalk",Vector3(0.025,0.13,0.025),Vector3(0,1.71,-1.25),"rubber")
	truck._box("Rear mirror housing",Vector3(0.44,0.18,0.04),Vector3(0,1.60,-1.25),"rubber")
	face = MeshInstance3D.new()
	face.name = "Rear mirror glass"
	face.position = Vector3(0,1.60,-1.225)
	face.layers = MIRROR_LAYER
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(0.40,0.14)
	face.mesh = quad
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded; uniform sampler2D rear_view : filter_linear; void fragment() { ALBEDO = texture(rear_view, vec2(1.0-UV.x, UV.y)).rgb; }"
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("rear_view",viewport.get_texture())
	face.material_override = material
	add_child(face)
	update_view()

func update_view() -> void:
	# The view originates inside the cab and sees through the real rear window.
	# It follows the truck, independently of the driver's head or steering input.
	camera.global_transform = truck.global_transform * Transform3D(Basis(Vector3.UP,PI) * Basis(Vector3.RIGHT,-0.02),Vector3(0,1.55,-1.19))
	var visible_to_driver: bool = is_instance_valid(truck.driver) and truck.camera.is_position_in_frustum(face.global_position)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible_to_driver else SubViewport.UPDATE_DISABLED

func _process(_delta: float) -> void:
	update_view()
