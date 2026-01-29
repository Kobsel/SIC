class_name IterativeProtocol
extends RefCounted

## IterativeProtocol - Calculates trajectory to predicted target position
##
## Uses iterative approach to predict where the target will be when packet arrives
## This accounts for orbital motion during packet travel time

var lineRenderer: LineRenderer

const LIGHT_SPEED = PhysicsConstants.LIGHT_SPEED  # km/s
const MAX_ITERATIONS = 10
const CONVERGENCE_THRESHOLD = 0.01  # Godot units


## Calculate trajectory that accounts for target's future position
## Returns the normalized trajectory vector
func calculate_trajectory(from_body: CelestialBody, to_body: CelestialBody, current_time: float) -> Vector3:
	var from_pos = from_body.global_position
	var to_pos_current = to_body.global_position

	# Initial estimate: assume target is stationary
	var estimated_travel_time = from_pos.distance_to(to_pos_current) / SimulationConfig.scale_velocity(LIGHT_SPEED)
	var predicted_target_pos = to_pos_current

	# Iteratively refine the prediction
	for iteration in range(MAX_ITERATIONS):
		# Predict where target will be at arrival time
		var arrival_time = current_time + estimated_travel_time
		var new_predicted_pos = to_body.get_global_position_at_time(arrival_time)

		# Calculate new travel time to predicted position
		var distance_to_predicted = from_pos.distance_to(new_predicted_pos)
		var new_travel_time = distance_to_predicted / SimulationConfig.scale_velocity(LIGHT_SPEED)

		# Check convergence
		var time_delta = abs(new_travel_time - estimated_travel_time)
		if time_delta < CONVERGENCE_THRESHOLD:
			predicted_target_pos = new_predicted_pos
			break

		# Update estimates
		estimated_travel_time = new_travel_time
		predicted_target_pos = new_predicted_pos

	
	# Calculate final trajectory
	var trajectory = (predicted_target_pos - from_pos).normalized()

	# Debug output
	#protocol_debug(from_body, to_body, to_pos_current, predicted_target_pos, estimated_travel_time)

	return trajectory


## Calculate predicted arrival position and time
## Returns a Dictionary with {position: Vector3, time: float}
func calculate_intercept_point(from_body: CelestialBody, to_body: CelestialBody, current_time: float) -> Dictionary:
	var from_pos = from_body.global_position
	var to_pos_current = to_body.global_position

	# Initial estimate
	var estimated_travel_time = from_pos.distance_to(to_pos_current) / SimulationConfig.scale_velocity(LIGHT_SPEED)
	var predicted_target_pos = to_pos_current

	# Iterative refinement
	for iteration in range(MAX_ITERATIONS):
		var arrival_time = current_time + estimated_travel_time
		var new_predicted_pos = to_body.get_global_position_at_time(arrival_time)
		var distance_to_predicted = from_pos.distance_to(new_predicted_pos)
		var new_travel_time = distance_to_predicted / SimulationConfig.scale_velocity(LIGHT_SPEED)

		var time_delta = abs(new_travel_time - estimated_travel_time)
		if time_delta < CONVERGENCE_THRESHOLD:
			predicted_target_pos = new_predicted_pos
			estimated_travel_time = new_travel_time
			break

		estimated_travel_time = new_travel_time
		predicted_target_pos = new_predicted_pos

	return {
		"position": predicted_target_pos,
		"time": current_time + estimated_travel_time,
		"travel_time": estimated_travel_time
	}

func protocol_debug(
	from_body: CelestialBody,
	to_body: CelestialBody,
	to_pos_current: Vector3, 
	predicted_target_pos: Vector3,
	estimated_travel_time: float) -> void:
		
	print("\n=== ITERATIVE TRAJECTORY CALCULATION ===")
	print("From: " + from_body.name + " -> To: " + to_body.name)
	print("Current target pos: " + str(to_pos_current))
	print("Predicted target pos: " + str(predicted_target_pos))
	print("Distance moved: " + str(to_pos_current.distance_to(predicted_target_pos)) + " Godot units")
	print("Estimated travel time: " + str(estimated_travel_time) + " simulation seconds")
	print("========================================\n")
