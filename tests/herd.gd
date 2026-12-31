extends SceneTree

# Whole days of the herd, from the meadow over the deck and through the barn back to the meadow: first milked by hand, then with
# more cows, a faster pace and the machines. A part of the days runs with: -- 0 2
# At noon the bell rings at once, while cows are still on their way home, or with "late" after the whole herd has been home for a while.
var failures=[]
var farm
var herd
# The purchases of each day, and the seconds the player needs for a cow.
const DAYS=[["By hand",{},["late"],30.],
    ["Water, pails, 15 cows, pace 1.5",{herd15=1,step15=1},[],16.],
    ["One machine, player at the stool",{herd15=1,herd20=1,step15=1,step2=1,washer=1,brush1=1,brush2=1,spring=1,rig=1,bay2=1,pipes=1},[],7.],
    ["Three machines, nobody at the stool",{herd15=1,herd20=1,step15=1,step2=1,washer=1,brush1=1,brush2=1,spring=1,rig=1,bay2=1,bay3=1,bay4=1,pipes=1,sensor=1},["away"],0.],
    ["Cows bought in the middle of a round, stool put away",{washer=1,brush1=1,brush2=1,spring=1,rig=1,bay2=1,bay3=1,bay4=1,pipes=1,sensor=1},["away","grow","retired"],0.]]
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
            if discs[i][1].distance_squared_to(discs[j][1])>9.:continue
            for a in discs[i]:
                for c in discs[j]:
                    if a.distance_to(c)<best[0]:best=[a.distance_to(c),i,j]
    return best

func day(name,bought,ways,work):
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.day=2
    herd=farm.herd
    var milking=farm.milking
    var machines=farm.machines
    var player=farm.player
    player.set_physics_process(false)
    for node in [herd,farm,milking,machines]:node.set_process(false)
    await process_frame
    for key in bought:farm.upgrades.level[key]=bought[key]
    farm.upgrades.apply()
    if ways.has("retired"):
        farm.retired=true
        herd.retire()
        machines.build()
    var n=herd.get_child_count()
    check(herd.phase.all(func(p):return p==herd.MEADOW) and herd.at_stool==-1,name+": morning on the meadow")
    herd.pose(0.)
    for j in n:
        var b=herd.get_child(j)
        check(b.position.x<-13. and b.position.z<-7.6 and absf(b.position.y-herd.ground(b.position))<.05,"%s: cow %d on the meadow: %s"%[name,j,b.position])
    player.seated=not ways.has("away")
    # Rounds each cow has made by the end of the day, when they started and ended, and how close the cows came.
    var times=[0.]
    var ends=[]
    var fence=INF
    var lowest=INF
    # The hooves and the feed tubs of the barn, and how far from the middle of her tub a cow eats.
    var tubs=range(1,herd.STALLS+1).map(func(i):return farm.get_node("Barn/Stalls/Solid/Tub %d"%i).global_position)
    var spill=INF
    var eats=0.
    var worst=[INF,-1,-1,0.]
    var met=[]
    var lap=0
    var visits=0
    var seen=-1
    var hold=0.
    var stalls={}
    var late=0
    var stood=0.
    var head=herd.rigs[0].find_bone("Head")
    var muzzle=herd.rigs[0].get_bone_global_rest(head).affine_inverse()*Vector3(1.63,1.15,0.)
    var feet=["ForeLFoot","ForeRFoot","HindLFoot","HindRFoot"].map(func(l):return herd.rigs[0].find_bone(l))
    var t=0.
    var idle=0.
    for k in 80000:
        t=k*.05
        var release=false
        if herd.at_stool>=0 and player.seated:
            if seen!=herd.at_stool:
                seen=herd.at_stool
                hold=0.
                visits+=1
                check(milking.dirt[seen]>0. and is_equal_approx(milking.left(seen),milking.quota*4.),"%s: a dirty and full udder at the stool"%name)
            hold+=.05
            if hold>work*.4:milking.dirt[seen]=0.
            if hold>=work:
                milking.milk[seen]=[0.,0.,0.,0.]
                release=true
                seen=-1
        else:seen=-1
        if ways.has("grow") and k==4000:
            farm.upgrades.level.herd15=1
            farm.upgrades.apply()
            n=herd.get_child_count()
        machines.advance(.05)
        # Without the sensor the player walks to the machine and lets the cow go.
        if not machines.sensor:for m in range(1,4):if herd.held[m]>=0 and machines.served(herd.held[m]):herd.release(m)
        herd.advance(.05,release)
        if herd.lap!=lap:
            lap=herd.lap
            ends.append(t)
            for j in n:check(herd.trips[j]>=lap-1. or ways.has("grow"),"%s: cow %d is back before the round after the next"%[name,j])
        if herd.noon:
            idle+=.05
            check(herd.lap==1 and herd.progress()<=.5,"%s: noon after the first round, the sun at %.2f"%[name,herd.progress()])
            if not ways.has("late") or idle>300.:
                check(not ways.has("late") or is_equal_approx(herd.progress(),.5) and herd.phase.all(func(p):return p==herd.MEADOW),"%s: nobody goes anywhere at noon, the sun at %.2f"%[name,herd.progress()])
                herd.ring()
        if herd.held[0]<0 and player.seated and herd.phase.has(herd.IN):stood+=.05
        if k%5==0:
            herd.pose(t)
            for j in n:
                if herd.phase[j]==herd.STALL:
                    stalls[herd.stall[j]]=true
                    check(range(n).all(func(i):return i==j or herd.phase[i]!=herd.STALL or herd.stall[i]!=herd.stall[j]),"%s: two cows in stall %d"%[name,herd.stall[j]])
                var p=herd.get_child(j).position
                if herd.phase[j]==herd.OUT and herd.stall[j]==-1 and p.x<9.:late+=1
                var sk=herd.rigs[j]
                if p.x< -13.5 and p.z< -7.:
                    var nose=sk.global_transform*(sk.get_bone_global_pose(head)*muzzle)
                    fence=minf(fence,nose.distance_to(Vector3(clampf(nose.x,-17.5,2.5),nose.y,-9.)))
                if absf(p.x-7.5)<6.5 and absf(p.z-herd.AISLE)<3.:
                    for foot in feet:
                        var sole=sk.global_transform*(sk.get_bone_global_pose(foot)*Vector3(.041,-.151,0.))
                        for at in tubs:spill=minf(spill,Vector2(sole.x-at.x,sole.z-at.z).length())
                    if herd.feed[j]==1.:
                        var nose=sk.global_transform*(sk.get_bone_global_pose(head)*muzzle)
                        var at=tubs[herd.stall[j]]
                        eats=maxf(eats,Vector2(nose.x-at.x,nose.z-at.z).length())
                if k%20==0 and p.x< -13.:
                    for foot in feet:
                        var sole=sk.global_transform*(sk.get_bone_global_pose(foot)*Vector3(.041,-.151,0.))
                        lowest=minf(lowest,sole.y-herd.ground(sole))
            var c=closest()
            if c[0]<worst[0]:worst=[c[0],c[1],c[2],t]
            # Say where, once for each meeting.
            if c[0]<=.6 and met!=[c[1],c[2]]:
                met=[c[1],c[2]]
                print("  %.2f m at %.0f s: %s"%[c[0],t,met.map(func(j):return "cow %d %s %.1f %.1f place %d stall %d"%[j,["meadow","in","stall","out"][herd.phase[j]],herd.get_child(j).position.x,herd.get_child(j).position.z,herd.spot[j],herd.stall[j]])])
        if herd.day_over:break
    check(herd.day_over and herd.lap==2 and idle>0. and not herd.noon,"%s: day over after two rounds, lap %d at %.0f s"%[name,herd.lap,t])
    check(range(n).all(func(j):return herd.phase[j]!=herd.IN and (herd.trips[j]+float(herd.phase[j]!=herd.MEADOW)==2. or ways.has("grow") and herd.trips[j]>0.)),"%s: rounds of the cows %s"%[name,herd.trips])
    check(worst[0]>.6,"%s: closest %.2f m between cows %d and %d at %.1f s"%([name]+worst))
    check(fence>.2,"%s: muzzle %.2f m from the fence"%[name,fence])
    check(spill>.18,"%s: a hoof %.2f m from the middle of a feed tub"%[name,spill])
    check(eats>0. and eats<.22,"%s: a cow eats %.2f m beside her tub"%[name,eats])
    check(lowest>=-.02,"%s: hoof %.3f under the meadow"%[name,lowest])
    check(is_equal_approx(herd.progress(),1.),"%s: progress %.2f"%[name,herd.progress()])
    if work>=30.:check(visits==n*2,"%s: %d visits at the stool"%[name,visits])
    print("%s: rounds end at %s s, day %.0f s, %d at the stool, %d stalls, closest %.2f, fence %.2f, sole %.3f, tub %.2f %.2f, stool empty %.0f s"%[name,ends.map(func(e):return roundi(e)),t,visits,stalls.size(),worst[0],fence,lowest,spill,eats,stood])
    milking.dirt.fill(0.)
    var away=range(n).filter(func(j):return herd.phase[j]!=herd.MEADOW)
    herd.dawn()
    check(not herd.day_over and herd.progress()<.01 and herd.phase.all(func(p):return p==herd.MEADOW),name+": the next morning")
    # Those who were still in the barn or on the way are home over night, each at a place of her own, with a full udder.
    herd.pose(t)
    check(away.size()>0 and range(n).all(func(j):return herd.spot.count(herd.spot[j])==1 and herd.get_child(j).position.z<-7.6 and herd.hooves[j].all(func(h):return h.at.distance_to(herd.get_child(j).position)<2.)),name+": all are home over night")
    check(away.all(func(j):return milking.dirt[j]>0. and is_equal_approx(milking.left(j),milking.quota*4.)),name+": new milk over night")
    var first=-1
    for k in 2400:
        herd.advance(.05)
        if first<0:first=herd.phase.find(herd.IN)
    check(first==0 and herd.phase.has(herd.IN),"%s: the herd goes out again the next day, cow %d is the first"%[name,first])
    farm.free()

func run():
    var args=Array(OS.get_cmdline_user_args())
    for i in DAYS.size():if args.is_empty() or args.has(str(i)):await day.callv(DAYS[i])
    print("Herd day checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
