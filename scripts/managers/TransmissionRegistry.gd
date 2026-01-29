class_name TransmissionRegistry
extends Object

# A list of all Transmissions

signal transmission_registered(transmission: Transmission)
signal transmission_deregistered(transmission_id: String)

var _transmissions: Dictionary = {} # name -> CelestialBody

func register(transmission: Transmission):

	if not _transmissions.has(transmission.id):
		_transmissions[transmission.id] = transmission
		transmission_registered.emit(transmission)
	else:
		print("Transmission with this ID already exists!")

func get_transmission(id: String) -> Transmission:
	return _transmissions.get(id)

func get_bodies_by_type(type: String) -> Array[Transmission]:
	var result: Array[Transmission] = []
	for transmission in _transmissions.values():
		if transmission.get_class() == type or transmission.is_class(type):
			result.append(transmission)
	return result

func deregister(transmission: Transmission):
	if _transmissions.has(transmission.id):
		var trans_id = transmission.id
		_transmissions.erase(trans_id)
		transmission_deregistered.emit(trans_id)
	
	

func get_transmissions() -> Dictionary:
	return _transmissions
