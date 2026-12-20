@tool
@abstract
class_name RenderingDeviceObject

signal rid_recreated

var rd_instance: RenderingDeviceInstance:
	set(value):
		_rd_instance_weak_ref = weakref(value)
		
		rd_cache = value.rd
	
	get():
		if !_rd_instance_weak_ref:
			return null
		
		return _rd_instance_weak_ref.get_ref()

var _rd_instance_weak_ref: WeakRef

var rd_cache: RenderingDevice

var rid: RID

var _clear_callable: Callable


func _init(
	p_rd_instance: RenderingDeviceInstance,
	p_rid: RID = RID()
) -> void:
	assert(p_rd_instance and p_rd_instance.is_valid(), "rd_instance must be valid")
	
	_clear_callable = _get_clear_callable()
	
	rd_instance = p_rd_instance
	
	if p_rid.is_valid():
		rid = p_rid
		
	else:
		_create()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_clear_callable.call(rd_cache, rid)


func _get_clear_callable() -> Callable:
	return func(p_rd: RenderingDevice, p_rid: RID) -> void:
		if !p_rd:
			return
		
		if p_rid.is_valid():
			p_rd.free_rid(p_rid)
		
		p_rid = RID()


func _update() -> void:
	_clear_callable.call(rd_cache, rid)
	
	if !rd_instance or !rd_instance.is_valid():
		push_error("cannot create rid, rd_instance invalid")
		return
	
	_create()
	
	rid_recreated.emit()


@abstract func _create() -> void


func _clear() -> void:
	_clear_callable.call(rd_cache, rid)
