@tool
class_name RenderingDeviceUniformSet
extends RenderingDeviceObject

var shader_stage: CompiledShaderStage:
	set(value):
		if shader_stage == value:
			return
		
		if shader_stage and shader_stage.recompiled.is_connected(_mark_dirty):
			shader_stage.recompiled.disconnect(_mark_dirty)
		
		shader_stage = value
		
		if shader_stage and !shader_stage.recompiled.is_connected(_mark_dirty):
			shader_stage.recompiled.connect(_mark_dirty)
		
		_mark_dirty()

var uniforms: Array[RenderingDeviceUniform]:
	set(value):
		if uniforms == value:
			return
		
		for uniform in uniforms:
			if uniform and uniform.updated.is_connected(_mark_dirty):
				uniform.updated.disconnect(_mark_dirty)
		
		uniforms = value
		
		for uniform in uniforms:
			if uniform and !uniform.updated.is_connected(_mark_dirty):
				uniform.updated.connect(_mark_dirty)
		
		_mark_dirty()

var shader_set: int:
	set(value):
		if shader_set == value:
			return
		
		shader_set = value
		
		_mark_dirty()

var uniform_set: RID:
	set(value):
		rid = value
		
		_dirty = false
	
	get():
		if _dirty:
			_update()
		
		return rid

var _dirty: bool = false


func _init(
	p_rd_instance: RenderingDeviceInstance,
	p_uniforms: Array[RenderingDeviceUniform],
	p_shader_stage: CompiledShaderStage,
	p_shader_set: int,
	p_uniform_set: RID = RID()
) -> void:
	uniforms = p_uniforms
	
	shader_stage = p_shader_stage
	
	shader_set = p_shader_set
	
	super(p_rd_instance, p_uniform_set)


func _get_clear_callable() -> Callable:
	return func(p_rd: RenderingDevice, p_rid: RID) -> void:
		if !p_rd:
			return
		
		if p_rd.uniform_set_is_valid(p_rid):
			p_rd.free_rid(p_rid)
		
		p_rid = RID()


func _create() -> void:
	var rd_uniforms: Array[RDUniform] = Array(
		uniforms.map(func(element: RenderingDeviceUniform): return element.uniform),
		TYPE_OBJECT,
		"RDUniform",
		null
	)
	
	uniform_set = rd_instance.rd.uniform_set_create(rd_uniforms, shader_stage.shader, shader_set)


func _mark_dirty() -> void:
	_dirty = true
