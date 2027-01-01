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
# The same under the clouds of rain.gd: one soft grey light without shadows.
const RAIN={sunlight="dde6ec",fill="dce8f0",horizon="c4cfd2",middle="a0b0ba",zenith="7c909f",clouds="a9b4bd",cloud_base="6d7b8b",air="9fb2bf"}
var wet=0.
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
# Medium and low apply the haze in the materials. Medium keeps the distant land and
# the paper. Low draws the far land in the sky and skips the paper pass as well.
var low=false
# As in scripts/settings.gd: 0 low, 2 medium, 1 high.
var level=1
var configured=false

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

func quality(n):
    if configured and n==level:return
    configured=true
    level=n
    low=n==0
    var high=n==1
    farm.player.eyes.get_node("Valley air").visible=high
    farm.get_node("Canvas/Paper grain").visible=not low
    # Keep the full filter branch-free on high. Both variants share the same uniforms.
    farm.grade.shader=preload("res://shaders/canvas_medium.gdshader") if n==2 else preload("res://shaders/canvas.gdshader")
    for g in farm.get_node("Alpine meadow").get_children():if g.name.begins_with("Far "):g.visible=not low
    for g in farm.get_node("Valley/Wind in the grass").get_children():if g.name.begins_with("Spare "):g.visible=high
    if low:sky.set_shader_parameter("far_view",load("res://art/FarValley.webp"))
    sky.set_shader_parameter("far_on",low)
    var usual=ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")
    RenderingServer.directional_shadow_atlas_set_size(usual if high else usual/2,true)
    farm.sun.shadow_enabled=not low
    farm.sun.directional_shadow_max_distance=58. if high else 36.
    farm.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    # With the border nearer the small things past it lose their shadows.
    farm.sun.directional_shadow_split_1=.1 if high else .3
    # Hard shadows for a third less than soft ones. The coarse map would draw stripes on a wall in a slanting sun, so it stands off more.
    farm.sun.light_angular_distance=1.1 if high else 0.
    farm.sun.shadow_bias=.043 if high else .08
    var view=farm.get_tree().root
    view.use_taa=not low and ProjectSettings.get_setting("rendering/anti_aliasing/quality/use_taa")
    view.screen_space_aa=ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa") if high else (Viewport.SCREEN_SPACE_AA_FXAA if low else Viewport.SCREEN_SPACE_AA_DISABLED)
    # Only meshes with imported levels of detail are affected. Leave the user's render scale alone.
    view.mesh_lod_threshold=ProjectSettings.get_setting("rendering/mesh_lod/lod_change/threshold_pixels",1.)*[3.,1.,1.75][n]
    env.glow_enabled=not low
    apply(maxf(last,0.))

func update(dt):
    var target=farm.herd.hour()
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
        # New cows can change the denominator mid-round. Never roll the sky back, and let the sun be at its middle for the noon.
        # What the deed of the noon takes comes on top of that.
        var end=.5 if maxf(raw_start,phase_start)<.5 else 1.
        if raw_start<end and target<=end:
            target=remap(target,raw_start,end,phase_start,end)
        phase=move_toward(phase,maxf(phase,target),dt*.008)
    herd_size=n
    if phase!=last or day!=last_day:apply(phase)

# A colour of the hour, greyer in the rain.
func tone(colors,t,name):
    return colors.sample(t).lerp(Color(RAIN[name]),wet)

func apply(t):
    last=t
    last_day=farm.day
    wet=smoothstep(0.,.7,preload("res://scripts/rain.gd").share(farm.day,t))
    var sun=farm.sun
    var paper=farm.grade
    var a=deg_to_rad(azimuth.sample(t))
    var e=deg_to_rad(altitude.sample(t))
    var direction=Vector3(cos(a)*cos(e),sin(e),sin(a)*cos(e))
    sun.basis=Basis.looking_at(-direction)
    sun.light_color=tone(sunlight,t,"sunlight")
    sun.light_energy=energy.sample(t)*lerpf(1.,.3,wet)
    RenderingServer.global_shader_parameter_set("farm_fill",rgb(tone(fill,t,"fill").srgb_to_linear())*lerpf(1.,1.12,wet))
    RenderingServer.global_shader_parameter_set("farm_cloud",sin(t*PI)*.24*(1.-wet))
    var weather=sin(float(farm.day-1)*2.4)
    sky.set_shader_parameter("stars",smoothstep(.945,1.,t))
    sky.set_shader_parameter("cover",lerpf(1.-.12*absf(weather),1.,wet))
    sky.set_shader_parameter("veil",wet)
    sky.set_shader_parameter("day_turn",fposmod(float(farm.day-1)*.382,1.))
    sky.set_shader_parameter("horizon",rgb(tone(horizon,t,"horizon")))
    sky.set_shader_parameter("middle",rgb(tone(middle,t,"middle")))
    sky.set_shader_parameter("zenith",rgb(tone(zenith,t,"zenith")))
    sky.set_shader_parameter("highlights",rgb(tone(clouds,t,"clouds").srgb_to_linear()))
    sky.set_shader_parameter("lowlight",rgb(tone(cloud_base,t,"cloud_base").srgb_to_linear()))
    valley.set_shader_parameter("air_color",rgb(tone(air,t,"air").srgb_to_linear()))
    valley.set_shader_parameter("haze",haze.sample(t))
    valley.set_shader_parameter("mist_amount",lerpf(fog.sample(t)*(1.+.5*weather),.22,wet))
    var hour=HOURS.rfind_custom(func(h):return h<=t)
    hour=mini(hour,HOURS.size()-2)
    sky.set_shader_parameter("far_hour",hour+inverse_lerp(HOURS[hour],HOURS[hour+1],t))
    var tone=valley.get_shader_parameter("air_color")
    RenderingServer.global_shader_parameter_set("farm_air",Vector4(tone.x,tone.y,tone.z,valley.get_shader_parameter("haze")))
    RenderingServer.global_shader_parameter_set("farm_mist",Vector2(valley.get_shader_parameter("mist_amount"),0. if level==1 else 1.))
    env.glow_intensity=glow.sample(t)
    paper.set_shader_parameter("vignette",.082+.042*smoothstep(.72,1.,t))
    RenderingServer.global_shader_parameter_set("farm_evening",Vector3(t,smoothstep(.83,.98,t),1.-smoothstep(.04,.27,t)))
    local_air.paint(t,direction,wet)
