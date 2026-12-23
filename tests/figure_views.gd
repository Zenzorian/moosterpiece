extends "res://tests/figure.gd"

# The stick figure in the place of the player, in every pose from the front, from the side and through its own eyes; its
# measures against a grid; and its nod. The floating hands and boots of the game stay in the picture: a rod that ends before
# a hand shows how much the arm is short.
const LOOKS={"Down":-1.1,"Low":-.5,"Level":0.,"Up":.5}
var cam=Camera3D.new()

func shot(label,eye,aim,fov=40):
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    await save(label,cam)

func save(label,through):
    through.make_current()
    for i in 3:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/Figure"+label+".png")

# A sheet of squares of 25 cm behind the figure, 1.75 m high, the metre is dark.
func grid():
    var sheet=Node3D.new()
    figure.add_child(sheet)
    for i in 8:figure.rod(sheet,Vector3(-.75,i*.25,0.),Vector3(.75,i*.25,0.),Color("26313d") if i==4 else Color("f4f7fa"))
    for i in 7:figure.rod(sheet,Vector3(i*.25-.75,0.,0.),Vector3(i*.25-.75,1.75,0.),Color("f4f7fa"))
    for m in sheet.get_children():
        m.mesh.top_radius=.003
        m.mesh.bottom_radius=.003
    return sheet

func run():
    DirAccess.make_dir_absolute("res://previews")
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await load_farm()
    farm.add_child(cam)
    farm.set_process(false)
    farm.daylight(.5)
    farm.show_hints=false
    farm.hints.hide()
    farm.purse.hide()
    # First as she is built, with the arms down, on the bare ground by the stool and the cow.
    figure.global_transform=Transform3D(Basis(Vector3.UP,PI),Vector3(-7.,0.,-4.4))
    var sheet=grid()
    # From afar, or the perspective shifts her against the squares.
    sheet.position.z=.07
    await shot("GridFront",Vector3(-7.,1.,3.6),Vector3(-7.,.88,-4.4),16)
    sheet.transform=Transform3D(Basis(Vector3.UP,PI/2.),Vector3(-.19,0.,0.))
    await shot("GridSide",Vector3(-15.,1.,-4.1),Vector3(-7.,.88,-4.4),16)
    sheet.free()
    for label in POSES:
        var miss=await take(label)
        report(label,miss)
        var milk=label.begins_with("Milk")
        var middle=figure.hips.global_position*Vector3(1.,0.,1.)+Vector3(0.,.62 if player.seated or player.resting else .85,0.)-figure.global_basis.z*(.45 if milk else .15)
        # At the deck the camera stands before the rail and on the side of the yard.
        var front=Vector3(.35,.75,-1.05) if milk else Vector3(.5,.45,-2.9)
        var side=Vector3(-2.4,.5,.9) if milk else Vector3(3.,.25,.1)
        # The cow stands between the camera and the milker.
        farm.herd.get_child(0).visible=not milk
        await shot(label+"Front",middle+figure.global_basis*front,middle,75 if milk else 40)
        farm.herd.get_child(0).show()
        await shot(label+"Side",middle+figure.global_basis*side,middle)
        await save(label+"Eyes",figure.camera)
    await take("Stand")
    for label in LOOKS:
        player.eyes.rotation.x=LOOKS[label]
        for i in 30:hands._process(1./60.)
        figure.pose(player,hands)
        await shot("Look"+label+"Side",figure.neck.global_position+Vector3(1.9,.1,-.2),figure.neck.global_position+Vector3(0.,0.,-.2),32)
        await save("Look"+label+"Eyes",figure.camera)
    quit()
