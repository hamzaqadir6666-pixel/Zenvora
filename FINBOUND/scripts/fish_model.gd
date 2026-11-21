class_name FinboundFishModel
extends Node3D
## Original ring-lofted character geometry, articulated fins and tail.
const COLORS := [Color("f6a336"), Color("e4c47b"), Color("77a7a3"), Color("79bbd1")]
var tail: Node3D
var fins: Array[Node3D] = []
var body: MeshInstance3D
var kind := 0
var time := 0.0
var speed := 0.0
var inflation := 1.0
var biting := 0.0


func setup(type: int) -> void:
	kind = type
	body = MeshInstance3D.new()
	body.mesh = make_body(type)
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/scales.gdshader")
	material.set_shader_parameter("body_color", COLORS[type])
	body.material_override = material
	add_child(body)
	tail = Node3D.new()
	tail.position.z = 0.72
	add_child(tail)
	var fin_color: Color = COLORS[type].lightened(0.13)
	fin(
		tail,
		[
			Vector3(0, 0, 0),
			Vector3(-0.04, 0.55, 0.7),
			Vector3(0.04, 0.12, 0.57),
			Vector3(0.04, -0.5, 0.7)
		],
		fin_color
	)
	fin(self, [Vector3(0, 0.2, -0.2), Vector3(0, 0.77, 0.1), Vector3(0, 0.25, 0.65)], fin_color)
	for side in [-1, 1]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.22, -0.05, -0.12)
		add_child(pivot)
		fins.append(pivot)
		var span := 1.1 if type == 3 else 0.47
		fin(
			pivot,
			[
				Vector3.ZERO,
				Vector3(side * span, -0.12, 0.25),
				Vector3(side * span * 0.7, 0, 0.58),
				Vector3(0, 0, 0.24)
			],
			fin_color
		)
		eye(Vector3(side * 0.23, 0.14, -0.49), 0.12, Color("fff8db"))
		eye(Vector3(side * 0.294, 0.15, -0.535), 0.066, Color("142732"))
		eye(Vector3(side * 0.32, 0.18, -0.56), 0.018, Color.WHITE)
	if type == 1:
		for i in 28:
			var a := float(i) * 2.39996
			var y := 1.0 - float(i) / 14.0
			var direction := Vector3(
				cos(a) * sqrt(maxf(0, 1 - y * y)), y, sin(a) * sqrt(maxf(0, 1 - y * y))
			)
			fin(
				body,
				[
					direction * 0.43 + Vector3(0.025, 0, 0),
					direction * 0.65,
					direction * 0.43 - Vector3(0.025, 0, 0.025)
				],
				Color("fff0c2")
			)
	if type == 2:
		for i in 7:
			var x := (i - 3) * 0.046
			fin(
				body,
				[
					Vector3(x - 0.025, -0.09, -0.65),
					Vector3(x, -0.19, -0.66),
					Vector3(x + 0.025, -0.09, -0.65)
				],
				Color("fff7df")
			)


func make_body(type: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 22
	var segments := 32
	var points: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for i in rings + 1:
		var t := float(i) / rings
		var z := lerpf(-0.69, 0.82, t)
		var radius := pow(sin(t * PI), 0.65) * (0.44 if type == 1 else 0.33) * (1.17 - t * 0.48)
		for j in segments + 1:
			var a := float(j) / segments * TAU
			points.append(
				Vector3(cos(a) * radius, sin(a) * radius * (1.12 if type != 3 else 0.7), z)
			)
			uvs.append(Vector2(float(j) / segments, t))
	for i in rings:
		for j in segments:
			var a := i * (segments + 1) + j
			for index in [a, a + segments + 1, a + 1, a + 1, a + segments + 1, a + segments + 2]:
				st.set_uv(uvs[index])
				st.add_vertex(points[index])
	st.generate_normals()
	return st.commit()


func eye(at: Vector3, radius: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2
	sphere.radial_segments = 12
	sphere.rings = 8
	mesh.mesh = sphere
	mesh.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.24
	mesh.material_override = mat
	add_child(mesh)


func fin(parent: Node3D, points: Array, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, points.size() - 1):
		for p in [points[0], points[i], points[i + 1]]:
			st.add_vertex(p)
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.4
	mesh.material_override = mat
	parent.add_child(mesh)


func _process(delta: float) -> void:
	time += delta * (3.0 + speed * 1.5)
	if tail:
		tail.rotation.y = sin(time) * 0.38
	for i in fins.size():
		fins[i].rotation.z = sin(time * 0.8 + i * PI) * 0.25
	var target := Vector3.ONE * inflation
	if body:
		scale = scale.lerp(target, delta * 7)
		body.rotation.x = sin(time * 2) * biting * 0.25
	biting = move_toward(biting, 0, delta * 3)
