extends "res://tests/figure.gd"

# The stick figure in the place of the player, in every pose from the front, from the side and through the eyes of the game.
# The floating hands and boots stay in the picture: a rod that ends before a hand shows how much the arm is short.
func shot(cam,label,eye,aim,fov):
    cam.global_position=eye
    cam.look_at(aim)
    cam.fov=fov
    for i in 3:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://previews/"+label+".png")

func run():
    DirAccess.make_dir_absolute("res://previews")
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await load_farm()
    farm.set_process(false)
    farm.daylight(.5)
    farm.show_hints=false
    farm.hints.hide()
    farm.purse.hide()
    var cow=farm.herd.get_child(0)
    var cam=Camera3D.new()
    farm.add_child(cam)
    cam.make_current()
    # First as she is built, with the arms down, away from the player.
    figure.global_position=Vector3(-9.33,0.,1.5)
    var chest=Vector3(-9.33,.85,1.5)
    await shot(cam,"FigureRestFront",chest+Vector3(.5,.45,-2.9),chest,40)
    await shot(cam,"FigureRestSide",chest+Vector3(3.,.25,.1),chest,40)
    for label in POSES:
        var miss=await take(label)
        report(label,miss)
        var milk=label.begins_with("Milk")
        var middle=figure.hips.global_position*Vector3(1.,0.,1.)+Vector3(0.,.62 if player.seated or player.resting else .85,0.)-figure.global_basis.z*(.45 if milk else .15)
        cam.make_current()
        # At the deck the camera stands before the rail and on the side of the yard.
        var front=Vector3(.35,.75,-1.05) if milk else Vector3(.5,.45,-2.9)
        var side=Vector3(-2.4,.5,.9) if milk else Vector3(3.,.25,.1)
        # The cow stands between the camera and the milker.
        cow.visible=not milk
        await shot(cam,"Figure"+label+"Front",middle+figure.global_basis*front,middle,75 if milk else 40)
        cow.show()
        await shot(cam,"Figure"+label+"Side",middle+figure.global_basis*side,middle,40)
        player.eyes.make_current()
        figure.neck.hide()
        for i in 3:await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://previews/Figure"+label+"Eyes.png")
        figure.neck.show()
    quit()
