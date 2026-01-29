extends PanelContainer


@onready var path_name_edit = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer/LineEdit
@onready var save_button = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer2/SaveButton
@onready var cancel_button = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer2/CancelButton
@onready var confirm_dialog = $ConfirmationDialog


func _ready():
	visible = false

	InputManager.save_new_scenario.connect(show_node)

	save_button.pressed.connect(_on_save_button_pressed)
	cancel_button.pressed.connect(hide_node)
	confirm_dialog.confirmed.connect(_on_overwrite_confirmed)



## Show the creator with default values
func show_node():
	print("Save File Control node Active")
	visible = true
	_clear_fields()


## Hide the creator
func hide_node():
	visible = false
	_clear_fields()



func _clear_fields():
	path_name_edit.text = ""



func _on_save_button_pressed():
	var path_name = path_name_edit.text

	# Validate filename is not empty
	if path_name.strip_edges().is_empty():
		print("Error: File name cannot be empty")
		return

	# Check if file already exists
	if _file_exists(path_name):
		print("Warning: File '" + path_name + ".json' already exists!")
		confirm_dialog.dialog_text = "File '" + path_name + ".json' already exists. Overwrite?"
		confirm_dialog.popup_centered()
		return

	# File doesn't exist, save directly
	_save_file(path_name)


## Callback when user confirms overwriting existing file
func _on_overwrite_confirmed():
	var path_name = path_name_edit.text
	_save_file(path_name)


## Perform the actual save operation
func _save_file(path_name: String):
	var solar_system = get_tree().root.get_node("Solar_system")
	var root_body = solar_system.root_body

	ExportManager.save_scenario(root_body, path_name)
	hide_node()


## Check if a file with the given name already exists in the saves directory
func _file_exists(file_name: String) -> bool:
	var path = "res://saves/" + file_name + ".json"
	return FileAccess.file_exists(path)
