extends Button
# Button on a torn piece of the upgrade sheet's paper. The label moves with the paper.
const MARGIN=20.
const PAPER=preload("res://shaders/paper.gdshader")
var paper=ColorRect.new()

func _init():
    paper.show_behind_parent=true
    paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
    paper.material=ShaderMaterial.new()
    paper.material.shader=PAPER
    paper.material.set_shader_parameter("margin",MARGIN)
    add_child(paper,false,Node.INTERNAL_MODE_FRONT)
    paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,-int(MARGIN))
    add_theme_font_size_override("font_size",26)
    for k in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:add_theme_color_override(k,Color("452e24"))
    add_theme_color_override("font_disabled_color",Color("6b5a49"))
    var lift={normal=0.,hover=-2.,pressed=2.5,hover_pressed=2.5,disabled=0.}
    for k in lift:
        var box=StyleBoxEmpty.new()
        box.content_margin_left=26
        box.content_margin_right=26
        box.content_margin_top=10+lift[k]
        box.content_margin_bottom=10-lift[k]
        add_theme_stylebox_override(k,box)
    add_theme_stylebox_override("focus",StyleBoxEmpty.new())

# The button redraws itself whenever its state or size changes.
func _draw():
    paper.material.set_shader_parameter("mode",get_draw_mode())
    paper.material.set_shader_parameter("size",size)
