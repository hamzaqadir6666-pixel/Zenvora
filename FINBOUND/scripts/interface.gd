class_name FinboundInterface
extends CanvasLayer
const Campaign = preload("res://scripts/campaign.gd")
const INK := Color("eaf1df")
const MUTED := Color("9db9bb")
const GOLD := Color("eac58b")
var root: Control
var overlay: Control
var hud: Control
var heading: Label
var objective: Label
var status: Label
var hint: Label
var air: ProgressBar
var tint: ColorRect
var game: Node


func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	tint = ColorRect.new()
	tint.color = Color(0.02, 0.28, 0.34, 0.09)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tint)
	build_hud()


func style(background: Color, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box


func text(value: String, size: int, color: Color, parent: Node) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func button(value: String, callback: Callable, parent: Node, primary := false) -> Button:
	var b := Button.new()
	b.text = value
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(280, 48)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color("183942") if primary else INK)
	b.add_theme_stylebox_override(
		"normal",
		style(GOLD if primary else Color(0.09, 0.2, 0.24, 0.86), Color(0.65, 0.8, 0.8, 0.14))
	)
	b.add_theme_stylebox_override("hover", style(Color("507777"), GOLD))
	b.add_theme_stylebox_override("focus", style(Color("395e64"), GOLD))
	b.pressed.connect(
		func():
			Sound.play("click")
			callback.call()
	)
	parent.add_child(b)
	return b


func build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var top := VBoxContainer.new()
	top.position = Vector2(36, 30)
	top.add_theme_constant_override("separation", 6)
	hud.add_child(top)
	heading = text("", 16, GOLD, top)
	objective = text("", 24, INK, top)
	objective.custom_minimum_size.x = 850
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.size.x = 900
	status = text("", 16, MUTED, top)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position = Vector2(36, -148)
	bottom.size = Vector2(650, 120)
	hud.add_child(bottom)
	hint = text("", 19, GOLD, bottom)
	text("WASD / left stick · swim     Space / A · rise     Ctrl / B · dive", 15, INK, bottom)
	text(
		"Shift / RT · boost     E / X · ability     Tab / Y · switch     Esc / Start · pause",
		15,
		MUTED,
		bottom
	)
	air = ProgressBar.new()
	air.max_value = 18
	air.show_percentage = false
	air.custom_minimum_size = Vector2(280, 8)
	bottom.add_child(air)
	var pause := button("Ⅱ  Pause", func(): game.pause_game(), hud)
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.position = Vector2(-180, 32)
	pause.custom_minimum_size = Vector2(145, 42)
	hud.hide()


func clear_menu() -> void:
	if overlay:
		root.remove_child(overlay)
		overlay.queue_free()
		overlay = null


func panel(title: String, subtitle: String) -> VBoxContainer:
	clear_menu()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.075, 0.10, 0.88)
	overlay.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + edge, 64)
	for edge in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 38)
	overlay.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)
	text("F I N B O U N D     /     A LITTLE WAY HOME", 14, GOLD, layout)
	text(title, 42, INK, layout)
	var sub := text(subtitle, 18, MUTED, layout)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return content


func main_menu() -> void:
	hud.hide()
	var box := panel(
		"Small fish.\nEndless possibilities.",
		"Four unlikely friends. Six changing worlds. One ocean worth finding."
	)
	var play := button(
		"Continue your journey  →" if Archive.data.started else "Begin the journey  →",
		func(): game.start_level(int(Archive.data.level), true),
		box,
		true
	)
	play.grab_focus()
	button("New game", confirm_new, box)
	button("Chapter selection", level_selection, box)
	button("Meet the shoal", collection, box)
	button("Settings", func(): settings(false), box)
	button("Credits & licenses", credits, box)
	button("Quit", func(): game.quit_game(), box)
	text("A current, not a corridor. Explore, experiment, and take your time.", 16, MUTED, box)


func confirm_new() -> void:
	var box := panel(
		"A fresh current", "Starting again replaces campaign progress. Your settings are kept."
	)
	(
		button(
			"Start new adventure",
			func():
				Archive.reset()
				Archive.save_game()
				game.start_level(0),
			box,
			true
		)
		. grab_focus()
	)
	button("Keep my journey", main_menu, box)


func pause_menu() -> void:
	var box := panel("Catch your breath", Campaign.LEVELS[game.level].name)
	button("Back to the water", func(): game.resume_game(), box, true).grab_focus()
	button(
		"Return to checkpoint",
		func():
			game.respawn()
			game.resume_game(),
		box
	)
	button("Settings", func(): settings(true), box)
	button(
		"Save & return to title",
		func():
			game.save_checkpoint()
			game.show_title(),
		box
	)


func briefing(spec: Dictionary) -> void:
	var box := panel(
		Campaign.WORLDS[spec.world] + " / " + str(game.level + 1).pad_zeros(2), spec.name
	)
	var story := text(spec.story, 28, INK, box)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text("YOUR NEXT CURRENT", 14, GOLD, box)
	var mission := text(spec.objective, 21, INK, box)
	mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text("Optional: find every amber pearl. A green ring saves your checkpoint.", 17, MUTED, box)
	button("Into the water  →", func(): game.resume_game(), box, true).grab_focus()


func level_selection() -> void:
	var box := panel(
		"The journey so far",
		"Complete chapters to open new routes. Collected pearls stay collected."
	)
	for i in Campaign.LEVELS.size():
		var n: int = i
		var title := (
			"%02d  /  %s  ·  %s"
			% [i + 1, Campaign.WORLDS[Campaign.LEVELS[i].world], Campaign.LEVELS[i].name]
		)
		var b := button(title, func(): game.start_level(n), box)
		b.disabled = i > int(Archive.data.highest)
	button("Back", main_menu, box).grab_focus()


func collection() -> void:
	var box := panel("The shoal", "Different strengths. The same impossible dream.")
	var descriptions := [
		"A brave little goldfish. Quick turns, strong leaps, and an incurable sense of hope.",
		"A pufferfish with a big heart. Inflate to roll, bounce, and push heavy floats.",
		"A piranha who solves problems with his mouth. Bite ropes and open the way.",
		"A flying fish with an uncertain relationship to gravity. Launch and hold E to glide."
	]
	for i in 4:
		text(
			(
				Campaign.FISH[i]
				+ ("  /  REUNITED" if i in Archive.data.unlocked else "  /  STILL OUT THERE")
			),
			24,
			GOLD,
			box
		)
		text(descriptions[i], 18, INK, box).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text(
		(
			"MEMORIES  /  "
			+ str(Archive.data.pearls.size())
			+ " pearls    ·    "
			+ str(Archive.data.completed.size())
			+ " chapters"
		),
		19,
		MUTED,
		box
	)
	text("ACHIEVEMENTS  /  " + ", ".join(Archive.data.achievements), 17, MUTED, box)
	button("Back", main_menu, box).grab_focus()


func settings(from_pause: bool) -> void:
	var box := panel(
		"Make yourself at home",
		"Changes apply immediately. Renderer changes take effect on next launch."
	)
	choice(box, "Graphics quality", "quality", ["Low", "Medium", "High", "Ultra"])
	choice(box, "Resolution", "resolution", ["1280 × 720", "1440 × 900", "1920 × 1080"])
	choice(box, "Renderer", "renderer", ["Compatibility · broad support", "Forward+ · Vulkan"])
	for pair in [
		["Fullscreen", "fullscreen"],
		["Shadows", "shadows"],
		["Anti-aliasing", "aa"],
		["Invert camera Y · mouse & controller", "invert_y"]
	]:
		var key: String = pair[1]
		var check := CheckButton.new()
		check.text = pair[0]
		check.button_pressed = bool(Archive.settings[key])
		check.toggled.connect(
			func(value: bool):
				Archive.settings[key] = value
				apply()
		)
		box.add_child(check)
	for pair in [
		["Master volume", "volume"],
		["Music volume", "music"],
		["Camera sensitivity · mouse & controller", "sensitivity"]
	]:
		var key: String = pair[1]
		text(pair[0], 17, INK, box)
		var slider := HSlider.new()
		slider.min_value = 0.05 if key == "sensitivity" else 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(Archive.settings[key])
		slider.custom_minimum_size = Vector2(350, 30)
		slider.value_changed.connect(
			func(value: float):
				Archive.settings[key] = value
				apply()
		)
		box.add_child(slider)
	text("Controller: left stick swim · right stick look · A rise · B dive · X ability · Y fish · RT boost · Start pause", 16, MUTED, box).autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)
	(
		button(
			"Done",
			func():
				if from_pause:
					pause_menu()
				else:
					main_menu(),
			box,
			true
		)
		. grab_focus()
	)


func choice(parent: Node, title: String, key: String, options: Array) -> void:
	text(title, 17, INK, parent)
	var option := OptionButton.new()
	for value in options:
		option.add_item(value)
	option.selected = int(Archive.settings[key])
	option.item_selected.connect(
		func(value: int):
			Archive.settings[key] = value
			apply()
	)
	parent.add_child(option)


func apply() -> void:
	Archive.apply_settings()
	Archive.save_game()
	if game.world:
		for node in game.world.get_children():
			if node is DirectionalLight3D:
				node.shadow_enabled = Archive.settings.shadows and int(Archive.settings.quality) > 0
	ProjectSettings.set_setting(
		"rendering/renderer/rendering_method",
		"forward_plus" if int(Archive.settings.renderer) == 1 else "gl_compatibility"
	)
	ProjectSettings.save_custom("user://renderer.cfg")


func credits() -> void:
	var box := panel(
		"Made for the current",
		"Original world, characters, geometry, music and sound design for FINBOUND."
	)
	text("ENVIRONMENT ART  /  Kenney · CC0", 25, GOLD, box)
	text("Nature, furniture, city and vehicle models. Source and license evidence: ASSET_CREDITS.md.", 18, INK, box).autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)
	text("ENGINE  /  Godot Engine · MIT", 25, GOLD, box)
	text("See documentation/ENGINE_LICENSE.txt and THIRD_PARTY_NOTICES.md.", 18, MUTED, box)
	text("This development edition is not a finished commercial release. See DEVELOPMENT_PROGRESS.md for tested scope and remaining work.", 18, MUTED, box).autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)
	button("Back", main_menu, box, true).grab_focus()


func ending() -> void:
	var box := panel("No walls at all.", "GOLDIE  ·  PUFF  ·  RAZOR  ·  SKIP")
	var line := text(
		"The ocean did not know their names.\nIt made room for them anyway.", 32, INK, box
	)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text(
		"JOURNEY COMPLETE  /  " + str(Archive.data.pearls.size()) + " memories brought home",
		20,
		GOLD,
		box
	)
	button("Explore the chapters", level_selection, box, true).grab_focus()
	button("Return to title", func(): game.show_title(), box)


func update_hud(player: FinboundPlayer, world: FinboundWorld, notice: String) -> void:
	if not player:
		return
	var spec: Dictionary = Campaign.LEVELS[game.level]
	heading.text = "%s     /     %02d OF 20" % [Campaign.WORLDS[spec.world], game.level + 1]
	objective.text = (
		"Sluice open. Follow the amber ring to the next tide."
		if spec.puzzle in ["bite", "push"] and world.solved
		else spec.objective
	)
	status.text = (
		"%s    ·    %d pearls    ·    %d / 20 chapters    ·    %s"
		% [
			Campaign.FISH[player.kind],
			Archive.data.pearls.size(),
			Archive.data.completed.size(),
			"Route open" if world.solved else "Sluice closed"
		]
	)
	hint.text = (
		notice
		if not notice.is_empty()
		else ("E · leave bowl beside water" if player.in_bowl else Campaign.ABILITIES[player.kind])
	)
	air.value = player.oxygen
	air.visible = not player.wet and not player.in_bowl
	tint.color = Color(
		0.02, 0.28, 0.34, 0.10 if world.in_water(player.camera.global_position) else 0.0
	)
