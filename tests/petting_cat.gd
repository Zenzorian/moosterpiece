extends "res://tests/moves.gd"
# Petting a cat with E, see fur() in scripts/petting.gd: sitting, asleep, standing and on its way. She kneels down, the hand stays on the
# fur and out of the ground, and afterwards the cat lives on.
const DT=1./60.
# With a window and -- film grey or ginger every 24th frame of the petting from the side goes to previews/life.
var film=false
var cat
var seat=InputEventAction.new()

func run():
    await load_farm()
    figure.hide()
    seat.action="seat"
    seat.pressed=true
    film="film" in OS.get_cmdline_user_args()
    # Behind other windows nothing is drawn by itself.
    if film:process_frame.connect(func():if not DisplayServer.window_can_draw():RenderingServer.force_draw(false))
    player.set_physics_process(true)
    hands.set_process(true)
    for c in farm.cats:c.set_process(false)
    for i in 2:
        cat=farm.cats[i]
        if film and not cat.kind in OS.get_cmdline_user_args():continue
        for k in 2:farm.cats[k].advance(DT)
        farm.cats[1-i].settle(farm.cats[1-i].own.bed,3)
        for way in ["sits","sleeps","stands","walks"]:
            for from in ([PI*.5] if film else [.3,PI*.5,2.6]):await pet(way,from)
        if not film:await apart()
    print("\nChecked the petting of the cats. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

func look(way,from):
    cat.settle("lawn",{"sits":1,"sleeps":3}.get(way,0))
    cat.mood=30. if way=="sits" else 0.
    cat.nap=30. if way=="sleeps" else 0.
    if way=="walks":
        for k in 99:
            if cat.leave():break
        for k in 200:cat.advance(DT)
    cat.advance(DT)
    var ahead=-cat.global_basis.z
    var at=cat.global_position+ahead.rotated(Vector3.UP,from)*(1.1 if way!="walks" else 1.4)
    at.y=.03
    var to=cat.global_position-at
    player.global_position=at
    player.rotation.y=atan2(-to.x,-to.z)
    player.eyes.rotation.x=-.5
    player.sight()
    await wait(20)

func pet(way,from):
    await look(way,from)
    var label="The %s one %s, from %d degrees"%[cat.kind,way,rad_to_deg(from)]
    var hint="E   Погладить "+("кота" if cat.kind=="grey" else "кошку")
    check(farm.standing("")==hint+"     ","%s: %s, the cat %s at %s, she at %s"%[label,farm.standing(""),cat.clip,cat.global_position,player.global_position])
    var seen=[0.,INF,0.,0.,0]
    var last=[null]
    var live=func():
        cat.advance(DT)
        seen[0]=maxf(seen[0],cat.fond)
        if hands.job[1]<hands.Job.ACT or hands.reached[1]<1.:return
        var palm=hands.model(1).global_transform*Vector3(0.,-.024,-.062)
        var rig=hands.model(1).find_children("*","Skeleton3D",true,false)[0]
        for b in rig.get_bone_count():
            var p=rig.global_transform*rig.get_bone_global_pose(b).origin
            seen[1]=minf(seen[1],p.y-farm.herd.ground(p))
        if last[0]!=null:
            seen[2]+=palm.distance_to(last[0])
            seen[3]=maxf(seen[3],palm.distance_to(last[0])/DT)
        last[0]=palm
    process_frame.connect(live)
    await act(label,player.press.bind(seat),func():return not cat.petted and hands.job[1]!=hands.Job.ACT,0.,.12)
    process_frame.disconnect(live)
    print("    the lowest joint of the hand %.3f m over the ground, it went %.2f m, %.1f m/s at most"%[seen[1],seen[2],seen[3]])
    check(seen[1]>.015,"%s: the hand stays out of the ground: %.3f"%[label,seen[1]])
    check(seen[2]>.25 and seen[3]<2.5,"%s: the hand strokes: %.2f m, %.1f m/s"%[label,seen[2],seen[3]])
    check(seen[0]==1. or way=="sleeps" and seen[0]==0.,"%s: it half closes its eyes: %.2f"%[label,seen[0]])
    check(way!="sleeps" or cat.clip=="sleep_curl","%s: it sleeps on: %s"%[label,cat.clip])

# When there is no petting, and how it goes on.
func apart():
    await look("sits",.3)
    player.rotation.y+=PI
    check(farm.petting.find().is_empty(),"Not behind the back")
    player.rotation.y-=PI
    farm.carry(farm.pail)
    check(farm.petting.find().is_empty(),"Not with a pail in the hand")
    farm.carry(null)
    await look("walks",1.5)
    player.press(seat)
    farm.moves.finish()
    player.global_position=Vector3(0.,.03,30.)
    var from=cat.global_position
    for k in 900:cat.advance(DT)
    check(not cat.petted and cat.global_position.distance_to(from)>1.,"It goes on its way: %.1f m"%cat.global_position.distance_to(from))

func frame(label,i):
    if not film or i%24:return
    await RenderingServer.frame_post_draw
    var shot=root.get_texture().get_image()
    shot.resize(960,540)
    var way=label.get_slice(" one ",1).get_slice(",",0)
    shot.save_png("res://previews/life/pet_%s_%s_%03d.png"%[cat.kind,way,i])
