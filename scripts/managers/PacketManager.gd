class_name PacketManager
extends Node

## PacketManager - Handles packet lifecycle and transmission logic

## Responsibilities:
## - Create packets between celestial bodies
## - Update all active packets each frame (autonomous)
## - Clean up packets that are too far from camera
## - Track packet statistics


# ----- ----- ----- -----
# ----- Simulation Layer Variables -----
# ----- ----- ----- -----

var _packet_scene: PackedScene = preload("res://scenes/Packet.tscn")
var protocol = IterativeProtocol.new()

# Configuration
var max_packet_distance: float = 1000.0  # Godot units

# Simulation state 
var _active_packets: Array[Packet] = []
var time_scale: float = SimulationConfig.time_scale
var current_time: float = 0.0 
var is_paused: bool = false

# ----- ----- ----- -----
# ----- Visual Layer Variables -----
# ----- ----- ----- -----

var line_renderer: LineRenderer

# ----- ----- ----- -----
# ----- DEBUGGING VARIABLES -----
# ----- ----- ----- -----

var _total_packets_created: int = 0
var _total_packets_destroyed: int = 0



func _ready():
	protocol.lineRenderer = line_renderer



func _physics_process(delta: float):
	# Autonomous update - no external call needed!
	update_all_packets(delta, time_scale, is_paused)



## Create and transmit a packet from one body to another
func create_packet(
	data: String,
	from_body: CelestialBody, 
	to_body: CelestialBody, 
	current_time: float, 
	should_draw_line: bool = false, 
	color: Color = Color("ce8c07"),
	line_color: Color = Color.ORANGE
	) -> Packet:
		
	if not from_body or not to_body:
		push_error("PacketManager: Cannot create packet - invalid bodies")
		return null

	# Store initial positions (snapshot at transmission time)
	var from_pos = from_body.global_position
	var to_pos = to_body.global_position
	var relative_distance = to_pos - from_pos
	
	# Instantiate packet
	var packet = _packet_scene.instantiate() as Packet

	
	var trajectory = protocol.calculate_trajectory(
		from_body,
		to_body,
		current_time
		)

	# Calculate intercept point (always needed for line_end)
	var transmitt_information = protocol.calculate_intercept_point(
		from_body,
		to_body,
		current_time
	)
	var target_position = transmitt_information["position"]
	packet.line_end = target_position

	# Draw trajectory line if requested and line_renderer is available
	if should_draw_line and line_renderer:
		line_renderer.draw_line(from_pos, target_position, line_color)
		
	
	# Set color BEFORE adding to tree (so _ready() can use it in _setup_visual())
	packet.color = color
	packet.data = data
	packet.trajectory = trajectory
	packet.line_start = from_pos
	packet.destination_body = to_body
	packet.source_body = from_body

	# Add to scene tree (triggers _ready() which calls _setup_visual())
	add_child(packet)

	# Now configure position (requires being in tree for global_position)
	packet.global_position = from_pos
	packet.current_position = from_pos

	# Track packet
	_active_packets.append(packet)
	_total_packets_created += 1

	# Debug output
	#_print_transmission_info(from_body.name, to_body.name, from_pos, to_pos, trajectory, relative_distance)

	return packet



## Update all active packets
func update_all_packets(delta: float, time_scale: float, is_paused: bool) -> void:
	# Update positions
	for packet in _active_packets:
		packet.update_position(delta, time_scale, is_paused)

	# Clean up intercepted packets
	cleanup_intercepted_packets()


## Apply coordinate offset to all active packets
## This is called when the solar system is recentered for floating-point precision
func apply_offset(offset_delta: Vector3) -> void:
	
	
	for packet in _active_packets:
		# Offset the packet's reference positions
		packet.line_start -= offset_delta
		packet.line_end -= offset_delta
		packet.current_position -= offset_delta
		packet.previous_position -= offset_delta
		packet.global_position -= offset_delta



## Clean up packets that have arrived at their destination
func cleanup_intercepted_packets() -> void:
	var packets_to_remove: Array[Packet] = []

	for packet in _active_packets:
		if packet.arrived() or packet.intercepted():
			destroy_packet(packet)



## Clean up packets that are too far from camera
func cleanup_distant_packets(camera_position: Vector3) -> void:
	var packets_to_remove: Array[Packet] = []

	for packet in _active_packets:
		if packet.should_be_deleted(camera_position, max_packet_distance):
			packets_to_remove.append(packet)

	for packet in packets_to_remove:
		destroy_packet(packet)



## Destroy a specific packet
func destroy_packet(packet: Packet) -> void:
	if packet in _active_packets:
		_active_packets.erase(packet)
		packet.queue_free()
		#DEBUG
		_total_packets_destroyed += 1



## Get number of currently active packets
func get_active_packet_count() -> int:
	return _active_packets.size()



#----- ----- ----- -----

#---DEBUGGING SECTION---#

#----- ----- ----- -----



## Get packet statistics
func get_statistics() -> Dictionary:
	return {
		"active_packets": _active_packets.size(),
		"total_created": _total_packets_created,
		"total_destroyed": _total_packets_destroyed,
		"lifetime_packets": _total_packets_created - _total_packets_destroyed
	}


## Print statistics to console
func print_statistics() -> void:
	var stats = get_statistics()
	print("\n=== PACKET MANAGER STATISTICS ===")
	print("Active packets: " + str(stats.active_packets))
	print("Total created: " + str(stats.total_created))
	print("Total destroyed: " + str(stats.total_destroyed))
	print("================================\n")


## Debug: Print transmission info
func _print_transmission_info(
	from_name: String, 
	to_name: String, 
	from_pos: Vector3, 
	to_pos: Vector3, 
	trajectory: Vector3, 
	distance_vec: Vector3
	) -> void:
	print("\n=== PACKET TRANSMISSION ===")
	print("From: " + from_name + " -> To: " + to_name)
	print("  Origin position: " + str(from_pos))
	print("  Target position: " + str(to_pos))
	print("  Distance: " + str(distance_vec.length()) + " Godot units")
	print("  Trajectory: " + str(trajectory))
	print("  Trajectory length: " + str(trajectory.length()))
	print("===========================\n")



## Future: Queue a transmission with delay
func queue_transmission(from_name: String, to_name: String, delay: float, body_registry: BodyRegistry) -> void:
	# TODO: Implement transmission queue with delays
	pass
