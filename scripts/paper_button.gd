extends Button
# Button on a torn piece of the upgrade sheet's paper. The label moves with the paper.
const MARGIN=20.
const PAPER=preload("res://shaders/paper.gdshader")
# Between the drawing of a key and the text.
const GAP=9.
var paper=ColorRect.new()
var drawing
# The key drawn before the text, "" for none. It is as far from the side edge as from the upper and the lower one.
var key="":
    set(value):
        if value==key:return
        key=value
        if not drawing:
            drawing=preload("res://scripts/key.gd").new()
            add_child(drawing,false,Node.INTERNAL_MODE_FRONT)
        drawing.visible=key!=""
        if key:
            drawing.draw_key(key)
            drawing.due=due
        pad()
        queue_redraw()
# The key gets a red ring and room for it on both sides. Set it after the key.
var due=false:
    set(value):
        if value==due:return
        due=value
        if drawing:drawing.due=due
        pad()
        queue_redraw()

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
    mouse_entered.connect(func():if not disabled:get_tree().call_group("cues","cue","Hover"))
    pressed.connect(func():get_tree().call_group("cues","cue","Press"))

# The place for the key, on the right for a language that is read from there.
func pad():
    var tall=get_theme_font("font").get_height(get_theme_font_size("font_size"))+20.
    var lead=(tall-drawing.size.y)*.5+drawing.size.x+GAP+(2.*drawing.ROUND if due else 0.) if key else 26.
    for k in ["normal","hover","pressed","hover_pressed","disabled"]:
        var box=get_theme_stylebox(k)
        box.content_margin_left=26. if is_layout_rtl() else lead
        box.content_margin_right=lead if is_layout_rtl() else 26.

func _notification(what):
    if what==NOTIFICATION_TRANSLATION_CHANGED and drawing:pad()

# The button redraws itself whenever its state or size changes.
func _draw():
    paper.material.set_shader_parameter("mode",get_draw_mode())
    paper.material.set_shader_parameter("size",size)
    if not key:return
    var high=(size.y-drawing.size.y)*.5
    var edge=high+(drawing.ROUND if due else 0.)
    drawing.position=Vector2(size.x-edge-drawing.size.x if is_layout_rtl() else edge,high)
