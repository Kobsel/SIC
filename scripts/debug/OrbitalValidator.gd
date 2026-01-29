class_name OrbitalValidator
extends RefCounted

## OrbitalValidator - Tracks orbital periods and validates against real-world data
## Note: Access SimulationConfig via instance since this is RefCounted, not Node

# Tracks orbital periods by measuring actual simulation time for complete orbits

class OrbitTracker:
	var body_name: String
	var parent_body: CelestialBody
	var expected_period_days: float
	var start_position: Vector3
	var start_time: float = 0.0
	var completed_orbits: int = 0
	var measured_periods: Array[float] = []
	var last_angle: float = 0.0
	var total_angle_traveled: float = 0.0
	var initialized: bool = false

	func _init(name: String, parent: CelestialBody, period: float):
		body_name = name
		parent_body = parent
		expected_period_days = period

var trackers: Dictionary = {}  # body_name -> OrbitTracker

# Real-world orbital periods in days
const REAL_PERIODS = {
	"Mercury": 88.0,
	"Venus": 224.7,
	"Earth": 365.25,
	"Mars": 687.0,
	"Moon": 27.3,
	"Phobos": 0.32
}

func _init():
	pass

func register_body(body: CelestialBody, parent: CelestialBody):
	if REAL_PERIODS.has(body.name):
		var tracker = OrbitTracker.new(
			body.name,
			parent,
			REAL_PERIODS[body.name]
		)
		tracker.start_position = body.global_position
		trackers[body.name] = tracker
		print("OrbitalValidator: Tracking " + body.name + " around " + parent.name + " (expected period: " + str(tracker.expected_period_days) + " days)")

func update(body: CelestialBody, simulation_time: float):
	if not trackers.has(body.name):
		return

	var tracker = trackers[body.name]

	# Calculate current angle from parent body
	var parent_pos = tracker.parent_body.global_position
	var body_pos = body.global_position
	var parent_to_body = body_pos - parent_pos
	var current_angle = atan2(parent_to_body.z, parent_to_body.x)

	# Initialize on first update
	if not tracker.initialized:
		tracker.last_angle = current_angle
		tracker.start_time = simulation_time
		tracker.initialized = true
		print("Initialized tracking for " + tracker.body_name + " at angle: " + str(rad_to_deg(current_angle)))
		return

	# Calculate angle change
	var angle_delta = current_angle - tracker.last_angle

	# Handle angle wrapping (-π to π)
	if angle_delta > PI:
		angle_delta -= TAU
	elif angle_delta < -PI:
		angle_delta += TAU

	# Accumulate total angle traveled
	tracker.total_angle_traveled += abs(angle_delta)

	# Check if completed a full orbit (2π radians)
	if tracker.total_angle_traveled >= TAU:
		var period_seconds = simulation_time - tracker.start_time
		var period_days = period_seconds / (24 * 3600)

		tracker.measured_periods.append(period_days)
		tracker.completed_orbits += 1

		# Report
		if tracker.completed_orbits <= 1:
			var error_percent = abs(period_days - tracker.expected_period_days) / tracker.expected_period_days * 100
			var time_scale = SimulationConfig.time_scale
			print("\n=== ORBIT COMPLETED ===")
			print("Body: " + tracker.body_name)
			print("Orbit #: " + str(tracker.completed_orbits))
			print("Expected: " + str(tracker.expected_period_days) + " days")
			print("Measured: " + str(period_days) + " days")
			print("Error: " + str(error_percent) + "%")
			print("Simulation time: " + str(simulation_time) + "s")
			print("Real time elapsed: " + str(simulation_time / time_scale) + "s")
			print("=======================\n")

		# Reset for next orbit
		tracker.total_angle_traveled -= TAU
		tracker.start_time = simulation_time

	tracker.last_angle = current_angle

func get_report() -> String:
	var report = "\n=== ORBITAL VALIDATION REPORT ===\n"

	for body_name in trackers.keys():
		var tracker = trackers[body_name]
		report += "\n" + body_name + ":\n"
		report += "  Expected period: " + str(tracker.expected_period_days) + " days\n"
		report += "  Completed orbits: " + str(tracker.completed_orbits) + "\n"

		if tracker.measured_periods.size() > 0:
			var avg_period = 0.0
			for period in tracker.measured_periods:
				avg_period += period
			avg_period /= tracker.measured_periods.size()

			var error_percent = abs(avg_period - tracker.expected_period_days) / tracker.expected_period_days * 100
			report += "  Average measured: " + str(avg_period) + " days\n"
			report += "  Average error: " + str(error_percent) + "%\n"
		else:
			report += "  No complete orbits yet\n"

		report += "  Progress: " + str(tracker.total_angle_traveled / TAU * 100) + "%\n"

	report += "\n================================\n"
	return report
