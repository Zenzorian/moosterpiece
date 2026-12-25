extends ColorRect
# A pencil line under a row of a sheet, as wide as the row. Every line has its own seed, or all would have the same waves.

func _init(seed=0.):
    custom_minimum_size.y=8.
    mouse_filter=MOUSE_FILTER_IGNORE
    material=ShaderMaterial.new()
    material.shader=preload("res://shaders/rule.gdshader")
    material.set_shader_parameter("seed",seed)
    resized.connect(func():material.set_shader_parameter("size",size))
