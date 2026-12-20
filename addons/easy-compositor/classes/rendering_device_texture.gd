@tool
class_name RenderingDeviceTexture
extends RenderingDeviceObject

var format_cache: RDTextureFormat

var temp_data: Array[PackedByteArray]

var texture: RID:
	set(value):
		rid = value
	
	get():
		return rid


func _init(
	p_rd_instance: RenderingDeviceInstance,
	p_format: RDTextureFormat = null,
	p_data: Array[PackedByteArray] = [],
	p_texture: RID = RID()
) -> void:
	if p_texture.is_valid() and p_format == null:
		p_format = p_rd_instance.rd.texture_get_format(p_texture)
	
	format_cache = EasyRenderingUtils.copy_texture_format(p_format)
	
	temp_data = p_data
	
	super(p_rd_instance, p_texture)


func _create() -> void:
	texture = rd_instance.rd.texture_create(format_cache, RDTextureView.new(), temp_data)
	
	temp_data = []


## WARNING: passing [code]true[/code] to [param copy_data] might trigger the cpu waiting on the GPU to release the texture
func create_copy(copy_data: bool = false) -> RenderingDeviceTexture:
	if !format_cache:
		push_error("cannot get texture copy, no format cached")
		return null
	
	var data: Array[PackedByteArray]
	
	if copy_data:
		for i in format_cache.array_layers:
			data.append(rd_instance.rd.texture_get_data(texture, i))
	
	return RenderingDeviceTexture.new(rd_instance, format_cache, data)


func ensure_size_and_data(size: Vector2i, data: Array[PackedByteArray]) -> void:
	ensure_size_3d_and_data(Vector3i(size.x, size.y, 1), data)


func ensure_size_1d_and_data(size: int, data: Array[PackedByteArray]) -> void:
	ensure_size_3d_and_data(Vector3i(size, 1, 1), data)


func ensure_size_3d_and_data(size: Vector3i, data: Array[PackedByteArray]) -> void:
	if size == Vector3i(format_cache.width, format_cache.height, format_cache.depth):
		if !data.is_empty():
			for layer in format_cache.array_layers:
				rd_instance.texture_update(self, layer, data[layer])
		
		return
	
	update_size_3d(size, data)


func update_size(size: Vector2i, data: Array[PackedByteArray] = []) -> void:
	update_size_3d(Vector3i(size.x, size.y, 1))


func update_size_3d(size: Vector3i, data: Array[PackedByteArray] = []) -> void:
	if size == Vector3i(format_cache.width, format_cache.height, format_cache.depth):
		return
	
	format_cache.width = size.x
	format_cache.height = size.y
	format_cache.depth = size.z
	
	temp_data = data
	
	_update()


func get_size() -> Vector2i:
	var size_3d: Vector3i = get_size_3d()
	
	return Vector2i(size_3d.x, size_3d.y)


func get_size_3d() -> Vector3i:
	if !format_cache:
		return Vector3i(-1, -1, -1)
	
	return Vector3i(format_cache.width, format_cache.height, format_cache.depth)


func handle_data(data: PackedByteArray) -> Variant:
	var data_type: Variant.Type = get_data_type()
	
	match data_type:
		TYPE_PACKED_INT32_ARRAY:
			return data.to_int32_array()
		
		TYPE_PACKED_INT64_ARRAY:
			return data.to_int64_array()
		
		TYPE_PACKED_FLOAT32_ARRAY:
			return data.to_float32_array()
		
		TYPE_PACKED_FLOAT64_ARRAY:
			return data.to_float64_array()
		
		TYPE_PACKED_VECTOR2_ARRAY:
			return data.to_vector2_array()
		
		TYPE_PACKED_VECTOR3_ARRAY:
			return data.to_vector3_array()
		
		TYPE_PACKED_VECTOR4_ARRAY:
			return data.to_vector4_array()
	
	push_error("texture format not supported by godot")
	return data


func get_data_type() -> Variant.Type:
	match format_cache.format:
		RenderingDevice.DataFormat.DATA_FORMAT_R8_SINT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R16_SINT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R32_SINT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R8_UINT,\
		RenderingDevice.DataFormat.DATA_FORMAT_S8_UINT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R16_UINT:
			return TYPE_PACKED_INT32_ARRAY
		
		RenderingDevice.DataFormat.DATA_FORMAT_R64_SINT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R32_UINT:
			return TYPE_PACKED_INT64_ARRAY
		
		RenderingDevice.DataFormat.DATA_FORMAT_R16_SFLOAT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R32_SFLOAT:
			return TYPE_PACKED_FLOAT32_ARRAY
		
		RenderingDevice.DataFormat.DATA_FORMAT_R64_SFLOAT:
			return TYPE_PACKED_FLOAT64_ARRAY
		
		RenderingDevice.DataFormat.DATA_FORMAT_R16G16_SFLOAT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R32G32_SFLOAT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R64G64_SFLOAT:
			return TYPE_PACKED_VECTOR2_ARRAY
		
		RenderingDevice.DataFormat.DATA_FORMAT_R16G16B16_SFLOAT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R32G32B32_SFLOAT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R64G64B64_SFLOAT:
			return TYPE_PACKED_VECTOR3_ARRAY
		
		RenderingDevice.DataFormat.DATA_FORMAT_R16G16B16A16_SFLOAT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R32G32B32A32_SFLOAT,\
		RenderingDevice.DataFormat.DATA_FORMAT_R64G64B64A64_SFLOAT:
			return TYPE_PACKED_VECTOR4_ARRAY
	
	return TYPE_PACKED_BYTE_ARRAY
