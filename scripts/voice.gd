extends Label
# What the old painter says over a picture or on the dark card, always in the same letters.

func _init(size_=34):
    horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    mouse_filter=MOUSE_FILTER_IGNORE
    add_theme_font_size_override("font_size",size_)
    add_theme_color_override("font_color",Color("fff0c8"))
    add_theme_color_override("font_outline_color",Color("1c120ecc"))
    add_theme_constant_override("outline_size",8)
    modulate.a=0.

# In one line over the lower edge of a picture, on a dark strip: a picture is bright.
func low():
    autowrap_mode=TextServer.AUTOWRAP_OFF
    var strip=StyleBoxFlat.new()
    strip.bg_color=Color("1c120eb0")
    strip.shadow_color=Color("1c120e60")
    strip.shadow_size=14
    strip.set_corner_radius_all(18)
    strip.set_content_margin_all(12.)
    strip.content_margin_left=34.
    strip.content_margin_right=34.
    add_theme_stylebox_override("normal",strip)
    set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
    grow_horizontal=GROW_DIRECTION_BOTH
    grow_vertical=GROW_DIRECTION_BEGIN
    offset_bottom=-90.
    return self

# Seconds it takes to read a text.
static func long(text):
    return 1.6+.055*TranslationServer.translate(text).length()
