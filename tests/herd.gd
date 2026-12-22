extends SceneTree

# A whole day: three laps from the meadow through the hand slot and the stalls back to the meadow.
var failures=[]
var farm
var herd
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

# Closest approach between two cows, each body taken as three discs along its spine.
func closest():
    var best=[INF,-1,-1]
    var discs=[]
    for j in herd.get_child_count():
        var b=herd.get_child(j)
        var f=b.basis.x
        f.y=0.
        f=f.normalized()
        discs.append([-.6,.1,.8].map(func(o):return Vector2(b.position.x,b.position.z)+Vector2(f.x,f.z)*o))
    for i in discs.size():
        for j in range(i+1,discs.size()):
            for a in discs[i]:
                for c in discs[j]:
                    if a.distance_to(c)<best[0]:best=[a.distance_to(c),i,j]
    return best

func run():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    herd=farm.get_node("Herd")
    var milking=farm.milking
    var sun=farm.get_node("Sun")
    farm.get_node("Player").set_physics_process(false)
    herd.set_process(false)
    farm.set_process(false)
    await process_frame
    var n=herd.get_child_count()
    check(herd.phase.all(func(p):return p==herd.MEADOW) and herd.at_stool==-1,"Morning: the whole herd grazes on the meadow")
    for j in n:
        var b=herd.get_child(j)
        check(b.position.x<-13. and b.position.z<-7.6,"Cow %d on the meadow north of the chute: %s"%[j,b.position])
        check(absf(b.position.y-herd.ground(b.position))<.05,"Cow %d stands on the ground"%j)
    farm.daylight(0.)
    var morning=sun.basis.z
    var arrivals=[]
    for j in n:arrivals.append([])
    var gates=[]
    var exits=[]
    var through=[]
    for j in n:
        gates.append(0)
        exits.append(0)
        through.append(0)
    var parked=[]
    var tray_stops=0
    var waiting_for_tray=false
    var lowest=INF
    var nearest_fence=INF
    var min_pail_gap=INF
    var feet=[]
    for label in ["ForeLFoot","ForeRFoot","HindLFoot","HindRFoot"]:
        feet.append(herd.rigs[0].find_bone(label))
    var head=herd.rigs[0].find_bone("Head")
    var muzzle=herd.rigs[0].get_bone_global_rest(head).affine_inverse()*Vector3(1.63,1.15,0.)
    check(farm.milk_pail.position.is_equal_approx(farm.PARKED),"Milk pail left of the stool before the first cow")
    var seen=-1
    var hold=0.
    var worst=[INF,-1,-1,0.]
    var pause_ok=true
    var lap=0
    var light=[]
    var dirty=true
    for k in 40000:
        var t=k*.05
        # The player milks for three seconds: the udder is emptied and washed, then F.
        if herd.at_stool>=0:
            if herd.at_stool!=seen:
                seen=herd.at_stool
                arrivals[seen].append(t)
                waiting_for_tray=true
                dirty=dirty and milking.dirt[seen]>0 and milking.left(seen)==5.
            hold+=.05
        if waiting_for_tray and hold>=1.5 and milking.dirt[seen]>0.:
            check(farm.milk_pail.position.is_equal_approx(farm.PARKED),"The pail waits by the stool while the udder is dirty")
            milking.dirt[seen]=0.
        if waiting_for_tray and hold>=2.5:
            check(farm.milk_pail.position.is_equal_approx(farm.UNDER),"The pail goes under the washed udder")
            tray_stops+=1
            waiting_for_tray=false
        var release=hold>3.
        if release:
            milking.dirt[seen]=0.
            milking.milk[seen]=[0.,0.,0.,0.]
            hold=0.
            seen=-1
        var was=herd.phase.duplicate()
        herd.advance(.05,release)
        for j in n:
            if was[j]!=herd.STALL and herd.phase[j]==herd.STALL and parked.size()<n:
                herd.pose(t)
                var cow=herd.get_child(j)
                check(cow.position.distance_to(herd.stalls[j])<.02,"Stall %d: %s"%[j,cow.position])
                check(cow.basis.x.normalized().dot(Vector3.BACK*signf(herd.AISLE-cow.position.z))>.996,"Aisle orientation %d"%j)
                parked.append(j)
        if herd.rest>0. and herd.phase.any(func(p):return p!=herd.MEADOW):pause_ok=false
        if herd.lap!=lap:
            check(gates.all(func(i):return i==herd.lap),"All cows enter at the west gate")
            check(through.all(func(i):return i==herd.lap),"All cows use the east exit and orchard lane")
            lap=herd.lap
            light.append(herd.progress())
            print("Lap %d ends at %.0f s"%[lap,t])
        if k%5==0:
            herd.pose(t)
            for j in n:
                var p=herd.get_child(j).position
                var sk=herd.rigs[j]
                if p.x< -13.5 and p.z< -7.:
                    var nose=sk.global_transform*(sk.get_bone_global_pose(head)*muzzle)
                    nearest_fence=minf(nearest_fence,nose.distance_to(Vector3(clampf(nose.x,-17.5,2.5),nose.y,-9.)))
                if p.x< -21. or p.distance_to(farm.PARKED)<1.85:
                    for foot in feet:
                        var sole=sk.global_transform*(sk.get_bone_global_pose(foot)*Vector3(.041,-.151,0.))
                        if p.x< -21.:
                            lowest=minf(lowest,sole.y-herd.ground(sole))
                        else:
                            var off=sole-farm.milk_pail.position
                            min_pail_gap=minf(min_pail_gap,Vector2(off.x,off.z).length())
                if herd.phase[j]==herd.IN and absf(p.x+17.5)<.22 and absf(p.z+6.2)<.22:gates[j]=lap+1
                if herd.phase[j]==herd.OUT:
                    if absf(p.x-12.5)<.16 and absf(p.z+5.75)<.16:exits[j]=lap+1
                    if absf(p.x)<.17 and absf(p.z+14.86)<.14 and exits[j]==lap+1:through[j]=lap+1
            var c=closest()
            if c[0]<worst[0]:worst=[c[0],c[1],c[2],t]
        if herd.day_over:break
    check(herd.day_over and herd.lap==3,"Day over after three laps")
    check(pause_ok,"Everyone grazes during the pause between laps")
    check(parked.size()==n,"Every cow parked in her stall")
    for j in n:check(arrivals[j].size()==3,"Cow %d came to slot 1 three times: %s"%[j,arrivals[j]])
    check(dirty,"Every arrival at slot 1 has a dirty, full udder")
    check(tray_stops==n*3 and farm.milk_pail.position.is_equal_approx(farm.PARKED),"Pail returned after each exchange")
    check(nearest_fence>.24,"Muzzle too close to north fence")
    check(lowest>=-.006,"Hoof below meadow surface")
    check(min_pail_gap>.19,"Pail in hoof path")
    print("Minimum sole height / muzzle to fence / hoof to pail centre ",Vector3(lowest,nearest_fence,min_pail_gap))
    print("Closest approach %.2f m between cows %d and %d at %.1f s"%worst)
    check(worst[0]>.6,"Cows never overlap: closest %.2f m between %d and %d at %.1f s"%worst)
    check(light==[1./3.,2./3.,1.],"Day progress by laps: %s"%[light])
    farm.daylight(.5)
    var noon=sun.basis.z
    farm.daylight(1.)
    var evening=sun.basis.z
    check(morning.x>.8 and evening.x<-.8 and noon.y>.7 and morning.y<.35 and evening.y<.2,"Sun from the east in the morning, high at midday, low in the west in the evening")
    var g=farm.grade.get_shader_parameter("grade")
    check(g.z<.7 and g.x>1.,"Evening warms the frame: %s"%g)
    print("Herd day checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
