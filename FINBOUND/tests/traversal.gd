extends SceneTree
## Deterministic input-driven route regression. No player teleports, velocity
## assignments, direct ability calls, forced puzzle completion or goal skipping.
## Camera yaw is held at zero; analog Input actions steer in that camera frame.
const Campaign = preload("res://scripts/campaign.gd")
var app: Node
var archive: Node
var results: Array[Dictionary] = []
var saved_data: Dictionary
var saved_settings: Dictionary
var deaths := 0
var tick := 0
var phase := ""
var ability_hold := 0


func _initialize() -> void:
	run.call_deferred()


func release() -> void:
	for action in ["left", "right", "forward", "back", "rise", "dive", "boost", "ability"]:
		Input.action_release(action)


func axis(negative: String, positive: String, strength: float) -> void:
	Input.action_release(negative)
	Input.action_release(positive)
	if absf(strength) > 0.015:
		Input.action_press(positive if strength > 0 else negative, absf(clampf(strength, -1, 1)))


func steer(target: Vector3, speed := 5.0) -> void:
	var p = app.player
	var difference: Vector3 = target - p.global_position
	var desired := difference * 1.4
	var horizontal := Vector2(desired.x, desired.z).limit_length(speed)
	desired = Vector3(horizontal.x, clampf(desired.y, -3, 3), horizontal.y)
	var acceleration: Vector3 = (desired - p.velocity) * 1.3
	var correction: Vector3 = acceleration + p.velocity * (0.25 if p.in_bowl else 1.55)
	var thrust: float = 9.5 if p.in_bowl else [11.0, 9.0, 14.0, 12.0][p.kind]
	if not p.in_bowl and p.wet:
		correction -= app.world.current(p.global_position) * 1.8
		if p.inflated:
			correction.y -= 1.5
	var planar := Vector2(correction.x, correction.z).limit_length(thrust) / thrust
	if planar.length() > 0.001:
		planar = planar.normalized() * (0.18 + planar.length() * 0.82)
	axis("left", "right", planar.x)
	axis("forward", "back", planar.y)
	axis("dive", "rise", correction.y / thrust)


func press_ability() -> void:
	if ability_hold > 0:
		return
	Input.action_release("ability")
	Input.action_press("ability")
	ability_hold = 3


func run() -> void:
	archive = root.get_node("Archive")
	saved_data = archive.data.duplicate(true)
	saved_settings = archive.settings.duplicate(true)
	archive.reset()
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	for level in 20:
		var selected := OS.get_cmdline_user_args()
		if not selected.is_empty() and not str(level + 1) in selected:
			continue
		app.start_level(level)
		app.resume_game()
		app.player.dried_out.connect(func(): deaths += 1)
		release()
		ability_hold = 0
		var route: Array[Vector3] = app.world.route.duplicate()
		var spec: Dictionary = Campaign.LEVELS[level]
		var waypoint := 1
		var elapsed := 0.0
		var airborne := false
		var landed := false
		var checkpoint_seen := false
		var last_position := Vector3.ZERO
		var last_velocity := Vector3.ZERO
		var last_wet := false
		var last_bowl := false
		var puzzle_solved := false
		var last_inflated := false
		var last_float := ""
		var last_collision: Dictionary = {}
		var launch_started := false
		var ability_timer := 0.0
		var start_deaths := deaths
		var start_pearls: int = archive.data.pearls.size()
		phase = "route"
		# An ample in-game timeout, run with --fixed-fps 60 for faster-than-real-time tests.
		while elapsed < 90 and not level in archive.data.completed:
			if ability_hold > 0:
				ability_hold -= 1
				if ability_hold == 0 and not (spec.puzzle == "glide" and launch_started):
					Input.action_release("ability")
			tick += 1
			elapsed += 1.0 / 60
			ability_timer = maxf(0, ability_timer - 1.0 / 60)
			if app.mode != "playing":
				break
			var p = app.player
			checkpoint_seen = checkpoint_seen or app.checkpoint_reached
			last_position = p.global_position
			last_velocity = p.velocity
			last_wet = app.world.in_water(last_position)
			last_bowl = p.in_bowl
			puzzle_solved = app.world.solved
			last_inflated = p.inflated
			last_float = str(app.world.float_body.position) if app.world.float_body else ""
			last_collision = {}
			if p.get_slide_collision_count() > 0:
				var hit: KinematicCollision3D = p.get_slide_collision(0)
				last_collision = {
					"normal": str(hit.get_normal()),
					"point": str(hit.get_position()),
					"collider_position": str(hit.get_collider().position)
				}
			var target := route[mini(waypoint, route.size() - 1)]
			if p.in_bowl:
				phase = "bowl"
				steer(route[1], 3.8)
				if app.world.in_water(p.global_position):
					press_ability()
			else:
				if waypoint == 1 and p.global_position.distance_to(route[1]) < 1.7:
					waypoint += 1
				elif waypoint < route.size() - 1 and p.global_position.distance_to(target) < 1.7:
					waypoint += 1
				target = route[mini(waypoint, route.size() - 1)]
				if spec.puzzle == "bite" and waypoint == route.size() - 1 and not app.world.solved:
					phase = "bite"
					var direction := (route[-1] - route[-2]).normalized()
					target = app.world.mechanism.position - direction * 2.5
					if (
						p.global_position.distance_to(app.world.mechanism.position) < 3.7
						and ability_timer <= 0
					):
						press_ability()
						ability_timer = 0.5
				elif (
					spec.puzzle == "push" and waypoint == route.size() - 1 and not app.world.solved
				):
					phase = "push"
					if not p.inflated and ability_timer <= 0:
						press_ability()
						ability_timer = 0.5
					var float_at: Vector3 = app.world.float_body.position
					var to_plate: Vector3 = app.world.plate - float_at
					to_plate.y = 0
					var behind: Vector3 = float_at - to_plate.normalized() * 1.5
					behind.y = -3.0
					if Vector2(p.position.x - behind.x, p.position.z - behind.z).length() > 0.65:
						target = behind
					else:
						target = Vector3(app.world.plate.x, -3.0, app.world.plate.z)
				elif spec.puzzle == "glide" and waypoint == route.size() - 1:
					phase = "glide"
					var direction := (route[2] - route[1]).normalized()
					var takeoff := route[1] + direction * 1.8
					if not launch_started:
						target = takeoff + Vector3(0, 1.1, 0)
						if p.position.distance_to(target) < 0.65:
							launch_started = true
							press_ability()
					else:
						Input.action_press("ability")
						if not p.wet:
							airborne = true
						if airborne and p.wet:
							landed = true
							Input.action_release("ability")
							target = route[-1]
				steer(target, 2.0 if phase == "push" else 5.5)
				if spec.puzzle == "glide" and launch_started:
					Input.action_press("boost")
			if deaths > start_deaths:
				break
			await physics_frame
		release()
		var completed: bool = level in archive.data.completed
		var success: bool = (
			completed
			and checkpoint_seen
			and deaths == start_deaths
			and (spec.puzzle != "glide" or (airborne and landed))
		)
		var position: Vector3 = last_position
		var result := {
			"chapter": level + 1,
			"name": spec.name,
			"puzzle": spec.puzzle,
			"passed": success,
			"simulated_seconds": snappedf(elapsed, 0.01),
			"deaths": deaths - start_deaths,
			"last_phase": phase,
			"last_position": [position.x, position.y, position.z],
			"last_velocity": [last_velocity.x, last_velocity.y, last_velocity.z],
			"waypoint": waypoint,
			"in_water": last_wet,
			"in_bowl": last_bowl,
			"inflated": last_inflated,
			"mechanism_solved": puzzle_solved,
			"checkpoint_visited": checkpoint_seen,
			"glide_airborne": airborne,
			"glide_landed": landed,
			"completed": completed,
			"float_position": last_float,
			"pearls_collected": archive.data.pearls.size() - start_pearls,
			"player_repositioned": false
		}
		if not last_collision.is_empty():
			result["last_collision"] = last_collision
		results.append(result)
		print(
			(
				("PASS " if success else "FAIL ")
				+ "Traversal %02d / %s / %.2fs / %s" % [level + 1, spec.name, elapsed, phase]
			)
		)
		await process_frame
	var failed := 0
	for result in results:
		if not result.passed:
			failed += 1
	var report := {
		"engine": Engine.get_version_info().string,
		"headless": true,
		"fixed_physics_hz": 60,
		"input_driven": true,
		"results": results,
		"failed": failed,
		"limitations":
		[
			"Automated steering is not human playtesting",
			"No visual inspection or performance claim",
			"Glide launch uses known route coordinates"
		]
	}
	var file := FileAccess.open("res://documentation/traversal_results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	archive.data = saved_data
	archive.settings = saved_settings
	archive.save_game()
	paused = false
	app.queue_free()
	root.get_node("Sound").stop_all()
	# Fixed-fps simulation outruns the real dummy audio thread: drain in wall time.
	OS.delay_msec(900)
	await create_timer(0.8).timeout
	print("TRAVERSAL_TESTS: %d routes, %d failures" % [results.size(), failed])
	quit(1 if failed else 0)
