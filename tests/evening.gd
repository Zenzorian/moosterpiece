extends "res://tests/check.gd"
# The evening of evening.gd: a real day ends in it, it takes only the day from the farm, wherever it finds the player; the eyes stay away
# from walls and roofs and jump only in the dark; Esc, E and leaving the game in the middle of it do no harm.
const Evening=preload("res://scripts/evening.gd")
const Saves=preload("res://scripts/saves.gd")
const FILE="user://test_evening.save"
# How near the eyes may come to anything in the flight: the way goes between the rails of the deck and the leaves of the doors.
const CLEAR=.6
var scene
var bus=AudioServer.get_bus_index("Farm")

func stage():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.player
    herd=farm.herd
    # No letters and nothing left to say: tests/story.gd has them.
    farm.story.letters=5
    farm.story.choices.school="farm"
    farm.story.said=farm.story.VOICE.keys()
    for n in [farm,herd,farm.milking,farm.machines,farm.moves,player]:
        n.set_process(false)
        n.set_physics_process(false)

func drop():
    root.remove_child(farm)
    farm.free()

func begin():
    herd.day_over=true
    farm.night()
    scene=farm.get_child(-1)
    scene.set_process(false)

func run_to(step):
    for i in 1000:
        if scene.step==step:return
        scene.advance(.05)
    check(false,"The step %d comes"%step)

func finish():
    run_to(Evening.MORNING)
    while not scene.is_queued_for_deletion():scene.advance(.05)
    await process_frame

# What the night did before there was a scene.
func morning(kept):
    var d=kept.duplicate(true)
    d["."].day+=1
    d.Story.noons+={feed=1,sketch=-1}.get(d["."].noon_deed,0)
    d["."].noon_deed=""
    d.Herd.merge({day_over=false,noon=false,lap=0,last=-1,due=0.},true)
    # Rowan has the first place.
    var j=d.Herd.spot.find(d.Herd.spot.min())
    for k in ["spot","wander"]:
        var own=d.Herd[k][0]
        d.Herd[k][0]=d.Herd[k][j]
        d.Herd[k][j]=own
    d.Herd.trips.fill(0.)
    d.Herd.went.fill(false)
    return d

func same(a,b,where):
    for k in a:
        if a[k] is Dictionary:same(a[k],b[k],where+"/"+k)
        else:check(a[k]==b[k],"%s: %s is %s, not %s"%[where,k,str(b[k]).left(80),str(a[k]).left(80)])

func key(code):
    for on in [true,false]:
        var event=InputEventKey.new()
        event.keycode=code
        event.physical_keycode=code
        event.pressed=on
        root.push_input(event,true)

# The distance from a point to the nearest triangle of what stands there.
func nearest(points):
    var least=[INF,"",Vector3.ZERO]
    for n in farm.find_children("*","MeshInstance3D",true,false):
        if n.mesh==null or not n.is_visible_in_tree() or player.is_ancestor_of(n) or herd.is_ancestor_of(n) or farm.milking.is_ancestor_of(n):continue
        # Boxes of whole landscapes hold every point, the ground is far below.
        var box=(n.global_transform*n.get_aabb()).grow(CLEAR*2.)
        var close=points.filter(func(p):return box.has_point(p))
        if close.is_empty() or box.size.length()>70.:continue
        var into=n.global_transform.affine_inverse()
        var faces=n.mesh.get_faces()
        for p in close:
            var q=into*p
            for t in range(0,faces.size(),3):
                if AABB(faces[t],Vector3.ZERO).expand(faces[t+1]).expand(faces[t+2]).grow(CLEAR*2.).has_point(q):
                    var d=q.distance_to(closest(q,faces[t],faces[t+1],faces[t+2]))
                    if d<least[0]:least=[d,n.name,p]
    return least

func closest(q,a,b,c):
    var n=(b-a).cross(c-a)
    if n.length_squared()>0.:
        var p=q-n*(q-a).dot(n)/n.length_squared()
        if (b-a).cross(p-a).dot(n)>=0. and (c-b).cross(p-b).dot(n)>=0. and (a-c).cross(p-c).dot(n)>=0.:return p
    var best=a
    for e in [[a,b],[b,c],[c,a]]:
        var p=Geometry3D.get_closest_point_to_segment(q,e[0],e[1])
        if p.distance_to(q)<best.distance_to(q):best=p
    return best

# An evening from the dusk to its end, frame by frame.
func fly_past(loud):
    var eye=player.eyes.global_position
    var path=[]
    var seconds=0.
    var leaves=scene.leaves.map(func(l):return l.position)
    var heads=INF
    var gap=INF
    var ride=[]
    while not scene.is_queued_for_deletion():
        var was=scene.step
        scene.advance(1./30.)
        seconds+=1./30.
        farm.milking.hands._process(1./30.)
        var now=player.eyes.global_position
        check(now.distance_to(eye)<.5 or scene.shade.color.a>.98,"The view jumps in the light, step %d: %s to %s"%[scene.step,eye,now])
        eye=now
        if scene.step==Evening.FLIGHT:
            path.append(now)
            herd.pose(seconds)
            for j in herd.STALLS:if j<herd.get_child_count():heads=minf(heads,now.distance_to(herd.rigs[j].global_transform*herd.rigs[j].get_bone_global_pose(herd.bone["Head"]).origin))
            # Between the leaves as she passes them, their edges are half a leaf from their middles.
            if absf(now.x-leaves[0].x)<.3 and now.z<-5.:gap=minf(gap,scene.leaves[1].position.z-scene.leaves[0].position.z-Evening.SLIDE)
            check(herd.asleep,"The cows lie in the barn")
            if scene.truck.visible:ride.append(scene.truck.position)
        else:check(not herd.asleep and scene.leaves.map(func(l):return l.position.snapped(Vector3.ONE*.001))==leaves.map(func(p):return p.snapped(Vector3.ONE*.001)),"The cows are up and the doors open, step %d"%scene.step)
        check(player.boots.visible==(scene.step in [Evening.DUSK,Evening.MORNING]) and farm.milking.hands.visible==(scene.step!=Evening.FLIGHT),"What is seen of her, step %d"%scene.step)
        if scene.step==Evening.FLIGHT and was!=scene.step:check(not farm.carried and not player.seated and farm.daylight_cycle.phase==1.,"Her hands are empty, the sun is down")
        if scene.step==Evening.DESK and scene.t>2.:
            for i in 2:
                var hand=farm.milking.hands.model(i).global_position
                check(hand.distance_to(player.shoulder(i))<player.Body.UPPER+player.Body.FOREARM and hand.y>Evening.SHEET.y,"Hand %d lies on the desk in reach: %.2f m"%[i,hand.distance_to(player.shoulder(i))])
            check(scene.walls<1. or AudioServer.get_bus_volume_db(bus)<loud-8.,"The walls keep the farm out")
    var tank=farm.get_node("Details/Cooling tank").global_position
    check(ride[150]==ride[0] and Vector2(ride[0].x-tank.x,ride[0].z-tank.z).length()<4.5,"The truck stands at the tank for five seconds")
    for i in range(1,ride.size()):check(ride[i].x<=ride[i-1].x+.001 and ride[i].distance_to(ride[i-1])<.3,"The truck drives to the west without a jump: %s"%ride[i])
    # The west door lets the eyes in the barn see no further than 13 degrees to the side.
    var from=path[ride.size()]
    check(ride[-1].x<-60. and from.x>3. and atan2(ride[-1].z-from.z,from.x-ride[-1].x)>.28,"It goes away unseen, from %s"%from)
    check(scene.truck==null,"No truck in the morning")
    print("Evening %.1f s, flight %d points"%[seconds,path.size()])
    check(seconds<36.,"Not too long")
    print("Heads %.2f m, doors %.2f m"%[heads,gap])
    check(heads>.8,"The flight keeps off the heads of the cows: %.2f m"%heads)
    check(gap>.6,"There is room between the doors: %.2f m"%gap)
    check(path[-1].distance_to(Evening.WAY[-1])<.1,"The flight ends at the window")
    var least=nearest(range(0,path.size(),4).map(func(i):return path[i]))
    print("Nearest: %.2f m to %s at %s"%least)
    check(least[0]>CLEAR,"The flight goes through %s"%least[1])

# Every cow of the night fits her stall: no joint in the rails, the wall or the tub, the hooves of the lying ones on the ground.
func fits():
    herd.grow(herd.STALLS)
    herd.asleep=true
    for i in 40:
        herd.advance(.05)
        herd.pose(herd.clock)
    var tubs=farm.find_children("Tub *","CollisionShape3D",true,false)
    for j in herd.STALLS:
        var c=herd.berth(j,j)
        var s=herd.rigs[j]
        for b in s.get_bone_count():
            var p=s.global_transform*s.get_bone_global_pose(b).origin
            var n=s.get_bone_name(b)
            check(absf(p.x-c.x)<.9 and absf(p.z-herd.AISLE)<3.05,"%s of cow %d is in her stall: %s"%[n,j,p-c])
            if n.ends_with("Foot"):
                check(p.y>0. and p.y<.35,"%s of cow %d is on the ground: %.2f"%[n,j,p.y])
                for t in tubs:check(Vector2(p.x-t.global_position.x,p.z-t.global_position.z).length()>.2,"%s of cow %d is off the tub"%[n,j])
        if not herd.lies(j):continue
        # The skin: hide.gdshader flattens the soft parts on the ground, nothing else may sink into it.
        var a=s.get_node("Hide").mesh.surface_get_arrays(0)
        var per=a[Mesh.ARRAY_BONES].size()/a[0].size()
        var m=range(s.get_bone_count()).map(func(b):return s.global_transform*s.get_bone_global_pose(b)*s.get_bone_global_rest(b).affine_inverse())
        var low={}
        for v in range(0,a[0].size(),5):
            var p=Vector3.ZERO
            for k in per:p+=m[a[Mesh.ARRAY_BONES][v*per+k]]*a[0][v]*a[Mesh.ARRAY_WEIGHTS][v*per+k]
            var n=s.get_bone_name(a[Mesh.ARRAY_BONES][v*per])
            low[n]=minf(low.get(n,INF),p.y-herd.ground(c))
        for n in low:check(low[n]>(-.27 if n=="Barrel" else -.1 if n in ["Ribs","ForeL","ForeR","HindL","HindR","Switch"] else -.05),"%s of cow %d is not under the ground: %.2f"%[n,j,low[n]])
    herd.asleep=false

func check_all():
    stage()
    fits()
    drop()
    stage()
    await physics_frame
    # A real day to its end: every cow that waits is let go.
    var before=farm.get_child_count()
    for i in 30000:
        herd.advance(.1)
        for k in 4:if farm.machines.standing(herd.held[k]) and herd.tray in [0.,1.] and i%20==0:herd.release(k)
        if herd.noon:herd.resume()
        if herd.day_over:break
    check(herd.day_over and farm.get_child_count()==before+1 and farm.get_child(-1).get_script()==Evening,"The last cow brings the evening")
    scene=farm.get_child(-1)
    scene.set_process(false)
    check(not herd.phase.has(herd.IN) and herd.phase.has(herd.STALL) and herd.phase.has(herd.OUT),"The last cow is in the barn, others are on the way home: %s"%[herd.phase])
    # In the dark they are home. Whoever leaves the game before that finds them there too.
    var late=Saves.collect(farm)
    var next=load("res://farm.tscn").instantiate()
    root.add_child(next)
    Saves.fill(next,late)
    check(next.day==farm.day+1 and next.herd.phase.all(func(p):return p==herd.MEADOW) and next.herd.trips.all(func(r):return r==0.),"The herd is home after leaving at dusk")
    next.free()
    herd.home()
    farm.money=1234
    farm.noon_deed="sketch"
    farm.due=.4
    farm.milking.pail=7.5
    # The first evening finds her with the muddy water in the hand.
    farm.set_level(farm.Fill.MUDDY)
    player.global_position=Vector3(-7.9,.03,-3.9)
    farm.carry(farm.pail)
    var kept=Saves.collect(farm)
    var loud=AudioServer.get_bus_volume_db(bus)
    run_to(Evening.DUSK)
    check(farm.scene==scene and not player.enabled and farm.interact(true)=="","The game is out of her hands")
    fly_past(loud)
    await process_frame
    same(morning(kept),Saves.collect(farm),"The first evening")
    check(farm.pail.position==farm.rack,"The pail is back")
    check(farm.scene==null and player.enabled and is_equal_approx(AudioServer.get_bus_volume_db(bus),loud),"The game goes on")
    # On the porch, and free to go to the yard and into the house.
    check(player.global_position.distance_to(Evening.PORCH)<.01 and player.stoop==0. and is_equal_approx(player.base.y,player.UPRIGHT),"She stands on the porch")
    await place(player.global_position)
    check(player.is_on_floor() and absf(player.position.y-Evening.PORCH.y)<.12,"The porch is under her feet: %.2f"%player.position.y)
    await walk(-1.5,9.65)
    await walk(3.2,9.65)
    # From the stool, the bench and inside the house, the same morning.
    for where in ["stool","bench","house","milk"]:
        player.global_position={stool=player.seat.global_position+Vector3(.6,.03,.6),bench=player.bench.to_global(Vector3(0.,0.,.9)),house=Vector3(9.,.1,9.),milk=Vector3(-14.,.03,9.)}[where]
        if where in ["stool","bench"]:
            player.toggle_seat()
            farm.moves.finish()
            check(player.seated or player.resting,"She sits on the "+where)
        if where=="milk":farm.carry(farm.milk_pail)
        kept=Saves.collect(farm)
        kept.Herd.day_over=true
        begin()
        await finish()
        same(morning(kept),Saves.collect(farm),where)
        check(not player.seated and not player.resting and not farm.carried and player.lean==0. and farm.milk_pail.position==farm.spot,"She stands with empty hands after "+where)
        await physics_frame
        check(not player.get_node("Capsule").disabled,"Solid again after "+where)
    # It waits for what she does, for the skill sheet and for the scene with the stool.
    begin()
    farm.moves.play([{time=9.}])
    for i in 200:scene.advance(.05)
    check(scene.step==Evening.WAIT and player.enabled,"It waits for her hands")
    farm.moves.finish()
    farm.upgrades.menu.visible=true
    scene.advance(.05)
    check(scene.step==Evening.WAIT,"It waits for the skill sheet")
    farm.upgrades.menu.visible=false
    farm.scene=Node.new()
    scene.advance(.05)
    check(scene.step==Evening.WAIT,"It waits for the other scene")
    farm.scene.free()
    farm.scene=null
    scene.advance(.05)
    check(scene.step==Evening.DUSK,"Then it comes")
    # Esc stops it and the sound of the farm, E leads to the next darkness, never past a step.
    run_to(Evening.FLIGHT)
    scene.set_process(true)
    farm.show_hints=true
    key(KEY_E)
    check(scene.until==Evening.LASTS[Evening.FLIGHT],"In the dark there is nothing to skip")
    while scene.hint=="":await process_frame
    key(KEY_ESCAPE)
    check(paused and farm.pause.shade.visible,"Esc opens the menu")
    var t=scene.t
    key(KEY_E)
    for i in 10:await process_frame
    check(scene.t==t and scene.until==Evening.LASTS[Evening.FLIGHT],"The evening stands still under the menu")
    key(KEY_ESCAPE)
    check(not paused and scene.step==Evening.FLIGHT and farm.scene==scene,"It goes on after the menu")
    await process_frame
    farm._process(.01)
    check(not farm.purse.visible,"The money stays hidden after the menu")
    key(KEY_E)
    check(scene.until<scene.t+Evening.DIM+.05,"E ends the flight")
    while scene.step==Evening.FLIGHT:await process_frame
    check(scene.step==Evening.DESK and scene.t<.1,"The desk comes after it")
    while scene.hint=="":await process_frame
    key(KEY_E)
    while scene.step==Evening.DESK:await process_frame
    var day=farm.day
    key(KEY_E)
    check(scene.step==Evening.CARD and scene.until==Evening.LASTS[Evening.CARD],"The card stays")
    while is_instance_valid(scene):await process_frame
    check(farm.day==day+1 and not herd.day_over,"One day, not two")
    farm.set_process(false)
    # Leaving in every step: the game opens in the next morning, and that only once.
    Saves.path=FILE
    for step in [Evening.WAIT,Evening.FLIGHT,Evening.DESK,Evening.MORNING]:
        begin()
        day=farm.day
        kept=Saves.collect(farm)
        run_to(step)
        for i in 5:scene.advance(.05)
        check(Saves.write(farm),"Written in step %d"%step)
        drop()
        check(is_equal_approx(AudioServer.get_bus_volume_db(bus),loud),"The farm is as loud as before after leaving in step %d"%step)
        stage()
        check(farm.saved and farm.day==day+1 and not herd.day_over and farm.scene==null and player.enabled,"The morning after leaving in step %d"%step)
        same(morning(kept),Saves.collect(farm),"Left in step %d"%step)
        await physics_frame
    Saves.path=""
    for end in ["",".new",".broken"]:DirAccess.remove_absolute(FILE+end)
    print("Failures: ",failures.size())
    quit(mini(failures.size(),1))
