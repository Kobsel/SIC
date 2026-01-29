extends PanelContainer


@onready var list = $MarginContainer/VBoxContainer/VBoxContainer/ItemList
@onready var cancel_button = $MarginContainer/VBoxContainer/VBoxContainer/Button


func _ready():
	visible = false
	populate_list()

	# Connect signals
	InputManager.load_scenario.connect(show_panel)
	cancel_button.pressed.connect(hide_panel)
	list.item_selected.connect(_on_item_selected)
	


## Show the load scene panel
func show_panel():
	visible = true
	populate_list() 


## Hide the load scene panel
func hide_panel():
	visible = false


## Callback when an item in the list is selected
func _on_item_selected(index: int):
	# Get the display name from the ItemList
	var display_name = list.get_item_text(index)

	# Construct full file path
	var file_path = "res://saves/" + display_name + ".json"

	print("Selected file: " + file_path)

	# Get solar system and call its load_scenario function
	var solar_system = get_tree().root.get_node("Solar_system")
	solar_system.load_scenario(file_path)

	hide_panel()


## Populate ItemList with existing jsons is the save directory
func populate_list():
	# Clear existing items
	list.clear()

	# Get all JSON files from saves directory
	var save_files = _get_save_files()

	# Add each file to the ItemList (without .json extension)
	for file_name in save_files:
		# Remove .json extension for display
		var display_name = file_name.get_basename()
		list.add_item(display_name)

	print("Loaded " + str(save_files.size()) + " save files")


## Get all JSON files from the saves directory
func _get_save_files() -> Array[String]:
	var files: Array[String] = []
	var dir_path = "res://saves/"

	# Open the directory
	var dir = DirAccess.open(dir_path)
	if not dir:
		push_error("Failed to open saves directory: " + dir_path)
		return files

	# Start listing directory contents
	dir.list_dir_begin()
	var file_name = dir.get_next()

	# Iterate through all files
	while file_name != "":
		# Check if it's a file (not a directory) and has .json extension
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			files.append(file_name)

		file_name = dir.get_next()

	dir.list_dir_end()

	# Sort alphabetically
	files.sort()

	return files
