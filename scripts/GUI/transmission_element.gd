class_name TransmissionElement

extends PanelContainer

## TransmissionElement - Displays a single transmission in the manager

# UI References
@onready var id_text = $HBoxContainer/IDText
@onready var from_text = $"HBoxContainer/From Text"
@onready var to_text = $"HBoxContainer/To Text"
@onready var start_button = $HBoxContainer/Start_Button
@onready var stop_button = $HBoxContainer/Stop_Button
@onready var delete_button = $HBoxContainer/DeleteButton
@onready var status_text = $HBoxContainer/HBoxContainer/StatusText

# Transmission reference
var transmission: Transmission = null


func _ready():
	# Connect button signals
	start_button.pressed.connect(_on_start_pressed)
	stop_button.pressed.connect(_on_stop_pressed)
	delete_button.pressed.connect(_on_delete_pressed)
	
	status_text.text = "CREATED"


## Set the transmission this element represents
func set_transmission(trans: Transmission):
	transmission = trans
	transmission.transmission_finished.connect(_on_transmission_finished)
	update_display()


## Update the display with current transmission data
func update_display():
	if not transmission:
		id_text.text = "----"
		from_text.text = "----"
		to_text.text = "----"
		start_button.disabled = true
		stop_button.disabled = true
		return

	# Update labels
	id_text.text = transmission.id
	from_text.text = transmission.from.name if transmission.from else "None"
	to_text.text = transmission.to.name if transmission.to else "None"

	# Update button states based on transmission status
	if transmission.transmitting:
		start_button.disabled = true
		stop_button.disabled = false
	else:
		start_button.disabled = false
		stop_button.disabled = true


func _on_start_pressed():
	if transmission:
		# Get current simulation time from Solar_System
		var solar_system = get_tree().root.get_node("Solar_system")
		if solar_system:
			transmission.start(solar_system.time)
			update_display()
		
		status_text.text = "TRANSMITTING"


func _on_stop_pressed():
	if transmission:
		transmission.transmitting = false
		update_display()
		status_text.text = "STOPPED"

func _on_delete_pressed():
	if transmission:
		transmission.delete()
	queue_free()

func _on_transmission_finished():
	status_text.text = "FINISHED"
	update_display()  # Re-enable the start button
