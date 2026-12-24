extends ColorRect
# A key of the keyboard, or for "ЛКМ" the mouse with its left button shaded, drawn with the pencil of the paper sheets.
const TALL=30.
static var plain=SystemFont.new()
var letters=Label.new()

func _init():
    # shortcut: the letters come from the fonts of the system, ship a font file if some machine has none of these.
    plain.font_names=PackedStringArray(["Arial","Helvetica","Liberation Sans","sans-serif"])
    plain.font_weight=700
    mouse_filter=MOUSE_FILTER_IGNORE
    material=ShaderMaterial.new()
    material.shader=preload("res://shaders/key.gdshader")
    letters.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    letters.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    letters.add_theme_font_override("font",plain)
    letters.add_theme_color_override("font_color",Color("452e24"))
    add_child(letters)

# zoom is the pixels of the screen for one of the drawing.
func draw_key(key,zoom=1.):
    var mouse=key=="ЛКМ"
    var z=16. if key.length()==1 else 14.
    var wide=22. if mouse else maxf(TALL,ceilf(plain.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,int(z)).x)+16.)
    size=Vector2(wide,TALL)*zoom
    material.set_shader_parameter("size",Vector2(wide,TALL))
    material.set_shader_parameter("mouse",mouse)
    material.set_shader_parameter("seed",float(key.unicode_at(0)%17))
    letters.visible=not mouse
    letters.text=key
    letters.add_theme_font_size_override("font_size",roundi(z*zoom))
    # The top of the key is a little above its middle.
    letters.size=Vector2(wide,TALL-4.)*zoom
