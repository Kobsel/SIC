extends PanelContainer

# Acts nterface between GUI and SimulationConfig


@onready var time_field = $MarginContainer/VBoxContainer/HBoxContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer3/LineEdit
@onready var time_scale_field = $MarginContainer/VBoxContainer/HBoxContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer/LineEdit
@onready var movement_speed_field = $MarginContainer/VBoxContainer/HBoxContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer2/LineEdit
@onready var pause_button = $MarginContainer/VBoxContainer/HBoxContainer/Button
@onready var solar_system

signal pause()

func _ready():
	
	solar_system = get_tree().root.get_node("Solar_system")
	solar_system.time_update.connect(_on_time_update_occured)
	
	
	# Populate fields with default values
	time_scale_field.text = str(SimulationConfig.time_scale)
	movement_speed_field.text = str(SimulationConfig.distance_scale)
	movement_speed_field.text = '0'
	
	# Connect signals
	time_scale_field.text_changed.connect(_on_time_scale_changed)
	movement_speed_field.text_changed.connect(_on_movement_speed_changed)
	time_field.text_changed.connect(_on_time_text_changed)#
	pause_button.pressed.connect(_on_pause_button_pressed)

	# Update button state when pause is toggled via keyboard (P key)
	InputManager.toggle_pause.connect(_on_pause_toggled_by_input)

func _on_time_scale_changed(new_time_scale_text: String) -> void:
	if new_time_scale_text.is_valid_float():
		var new_time_scale = float(new_time_scale_text)
		SimulationConfig.time_scale = new_time_scale

func _on_movement_speed_changed(new_movement_speed_text: String) -> void:
	if new_movement_speed_text.is_valid_float():
		var new_movement_speed = float(new_movement_speed_text)
		SimulationConfig.camera_movement_speed = new_movement_speed

func _on_time_update_occured(time: float):
	time_field.text = _format_time_readable(time)

## Convert seconds to readable format: Y years D days H hours M minutes S seconds
func _format_time_readable(total_seconds: float) -> String:
	var seconds = int(total_seconds)

	# Time constants
	const SECONDS_PER_MINUTE = 60
	const SECONDS_PER_HOUR = 3600
	const SECONDS_PER_DAY = 86400
	const SECONDS_PER_YEAR = 31536000  # 365 days

	var years = seconds / SECONDS_PER_YEAR
	seconds = seconds % SECONDS_PER_YEAR

	var days = seconds / SECONDS_PER_DAY
	seconds = seconds % SECONDS_PER_DAY

	var hours = seconds / SECONDS_PER_HOUR
	seconds = seconds % SECONDS_PER_HOUR

	var minutes = seconds / SECONDS_PER_MINUTE
	seconds = seconds % SECONDS_PER_MINUTE

	# Build readable string
	var parts: Array[String] = []

	if years > 0:
		parts.append(str(years) + "y")
	if days > 0:
		parts.append(str(days) + "d")
	if hours > 0:
		parts.append(str(hours) + "h")
	if minutes > 0:
		parts.append(str(minutes) + "m")
	if seconds > 0 or parts.is_empty():  # Always show seconds if nothing else
		parts.append(str(seconds) + "s")

	return " ".join(parts)

func _on_time_text_changed(new_time_text: String) -> void:
	# Try to parse as readable time format first (e.g., "2y 30d 5h 10m 30s")
	var parsed_time = _parse_time_readable(new_time_text)
	if parsed_time >= 0:
		solar_system.time = parsed_time
	# Fall back to raw float if it's a valid number
	elif new_time_text.is_valid_float():
		var new_time = float(new_time_text)
		solar_system.time = new_time



## Parse readable time format back to seconds
## Accepts formats like: "2y 30d 5h 10m 30s" or "5h 30m" or "120" (raw seconds)
## Returns -1 if parsing fails
func _parse_time_readable(time_str: String) -> float:
	# Time constants
	const SECONDS_PER_MINUTE = 60
	const SECONDS_PER_HOUR = 3600
	const SECONDS_PER_DAY = 86400
	const SECONDS_PER_YEAR = 31536000  # 365 days

	var total_seconds: float = 0.0
	var current_number = ""

	# Process each character
	for i in range(time_str.length()):
		var c = time_str[i]

		# If it's a digit or decimal point, accumulate the number
		if c.is_valid_int() or c == ".":
			current_number += c
		# If it's a unit identifier (y, d, h, m, s)
		elif c in ["y", "d", "h", "m", "s"]:
			if current_number.is_valid_float():
				var value = float(current_number)
				match c:
					"y":
						total_seconds += value * SECONDS_PER_YEAR
					"d":
						total_seconds += value * SECONDS_PER_DAY
					"h":
						total_seconds += value * SECONDS_PER_HOUR
					"m":
						total_seconds += value * SECONDS_PER_MINUTE
					"s":
						total_seconds += value
				current_number = ""
			else:
				return -1  # Invalid format
		# Skip spaces
		elif c == " ":
			continue
		# Unknown character
		else:
			return -1  # Invalid format

	# If there's a trailing number without a unit, return -1 (invalid format)
	if current_number != "" and not current_number.is_valid_float():
		return -1

	return total_seconds

func _on_pause_button_pressed():
	solar_system._on_toggle_pause()
	_update_pause_button_state()

func _on_pause_toggled_by_input():
	# Defer update to next frame so solar_system.pause_simulation has already changed
	call_deferred("_update_pause_button_state")

func _update_pause_button_state():
	if solar_system.pause_simulation:
		# Paused state - red button
		pause_button.text = " Paused "
		var red_style = StyleBoxFlat.new()
		red_style.bg_color = Color(0.8, 0.1, 0.1, 1)  # Red color
		red_style.corner_radius_top_left = 7
		red_style.corner_radius_top_right = 7
		red_style.corner_radius_bottom_right = 7
		red_style.corner_radius_bottom_left = 7
		pause_button.add_theme_stylebox_override("normal", red_style)
		pause_button.add_theme_stylebox_override("hover", red_style)
		pause_button.add_theme_stylebox_override("pressed", red_style)
	else:
		# Running state - green button
		pause_button.text = "   Pause   "
		var green_style = StyleBoxFlat.new()
		green_style.bg_color = Color(0.134411, 0.718234, 0.278854, 1)  # Green color (from scene)
		green_style.corner_radius_top_left = 7
		green_style.corner_radius_top_right = 7
		green_style.corner_radius_bottom_right = 7
		green_style.corner_radius_bottom_left = 7
		pause_button.add_theme_stylebox_override("normal", green_style)

		var green_hover = StyleBoxFlat.new()
		green_hover.bg_color = Color(0.0227726, 0.711585, 0.453741, 1)  # Hover color (from scene)
		green_hover.corner_radius_top_left = 7
		green_hover.corner_radius_top_right = 7
		green_hover.corner_radius_bottom_right = 7
		green_hover.corner_radius_bottom_left = 7
		pause_button.add_theme_stylebox_override("hover", green_hover)

		var green_pressed = StyleBoxFlat.new()
		green_pressed.bg_color = Color(2.21401e-06, 0.824257, 0.467009, 1)  # Pressed color (from scene)
		green_pressed.corner_radius_top_left = 7
		green_pressed.corner_radius_top_right = 7
		green_pressed.corner_radius_bottom_right = 7
		green_pressed.corner_radius_bottom_left = 7
		pause_button.add_theme_stylebox_override("pressed", green_pressed)
