@tool
class_name RenderingDeviceUniformSet

var rd_instance: RenderingDeviceInstance

var uniform_set: RID


func _init(p_rd_instance: RenderingDeviceInstance, p_uniform_set: RID) -> void:
	assert(RenderingDeviceInstance.is_valid(p_rd_instance), "rd_instance must be valid")

	rd_instance = p_rd_instance

	uniform_set = p_uniform_set


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		var rd: RenderingDevice = RenderingDeviceInstance.try_valid(rd_instance)
		if !rd:
			return
		
		if rd.uniform_set_is_valid(uniform_set):
			rd.free_rid(uniform_set)
