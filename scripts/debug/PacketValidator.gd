class_name PacketValidator
extends RefCounted

## PacketValidator - Validates packet travel times against expected light-speed calculations
##
## Tracks packets from transmission to arrival and compares actual travel time
## with theoretical light-speed travel time based on initial distance

class PacketTracker:
	var packet: Packet
	var source_name: String
	var target_name: String
	var target_position: Vector3
	var transmission_time: float = 0.0
	var initial_distance: float = 0.0  # Distance at transmission (Godot units)
	var expected_duration: float = 0.0  # Expected travel time (simulation seconds)
	var arrival_threshold: float = 0.5  # How close to target counts as "arrived" (Godot units)
	var has_arrived: bool = false
	var actual_duration: float = 0.0
	var previous_distance_traveled: float = 0.0  # For interpolation

	func _init(pkt: Packet, src: String, tgt_name: String, tgt: Vector3, sim_time: float):
		packet = pkt
		source_name = src
		target_name = tgt_name
		target_position = tgt
		transmission_time = sim_time

		# Calculate initial distance and expected duration
		initial_distance = (packet.line_end - packet.line_start).length()
		expected_duration = initial_distance / packet.light_speed

		print("\n=== PACKET TRANSMISSION TRACKED ===")
		print("Route: " + source_name + " -> " + target_name)
		print("Initial distance: " + str(initial_distance) + " Godot units")
		print("Light speed: " + str(packet.light_speed) + " Godot units/s")
		print("Expected travel time: " + str(expected_duration) + " simulation seconds")
		print("===================================\n")


var trackers: Array[PacketTracker] = []


## Register a packet for travel time validation
func register_packet(packet: Packet, source_name: String, target_name: String, target_position: Vector3, simulation_time: float) -> void:
	var tracker = PacketTracker.new(packet, source_name, target_name, target_position, simulation_time)
	trackers.append(tracker)


## Update all tracked packets and check for arrivals
func update(simulation_time: float, delta: float, time_scale: float) -> void:
	for tracker in trackers:
		if tracker.has_arrived:
			continue

		var current_distance = tracker.packet.distance_traveled
		var previous_distance = tracker.previous_distance_traveled

		# Check if packet crossed the destination this frame
		# Previous frame: distance < initial_distance
		# Current frame: distance >= initial_distance
		if current_distance >= tracker.initial_distance and previous_distance < tracker.initial_distance:
			tracker.has_arrived = true

			# Interpolate to find the exact time within this frame when packet reached destination
			# How much of this frame's movement was needed to reach the destination?
			var distance_this_frame = current_distance - previous_distance
			var distance_needed = tracker.initial_distance - previous_distance
			var fraction_of_frame = distance_needed / distance_this_frame if distance_this_frame > 0 else 1.0

			# Calculate exact arrival time by going back a fraction of this frame
			var frame_duration = delta * time_scale
			var interpolated_time = simulation_time - frame_duration * (1.0 - fraction_of_frame)
			tracker.actual_duration = interpolated_time - tracker.transmission_time

			_report_arrival(tracker)

		# Store current distance for next frame's comparison
		tracker.previous_distance_traveled = current_distance


## Report packet arrival and compare with expected time
func _report_arrival(tracker: PacketTracker) -> void:
	var error_percent = abs(tracker.actual_duration - tracker.expected_duration) / tracker.expected_duration * 100
	var error_seconds = tracker.actual_duration - tracker.expected_duration

	print("\n=== PACKET ARRIVAL ===")
	print("Route: " + tracker.source_name + " -> " + tracker.target_name)
	print("Expected duration: " + str(tracker.expected_duration) + " simulation seconds")
	print("Actual duration: " + str(tracker.actual_duration) + " simulation seconds")
	print("Error: " + str(error_percent) + "% (" + str(error_seconds) + " seconds)")
	print("")
	print("Distance metrics:")
	print("  Initial distance: " + str(tracker.initial_distance) + " Godot units")
	print("  Distance traveled: " + str(tracker.packet.distance_traveled) + " Godot units")
	print("  Distance to initial target pos: " + str(tracker.packet.current_position.distance_to(tracker.packet.line_end)) + " Godot units")
	print("  Distance to current target pos: " + str(tracker.packet.current_position.distance_to(tracker.target_position)) + " Godot units")

	# Check if packet stayed on trajectory
	var deviation = tracker.packet.get_distance_from_initial_line()
	print("  Trajectory deviation: " + str(deviation) + " Godot units")

	# Calculate real-time elapsed
	var real_time_elapsed = tracker.actual_duration / SimulationConfig.time_scale
	print("")
	print("Real-time elapsed: " + str(real_time_elapsed) + " seconds")
	print("======================\n")


## Get validation report for all packets
func get_report() -> String:
	var report = "\n=== PACKET VALIDATION REPORT ===\n"

	if trackers.size() == 0:
		report += "No packets tracked.\n"
		return report

	var arrived_count = 0
	var total_error = 0.0

	for tracker in trackers:
		report += "\n" + tracker.source_name + " -> " + tracker.target_name + ":\n"

		if tracker.has_arrived:
			arrived_count += 1
			var error_percent = abs(tracker.actual_duration - tracker.expected_duration) / tracker.expected_duration * 100
			total_error += error_percent

			report += "  Status: ARRIVED\n"
			report += "  Expected: " + str(tracker.expected_duration) + " sim seconds\n"
			report += "  Actual: " + str(tracker.actual_duration) + " sim seconds\n"
			report += "  Error: " + str(error_percent) + "%\n"
		else:
			report += "  Status: IN TRANSIT\n"
			var progress = tracker.packet.get_journey_progress()
			report += "  Progress: " + str(progress) + "%\n"

	report += "\n--- SUMMARY ---\n"
	report += "Total packets: " + str(trackers.size()) + "\n"
	report += "Arrived: " + str(arrived_count) + "\n"
	report += "In transit: " + str(trackers.size() - arrived_count) + "\n"

	if arrived_count > 0:
		var avg_error = total_error / arrived_count
		report += "Average error: " + str(avg_error) + "%\n"

	report += "================================\n"
	return report


## Set arrival threshold for all future packets
func set_arrival_threshold(threshold: float) -> void:
	for tracker in trackers:
		tracker.arrival_threshold = threshold


## Remove tracker for a specific packet (e.g., when packet is destroyed)
func unregister_packet(packet: Packet) -> void:
	for i in range(trackers.size() - 1, -1, -1):
		if trackers[i].packet == packet:
			trackers.remove_at(i)
