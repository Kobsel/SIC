class_name Solar_System

extends Node3D

var PlanetScene = preload("res://scenes/Planet.tscn")
var Celestial_Body_Scene = preload("res://scenes/CelestialBody.tscn")
var Star_Scene = preload("res://scenes/Star.tscn")
var Satellite_Scene = preload("res://scenes/Satellite.tscn")

@onready var finder = $GuiCanvas/Finder

var transmit: bool = false
var pause_simulation = false
var time: float = 0.0



var root_body: Star
var body_registry: BodyRegistry
var transmission_registry: TransmissionRegistry
var orbital_validator: OrbitalValidator
var packet_validator: PacketValidator
var packet_manager: PacketManager
var line_renderer: LineRenderer

var solar_offset: Vector3 = Vector3.ZERO
var previous_offset: Vector3 = Vector3.ZERO
var focus_body: CelestialBody

signal time_update(time: float)

func _ready():
	body_registry = BodyRegistry.new()
	transmission_registry = TransmissionRegistry.new()
	orbital_validator = OrbitalValidator.new()
	packet_validator = PacketValidator.new()

	# Create LineRenderer for visualization
	line_renderer = LineRenderer.new()
	add_child(line_renderer)

	# Create PacketManager as a child node (so it can update itself)
	packet_manager = PacketManager.new()
	add_child(packet_manager)

	# Connect LineRenderer to PacketManager
	packet_manager.line_renderer = line_renderer

	# Sync PacketManager with simulation state
	packet_manager.time_scale = SimulationConfig.time_scale

	# Connect to InputManager signals
	InputManager.toggle_transmission.connect(_on_toggle_transmission)
	InputManager.debug_pressed.connect(_on_debug_pressed)
	InputManager.toggle_pause.connect(_on_toggle_pause)
	InputManager.save_scenario.connect(_on_save_scenario_pressed)
	
	finder.focused_body.connect(_on_body_focused)

	setup_system()

	# Load data using DataManager
	var load_result = DataManager.load_default_system()
	if not load_result.success:
		print("ERROR: Failed to load system data: " + load_result.error_message)
		return

	create_bodies_from_data(load_result.data)

	var earth = body_registry.get_body("Earth")
	var moon = body_registry.get_body("Moon")

	# Create orbit with SCALED distance
	var orbit_altitude_km = earth.radius + SimulationConfig.scale_radius(70000)
	var orbit1 = Orbit.new(
		orbit_altitude_km,  
		0.0,  # eccentricity (circular orbit)
		0.0,  # inclination
		0.0,  # argument of periapsis
		0.0,  # longitude of ascending node
		64,   # segments for orbit line
		Color.WHITE  # Color for orbit visualization
	)
	
	# Create orbit with SCALED distance
	var orbit2_altitude_km = earth.radius + SimulationConfig.scale_radius(70000)
	var orbit2 = Orbit.new(
		orbit_altitude_km,  
		0.0,  # eccentricity (circular orbit)
		90.0,  # inclination
		0.0,  # argument of periapsis
		0.0,  # longitude of ascending node
		64,   # segments for orbit line
		Color.WHITE  # Color for orbit visualization
	)
	
	add_satellite_on(earth, orbit1, "s1", "0002")
	add_satellite_on(moon, orbit2, "s2", "0003")
	

	# Register bodies for runtime validation
	# register_bodies_for_validation(root_body)
	
	test_raycast()
	
func test_raycast():
	var moon = body_registry.get_body("Moon")
	
	
	var from = moon.global_position - Vector3(moon.radius + moon.radius * 0.5, 0 ,0)
	var to2 = moon.global_position + Vector3(moon.radius + moon.radius * 0.5, 0 ,0)
	var to = moon.global_position

	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to2)
	var result = space_state.intersect_ray(query)
	
	if result:
		print("Detected: " + str(result.collider))
	
	else: 
		print("Nothing")


func setup_system():
	root_body = Star_Scene.instantiate()
	root_body.name = "Sun"
	root_body.radius = SimulationConfig.scale_radius(696340.0)
	root_body.orbit = Orbit.new(0, 0, 0, 0, 0)
	root_body.mass = SimulationConfig.scale_mass(PhysicsConstants.SOLAR_MASS)
	add_child(root_body)
	body_registry.register(root_body)

var x = 0

func _physics_process(delta: float):

	if !pause_simulation:
		time += delta * SimulationConfig.time_scale  # Use SimulationConfig directly
		orbit_handler(root_body, time)
		time_update.emit(time)
	
	# Sync pause state with PacketManager (it updates itself autonomously)
	if packet_manager:
		packet_manager.is_paused = pause_simulation
		packet_manager.time_scale = SimulationConfig.time_scale  # Sync time_scale to PacketManager

	# Sync pause state with all Transmission nodes
	for child in root_body.get_children():
		if child is Transmission:
			child.pause_simulation = pause_simulation

	apply_offset()


	# Update packet validator (must happen after packet updates)
	if packet_validator:
		packet_validator.update(time, delta, SimulationConfig.time_scale)  # Use SimulationConfig directly
	
	
func orbit_handler(node: CelestialBody, time: float):

	if node:

		var children = node.orbiting_bodies.duplicate()

		if node.satellites:
			children.append_array(node.satellites)

		for child in children:
			# Safety check: skip if child is being freed
			if not is_instance_valid(child):
				continue

			# Update position FIRST, then recurse to children
			child.update_position(time, node.mass)

			# Update orbital validator
			if orbital_validator:
				orbital_validator.update(child, time)

			# Recurse to update grandchildren
			orbit_handler(child, time)



func create_bodies_from_data(body_data_list: Array, root_body: CelestialBody = root_body):
	
	clear_scene()
	
	for body_data in body_data_list:
		if body_data is DataManager.CelestialBodyData:
			create_body_from_data(body_data, root_body)



func create_body_from_data(body_data: DataManager.CelestialBodyData, parent_body: CelestialBody):
	var body: CelestialBody = Celestial_Body_Scene.instantiate()

	# Set basic properties
	body.name = body_data.name
	body.radius = SimulationConfig.scale_radius(body_data.radius)
	body.mass = SimulationConfig.scale_mass(body_data.mass)
	body.color = body_data.color
	# Create orbit from orbital elements
	body.orbit = Orbit.new(
		SimulationConfig.scale_distance(body_data.get_semi_major_axis()),
		body_data.get_eccentricity(),
		body_data.get_inclination(),
		body_data.get_argument_of_periapsis(),
		body_data.get_longitude_ascending_node(),
		64,
		Color(body_data.color)
	)

	parent_body.add_orbiting_body(body)
	body_registry.register(body)

	# Set initial true anomaly if provided in data
	var true_anomaly = body_data.get_true_anomaly()
	if true_anomaly != 0.0:
		body.set_true_anomaly(true_anomaly)

	# Recursively create moons
	if body_data.has_moons():
		for moon_data in body_data.moons:
			create_body_from_data(moon_data, body)

	# Create satellites for this body
	if body_data.has_satellites():
		for satellite_data in body_data.satellites:
			create_satellite_from_data(satellite_data, body)


func create_satellite_from_data(satellite_data: DataManager.SatelliteData, parent_body: CelestialBody):
	var sat = Satellite_Scene.instantiate()

	# Set basic properties
	sat.name = satellite_data.name
	sat.id = satellite_data.id
	sat.radius = SimulationConfig.scale_radius(satellite_data.radius)
	sat.mass = SimulationConfig.scale_mass(satellite_data.mass)
	sat.color = satellite_data.color

	# Create orbit from orbital elements
	sat.orbit = Orbit.new(
		SimulationConfig.scale_distance(satellite_data.get_semi_major_axis()),
		satellite_data.get_eccentricity(),
		satellite_data.get_inclination(),
		satellite_data.get_argument_of_periapsis(),
		satellite_data.get_longitude_ascending_node(),
		64,   # segments for orbit line
		sat.color
	)

	# Add to parent body
	parent_body.add_satellite(sat)
	body_registry.register(sat)

	# Set initial true anomaly if provided in data
	var true_anomaly = satellite_data.get_true_anomaly()
	if true_anomaly != 0.0:
		sat.set_true_anomaly(true_anomaly)

	print("Satellite created from data: " + sat.name + " (ID: " + sat.id + ") orbiting " + parent_body.name)



func clear_scene():
	# Get references to container nodes
	var orbiters_container = root_body.get_node("Orbiters")
	var orbits_container = root_body.get_node("Orbits")

	# Remove all children from containers directly (avoids the locked object issue)
	# This bypasses the remove() method which can cause issues during iteration
	for child in orbiters_container.get_children():
		# Remove from parent first to free up the name
		orbiters_container.remove_child(child)
		# Change name to avoid conflicts with new bodies
		child.name = child.name + "_deleted"
		child.queue_free()

	for child in orbits_container.get_children():
		orbits_container.remove_child(child)
		child.queue_free()

	# Clear the orbiting bodies array
	root_body.orbiting_bodies.clear()
	root_body.satellites.clear()

	# Clear the body registry (except the Sun)
	body_registry.clear()
	body_registry.register(root_body)


## Load a scenario from a JSON file
func load_scenario(file_path: String):
	print("Loading scenario from: " + file_path)

	# Load data using DataManager
	var load_result = DataManager.load_bodies(file_path)
	if not load_result.success:
		push_error("Failed to load scenario: " + load_result.error_message)
		return

	# Clear existing bodies and load new ones
	create_bodies_from_data(load_result.data)

	# Re-register bodies for validation
	register_bodies_for_validation(root_body)

	# Update Finder GUI
	if finder:
		finder.rebuild_tree()

	# Reset simulation time
	time = 0.0

	print("Scenario loaded successfully!")


func _on_button_button_down() -> void:
	print("Pressed") # Replace with function body.
	
func test_packet_transmission(time: float):

	var earth = body_registry.get_body("Earth")
	var mars = body_registry.get_body("Mars")
	var moon = body_registry.get_body("Moon")
	var s1 = body_registry.get_body("s1")  # Fixed: lowercase to match satellite name

	if not earth or not mars:
		print("Error: Earth or Mars not found in registry")
		return

	var packet = packet_manager.create_packet("", s1, moon, time)


	# Register packet for travel time validation
	# if packet_validator:
		# packet_validator.register_packet(packet, "Earth", "Mars", mars.global_position, time)



func register_bodies_for_validation(parent: CelestialBody):
	# Recursively register all bodies with the validator
	for child in parent.orbiting_bodies:
		orbital_validator.register_body(child, parent)
		if child.orbiting_bodies.size() > 0:
			register_bodies_for_validation(child)

func debug():
	if focus_body:
		print("Focus Body: " +str(focus_body.name))
		print("Focus Body Location: " +str(focus_body.global_position))
	ExportManager.save_scenario(root_body, "Save0")
		
		
		
func add_satellite_on(body: CelestialBody, orbit: Orbit, sat_name: String, id:String):

	var sat = Satellite_Scene.instantiate()
	var parent_body = body
	# Satellite orbit parameters (in km)
	# Low Earth Orbit: ~7,000 km from Earth's center (~630 km altitude)
	var orbit_altitude_km = parent_body.radius + SimulationConfig.scale_radius(70000)

	

	sat.name = sat_name
	sat.id = id
	sat.radius = SimulationConfig.scale_radius(10)  # 0.01 km = 10 meters (realistic satellite size)
	sat.mass = SimulationConfig.scale_mass(4000.0)  # 4000 kg
	sat.orbit = orbit
	sat.label = null

	parent_body.add_satellite(sat)
	body_registry.register(sat)

	# Debug output
	print("\n=== SATELLITE CREATED ===")
	print("Orbit radius (scaled): " + str(orbit_altitude_km) + " km = " + str(SimulationConfig.scale_distance(orbit_altitude_km)) + " Godot units")
	print("Satellite radius (scaled): 0.01 km = " + str(sat.radius) + " Godot units")
	print("Distance scale: " + str(SimulationConfig.distance_scale))
	print("========================\n")
	
	
	
#func test_transmission(time: float):
#
	#var earth = body_registry.get_body("Earth")
	#var mars = body_registry.get_body("Mars")
	#var moon = body_registry.get_body("Moon")
	#var s1 = body_registry.get_body("s1")
	#var s2 = body_registry.get_body("s2")
#
	#if not earth or not mars:
		#print("Error: Earth or Mars not found in registry")
		#return
#
	#var transmission = Transmission.new(
		#"001",
		#1000, 
		#1,
		#s1,
		#s2,
		#"1234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890",
		#packet_manager
		#)
		#
	#root_body.add_child(transmission)
#
	## Register transmission
	#transmission_registry.register(transmission)
#
	## Connect to transmission_terminated signal to deregister
	#transmission.transmission_terminated.connect(func(trans_id):
		#transmission_registry.deregister(transmission)
	#)
#
	#transmission.start(time)


# Input callback functions
func _on_toggle_transmission():
	transmit = !transmit
	print("Transmission toggled: " + str(transmit))

func _on_debug_pressed():
	debug()

func _on_toggle_pause():
	pause_simulation = !pause_simulation
	print("Simulation paused: " + str(pause_simulation))

# Registration callback from OrbiterCreator
func _on_register_orbiter_requested(orbiter: CelestialBody):
	if body_registry:
		body_registry.register(orbiter)
		print("Solar_System: Registered orbiter '" + orbiter.name + "' with body registry")

func _on_body_focused(body: CelestialBody):
	focus_body = body

func _on_save_scenario_pressed():
	ExportManager.save_scenario(root_body, "save_name")

func apply_offset():
	if focus_body:
		solar_offset = focus_body.global_position


		# Apply offset to solar system
		root_body.global_position -= solar_offset

		# Apply offset to all active packets
		if packet_manager:
			packet_manager.apply_offset(solar_offset)

		# Apply offset to all drawn lines
		if line_renderer:
			line_renderer.apply_offset(solar_offset)
