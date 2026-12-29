extends SceneTree
# Pictures of the cat on the farm, for the eye.  Godot --resolution 1000x800 -s res://tests/cat_views.gd   -> previews/cat/*.png

func _initialize():
    render.call_deferred()

func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for other in ["Milking/Hands","Player/Boots","Canvas"]:farm.get_node(other).hide()
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Player").set_process_unhandled_input(false)
    farm.get_node("Herd").set_process(false)
    farm.show_hints=false
    farm.moves.set_process(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.set_process(false)
    farm.daylight(.42)
    var cat=load("res://meshes/cat_grey.glb").instantiate()
    farm.add_child(cat)
    var mesh=cat.find_children("*","MeshInstance3D",true,false)[0]
    mesh.material_override=load("res://shaders/cat_grey.tres")
    var at=Vector3(-9.6,0,3.4)
    at.y=farm.get_node("Herd").ground(at)
    cat.global_position=at
    # The face towards the sun.
    cat.rotation.y=PI*.86
    var eyes=Camera3D.new()
    farm.add_child(eyes)
    eyes.make_current()
    DirAccess.make_dir_recursive_absolute("res://previews/cat")
    for v in [["side",Vector3(1.25,.32,.06),Vector3(0,.19,.08),36],["front",Vector3(.28,.42,-1.15),Vector3(0,.22,-.05),30],["quarter",Vector3(-.85,.55,-.85),Vector3(0,.18,.04),34],
            ["back",Vector3(-.55,.55,1.25),Vector3(0,.17,.08),34],["face",Vector3(.05,.37,-.86),Vector3(0,.335,-.24),23],["profile",Vector3(.62,.36,-.30),Vector3(0,.32,-.22),27],
            ["top",Vector3(.02,1.5,.02),Vector3(0,.2,.05),34],["player",Vector3(.6,1.55,-1.5),Vector3(0,.15,0),50]]:
        eyes.global_position=cat.global_transform*v[1]
        eyes.look_at(cat.global_transform*v[2])
        eyes.fov=v[3]
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://previews/cat/"+v[0]+".png")
    # How the skin follows the bones: a few hard bends, degrees round the side axis of each bone, the lids turn round their own.
    var bones=cat.find_children("*","Skeleton3D",true,false)[0]
    for v in [["bend_mouth",{"Jaw":-26.,"Tongue":6.},Vector3(.12,.36,-.75),Vector3(0,.32,-.24),24],
            ["bend_blink",{"LidL":58.,"LidR":-58.},Vector3(.12,.36,-.75),Vector3(0,.32,-.24),24],
            ["bend_step",{"ThighL":35.,"ShinL":-50.,"HockL":40.,"ArmR":-35.,"ForearmR":45.,"HandR":-40.,"Neck":25.,"Head":-20.,"Tail1":30.,"Tail2":25.,"Tail3":20.},Vector3(1.1,.3,0),Vector3(0,.19,.03),36],
            ["bend_curl",{"Spine":-20.,"Ribs":-22.,"Chest":-18.,"Neck":-25.,"Head":-20.,"Tail1":-35.,"ThighL":-40.,"ThighR":-40.},Vector3(1.1,.3,0),Vector3(0,.17,.03),36]]:
        bones.reset_bone_poses()
        for b in v[1]:
            var k=bones.find_bone(b)
            # A closing lid swells a little, or the ball shows through its flat faces.
            if b.begins_with("Lid"):bones.set_bone_pose_scale(k,Vector3.ONE*1.14)
            bones.set_bone_pose_rotation(k,bones.get_bone_rest(k).basis.get_rotation_quaternion()*Quaternion(Vector3.UP if b.begins_with("Lid") else Vector3.RIGHT,deg_to_rad(v[1][b])))
        eyes.global_position=cat.global_transform*v[2]
        eyes.look_at(cat.global_transform*v[3])
        eyes.fov=v[4]
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://previews/cat/"+v[0]+".png")
    quit()
