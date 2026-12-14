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
			if uniform and uniform.changed.is_connected(_mark_dirty):
				uniform.changed.disconnect(_mark_dirty)
		
		uniforms = value
		
		for uniform in uniforms:
			if uniform and !uniform.changed.is_connected(_mark_dirty):
				uniform.changed.connect(_mark_dirty)
		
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
	
	get():
		return rid

var _dirty: bool = false


func _init(
	p_rd_instance: RenderingDeviceInstance,
	p_shader_stage: CompiledShaderStage,
	p_uniforms: Array[RenderingDeviceUniform],
	p_shader_set: int,
	p_uniform_set: RID = RID()
) -> void:
	shader_stage = p_shader_stage
	
	uniforms = p_uniforms
	
	shader_set = p_shader_set
	
	super(p_rd_instance, p_uniform_set)
	
	# Ensures that if we initialized with an existing uniform set,
	# that it won't stay dirty afterwards.
	_dirty = false


func _is_valid() -> bool:
	return rd_instance.rd.uniform_set_is_valid(uniform_set)


func _create() -> void:
	var rd_uniforms: Array[RDUniform] = Array(
		uniforms.map(func(element: RenderingDeviceUniform): return element.uniform),
		TYPE_OBJECT,
		"RDUniform",
		null
	)
	
	rd_instance.rd.uniform_set_create(rd_uniforms, shader_stage.shader, shader_set)
	
	_dirty = false


func ensure_clean() -> void:
	if _dirty:
		_update()


func _mark_dirty() -> void:
	_dirty = true
