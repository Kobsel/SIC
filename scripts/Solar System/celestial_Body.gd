# CelestialBody.gd
class_name CelestialBody
extends Node3D

@export var node_name: String
@export var radius: float = 1.0
@export var orbit: Orbit
@export var mass: float = 1

@onready var visual = $Visual
@onready var camera = get_viewport().get_camera_3d()

var color: Color = Color.WHITE

var children_container: Node3D
var orbits_container: Node3D
var label: Label3D

const G = PhysicsConstants.G
var current_true_anomaly

var orbiting_bodies: Array[CelestialBody] = []
var satellites: Array[Satellite] = []

var atmosphere_scale = 1.01
var atmosphere_opacity = 1

func _ready():
	# Initialize container references (optional - satellites don't have these)
	if has_node("Orbiters"):
		children_container = get_node("Orbiters")
	if has_node("Orbits"):
		orbits_container = get_node("Orbits")

	_setup_visual()
	_setup_label()
	_setup_collision_area()


	position = Vector3(orbit.a * (1 - orbit.e), 0, 0)
	
	var inclination = deg_to_rad(orbit.inclination_deg)
	var omega = deg_to_rad(orbit.omega_deg)
	var big_omega = deg_to_rad(orbit.big_omega_deg)

	var rot = (
			Basis(Vector3.UP, big_omega) *
			Basis(Vector3.RIGHT, inclination) *
			Basis(Vector3.UP, omega)
			)
	
	position = rot * position


func _process(delta):
	_handle_label()
	
		





func _setup_visual():
	var sphere = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2
	if visual and visual is MeshInstance3D:
		visual.mesh = sphere

		# Set rendering layers based on body type
		# Layer 1 (bit 0): Planets and large bodies
		# Layer 2 (bit 1): Satellites
		if self is Satellite:
			visual.layers = 0b11  # Both layers 1 and 2 (visible in both modes)
		else:
			visual.layers = 0b01  # Layer 1 only (planets)

	

	load_planet_texture()
	



func load_planet_texture():
	# Use node_name (user-set name) instead of name (Godot's internal node name which may have @suffix)
	var texture_name = node_name if node_name else name
	var normalized_name = texture_name.to_lower()
	var result = "res://textures/" + normalized_name + "_texture.jpg"
	
	
	# Create material
	var mat = StandardMaterial3D.new()
	# Check if a texture path is provided
	print("DEBUG: Attempting to load texture for " + name + ": " + result)
	var texture = load(result) as Texture2D
	if texture:
		mat.albedo_texture = texture
		print("SUCCESS: Loaded texture for " + name)
		# Make sure the texture is visible by not using pure emission
		mat.albedo_color = Color.WHITE  # White tint so texture shows true colors
	else:
		print("ERROR: Failed to load texture: " + result)
		# Fallback to color
		mat.albedo_color = color
	


	# Use unshaded mode so textures are always visible (no lighting needed)
	# This is important because we don't have lights in space
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	visual.material_override = mat
	
	load_planet_atmosphere_texture()
	
func load_planet_atmosphere_texture():
	# Use node_name (user-set name) instead of name (Godot's internal node name which may have @suffix)
	var texture_name = node_name if node_name else name
	var normalized_name = texture_name.to_lower()
	var atmosphere_texture_path = "res://textures/" + normalized_name + "_atmosphere_texture.jpg"

	# Remove existing atmosphere if present
	if visual.has_node("Atmosphere"):
		var old_atmosphere = visual.get_node("Atmosphere")
		old_atmosphere.queue_free()

	var atmo_mat: StandardMaterial3D
	var atmo_texture = load(atmosphere_texture_path)
	if atmo_texture:
		atmo_mat = StandardMaterial3D.new()
		atmo_mat.albedo_texture = atmo_texture
	else:
		return

	var atmosphere = MeshInstance3D.new()
	atmosphere.name = "Atmosphere"
	
	var atmo_sphere = SphereMesh.new()
	atmo_sphere.radius = radius * atmosphere_scale
	atmo_sphere.height = radius * 2 * atmosphere_scale
	atmosphere.mesh = atmo_sphere
	
	
	
	
	# Better transparency settings
	atmo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	atmo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD  # Additive blending for glow
	atmo_mat.albedo_color = Color(1, 1, 1, atmosphere_opacity)
	
	# Fresnel effect - makes atmosphere more visible at edges
	atmo_mat.rim_enabled = true
	atmo_mat.rim = 1.0
	atmo_mat.rim_tint = 0.5
	
	# Emission for glow
	atmo_mat.emission_enabled = true
	atmo_mat.emission = Color(0.4, 0.6, 1.0)
	atmo_mat.emission_energy = 0.5
	
	# Double-sided rendering
	atmo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	
	# Depth settings for proper rendering order
	atmo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS

	# Use unshaded mode so atmosphere texture is visible without lights
	atmo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	atmosphere.material_override = atmo_mat
	
	if self is Satellite:
		atmosphere.layers = 0b11
	else:
		atmosphere.layers = 0b01
	
	visual.add_child(atmosphere)


func _setup_label():
	label = Label3D.new()
	# Use node_name if available, otherwise fall back to name
	label.text = node_name if node_name else name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED  # makes it always face camera
	label.position = Vector3(0, radius * 2, 0)  # place above the sphere
	add_child(label)


func _setup_collision_area():
	# Create StaticBody3D for raycast detection (Area3D doesn't work with raycasts!)
	var static_body = StaticBody3D.new()
	static_body.name = "CollisionBody"
	add_child(static_body)

	# Create collision shape matching the body's radius
	var collision_shape = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = radius  # Match the visual sphere radius
	collision_shape.shape = shape
	static_body.add_child(collision_shape)


func _handle_label():
	if camera and label:
		var distance = global_position.distance_to(camera.global_position)

		# Disables label of moons for visibility
		if distance > orbit.a * 10:
			label.visible = false
		else:
			label.visible = true

		# Scale label based on distance
		var min_scale = 0.00001
		var max_scale = SimulationConfig.scale_distance(4000000000)
		var label_scale = distance * 0.1

		label.scale = (
			Vector3.ONE *
			clamp(label_scale, min_scale, max_scale) *
			10 *
			0.15
		)

		# Position label higher when camera is farther away
		var base_height = clamp(radius * 10/distance, radius * 2, 100000) 
		var distance_height_multiplier = clamp(distance * 0.05, 1.0, 10.0)
		label.position = Vector3(0, base_height * distance_height_multiplier, 0) 
		
		

func update_position(time: float, mass: float):
	var position_calculation_result = get_satellite_position(time, mass)
	position = position_calculation_result["Position"]
	current_true_anomaly = position_calculation_result["True Anomaly"]
	


func set_true_anomaly(nu_deg: float):
	
	#var a = self.orbit.a
	#var e = self.orbit.e
	#var inclination_deg = self.orbit.inclination_deg
	#var omega_deg = self.orbit.omega_deg
	#var big_omega_deg = self.orbit.big_omega_deg
	#
	#var local_pos = position_in_orbit(a, e, nu_deg)
	#
	#var inclination = deg_to_rad(inclination_deg)
	#var omega = deg_to_rad(omega_deg)
	#var big_omega = deg_to_rad(big_omega_deg)
#
	#var rot = (
			#Basis(Vector3.UP, big_omega) *
			#Basis(Vector3.RIGHT, inclination) *
			#Basis(Vector3.UP, omega)
			#)
	#
	#position = rot * local_pos
	#current_true_anomaly = nu_deg

	# Convert degrees to radians
	var nu = deg_to_rad(nu_deg)

	# Convert true anomaly to eccentric anomaly
	var e = orbit.e
	var E = true_to_eccentric_anomaly(nu, e)

	# Convert eccentric anomaly to mean anomaly
	var M = E - e * sin(E)

	# Get parent body to calculate mean motion
	var parent_body = get_parent_celestial_body()
	if not parent_body:
		push_error("Cannot set true anomaly: no parent body found")
		return

	# Get current simulation time from Solar_System
	var solar_system = _find_solar_system()
	if not solar_system:
		push_error("Cannot set true anomaly: Solar_System not found")
		return

	var current_time = solar_system.time
	var mean_motion = sqrt(G * parent_body.mass / pow(orbit.a, 3))

	# Calculate the mean anomaly offset needed to put the body at this position NOW
	orbit.mean_anomaly_at_epoch = M - mean_motion * current_time

	# Update position immediately
	var position_result = get_satellite_position(current_time, parent_body.mass)
	position = position_result["Position"]
	current_true_anomaly = position_result["True Anomaly"]


# Helper: Convert true anomaly to eccentric anomaly
func true_to_eccentric_anomaly(nu: float, e: float) -> float:
	return atan2(sqrt(1 - e * e) * sin(nu), e + cos(nu))


# Helper: Find Solar_System node
func _find_solar_system() -> Node:
	var current = self
	while current:
		if current is Solar_System:
			return current
		current = current.get_parent()
	return null



func get_orbital_period(mass: float) -> float:
	var a = self.orbit.a
	var mean_motion = sqrt(G * mass / pow(a, 3))
	return 2 * PI / mean_motion  # Period in seconds


func print_period_comparison(mass: float):
	var calculated_period_seconds = get_orbital_period(mass)
	var calculated_period_days = calculated_period_seconds / (24 * 3600)
	print(name + " calculated period: " + str(calculated_period_days) + " days")




func add_orbiting_body(body: CelestialBody):

	if already_orbiting(body):
		print("Celestial Body is already orbiting Node!")
		return

	if not children_container or not orbits_container:
		push_error("Cannot add orbiting body to " + name + ": missing Orbiters/Orbits containers")
		return

	orbiting_bodies.append(body)
	children_container.add_child(body)

	orbits_container.add_child(body.orbit)



func add_satellite(satellite: Satellite):

	if already_orbiting(satellite):
		print("Satellite is already orbiting Node!")
		return

	if not children_container or not orbits_container:
		push_error("Cannot add satellite to " + name + ": missing Orbiters/Orbits containers")
		return

	satellites.append(satellite)
	children_container.add_child(satellite)

	orbits_container.add_child(satellite.orbit)



func already_orbiting(body: CelestialBody) -> bool:
	for orbiter in orbiting_bodies:
		if orbiter.name == body.name:
			return true
	return false



func remove_orbiting_body(body: CelestialBody) -> void:
	var index = orbiting_bodies.find(body)
	if index >= 0:
		orbiting_bodies.remove_at(index)
		print("Removed orbiting body: " + body.name)



func remove_satellite(satellite: Satellite) -> void:
	var index = satellites.find(satellite)
	if index >= 0:
		satellites.remove_at(index)
		print("Removed satellite: " + satellite.name)



func remove():
	# Get the parent body
	var parent_body =  get_parent_celestial_body()
	if not parent_body:
		print("Cannot delete root body (Sun)")
		return

	# Remove from parent's tracking arrays before freeing
	if self is Satellite:
		parent_body.remove_satellite(self)
	else:
		parent_body.remove_orbiting_body(self)

	# Deregister from body registry
	var solar_system = get_tree().root.get_node("Solar_system")
	if solar_system and solar_system.body_registry:
		solar_system.body_registry.deregister(self)

	self.orbit.delete()


	# Now safe to free the body
	self.queue_free()



func get_satellite_position(t: float, mass: float) -> Dictionary:

	var a = self.orbit.a
	var e = self.orbit.e
	var inclination_deg = self.orbit.inclination_deg
	var omega_deg = self.orbit.omega_deg
	var big_omega_deg = self.orbit.big_omega_deg

	var mean_motion = sqrt(G * mass / pow(a, 3))  # normalized units
	var M = mean_motion * t + self.orbit.mean_anomaly_at_epoch  # Add initial offset
	var E = solve_kepler(M, e)
	var nu = eccentric_to_true_anomaly(E, e)
	var local_pos = position_in_orbit(a, e, nu)

	var inclination = deg_to_rad(inclination_deg)
	var omega = deg_to_rad(omega_deg)
	var big_omega = deg_to_rad(big_omega_deg)

	var rot = (
			Basis(Vector3.UP, big_omega) *
			Basis(Vector3.RIGHT, inclination) *
			Basis(Vector3.UP, omega)
			)


	return {
		"Position" : rot * local_pos,
		"True Anomaly" : nu
	}



## Helper function to get the parent CelestialBody
func get_parent_celestial_body() -> CelestialBody:
	# Navigate up the scene tree to find parent CelestialBody
	var parent_node = get_parent()

	# The parent structure is: CelestialBody -> Orbiters (Node3D) -> this CelestialBody
	# So we need to go up twice
	if parent_node and parent_node.name == "Orbiters":
		var grandparent = parent_node.get_parent()
		if grandparent is CelestialBody:
			return grandparent

	return null



## Get absolute global position at a specific simulation time
## This calculates the position accounting for the entire parent chain
func get_global_position_at_time(time: float) -> Vector3:
	
	var parent_body = get_parent_celestial_body()
	
		# If this is the root body of the scenario, 
		# return its position (which is at origin)
	if not parent_body:
		return global_position  

	# Recursively calculate parent's position at this time
	var parent_pos_at_time = parent_body.get_global_position_at_time(time)

	# Calculate this body's position relative to parent at the given time
	var local_pos_at_time = get_satellite_position(time, parent_body.mass)["Position"]

	# Return absolute position: parent's position + local offset
	return parent_pos_at_time + local_pos_at_time



func solve_kepler(M: float, e: float, tolerance: float = 1e-8) -> float:
	var E = M
	while true:
		var f = E - e * sin(E) - M
		var f_prime = 1 - e * cos(E)
		var delta = -f / f_prime
		E += delta
		if abs(delta) < tolerance:
			break
	return E

func eccentric_to_true_anomaly(E: float, e: float) -> float:
	return atan2(sqrt(1 - e * e) * sin(E), cos(E) - e)



func position_in_orbit(a: float, e: float, nu: float) -> Vector3:
	var r = a * (1 - e * e) / (1 + e * cos(nu))
	var x = r * cos(nu)
	var z = -r * sin(nu)  # Negative for counter-clockwise rotation
	return Vector3(x, 0, z)
