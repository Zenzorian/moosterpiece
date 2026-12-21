extends Node3D

enum Fill {EMPTY,FRESH,MUDDY}
@onready var player=$Player
@onready var herd=$Herd
@onready var pail=$"Platform/Wash pail"
@onready var rack=pail.position
@onready var pump=$"Details/Hand pump and stone basin"
@onready var trough=$"Details/Water trough"
@onready var beds=[$"Garden/West border",$"Garden/North border",$"Garden/West border south"]
var carried=false
var show_hints=true
var contents=Fill.MUDDY
var tilt=0.
var target=Vector3.ZERO
var wet=[0.,0.,0.]
var drops=[]
var hints:Label

func _ready():
    hints=Label.new()
    var ui=CanvasLayer.new()
    add_child(ui)
    ui.add_child(hints)
    hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    hints.offset_top=-86
    hints.offset_bottom=-42
    hints.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    hints.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    hints.add_theme_font_size_override("font_size",19)
    hints.add_theme_color_override("font_color",Color("fff9dc"))
    hints.add_theme_color_override("font_outline_color",Color("452e24df"))
    hints.add_theme_constant_override("outline_size",6)
    var drop=SphereMesh.new()
    drop.radius=.022
    drop.height=.059
    drop.radial_segments=6
    drop.rings=3
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color("bb8951")
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    drop.material=mat
    for i in 18:
        var m=MeshInstance3D.new()
        m.mesh=drop
        add_child(m)
        drops.append(m)
        m.hide()
    set_level(Fill.MUDDY)

func set_level(value):
    contents=value
    pail.get_node("Fresh water").visible=value==Fill.FRESH
    pail.get_node("Muddy water").visible=value==Fill.MUDDY

func carry(take):
    carried=take
    pail.get_node("Solid/Box").set_deferred("disabled",take)
    pail.reparent(player.eyes if take else $Platform,false)
    pail.transform=Transform3D.IDENTITY
    pail.scale=Vector3.ONE*(.83 if take else 1.)
    pail.position=Vector3(.366,-.528,-.659) if take else rack

func near(point,r=1.65):
    return Vector2(point.x,point.z).distance_to(Vector2(player.position.x,player.position.z))<=r

func interact(use):
    if not carried:
        if near(rack):
            if use:carry(true)
            return "R   Взять ведро"
        return ""
    if contents==Fill.MUDDY:
        var best=1.33
        var which=-1
        var pour_point=Vector3.ZERO
        for i in beds.size():
            var box=beds[i].get_node("Solid/Box")
            var half=box.shape.size*.5
            var delta=player.position-box.global_position
            var edge=delta.clamp(-half,half)+box.global_position
            var diff=edge-player.position
            diff.y=0
            if diff.length()>=best:continue
            var ray=PhysicsRayQueryParameters3D.create(player.position+Vector3.UP*.85,edge+Vector3.UP*.68,1,[player.get_rid()])
            if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
            which=i
            best=diff.length()
            pour_point=edge.move_toward(beds[i].position,.29)
        if which>=0:
            if use:
                wet[which]=32.
                tilt=.86
                target=pour_point
                target.y=.035
                set_level(Fill.EMPTY)
            return "R   Полить цветы"
    if contents==Fill.EMPTY and (near(pump.position) or near(trough.position)):
        if use:set_level(Fill.FRESH)
        return "R   Набрать воду"
    if near(rack):
        if player.seated and contents==Fill.FRESH and herd.at_stool>=0:
            if use:set_level(Fill.MUDDY)
            return "R   Промыть тряпку"
        if use:carry(false)
        return "R   Поставить ведро"
    return ["Пустое ведро · к колонке или лотку","Чистая вода · к табурету","Грязная вода · к клумбе"][contents]

func _process(dt):
    for i in beds.size():
        wet[i]=maxf(0.,wet[i]-dt)
        beds[i].get_child(1).visible=wet[i]>0
    var text=interact(false) if show_hints and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else ""
    if show_hints and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        if player.resting:text="E   Встать"
        elif player.can_rest():text="E   Присесть под яблоней"
        elif player.seated:text="E   Встать     "+("F   Следующая корова     " if herd.at_stool>=0 else "")+text
        elif player.position.distance_to(player.seat.position)<1.6:text="E   Сесть     "+text
    hints.text=text
    tilt=maxf(0.,tilt-dt)
    if carried:
        var angle=sin(tilt*PI/.86)
        pail.position=Vector3(.366,-.528+.16*angle,-.659)
        pail.rotation.z=deg_to_rad(81.)*angle
    for i in drops.size():
        var t=(.7-tilt-i*.022)/.29
        drops[i].visible=carried and tilt>0. and t>=0. and t<=1.
        if drops[i].visible:
            drops[i].position=pail.to_global(Vector3(-.17,.33,0.)).lerp(target,t)+Vector3(sin(i*2.1)*t*.127,.94*t*(1-t),cos(i*3.8)*t*.127)
