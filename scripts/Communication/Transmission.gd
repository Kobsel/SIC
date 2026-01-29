class_name Transmission

extends Node3D

# Representation of a Data Transmission.
# Is called by Protocols and Network Nodes
# Responsible for delegating data to packets

var id: String
var from: CelestialBody
var to: CelestialBody

var data: String
var segmentized_data: Array[String]
var received_packets: float = 0
var intercepted_packets: float = 0
# Transmission configuration
var byte_rate: int = 10
	  # Unit in Byte per second
var packet_size: int = 1    # Unit in Byte
var packet_amount: float
var send_packets: float = 0

# Logic variables
var frame: float = 0
var transmitting: bool
var start_time: float
var pause_simulation: bool = false  # Will be synced by solar_system


#New approach variables
var packet_distance: float
var light_speed: float
var frame_time: float
var frame_rate: int = 60
var light_frame: float = 0.0

var packet_distance_accumulation: float = 0.0

# Visual
var packet_manager: PacketManager  # Reference to the scene's PacketManager
var packet_default_color: Color = Color("ce8c07")
var line_color = Color.WHITE

# Track first packet for line clearing
var first_packet: Packet = null

signal packet_received_signal(data: String)
signal transmission_terminated(id: String)
signal transmission_finished()

func _init(id: String, byte_rate: int, packet_size: int, from: CelestialBody, to: CelestialBody, data: String, pm: PacketManager):
	
	self.id = id
	self.byte_rate = byte_rate
	self.packet_size = packet_size
	self.from = from
	self.to = to
	self.data = data
	self.packet_manager = pm  # Use the existing PacketManager from the scene

	var byte_sum = data.length()
	packet_amount = byte_sum / packet_size
	print("PACKET_AMOUNT: " + str(packet_amount))
	
	segmentized_data = segmentize(data)
	print("DATA_SEG: " + str(segmentized_data))

	#----NEW APROACH----
	light_speed = SimulationConfig.scale_velocity(PhysicsConstants.LIGHT_SPEED)
	packet_distance = light_speed / byte_rate
	frame_time = SimulationConfig.time_scale / frame_rate
	light_frame = light_speed * frame_time
	
	print("----transmission init data----")
	print("frame_time: "+ str(frame_time))
	print("light_frame: " + str(light_frame))
	
	# Adding Transmission to designated NetworkNodes
	if from is Satellite and from.network_node:
		from.network_node.add_outgoing_transmission(self)
	
	if to is Satellite and to.network_node:
		to.network_node.add_incoming_transmission(self)

func _ready():
	pass

func _physics_process(delta: float) -> void:


	if not transmitting:
		return
	if pause_simulation:
		return

	frame += 1

	var should_draw = false
	var color = Color.YELLOW

	# Add this frame's light travel distance to accumulation
	packet_distance_accumulation += light_frame

	# Calculate how many complete packets fit in the accumulated distance
	var packets_this_frame = int(floor(packet_distance_accumulation / packet_distance))


	for i in range(1, packets_this_frame + 1):

		if send_packets >= packet_amount:
			break

		if segmentized_data.is_empty():
			break

		# Only draw line for the very first packet
		if send_packets == 0:
			should_draw = true
		else:
			should_draw = false

		# First packet is red with line, others are yellow
		if i == 1:
			color = Color.RED
			line_color = Color.ORANGE
		else:
			color = packet_default_color

		# Create packets for this frame
		var packet_data = segmentized_data.pop_front()

		var packet = packet_manager.create_packet(
						packet_data,
						from,
						to,
						start_time,
						should_draw,
						color,
						line_color
						)

		

		# Shift packets accordingly
		# Packet 0 is furthest along, packet N is closest to source
		var trajectory = packet.trajectory.normalized()
		var shift = packet_distance_accumulation - i * packet_distance  # Each packet is spaced by packet_distance
		var trajectory_shift = trajectory * shift
		packet.global_position = packet.line_start + trajectory_shift
		packet.distance_traveled = shift

		send_packets += 1

		packet.arrived_signal.connect(packet_received)
		packet.intercept_signal.connect(packet_intercepted)
		

	# Subtract the distance used by packets sent this frame, keep remainder for next frame
	packet_distance_accumulation -= packets_this_frame * packet_distance

	## Check if first packet has been destroyed and clear its line
	#if first_packet and not is_instance_valid(first_packet):
		## First packet was destroyed, clear the line via PacketManager
		#if packet_manager and packet_manager.line_renderer:
			#packet_manager.line_renderer.clear()
		#first_packet = null

	# Check if all packets have been sent (but may still be in transit)
	if send_packets >= packet_amount:
		transmitting = false
		print("All " + str(send_packets) + " packets sent. Waiting for delivery...")
		
	

	
	
func start(time: float):
	
	if not transmitting:
		send_packets = 0.0
		segmentized_data = segmentize(data)
		start_time = time
		transmitting = true
	
func segmentize(data: String) -> Array[String]:
	
	var result: Array[String] = []
	
	#Asumption is that one Character is equal to one byte of Data (Using ASCII)
	for i in range(0, data.length(), packet_size):
		var chunk = data.substr(i, packet_size)
		result.append(chunk)
		
	return result


# This is an unfinished function DO NOT USE
# Yet to be seen if this function should even be here
func target_in_sight(time: float) -> bool:
	
	var source_current_pos = from.global_position
	var target_expected_pos = packet_manager.protocol.calculate_intercept_point(from, to, time)
	
	# Raycasting querry
	
	var space_state = get_world_3d().direct_space_state

	var query = PhysicsRayQueryParameters3D.create(source_current_pos, target_expected_pos)

	var result = space_state.intersect_ray(query)
	
	return false

func packet_received(data: String):
	received_packets += 1
	packet_received_signal.emit(data)

	# Check if all packets have been received
	if received_packets + intercepted_packets >= packet_amount:
		transmission_over()

func packet_intercepted():
	intercepted_packets += 1

	# Check if all packets have been accounted for (received or intercepted)
	if received_packets + intercepted_packets >= packet_amount:
		transmission_over()

func transmission_over():
	print("------TRANSMISSION COMPLETE-------")
	print("Received: " + str(received_packets))
	print("Intercepted: " + str(intercepted_packets))
	if packet_manager and packet_manager.line_renderer:
		packet_manager.line_renderer.clear()
	transmission_finished.emit()
	


func delete():
	# Clear the transmission line
	if packet_manager and packet_manager.line_renderer:
		packet_manager.line_renderer.clear()
	transmission_terminated.emit(id)
	queue_free()
