@tool
class_name RenderingDeviceSampler
extends RenderingDeviceObject

var sampler_state: RDSamplerState

var sampler: RID:
	set(value):
		rid = value
	
	get():
		return rid


func _init(
	p_rd_instance: RenderingDeviceInstance,
	p_sampler_state: RDSamplerState,
	p_sampler: RID = RID()
) -> void:
	sampler_state = EasyRenderingUtils.copy_sampler_state(p_sampler_state)
	
	super(p_rd_instance, p_sampler)


func _create() -> void:
	sampler = rd_instance.rd.sampler_create(sampler_state)
