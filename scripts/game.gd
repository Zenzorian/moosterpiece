extends Node3D

enum Fill {EMPTY,FRESH,MUDDY}
const PRICE=5.
# Seconds in which a stream runs dry, as in shaders/flow.gdshader.
const EBB=.35
# The inside of a pail: the height of its rim and its radius. The water in the wash pail stands at BRIM.
const RIM=.325
const ROUND=.17
const BRIM=.24
const MUD=Color(.529,.326,.212)
const Saves=preload("res://scripts/saves.gd")
@onready var player=$Player
@onready var herd=$Herd
@onready var pail=$"Platform/Wash pail"
@onready var rack=pail.position
@onready var trough=$"Details/Water trough"
@onready var tank=$"Details/Cooling tank"
@onready var beds=[$"Garden/West border",$"Garden/North border",$"Garden/West border south"]
@onready var fresh=pail.get_node("Fresh water").mesh
@onready var sun=$Sun
@onready var grade=$"Canvas/Paper grain".material
# The wash pail holds 12 litres. The milk pail waits on the ground left of the stool, its rim has to fit below the udder.
const WASH_SCALE=Vector3(.83,.83,.83)
const PAIL_SCALE=Vector3(.655,.56,.655)
const PARKED=Vector3(-8.82,0.,-5.05)
const UNDER=Vector3(-8.858,.565,-5.9)
var spot=PARKED
# The bail of a pail: the height of its ends, its length and how it lies on the far rim, 0 is upright.
const EARS=.29
const BAIL=.206
const LIES=-1.15
# As far as it can lean back before it lies on the cloth.
const STOPS=1.08
# The grip of a pail in the hand, seen from the middle between the shoulders: on a hanging arm, before the body where the other hand
# dips the cloth, tipped over a flower bed and over the hopper of the tank. tests/figure.gd checks the reach.
const HANG=Vector3(.27,-.50,-.20)
const DIP=Vector3(.02,-.16,-.33)
const TIP=Vector3(.17,-.2,-.38)
const OVER=Vector3(.16,.04,-.38)
# Moved by moves.gd: how far the pail is raised to aloft, how far it is tipped over in radians, how far it is down at the dock, where
# its ears are then, which way it looks there and whether the bail lies down. lift brings it before the body for the cloth.
var raise=0.
var aloft=TIP
var tip=0.
# How far it is turned to the left in the hand, so that the player sees what runs out.
var askew=0.
var down=0.
var dock=Vector3.ZERO
var facing=0.
var laid=false
var lift=0.
var carried=null
var milk_pail:MeshInstance3D
var milking
var moves
var petting
var cats=[]
var machines
var painter
var picnic
var feeding
var story
var rain
var apron
var father
var effects
var sound
var upgrades
var money=0
var due=0.
# The hand slot is closed, and the scene that plays now: stool.gd closes it, evening.gd ends the day.
var retired=false
var scene=null
var murk=0.
var purse=preload("res://scripts/notes.gd").new()
var show_hints=true
var pause=preload("res://scripts/pause.gd").new()
var meter=preload("res://scripts/meter.gd").new()
# From the player to a flower bed. A child of the player, so it does not hit them.
var sight=RayCast3D.new()
var day=1
# What the player has chosen for this noon: "" nothing yet, "sketch", "feed" or "rest", see noon.gd. One deed a noon, herd.dawn() clears it.
var noon_deed=""
var daylight_cycle
# Whether this is a saved game that goes on, and the seconds since the last writing.
var saved=false
var unsaved=0.
var contents=Fill.EMPTY
var wet=[0.,0.,0.]
# What runs from a pail or a cloth: whether it does, what splashes where it lands and in which color, the seconds of its fall, the
# seconds since it began and since it was stopped.
var pouring=false
var lands=[]
var target=Vector3.ZERO
var color=Color.WHITE
var fall=0.
var since=Vector2(9.,9.)
var flow=MultiMeshInstance3D.new()
# While a pail is poured out: the level it has room for at this tilt and the level that is left.
var room=1.
var left=1.
# The bed that gets the water, how far each is wet round the spot, and the milk in the hopper, 0..1.
var soaking=-1
var spread=[0.,0.,0.]
# How far each bed has come from its first day to full bloom, 0..1, by OPEN with every pail, and how much of it is to be seen already.
# It never goes back. On the first day the share MODEST of the flowers is open.
const OPEN=.1
const MODEST=.3
var bloom=[0.,0.,0.]
var blown=[0.,0.,0.]
var painted_beds=[Vector2.INF,Vector2.INF,Vector2.INF]
var purse_state=Vector3i(-1,-1,-1)
var full=0.
var pool=MeshInstance3D.new()
var hints=preload("res://scripts/notes.gd").new()
const Gauge=preload("res://scripts/gauge.gd")
var gauges=["milk","water","feed"].map(func(kind):return Gauge.new(self,kind))
# How much of each lesson of lesson.gd the player has done, 0..1, by the names of milking.gesture().
var learned={}
var lesson=preload("res://scripts/lesson.gd").new(self)
# The pails of water fetched and the pails of milk poured out so far, for scripts/guide.gd.
var rounds=[0,0]
var guide=preload("res://scripts/guide.gd").new(self)
var midday=preload("res://scripts/noon.gd").new(self)

func _ready():
    # A test has a script of its own in place of the tree and plays with the first keys. On the way back to the opening menu the farm
    # loads again, but the keys and the screen are set already.
    var test=get_tree().get_script()!=null
    if test or not Saves.path:
        preload("res://scripts/bindings.gd").begin("" if test else "user://controls.cfg")
        preload("res://scripts/settings.gd").begin("" if test else "user://settings.cfg")
    if not test:Saves.path="user://farm.save"
    herd.day_ended.connect(night)
    var ui=CanvasLayer.new()
    add_child(ui)
    for sheets in [guide,hints,purse,lesson]+gauges+[midday]:ui.add_child(sheets)
    hints.alignment=FlowContainer.ALIGNMENT_CENTER
    hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE,Control.PRESET_MODE_MINSIZE,28)
    hints.grow_vertical=Control.GROW_DIRECTION_BEGIN
    # The pails have the corners at both sides.
    hints.offset_left=Gauge.EDGE+Gauge.SIZE.x+12.
    hints.offset_right=-hints.offset_left
    purse.alignment=FlowContainer.ALIGNMENT_END
    purse.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE,Control.PRESET_MODE_MINSIZE,28)
    pail.scale=WASH_SCALE
    milk_pail=pail.duplicate()
    milk_pail.name="Milk pail"
    # The milk pail is steel instead of turquoise and has no cloth on its rim.
    milk_pail.mesh=tinted(pail.mesh,func(c):return Color(.6,.65,.7).lerp(Color(.93,.94,.95),c.v) if c.g>c.r*1.6 else c)
    milk_pail.get_node("Fresh water").mesh=tinted(fresh,func(c):return Color("fbf6ea"))
    for n in ["Muddy water","Cloth"]:milk_pail.get_node(n).queue_free()
    milk_pail.scale=PAIL_SCALE
    for p in [pail,milk_pail]:solid(p)
    sight.enabled=false
    player.add_child(sight)
    # The bails lie on the far side, or they would hide the milk.
    for p in [pail,milk_pail]:swing(p,LIES)
    herd.tray_moved.connect(move_tray)
    milk_pail.position=spot
    $Platform.add_child(milk_pail)
    effects=preload("res://scripts/effects.gd").new()
    effects.name="Effects"
    add_child(effects)
    milking=preload("res://scripts/milking.gd").new()
    milking.name="Milking"
    add_child(milking)
    machines=preload("res://scripts/machines.gd").new()
    machines.name="Machines"
    add_child(machines)
    picnic=preload("res://scripts/picnic.gd").new()
    picnic.name="Picnic"
    add_child(picnic)
    feeding=preload("res://scripts/feeding.gd").new()
    feeding.name="Feeding"
    add_child(feeding)
    story=preload("res://scripts/story.gd").new()
    story.name="Story"
    add_child(story)
    upgrades=preload("res://scripts/upgrades.gd").new()
    upgrades.name="Upgrades"
    add_child(upgrades)
    moves=preload("res://scripts/moves.gd").new()
    moves.name="Moves"
    add_child(moves)
    petting=preload("res://scripts/petting.gd").new(self)
    painter=preload("res://scripts/painter.gd").new()
    painter.name="Painter"
    add_child(painter)
    rain=preload("res://scripts/rain.gd").new()
    rain.name="Rain"
    add_child(rain)
    apron=preload("res://scripts/apron.gd").new()
    apron.name="Apron"
    add_child(apron)
    father=preload("res://scripts/father.gd").new()
    father.name="Father"
    add_child(father)
    for kind in ["grey","ginger"]:
        cats.append(preload("res://scripts/cat.gd").new())
        cats[-1].kind=kind
        cats[-1].name="Cat "+kind
    for c in cats:add_child(c)
    sound=preload("res://scripts/sound.gd").new()
    sound.name="Sound"
    add_child(sound)
    var top=CanvasLayer.new()
    # Over the opening menu, which shows the settings too.
    top.layer=6
    add_child(top)
    top.add_child(pause)
    var corner=CanvasLayer.new()
    corner.layer=100
    add_child(corner)
    corner.add_child(meter)
    add_child(preload("res://scripts/render_scale.gd").new())
    # The shader makes a stream and four strands of the squares, in the world.
    var sheet=QuadMesh.new()
    sheet.subdivide_width=9
    sheet.subdivide_depth=47
    flow.multimesh=MultiMesh.new()
    flow.multimesh.transform_format=MultiMesh.TRANSFORM_3D
    flow.multimesh.mesh=sheet
    flow.multimesh.instance_count=5
    for i in 5:flow.multimesh.set_instance_transform(i,Transform3D.IDENTITY)
    flow.extra_cull_margin=100.
    flow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    flow.material_override=ShaderMaterial.new()
    flow.material_override.shader=preload("res://shaders/flow.gdshader")
    flow.material_override.set_shader_parameter("bristle",preload("res://art/Gouache.png"))
    flow.hide()
    add_child(flow)
    pool.mesh=CylinderMesh.new()
    pool.mesh.top_radius=ROUND
    pool.mesh.bottom_radius=ROUND
    pool.mesh.height=.002
    pool.material_override=milking.surface
    pool.hide()
    add_child(pool)
    for bed in beds:
        bed.material_override=preload("res://shaders/bed.tres")
        var mat=ShaderMaterial.new()
        mat.shader=preload("res://shaders/damp.gdshader")
        mat.set_shader_parameter("bristle",preload("res://art/Gouache.png"))
        bed.get_child(1).material_override=mat
    set_level(Fill.EMPTY)
    daylight_cycle=preload("res://scripts/daylight.gd").new(self)
    daylight_cycle.update(0.)
    add_to_group("farm")
    quality()
    var kept=null if Saves.anew else Saves.read()
    saved=kept!=null
    if saved:Saves.fill(self,kept)
    blown=bloom.duplicate()

func _notification(what):
    if what==NOTIFICATION_WM_CLOSE_REQUEST:Saves.write(self)

# Copy a painted mesh with new vertex colors.
func tinted(mesh,paint):
    var arrays=mesh.surface_get_arrays(0)
    var colors=arrays[Mesh.ARRAY_COLOR]
    for i in colors.size():colors[i]=paint.call(colors[i])
    arrays[Mesh.ARRAY_COLOR]=colors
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

# Where a pail stands.
func rest(held):
    return rack if held==pail else feeding.PLACE if held==feeding.pail else spot

# Pass a pail to pick it up, null to put the held one back in its place. It starts in the hand, or still in its place for moves.gd.
func carry(item,below=false):
    var held=item if item else carried
    carried=item
    held.get_node("Solid/Box").set_deferred("disabled",item!=null)
    held.reparent(player if item else $Platform,false)
    raise=0.
    tip=0.
    down=0.
    if item:
        if below:
            dock_at(rest(item))
            down=1.
        hold()
        return
    held.transform=Transform3D(Basis.from_scale(PAIL_SCALE if held==milk_pail else WASH_SCALE),rest(held))
    swing(held,LIES)

# The pail comes down here: on the ground with the bail laid down, or with its ears at a point and its mouth ahead.
func dock_at(point,ahead=null):
    laid=ahead==null
    dock=point+(Vector3.UP*EARS*carried.scale.y if laid else Vector3.ZERO)
    facing=0. if laid else atan2(-ahead.x,-ahead.z)

# The physics does not like scaled shapes: the box of a pail gets its real size instead.
func solid(held):
    var box=held.get_node("Solid/Box")
    box.get_parent().scale=Vector3.ONE/held.scale
    box.position*=held.scale
    box.shape=box.shape.duplicate()
    box.shape.size*=held.scale

# Turn the bail on the ears of a pail, 0 is upright.
func swing(held,angle):
    held.get_node("Bail").transform=Transform3D(Basis(Vector3.RIGHT,angle),Vector3(0.,EARS,0.))

# The wooden grip of a pail, now and when it stands at a place.
func grip(held):
    return held.get_node("Bail").to_global(Vector3(0.,BAIL,0.))

func lying(held,at):
    return at+Vector3(0.,EARS+BAIL*cos(LIES),BAIL*sin(LIES))*held.scale

# The pail hangs on its bail under the hand and turns on its ears when the other hand tips it. On the way down the bail falls last.
func hold():
    var size=carried.scale
    var low=smoothstep(0.,.75,down) if laid else down
    var at=HANG.lerp(DIP,smoothstep(0.,1.,lift)).lerp(aloft,raise)
    var yaw=Basis(Vector3.UP,lerp_angle(player.global_rotation.y+askew,facing,low))
    # Tipped farther than the bail leans, the pail takes it along.
    var lean=minf(tip,STOPS)
    var ears=player.to_global(player.chest()+at)-yaw*Vector3.UP.rotated(Vector3.RIGHT,lean-tip)*BAIL*size.y
    ears=ears.lerp(dock,low)+Vector3.UP*.1*sin(PI*low)
    # Its weight swings a little with the steps.
    var sway=.07*player.boots.push*(1.-maxf(low,raise))
    var turned=yaw*Basis(Vector3.RIGHT,sway-tip)
    carried.global_transform=Transform3D(turned*Basis.from_scale(size),ears-turned*Vector3(0.,EARS*size.y,0.))
    swing(carried,lerpf(lean,LIES,smoothstep(.75,1.,down) if laid else 0.))

# What is in a pail stays level while the pail is tipped, up to the rim. Returns the level it has room for: more than that runs out.
func slosh(held,disc,level):
    var slope=held.global_basis.z.y/maxf(held.global_basis.y.y,.05)
    var steep=maxf(absf(slope),.001)
    var high=minf(level+ROUND*steep,RIM)
    # Tipped far, it leaves a part of the bottom dry, and in the end nobody looks into the pail any more.
    var part=minf(1.,high/(2.*ROUND*steep))
    disc.visible=level>0. and part>.35
    var wide=remap(level,.04,.33,.8,1.07)
    disc.transform=Transform3D(Basis(Vector3.RIGHT*wide,Vector3.UP,Vector3(0.,-slope,1.)*wide*part),
        Vector3(0.,high-ROUND*steep*part-BRIM,-signf(slope)*ROUND*(1.-part)))
    return RIM-ROUND*steep if 2.*ROUND*steep<RIM else .5*RIM*pow(RIM/(2.*ROUND*steep),1.5)

# Each dip of the cloth clouds the wash water a little more.
func dip():
    milking.dip()
    cloud(1./milking.dips)

func cloud(amount):
    murk+=amount
    if murk>=.999:set_level(Fill.MUDDY)
    else:pail.get_node("Fresh water").mesh=tinted(fresh,func(c):return c.lerp(MUD,murk*.75))

# Fixed times for the visual tests and the lighting preview.
func daylight(t):
    daylight_cycle.apply(clampf(t,0.,1.))

func quality():
    daylight_cycle.quality(preload("res://scripts/settings.gd").values.quality)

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
    rounds[1]+=1
    sound.play("Coins",machines.HOPPER)

# Let it run from one point to another or stop it, called every frame. splash are the kinds of effects.gd where it lands.
func pour(on,start,end,tint,wide,splash):
    if on and not pouring:since=Vector2.ZERO
    pouring=on
    target=end
    color=tint
    lands=splash
    fall=sqrt(2.*maxf(.05,start.y-end.y)/9.8)
    var paint={"from":start,"to":end,"tint":tint,"wide":wide,"fall":fall}
    for p in paint:flow.material_override.set_shader_parameter(p,paint[p])

# Pour the pail in the hand over its rim as far as it is tipped.
func spill(end,tint,splash):
    var level=milking.level() if carried==milk_pail else BRIM
    left=minf(left,room)
    pour(left<level and left>.012,carried.to_global(Vector3(0.,.328,-.18)),end,tint,.10,splash)

# The water reaches the soil of the bed.
func soak():
    if soaking<0:return
    wet[soaking]=32.
    bloom[soaking]=minf(1.,snappedf(bloom[soaking]+OPEN,.01))
    if spread[soaking]==0.:beds[soaking].get_child(1).material_override.set_shader_parameter("spot",target)
    soaking=-1

# The last cow of the last milking is in the barn.
func night():
    add_child(preload("res://scripts/evening.gd").new())

# It is noon and the player has not chosen a deed for it.
func noon_free():
    return herd.noon and not noon_deed

func near(point,r=1.65):
    return Vector2(point.x,point.z).distance_to(Vector2(player.position.x,player.position.z))<=r

# How much of the afternoon the deed of this noon has taken, 0..1. While she draws the light stays as it was when she took the view.
func spent():
    return {"feed":feeding.share(),"sketch":float(not scene and (not herd.noon or not painter.sketch.is_empty()))}.get(noon_deed,0.)

# How far a place is from the player, more if she looks elsewhere: what she looks at goes before what is a little nearer.
func aside(point):
    var off=(point-player.global_position)*Vector3(1.,0.,1.)
    return off.length()+(-player.global_basis.z).angle_to(off)

# The machines work without hands, or the summer is over: nothing is left to do at the stool.
func hands_free():
    return (upgrades.automatic() or story.over) and not retired

func stow(way):
    # The sheet may have been opened while she got up.
    if upgrades.menu.visible:upgrades.toggle()
    scene=preload("res://scripts/stool.gd").new()
    scene.way=way
    add_child(scene)

# With other it is the key F: what goes the second way, see below.
func interact(use,other=false):
    if scene or moves.busy():return ""
    if player.seated:
        var j=herd.at_stool
        if j>=0 and milking.dirt[j]>0 and milking.soak==0. and contents==Fill.FRESH and not machines.wash and not machines.basin:
            if use:
                dip()
                moves.rinse()
            return "R   Смочить тряпку"
        if machines.ready_for_cups():
            if use:moves.attach()
            return "R   Надеть стаканы"
        for c in cats:
            if c.thirsty():
                if use and c.gulp<0.:milking.give(c)
                return c.own.hint
        return ""
    if not carried:
        var treat=picnic.offer(use)
        if treat or player.resting:return treat
        # The thing in reach she looks at: [point, hint, action, the other action if it is a choice]. A pail that is not worth a walk stays where it is and has no action.
        var things=[[rack,"R   Взять ведро с грязной водой" if contents==Fill.MUDDY else "R   Взять ведро для воды",moves.take.bind(pail)]]
        # With own water the washers muddy no more of it: until the beds are in full bloom she fetches clean water for them.
        var thirsty=machines.spring and bloom.min()<1.
        if contents==Fill.FRESH and not thirsty:things=[[rack,"Вода в ведре чистая, менять не нужно"]]
        if rain.caught>0. and rain.now>.2:things=[[rack,"Дождь наполнит ведро сам"]]
        if machines.spring and contents!=Fill.MUDDY and not thirsty:things=[[rack,"У автомойки своя вода, ведро не нужно"]]
        if not machines.pipes:things.append([spot,"R   Взять ведро для молока",moves.take.bind(milk_pail)] if milking.pail>0 else [spot,"Ведро для молока пустое, нести нечего"])
        # After the summer she may still sit down and milk by hand, and for that she needs the key E.
        if hands_free():things.append([player.seat.position,("E   " if upgrades.automatic() else "R   ")+"Убрать табурет в угол     F   Отнести к мольберту",moves.stow.bind("farm"),moves.stow.bind("self")])
        if story.apron() and sound.within(player.global_position):things.append([apron.NAIL,"E   Надеть мамин фартук     F   Забрать под кисти",apron.take.bind("farm"),apron.take.bind("self")])
        if father.offer():things.append([father.STAND,"E   Подписать картину",father.sign_])
        things.append_array(feeding.offer())
        things=things.filter(func(a):return near(a[0]))
        if things.any(func(a):return a.size()>2):things=things.filter(func(a):return a.size()>2)
        things.sort_custom(func(a,b):return aside(a[0])<aside(b[0]))
        if things and things[0][1].begins_with("E   ") and rival()<aside(things[0][0]):things.pop_front()
        if things.is_empty():return painter.offer(use) if rival()==INF else ""
        if use and things[0].size()>2:things[0][2].call()
        if other and things[0].size()>3:things[0][3].call()
        return things[0][1]
    if carried==milk_pail:
        var hopper=machines.HOPPER
        if milking.pail>0 and near(hopper,2.):
            var value=roundi(milking.pail*price())
            if use:moves.tip_out(hopper+(hopper-tank.position).slide(Vector3.UP).normalized()*.58,hopper+Vector3.DOWN*.08,.14,OVER,Color("f7f0e2"),["patter"],sell)
            return "R   "+tr("Вылить молоко в резервуар   +%d")%value
        if near(spot):
            if use:moves.put()
            return "R   Поставить ведро"
        return "Молоко · к резервуару" if milking.pail>0 else "Пустое ведро · к табурету"
    if carried==feeding.pail:return feeding.carrying(use)
    if contents==Fill.MUDDY or contents==Fill.FRESH and machines.spring:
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
            sight.global_position=player.position+Vector3.UP*.85
            sight.target_position=edge+Vector3.UP*.68-sight.global_position
            sight.force_raycast_update()
            if sight.is_colliding():continue
            which=i
            best=diff.length()
            pour_point=edge.move_toward(beds[i].position,.29)
        if which>=0:
            if use:
                pour_point.y=.035
                soaking=which
                moves.tip_out(moves.by(pour_point,.85),pour_point,.22,TIP,Color("b08a66",.6) if contents==Fill.MUDDY else Color("bcd6da",.6),["plop","patter"],func():
                    soak()
                    set_level(Fill.EMPTY))
            return "R   Полить цветы"
    if contents==Fill.EMPTY and near(trough.position):
        if use:moves.scoop()
        return "R   Зачерпнуть воду"
    if near(rack):
        if use:moves.put()
        return "R   Поставить ведро"
    return ["Пустое ведро · к корыту с водой","Чистая вода · к клумбе" if machines.spring else "Чистая вода · к табурету","Грязная вода · к клумбе"][contents]

# What needs no pail is on the key E, and so are the cow to pet and the stool: how near the nearer one of these is, see aside(). She
# does what she looks at, and draws where there is nothing else to do.
func rival():
    var pet=petting.find()
    return minf(pet.score if pet else INF,aside(player.seat.global_position) if player.can_sit() else INF)

func sitting(text):
    return milking.hint()+"\n"+("E   Встать и отпустить корову     " if player.parting() else "E   Встать     ")+("F   Следующая корова     " if herd.at_stool>=0 else "")+text

# The hints of a standing player: the key E pets a cow or sits down, if it is not for something else here.
func standing(text):
    var own=text.begins_with("E   ")
    var pet="" if own else petting.hint()
    if player.can_sit() and not own:return (pet if pet else "E   Сесть")+"     "+text
    if milking.slot()>0 and herd.held[milking.slot()]>=0:text=machines.state(milking.slot())[1]+"\n"+text
    return pet+"     "+text if pet else text

# A number with one digit after the decimal sign of the language.
func tenth(x):
    return ("%.1f"%x).replace(".",tr(",","decimal sign"))

func _process(dt):
    unsaved+=dt
    if unsaved>Saves.EVERY:
        unsaved=0.
        pause.kept=Saves.write(self)
    daylight_cycle.update(dt)
    for i in beds.size():
        wet[i]=maxf(0.,wet[i]-dt)
        spread[i]=move_toward(spread[i],12. if wet[i]>0. else 0.,dt*(.5 if wet[i]>0. else 2.))
        blown[i]=move_toward(blown[i],bloom[i],dt*.015)
        var paint=Vector2(spread[i],blown[i])
        if painted_beds[i].x!=paint.x:
            var damp=beds[i].get_child(1)
            damp.visible=spread[i]>0.
            damp.material_override.set_shader_parameter("wide",.08+spread[i])
        if painted_beds[i].y!=paint.y:
            beds[i].set_instance_shader_parameter("bloom",lerpf(MODEST,1.,blown[i]))
        painted_beds[i]=paint
    var text=interact(false) if show_hints and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else ""
    if show_hints and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        if player.resting or player.can_rest():
            text=(text+"     " if text.begins_with("R   ") else "")+("E   Встать" if player.resting else "E   Присесть под яблоней")
        elif player.seated:text=sitting(text)
        else:text=guide.says(standing(text))
        if scene:text=scene.hint
        elif herd.noon and not player.seated and not moves.busy() and not text:
            # Where the chosen deed is done.
            text={feed="Корм для коров лежит в коровнике у сена",sketch="Рисовать можно на траве во дворе"}.get(noon_deed,"")
        elif story.over and not player.seated and not text:text="Лето кончилось. Картина в доме ждёт подписи"
        elif hands_free() and not player.seated and not text:text="Всё делают аппараты. Табурет у помоста больше не нужен"
    # A letter and the sheet on her knees wait for their keys: they are named even when the hints are off.
    elif not show_hints and scene and (scene.get("letter") or scene.get("drawing")!=null):text=scene.hint
    hints.due=guide.wants()
    hints.text=text
    # The menu has the money in its title.
    purse.visible=not upgrades.menu.visible and not (scene and scene.away)
    purse.due="Tab   Прокачка" if upgrades.calls() else ""
    var balance=Vector3i(money,int(show_hints),int(pause.kept))
    if balance!=purse_state or purse.stamp!=purse.Bindings.stamp:
        purse_state=balance
        purse.text=tr("Деньги  %d")%money+("\nTab   Прокачка" if show_hints else "")+("" if pause.kept else "\n"+tr(pause.LOST))
    for gauge in gauges:gauge.follow(dt)
    lesson.follow(dt)
    guide.follow(dt)
    var fill=milking.pail/milking.capacity
    var surface=milk_pail.get_node("Fresh water")
    lift=move_toward(lift,1. if milking.rag else 0.,dt/.35)
    if carried:hold()
    var over=slosh(milk_pail,surface,minf(left,milking.level()) if fill>0. else 0.)
    room=slosh(pail,pail.get_node("Muddy water" if contents==Fill.MUDDY else "Fresh water"),minf(left,BRIM) if contents!=Fill.EMPTY else BRIM*rain.caught)
    if carried==milk_pail:room=over
    since=Vector2(since.x+dt,0. if pouring else since.y+dt)
    flow.visible=since.y<fall+EBB
    flow.material_override.set_shader_parameter("since",since)
    var landed=since.x>fall and since.y<fall+EBB*.7
    # The first water slaps on the soil.
    if landed and since.x-dt<=fall and carried==pail:sound.play("Spill",target)
    if landed:
        effects.keep(dt*24.,lands,target,Vector3.UP,Color(color,1.))
        sound.run("Tank" if carried==milk_pail else "Watering",target)
        soak()
    # Milk gathers in the hopper and drains into the tank.
    full=move_toward(full,1. if landed and carried==milk_pail else 0.,dt/.45)
    pool.visible=full>0.
    var high=lerpf(-.15,-.07,smoothstep(0.,1.,full))
    pool.position=machines.HOPPER+Vector3.UP*high
    pool.scale=Vector3(1.,1./.95,1.)*(.95*(.151+high*.667)/ROUND)
