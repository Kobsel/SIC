class_name BodyRegistry
extends RefCounted

var _bodies: Dictionary = {} # name -> CelestialBody
var _satellites: Dictionary = {} # name, id -> Satellite

func register(body: CelestialBody) -> bool:
	_bodies[body.name] = body
	
	if body is Satellite:
		if not _satellites.has(body.id): # No duplicate Id
			_satellites[body.id] = body
		else:
			print("Satellite with this ID already exists!")
			return false
	return true
func get_body(name: String) -> CelestialBody:
	return _bodies.get(name)

func get_bodies_by_type(type: String) -> Array[CelestialBody]:
	var result: Array[CelestialBody] = []
	for body in _bodies.values():
		if body.get_class() == type or body.is_class(type):
			result.append(body)
	return result

func deregister(body: CelestialBody):
	if _bodies.has(body.name):
		_bodies.erase(body.name)
	
	if body is Satellite:
		if not _satellites.has(body.id):
			_satellites.erase(body.id)

func get_bodies() -> Dictionary:
	return _bodies

## Get all registered satellites as an array
func get_all_satellites() -> Array[Satellite]:
	var result: Array[Satellite] = []
	for satellite in _satellites.values():
		result.append(satellite)
	return result

func clear():
	_bodies.clear()
	_satellites.clear()

## Update satellite entry with new id if new id unique
func update_id(old_id: String , new_id: String) -> bool:
	if _satellites.has(old_id):
		var satellite = _satellites[old_id]
		if not _satellites.has(new_id):
			_satellites[new_id] = satellite
			_satellites.erase(old_id)
			return true
	return false
