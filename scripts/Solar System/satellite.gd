class_name Satellite

extends CelestialBody


@onready var network_node: NetworkNode
@onready var id: String




func _ready():

	_setup_visual()
	_setup_label()
	_setup_collision_area()
	_setup_network_node()


	position = Vector3(orbit.a * (1 - orbit.e), 0, 0)
	
	var inclination = deg_to_rad(orbit.inclination_deg)
	var omega = deg_to_rad(orbit.omega_deg)
	var big_omega = deg_to_rad(orbit.big_omega_deg)

	var rot = (
			Basis(Vector3.UP, big_omega) *
			Basis(Vector3.RIGHT, inclination) *
			Basis(Vector3.UP, omega)
			)
	
	position = rot * position


func _setup_visual():
	var sphere = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2
	if visual and visual is MeshInstance3D:
		visual.mesh = sphere
		
	var mat = StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color.AQUA
	visual.material_override = mat

func _setup_collision_area():
	# Create StaticBody3D for raycast detection (Area3D doesn't work with raycasts!)
	var static_body = StaticBody3D.new()
	static_body.name = "CollisionBody"
	add_child(static_body)

	# Create collision shape matching the body's radius
	var collision_shape = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = radius * 100 
	collision_shape.shape = shape
	static_body.add_child(collision_shape)

func _setup_network_node():
	network_node = NetworkNode.new(id)
	add_child(network_node)
