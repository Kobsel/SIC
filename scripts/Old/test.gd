class_name Circle
extends MeshInstance3D

@export var radius: float = 10.0
@export var segments: int = 62*2
@export var color: Color = Color(1, 1, 0)

var my_mesh := ImmediateMesh.new()

func _ready():
	self.mesh = my_mesh
	draw_circle()

func draw_circle():
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in range(segments + 1):
		var angle = TAU * i / segments
		var x = cos(angle) * radius
		var z = sin(angle) * radius
		mesh.surface_add_vertex(Vector3(x, 0, z))
	mesh.surface_end()

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy = 3.0
	self.material_override = mat
