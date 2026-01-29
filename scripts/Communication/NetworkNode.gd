class_name NetworkNode

extends Node3D


var id: String

var incoming_transmissions: Array[Transmission] = []
var outgoing_transmissions: Array[Transmission] = []


func _init(id: String):
	self.id = id



func add_incoming_transmission(transmission: Transmission):
	if not has_incoming_transmissions(transmission):
		incoming_transmissions.append(transmission)
		transmission.packet_received_signal.connect(_on_incoming_packet_arrived)
		print("Added Incoming Transmission: " + str(transmission))
		


func add_outgoing_transmission(transmission: Transmission):
	if not has_outgoing_transmissions(transmission):
		outgoing_transmissions.append(transmission)
		print("Added Outgoing Transmission: " + str(transmission))

	



func remove_transmission(transmission: Transmission):
	
	#First search if transmission is in incoming list. If yes remove it
	if has_incoming_transmissions(transmission):
		var t = incoming_transmissions.find(transmission)
		incoming_transmissions.remove_at(t)
		print("Removed Incoming Transmission: " + str(transmission))
		
	#Else search in outgoing transmission
	if has_outgoing_transmissions(transmission):
		var t = outgoing_transmissions.find(transmission)
		outgoing_transmissions.remove_at(t)
		print("Removed Outgoing Transmission: " + str(transmission))



func has_incoming_transmissions(transmission: Transmission) -> bool:
	
	if incoming_transmissions.has(transmission):
		return true
	return false

func has_outgoing_transmissions(transmission: Transmission) -> bool:
	
	if outgoing_transmissions.has(transmission):
		return true
	return false


func _on_incoming_packet_arrived(data: String):
	print("Arrived at: " + str(id) + " With Data: " +str(data))
