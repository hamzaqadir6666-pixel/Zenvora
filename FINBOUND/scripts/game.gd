extends Node3D
const Campaign = preload("res://scripts/campaign.gd")
const World = preload("res://scripts/world.gd")
const Player = preload("res://scripts/player.gd")
const Interface = preload("res://scripts/interface.gd")
const FishModel = preload("res://scripts/fish_model.gd")
const Diagnostics = preload("res://scripts/diagnostics.gd")
var diagnostics: Node
var world: FinboundWorld
var player: FinboundPlayer
var ui: FinboundInterface
var level := 0
var mode := "title"
var checkpoint := Vector3.ZERO
var checkpoint_reached := false
var notice := ""
var notice_time := 0.0
var transitioning := false
var companions: Array[FinboundFishModel] = []
var elapsed := 0.0


func _ready() -> void:
	get_tree().auto_accept_quit = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	configure_input()
	ui = Interface.new()
	ui.game = self
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	show_title()
	diagnostics = Diagnostics.new()
	diagnostics.game = self
	add_child(diagnostics)


func configure_input() -> void:
	var keys := {
		"forward": KEY_W,
		"back": KEY_S,
		"left": KEY_A,
		"right": KEY_D,
		"rise": KEY_SPACE,
		"dive": KEY_CTRL,
		"boost": KEY_SHIFT,
		"ability": KEY_E,
		"switch_fish": KEY_TAB,
		"pause_game": KEY_ESCAPE,
		"retry": KEY_R,
		"debug_views": KEY_F3
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.18)
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		InputMap.action_add_event(action, event)
	var buttons := {
		"rise": JOY_BUTTON_A,
		"dive": JOY_BUTTON_B,
		"ability": JOY_BUTTON_X,
		"switch_fish": JOY_BUTTON_Y,
		"pause_game": JOY_BUTTON_START
	}
	for action in buttons:
		var event := InputEventJoypadButton.new()
		event.button_index = buttons[action]
		InputMap.action_add_event(action, event)
	for entry in [
		["left", JOY_AXIS_LEFT_X, -1.0],
		["right", JOY_AXIS_LEFT_X, 1.0],
		["forward", JOY_AXIS_LEFT_Y, -1.0],
		["back", JOY_AXIS_LEFT_Y, 1.0],
		["boost", JOY_AXIS_TRIGGER_RIGHT, 1.0]
	]:
		var event := InputEventJoypadMotion.new()
		event.axis = entry[1]
		event.axis_value = entry[2]
		InputMap.action_add_event(entry[0], event)


func clear_world() -> void:
	companions.clear()
	if player:
		remove_child(player)
		player.queue_free()
		player = null
	if world:
		remove_child(world)
		world.queue_free()
		world = null


func build_level(index: int) -> void:
	clear_world()
	level = index
	world = World.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.build(index)
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.world = world
	player.kind = int(Archive.data.fish) if int(Archive.data.fish) in Archive.data.unlocked else 0
	add_child(player)
	player.global_position = Vector3(0, 0.2, 0)
	player.dried_out.connect(respawn)
	checkpoint = player.global_position
	checkpoint_reached = false
	if Campaign.LEVELS[index].puzzle == "bowl":
		player.enter_bowl()
	if index == 19:
		for kind in [1, 2, 3]:
			var fish := FishModel.new()
			fish.setup(kind)
			world.add_child(fish)
			companions.append(fish)


func show_title() -> void:
	get_tree().paused = false
	mode = "title"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	build_level(0)
	player.active = false
	player.global_position = Vector3(0, 0, -4)
	player.camera_rig.global_position = Vector3(0, 0, -4)
	player.camera_rig.rotation = Vector3(-0.15, 0.6, 0)
	player.model.scale = Vector3.ONE * 1.8
	ui.main_menu()


func start_level(index: int, continuing := false) -> void:
	get_tree().paused = false
	transitioning = false
	mode = "briefing"
	var spec: Dictionary = Campaign.LEVELS[index]
	var new_fish: int = spec.fish
	if not new_fish in Archive.data.unlocked:
		Archive.data.unlocked.append(new_fish)
		Archive.award("Reunited: " + Campaign.FISH[new_fish])
	build_level(index)
	player.set_fish(new_fish if not continuing else int(Archive.data.fish))
	if continuing and Archive.data.checkpoint.size() == 3:
		var cp: Array = Archive.data.checkpoint
		checkpoint = Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
		checkpoint_reached = checkpoint.distance_to(Vector3.ZERO) > 3
		player.respawn(checkpoint)
	Archive.data.started = true
	Archive.data.level = index
	Archive.data.highest = maxi(int(Archive.data.highest), index)
	save_checkpoint()
	player.active = false
	get_tree().paused = true
	ui.hud.show()
	ui.briefing(spec)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume_game() -> void:
	mode = "playing"
	ui.clear_menu()
	get_tree().paused = false
	player.active = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func pause_game() -> void:
	if mode != "playing":
		return
	mode = "paused"
	player.active = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.pause_menu()


func save_checkpoint() -> void:
	Archive.data.level = level
	Archive.data.checkpoint = [checkpoint.x, checkpoint.y, checkpoint.z]
	if not Archive.save_game():
		notify("Save unavailable: " + Archive.load_warning, 8)


func respawn() -> void:
	if world:
		world.reset_unsolved_mechanism()
	if player:
		player.respawn(checkpoint)
		notify("A fresh breath. Back at your safe current.", 3)
		Sound.play("splash")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_views") and not event.is_echo():
		diagnostics.toggle()
		return
	if event.is_action_pressed("pause_game"):
		if mode == "playing":
			pause_game()
		elif mode == "paused":
			resume_game()
	if mode != "playing":
		return
	if event.is_action_pressed("retry"):
		respawn()
	if event.is_action_pressed("switch_fish") and not player.in_bowl:
		var available: Array = Archive.data.unlocked
		var position: int = available.find(player.kind)
		player.set_fish(int(available[(position + 1) % available.size()]))
		Sound.play("bubble")


func _process(delta: float) -> void:
	elapsed += delta
	if mode == "title" and player:
		player.model.rotation.y = sin(elapsed * 0.3) * 0.4
		player.model.speed = 0.4
	if mode != "playing":
		return
	if notice_time > 0:
		notice_time -= delta
	else:
		notice = ""
	for i in companions.size():
		var fish := companions[i]
		fish.global_position = fish.global_position.lerp(
			(
				player.global_position
				+ Vector3((i - 1) * 1.8, sin(elapsed + i) * 0.3, 2.5 + abs(i - 1))
			),
			delta * 2
		)
		fish.rotation = player.model.rotation
		fish.speed = player.velocity.length()
	world.update_underwater(player.camera.global_position, delta)
	ui.update_hud(player, world, notice)


func _physics_process(_delta: float) -> void:
	if mode != "playing" or transitioning:
		return
	var at := player.global_position
	if not checkpoint_reached and at.distance_to(world.checkpoint) < 2.5:
		checkpoint_reached = true
		checkpoint = world.checkpoint
		save_checkpoint()
		notify("Safe current · checkpoint saved", 4)
		Sound.play("complete", 1.3)
	for item in world.pearls.duplicate():
		if is_instance_valid(item) and at.distance_to(item.global_position) < 1.2:
			Archive.data.pearls.append(item.get_meta("id"))
			world.pearls.erase(item)
			item.queue_free()
			Sound.play("pearl")
			Archive.award("First memory")
			if world.pearls.is_empty():
				Archive.award("Leave no pearl behind")
			save_checkpoint()
	if at.distance_to(world.goal) < 2.7:
		if world.solved and world.in_water(at) and not player.in_bowl:
			complete_level()
		elif not world.solved:
			notify("The sluice is closed. Follow the amber mechanism marker.", 2)
		else:
			notify("Land in the water inside the amber ring to continue.", 2)


func complete_level() -> void:
	transitioning = true
	if not level in Archive.data.completed:
		Archive.data.completed.append(level)
	Sound.play("complete")
	if level == 19:
		Archive.award("No walls at all")
		Archive.data.checkpoint = []
		Archive.save_game()
		mode = "ending"
		player.active = false
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ui.ending()
	else:
		Archive.data.checkpoint = []
		start_level.call_deferred(level + 1)


func notify(message: String, seconds := 3.0) -> void:
	notice = message
	notice_time = seconds


func quit_game() -> void:
	if mode == "quitting":
		return
	if mode in ["playing", "paused"]:
		save_checkpoint()
	mode = "quitting"
	get_tree().paused = false
	if player:
		player.active = false
	Sound.stop_all()
	await get_tree().create_timer(0.6).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
