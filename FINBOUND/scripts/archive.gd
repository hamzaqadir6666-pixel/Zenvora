extends Node
## Versioned, validated save envelope; temp-write and last-good backup.
var file_name := "finbound"
var save_path: String:
	get:
		return "user://" + file_name + ".json"
const DEFAULT_SETTINGS := {
	"quality": 2,
	"fullscreen": false,
	"resolution": 1,
	"volume": 0.8,
	"music": 0.65,
	"sensitivity": 0.65,
	"invert_y": false,
	"shadows": true,
	"aa": true,
	"renderer": 1
}
var data: Dictionary = {}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var load_warning := ""


func _ready() -> void:
	var test_profile := OS.get_environment("FINBOUND_TEST_PROFILE")
	if not test_profile.is_empty():
		file_name = "finbound_qa_" + test_profile.sha256_text().left(12)
	AudioServer.set_bus_layout(preload("res://resources/default_bus_layout.tres"))
	reset()
	load_game()
	apply_settings()


func reset() -> void:
	data = {
		"version": 1,
		"level": 0,
		"highest": 0,
		"completed": [],
		"pearls": [],
		"unlocked": [0],
		"fish": 0,
		"checkpoint": [],
		"achievements": [],
		"started": false
	}


func load_game() -> bool:
	for file in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(file):
			continue
		var parsed = read_json(file)
		if not parsed is Dictionary or parsed.get("version", 0) != 1:
			load_warning = "Unreadable save. Checking backup."
			continue
		if not valid_progress(parsed):
			continue
		data.merge(parsed, true)
		data.level = clampi(int(data.level), 0, 19)
		data.highest = clampi(int(data.get("highest", 0)), 0, 19)
		data.fish = clampi(int(data.fish), 0, 3)
		for key in ["completed", "unlocked"]:
			var normalized: Array = []
			for entry in data[key]:
				if not int(entry) in normalized:
					normalized.append(int(entry))
			data[key] = normalized
		if parsed.get("settings") is Dictionary:
			merge_settings(parsed.settings)
		if not int(data.fish) in data.unlocked:
			data.fish = 0
		return true
	return false


func save_game() -> bool:
	data.settings = settings
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		load_warning = "Could not write save: " + str(FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	file.close()
	var directory := DirAccess.open("user://")
	if directory.file_exists(file_name + ".json"):
		var previous = read_json(save_path)
		if previous is Dictionary and valid_progress(previous):
			directory.copy(save_path, save_path + ".bak")
	var error := directory.rename(file_name + ".json.tmp", file_name + ".json")
	return error == OK


func award(id: String) -> void:
	if not id in data.achievements:
		data.achievements.append(id)


func apply_settings() -> void:
	AudioServer.set_bus_mute(0, float(settings.volume) <= 0)
	AudioServer.set_bus_mute(1, float(settings.music) <= 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(float(settings.volume), 0.001, 1.0)))
	AudioServer.set_bus_volume_db(1, linear_to_db(clampf(float(settings.music), 0.001, 1.0)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if settings.fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED
			)
		)
		var sizes := [Vector2i(1280, 720), Vector2i(1440, 900), Vector2i(1920, 1080)]
		if not settings.fullscreen:
			DisplayServer.window_set_size(sizes[clampi(int(settings.resolution), 0, 2)])
	var viewport := get_viewport()
	var quality := clampi(int(settings.quality), 0, 3)
	viewport.msaa_3d = (
		(Viewport.MSAA_4X if quality == 3 else Viewport.MSAA_2X)
		if settings.aa and quality > 0
		else Viewport.MSAA_DISABLED
	)
	viewport.positional_shadow_atlas_size = [512, 1024, 2048, 4096][quality]
	viewport.mesh_lod_threshold = [4.0, 2.0, 1.0, 0.5][quality]
	RenderingServer.directional_shadow_atlas_set_size([512, 1024, 2048, 4096][quality], true)
	viewport.scaling_3d_scale = [0.65, 0.85, 1.0, 1.0][clampi(int(settings.quality), 0, 3)]


func number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func valid_progress(value: Dictionary) -> bool:
	for key in ["level", "highest", "fish"]:
		if not number(value.get(key)):
			return false
	if not value.get("started") is bool:
		return false
	for key in ["completed", "pearls", "unlocked", "checkpoint", "achievements"]:
		if not value.get(key) is Array or value[key].size() > 1000:
			return false
	for entry in value.completed:
		if not number(entry) or entry < 0 or entry > 19:
			return false
	var has_goldie := false
	for entry in value.unlocked:
		if not number(entry) or entry < 0 or entry > 3:
			return false
		if int(entry) == 0:
			has_goldie = true
	if not has_goldie:
		return false
	if value.checkpoint.size() not in [0, 3]:
		return false
	for entry in value.checkpoint:
		if not number(entry) or absf(float(entry)) > 1000:
			return false
	for key in ["pearls", "achievements"]:
		for entry in value[key]:
			if not entry is String or entry.length() > 100:
				return false
	return true


func merge_settings(value: Dictionary) -> void:
	for key in DEFAULT_SETTINGS:
		if not value.has(key):
			continue
		if DEFAULT_SETTINGS[key] is bool:
			if value[key] is bool:
				settings[key] = value[key]
		elif number(value[key]):
			if key in ["quality", "resolution", "renderer"]:
				settings[key] = clampi(
					int(value[key]), 0, 3 if key == "quality" else (2 if key == "resolution" else 1)
				)
			else:
				settings[key] = clampf(
					float(value[key]), 0.05 if key == "sensitivity" else 0.0, 1.0
				)


func read_json(path: String) -> Variant:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return parser.data
