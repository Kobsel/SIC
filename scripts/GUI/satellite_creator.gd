extends PanelContainer

## SatelliteCreator - GUI for creating new satellites
##
## Creates new satellites with specified properties including ID

# UI References
@onready var name_field = $VBoxContainer/HBoxContainer/LineEdit
@onready var id_field = $VBoxContainer/HBoxContainer4/LineEdit
@onready var mass_field = $VBoxContainer/HBoxContainer2/LineEdit
@onready var radius_field = $VBoxContainer/HBoxContainer3/LineEdit
@onready var semi_major_axis_field = $VBoxContainer/VBoxContainer/HBoxContainer3/LineEdit
@onready var eccentricity_field = $VBoxContainer/VBoxContainer/HBoxContainer4/LineEdit
@onready var inclination_field = $VBoxContainer/VBoxContainer/HBoxContainer5/LineEdit
@onready var arg_periapsis_field = $VBoxContainer/VBoxContainer/HBoxContainer6/LineEdit
@onready var lon_ascending_node_field = $VBoxContainer/VBoxContainer/HBoxContainer7/LineEdit
@onready var mesh_color_picker = $VBoxContainer/ColorContainer/MeshColor/ColorPickerButton
@onready var orbit_color_picker = $VBoxContainer/ColorContainer/OrbitColor/ColorPickerButton
@onready var create_button = $VBoxContainer/ButtonContainer/CreateButton
@onready var cancel_button = $VBoxContainer/ButtonContainer/CancelButton
@onready var confirm_dialog = $ConfirmationDialog

# Scene references
var satellite_scene = preload("res://scenes/Satellite.tscn")

var body_registry: BodyRegistry

# Signals
signal satellite_created(satellite: Satellite)
signal register_satellite_requested(satellite: Satellite)


func _ready():
	# Initially hidden
	visible = false

	# Get body_registry from Solar_System
	var solar_system = get_tree().root.get_node_or_null("Solar_system")
	if solar_system:
		body_registry = solar_system.body_registry

	# Connect button signals
	create_button.pressed.connect(_on_create_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)
	confirm_dialog.confirmed.connect(hide_creator)
	
	


## Show the creator with default values
func show_creator():
	visible = true
	_clear_fields()


## Hide the creator
func hide_creator():
	visible = false
	_clear_fields()


## Clear all input fields
func _clear_fields():
	name_field.text = "New Satellite"
	id_field.text = "0000"
	mass_field.text = "4000.0"
	radius_field.text = "10.0"
	semi_major_axis_field.text = "7000.0"
	eccentricity_field.text = "0.0"
	inclination_field.text = "0.0"
	arg_periapsis_field.text = "0.0"
	lon_ascending_node_field.text = "0.0"

	# Set default colors
	mesh_color_picker.color = Color.GREEN
	orbit_color_picker.color = Color.CYAN


## Create the satellite with the specified parameters
func create_satellite():
	# Get metadata about parent body
	var parent_body = get_meta("parent_body", null)

	if not parent_body:
		push_error("SatelliteCreator: No parent body specified!")
		return

	# Validate inputs
	if not _validate_inputs():
		print("SatelliteCreator: Invalid inputs!")
		return

	# Get values from fields
	var sat_name = name_field.text
	var sat_id = id_field.text
	var mass = float(mass_field.text)
	var radius = float(radius_field.text)
	var semi_major_axis = float(semi_major_axis_field.text)
	var eccentricity = float(eccentricity_field.text)
	var inclination = float(inclination_field.text)
	var arg_periapsis = float(arg_periapsis_field.text)
	var lon_ascending_node = float(lon_ascending_node_field.text)

	# Create the new satellite
	var satellite = satellite_scene.instantiate() as Satellite

	# Set basic properties
	satellite.name = sat_name
	satellite.id = sat_id
	satellite.mass = SimulationConfig.scale_mass(mass)
	satellite.radius = SimulationConfig.scale_radius(radius)
	satellite.color = mesh_color_picker.color

	# Create orbit
	satellite.orbit = Orbit.new(
		SimulationConfig.scale_distance(semi_major_axis),
		eccentricity,
		inclination,
		arg_periapsis,
		lon_ascending_node,
		64,
		orbit_color_picker.color
	)

	# Ensure body_registry is available
	if not body_registry:
		push_error("SatelliteCreator: body_registry is not available!")
		satellite.queue_free()
		return

	if(body_registry.register(satellite)):
		# Add to parent body
		parent_body.add_satellite(satellite)
		print("SatelliteCreator: Created satellite '" + sat_name + "' (ID: " + sat_id + ") orbiting " + parent_body.name)
		# Emit signal
		satellite_created.emit(satellite)
		# Refresh the planet editor
		var planet_editor = get_parent().get_parent()
		if planet_editor and planet_editor.has_method("_populate_orbiters"):
			planet_editor._populate_orbiters()

		# Hide the creator
		hide_creator()
	else:
		confirm_dialog.dialog_text = "Satellite with ID: [" + sat_id + "] already exists"
		confirm_dialog.popup_centered()

## Validate all input fields
func _validate_inputs() -> bool:
	# Check name is not empty
	if name_field.text.strip_edges().is_empty():
		print("SatelliteCreator: Name cannot be empty")
		return false

	# Check ID is not empty
	if id_field.text.strip_edges().is_empty():
		print("SatelliteCreator: ID cannot be empty")
		return false

	# Check all numeric fields are valid
	if not mass_field.text.is_valid_float():
		print("SatelliteCreator: Invalid mass value")
		return false

	if not radius_field.text.is_valid_float():
		print("SatelliteCreator: Invalid radius value")
		return false

	if not semi_major_axis_field.text.is_valid_float():
		print("SatelliteCreator: Invalid semi-major axis value")
		return false

	if not eccentricity_field.text.is_valid_float():
		print("SatelliteCreator: Invalid eccentricity value")
		return false

	if not inclination_field.text.is_valid_float():
		print("SatelliteCreator: Invalid inclination value")
		return false

	if not arg_periapsis_field.text.is_valid_float():
		print("SatelliteCreator: Invalid argument of periapsis value")
		return false

	if not lon_ascending_node_field.text.is_valid_float():
		print("SatelliteCreator: Invalid longitude of ascending node value")
		return false

	# Check positive values
	if float(mass_field.text) <= 0:
		print("SatelliteCreator: Mass must be positive")
		return false

	if float(radius_field.text) <= 0:
		print("SatelliteCreator: Radius must be positive")
		return false

	if float(semi_major_axis_field.text) <= 0:
		print("SatelliteCreator: Semi-major axis must be positive")
		return false

	# Check eccentricity is in valid range [0, 1)
	var ecc = float(eccentricity_field.text)
	if ecc < 0 or ecc >= 1:
		print("SatelliteCreator: Eccentricity must be in range [0, 1)")
		return false

	return true


## Callback for cancel button
func _on_cancel_pressed():
	hide_creator()


func _on_create_pressed():
	create_satellite()
