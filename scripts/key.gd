extends ColorRect
# A key of the keyboard, or for one of MICE the mouse with that button shaded, drawn with the pencil of the paper sheets. The buttons
# at the side of a mouse are too small to shade, it has their number on it. Without a key it is a mouse with no button shaded.
const MICE=preload("res://scripts/bindings.gd").MICE
const TALL=30.
static var plain=SystemFont.new()
var letters=Label.new()
# How far it is pressed down, or how much of an arrow or a bar is there, 0..1. The letters go down with their key.
var press=0.:
    set(value):
        press=value
        material.set_shader_parameter("press",press)
        if mouse==0:letters.position.y=2.6*press*size.y/TALL
var mouse=0
# A ring of red pencil round it, so many pixels outside: the next step needs this key. Set it after the key is drawn.
const ROUND=7.
# Seconds from one press of such a key to the next. It goes down and up by itself, and let go the ring swells by so much of its size.
const TAP=1.3
const SWELL=.1
var ring
var clock=0.
var due=false:
    set(value):
        due=value
        if due:
            if not ring:
                ring=get_script().new()
                add_child(ring)
            ring.draw_shape(-3,size+Vector2.ONE*2.*ROUND,1.)
            ring.position=-Vector2.ONE*ROUND
            ring.pivot_offset=ring.size*.5
        elif ring:
            press=0.
            clock=0.
        if ring:ring.visible=due

func _process(dt):
    if not due:return
    clock=fmod(clock+dt,TAP)
    var t=clock/TAP
    var up=smoothstep(.3,.45,t)
    press=smoothstep(0.,.13,t)-up
    ring.scale=Vector2.ONE*(1.+SWELL*(up-smoothstep(.45,1.,t)-.5*press))

func _init():
    # shortcut: the letters come from the fonts of the system, ship a font file if some machine has none of these.
    plain.font_names=PackedStringArray(["Arial","Helvetica","Liberation Sans","sans-serif"])
    plain.font_weight=700
    mouse_filter=MOUSE_FILTER_IGNORE
    layout_direction=LAYOUT_DIRECTION_LTR
    material=ShaderMaterial.new()
    material.shader=preload("res://shaders/key.gdshader")
    letters.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    letters.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    letters.add_theme_font_override("font",plain)
    letters.add_theme_color_override("font_color",Color("452e24"))
    add_child(letters)

# zoom is the pixels of the screen for one of the drawing.
func draw_key(key,zoom=1.):
    mouse=MICE.values().find(key)+1 if key else MICE.size()+1
    var z=13. if mouse else 16. if key.length()==1 else 14.
    draw_shape(mouse,Vector2(22. if mouse else maxf(TALL,ceilf(plain.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,int(z)).x)+16.),TALL),zoom)
    material.set_shader_parameter("seed",float(key.unicode_at(0)%17) if key else 0.)
    letters.visible=mouse==0 or mouse>3
    letters.text=key.right(1) if mouse else key
    letters.add_theme_font_size_override("font_size",roundi(z*zoom))
    # The top of the key is a little above its middle, the number is under the buttons of the mouse.
    letters.position.y=11.*zoom if mouse else 0.
    letters.size=Vector2(size.x,size.y-(11. if mouse else 4.)*zoom)

# Any shape of the shader: -1 is an arrow down, -2 a bar, -3 a ring, -4 an arrow up and down.
func draw_shape(kind,measure,zoom):
    mouse=kind
    size=measure*zoom
    material.set_shader_parameter("size",measure)
    material.set_shader_parameter("mouse",kind)
    material.set_shader_parameter("zoom",maxf(1.,zoom))
    letters.hide()
