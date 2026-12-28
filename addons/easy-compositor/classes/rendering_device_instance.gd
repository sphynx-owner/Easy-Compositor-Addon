@tool
class_name RenderingDeviceInstance
# NOTE @sphynx-owner: I created the rendering device instance system to
# avoid redundant creation of things like samplers, which do not need to be recreated
# more than once per rendering device.

const ASYNC_TEXTURE_TYPE_CACHE_KEY: int = -1

static var _instances_by_rd: Dictionary[RenderingDevice, RenderingDeviceInstance]

var rd: RenderingDevice

var is_local: bool = false

var linear_sampler: RID

var nearest_sampler: RID


static func get_instance(rd: RenderingDevice = null) -> RenderingDeviceInstance:
	if !rd:
		rd = RenderingServer.get_rendering_device()
	
	if !rd:
		push_error("cannot find rendering device, returning null instance")
		return null
	
	if _instances_by_rd.has(rd):
		var instance: RenderingDeviceInstance = _instances_by_rd[rd]
		
		if !instance:
			push_error("cached rendering device instance is null, creating new one")
			return RenderingDeviceInstance.new(rd)
		
		return instance
	
	return RenderingDeviceInstance.new(rd)


static func create_local() -> RenderingDeviceInstance:
	var rd: RenderingDevice = RenderingServer.create_local_rendering_device()
	
	return RenderingDeviceInstance.new(rd, true)


static func is_valid(rd_instance: RenderingDeviceInstance) -> bool:
	return is_instance_valid(rd_instance) and is_instance_valid(rd_instance.rd)


static func try_valid(rd_instance: RenderingDeviceInstance) -> RenderingDevice:
	return rd_instance.rd if is_valid(rd_instance) else null


static func _instance_created(rd: RenderingDevice, instance: RenderingDeviceInstance) -> void:
	_instances_by_rd[rd] = instance
	
	# We don't want the reference held by _instances_by_rd to count towards the lifetime of the
	# instance, so if any other reference holder dropped it it would get freed automatically
	instance.unreference()


# Static because self is already null during NOTIFICATION_PREDELETE
static func _free_rid(p_rd: RenderingDevice, rid: RID, p_is_local: bool) -> void:
	if p_is_local:
		p_rd.free_rid(rid)
	else:
		RenderingServer.call_on_render_thread(p_rd.free_rid.bind(rid))


static func _instance_predeleted(rd: RenderingDevice) -> void:
	_instances_by_rd.erase(rd)


func _init(p_rd: RenderingDevice, p_is_local: bool = false):
	if _instances_by_rd.has(p_rd):
		push_error("cannot properly create RenderingDeviceInstance, rendering device already has an instance created for it")
		return
	
	rd = p_rd
	
	is_local = p_is_local
	
	if !rd:
		push_error("could not find rendering device, instance is invalid")
		return
	
	var sampler_state := RDSamplerState.new()
	
	sampler_state.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	sampler_state.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	sampler_state.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	sampler_state.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	
	linear_sampler = rd.sampler_create(sampler_state)
	
	sampler_state.min_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	sampler_state.mag_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	sampler_state.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	sampler_state.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	
	nearest_sampler = rd.sampler_create(sampler_state)
	
	_instance_created(rd, self)


func _notification(what: int):
	if what == NOTIFICATION_PREDELETE:
		if !rd:
			push_error("rendering device not available for instance predelete")
			return
		
		if is_local:
			rd.submit()
			rd.sync()
		
		_instance_predeleted(rd)
		
		if linear_sampler.is_valid():
			_free_rid(rd, linear_sampler, is_local)
		
		if nearest_sampler.is_valid():
			_free_rid(rd, nearest_sampler, is_local)
		
		if is_local:
			rd.free()


# The main rendering device only frees RIDs on the render thread, 
# but the last reference to a wrapper can be dropped on any thread
func free_rid_safe(rid: RID) -> void:
	_free_rid(rd, rid, is_local)


func wait_for_all_textures_async(textures: Array[RenderingDeviceTexture], callback: Callable) -> void:
	var outputs: Dictionary[int, Variant]
	
	for i in textures.size():
		rd.texture_get_data_async(
			textures[i].texture,
			0,
			_texture_async_data_callback.bind(i, outputs, textures, textures.size(), callback, self)
		)


func texture_update(texture: RenderingDeviceTexture, layer: int, data: PackedByteArray) -> Error:
	return rd.texture_update(texture.texture, layer, data)


func create_texture(
	size: Vector2i,
	data: Array[PackedByteArray] = [],
	texture_format: RenderingDevice.DataFormat = EasyRenderingUtils.DEFAULT_TEXTURE_DATA_FORMAT,
	usage_bits: int = EasyRenderingUtils.DEFAULT_TEXTURE_USAGE_BITS,
	discardable = false
) -> RenderingDeviceTexture:
	return EasyRenderingUtils.create_texture(self, size, data, texture_format, usage_bits, discardable)


func create_texture_1d(
	size: int,
	data: Array[PackedByteArray] = [],
	texture_format: RenderingDevice.DataFormat = EasyRenderingUtils.DEFAULT_TEXTURE_DATA_FORMAT,
	usage_bits: int = EasyRenderingUtils.DEFAULT_TEXTURE_USAGE_BITS,
	discardable = false
) -> RenderingDeviceTexture:
	return EasyRenderingUtils.create_texture_1d(self, size, data, texture_format, usage_bits, discardable)


func create_texture_3d(
	size: Vector3i,
	data: Array[PackedByteArray] = [],
	texture_format: RenderingDevice.DataFormat = EasyRenderingUtils.DEFAULT_TEXTURE_DATA_FORMAT,
	usage_bits: int = EasyRenderingUtils.DEFAULT_TEXTURE_USAGE_BITS,
	discardable = false
) -> RenderingDeviceTexture:
	return EasyRenderingUtils.create_texture_3d(self, size, data, texture_format, usage_bits, discardable)


func create_texture_from_format(
	format: RDTextureFormat,
	data: Array[PackedByteArray] = [],
) -> RenderingDeviceTexture:
	return EasyRenderingUtils.create_texture_from_format(self, format, data)


func uniform_set_create(uniforms: Array[RDUniform], shader: CompiledShaderStage, shader_set: int) -> RenderingDeviceUniformSet:
	var uniform_set: RID = rd.uniform_set_create(uniforms, shader.shader, shader_set)
	
	return RenderingDeviceUniformSet.new(self, uniform_set)


func uniform_set_is_valid(uniform_set: RenderingDeviceUniformSet) -> bool:
	return rd.uniform_set_is_valid(uniform_set.uniform_set)


func submit() -> void:
	rd.submit()


func sync() -> void:
	rd.sync()


func get_sampler_uniform(
	texture: RenderingDeviceTexture,
	binding: int,
	linear: bool = true
) -> RDUniform:
	return EasyRenderingUtils.get_sampler_uniform(self, texture.texture, binding, linear)


# HACK @sphynx-owner: technically entirely unnecessary to be here, but is here for cleanliness nad consistency
# with [method get_sampler_uniform].
func get_image_uniform(texture: RenderingDeviceTexture, binding: int) -> RDUniform:
	return EasyRenderingUtils.get_image_uniform(texture.texture, binding)


func _texture_async_data_callback(
	array: PackedByteArray,
	index: int,
	outputs: Dictionary[int, Variant],
	# HACK @sphynx-owner: accepting the waited-on textures as a bound argument, a way of ensuring they are kept
	# by reference until all texture datas are retrieved.
	temp_textures: Array[RenderingDeviceTexture],
	final_count: int,
	callback: Callable,
	_keepalive: RenderingDeviceInstance
) -> void:
	var texture: RenderingDeviceTexture = temp_textures[index]
	
	var data: Variant = texture.handle_data(array)
	
	outputs.set(index, data)
	
	# Data type cache system. We check if all retrieved datas have the same type, and
	# provide a typed array if that's the case. Otherwise a variant array is provided.
	if !outputs.has(ASYNC_TEXTURE_TYPE_CACHE_KEY):
		outputs.set(ASYNC_TEXTURE_TYPE_CACHE_KEY, typeof(data))
	
	if outputs.get(ASYNC_TEXTURE_TYPE_CACHE_KEY) != typeof(data):
		outputs.set(ASYNC_TEXTURE_TYPE_CACHE_KEY, TYPE_NIL)
	
	# NOTE @sphynx-owner: we add 1 to account for the extra ASYNC_TEXTURE_TYPE_CACHE_KEY
	if outputs.size() == (final_count + 1):
		# NOTE @sphynx-owner: we do not specify the variable's array type on purpose, this allows us to type the created array
		# however we need.
		var serialized_outputs: Array = Array([], outputs.get(ASYNC_TEXTURE_TYPE_CACHE_KEY), "", null)
		
		outputs.erase(ASYNC_TEXTURE_TYPE_CACHE_KEY)
		
		serialized_outputs.resize(outputs.size())
		
		for i in outputs.keys():
			serialized_outputs[i] = outputs.get(i)
		
		callback.call(serialized_outputs)
