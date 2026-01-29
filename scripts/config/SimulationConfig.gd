extends Node

## SimulationConfig - Singleton for managing dynamic simulation parameters
##
## Provides runtime-adjustable scaling factors for distance, mass, velocity, and time.
## Access via SimulationConfig (autoload singleton)

# Note: This script does not use class_name to avoid collision with autoload name
# Access this singleton via: SimulationConfig.distance_scale, SimulationConfig.set_time_scale(), etc.

# Dynamic scaling parameters (can be changed at runtime)
var distance_scale: float = 0.00001  
var time_scale: float = 1  # Simulation speed multiplier

# Default values for reset
const DISTANCE_SCALE_DEFAULT: float = 0.00001   
const TIME_SCALE_DEFAULT: float = 1.0  

var camera_movement_speed: float = 10  #In percentage of lightspeed (default 10% of c)

## Get derived mass scale (cubic relationship with distance)
func get_mass_scale() -> float:
	return pow(distance_scale, 3)


## Get derived velocity scale
func get_velocity_scale() -> float:
	# Velocity = distance/time
	# NOTE: time_scale not included here - it's applied dynamically in update functions
	return distance_scale


## Scale real-world distance (km) to simulation units
func scale_distance(km: float) -> float:
	return km * distance_scale


## Scale real-world radius (km) to simulation units
func scale_radius(km: float) -> float:
	return km * distance_scale


## Scale real-world mass (kg) to simulation units
func scale_mass(kg: float) -> float:
	return kg * get_mass_scale()


## Scale real-world velocity (km/s) to simulation units
func scale_velocity(km_per_s: float) -> float:
	return km_per_s * get_velocity_scale()

func scale_byte_rate(byte_per_s: float) -> float:
	return byte_per_s / time_scale

## Signal emitted when distance scale changes
signal distance_scale_changed(new_scale: float)

## Set distance scale at runtime (updates all derived scales)
func set_distance_scale(new_scale: float) -> void:
	if new_scale <= 0:
		push_error("SimulationConfig: Distance scale must be positive")
		return
	distance_scale = new_scale
	print("Distance scale updated to: " + str(distance_scale))
	distance_scale_changed.emit(new_scale)


## Set time scale at runtime
func set_time_scale(new_scale: float) -> void:
	if new_scale <= 0:
		push_error("SimulationConfig: Time scale must be positive")
		return
	time_scale = new_scale
	print("Time scale updated to: " + str(time_scale))


## Reset scales to default values
func reset_to_defaults() -> void:
	distance_scale = DISTANCE_SCALE_DEFAULT
	time_scale = TIME_SCALE_DEFAULT
	print("Scales reset to defaults")


## Reverse scaling - Convert simulation units back to real-world units
## Used by ExportManager to extract data from the scene

## Reverse scale distance (simulation units -> km)
func reverse_scale_distance(simulation_units: float) -> float:
	return simulation_units / distance_scale


## Reverse scale radius (simulation units -> km)
func reverse_scale_radius(simulation_units: float) -> float:
	return simulation_units / distance_scale


## Reverse scale mass (simulation units -> kg)
func reverse_scale_mass(simulation_units: float) -> float:
	return simulation_units / get_mass_scale()


## Reverse scale velocity (simulation units -> km/s)
func reverse_scale_velocity(simulation_units: float) -> float:
	return simulation_units / get_velocity_scale()


## Reverse scale byte rate (simulation units -> bytes/s)
func reverse_scale_byte_rate(simulation_units: float) -> float:
	return simulation_units * time_scale


## Format a float value as scientific notation string
## Parameters:
##   value: The float value to format
##   precision: Number of decimal places (default 3)
## Returns: String in format "1.234e+05"
func to_scientific_notation(value: float, precision: int = 3) -> String:
	if value == 0.0:
		return "0.0"

	# Calculate exponent
	var exponent = floor(log(abs(value)) / log(10))

	# Calculate mantissa (the coefficient)
	var mantissa = value / pow(10, exponent)

	# Format mantissa with specified precision
	var format_string = "%." + str(precision) + "f"
	var mantissa_str = format_string % mantissa

	# Build the scientific notation string
	var sign = "+" if exponent >= 0 else ""
	return mantissa_str + "e" + sign + str(int(exponent))
