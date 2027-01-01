extends SceneTree
# What a frame is made of on a weak computer. Full screen, about a minute, mains power, nothing else running:
#   godot --path . -s res://tests/laptop.gd        and once more with --rendering-driver d3d12
# The table is added to user://laptop.txt and the folder with it opens. The settings of the player are not touched.
const Settings=preload("res://scripts/settings.gd")
const VIEWS={"yard":[Vector3(-10.46,1.64,3.22),Vector3(2.3,2.64,-2.76)],"deck":[Vector3(-4.,1.6,-3.),Vector3(-12.,1.2,-6.)]}
const FRAMES=30
var farm
var id
var log
var hidden=[]
var meshes=[]

func _initialize():
    run.call_deferred()

func say(text):
    print(text)
    log.store_line(text)
    log.flush()

func middle(list):
    list.sort()
    return list[list.size()/2]

func usual(quality=0):
    Settings.put("quality",quality)
    # Also when the level stays the same: the last row may have changed what it sets.
    farm.daylight_cycle.configured=false
    farm.quality()
    root.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
    root.scaling_3d_scale=1.
    for n in hidden:n.show()
    hidden=[]
    wear(0)
    for n in [farm,farm.herd,farm.milking,farm.machines]:n.set_process(false)

func hide(paths):
    for n in farm.find_children("*","GeometryInstance3D",true,false):
        var path=str(farm.get_path_to(n))
        if n.visible && paths.any(func(p):return path.begins_with(p)):
            n.hide()
            hidden.append(n)

# Every mesh twice without levels of detail: vertices of 40 bytes and compressed ones, 24 bytes, as pack.gd stores them. Only the format differs.
func rebuild():
    var made={}
    for n in farm.find_children("*","GeometryInstance3D",true,false):
        var holder=n if n is MeshInstance3D else n.multimesh if n is MultiMeshInstance3D else null
        if not holder || not holder.mesh is ArrayMesh || holder.mesh.get_blend_shape_count():continue
        var mesh=holder.mesh
        if mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_BONES:continue
        if not mesh in made:
            made[mesh]=[mesh]
            for flag in [0,Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES]:
                var copy=ArrayMesh.new()
                for s in mesh.get_surface_count():
                    copy.add_surface_from_arrays(mesh.surface_get_primitive_type(s),mesh.surface_get_arrays(s),[],{},flag)
                    copy.surface_set_material(s,mesh.surface_get_material(s))
                made[mesh].append(copy)
        meshes.append([holder,made[mesh]])

func wear(kind):
    for m in meshes:
        if m[0].mesh!=m[1][kind]:m[0].mesh=m[1][kind]

func measure():
    var out=[]
    for v in VIEWS:
        farm.player.eyes.global_position=VIEWS[v][0]
        farm.player.eyes.look_at(VIEWS[v][1])
        for j in 12:await process_frame
        var gpu=[]
        var whole=[]
        for j in FRAMES:
            var t=Time.get_ticks_usec()
            await process_frame
            whole.append((Time.get_ticks_usec()-t)/1e3)
            gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
        out.append("%s %6.2f (frame %6.2f)"%[v,middle(gpu),middle(whole)])
    return "   ".join(out)

# Milliseconds of the processor with the game running: what the scripts of the farm take, the herd alone, and preparing the drawing.
# Where the frame is hardly longer than the graphics card works, the processor does not hold it back.
func processor():
    var out=[]
    for v in VIEWS:
        farm.player.eyes.global_position=VIEWS[v][0]
        farm.player.eyes.look_at(VIEWS[v][1])
        for j in 12:await process_frame
        var took={"frame":[],"card":[],"scripts":[],"herd":[],"drawing":[]}
        var last=Time.get_ticks_usec()
        for j in FRAMES*3:
            await process_frame
            var t=Time.get_ticks_usec()
            took.frame.append((t-last)/1e3)
            last=t
            took.card.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
            took.drawing.append(RenderingServer.viewport_get_measured_render_time_cpu(id)+RenderingServer.get_frame_setup_time_cpu())
            t=Time.get_ticks_usec()
            farm.herd._process(1./60.)
            took.herd.append((Time.get_ticks_usec()-t)/1e3)
            for n in [farm,farm.milking,farm.machines]:if n.has_method("_process"):n._process(1./60.)
            took.scripts.append((Time.get_ticks_usec()-t)/1e3)
        out.append(v+" "+", ".join(took.keys().map(func(k):return "%s %.2f"%[k,middle(took[k])])))
    return "   ".join(out)

func run():
    log=FileAccess.open("user://laptop.txt",FileAccess.READ_WRITE if FileAccess.file_exists("user://laptop.txt") else FileAccess.WRITE)
    log.seek_end()
    DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps=0
    id=root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(id,true)
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    await process_frame
    for n in [farm,farm.herd,farm.milking,farm.machines]:n.set_process(false)
    farm.player.set_physics_process(false)
    farm.milking.hands.hide()
    farm.player.boots.hide()
    farm.daylight(.5)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    rebuild()
    for j in 40:await process_frame
    say("\n%s  %s  %s\n%s, %s, %s %s, memory %d MB"%[Time.get_datetime_string_from_system(),OS.get_name(),Engine.get_version_info().string,OS.get_processor_name(),
        RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_driver_name()," ".join(OS.get_video_adapter_driver_info()),OS.get_memory_info().physical/1048576])
    say("screen %s, milliseconds of the graphics card"%root.size)
    var kinds={
        "high":func():usual(1),
        "medium":func():usual(2),
        "low":func():pass,
        "low, 67%":func():root.scaling_3d_scale=.67,
        "low, 33%":func():root.scaling_3d_scale=.33,
        "low with TAA":func():root.use_taa=true,
        "low, no LOD, 40 bytes":func():wear(1),
        "low, no LOD, 24 bytes":func():wear(2),
        "low, game running":func():
            for n in [farm,farm.herd,farm.milking,farm.machines]:n.set_process(true),
        "low with shadows":func():farm.sun.shadow_enabled=true,
        "low with paper":func():farm.get_node("Canvas/Paper grain").show(),
        "low, no lawn, meadow":func():hide(["Valley/Wind","Alpine meadow/Drift"]),
        "low, no trees":func():hide(["Valley/Tree","Alpine meadow/Woodland","Courtyard/September","Courtyard/Apple"]),
        "low, no valley ground":func():hide(["Valley/Pastures"]),
        "low, no farm at all":func():hide([""]),
        "low again":func():pass,
    }
    for k in kinds:
        usual()
        kinds[k].call()
        say("%-24s %s"%[k,await measure()])
    usual()
    farm.herd.grow(20)
    for j in 700:
        farm.herd.advance(.05,true)
        if j%10==0:farm.herd.pose(farm.herd.clock)
    say("20 cows, the processor")
    for part in [1.,.33]:
        root.scaling_3d_scale=part
        say("%-24s %s"%["low, %d%%"%roundi(part*100.),await processor()])
    log.close()
    OS.shell_open(ProjectSettings.globalize_path("user://"))
    quit()
