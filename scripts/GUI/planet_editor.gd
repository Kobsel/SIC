extends PanelContainer

## PlanetEditor - GUI for viewing and editing celestial body properties
##
## Displays:
## - Basic properties (name, radius, mass)
## - Orbital parameters
## - Moons list
## - Satellites list

# UI Finder Reference
@onready var finder = $"../Finder/Panel/MarginContainer/VBoxContainer/Tree"

# UI inner References
@onready var main_container = $MarginContainer/VBoxContainer
@onready var delete_button = $MarginContainer/VBoxContainer/DeleteBody
@onready var id_container = $MarginContainer/VBoxContainer/VBoxContainer/Base/VBoxContainer/IDField
@onready var color_container = $MarginContainer/VBoxContainer/VBoxContainer/Color/ColorContainer
@onready var orbit_paramters = $MarginContainer/VBoxContainer/VBoxContainer/Orbit/OrbitParameters

# Planet Attributes
@onready var name_field = $MarginContainer/VBoxContainer/VBoxContainer/Base/VBoxContainer/HBoxContainer/LineEdit
@onready var id_field = $MarginContainer/VBoxContainer/VBoxContainer/Base/VBoxContainer/IDField/LineEdit
@onready var radius_field = $MarginContainer/VBoxContainer/VBoxContainer/Base/VBoxContainer/HBoxContainer2/LineEdit
@onready var mass_field = $MarginContainer/VBoxContainer/VBoxContainer/Base/VBoxContainer/HBoxContainer3/LineEdit
@onready var mesh_color_picker = $MarginContainer/VBoxContainer/VBoxContainer/Color/ColorContainer/MeshColor/ColorPickerButton
@onready var orbit_color_picker = $MarginContainer/VBoxContainer/VBoxContainer/Color/ColorContainer/OrbitColor/ColorPickerButton

#Planet Orbit Attributes
@onready var semi_major_axis_field = $"MarginContainer/VBoxContainer/VBoxContainer/Orbit/OrbitParameters/Semi-major-axis/LineEdit"
@onready var eccentricity_field= $MarginContainer/VBoxContainer/VBoxContainer/Orbit/OrbitParameters/Eccentricity/LineEdit
@onready var omega_field = $MarginContainer/VBoxContainer/VBoxContainer/Orbit/OrbitParameters/OmegaDegree/LineEdit
@onready var inclination_Field = $MarginContainer/VBoxContainer/VBoxContainer/Orbit/OrbitParameters/InclinationDegree/LineEdit
@onready var big_omega_field = $MarginContainer/VBoxContainer/VBoxContainer/Orbit/OrbitParameters/BigOmegaDegree/LineEdit
@onready var true_anomaly_field = $MarginContainer/VBoxContainer/VBoxContainer/Orbit/OrbitParameters/TrueAnomalyField/LineEdit

#Planet Orbiters
@onready var moons_list = $MarginContainer/VBoxContainer/VBoxContainer/MarginContainer/VBoxContainer/Moons/ItemList
@onready var satellites_list = $MarginContainer/VBoxContainer/VBoxContainer/MarginContainer/VBoxContainer/Satellites/ItemList
@onready var add_moon_button = $MarginContainer/VBoxContainer/VBoxContainer/MarginContainer/VBoxContainer/Moons/HBoxContainer/Button
@onready var add_satellite_button = $MarginContainer/VBoxContainer/VBoxContainer/MarginContainer/VBoxContainer/Satellites/HBoxContainer/Button

# Orbiter Creator reference
var orbiter_creator_scene = preload("res://scenes/GUI/OrbiterCreator.tscn")
var orbiter_creator_instance = null

# Satellite Creator reference
var satellite_creator_scene = preload("res://scenes/GUI/SatelliteCreator.tscn")
var satellite_creator_instance = null

# Current celestial body being edited
var current_body: CelestialBody = null
var body_registry: BodyRegistry

signal body_deleted(body: CelestialBody)
signal body_created(parent_body: CelestialBody, created_body: CelestialBody)
signal body_name_edited(body: CelestialBody, new_name: String)

func _ready():

	# Try to get body_registry, but don't fail if it's not ready yet
	var solar_system = get_tree().root.get_node_or_null("Solar_system")
	if solar_system:
		body_registry = solar_system.body_registry

	# Hide editor by default
	visible = false

	# Connect text field signals for live editing
	name_field.text_changed.connect(_on_name_changed)
	id_field.text_changed.connect(_on_id_changed)
	radius_field.text_changed.connect(_on_radius_changed)
	mass_field.text_changed.connect(_on_mass_changed)

	# Connect color picker signals
	mesh_color_picker.color_changed.connect(_on_mesh_color_changed)
	orbit_color_picker.color_changed.connect(_on_orbit_color_changed)

	# Connect orbit parameter field signals
	semi_major_axis_field.text_changed.connect(_on_semi_major_axis_changed)
	eccentricity_field.text_changed.connect(_on_eccentricity_changed)
	omega_field.text_changed.connect(_on_omega_changed)
	inclination_Field.text_changed.connect(_on_inclination_changed)
	big_omega_field.text_changed.connect(_on_big_omega_changed)
	true_anomaly_field.text_changed.connect(_on_true_anomaly_changed)

	# Connect list signals for selecting moons/satellites
	moons_list.item_selected.connect(_on_moon_selected)
	satellites_list.item_selected.connect(_on_satellite_selected)
	# Connect Creation button signals
	add_moon_button.pressed.connect(_on_add_moon_pressed)
	add_satellite_button.pressed.connect(_on_add_satellite_pressed)

	# Connect Deleteion Button signals
	delete_button.pressed.connect(_on_delete_pressed)

## Display and edit a celestial body
func edit_body(body: CelestialBody) -> void:
	if not body:
		hide_editor()
		return
	
	if body is Star:
		color_container.visible = false
		orbit_paramters.visible = false
		delete_button.visible = false
	else: 
		color_container.visible = true
		orbit_paramters.visible = true
		delete_button.visible = true

	current_body = body
	visible = true

	# Temporarily disconnect signals to prevent triggering during initial setup
	if id_field.text_changed.is_connected(_on_id_changed):
		id_field.text_changed.disconnect(_on_id_changed)
	if name_field.text_changed.is_connected(_on_name_changed):
		name_field.text_changed.disconnect(_on_name_changed)
	if mesh_color_picker.color_changed.is_connected(_on_mesh_color_changed):
		mesh_color_picker.color_changed.disconnect(_on_mesh_color_changed)
	if orbit_color_picker.color_changed.is_connected(_on_orbit_color_changed):
		orbit_color_picker.color_changed.disconnect(_on_orbit_color_changed)

	if not body is Satellite:
		id_container.visible = false
	elif body is Satellite:
		id_container.visible = true
		id_field.text = body.id

	# Populate basic properties
	name_field.text = body.name
	radius_field.text = str(body.radius / SimulationConfig.distance_scale)
	var mass_kg = SimulationConfig.reverse_scale_mass(body.mass)
	mass_field.text = SimulationConfig.to_scientific_notation(mass_kg)

	# Set color pickers
	mesh_color_picker.color = body.color
	if body.orbit:
		orbit_color_picker.color = body.orbit.color
	else:
		orbit_color_picker.color = Color.WHITE

	# Reconnect signals after setting initial values
	if not id_field.text_changed.is_connected(_on_id_changed):
		id_field.text_changed.connect(_on_id_changed)
	if not name_field.text_changed.is_connected(_on_name_changed):
		name_field.text_changed.connect(_on_name_changed)
	if not mesh_color_picker.color_changed.is_connected(_on_mesh_color_changed):
		mesh_color_picker.color_changed.connect(_on_mesh_color_changed)
	if not orbit_color_picker.color_changed.is_connected(_on_orbit_color_changed):
		orbit_color_picker.color_changed.connect(_on_orbit_color_changed)

	# Populate orbit parameters
	if body.orbit:
		semi_major_axis_field.text = str(body.orbit.a / SimulationConfig.distance_scale)
		eccentricity_field.text = str(body.orbit.e)
		omega_field.text = str(body.orbit.omega_deg)
		inclination_Field.text = str(body.orbit.inclination_deg)
		big_omega_field.text = str(body.orbit.big_omega_deg)

		# Populate true anomaly field (convert from radians to degrees)
		if body.current_true_anomaly != null:
			true_anomaly_field.text = str(rad_to_deg(body.current_true_anomaly))
		else:
			true_anomaly_field.text = "0.0"

	# Populate moons and satellites
	_populate_orbiters()


## Hide the editor panel
func hide_editor() -> void:
	visible = false
	current_body = null
	_clear_fields()


## Populate moons and satellites lists
func _populate_orbiters() -> void:
	moons_list.clear()
	satellites_list.clear()

	if not current_body:
		print("PlanetEditor: No current body to populate orbiters")
		return

	print("PlanetEditor: Populating orbiters for " + current_body.name)
	print("  Orbiting bodies count: " + str(current_body.orbiting_bodies.size()))
	print("  Satellites count: " + str(current_body.satellites.size()))

	# Add moons from orbiting_bodies (natural satellites)
	for orbiter in current_body.orbiting_bodies:
		
		moons_list.add_item(orbiter.name)
		moons_list.set_item_metadata(moons_list.item_count - 1, orbiter)

	# Add satellites from satellites array (artificial satellites)
	for satellite in current_body.satellites:
		print("  - " + satellite.name + " (from satellites array)")
		satellites_list.add_item(satellite.name)
		satellites_list.set_item_metadata(satellites_list.item_count - 1, satellite)

	print("  Moons list items: " + str(moons_list.item_count))
	print("  Satellites list items: " + str(satellites_list.item_count))




## Clear all input fields
func _clear_fields() -> void:
	name_field.text = ""
	radius_field.text = ""
	mass_field.text = ""
	moons_list.clear()
	satellites_list.clear()


## Callback: Name changed
func _on_name_changed(new_name: String) -> void:

	if current_body:
		body_name_edited.emit(current_body, new_name)

		# Store the display name before Godot modifies it
		var original_name = new_name
		current_body.name = new_name
		current_body.label.text = original_name

		# Use the original name for texture loading (not the node name which may have @suffix)
		current_body.node_name = original_name
		current_body.load_planet_texture()

		print("Body name changed to: " + original_name)
		

func _on_id_changed(new_id_text: String) -> void:

	# Ensure body_registry is initialized
	if not body_registry:
		var solar_system = get_tree().root.get_node("Solar_system")
		if solar_system:
			body_registry = solar_system.body_registry

	if current_body and current_body is Satellite and body_registry:
		
		var current_id = current_body.id
		
		if body_registry.update_id(current_id, new_id_text):
			current_body.id = new_id_text
			print("Updated Satellite ID to: " + new_id_text)
		else:
			id_field.text = current_id

## Callback: Radius changed
func _on_radius_changed(new_radius_text: String) -> void:
	if current_body and new_radius_text.is_valid_float():
		var new_radius = float(new_radius_text) * SimulationConfig.distance_scale
		if new_radius > 0:
			current_body.radius = new_radius
			# Update visual representation
			if current_body.visual and current_body.visual is MeshInstance3D:
				var sphere = SphereMesh.new()
				sphere.radius = new_radius
				sphere.height = new_radius * 2
				current_body.visual.mesh = sphere
			print("Body radius changed to: " + str(new_radius))


## Callback: Mass changed
func _on_mass_changed(new_mass_text: String) -> void:
	if current_body and new_mass_text.is_valid_float():
		var new_mass_kg = float(new_mass_text)
		if new_mass_kg > 0:
			# Convert from kg to simulation units
			current_body.mass = SimulationConfig.scale_mass(new_mass_kg)
			print("Body mass changed to: " + str(new_mass_kg) + " kg (" + str(current_body.mass) + " simulation units)")


## Callback: Mesh color changed
func _on_mesh_color_changed(new_color: Color) -> void:
	if current_body:
		current_body.color = new_color
		# Update the visual mesh material
		if current_body.visual and current_body.visual is MeshInstance3D:
			var mat = current_body.visual.material_override
			if mat and mat is StandardMaterial3D:
				mat.albedo_color = new_color
		print("Mesh color changed to: " + str(new_color))


## Callback: Orbit color changed
func _on_orbit_color_changed(new_color: Color) -> void:
	if current_body and current_body.orbit:
		current_body.orbit.color = new_color
		current_body.orbit.draw_orbit()
		print("Orbit color changed to: " + str(new_color))


func _on_true_anomaly_changed(new_true_anomaly_text: String) -> void:
	if current_body and new_true_anomaly_text.is_valid_float():
		var new_true_anomaly = fmod(float(new_true_anomaly_text), 360)
		if new_true_anomaly >= 0:
			current_body.set_true_anomaly(new_true_anomaly)
			print("Body true anomaly changed to: " + str(new_true_anomaly))
			

func _on_semi_major_axis_changed(a: String):
	if a.is_valid_float():
		if float(a) > 0:
			var new_a = SimulationConfig.scale_distance(float(a))
			current_body.orbit.a = new_a
			current_body.orbit.draw_orbit()


func _on_eccentricity_changed(e: String):
	if e.is_valid_float():
		var new_e = float(e)
		# Eccentricity must be in range [0, 1) for elliptical orbits
		if new_e >= 0 and new_e < 1:
			current_body.orbit.e = new_e
			current_body.orbit.draw_orbit()


func _on_omega_changed(omega: String):
	if omega.is_valid_float():
		var new_omega = float(omega)
		current_body.orbit.omega_deg = new_omega
		current_body.orbit.draw_orbit()


func _on_inclination_changed(inclination: String):
	if inclination.is_valid_float():
		var new_inclination = float(inclination)
		current_body.orbit.inclination_deg = new_inclination
		current_body.orbit.draw_orbit()


func _on_big_omega_changed(big_omega: String):
	if big_omega.is_valid_float():
		var new_big_omega = float(big_omega)
		current_body.orbit.big_omega_deg = new_big_omega
		current_body.orbit.draw_orbit()


## Callback: Moon selected in list
func _on_moon_selected(index: int) -> void:
	var selected_moon = moons_list.get_item_metadata(index)
	if selected_moon:
		print("Selected moon: " + selected_moon.name)
		_focus_camera_on_body(selected_moon)


## Callback: Satellite selected in list
func _on_satellite_selected(index: int) -> void:
	var selected_satellite = satellites_list.get_item_metadata(index)
	if selected_satellite:
		print("Selected satellite: " + selected_satellite.name)
		_focus_camera_on_body(selected_satellite)


## Callback: Add Moon button pressed
func _on_add_moon_pressed() -> void:
	if not current_body:
		return

	print("Add Moon button pressed - opening Orbiter Creator")
	_show_orbiter_creator("moon")


## Callback: Add Satellite button pressed
func _on_add_satellite_pressed() -> void:
	if not current_body:
		return

	print("Add Satellite button pressed - opening Satellite Creator")
	_show_satellite_creator()


## Show the Orbiter Creator popup
func _show_orbiter_creator(type: String) -> void:
	# Create instance if it doesn't exist
	if not orbiter_creator_instance:
		orbiter_creator_instance = orbiter_creator_scene.instantiate()
		main_container.add_child(orbiter_creator_instance)


		# Connect to registration signal - find Solar_System in the scene tree
		var solar_system = get_tree().root.get_node("Solar_system")
		if solar_system:
			orbiter_creator_instance.register_orbiter_requested.connect(solar_system._on_register_orbiter_requested)


	# Store the type (moon or satellite) for later use
	orbiter_creator_instance.set_meta("orbiter_type", type)
	orbiter_creator_instance.set_meta("parent_body", current_body)

	# Show the creator with default values
	orbiter_creator_instance.show_creator()
	orbiter_creator_instance.orbiter_created.connect(_on_orbiter_created)
	print("Orbiter Creator opened for creating: " + type)



## Show the Satellite Creator popup
func _show_satellite_creator() -> void:
	# Create instance if it doesn't exist
	if not satellite_creator_instance:
		satellite_creator_instance = satellite_creator_scene.instantiate()
		main_container.add_child(satellite_creator_instance)

		# Connect to registration signal - find Solar_System in the scene tree
		var solar_system = get_tree().root.get_node("Solar_system")
		if solar_system:
			satellite_creator_instance.register_satellite_requested.connect(solar_system._on_register_orbiter_requested)

	# Set parent body metadata
	satellite_creator_instance.set_meta("parent_body", current_body)

	# Show the creator
	satellite_creator_instance.show_creator()
	satellite_creator_instance.satellite_created.connect(_on_satellite_created)
	print("SatelliteCreator opened for creating satellite on: " + current_body.name)


## Callback when satellite is created
func _on_satellite_created(satellite: Satellite):
	print("PlanetEditor: Satellite created: " + satellite.name)
	body_created.emit(current_body, satellite)
	_populate_orbiters()

func _on_orbiter_created(body: CelestialBody):
	body_created.emit(current_body, body)

## Helper: Focus camera on a body
func _focus_camera_on_body(body: CelestialBody) -> void:
	var camera = get_viewport().get_camera_3d()
	if camera and camera.get_parent().has_method("focus_on_target"):
		camera.get_parent().focus_on_target(body)

func _on_delete_pressed():
	if not current_body:
		return
	
	var current_body_name = current_body.name
	
	current_body.remove()
	
	body_deleted.emit(current_body)
	
	hide_editor()

	print("Deleted body: " + current_body_name)
