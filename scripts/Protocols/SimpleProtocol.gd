class_name SimpleProtocol
extends RefCounted

func calculate_trajectory(from_body: CelestialBody, to_body: CelestialBody):
	# Store initial positions (snapshot at transmission time)
	var from_pos = from_body.global_position
	var to_pos = to_body.global_position
	var relative_distance = to_pos - from_pos
	var trajectory = relative_distance.normalized()
	
	return trajectory
