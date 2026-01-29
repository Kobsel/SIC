extends PanelContainer

@onready var camera =  $"../../CameraRig"
@onready var planet_editor = $"../Planet Editor"  
@onready var tree = $MarginContainer/VBoxContainer/Tree

signal focused_body(body: CelestialBody)



func _ready():
	tree.connect("item_selected", Callable(self, "_on_item_selected"))
	tree.connect("item_activated", Callable(self, "_on_item_activated"))
	planet_editor.body_deleted.connect(_on_body_deleted)
	planet_editor.body_created.connect(add_item)
	planet_editor.body_name_edited.connect(_on_body_name_changed)
	call_deferred("_build_tree")



## Rebuild the tree (called when loading a new scenario)
func rebuild_tree():
	# Clear existing tree
	tree.clear()
	# Rebuild from scratch
	_build_tree()

func _build_tree():
	var root_item = tree.create_item()
	var solar_system = get_tree().root.get_node("Solar_system")
	var root_body = solar_system.root_body
	root_item.set_text(0, "Sun")
	# Store metadata for Sun so clicking it works
	root_item.set_metadata(0, root_body)
	root_item.set_custom_color(0, Color.YELLOW)

	propagate_tree(root_item, root_body) 
	


func propagate_tree(root_item, node):
	# Combine orbiting_bodies and satellites arrays
	var children = node.orbiting_bodies.duplicate()  
	var satellites = node.satellites.duplicate()

	children.append_array(satellites)

	for orbiter in children:
		var item = tree.create_item(root_item)
		item.set_text(0, orbiter.name)
		# Store a reference to the actual node object in the item's metadata
		item.set_metadata(0, orbiter)
		
		if orbiter is CelestialBody:
			item.set_custom_color(0, Color.GREEN)
			if orbiter.get_parent_celestial_body() and orbiter.get_parent_celestial_body().name != "Sun":#
				item.set_custom_color(0, Color.SKY_BLUE)
			
		if orbiter is Satellite:
			item.set_custom_color(0, Color.ORANGE)
		
		propagate_tree(item, orbiter)




var last_selected_item: TreeItem = null

func _on_item_selected():
	var item = tree.get_selected()

	if item == last_selected_item:
		# Deselect logic
		print("item equal last")
		_on_item_deselected(item)
		# Clear selection and focus BEFORE setting last_selected to null
		item.set_selected(0, false)
		last_selected_item = null
		# Release focus and ensure mouse mode is correct
		tree.release_focus()
		# Make sure mouse is captured for camera control
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		last_selected_item = item
		_on_item_clicked(item)
		tree.release_focus()

func _on_item_clicked(item: TreeItem):
	var item_name = item.get_text(0)
	var celestial_body = item.get_metadata(0)  # Get the actual node reference

	print("Clicked on: ", item_name)

	# Focus camera on the selected celestial body
	focus_camera_on_body(celestial_body)
	focused_body.emit(celestial_body)

	# Open planet editor to show/edit body properties
	if planet_editor:
		planet_editor.edit_body(celestial_body)

func _on_item_deselected(item: TreeItem):
	var item_name = item.get_text(0)
	print("Deselected: ", item_name)

	camera.defocus_target()

	# Hide planet editor when deselecting
	if planet_editor:
		planet_editor.hide_editor()

func focus_camera_on_body(body):
	if body:
		if camera:
			camera.focus_on_target(body)



# Optional: Handle double-click for different behavior
func _on_item_activated():
	var item = tree.get_selected()
	if item:
		var celestial_body = item.get_metadata(0)
		print("Double-clicked on: ", item.get_text(0))
		# Add double-click specific logic here
		# For example: Open detailed view or start following the body




func _on_body_deleted(body: CelestialBody):
	remove_item_by_text(body)


func remove_item_by_text(body_to_find: CelestialBody):
	var root = tree.get_root()
	if not root:
		return

	var item = find_item_by_text(root, body_to_find)
	if item:
		var parent = item.get_parent()
		if parent:
			parent.remove_child(item)
		item.free()
		print("Removed item: " +  str(body_to_find))
		


func find_item_by_text(item: TreeItem, body_to_find: CelestialBody) -> TreeItem:
	# Check current item
	var current_body = item.get_metadata(0)
	if current_body == body_to_find:
		return item

	# Check children recursively
	for i in range(item.get_child_count()):
		var child = item.get_child(i)
		var result = find_item_by_text(child, body_to_find)
		if result:
			return result

	return null


func add_item(parent_body: CelestialBody, body: CelestialBody):
	
	var root = tree.get_root()
	if not root:
		return
	
	var parent_item = find_item_by_text(root, parent_body)
	var new_item = tree.create_item(parent_item)
	new_item.set_text(0, body.name)
	new_item.set_metadata(0, body)
	
	if body is CelestialBody:
		new_item.set_custom_color(0, Color.GREEN)
		if parent_body and parent_body.name != "Sun":
			new_item.set_custom_color(0, Color.SKY_BLUE)
		
	if body is Satellite:
		new_item.set_custom_color(0, Color.ORANGE)


func _on_body_name_changed(body: CelestialBody, new_name: String):
	var root = tree.get_root()
	var item = find_item_by_text(root, body)
	item.set_text(0, new_name)
	
