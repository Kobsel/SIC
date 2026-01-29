class_name Orbit

extends MeshInstance3D

@export var a: float                # Semi-major axis
@export var e: float                 # Eccentricity
@export var inclination_deg: float  # Inclination (i)
@export var omega_deg: float        # Argument of Periapsis (ω)
@export var big_omega_deg: float    # Longitude of Ascending Node (Ω)
@export var mean_anomaly_at_epoch: float = 0.0  # Initial position in orbit (radians)
@export var segments: int
@export var color = Color.WHITE
@export var orbiter_name: String    # Orbiter to which” Orbit node belongs
var orbit_mesh := ImmediateMesh.new()



func _init(
	a_val: float,
	e_val: float,
	incl_deg: float,
	omega_deg_val: float,
	big_omega_deg_val: float,
	segments_val: int = 64,
	color_val: Color = Color.YELLOW
):
	a = a_val
	e = e_val
	inclination_deg = incl_deg
	omega_deg = omega_deg_val
	big_omega_deg = big_omega_deg_val
	segments = segments_val
	color = color_val



func _ready():
	self.mesh = orbit_mesh
	draw_orbit()



func draw_orbit():
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)

	var b = a * sqrt(1.0 - e * e)  # Calculate semi-minor axis
	var center_offset = Vector3(-a * e, 0, 0)  # Shift ellipse to focus

	for i in range(segments + 1):
		var theta = TAU * i / segments
		var x = cos(theta) * a
		var z = sin(theta) * b
		var point = Vector3(x, 0, z) + center_offset
		mesh.surface_add_vertex(point)

	mesh.surface_end()

	# Apply material
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy = 2.0
	self.material_override = mat

	# Apply rotations for orbital orientation
	var inclination = deg_to_rad(inclination_deg)
	var omega = deg_to_rad(omega_deg)
	var big_omega = deg_to_rad(big_omega_deg)

	# Apply orbital rotation using Basis
	var rot = Basis()
	rot = (Basis(Vector3.UP, big_omega) *       # Ω: Rotate around Y-axis
		  Basis(Vector3.RIGHT, inclination) *  # i: Tilt orbit plane
		  Basis(Vector3.UP, omega))             # ω: Periapsis in plane

	self.transform.basis = rot

func delete(): 
	queue_free()
