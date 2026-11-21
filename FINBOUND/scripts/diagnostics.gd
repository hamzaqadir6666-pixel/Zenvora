extends Node
## Read-only F3 diagnostics. Never changes physics, objectives or save data.
var game: Node
var shown := false
var layer: CanvasLayer
var panel: PanelContainer
var label: Label
var bounds_mesh: MeshInstance3D
var motion_mesh: MeshInstance3D
var bound_world_id := 0
var line_count := 0
var line_material: StandardMaterial3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	line_material = StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.vertex_color_use_as_albedo = true
	line_material.no_depth_test = true
	layer = CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.position = Vector2(-500, -325)
	panel.size = Vector2(470, 285)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.07, 0.09, 0.94)
	style.border_color = Color("84c2b8")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("d9ede7"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	panel.hide()


func toggle() -> void:
	shown = not shown
	panel.visible = shown
	if shown and is_instance_valid(game.world) and is_instance_valid(game.player):
		if bound_world_id != game.world.get_instance_id() or not is_instance_valid(bounds_mesh):
			rebuild_bounds()
		draw_motion()
	if is_instance_valid(bounds_mesh):
		bounds_mesh.visible = shown
	if is_instance_valid(motion_mesh):
		motion_mesh.visible = shown


func line(surface: SurfaceTool, a: Vector3, b: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(a)
	surface.set_color(color)
	surface.add_vertex(b)
	line_count += 1


func commit_lines(surface: SurfaceTool) -> ArrayMesh:
	var mesh := surface.commit()
	mesh.surface_set_material(0, line_material)
	return mesh


func rebuild_bounds() -> void:
	if is_instance_valid(bounds_mesh):
		bounds_mesh.queue_free()
	if is_instance_valid(motion_mesh):
		motion_mesh.queue_free()
	bound_world_id = game.world.get_instance_id()
	bounds_mesh = MeshInstance3D.new()
	bounds_mesh.name = "DiagnosticsWaterBounds"
	game.world.add_child(bounds_mesh)
	motion_mesh = MeshInstance3D.new()
	motion_mesh.name = "DiagnosticsPlayerCamera"
	game.world.add_child(motion_mesh)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	line_count = 0
	for water in game.world.waters:
		var corners: Array[Vector3] = []
		for y in [-4.0, 1.65]:
			for point in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				corners.append(
					water.node.to_global(
						Vector3(point.x * water.size.x * 0.5, y, point.y * water.size.y * 0.5)
					)
				)
		for level in 2:
			for i in 4:
				line(
					surface,
					corners[level * 4 + i],
					corners[level * 4 + (i + 1) % 4],
					Color("7dd8e0")
				)
		for i in 4:
			line(surface, corners[i], corners[i + 4], Color("7dd8e0"))
	for passage in game.world.passages:
		for i in passage.size():
			var a: Vector2 = passage[i]
			var b: Vector2 = passage[(i + 1) % passage.size()]
			line(surface, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Color("c0d886"))
	bounds_mesh.mesh = commit_lines(surface)


func draw_motion() -> void:
	var player = game.player
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	var at: Vector3 = player.bowl.global_position if player.in_bowl else player.global_position
	var radius: float = 0.8 if player.in_bowl else player.collision.shape.radius
	for axis in 3:
		for step in 24:
			var a := step * TAU / 24
			var b := (step + 1) * TAU / 24
			var first := Vector3(cos(a), sin(a), 0) * radius
			var second := Vector3(cos(b), sin(b), 0) * radius
			if axis == 1:
				first = Vector3(first.x, 0, first.y)
				second = Vector3(second.x, 0, second.y)
			elif axis == 2:
				first = Vector3(0, first.x, first.y)
				second = Vector3(0, second.x, second.y)
			line(surface, at + first, at + second, Color("f2cc83"))
	line(surface, at, at + player.velocity * 0.3, Color("e2a7b0"))
	line(surface, player.camera_rig.global_position, player.camera.global_position, Color("e2a7b0"))
	motion_mesh.mesh = commit_lines(surface)


func _process(_delta: float) -> void:
	if not shown or not is_instance_valid(game.world) or not is_instance_valid(game.player):
		return
	if bound_world_id != game.world.get_instance_id() or not is_instance_valid(bounds_mesh):
		rebuild_bounds()
	line_count = game.world.waters.size() * 12 + game.world.passages.size() * 4
	draw_motion()
	var p = game.player
	var body_velocity: Vector3 = p.velocity
	var camera_at: Vector3 = p.camera.global_position
	label.text = "F3  /  FINBOUND ROUTE DIAGNOSTICS\n"
	label.text += (
		"Chapter %02d  ·  %s  ·  %s\n" % [game.level + 1, game.mode, DisplayServer.get_name()]
	)
	label.text += "Position  %.2f, %.2f, %.2f\n" % [p.position.x, p.position.y, p.position.z]
	label.text += "Speed  %.2f m/s  ·  oxygen %.1f s\n" % [body_velocity.length(), p.oxygen]
	label.text += "Water %s  ·  bowl %s  ·  inflated %s\n" % [p.wet, p.in_bowl, p.inflated]
	label.text += (
		"Camera wet %s  ·  arm %.2f / %.2f m\n"
		% [game.world.in_water(camera_at), p.arm.get_hit_length(), p.arm.spring_length]
	)
	label.text += "Checkpoint %s  ·  sluice %s\n" % [game.checkpoint_reached, game.world.solved]
	label.text += (
		"Waters %d  ·  contacts %d  ·  %d FPS (not a benchmark)\n"
		% [game.world.waters.size(), p.get_slide_collision_count(), Engine.get_frames_per_second()]
	)
	label.text += "Cyan: water · green: corridor · amber: collider\nPink: velocity / camera cast. Read-only; no cheats."
