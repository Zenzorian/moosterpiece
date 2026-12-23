extends Node3D

enum Fill {EMPTY,FRESH,MUDDY}
const PRICE=5.
const MUD=Color(.529,.326,.212)
@onready var player=$Player
@onready var herd=$Herd
@onready var pail=$"Platform/Wash pail"
@onready var rack=pail.position
@onready var pump=$"Details/Hand pump and stone basin"
@onready var trough=$"Details/Water trough"
@onready var tank=$"Details/Cooling tank"
@onready var beds=[$"Garden/West border",$"Garden/North border",$"Garden/West border south"]
@onready var fresh=pail.get_node("Fresh water").mesh
@onready var sun=$Sun
@onready var grade=$"Canvas/Paper grain".material
# The milk pail waits on the ground left of the stool. The rim has to fit below the udder.
const PAIL_SCALE=Vector3(.655,.56,.655)
const PARKED=Vector3(-8.82,0.,-4.92)
const UNDER=Vector3(-8.858,.565,-5.9)
var spot=PARKED
# A pail in the hand, seen from the middle between the shoulders: on a hanging arm, before the body where the other hand dips the
# cloth, tipped over a flower bed, and tipped over the tank, as high as the arm goes. tests/figure.gd checks the reach.
const HANG=Vector3(.30,-.805,-.414)
const DIP=Vector3(.04,-.56,-.34)
const TIP=Vector3(.42,-.05,-.62)
const OVER=Vector3(.45,.36,-.444)
var lift=0.
var carried=null
var milk_pail:MeshInstance3D
# The wash pail with the cloth over its rim, and without it while the cloth is in the hand.
@onready var draped=pail.mesh
var bare:ArrayMesh
var milking
var machines
var upgrades
var money=0
var due=0.
# The hand slot is closed, and the scene that closes it while it plays.
var retired=false
var scene=null
var murk=0.
var drop_mat:StandardMaterial3D
var purse:Label
var show_hints=true
var contents=Fill.EMPTY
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
    hints.offset_top=-120
    hints.offset_bottom=-42
    hints.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    hints.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    hints.add_theme_font_size_override("font_size",26)
    hints.add_theme_color_override("font_color",Color("fff9dc"))
    hints.add_theme_color_override("font_outline_color",Color("452e24df"))
    hints.add_theme_constant_override("outline_size",6)
    purse=hints.duplicate()
    ui.add_child(purse)
    purse.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    purse.offset_left=-260
    purse.offset_right=-28
    purse.offset_top=20
    purse.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    milk_pail=pail.duplicate()
    milk_pail.name="Milk pail"
    # Drop the wash cloth (cream and red) from the rim. The milk pail is steel instead of turquoise.
    bare=tinted(draped,func(c):return null if c.to_html(false) in ["fff0c8","b44637"] else c)
    milk_pail.mesh=tinted(bare,func(c):return Color(.6,.65,.7).lerp(Color(.93,.94,.95),c.v) if c.g-c.r>.15 else c)
    milk_pail.get_node("Fresh water").mesh=tinted(fresh,func(c):return Color("fbf6ea"))
    milk_pail.get_node("Muddy water").queue_free()
    # The handle lies on the far side, or it would hide the milk.
    milk_pail.rotation.y=PI
    milk_pail.scale=PAIL_SCALE
    herd.tray_moved.connect(move_tray)
    milk_pail.position=spot
    $Platform.add_child(milk_pail)
    milking=preload("res://scripts/milking.gd").new()
    milking.name="Milking"
    add_child(milking)
    machines=preload("res://scripts/machines.gd").new()
    machines.name="Machines"
    add_child(machines)
    upgrades=preload("res://scripts/upgrades.gd").new()
    upgrades.name="Upgrades"
    add_child(upgrades)
    var drop=SphereMesh.new()
    drop.radius=.022
    drop.height=.059
    drop.radial_segments=6
    drop.rings=3
    drop_mat=StandardMaterial3D.new()
    drop_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    drop.material=drop_mat
    for i in 18:
        var m=MeshInstance3D.new()
        m.mesh=drop
        add_child(m)
        drops.append(m)
        m.hide()
    set_level(Fill.EMPTY)

# Copy a painted mesh with new vertex colors; paint returns null to drop a vertex and its triangles.
func tinted(mesh,paint):
    var arrays=mesh.surface_get_arrays(0)
    var colors=arrays[Mesh.ARRAY_COLOR]
    var gone={}
    for i in colors.size():
        var c=paint.call(colors[i])
        if c==null:gone[i]=true
        else:colors[i]=c
    arrays[Mesh.ARRAY_COLOR]=colors
    var index=arrays[Mesh.ARRAY_INDEX]
    var kept=PackedInt32Array()
    for t in range(0,index.size(),3):
        if not (gone.has(index[t]) or gone.has(index[t+1]) or gone.has(index[t+2])):kept.append_array([index[t],index[t+1],index[t+2]])
    arrays[Mesh.ARRAY_INDEX]=kept
    var out=ArrayMesh.new()
    out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return out

func set_level(value):
    contents=value
    murk=0.
    pail.get_node("Fresh water").mesh=fresh
    pail.get_node("Fresh water").visible=value==Fill.FRESH
    pail.get_node("Muddy water").visible=value==Fill.MUDDY

func move_tray(amount):
    # Up over the edge of the deck, in past the hind hoof, then under the teats.
    spot.x=lerpf(lerpf(PARKED.x,-8.766,smoothstep(.2,.5,amount)),UNDER.x,smoothstep(.75,1.,amount))
    spot.y=lerpf(PARKED.y,UNDER.y,smoothstep(0.,.45,amount))+.05*sin(PI*amount)
    spot.z=lerpf(PARKED.z,UNDER.z,smoothstep(.3,.95,amount))
    if carried!=milk_pail:milk_pail.position=spot

# Pass a pail to pick it up, null to put the held one back in its place.
func carry(item):
    var held=item if item else carried
    carried=item
    held.get_node("Solid/Box").set_deferred("disabled",item!=null)
    held.reparent(player if item else $Platform,false)
    held.transform=Transform3D(Basis(Vector3.UP,PI if held==milk_pail and not item else 0.),Vector3.ZERO)
    held.scale=Vector3.ONE*.83 if item else (Vector3.ONE if held==pail else PAIL_SCALE)
    if item:hold()
    else:held.position=rack if held==pail else spot

# How far the pail in the hand is up from the hanging arm, 0..1.
func raised():
    return maxf(smoothstep(0.,1.,lift),sin(tilt*PI/.86))

func hold():
    var angle=sin(tilt*PI/.86)
    carried.position=player.chest()+HANG.lerp(DIP,smoothstep(0.,1.,lift)).lerp(TIP if carried==pail else OVER,angle)
    carried.rotation.z=deg_to_rad(81.)*angle

# Each dip of the cloth clouds the wash water a little more.
func dip():
    milking.dip()
    cloud(1./milking.dips)

func cloud(amount):
    murk+=amount
    if murk>=.999:set_level(Fill.MUDDY)
    else:pail.get_node("Fresh water").mesh=tinted(fresh,func(c):return c.lerp(MUD,murk*.75))

# Time of day from day progress 0..1: a low morning sun in the east, the tuned afternoon light at midday,
# a low sun in the west in the evening. The painted shaders ignore light colour, so the warmth goes into the frame grade.
func daylight(t):
    var k=smoothstep(0.,.5,t) if t<.5 else smoothstep(.5,1.,t)
    var a=deg_to_rad(lerpf(20.,142.7,k) if t<.5 else lerpf(142.7,172.,k))
    var e=deg_to_rad(lerpf(15.,51.6,k) if t<.5 else lerpf(51.6,9.,k))
    sun.basis=Basis.looking_at(-Vector3(cos(a)*cos(e),sin(e),sin(a)*cos(e)))
    grade.set_shader_parameter("grade",Vector3(.95,.985,1.06).lerp(Vector3.ONE,smoothstep(0.,.35,t)).lerp(Vector3(1.03,.79,.6),smoothstep(.6,1.,t)))

# Milk price with the care bonuses.
func price():
    return PRICE*(1.+upgrades.bonus())

# Milk reaches the tank and is paid at once; the fraction of a coin is kept for later.
func earn(litres):
    due+=litres*price()
    var whole=int(due+.000001)
    money+=whole
    due-=whole

func sell():
    money+=roundi(milking.pail*price())
    milking.pail=0.

func pour(point,color):
    tilt=.86
    target=point
    drop_mat.albedo_color=color

func near(point,r=1.65):
    return Vector2(point.x,point.z).distance_to(Vector2(player.position.x,player.position.z))<=r

# Every machine works without hands, so nothing is left to do at the stool.
func hands_free():
    return upgrades.automatic() and not retired

func stow():
    scene=preload("res://scripts/stool.gd").new()
    add_child(scene)

func interact(use):
    if scene:return ""
    var j=milking.cow()
    var at=milking.slot()
    if (player.seated or at>0 and carried==pail) and j>=0 and milking.dirt[j]>0 and milking.soak==0. and contents==Fill.FRESH and carried!=milk_pail and not machines.wash:
        if use:dip()
        return "R   Смочить тряпку"
    if not carried:
        if player.seated:return ""
        var cup=machines.attach(at,use)
        if cup:return cup
        # The nearest thing in reach: [point, hint, action].
        var things=[[rack,"R   Взять ведро",carry.bind(pail)]]
        if machines.collect==0:things.append([spot,"R   Взять ведро для молока",carry.bind(milk_pail)])
        if machines.collect==1 and milking.pail>0:things.append([machines.VAT,"R   Слить лоток в резервуар   +%d"%roundi(milking.pail*price()),sell])
        if hands_free():things.append([player.seat.position,"R   Убрать табурет в угол",stow])
        var flat=Vector2(player.position.x,player.position.z)
        things=things.filter(func(a):return near(a[0]))
        things.sort_custom(func(a,b):return flat.distance_to(Vector2(a[0].x,a[0].z))<flat.distance_to(Vector2(b[0].x,b[0].z)))
        if things.is_empty():return ""
        if use:things[0][2].call()
        return things[0][1]
    if carried==milk_pail:
        var top=tank.to_global(tank.mesh.get_aabb().get_center()+Vector3(0,.97,0))
        if milking.pail>0 and near(top,2.):
            var value=roundi(milking.pail*price())
            if use:
                sell()
                pour(top,Color("fffaf0"))
            return "R   Вылить молоко в резервуар   +%d"%value
        if near(spot):
            if use:carry(null)
            return "R   Поставить ведро"
        return "Молоко %.1f л · к резервуару"%milking.pail if milking.pail>0 else "Пустое ведро · к табурету"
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
                pour_point.y=.035
                pour(pour_point,Color("bb8951"))
                set_level(Fill.EMPTY)
            return "R   Полить цветы"
    if contents==Fill.EMPTY and (near(pump.position) or near(trough.position)):
        if use:set_level(Fill.FRESH)
        return "R   Набрать воду"
    if near(rack):
        if use:carry(null)
        return "R   Поставить ведро"
    return ["Пустое ведро · к колонке или лотку","Чистая вода · к табурету","Грязная вода · к клумбе"][contents]

func _process(dt):
    daylight(herd.progress())
    for i in beds.size():
        wet[i]=maxf(0.,wet[i]-dt)
        beds[i].get_child(1).visible=wet[i]>0
    var text=interact(false) if show_hints and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else ""
    if show_hints and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        if player.resting:text="E   Встать"
        elif player.can_rest():text="E   Присесть под яблоней"
        elif player.seated:text=milking.hint()+"\n"+"E   Встать     "+("F   Следующая корова     " if herd.at_stool>=0 else "")+text
        elif not retired and player.position.distance_to(player.seat.position)<1.6:text="E   Сесть     "+text
        elif milking.slot()>0:text=machines.state(milking.slot())[1]+"\n"+text
        if scene:text=""
        elif hands_free() and not player.seated and not text:text="Всё делают аппараты. Табурет у помоста больше не нужен"
    hints.text=text
    purse.text="Деньги  %d"%money+("\nTab   Прокачка" if show_hints else "")
    var fill=milking.pail/milking.capacity
    var surface=milk_pail.get_node("Fresh water")
    surface.visible=fill>0
    surface.position.y=milking.level()-.24
    var wide=remap(milking.level(),.04,.33,.8,1.07)
    surface.scale=Vector3(wide,1.,wide)
    tilt=maxf(0.,tilt-dt)
    lift=move_toward(lift,1. if milking.rag else 0.,dt/.35)
    if carried:hold()
    for i in drops.size():
        var t=(.7-tilt-i*.022)/.29
        drops[i].visible=carried!=null and tilt>0. and t>=0. and t<=1.
        if drops[i].visible:
            drops[i].position=carried.to_global(Vector3(-.17,.33,0.)).lerp(target,t)+Vector3(sin(i*2.1)*t*.127,.94*t*(1-t),cos(i*3.8)*t*.127)
