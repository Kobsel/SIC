class_name DebugTransmission

extends Transmission



func _init(
	id: String, 
	byte_rate: int, 
	from: CelestialBody, 
	to: CelestialBody, 
	pm: PacketManager,
	packet_amoun: int
	):
	
	self.id = id
	self.byte_rate = byte_rate
	self.from = from
	self.to = to
	self.packet_manager = pm 

	self.packet_amount = packet_amoun
	print("PACKET_AMOUNT: " + str(packet_amount))
	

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
		var packet_data = "dummy"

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
		start_time = time
		transmitting = true
