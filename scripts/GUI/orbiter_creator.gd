extends PanelContainer

## OrbiterCreator - GUI for creating new moons and satellites
##
## Creates new orbiting bodies with specified properties

# UI References
@onready var name_field = $VBoxContainer/HBoxContainer/LineEdit
@onready var mass_field = $VBoxContainer/HBoxContainer2/LineEdit
@onready var radius_field = $VBoxContainer/HBoxContainer3/LineEdit
@onready var mesh_color_picker = $VBoxContainer/ColorContainer/MeshColor/ColorPickerButton
@onready var orbit_color_picker = $VBoxContainer/ColorContainer/OrbitColor/ColorPickerButton
@onready var semi_major_axis_field = $VBoxContainer/VBoxContainer/HBoxContainer3/LineEdit
@onready var eccentricity_field = $VBoxContainer/VBoxContainer/HBoxContainer4/LineEdit
@onready var inclination_field = $VBoxContainer/VBoxContainer/HBoxContainer5/LineEdit
@onready var arg_periapsis_field = $VBoxContainer/VBoxContainer/HBoxContainer6/LineEdit
@onready var lon_ascending_node_field = $VBoxContainer/VBoxContainer/HBoxContainer7/LineEdit
@onready var create_button = $VBoxContainer/ButtonContainer/CreateButton
@onready var cancel_button = $VBoxContainer/ButtonContainer/CancelButton

# Scene references
var celestial_body_scene = preload("res://scenes/CelestialBody.tscn")

# Signals
signal orbiter_created(orbiter: CelestialBody)
signal register_orbiter_requested(orbiter: CelestialBody)


func _ready():
	# Initially hidden
	visible = false

	# Connect button signals
	create_button.pressed.connect(_on_create_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)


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
	name_field.text = "New Body"
	mass_field.text = "1000.0"
	radius_field.text = "10.0"
	semi_major_axis_field.text = "10000.0"
	eccentricity_field.text = "0.0"
	inclination_field.text = "0.0"
	arg_periapsis_field.text = "0.0"
	lon_ascending_node_field.text = "0.0"
	mesh_color_picker.color = Color.GREEN
	orbit_color_picker.color = Color.CYAN


## Create the orbiter with the specified parameters
func create_orbiter():
	# Get metadata about what we're creating
	var orbiter_type = get_meta("orbiter_type", "moon")
	var parent_body = get_meta("parent_body", null)

	if not parent_body:
		push_error("OrbiterCreator: No parent body specified!")
		return

	# Validate inputs
	if not _validate_inputs():
		print("OrbiterCreator: Invalid inputs!")
		return

	# Get values from fields
	var orbiter_name = name_field.text
	var mass = float(mass_field.text)
	var radius = float(radius_field.text)
	var semi_major_axis = float(semi_major_axis_field.text)
	var eccentricity = float(eccentricity_field.text)
	var inclination = float(inclination_field.text)
	var arg_periapsis = float(arg_periapsis_field.text)
	var lon_ascending_node = float(lon_ascending_node_field.text)

	# Create the new orbiter
	var orbiter = celestial_body_scene.instantiate() as CelestialBody

	# Set basic properties
	orbiter.name = orbiter_name
	orbiter.mass = SimulationConfig.scale_mass(mass)
	orbiter.radius = SimulationConfig.scale_radius(radius)
	orbiter.color = mesh_color_picker.color

	# Create orbit
	orbiter.orbit = Orbit.new(
		SimulationConfig.scale_distance(semi_major_axis),
		eccentricity,
		inclination,
		arg_periapsis,
		lon_ascending_node,
		64,
		orbit_color_picker.color
	)

	# Add to parent body
	parent_body.add_orbiting_body(orbiter)

	# Request body registration via signal
	register_orbiter_requested.emit(orbiter)

	print("OrbiterCreator: Created " + orbiter_type + " '" + orbiter_name + "' orbiting " + parent_body.name)

	# Emit signal
	orbiter_created.emit(orbiter)

	# Refresh the planet editor
	var planet_editor = get_parent().get_parent()
	if planet_editor and planet_editor.has_method("_populate_orbiters"):
		planet_editor._populate_orbiters()

	# Hide the creator
	hide_creator()


## Validate all input fields
func _validate_inputs() -> bool:
	# Check name is not empty
	if name_field.text.strip_edges().is_empty():
		print("OrbiterCreator: Name cannot be empty")
		return false

	# Check all numeric fields are valid
	if not mass_field.text.is_valid_float():
		print("OrbiterCreator: Invalid mass value")
		return false

	if not radius_field.text.is_valid_float():
		print("OrbiterCreator: Invalid radius value")
		return false

	if not semi_major_axis_field.text.is_valid_float():
		print("OrbiterCreator: Invalid semi-major axis value")
		return false

	if not eccentricity_field.text.is_valid_float():
		print("OrbiterCreator: Invalid eccentricity value")
		return false

	if not inclination_field.text.is_valid_float():
		print("OrbiterCreator: Invalid inclination value")
		return false

	if not arg_periapsis_field.text.is_valid_float():
		print("OrbiterCreator: Invalid argument of periapsis value")
		return false

	if not lon_ascending_node_field.text.is_valid_float():
		print("OrbiterCreator: Invalid longitude of ascending node value")
		return false

	# Check positive values
	if float(mass_field.text) <= 0:
		print("OrbiterCreator: Mass must be positive")
		return false

	if float(radius_field.text) <= 0:
		print("OrbiterCreator: Radius must be positive")
		return false

	if float(semi_major_axis_field.text) <= 0:
		print("OrbiterCreator: Semi-major axis must be positive")
		return false

	# Check eccentricity is in valid range [0, 1)
	var ecc = float(eccentricity_field.text)
	if ecc < 0 or ecc >= 1:
		print("OrbiterCreator: Eccentricity must be in range [0, 1)")
		return false

	return true


## Callback for cancel button
func _on_cancel_pressed():
	hide_creator()


func _on_create_pressed():
	create_orbiter()
