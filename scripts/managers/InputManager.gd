extends Node

# InputManager - handles Key-Inputs by Users

signal toggle_transmission()
signal debug_pressed()
signal toggle_pause()
signal save_scenario()
signal save_new_scenario()
signal load_scenario()

func _process(_delta):
	if Input.is_action_just_pressed("debug"):
		debug_pressed.emit()

	if Input.is_action_just_pressed("transmit"):
		toggle_transmission.emit()

	if Input.is_action_just_pressed("toggle_pause"):
		toggle_pause.emit()

	# Check Save_new_scenario first (Shift+Ctrl+S)
	# This must come before save_scenario to prevent both from triggering
	if Input.is_action_just_pressed("Save_new_scenario"):
		save_new_scenario.emit()
		get_viewport().set_input_as_handled()
		return

	# Only check save_scenario if Save_new_scenario wasn't pressed
	if Input.is_action_just_pressed("save_scenario"):
		save_scenario.emit()
		get_viewport().set_input_as_handled()

	# Check for load scenario action (Ctrl+O for Open)
	if Input.is_action_just_pressed("load_scenario"):
		load_scenario.emit()
		get_viewport().set_input_as_handled()
