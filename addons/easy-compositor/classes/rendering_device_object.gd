@tool
@abstract
class_name RenderingDeviceObject

signal rid_recreated

var rd_instance: RenderingDeviceInstance:
	set(value):
		_rd_instance_weak_ref = weakref(value)
	
	get():
		if !_rd_instance_weak_ref:
			return null
		
		return _rd_instance_weak_ref.get_ref()

var _rd_instance_weak_ref: WeakRef

var rid: RID


func _init(
	p_rd_instance: RenderingDeviceInstance,
	p_rid: RID = RID()
) -> void:
	assert(p_rd_instance and p_rd_instance.is_valid(), "rd_instance must be valid")
	
	rd_instance = p_rd_instance
	
	if p_rid.is_valid():
		rid = p_rid
		
	else:
		_create()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if !rd_instance.is_valid():
			return
		
		if _is_valid():
			rd_instance.free_rid(rid)
		
		rid = RID()


func _is_valid() -> bool:
	return rid.is_valid()


func _update() -> void:
	_clear()
	
	if !rd_instance.is_valid():
		push_error("cannot create rid, rd_instance invalid")
		
		return
	
	_create()
	
	rid_recreated.emit()


@abstract func _create() -> void


func _clear() -> void:
	if !rd_instance.is_valid():
		return
	
	if _is_valid():
		rd_instance.free_rid(rid)
	
	rid = RID()
