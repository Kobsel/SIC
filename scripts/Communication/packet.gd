class_name Packet
extends Node3D

## Represents a data packet traveling through space at light speed
## Uses parametric position tracking to eliminate floating-point drift

# ----- ----- ----- -----
# ----- Simulation Layer Variables -----
# ----- ----- ----- -----

# Scene references
var area: Area3D  # Created programmatically in _setup_collision_detection()

# Transmission data:
var data: String

# Movement properties
var trajectory: Vector3  # Normalized direction vector
var light_speed: float  # Will be set in _ready()
var distance_traveled: float = 0.0  # Parametric distance along trajectory
var previous_position: Vector3
var current_position: Vector3

# Transmission line tracking 
var line_start: Vector3  # Origin position at transmission
var line_end: Vector3    # Target position at transmission

# Arrival tracking
var destination_body: CelestialBody  
var source_body: CelestialBody
var has_arrived: bool = false
var was_intercepted: bool = false

signal intercept_signal()
signal arrived_signal(data: String)

# ----- ----- ----- -----
# ----- Visual Layer Variables -----
# ----- ----- ----- -----

@onready var visual = $Visual
@onready var camera = get_viewport().get_camera_3d()
@export var color: Color = Color("ce8c07")
var sphere: SphereMesh

# ----- ----- ----- -----
# ----- DEBUGGING VARIABLES -----
# ----- ----- ----- -----

var _debug_enabled: bool = false
var _update_count: int = 0




func _ready():
	
	# Initialize Simulation Layer
	light_speed = SimulationConfig.scale_velocity(PhysicsConstants.LIGHT_SPEED)
	distance_traveled = 0.0
	previous_position = global_position
	current_position = global_position  
	_setup_collision_detection()
	
	# Initialize Visual Layer

	_setup_visual()


func _process(delta: float):
	_update_visual_scale()



func _setup_collision_detection():
	# Create Area3D Node
	area = Area3D.new()
	area.name = "Area3D"
	add_child(area)

	# Create collision shape for the packet
	var collision_shape = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	
	# Scale the detection radius: 1km
	shape.radius = SimulationConfig.scale_distance(100.0)
	collision_shape.shape = shape
	area.add_child(collision_shape)

	# Connect to area entered signal
	area.body_entered.connect(_on_body_entered)



func _setup_visual():
	
	# Create Sphere
	sphere = SphereMesh.new()
	sphere.radius = SimulationConfig.scale_radius(500)
	sphere.height = sphere.radius * 2
	if visual and visual is MeshInstance3D:
		visual.mesh = sphere

	# Add Material
	var mat = StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 17.5
	visual.material_override = mat


## Update packet scale proportional to camera distance
## Belongs to Visual Layer
func _update_visual_scale() -> void:
	if not camera:
		return

	var distance = global_position.distance_to(camera.global_position)
	var visual_scale = clamp(distance * 0.4, 0.1, 50000.0)
	visual.scale = Vector3.ONE * visual_scale



## Update packet position using parametric calculation
## This eliminates floating-point drift by recalculating from origin each frame
func update_position(delta: float, time_scale: float, is_paused: bool) -> void:
	
	if is_paused or was_intercepted:
		return

	#_update_count += 1
	#_debug_update_start()

	# Accumulate distance traveled
	distance_traveled += light_speed * delta * time_scale

	# Calculate new poition parametrically from origin 
	var new_position = line_start + trajectory * distance_traveled

	# Check collision before updating position
	if check_path_collision(current_position, new_position):
		return

	# No collision - safe to update position
	previous_position = current_position
	current_position = new_position
	global_position = current_position

	#_debug_update_step(delta)


func check_path_collision(from: Vector3, to: Vector3) -> bool:

	# Get maximum safe raycast distance (prevents physics engine issues with very long rays)
	var max_raycast_distance = SimulationConfig.scale_distance(1000000.0)  # 1 million km
	var total_distance = from.distance_to(to)

	# If movement is very large, subdivide into multiple raycasts
	if total_distance > max_raycast_distance:
		var direction = (to - from).normalized()
		var num_steps = ceil(total_distance / max_raycast_distance)
		var current_pos = from

		for i in range(int(num_steps)):
			var next_pos = from + direction * min((i + 1) * max_raycast_distance, total_distance)

			# Check this segment
			if _perform_raycast_segment(current_pos, next_pos):
				return true  # Collision found

			current_pos = next_pos

		return false  # No collision in any segment
	else:
		# Normal single raycast for short distances
		return _perform_raycast_segment(from, to)


func _perform_raycast_segment(from: Vector3, to: Vector3) -> bool:
	# Configure raycast query
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [area, self]
	query.collide_with_areas = false
	query.collide_with_bodies = true

	# Perform raycast
	var result = space_state.intersect_ray(query)

	# Debug: Print raycast attempts - removed count limit to see all
	# if _update_count <= 3:
	# 	print("Packet raycast check:")
	# 	print("  From: ", from)
	# 	print("  To: ", to)
	# 	print("  Distance: ", from.distance_to(to))
	# 	print("  Hit: ", !result.is_empty())
	# 	if !result.is_empty():
	# 		print("  Hit object: ", result.collider.name)

	if !result.is_empty():
		var hit_body = result.collider
		print("Raycast hit: ", hit_body.name)
		print("Hit position: ", result.position)
		print("Raycast from->to distance: ", from.distance_to(to))

		# Check if the hit body belongs to a CelestialBody
		var parent = hit_body.get_parent()
		print("  Hit parent: ", parent.name if parent else "null")
		print("  Parent type: ", parent.get_class() if parent else "null")
		print("  Source body: ", source_body.name if source_body else "null")

		if parent and parent is CelestialBody and parent != source_body:

			was_intercepted = true
			intercept_signal.emit()

			_check_arrival(parent)
			return true
		else:
			print("  -> Raycast hit but condition not met")

	return false



## Check if packet has arrived at destination
func arrived() -> bool:
	return has_arrived

func intercepted() -> bool:
	return was_intercepted



## Callback when packet's Area3D enters a physics body
func _on_body_entered(body: Node3D) -> void:
	var body_parent = body.get_parent()
	
	if body_parent and body_parent != source_body:
		_check_arrival(body_parent)



## Check if the entered object is our destination
func _check_arrival(node: Node3D) -> void:
	if has_arrived or was_intercepted:
		return  # Already arrived or intercepted

	print("DEBUG: Checking collision with: " + str(node.name) + " (type: " + str(node.get_class()) + ")")

	# Only check CelestialBody nodes (ignore container nodes like Orbiters, Orbits, etc.)
	if not (node is CelestialBody):
		print("  -> Skipped (not a CelestialBody)")
		return

	print("  -> Is CelestialBody, checking if destination...")

	# Check if this is the destination celestial body
	if destination_body and node == destination_body:
		has_arrived = true
		arrived_signal.emit(self.data)
		print("✓ Packet arrived at destination: " + destination_body.name)
		# Don't delete here! Let PacketManager handle cleanup during its update loop

	if source_body and node != source_body:
		was_intercepted = true
		intercept_signal.emit()
		print("Packet intercepted by another Body")



## Check if packet should be deleted (too far from camera)
func should_be_deleted(camera_position: Vector3, max_distance: float = 1000.0) -> bool:
	return current_position.distance_to(camera_position) > max_distance



#----- ----- ----- -----

#---DEBUGGING SECTION---#

#----- ----- ----- -----



## Calculate distance from packet to the initial transmission line
func get_distance_from_initial_line() -> float:
	# The packet should be moving along trajectory = (line_end - line_start).normalized()
	# So the deviation should be the perpendicular distance from the trajectory line

	# This is the same calculation as in update_position manual check:
	var point_on_line = line_start + trajectory * (current_position - line_start).dot(trajectory)
	return (current_position - point_on_line).length()

## Get percentage of journey completed along the initial line
func get_journey_progress() -> float:
	# Use current_position instead of global_position!
	var packet_offset = current_position - line_start
	var total_distance = line_end - line_start

	if total_distance.length_squared() < 0.0001:
		return 0.0

	# Project packet position onto the line
	var progress = packet_offset.dot(total_distance) / total_distance.length_squared()
	return progress * 100.0  # Return as percentage


## Debug: Print packet state at start of first update
func _debug_update_start() -> void:
	if not _debug_enabled or _update_count != 1:
		return

	print("\n=== PACKET UPDATE START ===")
	print("Initial trajectory: " + str(trajectory))
	print("Initial trajectory length: " + str(trajectory.length()))
	print("Light speed: " + str(light_speed))
	print("Line start: " + str(line_start))
	print("Line end: " + str(line_end))
	print("Expected direction: " + str((line_end - line_start).normalized()))
	print("========================\n")


## Debug: Print update details for first few frames
func _debug_update_step(delta: float) -> void:
	if not _debug_enabled or _update_count > 3:
		return

	print("Update #" + str(_update_count))
	print("  Delta: " + str(delta))
	print("  Distance traveled: " + str(distance_traveled))
	print("  Current position: " + str(current_position))
	print("  Global position: " + str(global_position))


## Enable debug output
func enable_debug() -> void:
	_debug_enabled = true


## Disable debug output
func disable_debug() -> void:
	_debug_enabled = false
