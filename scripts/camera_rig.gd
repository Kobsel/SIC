extends Node3D

@export var mouse_sensitivity := 0.005
@export var orbit_radius := 10.0

var yaw := 0.0
var pitch := 0.0
var lock_on := false

var target_node: Node3D  # Node to orbit
var target_position := Vector3.ZERO
var min_target_distance: float
var max_target_distance: float

var scaled_light_speed: float

var captured: bool = false

@onready var cam = $Camera3D

func _ready():
	
	var light_speed = PhysicsConstants.LIGHT_SPEED
	scaled_light_speed = SimulationConfig.scale_velocity(light_speed)
	
	_update_camera_clipping_planes()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Listen for scale changes to update camera clipping
	SimulationConfig.distance_scale_changed.connect(_on_distance_scale_changed)


## Update camera clipping planes based on simulation scale
func _update_camera_clipping_planes():
	# Calculate appropriate clipping planes based on distance scale
	# Earth orbit distance: ~149.6e6 km
	var earth_orbit_distance = SimulationConfig.scale_distance(149.6e6)

	# Near plane: Use a reasonable minimum to avoid depth precision issues
	cam.near = 0.001

	# Far plane: 10x Earth's orbit to see the whole system
	cam.far = earth_orbit_distance * 10.0

	# Ensure far/near ratio is reasonable (< 100,000:1)
	var ratio = cam.far / cam.near
	if ratio > 100000.0:
		cam.near = cam.far / 100000.0
		#print("Adjusted near plane to maintain depth precision ratio")

	#print("Camera clipping updated: near=" + str(cam.near) + ", far=" + str(cam.far) + ", ratio=" + str(cam.far / cam.near))

func _unhandled_input(event):

# Translating mouse movements into Camera movements

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:

		yaw -= event.relative.x * mouse_sensitivity
		pitch -= event.relative.y * mouse_sensitivity

		# Clamp pitch in radians for both modes
		pitch = clamp(pitch, deg_to_rad(-89), deg_to_rad(89))

		# Only update rotation when NOT in lock-on mode (look_at overrides it anyway)
		if not lock_on:
			rotation = Vector3(pitch, yaw, 0)
	
	
	# Handliong Inputs for changing Mouse Mode

	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		captured = true

	elif event is InputEventKey and event.pressed and Input.is_action_just_pressed("return"):
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		captured = false
		
	
	# Zooming Inputs:
	
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and lock_on:
			orbit_radius = max(1.0, orbit_radius - 1.0)  # Zoom in, clamp to minimum
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and lock_on:
			orbit_radius = min(100.0, orbit_radius + 1.0)  # Zoom out, clamp to maximum
	
	elif Input.is_action_pressed("zoom_in"):
		if lock_on:
			var step_size = max(0.001, orbit_radius * 0.1)  # 10% of current distance
			orbit_radius = max(min_target_distance, orbit_radius - step_size)
			_update_camera_clipping_planes()
			
	
	elif Input.is_action_pressed("zoom_out"):
		if lock_on:
			var step_size = max(0.001, orbit_radius * 0.1)
			orbit_radius = min(max_target_distance, orbit_radius + step_size)  # Zoom out, clamp to maximum
			_update_camera_clipping_planes()
	
	# Handling camera defocus Input:

	elif Input.is_action_pressed("lockOff"):
		if lock_on:
			# Sync yaw/pitch with current camera rotation before unlocking
			yaw = rotation.y
			pitch = rotation.x
			lock_on = false

	# Handling navigation shortcuts:
	# NOTE: Use 'if' not 'elif' so it's independent from other inputs

	if Input.is_action_just_pressed("view_down"):
		if lock_on and target_node is CelestialBody:
			print("View_down triggered - moving camera above target")

			# Set pitch to look straight down (-90 degrees)
			pitch = deg_to_rad(-89)  # -89 to avoid gimbal lock at exactly -90

			# Keep current yaw (or reset to 0 for consistent top-down view)
			yaw = 0.0

			# Set orbit radius to a good overhead distance
			orbit_radius = target_node.radius * 5.0

			# The _process() function will handle positioning based on these values

func _process(delta):

	if lock_on and target_node:
		target_position = target_node.global_position

		# Step 1: Start with an offset vector
		var offset = Vector3(0, 0, orbit_radius)

		# Step 2: Construct a rotation basis using yaw and pitch
		var rot = Basis()
		rot = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)

		# Step 3: Apply the rotation to the offset
		var rotated_offset = rot * offset

		# Step 4: Position the camera
		global_position = target_position + rotated_offset

		# Step 5: Make the camera look at the target
		look_at(target_position)

		# Step 6: Update clipping planes based on current distance
		_update_dynamic_clipping_planes()
	
	
	else:
		var input_dir = Vector3.ZERO
		
		if captured:
			return
	
		if Input.is_action_pressed("move_forward"):
			input_dir.z -= 1
		if Input.is_action_pressed("move_backward"):
			input_dir.z += 1
		if Input.is_action_pressed("move_left"):
			input_dir.x -= 1
		if Input.is_action_pressed("move_right"):
			input_dir.x += 1
		if Input.is_action_pressed("move_up"):
			input_dir.y += 1
		if Input.is_action_pressed("move_down"):
			input_dir.y -= 1
	
		input_dir = input_dir.normalized() * scaled_light_speed * 1
		global_translate(transform.basis * input_dir * SimulationConfig.camera_movement_speed * delta)




func focus_on_target(body: CelestialBody):
	lock_on = true
	
	target_node = body
	target_position = target_node.global_position
	orbit_radius = body.radius * 10
	min_target_distance = body.radius + body.radius * 0.1
	max_target_distance = body.radius * 1000000

	# Initial clipping plane update for focused body
	_update_clipping_for_body(body)



func defocus_target():
	lock_on = false
	# Reset to wide-view clipping planes
	_update_camera_clipping_planes()


## Update clipping planes dynamically based on current camera distance to target
func _update_dynamic_clipping_planes():
	if not target_node:
		return
	
	var distance_to_target = global_position.distance_to(target_position)


	var min_near = target_node.radius * 0.01 
	cam.near = max(distance_to_target * 0.001, min_near)

	# Far: Scale based on whether it's a satellite or planet
	if target_node and target_node is Satellite:
		# For satellites: far plane based on orbit size
		cam.far = target_node.orbit.a * 20.0
	else:
		# For planets: use orbit distance to see Sun and other planets
		# Use the larger of: 100x current distance OR 10x orbit distance
		cam.far = max(distance_to_target * 100.0, target_node.orbit.a * 10.0)

	# Clamp to reasonable absolute limits
	cam.near = clamp(cam.near, 0.0001, 1.0)
	cam.far = clamp(cam.far, 1.0, 100000000000.0)

	# Ensure far/near ratio stays reasonable to prevent rendering errors
	var ratio = cam.far / cam.near
	if ratio > 100000.0:
		cam.near = cam.far / 100000.0


## Update clipping planes for a specific body type
func _update_clipping_for_body(body: CelestialBody):
	if body is Satellite:
		# Satellite view: tight clipping for small scale
		cam.near = body.radius * 0.1
		cam.far = body.orbit.a * 20.0
		print("Satellite view - near: " + str(cam.near) + ", far: " + str(cam.far))
	else:
		# Planet/celestial body view: use orbit distance for far plane
		cam.near = body.radius * 0.01
		# Far plane should be large enough to see other planets/sun
		# Use 10x the orbit radius to see neighboring bodies
		cam.far = body.orbit.a * 10.0
		print("Planet view - near: " + str(cam.near) + ", far: " + str(cam.far))

	# Ensure far/near ratio stays reasonable (< 100,000:1)
	var ratio = cam.far / cam.near
	if ratio > 100000.0:
		cam.far = cam.near * 100000.0
		print("Adjusted far plane to maintain depth precision ratio: " + str(cam.far))


## Callback when distance scale changes
func _on_distance_scale_changed(_new_scale: float):
	_update_camera_clipping_planes()
