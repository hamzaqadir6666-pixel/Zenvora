extends Node
## Fixed-size voice pool. No per-splash allocation.
var voices: Array[AudioStreamPlayer] = []
var bank: Dictionary = {}
var cursor := 0
var music: AudioStreamPlayer
var ambience: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in [
		"click", "pearl", "splash", "bite", "bubble", "glass", "complete", "tide_song", "underwater"
	]:
		bank[id] = load("res://assets/audio/" + id + ".wav")
	for i in 12:
		var voice := AudioStreamPlayer.new()
		voice.bus = "Effects"
		add_child(voice)
		voices.append(voice)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.stream = bank.tide_song
	add_child(music)
	music.finished.connect(music.play)
	music.play()
	ambience = AudioStreamPlayer.new()
	ambience.bus = "Effects"
	ambience.stream = bank.underwater
	ambience.volume_db = -8
	add_child(ambience)
	ambience.finished.connect(ambience.play)
	ambience.play()


func play(id: String, pitch := 1.0) -> void:
	if not bank.has(id):
		return
	var voice := voices[cursor]
	cursor = (cursor + 1) % voices.size()
	voice.stream = bank[id]
	voice.pitch_scale = pitch
	voice.play()


func stop_all() -> void:
	for voice in voices:
		voice.stop()
		voice.stream = null
	music.stop()
	music.stream = null
	ambience.stop()
	ambience.stream = null
	bank.clear()
