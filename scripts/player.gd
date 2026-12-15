extends CharacterBody3D
## First-person capsule, with the same movement path used by the smoke test.

const TownBoundary = preload("res://scripts/town_boundary.gd")
var town_refusal := false
const WALK_SPEED := 3.5
const RUN_SPEED := 5.5
const MAX_STEP_HEIGHT := 0.32
const JUMP_SPEED := 6.2
var jump_buffer := 0.0
var coyote_time := 0.0
const SENSITIVITY := 0.0025
const CarryController = preload("res://scripts/carry_controller.gd")
var vehicle: CharacterBody3D
var posture: Node
var grabber: Node
var camera: Camera3D
var flashlight: SpotLight3D
var footstep: AudioStreamPlayer
var asphalt_step: AudioStreamWAV
var tile_step: AudioStreamWAV
var mouse_captured := true
var test_mode := false
var test_direction := Vector2.ZERO
var step_distance := 0.0
var bob_time := 0.0
var pitch := -0.02

func _ready() -> void:
	name = "Player"
	add_to_group("player")
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50)
	floor_constant_speed = true
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.75
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	camera = Camera3D.new()
	camera.position.y = 1.62
	camera.fov = 76
	camera.near = 0.06
	camera.far = 160
	add_child(camera)
	camera.current = true
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color("d4dec3")
	flashlight.light_energy = 1.4
	flashlight.spot_range = 18.0
	flashlight.spot_angle = 30.0
	flashlight.spot_angle_attenuation = 1.3
	flashlight.shadow_enabled = true
	flashlight.add_to_group("investigation_lights")
	flashlight.position = Vector3(0.18, -0.12, 0)
	flashlight.visible = false
	camera.add_child(flashlight)
	footstep = AudioStreamPlayer.new()
	asphalt_step = load("res://assets/audio/step_asphalt.wav")
	tile_step = load("res://assets/audio/step_tile.wav")
	footstep.stream = asphalt_step
	footstep.bus = "Effects"
	footstep.volume_db = -12
	add_child(footstep)
	grabber = CarryController.new()
	grabber.name = "CarryController"
	grabber.player = self
	grabber.camera = camera
	add_child(grabber)
	posture = preload("res://scripts/player_posture.gd").new()
	posture.player = self
	add_child(posture)
	if not DisplayServer.get_name() == "headless":
		capture_mouse(true)

func capture_mouse(captured: bool) -> void:
	mouse_captured = captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if test_mode:
		return
	if event is InputEventMouseMotion and mouse_captured:
		if is_instance_valid(vehicle):
			vehicle.look(event.relative)
		elif is_instance_valid(grabber.held_item) and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			grabber.rotate_held(event.relative)
		else:
			rotate_y(-event.relative.x * SENSITIVITY)
			pitch = clampf(pitch - event.relative.y * SENSITIVITY, -1.4, 1.4)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		capture_mouse(true)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Z and mouse_captured and not is_instance_valid(vehicle):
			if posture.active():
				posture.stand()
			else:
				posture.sit()
		if event.physical_keycode == KEY_SPACE and mouse_captured and not is_instance_valid(vehicle):
			request_jump()
		if event.physical_keycode == KEY_ESCAPE:
			capture_mouse(not mouse_captured)
		if event.physical_keycode == KEY_V and mouse_captured and not posture.active():
			if is_instance_valid(vehicle):
				vehicle.try_exit()
			else:
				get_parent().truck.enter(self)
		if event.physical_keycode == KEY_F:
			if is_instance_valid(vehicle):
				vehicle.toggle_lights()
			else:
				flashlight.visible = not flashlight.visible
		if event.physical_keycode == KEY_R and is_instance_valid(vehicle):
			vehicle.center_view()
		if event.physical_keycode == KEY_B and not is_instance_valid(vehicle):
			flashlight.spot_angle = 15.0 if flashlight.spot_angle > 20 else 30.0
		if event.physical_keycode == KEY_F5:
			get_parent().world_state.save_world()
		if event.physical_keycode == KEY_X and mouse_captured and not is_instance_valid(vehicle):
			get_parent().investigation.inspect()
		if event.physical_keycode == KEY_F11:
			var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if event.physical_keycode == KEY_Q and not mouse_captured:
			get_parent().quit_game()

func _physics_process(delta: float) -> void:
	if is_instance_valid(vehicle):
		return
	if posture.active():
		posture.tick(delta)
		return
	jump_buffer = maxf(0, jump_buffer - delta)
	coyote_time = 0.12 if is_on_floor() else maxf(0, coyote_time - delta)
	var direction := Vector2.ZERO
	if test_mode:
		direction = test_direction
	elif mouse_captured:
		direction = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	direction = direction.limit_length()
	var speed := RUN_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) and not test_mode else WALK_SPEED
	if is_instance_valid(grabber.held_item):
		speed *= 0.42 if grabber.held_item.heavy() else clampf(1.0 / sqrt(maxf(1.0, grabber.held_item.mass / 3.0)), 0.6, 1.0)
	var world_direction := transform.basis * Vector3(direction.x, 0, direction.y)
	velocity.x = move_toward(velocity.x, world_direction.x * speed, 18 * delta)
	velocity.z = move_toward(velocity.z, world_direction.z * speed, 18 * delta)
	if not is_on_floor():
		velocity.y -= 18 * delta
	else:
		velocity.y = -0.2
	if jump_buffer > 0 and coyote_time > 0:
		velocity.y = JUMP_SPEED
		jump_buffer = 0
		coyote_time = 0
	var travel := Vector3(velocity.x,0,velocity.z)
	var town_distance := TownBoundary.distance_ahead(position,travel,Vector2(0.28,0.28))
	town_refusal = town_distance<2.0
	if town_refusal:
		travel = travel.limit_length(maxf(0,town_distance-0.05)/maxf(delta,0.001))
		velocity.x = travel.x
		velocity.z = travel.z
	if velocity.y <= 0:
		_try_low_step(Vector3(velocity.x, 0, velocity.z) * delta)
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var contact := get_slide_collision(i)
		var body := contact.get_collider()
		if body is PickupItem and not body.held:
			var push := -contact.get_normal()
			push.y = 0
			if push.length_squared() > 0.1:
				push = push.normalized()
				var relative_speed := maxf(0, (world_direction * speed - body.linear_velocity).dot(push))
				body.apply_central_impulse(push * relative_speed * minf(body.mass, 1.0) * 0.20)
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.2 and is_on_floor():
		bob_time += horizontal_speed * delta * 2.2
		step_distance += horizontal_speed * delta
		if step_distance > 1.7:
			step_distance = 0
			var inside := (position.z < -1 and position.z > -11 and absf(position.x) < 7) or (position.x > 1 and position.x < 7 and position.z <= -11 and position.z > -16)
			inside = inside or preload("res://scripts/hills.gd").is_indoors(position)
			footstep.stream = tile_step if inside else asphalt_step
			footstep.bus = "Interior" if inside else "Effects"
			footstep.pitch_scale = randf_range(0.9, 1.12)
			footstep.play()
	camera.rotation.x = pitch
	camera.position.y = 1.62 + sin(bob_time) * 0.018 * minf(horizontal_speed / WALK_SPEED, 1)
	if position.y < -8:
		position = Vector3(10, 0.2, 17)

func request_jump() -> void:
	if posture.active():
		posture.stand()
		return
	jump_buffer = 0.15

func _try_low_step(motion: Vector3) -> bool:
	# Sweep the full capsule up, forward and down before stepping.
	# Walls and low ceilings still block movement.
	if not is_on_floor() or motion.length_squared() < 0.000001:
		return false
	var obstacle := KinematicCollision3D.new()
	if not test_move(global_transform, motion, obstacle, 0.001):
		return false
	if obstacle.get_normal().y >= cos(floor_max_angle):
		return false
	# Probe beyond the rounded toe so landing support is measured on the tread.
	motion = motion.normalized() * maxf(motion.length(), 0.16)
	var rise := Vector3.UP * MAX_STEP_HEIGHT
	if test_move(global_transform, rise, null, 0.001):
		return false
	var raised := global_transform
	raised.origin += rise
	if test_move(raised, motion, null, 0.001):
		return false
	raised.origin += motion
	var landing := KinematicCollision3D.new()
	if not test_move(raised, -rise-Vector3.UP*0.04, landing, 0.001):
		return false
	if landing.get_normal().y < cos(floor_max_angle):
		return false
	var destination := raised.origin + landing.get_travel()
	var height_gain := destination.y-global_position.y
	if height_gain <= 0.001 or height_gain > MAX_STEP_HEIGHT:
		return false
	global_position = destination
	velocity.y = 0
	apply_floor_snap()
	return true
