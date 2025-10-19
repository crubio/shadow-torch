extends TextureRect

var shader_material: ShaderMaterial
var _last_light_type: int = -1
var _last_active_state: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	shader_material = material as ShaderMaterial # material that is applied to this canvas
	shader_material.set_shader_parameter("ambient_intensity", 0.0)

	# Hook up to LightManager
	LightManager.light_changed.connect(_on_light_changed)
	LightManager.light_extinguished.connect(_on_light_extinguished)
	
	pass # Replace with function body.

func _on_light_changed(light_data: Dictionary) -> void:
	if not shader_material:
		return
	
	# Check if light is actually active
	var is_active = light_data.get("active", false)
	
	# If light just turned OFF, reset shader
	if _last_active_state and not is_active:
		_reset_shader()
		_last_active_state = is_active
		return
	
	# If light just turned ON, or type changed, update shader
	if is_active and (light_data.type != _last_light_type or not _last_active_state):
		_last_light_type = light_data.type
		_last_active_state = is_active
		
		match light_data.type:
			LightManager.LightType.TORCH:
				shader_material.set_shader_parameter("ambient_color", Vector3(0.98, 0.82, 0.42))
				shader_material.set_shader_parameter("ambient_intensity", 0.25)
				shader_material.set_shader_parameter("flicker_speed", 2.5)
				shader_material.set_shader_parameter("flicker_amount", 0.4)
				print("Ambient background: Torch lighting")
			
			LightManager.LightType.LIGHT_SPELL:
				shader_material.set_shader_parameter("ambient_color", Vector3(0.59, 0.44, 0.84))
				shader_material.set_shader_parameter("ambient_intensity", 0.25)
				shader_material.set_shader_parameter("flicker_speed", 1.8)
				shader_material.set_shader_parameter("flicker_amount", 0.25)
				print("Ambient background: Spell lighting")

func _on_light_extinguished(_msg: String) -> void:
	print("Ambient background: Light extinguished")
	_reset_shader()
	_last_active_state = false

func _reset_shader() -> void:
	if not shader_material:
		return
	
	_last_light_type = -1
	shader_material.set_shader_parameter("ambient_intensity", 0.0)
	shader_material.set_shader_parameter("flicker_speed", 0.0)
	shader_material.set_shader_parameter("flicker_amount", 0.0)
	print("Ambient background: Shader reset")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
