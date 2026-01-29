extends PanelContainer


@onready var container = $MarginContainer/VBoxContainer/VBoxContainer
@onready var create_button = $MarginContainer/VBoxContainer/HBoxContainer/CreateButton

var transmission_element = preload("res://scenes/GUI/TransmissionElement.tscn")

# Reference to Solar_System's transmission_registry
var transmission_registry: TransmissionRegistry = null

# Reference to TransmissionCreator
var transmission_creator = null


func _ready():
	print("TransmissionManager _ready() called")

	# Connect create button
	create_button.pressed.connect(_on_create_button_pressed)

	# Defer initialization to ensure Solar_System is ready
	call_deferred("_initialize")


func _initialize():
	# Find Solar_System and get transmission_registry
	var solar_system = get_tree().root.get_node("Solar_system")
	if solar_system:
		transmission_registry = solar_system.transmission_registry
		print("Found transmission_registry: ", transmission_registry)

		if transmission_registry:
			# Connect to registry signals
			transmission_registry.transmission_registered.connect(_on_transmission_registered)
			transmission_registry.transmission_deregistered.connect(_on_transmission_deregistered)
			print("Connected to transmission_registry signals")
		else:
			push_error("TransmissionManager: transmission_registry is null!")
			return
	else:
		push_error("TransmissionManager: Could not find Solar_system node!")
		return

	# Find TransmissionCreator in GUI
	var gui = get_parent()
	if gui:
		transmission_creator = gui.get_node_or_null("TransmissionCreator")
		if transmission_creator:
			print("Found TransmissionCreator")
			# Connect to creator signals
			transmission_creator.transmission_created.connect(_on_transmission_created)
			transmission_creator.creation_cancelled.connect(_on_creation_cancelled)
		else:
			push_error("TransmissionManager: Could not find TransmissionCreator!")

	# Populate with existing transmissions
	refresh_transmissions()


## Populate the container with all registered transmissions
func refresh_transmissions():
	# Clear existing elements (except the label)
	for child in container.get_children():
		if child.name != "Label":
			child.queue_free()

	if not transmission_registry:
		print("No transmission_registry available")
		return

	# Get all transmissions
	var transmissions = transmission_registry.get_transmissions()
	print("Found ", transmissions.size(), " transmissions in registry")

	# Create an element for each transmission
	for trans_id in transmissions:
		var trans = transmissions[trans_id]
		var element = transmission_element.instantiate()
		container.add_child(element)
		element.set_transmission(trans)
		print("Added TransmissionElement for: ", trans_id)


## Callback when a new transmission is registered
func _on_transmission_registered(transmission: Transmission):
	print("TransmissionManager: New transmission registered: ", transmission.id)
	# Add a new element for this transmission
	var element = transmission_element.instantiate()
	container.add_child(element)
	element.set_transmission(transmission)


## Callback when a transmission is deregistered
func _on_transmission_deregistered(transmission_id: String):
	print("TransmissionManager: Transmission deregistered: ", transmission_id)
	## Find and remove the element for this transmission
	#for child in container.get_children():
		#if child is TransmissionElement and child.transmission and child.transmission.id == transmission_id:
			#child.queue_free()
			#break


## Callback when create button is pressed
func _on_create_button_pressed():
	if transmission_creator:
		transmission_creator.show_creator()
	else:
		push_error("TransmissionCreator not found!")


## Callback when transmission is created
func _on_transmission_created(transmission: Transmission):
	print("TransmissionManager: Transmission created from creator")
	# The registry signal will handle adding it to the list


## Callback when creation is cancelled
func _on_creation_cancelled():
	print("TransmissionManager: Creation cancelled")
