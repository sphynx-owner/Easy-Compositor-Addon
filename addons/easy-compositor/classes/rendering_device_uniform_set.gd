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
		
		if rd_instance.is_local:
			_free_uniform_set(rd, uniform_set)
		else:
			RenderingServer.call_on_render_thread(_free_uniform_set.bind(rd, uniform_set))


static func _free_uniform_set(rd: RenderingDevice, p_uniform_set: RID) -> void:
	if rd.uniform_set_is_valid(p_uniform_set):
		rd.free_rid(p_uniform_set)
