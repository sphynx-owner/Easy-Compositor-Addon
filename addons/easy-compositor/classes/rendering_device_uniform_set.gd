@tool
class_name RenderingDeviceUniformSet

var rd: RenderingDevice

var uniform_set: RID


func _init(rd_instance: RenderingDeviceInstance, p_uniform_set: RID) -> void:
	assert(rd_instance and rd_instance.is_valid(), "rd_instance must be valid")
	
	rd = rd_instance.rd
	
	uniform_set = p_uniform_set


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if !rd:
			return
		
		if rd.uniform_set_is_valid(uniform_set):
			rd.free_rid(uniform_set)
