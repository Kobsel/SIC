class_name DataManager
extends RefCounted

## DataManager - Handles loading and parsing of celestial body data from JSON files
##
## Responsibilities:
## - Load JSON files from disk
## - Parse and validate JSON structure
## - Provide type-safe access to body data
## - Handle errors gracefully



# Result type for load operations
class LoadResult:
	var success: bool = false
	var data: Variant = null
	var error_message: String = ""

	func _init(is_success: bool, loaded_data: Variant = null, error: String = ""):
		success = is_success
		data = loaded_data
		error_message = error



# Satellite data structure
class SatelliteData:
	var name: String
	var id: String
	var radius: float
	var mass: float
	var color: Color
	var orbital_elements: Dictionary

	func _init(raw_data: Dictionary):
		name = raw_data.get("name", "Unknown")
		id = raw_data.get("id", "0000")
		radius = raw_data.get("radius", 0.01)  # Default to 10m
		mass = raw_data.get("mass", 1000.0)  # Default to 1000kg
		color = raw_data.get("color", Color.WHITE)
		orbital_elements = raw_data.get("orbital_elements", {})

	func get_semi_major_axis() -> float:
		return orbital_elements.get("semi_major_axis", 10.0)

	func get_eccentricity() -> float:
		return orbital_elements.get("eccentricity", 0.0)

	func get_inclination() -> float:
		return orbital_elements.get("inclination", 0.0)

	func get_argument_of_periapsis() -> float:
		return orbital_elements.get("argument_of_periapsis", 0.0)

	func get_longitude_ascending_node() -> float:
		return orbital_elements.get("longitude_ascending_node", 0.0)

	func get_true_anomaly() -> float:
		return orbital_elements.get("true_anomaly", 0.0)


# Validated body data structure
class CelestialBodyData:
	var name: String
	var radius: float
	var mass: float
	var color: String
	var orbital_elements: Dictionary
	var physical_properties: Dictionary
	var moons: Array = []
	var satellites: Array = []

	func _init(raw_data: Dictionary):
		name = raw_data.get("name", "Unknown")
		radius = raw_data.get("radius", 1.0)
		mass = raw_data.get("mass", 1.0)
		color = raw_data.get("color", "#FFFFFF")
		orbital_elements = raw_data.get("orbital_elements", {})
		physical_properties = raw_data.get("physical_properties", {})

		# Parse moons recursively
		if raw_data.has("moons"):
			for moon_data in raw_data.moons:
				moons.append(CelestialBodyData.new(moon_data))

		# Parse satellites
		if raw_data.has("satellites"):
			for satellite_data in raw_data.satellites:
				satellites.append(SatelliteData.new(satellite_data))

	func get_semi_major_axis() -> float:
		return orbital_elements.get("semi_major_axis", 10.0)

	func get_eccentricity() -> float:
		return orbital_elements.get("eccentricity", 0.0)

	func get_inclination() -> float:
		return orbital_elements.get("inclination", 0.0)

	func get_argument_of_periapsis() -> float:
		return orbital_elements.get("argument_of_periapsis", 0.0)

	func get_longitude_ascending_node() -> float:
		return orbital_elements.get("longitude_ascending_node", 0.0)

	func get_true_anomaly() -> float:
		return orbital_elements.get("true_anomaly", 0.0)

	func has_moons() -> bool:
		return moons.size() > 0

	func has_satellites() -> bool:
		return satellites.size() > 0



## Load celestial body data from JSON file
## Returns LoadResult with success status and data/error
static func load_system_data(file_path: String) -> LoadResult:
	# Attempt to open file
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		return LoadResult.new(false, null, "Failed to open file: " + file_path)

	# Read file contents
	var json_string = file.get_as_text()
	file.close()

	if json_string.is_empty():
		return LoadResult.new(false, null, "File is empty: " + file_path)
		
	# Parse JSON
	var json_parser = JSON.new()
	var parse_result = json_parser.parse(json_string)

	if parse_result != OK:
		var error_msg = "JSON parsing failed at line %d: %s" % [
			json_parser.get_error_line(),
			json_parser.get_error_message()
		]
		return LoadResult.new(false, null, error_msg)

	var data = json_parser.data



	# Validate structure
	if not data is Dictionary:
		return LoadResult.new(false, null, "Root JSON element must be an object")

	if not data.has("planets"):
		return LoadResult.new(false, null, "JSON must contain 'planets' array")

	if not data.planets is Array:
		return LoadResult.new(false, null, "'planets' must be an array")

	return LoadResult.new(true, data)



## Load and parse body data into typed structures
static func load_bodies(file_path: String) -> LoadResult:
	var load_result = load_system_data(file_path)

	if not load_result.success:
		return load_result

	# Parse into typed structures
	var body_data_list: Array[CelestialBodyData] = []

	for planet_dict in load_result.data.planets:
		if not planet_dict is Dictionary:
			print("Warning: Skipping invalid planet data (not a dictionary)")
			continue

		var body_data = CelestialBodyData.new(planet_dict)
		body_data_list.append(body_data)

	return LoadResult.new(true, body_data_list)



## Get list of all body names from file (useful for debugging)
static func get_body_names(file_path: String) -> Array[String]:
	var result = load_system_data(file_path)
	var names: Array[String] = []

	if not result.success:
		return names

	for planet in result.data.planets:
		if planet.has("name"):
			names.append(planet.name)

	return names

## Load default system data (from test_data.json)
static func load_default_system() -> LoadResult:
	return load_bodies("res://saves/test_entire_solar.json")




### Validate that a body data dictionary has required fields
#static func validate_body_data(body_data: Dictionary) -> bool:
	#var required_fields = ["name", "radius", "mass", "orbital_elements"]
#
	#for field in required_fields:
		#if not body_data.has(field):
			#print("Validation failed: Missing required field '" + field + "'")
			#return false
#
	## Validate orbital elements
	#if not body_data.orbital_elements is Dictionary:
		#print("Validation failed: orbital_elements must be a dictionary")
		#return false
#
	#var required_orbital = ["semi_major_axis", "eccentricity"]
	#for field in required_orbital:
		#if not body_data.orbital_elements.has(field):
			#print("Validation failed: Missing orbital element '" + field + "'")
			#return false
#
	#return true
