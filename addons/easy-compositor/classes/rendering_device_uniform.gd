@tool
class_name RenderingDeviceUniform

signal updated

var rd_instance: RenderingDeviceInstance:
	set(value):
		_rd_instance_weak_ref = weakref(value)
	
	get():
		if !_rd_instance_weak_ref:
			return null
		
		return _rd_instance_weak_ref.get_ref()

var _rd_instance_weak_ref: WeakRef

var bound_objects: Array[RenderingDeviceObject]:
	set(value):
		if bound_objects == value:
			return
		
		for object in bound_objects:
			if object and object.rid_recreated.is_connected(_update):
				object.rid_recreated.disconnect(_update)
		
		bound_objects = value
		
		for object in bound_objects:
			if object and !object.rid_recreated.is_connected(_update):
				object.rid_recreated.connect(_update)
		
		_update()

var uniform: RDUniform = RDUniform.new()

var binding: int:
	set(value):
		uniform.binding = value
	
	get():
		return uniform.binding

var uniform_type: RenderingDevice.UniformType:
	set(value):
		uniform.uniform_type = value
	
	get():
		return uniform.uniform_Type


func _init(
	p_bound_objects: Array[RenderingDeviceObject],
	p_binding: int,
	p_uniform_type: RenderingDevice.UniformType
) -> void:
	bound_objects = p_bound_objects
	
	binding = p_binding
	
	uniform_type = p_uniform_type


func _update() -> void:
	if !uniform:
		push_error("uniform is null, cannot update")
		return
	
	uniform.clear_ids()
	
	for object in bound_objects:
		uniform.add_id(object.rid)
	
	updated.emit()
