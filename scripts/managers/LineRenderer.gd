class_name LineRenderer
extends Node

## LineRenderer - Handles 3D line visualization
##
## Responsibilities:
## - Draw lines between points in 3D space
## - Each line is a separate mesh with its own color
## - Manage multiple independent lines
## - Clear and update line displays

# Store all line mesh instances
var _line_meshes: Array[MeshInstance3D] = []


## Draw a line between two points with specified color
## Each line is created as a separate mesh instance
func draw_line(start: Vector3, end: Vector3, color: Color = Color.YELLOW) -> void:
	# Create a new mesh instance for this line
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "Line_" + str(_line_meshes.size())

	# Create immediate mesh for the line
	var immediate_mesh = ImmediateMesh.new()
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	immediate_mesh.surface_add_vertex(start)
	immediate_mesh.surface_add_vertex(end)
	immediate_mesh.surface_end()

	# Assign mesh to instance
	mesh_instance.mesh = immediate_mesh

	# Create and apply material with color
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	mesh_instance.material_override = mat

	# Add to scene and track
	add_child(mesh_instance)
	_line_meshes.append(mesh_instance)


## Draw multiple connected line segments (line strip)
func draw_lines(points: Array[Vector3], color: Color = Color.YELLOW) -> void:
	if points.size() < 2:
		push_error("LineRenderer: Need at least 2 points to draw lines")
		return

	# Create a new mesh instance for this line strip
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "LineStrip_" + str(_line_meshes.size())

	# Create immediate mesh for the line strip
	var immediate_mesh = ImmediateMesh.new()
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)

	for point in points:
		immediate_mesh.surface_add_vertex(point)

	immediate_mesh.surface_end()

	# Assign mesh to instance
	mesh_instance.mesh = immediate_mesh

	# Create and apply material with color
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	mesh_instance.material_override = mat

	# Add to scene and track
	add_child(mesh_instance)
	_line_meshes.append(mesh_instance)


## Clear all lines
func clear() -> void:
	# Remove and free all line mesh instances
	for mesh_instance in _line_meshes:
		if mesh_instance:
			mesh_instance.queue_free()
	_line_meshes.clear()


## Set visibility for all lines
func set_visible(visible: bool) -> void:
	for mesh_instance in _line_meshes:
		if mesh_instance:
			mesh_instance.visible = visible


## Get the number of active lines
func get_line_count() -> int:
	return _line_meshes.size()


## Apply coordinate offset to all drawn lines
## This is called when the solar system is recentered for floating-point precision
func apply_offset(offset_delta: Vector3) -> void:
	for mesh_instance in _line_meshes:
		if mesh_instance:
			# Move the entire mesh instance by the offset
			mesh_instance.global_position -= offset_delta
