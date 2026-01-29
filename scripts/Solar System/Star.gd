class_name Star

extends CelestialBody




func _setup_visual():
	color = Color("ce8c07")
	
	var sphere = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2
	if visual and visual is MeshInstance3D:
		visual.mesh = sphere

	var mat = StandardMaterial3D.new()  
	
	load_planet_texture()


	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 20  

	
	visual.material_override = mat
	

func _handle_label():
	if camera and label:
		
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		
		var distance = global_position.distance_to(camera.global_position)


		# Scale label based on distance
		var min_scale = 0.01
		var max_scale = SimulationConfig.scale_distance(4000000000)
		var label_scale = distance * 0.1

		label.scale = (
			Vector3.ONE *
			clamp(label_scale, min_scale, max_scale) *
			20 *
			0.15
		)

		# Position label higher when camera is farther away
		var base_height = radius * 2
		var distance_height_multiplier = clamp(distance * 0.05, 1.0, 4.0)
		label.position = Vector3(0, base_height * distance_height_multiplier, 0) 
		
