extends MeshInstance3D

## Solar plane grid that scales with simulation
## Grid spacing is based on a fraction of Earth's orbital distance (1 AU)

@onready var camera = get_viewport().get_camera_3d()

@export var grid_size := 100  # Number of grid lines in each direction
@export var step := 1  # Step between lines
@export var line_color := Color(0.3, 0.3, 0.3)

# Grid spacing in real-world units (km)
const GRID_UNIT_KM := 74.8e6 * 0.005  


func _ready():
	_generate_grid()

	# Listen for scale changes to regenerate grid
	SimulationConfig.distance_scale_changed.connect(_on_distance_scale_changed)

func _process(delta: float):
	if camera:
		var distance = global_position.distance_to(camera.global_position)
		if distance >= SimulationConfig.scale_distance(PhysicsConstants.AU) * 5:
			visible = false
		else:
			visible = true

## Generate the grid mesh based on current simulation scale
func _generate_grid():
	# Calculate grid spacing in Godot units
	var grid_spacing = SimulationConfig.scale_distance(GRID_UNIT_KM)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)

	# Draw lines parallel to X axis (running along Z)
	for x in range(-grid_size, grid_size + 1, step):
		st.set_color(line_color)
		st.add_vertex(Vector3(x * grid_spacing, 0, -grid_size * grid_spacing))
		st.set_color(line_color)
		st.add_vertex(Vector3(x * grid_spacing, 0, grid_size * grid_spacing))

	# Draw lines parallel to Z axis (running along X)
	for z in range(-grid_size, grid_size + 1, step):
		st.set_color(line_color)
		st.add_vertex(Vector3(-grid_size * grid_spacing, 0, z * grid_spacing))
		st.set_color(line_color)
		st.add_vertex(Vector3(grid_size * grid_spacing, 0, z * grid_spacing))

	var new_mesh := st.commit()
	self.mesh = new_mesh

	# Apply material
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.LIGHT_BLUE
	self.material_override = mat

## Callback when distance scale changes
func _on_distance_scale_changed(_new_scale: float):
	_generate_grid()
