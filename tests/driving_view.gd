extends SceneTree
var game: Node3D
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+message)
	if not ok:
		failures += 1

func marker(truck: Node3D, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7,0.7,0.05)
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	mesh.material_override = material
	game.add_child(mesh)
	mesh.global_transform = truck.global_transform * Transform3D(Basis.IDENTITY,at)
	return mesh

func red_center(pixels: Image) -> float:
	var total := 0.0
	var count := 0
	for y in range(pixels.get_height()):
		for x in range(pixels.get_width()):
			var color := pixels.get_pixel(x,y)
			if color.r > 0.7 and color.g < 0.15 and color.b < 0.15:
				total += x
				count += 1
	return total/count if count > 0 else -1.0

func capture(title: String) -> void:
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/"+title+".png")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.world_state.enabled = false
	var truck: CharacterBody3D = game.truck
	var player: CharacterBody3D = game.player
	player.test_mode = true
	player.mouse_captured = true
	truck.test_mode = true
	truck.test_brake = true
	await frames(60)
	player.position = truck.to_global(Vector3(1.35,0.05,-0.5))
	await frames(10)
	check(truck.enter(player),"enter truck for rear-view tests")
	truck.look(Vector2(-2000,-32))
	check(is_equal_approx(truck.look_yaw,PI) and (-truck.camera.basis.z).dot(Vector3.BACK)>0.99,"turn fully left to look directly behind")
	check(truck.camera.position.y > 1.53 and truck.camera.position.x < 0.15,"shoulder lean clears the driver's headrest")
	truck.center_view()
	check(truck.camera.position.is_equal_approx(truck.SEAT) and truck.look_yaw == 0,"R restores the normal seat and forward view")
	truck.look(Vector2(2000,-32))
	check(is_equal_approx(truck.look_yaw,-PI),"rightward look also reaches behind without wrapping")
	truck.center_view()
	var mirror: Node3D = truck.rear_mirror
	mirror.update_view()
	check(mirror.viewport.world_3d == truck.get_world_3d(),"mirror renders the actual shared world")
	check((-mirror.camera.global_basis.z).dot(truck.global_basis.z)>0.99,"mirror camera points toward the truck rear")
	check(mirror.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS,"visible mirror updates while driving")
	var rear_direction: Vector3 = -mirror.camera.global_basis.z
	truck.look(Vector2(-800,0))
	mirror.update_view()
	check((-mirror.camera.global_basis.z).distance_to(rear_direction)<0.0001,"turning the head does not turn the mirror camera")
	check(mirror.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,"hidden mirror stops rendering when looking behind")
	truck.center_view()
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute("res://artifacts")
		game.pause_panel.get_parent().visible = false
		var red := marker(truck,Vector3(-1,1.6,5),Color.RED)
		var blue := marker(truck,Vector3(1,1.6,5),Color.BLUE)
		await capture("driving-mirror")
		var before := red_center(mirror.viewport.get_texture().get_image())
		check(before > 128,"rear camera sees the left-side red marker through the rear window")
		# A close view proves the displayed surface is mirrored, not just a camera feed.
		var inspection := Camera3D.new()
		game.add_child(inspection)
		inspection.global_position = truck.to_global(Vector3(0,1.60,-0.72))
		inspection.look_at(mirror.face.global_position)
		inspection.fov = 35
		inspection.make_current()
		await capture("driving-mirror-closeup")
		var reflected := red_center(root.get_texture().get_image())
		check(reflected >= 0 and reflected < root.get_texture().get_width()*0.5,"mirror surface displays correct reflected left/right orientation")
		red.global_position = truck.to_global(Vector3(0,1.6,5))
		await capture("driving-mirror-updated")
		var after := red_center(mirror.viewport.get_texture().get_image())
		check(after >= 0 and after < before-15,"moving objects update live in the rear-view mirror")
		truck.camera.make_current()
		truck.look(Vector2(-2000,-32))
		await capture("driving-look-back")
		red.free()
		blue.free()
		inspection.free()
	truck.center_view()
	check(truck.try_exit(),"exit remains usable after looking behind")
	mirror.update_view()
	check(mirror.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,"mirror render pauses after leaving the truck")
	game._stop_capture_audio(game)
	await create_timer(0.2).timeout
	print("DRIVING_VIEW_RESULT: %d failures" % failures)
	quit(1 if failures else 0)
