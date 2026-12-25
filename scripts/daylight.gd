extends RefCounted
# One palette for the farm, its sky, and the existing paper and valley passes.
# Stops follow the herd, not the wall clock. Colours below are display RGB.
const HOURS=[0.,.12,.30,.50,.72,.90,1.]
var azimuth=curve([20.,41.,84.,128.,150.,164.,172.])
var altitude=curve([10.,23.,42.,52.,33.,12.,3.])
var energy=curve([.94,1.06,1.,1.,1.04,1.14,.26])
var sunlight=ramp(["ffcb9c","ffdfb8","fff4e6","ffffff","fff0d5","ffb975","ff927e"])
var fill=ramp(["deebff","f2f6ff","fafcff","ffffff","fff7fa","eeddf7","ab9fcf"])
var horizon=ramp(["ffcfb6","ffe3bd","ffeed5","fce5c2","ffe0b5","ffac78","f99a96"])
var middle=ramp(["94b5dc","7abeeb","62afe9","51ace4","7cbbe3","c49bc0","946fa7"])
var zenith=ramp(["5e80b8","3782be","2972b3","1f55a5","3366b0","595d9e","323969"])
var clouds=ramp(["ffe5da","ffefd9","fffaf2","ffffff","fff3db","ffc792","ff9e9d"])
var cloud_base=ramp(["ada0c6","b7bddb","c4ceec","c5d3f5","c6bcdc","aa8cb5","685786"])
var air=ramp(["b3c9ec","92c4e4","7fb2df","719fd6","a6afdc","d69ebb","ac80b1"])
var glow=curve([.39,.36,.29,.26,.32,.43,.38])
var fog=curve([.32,.17,0.,0.,0.,.035,.10])
var haze=curve([.99,.95,.90,.87,.92,.99,1.])
var phase=0.
var herd_size=0
var raw_start=0.
var phase_start=0.
var last=-1.
var last_day=-1
var local_air
var day=0
var farm
var sky
var valley
var env
var enabled={"light":true,"sky":true,"air":true,"paper":true,"clouds":true,"lamps":true,"details":true}
var original=false
# The low quality: no pass of the valley air over the whole frame, its haze is in the shaders, and the far land is a picture in the sky.
# The shadows are coarser, the lawn has half of its blades, and there is neither SMAA nor glow.
var low=false

static func ramp(values):
    var g=Gradient.new()
    g.offsets=PackedFloat32Array(HOURS)
    g.colors=PackedColorArray(values.map(func(value):return Color(value)))
    return g

static func curve(values):
    var f=Curve.new()
    f.max_value=maxf(1.,values.max())
    for i in HOURS.size():
        var slope=0.
        if i>0 and i<HOURS.size()-1:
            var a=(values[i]-values[i-1])/(HOURS[i]-HOURS[i-1])
            var b=(values[i+1]-values[i])/(HOURS[i+1]-HOURS[i])
            if a*b>0.:slope=2.*a*b/(a+b)
        f.add_point(Vector2(HOURS[i],values[i]),slope,slope)
    return f

static func rgb(c):
    return Vector3(c.r,c.g,c.b)

func _init(scene):
    farm=scene
    local_air=preload("res://scripts/farm_air.gd").new()
    farm.add_child(local_air)
    env=farm.get_node("Summer").environment
    sky=env.sky.sky_material
    valley=farm.player.eyes.get_node("Valley air").mesh.material

func quality(poor):
    if poor==low:return
    low=poor
    farm.player.eyes.get_node("Valley air").visible=not low
    for n in farm.get_node("Alpine meadow").get_children():if n.name.begins_with("Far "):n.visible=not low
    for n in farm.get_node("Valley/Wind in the grass").get_children():if n.name.begins_with("Spare "):n.visible=not low
    if low:sky.set_shader_parameter("far_view",load("res://art/FarValley.webp"))
    sky.set_shader_parameter("far_on",low)
    var usual=ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")
    RenderingServer.directional_shadow_atlas_set_size(usual/2 if low else usual,true)
    farm.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if low else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    # With the border nearer the small things past it lose their shadows.
    farm.sun.directional_shadow_split_1=.3 if low else .1
    farm.get_tree().root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if low else ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa")
    env.glow_enabled=not low
    apply(maxf(last,0.))

func update(dt):
    var target=farm.herd.progress()
    var n=farm.herd.get_child_count()
    if day!=farm.day:
        day=farm.day
        phase=target
        raw_start=0.
        phase_start=0.
    elif n!=herd_size:
        raw_start=target
        phase_start=phase
    else:
        # New cows can change the denominator mid-round. Never roll the sky back.
        if raw_start<1.:
            target=remap(target,raw_start,1.,phase_start,1.)
        phase=move_toward(phase,maxf(phase,target),dt*.008)
    herd_size=n
    if phase!=last or day!=last_day:apply(phase)

func apply(t):
    last=t
    last_day=farm.day
    var sun=farm.sun
    var paper=farm.grade
    var lighting=enabled.light and not original
    var tint=enabled.paper and not original
    var atmosphere=enabled.air and not original
    var a=azimuth.sample(t)
    var e=altitude.sample(t)
    if not lighting:
        var k=smoothstep(0.,.5,t) if t<.5 else smoothstep(.5,1.,t)
        a=lerpf(20.,142.7,k) if t<.5 else lerpf(142.7,172.,k)
        e=lerpf(15.,51.6,k) if t<.5 else lerpf(51.6,9.,k)
    a=deg_to_rad(a)
    e=deg_to_rad(e)
    var direction=Vector3(cos(a)*cos(e),sin(e),sin(a)*cos(e))
    sun.basis=Basis.looking_at(-direction)
    sun.light_color=sunlight.sample(t) if lighting else Color.WHITE
    sun.light_energy=energy.sample(t) if lighting else 1.
    RenderingServer.global_shader_parameter_set("farm_fill",rgb(fill.sample(t).srgb_to_linear()) if lighting else Vector3.ONE)
    var dim=sin(t*PI)*.24 if enabled.clouds and not original else 0.
    RenderingServer.global_shader_parameter_set("farm_cloud",dim)
    var daytime_sky=enabled.sky and not original
    var weather=sin(float(farm.day-1)*2.4)
    sky.set_shader_parameter("paint_day",daytime_sky)
    sky.set_shader_parameter("stars",smoothstep(.945,1.,t) if daytime_sky else 0.)
    sky.set_shader_parameter("cover",1.-.12*absf(weather) if daytime_sky else 1.)
    sky.set_shader_parameter("day_turn",fposmod(float(farm.day-1)*.382,1.) if daytime_sky else 0.)
    sky.set_shader_parameter("horizon",rgb(horizon.sample(t)))
    sky.set_shader_parameter("middle",rgb(middle.sample(t)))
    sky.set_shader_parameter("zenith",rgb(zenith.sample(t)))
    sky.set_shader_parameter("highlights",rgb(clouds.sample(t).srgb_to_linear()))
    sky.set_shader_parameter("lowlight",rgb(cloud_base.sample(t).srgb_to_linear()))
    valley.set_shader_parameter("air_color",rgb(air.sample(t).srgb_to_linear()) if atmosphere else Vector3(.163,.355,.674))
    valley.set_shader_parameter("haze",haze.sample(t) if atmosphere else .92)
    valley.set_shader_parameter("mist_amount",fog.sample(t)*(1.+.5*weather) if atmosphere else 0.)
    var hour=HOURS.rfind_custom(func(h):return h<=t)
    hour=mini(hour,HOURS.size()-2)
    sky.set_shader_parameter("far_hour",hour+inverse_lerp(HOURS[hour],HOURS[hour+1],t))
    var tone=valley.get_shader_parameter("air_color")
    RenderingServer.global_shader_parameter_set("farm_air",Vector4(tone.x,tone.y,tone.z,valley.get_shader_parameter("haze")))
    RenderingServer.global_shader_parameter_set("farm_mist",Vector2(valley.get_shader_parameter("mist_amount"),float(low)))
    env.glow_intensity=glow.sample(t) if tint else .37
    paper.set_shader_parameter("finish",tint)
    paper.set_shader_parameter("detail",.25 if tint else .33)
    paper.set_shader_parameter("vignette",.082+.042*smoothstep(.72,1.,t) if tint else .102)
    var old=Vector3(.95,.985,1.06).lerp(Vector3.ONE,smoothstep(0.,.35,t)).lerp(Vector3(1.03,.79,.6),smoothstep(.6,1.,t))
    paper.set_shader_parameter("grade",old if original else Vector3.ONE)
    var details=enabled.details and not original
    var lamps=enabled.lamps and not original
    var dusk=smoothstep(.83,.98,t) if lamps else 0.
    var dew=1.-smoothstep(.04,.27,t) if details else 0.
    RenderingServer.global_shader_parameter_set("farm_evening",Vector4(t,dusk,dew,float(lamps)))
    local_air.paint(t,direction,details)
