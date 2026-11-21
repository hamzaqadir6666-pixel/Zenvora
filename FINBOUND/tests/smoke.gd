extends SceneTree
## Runtime integration checks. This is NOT a substitute for visual/input-device QA.
var checks: Array[Dictionary] = []
var game: Node
var archive: Node
var saved_data: Dictionary
var saved_settings: Dictionary


func _initialize() -> void:
	run.call_deferred()


func check(value: bool, description: String) -> void:
	checks.append({"name": description, "passed": value})
	print(("PASS " if value else "FAIL ") + description)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	archive = root.get_node("Archive")
	saved_data = archive.data.duplicate(true)
	saved_settings = archive.settings.duplicate(true)
	check(
		(
			archive.save_path == "user://finbound.json"
			if OS.get_environment("FINBOUND_TEST_PROFILE").is_empty()
			else str(archive.save_path).begins_with("user://finbound_qa_")
		),
		"QA save profiles do not overwrite the normal campaign path"
	)
	archive.reset()
	archive.data.unlocked = [0, 1, 2, 3]
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.mode == "title" and game.ui.overlay != null, "Startup opens title menu")
	game.ui.collection()
	check(game.ui.overlay != null, "Fish collection opens")
	game.ui.credits()
	game.ui.level_selection()
	game.ui.settings(false)
	game.ui.main_menu()
	check(game.ui.overlay != null, "Settings, credits and chapter menu construct")
	game.start_level(0)
	check(paused and game.mode == "briefing", "New game opens paused briefing")
	game.resume_game()
	check(not paused and game.mode == "playing", "Briefing resumes gameplay")
	await frames(4)
	check(game.world.in_water(Vector3.ZERO), "Spawn is in water")
	check(not game.world.in_water(Vector3(0, 5, 0)), "Surface excludes air")
	game.diagnostics.toggle()
	await frames(2)
	check(
		game.diagnostics.shown and game.diagnostics.line_count > 0,
		"F3 creates read-only water, collider and camera diagnostics"
	)
	game.diagnostics.toggle()
	check(not game.diagnostics.panel.visible, "F3 hides diagnostics without changing gameplay")
	var start: Vector3 = game.player.position
	Input.action_press("forward")
	await frames(40)
	Input.action_release("forward")
	check(game.player.position.distance_to(start) > 0.5, "Swim input accelerates the fish")
	check(game.player.velocity.length() < 16.01, "Swimming velocity remains bounded")
	for kind in 4:
		game.player.set_fish(kind)
		await frames(2)
		check(
			game.player.model.kind == kind and game.player.model.body.mesh.get_surface_count() > 0,
			"Fish %d builds original mesh" % kind
		)
	# Real SpringArm shape cast against a temporary wall behind the fish.
	game.player.position = Vector3.ZERO
	game.player.velocity = Vector3.ZERO
	game.player.camera_rig.global_position = Vector3(0, 0.6, 0)
	var camera_wall: Node3D = game.world.box(Vector3(0, 1, 3), Vector3(5, 6, 0.5), Color.GRAY, true)
	await frames(5)
	check(
		game.player.arm.get_hit_length() < game.player.arm.spring_length - 1,
		"Camera spring arm retracts against a wall"
	)
	camera_wall.queue_free()
	game.player.position = Vector3(0, -3.4, -2)
	game.player.velocity = Vector3(0, -8, 0)
	await frames(15)
	check(game.player.position.y > -3.8, "Fish collision prevents passage through riverbed")
	game.player.set_fish(1)
	game.player.cooldown = 0
	game.player.ability()
	await frames(20)
	check(game.player.inflated and game.player.model.scale.x > 1.3, "Puff visibly inflates")
	game.player.cooldown = 0
	game.player.ability()
	check(not game.player.inflated, "Puff deflates")
	game.player.set_fish(3)
	game.player.position = Vector3(0, 5, -2)
	game.player.velocity = Vector3(0, -5, -2)
	Input.action_press("ability")
	await frames(5)
	Input.action_release("ability")
	check(game.player.velocity.y >= -1.5, "Skip glide limits descent")
	game.player.position = Vector3(0, 0, -2)
	await frames(2)
	check(game.player.wet, "Air-to-water transition recognized")
	game.pause_game()
	check(paused and game.mode == "paused", "Pause freezes simulation")
	game.resume_game()
	archive.data.level = 4
	archive.data.pearls = ["test:pearl"]
	check(archive.save_game(), "Atomic save succeeds")
	archive.data.level = 0
	archive.data.pearls = []
	check(
		(
			archive.load_game()
			and int(archive.data.level) == 4
			and "test:pearl" in archive.data.pearls
		),
		"Save restores progress and collectibles"
	)
	# Last-good file recovery; deliberately corrupt only the primary envelope.
	archive.save_game()
	var corrupt := FileAccess.open(archive.save_path, FileAccess.WRITE)
	corrupt.store_string("{truncated")
	corrupt.close()
	check(
		archive.load_game() and int(archive.data.level) == 4,
		"Truncated primary save recovers from backup"
	)
	archive.save_game()
	archive.settings.volume = 0.4
	archive.settings.quality = 0
	archive.apply_settings()
	check(
		absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.4)) < 0.01,
		"Master audio settings apply"
	)
	for level in 20:
		game.start_level(level)
		game.resume_game()
		if not game.diagnostics.shown:
			game.diagnostics.toggle()
		await process_frame
		await process_frame
		check(
			(
				game.diagnostics.bound_world_id == game.world.get_instance_id()
				and game.diagnostics.bounds_mesh.get_parent() == game.world
			),
			"Chapter %02d diagnostics rebuild without stale world references" % (level + 1)
		)
		await frames(2)
		check(
			valid_bank_geometry(game.world),
			"Chapter %02d clipped bank meshes remain finite and bounded" % (level + 1)
		)
		if level >= 11:
			check(
				not game.world.marine_instances.is_empty(),
				"Chapter %02d places original submerged flora" % (level + 1)
			)
		check(
			game.world.waters.size() > 0 and game.world.goal.is_finite(),
			"Chapter %02d constructs water, scenery and objective" % (level + 1)
		)
		if level == 1:
			check(game.player.in_bowl, "Bowl section creates active rigid container")
			var position: Vector3 = game.player.bowl.position
			Input.action_press("forward")
			await frames(35)
			Input.action_release("forward")
			check(
				game.player.bowl.position.distance_to(position) > 0.2,
				"Bowl responds to physics input"
			)
			game.player.exit_bowl()
			check(not game.player.in_bowl, "Leaving bowl restores fish collision")
		if level == 8:
			game.player.set_fish(2)
			game.player.position = game.world.mechanism.position + Vector3(0, 0, 1)
			for i in 3:
				game.player.cooldown = 0
				game.player.ability()
			check(game.world.solved, "Three Razor bites open the rope gate")
		if level == 4:
			game.world.float_body.position += Vector3(10, 0, 0)
			game.respawn()
			check(
				game.world.float_body.position.distance_to(game.world.float_spawn) < 0.1,
				"Respawn restores unsolved float puzzle"
			)
			game.world.float_body.position = game.world.plate + Vector3(0, 0.3, 0)
			await frames(3)
			check(game.world.solved, "Float on brass plate opens sluice")
		if game.player.in_bowl:
			game.player.bowl.position = game.world.goal
			await frames(3)
			check(
				not level in archive.data.completed, "Bowl cannot bypass the water-exit requirement"
			)
			game.player.exit_bowl()
		game.player.position = game.world.checkpoint
		await frames(2)
		check(game.checkpoint_reached, "Chapter %02d checkpoint activates" % (level + 1))
		if not game.world.pearls.is_empty():
			var item: Node3D = game.world.pearls[0]
			var id: String = item.get_meta("id")
			game.player.position = item.position
			await frames(2)
			check(id in archive.data.pearls, "Chapter %02d pearl registers" % (level + 1))
		# Deliberately bypass traversal to isolate objective/progression event logic.
		game.world.solved = true
		if level == 0:
			game.player.position = game.world.goal + Vector3(0, 2.2, 0)
			await frames(2)
			check(
				not level in archive.data.completed,
				"Airborne contact cannot complete an ocean exit"
			)
		game.player.position = game.world.goal
		await frames(3)
		check(level in archive.data.completed, "Chapter %02d completion event saves" % (level + 1))
	check(
		game.mode == "ending" and "No walls at all" in archive.data.achievements,
		"Final objective opens ending and awards achievement"
	)
	var sound: Node = root.get_node("Sound")
	check(
		sound.bank.size() == 9 and sound.voices.size() == 12,
		"Audio bank and fixed voice pool initialize"
	)
	check(
		InputMap.action_get_events("ability").size() >= 2,
		"Keyboard and controller bindings registered"
	)
	game.start_level(2)
	game.resume_game()
	game.player.position = game.world.checkpoint
	await frames(2)
	var expected_checkpoint: Vector3 = game.checkpoint
	game.show_title()
	game.start_level(int(archive.data.level), true)
	check(
		game.level == 2 and game.player.position.distance_to(expected_checkpoint) < 0.1,
		"Continue restores campaign chapter and safe checkpoint"
	)
	var failed := 0
	for result in checks:
		if not result.passed:
			failed += 1
	var report := {
		"engine": Engine.get_version_info().string,
		"headless": true,
		"checks": checks,
		"failed": failed,
		"limitations":
		[
			"No rendered-image inspection",
			"No physical controller tested",
			"No Windows execution",
			"No real-time campaign traversal test",
			"No audio listening test"
		]
	}
	var file := FileAccess.open("res://documentation/automated_results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	archive.data = saved_data
	archive.settings = saved_settings
	archive.save_game()
	print("FINBOUND_TESTS: %d checks, %d failures" % [checks.size(), failed])
	paused = false
	game.queue_free()
	sound.stop_all()
	await create_timer(0.8).timeout
	quit(1 if failed else 0)


func valid_bank_geometry(world: Node) -> bool:
	if world.bank_meshes.is_empty():
		return false
	for bank in world.bank_meshes:
		var vertices: PackedVector3Array = bank.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if vertices.is_empty():
			return false
		for vertex in vertices:
			if not vertex.is_finite() or absf(vertex.y) > 3.0:
				return false
	return true
