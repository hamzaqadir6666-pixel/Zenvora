class_name FinboundPlayer
extends CharacterBody3D
signal dried_out
signal switched(kind: int)
const FishModel = preload("res://scripts/fish_model.gd")
const Campaign = preload("res://scripts/campaign.gd")
var world: FinboundWorld
var model: FinboundFishModel
var kind := 0
var oxygen := 18.0
var wet := true
var inflated := false
var bowl: RigidBody3D
var in_bowl := false
var camera_rig: Node3D
var arm: SpringArm3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.25
var cooldown := 0.0
var last_glass := 0.0
var elapsed := 0.0
var collision: CollisionShape3D
var bubbles: CPUParticles3D
var bubble_clock := 0.0
var active := true


func _ready() -> void:
	collision = CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.31
	collision.shape = shape
	add_child(collision)
	collision_layer = 2
	collision_mask = 1
	floor_stop_on_slope = false
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	camera_rig = Node3D.new()
	camera_rig.top_level = true
	add_child(camera_rig)
	arm = SpringArm3D.new()
	arm.spring_length = 7.0
	arm.margin = 0.3
	arm.collision_mask = 1
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	arm.shape = sphere
	camera_rig.add_child(arm)
	arm.add_excluded_object(get_rid())
	camera = Camera3D.new()
	camera.fov = 65
	camera.near = 0.08
	arm.add_child(camera)
	camera.current = true
	camera_rig.global_position = global_position
	set_fish(kind)
	make_bubbles()


func set_fish(value: int) -> void:
	kind = clampi(value, 0, 3)
	inflated = false
	if collision:
		(collision.shape as SphereShape3D).radius = 0.31
	if model:
		remove_child(model)
		model.queue_free()
	model = FishModel.new()
	model.setup(kind)
	add_child(model)
	Archive.data.fish = kind
	switched.emit(kind)


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := float(Archive.settings.sensitivity) * 0.004
		yaw -= event.relative.x * sensitivity
		pitch = clampf(
			pitch - event.relative.y * sensitivity * (-1 if Archive.settings.invert_y else 1),
			-1.15,
			0.85
		)


func _physics_process(delta: float) -> void:
	if not world or not active:
		return
	elapsed += delta
	cooldown = maxf(0, cooldown - delta)
	if not Input.get_connected_joypads().is_empty():
		var joy := Input.get_connected_joypads()[0]
		var stick := Vector2(
			Input.get_joy_axis(joy, JOY_AXIS_RIGHT_X), Input.get_joy_axis(joy, JOY_AXIS_RIGHT_Y)
		)
		if stick.length() > 0.15:
			yaw -= stick.x * delta * 2.5 * float(Archive.settings.sensitivity)
			pitch = clampf(
				(
					pitch
					- (
						stick.y
						* delta
						* 2.0
						* float(Archive.settings.sensitivity)
						* (-1 if Archive.settings.invert_y else 1)
					)
				),
				-1.15,
				0.85
			)
	var input := Input.get_vector("left", "right", "forward", "back")
	var direction := Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)
	if in_bowl:
		bowl.apply_central_force(direction * 19.0)
		if world.in_water(bowl.global_position):
			bowl.apply_central_force(
				(
					Vector3(0, 19.6 + clampf(0.5 - bowl.position.y, -2, 2) * 12, 0)
					- bowl.linear_velocity * 1.4
				)
			)
		bowl.apply_torque(Vector3(direction.z, 0, -direction.x) * 6)
		global_position = bowl.global_position + Vector3(0, 0.05, 0)
		velocity = bowl.linear_velocity
		oxygen = 18
		if Input.is_action_just_pressed("ability") and world.in_water(global_position):
			exit_bowl()
	else:
		var now_wet: bool = world.in_water(global_position)
		if now_wet != wet:
			Sound.play("splash", randf_range(0.9, 1.1))
			if now_wet:
				velocity *= 0.65
		wet = now_wet
		if wet:
			oxygen = minf(18, oxygen + delta * 6)
			var rise := Input.get_action_strength("rise") - Input.get_action_strength("dive")
			direction.y = rise
			var thrust: float = [11.0, 9.0, 14.0, 12.0][kind]
			if Input.is_action_pressed("boost"):
				thrust *= 1.7
			velocity += direction.limit_length() * thrust * delta
			velocity += world.current(global_position) * delta * 1.8
			velocity += (
				Vector3(0, sin(elapsed * 2.5) * 0.14 + (1.5 if inflated else 0.0), 0) * delta
			)
			velocity *= exp(-delta * (2.0 if inflated else 1.55))
			if (
				Input.is_action_just_pressed("ability")
				and kind in [0, 3]
				and global_position.y > 0.4
			):
				velocity.y = 8.0 if kind == 3 else 6.5
				velocity += -camera_rig.global_basis.z * 2.5
		else:
			oxygen -= delta
			velocity.y -= 9.8 * delta * (0.22 if inflated else 1.0)
			velocity += direction * delta * (6.0 if inflated else 2.0)
			if kind == 3 and Input.is_action_pressed("ability") and velocity.y < 2:
				velocity.y = maxf(velocity.y, -1.4)
				velocity += direction * delta * 9
				velocity.x *= exp(-delta * 0.16)
				velocity.z *= exp(-delta * 0.16)
				model.fins[0].rotation.z = -0.15
				model.fins[1].rotation.z = 0.15
			if inflated and get_slide_collision_count() > 0 and velocity.y < 0:
				velocity.y = 4.5
		if Input.is_action_just_pressed("ability"):
			ability()
		velocity = velocity.limit_length(16)
		var incoming_velocity := velocity
		move_and_slide()
		for i in get_slide_collision_count():
			var hit := get_slide_collision(i)
			if hit.get_collider() is RigidBody3D:
				var body: RigidBody3D = hit.get_collider()
				var normal := -hit.get_normal()
				var relative_speed := maxf(
					0, (incoming_velocity - body.linear_velocity).dot(normal)
				)
				var impulse := minf(relative_speed * body.mass, (14.0 if inflated else 3.0) * delta)
				body.apply_central_impulse(normal * impulse)
			if not wet and inflated:
				velocity = velocity.bounce(hit.get_normal()) * 0.8
		if oxygen <= 0 or global_position.y < -12:
			dried_out.emit()
	bubbles.emitting = wet and not in_bowl and velocity.length() > 0.7
	model.speed = velocity.length()
	model.inflation = 1.7 if inflated else 1.0
	var horizontal := Vector3(velocity.x, 0, velocity.z)
	if horizontal.length() > 0.15:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-velocity.x, -velocity.z), delta * 5)
	model.rotation.z = lerpf(model.rotation.z, -input.x * 0.16, delta * 5)
	model.position.y = sin(elapsed * 3) * 0.025
	camera_rig.global_position = camera_rig.global_position.lerp(
		global_position + Vector3(0, 0.6, 0), 1 - exp(-delta * 7)
	)
	camera_rig.rotation = Vector3(pitch, yaw, 0)
	arm.spring_length = lerpf(arm.spring_length, 7.0 + velocity.length() * 0.12, delta * 2)
	camera.fov = lerpf(camera.fov, 65 + velocity.length() * 0.65, delta * 2)
	bubble_clock += delta
	if wet and bubble_clock > 2.5 and velocity.length() > 2:
		bubble_clock = 0
		Sound.play("bubble", randf_range(0.9, 1.3))


func ability() -> void:
	if cooldown > 0:
		return
	cooldown = 0.4
	if kind == 1:
		inflated = not inflated
		(collision.shape as SphereShape3D).radius = 0.58 if inflated else 0.31
		Sound.play("bubble", 0.7 if inflated else 1.3)
	elif kind == 2:
		model.biting = 1.0
		Sound.play("bite")
		if world.mechanism and Campaign.LEVELS[world.index].puzzle == "bite" and not world.solved:
			if global_position.distance_to(world.mechanism.global_position) < 4:
				world.bites += 1
				if world.bites >= 3:
					world.solved = true
					world.gate.queue_free()
					Sound.play("complete")


func enter_bowl() -> void:
	bowl = RigidBody3D.new()
	bowl.mass = 2.0
	bowl.linear_damp = 0.25
	bowl.angular_damp = 0.3
	bowl.continuous_cd = true
	var physics := PhysicsMaterial.new()
	physics.bounce = 0.18
	physics.friction = 0.7
	bowl.physics_material_override = physics
	world.add_child(bowl)
	bowl.global_position = global_position
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.8
	shape.shape = sphere
	bowl.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bowl_mesh := SphereMesh.new()
	bowl_mesh.radius = 0.8
	bowl_mesh.height = 1.6
	mesh.mesh = bowl_mesh
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.65, 0.9, 0.95, 0.20)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic = 0.18
	mesh.material_override = glass
	bowl.add_child(mesh)
	bowl.contact_monitor = true
	bowl.max_contacts_reported = 4
	bowl.body_entered.connect(
		func(_body: Node):
			if elapsed - last_glass > 0.3:
				last_glass = elapsed
				Sound.play("glass", randf_range(0.8, 1.2))
	)
	in_bowl = true
	collision.set_deferred("disabled", true)
	arm.add_excluded_object(bowl.get_rid())


func exit_bowl() -> void:
	in_bowl = false
	velocity = bowl.linear_velocity
	collision.set_deferred("disabled", false)
	bowl.queue_free()
	bowl = null
	Sound.play("splash")


func respawn(at: Vector3) -> void:
	if in_bowl:
		exit_bowl()
	global_position = at
	velocity = Vector3.ZERO
	oxygen = 18
	camera_rig.global_position = at
	if Campaign.LEVELS[world.index].puzzle == "bowl" and at.distance_to(Vector3.ZERO) < 2:
		enter_bowl()


func make_bubbles() -> void:
	bubbles = CPUParticles3D.new()
	bubbles.amount = 18
	bubbles.lifetime = 1.5
	bubbles.direction = Vector3.UP
	bubbles.spread = 28
	bubbles.gravity = Vector3(0, 0.8, 0)
	bubbles.initial_velocity_min = 0.3
	bubbles.initial_velocity_max = 0.8
	bubbles.scale_amount_min = 0.025
	bubbles.scale_amount_max = 0.07
	var mesh := SphereMesh.new()
	mesh.radius = 1
	mesh.height = 2
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.95, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mesh.material = mat
	bubbles.mesh = mesh
	bubbles.emitting = false
	add_child(bubbles)
