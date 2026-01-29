extends PanelContainer

## TransmissionCreator - GUI for creating new transmissions

# UI References
@onready var id_input = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer/LineEdit
@onready var message_input = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer7/LineEdit
@onready var packet_amount_input = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer8/LineEdit
@onready var byte_rate_input = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer2/LineEdit
@onready var packet_size_input = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer3/LineEdit
@onready var from_dropdown = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer4/OptionButton
@onready var to_dropdown = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer5/OptionButton
@onready var create_button = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer6/CreateButton
@onready var cancel_button = $MarginContainer/VBoxContainer/MarginContainer/VBoxContainer/HBoxContainer6/DeleteButton


# Signal emitted when transmission is created
signal transmission_created(transmission: Transmission)
signal creation_cancelled()

func _ready():
	# Connect button signals
	create_button.pressed.connect(_on_create_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)

	# Start hidden
	hide()

func show_creator():
	show()
	# Clear previous inputs
	clear_inputs()
	# Populate dropdowns with current satellites
	populate_satellite_dropdowns()

func clear_inputs():
	id_input.text = ""
	byte_rate_input.text = ""
	packet_size_input.text = ""
	message_input.text = ""
	from_dropdown.clear()
	to_dropdown.clear()

## Populate both dropdowns with all satellites in the system
func populate_satellite_dropdowns():
	# Find the solar system
	var solar_system = get_tree().root.get_node("Solar_system")
	if not solar_system:
		push_error("Could not find Solar_system node")
		return

	# Get all satellites from the body registry
	var satellites = solar_system.body_registry.get_all_satellites()

	# Clear existing items
	from_dropdown.clear()
	to_dropdown.clear()

	# Add each satellite to both dropdowns
	for satellite in satellites:
		from_dropdown.add_item(satellite.name)
		to_dropdown.add_item(satellite.name)

	print("Populated dropdowns with ", satellites.size(), " satellites")

func _on_create_pressed():

	print("Called Create")

	var id = id_input.text.strip_edges()
	print("ID input: '", id, "'")
	if id.is_empty():
		print("ERROR: Transmission ID cannot be empty")
		return

	var data = message_input.text.strip_edges()

	var byte_rate = byte_rate_input.text.to_float()
	print("Byte rate input: ", byte_rate)
	if byte_rate <= 0:
		print("ERROR: Byte rate must be positive")
		return

	var packet_size = packet_size_input.text.to_int()
	print("Packet size input: ", packet_size)
	if packet_size <= 0:
		print("ERROR: Packet size must be positive")
		return

	# Get selected satellite names from dropdowns
	var from_index = from_dropdown.selected
	var to_index = to_dropdown.selected

	if from_index < 0 or to_index < 0:
		print("ERROR: Please select both source and destination satellites")
		return

	var from_name = from_dropdown.get_item_text(from_index)
	var to_name = to_dropdown.get_item_text(to_index)
	print("From: '", from_name, "', To: '", to_name, "'")

	# Find the solar system to get bodies
	print("Looking for Solar_system node...")
	var solar_system = get_tree().root.get_node("Solar_system")
	if not solar_system:
		print("ERROR: Could not find Solar_system node")
		return
	print("Found Solar_system")

	# Find source and destination bodies
	print("Looking for source body: ", from_name)
	var from_body = _find_body_by_name(solar_system, from_name)
	if not from_body:
		print("ERROR: Could not find source body: " + from_name)
		return
	print("Found source body: ", from_body.name)

	print("Looking for destination body: ", to_name)
	var to_body = _find_body_by_name(solar_system, to_name)
	if not to_body:
		print("ERROR: Could not find destination body: " + to_name)
		return
	print("Found destination body: ", to_body.name)

	# Create transmission
	var packet_manager = solar_system.packet_manager
	if not packet_manager:
		print("ERROR: Could not find packet_manager")
		return
	print("Found packet_manager")


	var transmission = Transmission.new(id, byte_rate, packet_size, from_body, to_body, data, packet_manager)
	transmission.byte_rate = byte_rate
	transmission.packet_size = packet_size

	# Add to scene tree
	var root_body = solar_system.root_body
	if root_body:
		root_body.add_child(transmission)
	else:
		push_error("Could not find root_body")
		return

	# Register with TransmissionRegistry
	if solar_system.transmission_registry:
		solar_system.transmission_registry.register(transmission)

		# Connect to transmission_terminated signal to deregister
		transmission.transmission_terminated.connect(func(trans_id):
			solar_system.transmission_registry.deregister(transmission)
		)
	else:
		push_error("Could not find transmission_registry")

	print("Created transmission: ", id, " from ", from_name, " to ", to_name)

	# Emit signal and hide
	transmission_created.emit(transmission)
	hide()
	clear_inputs()

func _on_cancel_pressed():
	creation_cancelled.emit()
	hide()
	clear_inputs()

## Helper function to find a celestial body by name
func _find_body_by_name(solar_system: Node, body_name: String) -> CelestialBody:
	# Use body_registry to find the body
	if solar_system.body_registry:
		var body = solar_system.body_registry.get_body(body_name)
		if body:
			return body

	# Fallback: search recursively through the scene tree
	return _search_body_recursive(solar_system.root_body, body_name)

## Recursive helper to search through all bodies
func _search_body_recursive(node: Node, body_name: String) -> CelestialBody:
	if node is CelestialBody and node.name.to_lower() == body_name.to_lower():
		return node

	for child in node.get_children():
		var result = _search_body_recursive(child, body_name)
		if result:
			return result

	return null

## Generate dummy data for transmission
func _generate_dummy_data(size: int) -> String:
	var data = ""
	for i in range(size):
		data += String.chr(65 + (i % 26))  # Generate A-Z pattern
	return data
