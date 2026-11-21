extends SceneTree


## Launch the real main scene and activate its actual Quit button.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	for candidate in app.ui.overlay.find_children("*", "Button", true, false):
		if candidate.text == "Quit":
			candidate.pressed.emit()
			print("PASS Actual title Quit button invokes graceful shutdown")
			await create_timer(2.0).timeout
			push_error("Quit button did not close the game within two seconds")
			quit(1)
			return
	push_error("Title screen has no Quit button")
	quit(1)
