extends SceneTree
# --resolution 1440x810 -s res://tests/occluder_views.gd
# The walls of meshes/walls.occ may hide only what nobody sees: the same picture with and without them, from the yard, the barn, the house
# and the flight of the evening, to all sides. A pair that differs is put into previews/occluder.
const FOLDER="res://previews/occluder/"
const Evening=preload("res://scripts/evening.gd")
var farm
var eyes
var bad=0

func _initialize():
    run.call_deferred()

func picture(on):
    root.use_occlusion_culling=on
    for i in 2:await process_frame
    await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func run():
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps=0
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for i in 10:await process_frame
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    farm.process_mode=Node.PROCESS_MODE_DISABLED
    # Nothing moves, and no picture has anything of the one before.
    Engine.time_scale=0.
    root.use_taa=false
    eyes=farm.player.eyes
    var spots=[]
    for p in [[-10.5,3.2],[-4.,-3.],[-8.4,-4.3],[0.,0.],[7.5,0.],[7.5,5.],[14.5,-5.75],[14.5,10.],[7.5,-10.5],[1.,-5.75],[.5,9.65],[-16.,9.],[1.,12.],[-4.,11.], \
        [4.,-5.75],[8.,-5.75],[12.,-5.75],[3.2,9.65],[4.24,8.55],[5.9,9.5],[4.59,11.2],[7.3,11.6],[7.6,8.5],[9.2,8.8],[11.,8.8]]:
        for k in 8:spots.append(Transform3D(Basis(Vector3.UP,k*TAU/8.+.2)*Basis(Vector3.RIGHT,-.08),Vector3(p[0],1.7,p[1])))
    var way=Evening.curve(Evening.WAY)
    var gaze=Evening.curve(Evening.GAZE)
    for i in range(0,(Evening.WAY.size()-1)*4+1):
        var g=gaze.samplef(i/4.)*PI/180.
        spots.append(Transform3D(Basis.from_euler(Vector3(g.x,0.,g.z)),way.samplef(i/4.)))
        spots[-1].basis=Basis(Vector3.UP,g.x)*Basis(Vector3.RIGHT,g.y)*Basis(Vector3.BACK,g.z)
    var most=0.
    for i in spots.size():
        eyes.global_transform=spots[i]
        var a=await picture(false)
        var b=await picture(true)
        var off=a.compute_image_metrics(b,true)
        most=maxf(most,off.mean_squared)
        if off.mean_squared<.02:continue
        bad+=1
        DirAccess.make_dir_recursive_absolute(FOLDER)
        a.save_jpg(FOLDER+"%03d-all.jpg"%i)
        b.save_jpg(FOLDER+"%03d-walls.jpg"%i)
        print("FAIL: %d at %s, mean square %.3f, most %d"%[i,spots[i].origin,off.mean_squared,off.max])
    print("%d views, the largest mean square of a difference %.4f"%[spots.size(),most])
    print("Failures: ",bad)
    quit(mini(bad,1))
