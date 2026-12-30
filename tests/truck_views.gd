extends SceneTree
# Pictures of the milk truck on the farm, for the eye.  Godot --resolution 1280x800 -s res://tests/truck_views.gd   -> previews/truck/*.png
# It stands in the yard only here, its place in the game is not chosen yet. The flat views are those of the drawing, without the farm,
# and the side that is seen is turned to the sun.
const VIEWS=[["left",Vector3(-7.5,1.15,0),Vector3(0,1.15,0),6.4],["right",Vector3(7.5,1.15,0),Vector3(0,1.15,0),6.4],["front",Vector3(0,1.15,-7.5),Vector3(0,1.15,0),6.4],
    ["back",Vector3(0,1.15,7.5),Vector3(0,1.15,0),6.4],["top",Vector3(0,9,.01),Vector3.ZERO,6.4],["quarter",Vector3(-4.4,2.1,-5.),Vector3(0,.95,-.2),0],
    ["behind",Vector3(4.4,2.2,5.),Vector3(0,.95,.2),0],["player",Vector3(-3.1,1.55,-.2),Vector3(0,1.05,.9),0]]

func _initialize():
    render.call_deferred()

func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for other in ["Milking/Hands","Player/Boots","Canvas","Herd"]:farm.get_node(other).hide()
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Player").set_process_unhandled_input(false)
    farm.get_node("Herd").set_process(false)
    farm.show_hints=false
    farm.moves.set_process(false)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.set_process(false)
    var truck=load("res://meshes/milk_truck.glb").instantiate()
    farm.add_child(truck)
    var at=Vector3(-10.5,0,4.6)
    at.y=farm.get_node("Herd").ground(at)
    truck.global_position=at
    truck.rotation.y=PI*.5
    var eyes=Camera3D.new()
    farm.add_child(eyes)
    eyes.make_current()
    DirAccess.make_dir_recursive_absolute("res://previews/truck")
    var others=farm.get_children().filter(func(c):return c is Node3D and c.visible and not c is Light3D and c!=truck and c!=eyes)
    var air=farm.get_node("Summer").environment
    var sky=air.background_mode
    air.background_color=Color("f4f6f2")
    for t in [["day",.42],["evening",.93]]:
        farm.daylight(t[1])
        for v in VIEWS:
            if t[0]=="evening" and v[3]>0:continue
            for c in others:c.visible=v[3]==0
            air.background_mode=Environment.BG_COLOR if v[3]>0 else sky
            var sun=farm.get_node("Sun").global_basis.z
            truck.rotation.y=atan2(sun.x,sun.z)-atan2(v[1].x,v[1].z)+.5 if v[3]>0 and v[0]!="top" else PI*.5
            eyes.projection=Camera3D.PROJECTION_ORTHOGONAL if v[3]>0 else Camera3D.PROJECTION_PERSPECTIVE
            eyes.size=v[3]*root.size.y/root.size.x if v[3]>0 else 1.
            eyes.fov=50
            eyes.global_position=truck.global_transform*v[1]
            eyes.look_at(truck.global_transform*v[2],Vector3.UP if v[0]!="top" else truck.global_transform.basis.x)
            for i in 3:await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("res://previews/truck/%s_%s.png"%[t[0],v[0]])
    quit()
