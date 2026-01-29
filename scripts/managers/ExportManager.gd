class_name ExportManager
extends RefCounted

## ExportManager - Handles exporting solar system scenes to JSON files
##
## Responsibilities:
## - Convert CelestialBody scene hierarchy to JSON dictionary
## - Reverse-scale simulation units back to real-world units (km, kg)
## - Save scenarios to JSON files
## - All methods are static - no instantiation required

# Handles conversion of solar system into JSON data of form:
#{
				#"name": "Earth",
				#"radius": 6371.0,
				#"mass": 5.972e24,
				#"color": "#6B93D6",
				#"orbital_elements": {
					#"semi_major_axis": 149.6e6,
					#"eccentricity": 0.017,
					#"inclination": 0.0,
					#"argument_of_periapsis": 0.0,
					#"longitude_ascending_node": 0.0,
					#"mean_anomaly": 0.0
				#},
				#"physical_properties": {
					#"has_atmosphere": true,
					#"communication_capable": true,
					#"surface_color": "#6B93D6",
					#"atmosphere_color": "#87CEEB"
				#},
				#"satellites": [
					#{
						#"name": "ISS",
						#"id": "0001",
						#"radius": 0.5,
						#"mass": 420000.0,
						#"color": "#6B9FFF",
						#"orbital_elements": {
							#"semi_major_axis": 6771.0,
							#"eccentricity": 0.0,
							#"inclination": 51.6,
							#"argument_of_periapsis": 0.0,
							#"longitude_ascending_node": 0.0
						#}
					#}
				#],
				#"moons": [
					#{
						#"name": "Moon",
						#"radius": 1737.4,
						#"mass": 7.342e22,
						#"color": "#C0C0C0",
						#"orbital_elements": {
							#"semi_major_axis": 384400,
							#"eccentricity": 0.055,
							#"inclination": 5.1,
							#"argument_of_periapsis": 0.0,
							#"longitude_ascending_node": 0.0,
							#"mean_anomaly": 0.0
						#},
						#"physical_properties": {
							#"has_atmosphere": false,
							#"communication_capable": true,
							#"surface_color": "#C0C0C0"
						#}
					#}
				#]
			#},



## Convert a single CelestialBody (and its children) to a Dictionary
static func to_json(root_body: CelestialBody) -> Dictionary:

	var body_data: Dictionary = {}
	body_data["name"] = root_body.name

	# Reverse scale physical properties back to real-world units (km, kg)
	body_data["radius"] = SimulationConfig.reverse_scale_radius(root_body.radius)
	body_data["mass"] = SimulationConfig.reverse_scale_mass(root_body.mass)

	# Convert Color to hex string format (with # prefix)
	body_data["color"] = "#" + root_body.color.to_html(false)

	# Extract orbital elements (angles are already in degrees, no scaling needed)
	var orbital_paramters: Dictionary = {}
	orbital_paramters["semi_major_axis"] = SimulationConfig.reverse_scale_distance(root_body.orbit.a)
	orbital_paramters["eccentricity"] = root_body.orbit.e  # Dimensionless ratio, no scaling
	orbital_paramters["inclination"] = root_body.orbit.inclination_deg
	orbital_paramters["argument_of_periapsis"] = root_body.orbit.omega_deg
	orbital_paramters["longitude_ascending_node"] = root_body.orbit.big_omega_deg
	orbital_paramters["mean_anomaly"] = 0.0  # Export initial epoch position

	# Convert true anomaly from radians to degrees for export
	if root_body.current_true_anomaly != null:
		orbital_paramters["true_anomaly"] = rad_to_deg(root_body.current_true_anomaly)
	else:
		orbital_paramters["true_anomaly"] = 0.0
	
	body_data["orbital_elements"] = orbital_paramters

	# Recursively export moons
	var moons: Array[Dictionary] = []
	for moon in root_body.orbiting_bodies:
		moons.append(to_json(moon))
	body_data["moons"] = moons

	# Recursively export satellites
	var satellites: Array[Dictionary] = []
	for satellite in root_body.satellites:
		satellites.append(to_json(satellite))
	body_data["satellites"] = satellites

	return body_data


## Convert entire scene hierarchy to Dictionary with "planets" array
static func convert_scene_to_dictionary(root_body: CelestialBody) -> Dictionary:

	var system: Array[Dictionary] = []
	var system_dict: Dictionary = {}

	for planet in root_body.orbiting_bodies:
		system.append(to_json(planet))

	system_dict["planets"] = system

	return system_dict


## Convert scene hierarchy to formatted JSON string
static func convert_to_json(root_body: CelestialBody) -> String:
	var dict = convert_scene_to_dictionary(root_body)
	var json_data = JSON.stringify(dict, "\t")

	return json_data


## Save scenario to JSON file
## Returns true if successful, false otherwise
static func save_scenario(root_body: CelestialBody, save_name: String) -> bool:

	var json_string = convert_to_json(root_body)

	var path = "res://saves/" + save_name + ".json"

	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()
		print("File created: ", path)
		return true
	else:
		push_error("Failed to create file: " + path)
		return false
