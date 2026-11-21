class_name FinboundWorld
extends Node3D
const Campaign = preload("res://scripts/campaign.gd")
var waters: Array[Dictionary] = []
var pearls: Array[Node3D] = []
var checkpoint: Vector3
var goal: Vector3
var mechanism: Node3D
var float_body: RigidBody3D
var plate: Vector3
var float_spawn: Vector3
var gate: StaticBody3D
var solved := true
var bites := 0
var index := 0
var route: Array[Vector3] = []
var palette: Array[Color] = [
	Color("b6b09a"),
	Color("8c9da5"),
	Color("6e9872"),
	Color("6c9690"),
	Color("d8c399"),
	Color("668b91")
]
var rng := RandomNumberGenerator.new()
var marine_instances: Array[Node3D] = []
var bank_meshes: Array[MeshInstance3D] = []
var atmosphere: Environment
var passages: Array[PackedVector2Array] = []


func build(level: int) -> void:
	index = level
	rng.seed = 7021 + level
	route = Campaign.route(level)
	var spec: Dictionary = Campaign.LEVELS[level]
	var world: int = spec.world
	var land := palette[world]
	var seabed := box(Vector3(0, -4.4, -23), Vector3(130, 1, 130), land.darkened(0.12), true)
	var bed_material := ShaderMaterial.new()
	bed_material.shader = load("res://shaders/riverbed.gdshader")
	(seabed.get_child(0) as MeshInstance3D).material_override = bed_material
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("fff0cf")
	sun.light_energy = 1.25
	sun.shadow_enabled = Archive.settings.shadows and int(Archive.settings.quality) > 0
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("548ba5")
	sky_mat.sky_horizon_color = Color("c8ded9")
	sky_mat.ground_bottom_color = Color("344f54")
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a4d3d6")
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color("89a9aa")
	environment.fog_density = 0.006
	atmosphere = environment
	env.environment = environment
	add_child(env)
	# Every bank is clipped against the complete navigable corridor, including
	# adjacent segments. Otherwise the bank of a turn can wall off the previous leg.
	for i in range(route.size() - 1):
		var a := route[i]
		var b := route[i + 1]
		var center := (a + b) * 0.5
		var angle := atan2((b - a).x, (b - a).z)
		var half_width := 4.0 if world < 3 else 5.5
		var half_length := a.distance_to(b) * 0.5 + 3.0
		var polygon := PackedVector2Array()
		for corner in [
			Vector3(-half_width, 0, -half_length),
			Vector3(half_width, 0, -half_length),
			Vector3(half_width, 0, half_length),
			Vector3(-half_width, 0, half_length)
		]:
			var point: Vector3 = center + Basis(Vector3.UP, angle) * corner
			polygon.append(Vector2(point.x, point.z))
		passages.append(polygon)
	for i in range(route.size() - 1):
		var a := route[i]
		var b := route[i + 1]
		var middle := (a + b) * 0.5
		var length := a.distance_to(b) + 6
		var angle := atan2((b - a).x, (b - a).z)
		var width := 8.0 if world < 3 else 11.0
		if spec.puzzle == "bowl" and i == 0:
			var path := box(
				middle + Vector3(0, -1.25, 0), Vector3(7, 1, length), Color("beac8b"), true
			)
			path.rotation.y = angle
		else:
			if spec.puzzle == "glide" and i == 1:
				water(a.lerp(b, 0.78), Vector2(width, length * 0.45), angle)
			else:
				water(middle, Vector2(width, length), angle)
		for side in [-1, 1]:
			var offset := Vector3(
				cos(angle) * side * (width * 0.5 + 2), -0.1, -sin(angle) * side * (width * 0.5 + 2)
			)
			shore(middle + offset, length, land, angle, i)
			for j in 4:
				var p := a.lerp(b, (j + 0.5) / 4.0) + offset + Vector3(0, 2.2, 0)
				decorate(world, p, j + side)
		# Recessed warm pool lamps help orient the player below the surface.
		var light := OmniLight3D.new()
		light.position = middle + Vector3(0, 2, 0)
		light.light_color = Color("8ed6d1")
		light.light_energy = 0.7
		light.omni_range = 10
		add_child(light)
		for j in 3:
			var p := (
				a.lerp(b, (j + 1) / 4.0) + Vector3(sin(j * 2.3 + level) * 2, -0.5 + sin(j) * 0.7, 0)
			)
			pearl(p, str(index) + ":" + str(i) + ":" + str(j))
	if world == 0:
		box(Vector3(-19, 3, -16), Vector3(1, 14, 65), Color("d4d3b9"), true)
		box(Vector3(19, 3, -16), Vector3(1, 14, 65), Color("d4d3b9"), true)
		for z in [-5, -17, -29]:
			asset("bookcaseOpen", Vector3(-15, -3.8, z), Vector3.ONE * 4)
			asset("table", Vector3(15, -3.8, z), Vector3.ONE * 3)
			box(Vector3(-15, 1, z), Vector3(4, 2, 2), Color(0.3, 0.7, 0.75, 0.22), false)
	if world == 1:
		for i in 6:
			asset(
				"building-type-a", Vector3(-22 if i % 2 == 0 else 22, -3.8, -i * 8), Vector3.ONE * 5
			)
			asset("sedan", Vector3(13, -2.5, -i * 7), Vector3.ONE * 1.8)
	if world == 3:
		asset("bridge_wood", route[1] + Vector3(0, 2, 0), Vector3(5, 3, 3))
		asset("canoe", route[1] + Vector3(-3, 1.4, -4), Vector3.ONE * 1.4)
	if world >= 3:
		build_marine_gardens(world)
	checkpoint = route[1] + Vector3(0, 0, 0)
	goal = route[-1] + Vector3(0, 0, 0)
	ring(checkpoint, Color("bce8b5"), 1.6)
	ring(goal, Color("f5cc7f"), 2.0)
	label(goal + Vector3(0, 3, 0), "OPEN WATER" if index == 19 else "NEXT TIDE  →")
	label(checkpoint + Vector3(0, 3, 0), "SAFE CURRENT")
	if spec.puzzle in ["bite", "push"]:
		solved = false
		var point := route[-2].lerp(route[-1], 0.5)
		mechanism = Node3D.new()
		mechanism.position = point
		add_child(mechanism)
		if spec.puzzle == "bite":
			gate = box(point, Vector3(6, 4, 0.4), Color("9b704b"), true) as StaticBody3D
			for x in [-2, -1, 0, 1, 2]:
				var rope := box(
					point + Vector3(x, 0, -0.25), Vector3(0.12, 4.4, 0.2), Color("dfbd72"), false
				)
				rope.reparent(gate)
			var sign := label(point + Vector3(0, 3, 0), "RAZOR · BITE THE KNOT")
			sign.reparent(gate)
		else:
			var along := (route[-1] - route[-2]).normalized()
			var across := Vector3(-along.z, 0, along.x)
			plate = point + across * 0.8 + along * 1.2 + Vector3(0, -2.8, 0)
			float_spawn = point - across * 0.8 - along * 1.2 + Vector3(0, -2.8, 0)
			box(plate - Vector3(0, 0.5, 0), Vector3(3, 0.2, 3), Color("d5b25d"), false)
			float_body = RigidBody3D.new()
			float_body.position = float_spawn
			float_body.mass = 0.5
			float_body.gravity_scale = 0.14
			float_body.linear_damp = 2
			add_child(float_body)
			var mesh := MeshInstance3D.new()
			var shape := BoxMesh.new()
			shape.size = Vector3(1.4, 1.4, 1.4)
			mesh.mesh = shape
			mesh.material_override = material(Color("bd8751"))
			float_body.add_child(mesh)
			var collision := CollisionShape3D.new()
			var box_shape := BoxShape3D.new()
			box_shape.size = shape.size
			collision.shape = box_shape
			float_body.add_child(collision)
			label(point + Vector3(0, 3, 0), "PUFF · FLOAT TO BRASS PLATE")


func water(at: Vector3, size: Vector2, angle: float) -> void:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation.y = angle
	add_child(pivot)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_depth = 24
	plane.subdivide_width = 12
	mesh.mesh = plane
	mesh.position.y = 1.5
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mesh.material_override = mat
	pivot.add_child(mesh)
	waters.append({"node": pivot, "size": size})


func in_water(at: Vector3) -> bool:
	if at.y > 1.65 or at.y < -4.0:
		return false
	for area in waters:
		var p: Vector3 = area.node.to_local(at)
		if absf(p.x) < area.size.x * 0.5 and absf(p.z) < area.size.y * 0.5:
			return true
	return false


func current(at: Vector3) -> Vector3:
	if Campaign.LEVELS[index].puzzle != "current":
		return Vector3.ZERO
	var nearest := 0
	var distance := INF
	var progress := 0.0
	for i in range(route.size() - 1):
		var closest := Geometry3D.get_closest_point_to_segment(at, route[i], route[i + 1])
		var candidate := at.distance_squared_to(closest)
		if candidate < distance:
			distance = candidate
			nearest = i
			progress = route[i].distance_to(closest)
	var length := route[nearest].distance_to(route[nearest + 1])
	var direction := (route[nearest + 1] - route[nearest]).normalized()
	# Cross-fade at joins instead of changing direction at the nearest route node.
	var blend_distance := minf(3.0, length * 0.3)
	if nearest > 0 and progress < blend_distance:
		var previous := (route[nearest] - route[nearest - 1]).normalized()
		direction = previous.lerp(direction, 0.5 + progress / blend_distance * 0.5).normalized()
	elif nearest < route.size() - 2 and length - progress < blend_distance:
		var following := (route[nearest + 2] - route[nearest + 1]).normalized()
		direction = (
			direction.lerp(following, (1 - (length - progress) / blend_distance) * 0.5).normalized()
		)
	return direction * 2.8 + Vector3(0, 0.3, 0)


func material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	if color.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.1
	return mat


func box(at: Vector3, size: Vector3, color: Color, solid: bool) -> Node3D:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.position = at
	add_child(node)
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = material(color)
	node.add_child(mesh)
	if solid:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		node.add_child(col)
	return node


func asset(id: String, at: Vector3, size: Vector3) -> Node3D:
	var folder := "car/" if id == "sedan" else ("city-suburban/" if id == "building-type-a" else "")
	var path := "res://assets/models/kenney/" + folder + id + ".glb"
	if not ResourceLoader.exists(path):
		return null
	var instance: Node3D = load(path).instantiate()
	instance.position = at
	instance.scale = size
	instance.rotation.y = rng.randf() * TAU
	add_child(instance)
	set_lod(instance)
	if (
		id
		in [
			"rock_largeA",
			"rock_largeB",
			"bookcaseOpen",
			"table",
			"bridge_wood",
			"building-type-a",
			"sedan"
		]
	):
		add_prop_collision(instance)
	return instance


func add_prop_collision(node: Node) -> void:
	# Low-poly imported props get matching static mesh collision; foliage remains decorative.
	for child in node.get_children():
		add_prop_collision(child)
	if node is MeshInstance3D and node.mesh:
		node.create_trimesh_collision()


func set_lod(node: Node) -> void:
	if node is GeometryInstance3D:
		node.visibility_range_end = 85
		node.visibility_range_end_margin = 12
	for child in node.get_children():
		set_lod(child)


func decorate(world: int, p: Vector3, seed_value: int) -> void:
	if world == 0:
		asset("pottedPlant", p, Vector3.ONE * 2)
	elif world == 1:
		asset("bench" if seed_value % 2 == 0 else "plant_bush", p, Vector3.ONE * 2)
	elif world in [2, 3]:
		asset(
			"tree_oak" if seed_value % 2 == 0 else "rock_largeA",
			p,
			Vector3.ONE * rng.randf_range(2, 3.5)
		)
		asset("flower_redA", p + Vector3(1, 0, 1), Vector3.ONE * 1.5)
	elif world == 4:
		asset("tree_palm" if seed_value % 2 == 0 else "rock_largeB", p, Vector3.ONE * 3)
	else:
		asset("rock_largeB", p, Vector3.ONE * 2)


func pearl(at: Vector3, id: String) -> void:
	if id in Archive.data.pearls:
		return
	var item := Node3D.new()
	item.position = at
	item.set_meta("id", id)
	add_child(item)
	var mesh := MeshInstance3D.new()
	var gem := PrismMesh.new()
	gem.size = Vector3(0.38, 0.65, 0.38)
	mesh.mesh = gem
	var mat := material(Color("ffe0a1"))
	mat.emission_enabled = true
	mat.emission = Color("a66b29")
	mesh.material_override = mat
	item.add_child(mesh)
	pearls.append(item)


func ring(at: Vector3, color: Color, radius: float) -> void:
	var mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.10
	torus.outer_radius = radius + 0.10
	mesh.mesh = torus
	mesh.rotation.x = PI / 2
	mesh.position = at
	mesh.material_override = material(color)
	add_child(mesh)


func label(at: Vector3, text: String) -> Label3D:
	var text_node := Label3D.new()
	text_node.text = text
	text_node.position = at
	text_node.font_size = 48
	text_node.pixel_size = 0.014
	text_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text_node.modulate = Color("fff2d8")
	text_node.outline_modulate = Color("243f48")
	add_child(text_node)
	return text_node


func _physics_process(delta: float) -> void:
	for item in pearls:
		if is_instance_valid(item):
			item.rotation.y += delta
	if float_body and not solved:
		if Vector2(float_body.position.x - plate.x, float_body.position.z - plate.z).length() < 1.6:
			solved = true
			Sound.play("complete")


func shore(at: Vector3, length: float, color: Color, angle := 0.0, segment := -1) -> Node3D:
	# Faceted, sloping riverbank, not a stretched cube. Collision uses the same surface.
	var bank := StaticBody3D.new()
	bank.position = at
	bank.rotation.y = angle
	add_child(bank)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var cross := [
		Vector2(-2, -2.2),
		Vector2(-2, 0.6),
		Vector2(-1.6, 1.9),
		Vector2(-0.8, 2.2),
		Vector2(1.2, 2.25),
		Vector2(2, 1.7),
		Vector2(2, -2.2)
	]
	for z in 9:
		var row: Array[Vector3] = []
		for p in cross:
			row.append(
				Vector3(
					p.x + rng.randf_range(-0.18, 0.18),
					p.y + rng.randf_range(-0.13, 0.13),
					lerpf(-length / 2, length / 2, z / 8.0)
				)
			)
		rows.append(row)
	for z in 8:
		for j in range(cross.size() - 1):
			trim_bank_triangle(
				[rows[z][j], rows[z + 1][j], rows[z][j + 1]], bank.transform, segment, st
			)
			trim_bank_triangle(
				[rows[z][j + 1], rows[z + 1][j], rows[z + 1][j + 1]], bank.transform, segment, st
			)
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var mat := material(color)
	mat.albedo_texture = load("res://assets/textures/sand_albedo.png")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/sand_normal.png")
	mat.normal_scale = 0.25
	mat.roughness_texture = load("res://assets/textures/sand_roughness.png")
	mat.ao_enabled = true
	mat.ao_texture = load("res://assets/textures/sand_ao.png")
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	bank.add_child(mesh)
	bank_meshes.append(mesh)
	var collision := CollisionShape3D.new()
	var shape := mesh.mesh.create_trimesh_shape()
	shape.backface_collision = true
	collision.shape = shape
	bank.add_child(collision)
	return bank


func update_underwater(camera_at: Vector3, delta: float) -> void:
	if not atmosphere:
		return
	var below := in_water(camera_at)
	atmosphere.fog_density = lerpf(
		atmosphere.fog_density, 0.052 if below else 0.006, 1 - exp(-delta * 3)
	)
	atmosphere.fog_light_color = atmosphere.fog_light_color.lerp(
		Color("2e8995") if below else Color("89a9aa"), 1 - exp(-delta * 3)
	)


func reset_unsolved_mechanism() -> void:
	if float_body and not solved:
		float_body.position = float_spawn
		float_body.linear_velocity = Vector3.ZERO
		float_body.angular_velocity = Vector3.ZERO
		float_body.sleeping = false


func trim_bank_triangle(
	vertices: Array, bank_transform: Transform3D, segment: int, surface: SurfaceTool
) -> void:
	var world_points: Array[Vector3] = []
	var projected := PackedVector2Array()
	for point in vertices:
		var world_point: Vector3 = bank_transform * point
		world_points.append(world_point)
		projected.append(Vector2(world_point.x, world_point.z))
	var plane := Plane(world_points[0], world_points[1], world_points[2])
	if absf(plane.normal.y) < 0.0001:
		# Degenerate XZ projections are vertical walls; discard only walls entering
		# another leg, not the outer side of this bank.
		for i in passages.size():
			if i == segment:
				continue
			for point in projected:
				if Geometry2D.is_point_in_polygon(point, passages[i]):
					return
		for point in vertices:
			surface.add_vertex(point)
		return
	var fragments: Array[PackedVector2Array] = [projected]
	for i in passages.size():
		if i == segment:
			continue
		var remainder: Array[PackedVector2Array] = []
		for polygon in fragments:
			remainder.append_array(Geometry2D.clip_polygons(polygon, passages[i]))
		fragments = remainder
	var inverse := bank_transform.affine_inverse()
	for polygon in fragments:
		var indices := Geometry2D.triangulate_polygon(polygon)
		for triangle in range(0, indices.size(), 3):
			var restored: Array[Vector3] = []
			for index in range(triangle, triangle + 3):
				var p: Vector2 = polygon[indices[index]]
				var y := (plane.d - plane.normal.x * p.x - plane.normal.z * p.y) / plane.normal.y
				restored.append(Vector3(p.x, y, p.y))
			if Plane(restored[0], restored[1], restored[2]).normal.dot(plane.normal) < 0:
				var swap := restored[1]
				restored[1] = restored[2]
				restored[2] = swap
			for point in restored:
				surface.add_vertex(inverse * point)


func build_marine_gardens(region: int) -> void:
	# Original reef meshes grow from the actual riverbed, inside the water, with a
	# clear central swimming lane. No terrestrial bush stands in for coral.
	for segment in range(route.size() - 1):
		var a := route[segment]
		var b := route[segment + 1]
		var along := (b - a).normalized()
		var across := Vector3(-along.z, 0, along.x)
		for side in [-1, 1]:
			for sample in 4:
				var t := (sample + 0.6) / 4.5
				var at: Vector3 = a.lerp(b, t) + across * side * rng.randf_range(3.0, 3.8)
				at.y = -3.86
				if not in_water(at + Vector3(0, 0.2, 0)):
					continue
				var kind := "ribbon_kelp"
				if region == 4:
					kind = "tide_anemone" if sample % 2 == 0 else "staghorn_coral"
				elif region == 5:
					kind = ["staghorn_coral", "sea_fan", "ribbon_kelp", "tide_anemone"][sample]
				var scene: PackedScene = load("res://assets/models/original/" + kind + ".glb")
				var instance: Node3D = scene.instantiate()
				instance.position = at
				instance.rotation.y = rng.randf_range(-PI, PI)
				instance.scale = Vector3.ONE * rng.randf_range(0.8, 1.15)
				add_child(instance)
				marine_instances.append(instance)
				var pigment := ShaderMaterial.new()
				pigment.shader = load("res://shaders/marine_sway.gdshader")
				pigment.set_shader_parameter("sway", 0.27 if kind == "ribbon_kelp" else 0.035)
				pigment.set_shader_parameter("phase", rng.randf() * TAU)
				apply_marine_material(instance, pigment)


func apply_marine_material(node: Node, pigment: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		node.material_override = pigment
		node.visibility_range_end = 65
		node.visibility_range_end_margin = 8
	for child in node.get_children():
		apply_marine_material(child, pigment)
