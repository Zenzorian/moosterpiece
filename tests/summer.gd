extends "res://tests/story.gd"
# The end of the story without a window: on which day the father comes, his day, the supper that comes back after leaving the game, the
# borders of the five endings, the signature, and five whole summers from the first letter to the last line. How it looks is shown by
# tests/story_views.gd.
const Finale=preload("res://scripts/finale.gd")
const Voice=preload("res://scripts/voice.gd")

# Every letter read and the school answered.
func ready_for(day):
    story.letters=5
    story.choices.school="farm"
    farm.day=day

func arrival():
    # The day of the evening, the letters, whether the school is answered and the fourth machine bought, and whether he comes over night.
    for c in [[10,5,true,true,false],[11,5,true,true,true],[11,5,true,false,false],[13,5,true,false,false],[13,5,true,true,true],[14,5,true,false,true],
        [14,4,true,true,false],[14,5,false,true,false],[20,5,true,false,true]]:
        stage()
        ready_for(c[0])
        story.letters=c[1]
        if not c[2]:story.choices={}
        if c[3]:farm.upgrades.level.bay4=1
        check(story.coming()==c[4] and (story.line()=="home")==c[4],"Evening %d, %d letters, school %s, machine %s: %s"%[c[0],c[1],c[2],c[3],story.coming()])
        story.wake()
        check(story.home==(c[0]+1 if c[4] else 0) and farm.day==c[0]+1 and not story.over,"He is there on day %d"%story.home)
        drop()

func borders():
    stage()
    var reached={}
    for cows in 5:for a in ["farm","self",""]:for s in ["farm","self"]:for t in ["farm","self",""]:
        story.answers=[]
        for i in 4:story.answers.append("cows" if i<cows else "show")
        story.choices={school=s}
        if a:story.choices.apron=a
        if t:story.choices.stool=t
        var n=story.lean()
        var end=story.ending()
        reached[n]=end
        check(end==(0 if n>=5 else 1 if n>=2 else 2 if n>=-1 else 3 if n>=-4 else 4),"Lean %d is the ending %d"%[n,end])
    print("Endings by the lean: ",reached)
    check(reached.values().all(func(e):return Story.ENDS[e].size()>=3) and range(5).all(func(e):return e in reached.values()),"All five can be reached")
    drop()

# His day: what stands there, the call and the cap.
func day():
    stage()
    var father=farm.father
    father._process(.1)
    check(not father.chest.visible and not father.cap.visible and not father.bow.visible,"Nothing of him before")
    ready_for(11)
    farm.upgrades.level.bay4=1
    farm.set_level(farm.Fill.MUDDY)
    story.wake()
    farm.daylight_cycle.update(0.)
    father._process(.1)
    check(father.chest.visible and father.cap.visible and father.mug.visible and father.bow.visible,"His things and the rainbow")
    check(farm.contents==farm.Fill.FRESH and farm.milking.dirt.all(func(d):return d==0.),"The pail is full and the cows are washed")
    var heard=[]
    farm.sound.heard.connect(func(n,_at):heard.append(String(n)))
    var told=[]
    for i in 260:
        father._process(.1)
        if father.said>0. and not father.words.text in told:told.append(father.words.text)
        check(herd.hark==(father.t>father.CALL[1] and not "call" in story.said),"They listen when he calls")
        herd.advance(.1)
    check(told==[Story.FATHER.call,Story.FATHER.came] and "Summon" in heard and "call" in story.said and not herd.hark,"He whistles, calls and she tells: %s %s"%[told,heard])
    check(father.near(),"Then he whistles somewhere")
    # The cap speaks when she looks at it from near, once.
    for i in 60:father._process(.1)
    player.global_position=Vector3(-6.3,.03,10.2)
    player.sight()
    var to=father.cap.global_position-player.eyes.global_position
    player.rotation.y=atan2(-to.x,-to.z)+PI
    player.sight()
    father._process(.1)
    check(not "cap" in story.said,"Not with her back to it")
    player.rotation.y+=PI
    player.eyes.rotation.x=atan2(to.y,Vector2(to.x,to.z).length())
    player.sight()
    father._process(.1)
    check("cap" in story.said and father.words.text==Story.FATHER.cap,"The cap")
    farm.day+=1
    farm.daylight_cycle.update(0.)
    father._process(.1)
    check(father.chest.visible and father.cap.visible and not father.bow.visible and not father.near(),"His things stay")
    drop()

# From the night before his day to the morning after it, and leaving the game under the apple tree.
func supper():
    clean()
    Saves.path=FILE
    stage()
    ready_for(11)
    farm.upgrades.level.bay4=1
    var scene=evening_of(11)
    while scene.step!=Evening.CARD:scene.advance(.05)
    check(scene.card.text=="День 12" and scene.words.text==Story.VOICE.home,"The card before his day: "+scene.words.text)
    while not scene.is_queued_for_deletion():scene.advance(.05)
    check(story.home==12 and farm.day==12 and "home" in story.said,"He is at home")
    herd.day_over=true
    farm.night()
    scene=farm.get_child(-1)
    scene.set_process(false)
    while scene.step!=Evening.FLIGHT:scene.advance(.05)
    check(scene.supper!=null and scene.truck==null,"A supper, no flight")
    for i in 60:scene.advance(.05)
    check(scene.hint=="E   Дальше","It may be cut short")
    again("Under the apple tree")
    check(farm.day==12 and story.home==12 and not story.over and not herd.day_over,"Still his day: %d"%farm.day)
    var wide=player.eyes.fov
    herd.day_over=true
    farm.night()
    scene=farm.get_child(-1)
    scene.set_process(false)
    var told=[]
    while scene.step!=Evening.CARD:
        scene.advance(.05)
        var words=scene.supper.words if scene.supper else scene.asked
        if words and words.modulate.a>.9 and not words.text in told:told.append(words.text)
    check(told==[Story.FATHER.face,Story.FATHER.ask],"What she tells: %s"%[told])
    scene.advance(1.5)
    check(scene.card.text=="Лето кончилось" and scene.words.text==Story.VOICE.name,"The card: %s, %s"%[scene.card.text,scene.words.text])
    while not scene.is_queued_for_deletion():scene.advance(.05)
    check(farm.day==13 and story.over and story.home==12 and is_equal_approx(player.eyes.fov,wide) and farm.moves.grip==[null,null] and player.enabled and farm.milking.hands.visible and player.boots.visible,"The summer is over: day %d, %s, home %d, fov %.2f of %.2f, %s, %s"%[farm.day,story.over,story.home,player.eyes.fov,wide,farm.moves.grip,player.enabled])
    var spots={}
    for g in herd.spot:spots[g]=true
    check(spots.size()==herd.spot.size() and not -1 in herd.spot and herd.held==[-1,-1,-1,-1],"Every cow has her own place after the last picture: %s %s"%[herd.spot,herd.held])
    # The picture waits as long as she likes, also over days and in the file.
    again("With the name missing")
    check(story.over and story.home==12,"That is kept")
    player.global_position=farm.father.STAND
    check(farm.interact(false)=="E   Подписать картину","The hint: "+farm.interact(false))
    press("farm","seat")
    scene=farm.scene
    check(scene!=null and scene.get_script()==Finale and not player.enabled,"She signs")
    scene.set_process(false)
    check(FileAccess.file_exists(FILE),"The game is saved before")
    Saves.path=""
    play(scene)
    drop()
    clean()

# In the game itself: what happens during the signature does not get into the file, and after it the farm loads from there.
func after():
    clean()
    Saves.path=FILE
    stage()
    ready_for(13)
    story.home=12
    story.over=true
    farm.money=321
    check(Saves.write(farm),"The file")
    drop()
    change_scene_to_file("res://farm.tscn")
    for i in 3:await process_frame
    farm=current_scene
    check(farm.story.over and farm.money==321,"It loads: %s, %d"%[farm.story.over,farm.money])
    farm.father.sign_()
    var bytes=FileAccess.get_file_as_bytes(FILE)
    var scene=farm.scene
    scene.set_process(false)
    while scene.t<20.:scene.advance(.05)
    farm.pause.toggle()
    check(paused and Saves.write(farm) and FileAccess.get_file_as_bytes(FILE)==bytes,"The menu on Esc leaves the file alone")
    farm.pause.toggle()
    farm.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    check(not paused and FileAccess.get_file_as_bytes(FILE)==bytes,"So does the closed window")
    while scene.is_inside_tree():scene.advance(.05)
    for i in 3:await process_frame
    check(current_scene!=null and not is_instance_valid(scene),"The farm loads again")
    farm=current_scene
    check(farm.story.over and farm.story.home==12 and farm.money==321 and farm.day==13 and not root.disable_3d,"Everything is as before the name: %s %d %d %d %s"%[farm.story.over,farm.story.home,farm.money,farm.day,root.disable_3d])
    # A disk that takes nothing.
    Saves.path="user://no such folder/farm.save"
    farm.father.sign_()
    check(farm.scene==null and not farm.pause.kept,"Without a file she does not sign")
    unload_current_scene()
    await process_frame
    clean()

# The scene to its end, returns what is said.
func play(scene):
    var told=[]
    var written=0.
    while not scene.is_queued_for_deletion():
        scene.advance(.05)
        check(scene.written()>=written,"The name grows")
        check(not scene.staged or scene.room.is_visible_in_tree()==(scene.t>=scene.FLAT[0]) and not scene.room.canvas.layers&player.eyes.cull_mask,"The room is not seen in the yard")
        written=scene.written()
        if scene.words.modulate.a>.95 and not scene.words.text in told:told.append(scene.words.text)
        if scene.t>200.:
            check(false,"The finale ends")
            break
    check(written==1. and told==Story.ENDS[scene.end],"Ending %d: %s"%[scene.end,told])
    return told

# Five summers, every evening from the first one to the card at the end. In the first one the herd walks its days too.
func summers():
    for way in 5:
        stage()
        var cows=[4,3,2,1,0][way]
        var evenings=0
        while not story.over and farm.day<20:
            var today=farm.day
            if way==0 and today<4:
                for i in 30000:
                    herd.advance(.1)
                    if herd.noon:herd.resume()
                    for k in 4:if farm.machines.standing(herd.held[k]) and herd.tray in [0.,1.] and i%20==0:herd.release(k)
                    if farm.get_child(-1).get_script()==Evening:break
            else:
                herd.day_over=true
                farm.night()
            if today==11 and way<3:farm.upgrades.level.bay4=1
            var scene=farm.get_child(-1)
            check(scene.get_script()==Evening,"Evening %d comes"%today)
            scene.set_process(false)
            while not scene.is_queued_for_deletion():
                scene.advance(.1)
                var letter=scene.letter
                if not letter:continue
                if letter.step==letter.ANSWER:
                    letter.answer(("farm" if way<3 else "self") if story.school() else "cows" if story.answers.size()<cows else "show")
                elif letter.t>letter.LEAST:letter.next()
            evenings+=1
            check(farm.day==today+1,"Day %d goes on"%today)
        check(story.letters==5 and story.answers.size()==4 and story.over and story.home==(12 if way<3 else 15) and evenings==story.home,"Summer %d: he came on day %d after %d letters"%[way,story.home,story.letters])
        if way<2:story.choices.apron="farm"
        if way>2:story.choices.apron="self"
        player.global_position=farm.father.STAND
        press("farm","seat")
        check(farm.scene.end==way,"Summer %d leads to the ending %d, lean %d"%[way,farm.scene.end,story.lean()])
        farm.scene.set_process(false)
        play(farm.scene)
        print("Summer %d: home on day %d, lean %d, ending %d"%[way,story.home,story.lean(),story.ending()])
        drop()

# What lives in the five rooms while she speaks: the girl leads the cow along the barn, the last visitors leave the hall.
func rooms():
    var Rooms=Finale.Rooms
    for n in 5:
        stage()
        for i in 5:farm.painter.gallery.show_work(i,Image.create(12,8,false,Image.FORMAT_RGB8))
        var room=Rooms.new()
        farm.add_child(room)
        room.build(n,ImageTexture.new(),[])
        check(room.canvas.mesh.size.is_equal_approx(Vector2(1.,2./3.)*Rooms.CANVAS[n][1]) and room.parts.has("PainterHead"),"Room %d has the picture and her"%n)
        check(room.parts.values().all(func(m):return m.material_override!=null),"Everything in room %d has its paint"%n)
        room.arrange(farm)
        herd.set_process(false)
        for k in Rooms.PLACES.get(n,{gone=[]}).gone:check(not farm.get_node(k).visible,"%s makes room"%k)
        if n<2:
            # Nothing of the farm hangs in the air inside. What is larger than the room is the ground or a building.
            var inside=AABB(Vector3(-3.3,.1,-1.4),Vector3(6.6,2.7,6.3))
            var left=[]
            for m in farm.find_children("*","GeometryInstance3D",true,false):
                var box=m.global_transform*m.get_aabb()
                if m.is_visible_in_tree() and not room.is_ancestor_of(m) and box.size.length()<5. and inside.has_point(room.global_transform.affine_inverse()*box.get_center()):left.append(farm.get_path_to(m))
            check(left.is_empty(),"The farm is in the way in room %d: %s"%[n,left])
        var seen=[]
        var apart=0.
        for i in 400:
            if n<3:
                herd.advance(.1)
                herd.pose(herd.clock)
            room.advance(.1)
            if n!=1:continue
            var kid=room.parts.Kid.global_position
            var she=herd.where(room.cow)[0]
            apart=maxf(apart,absf(Vector2(kid.x-she.x,kid.z-she.z).length()-Rooms.LEAD))
            if kid.x<7.5 and kid.x>.5 and she.x>0.:seen.append(Finale.FLAT[1]+i*.1)
        if n==1:
            # When she speaks of the girl, the third line, see finale.gd.
            var from=Finale.BACK[1]+Finale.AFTER
            for i in 2:from+=Voice.long(Story.ENDS[1][i])+1.3
            check(seen and seen[0]<from and seen[-1]>from+Voice.long(Story.ENDS[1][2]) and apart<.4,"The girl and the cow pass the window from %s to %s, the words come at %.1f, %.2f"%[seen.front(),seen.back(),from,apart])
        if n==4:check(range(3).all(func(i):return room.parts["Guest%d"%i].position.x>6. and room.parts["Guest%d"%i].position.z< -3.3),"The visitors are gone")
        drop()

func check_all():
    FILE="user://test_summer.save"
    root.size=Vector2i(1440,810)
    arrival()
    borders()
    day()
    supper()
    rooms()
    summers()
    await after()
    clean()
    print("Summer checks. Failures: ",failures.size())
    quit(mini(failures.size(),1))
