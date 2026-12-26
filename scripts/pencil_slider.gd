extends HSlider
# A slider drawn in pencil by shaders/slider.gdshader. The engine moves an empty head of the same width, so the mouse finds the drawn one.
const WIDE=34
var drawing=ColorRect.new()
var over=false

func _init():
    max_value=1.
    # The drawing fills from the left in every language.
    layout_direction=LAYOUT_DIRECTION_LTR
    step=.05
    custom_minimum_size=Vector2(420.,54.)
    size_flags_vertical=SIZE_SHRINK_CENTER
    for k in ["slider","grabber_area","grabber_area_highlight"]:add_theme_stylebox_override(k,StyleBoxEmpty.new())
    var empty=ImageTexture.create_from_image(Image.create(WIDE,WIDE,false,Image.FORMAT_RGBA8))
    for k in ["grabber","grabber_highlight"]:add_theme_icon_override(k,empty)
    drawing.material=ShaderMaterial.new()
    drawing.material.shader=preload("res://shaders/slider.gdshader")
    drawing.mouse_filter=MOUSE_FILTER_IGNORE
    add_child(drawing,false,INTERNAL_MODE_FRONT)
    value_changed.connect(func(_v):get_tree().call_group("cues","cue","Pencil"))
    drawing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    for on in [true,false]:(mouse_entered if on else mouse_exited).connect(func():
        over=on
        queue_redraw())

# The slider redraws itself whenever its value, focus or size changes.
func _draw():
    var m=drawing.material
    m.set_shader_parameter("size",size)
    m.set_shader_parameter("head",WIDE*.5+ratio*(size.x-WIDE))
    m.set_shader_parameter("hot",1. if over or has_focus() else 0.)
