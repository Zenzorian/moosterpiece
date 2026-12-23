extends SceneTree

# The cow's skin and gait in numbers: weights of the mesh, then a whole lap of the herd in which the hide is skinned
# on the CPU and every edge and face is compared with the rest pose, and every hoof is followed over the ground.
# "-- report" prints the worst places of each state.
var failures=[]
var farm
var herd
var rig
var hide
# Hide and udder with split vertices welded together.
var points=PackedVector3Array()
var links=[]
var edges=PackedInt32Array()
var faces=PackedInt32Array()
var spans=PackedFloat32Array()
var normals=PackedVector3Array()
var areas=PackedFloat32Array()
# Hooves at rest: heel and toe of the fore and of the hind foot.
const HOOF=[[Vector3(.514,.003,0.),Vector3(.682,.003,0.)],[Vector3(-.756,.003,0.),Vector3(-.588,.003,0.)]]
const FEET=["ForeL","ForeR","HindL","HindR"]
# The hoof that lands after each of them: left hind, left fore, right hind, right fore.
const AFTER=[3,2,0,1]
var eye=[]
var udder=[]
var posed=PackedVector3Array()

func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures.append(msg)
        print("FAIL ",msg)

func load_mesh():
    var a=hide.mesh.surface_get_arrays(0)
    var vs=a[Mesh.ARRAY_VERTEX]
    var kinds=a[Mesh.ARRAY_CUSTOM0]
    var bones=a[Mesh.ARRAY_BONES]
    var weights=a[Mesh.ARRAY_WEIGHTS]
    var weld={}
    var of=PackedInt32Array()
    var total=0.
    var most=0
    for i in vs.size():
        var sum=0.
        var used={}
        for k in range(4*i,4*i+4):
            sum+=weights[k]
            if weights[k]>0.:used[bones[k]]=weights[k]
        total=maxf(total,absf(sum-1.))
        most=maxi(most,used.size())
        var kind=roundi(kinds[4*i+3])
        if kind!=0 and kind!=4:
            of.append(-1)
            continue
        # The udder lies on the hide, so the kind keeps the two apart.
        var key=[(vs[i]*20000.).round(),kind==4 and vs[i].x<0.]
        if not weld.has(key):
            weld[key]=points.size()
            points.append(vs[i])
            links.append(used)
        of.append(weld[key])
    check(total<.001,"Weights sum to 1: off by %f"%total)
    check(most<=4,"At most 4 bones per vertex: %d"%most)
    var index=a[Mesh.ARRAY_INDEX]
    var seen={}
    for t in range(0,index.size(),3):
        var f=[of[index[t]],of[index[t+1]],of[index[t+2]]]
        if f.has(-1):continue
        var n=(points[f[1]]-points[f[0]]).cross(points[f[2]]-points[f[0]])
        if n.length()<1e-9:continue
        faces.append_array(PackedInt32Array(f))
        normals.append(n.normalized())
        areas.append(n.length())
        for k in 3:
            var e=Vector2i(mini(f[k],f[k-1]),maxi(f[k],f[k-1]))
            if seen.has(e):continue
            seen[e]=true
            var d=points[e.x].distance_to(points[e.y])
            # Lids close and lashes of a few millimetres say nothing about the joints.
            if d<.012 or [e.x,e.y].any(func(i):return links[i].has(eye[0]) or links[i].has(eye[1])):continue
            edges.append_array(PackedInt32Array([e.x,e.y]))
            spans.append(d)
    return weld

func mirrored(name):
    return name.replace("L","#").replace("R","L").replace("#","R") if name.begins_with("Fore") or name.begins_with("Hind") or name.begins_with("E") else name

func check_weights(weld):
    var names=[]
    for i in rig.get_bone_count():names.append(rig.get_bone_name(i))
    var side=0
    var both=0
    var lopsided=0.
    var alone=0
    for i in points.size():
        var p=points[i]
        var limbs={}
        for b in links[i]:
            var n=names[b]
            if not (n.begins_with("Fore") or n.begins_with("Hind")):continue
            limbs[n.substr(0,5)]=true
            # Left is -Z in the game.
            if n[4]=="L" and p.z>.001 or n[4]=="R" and p.z<-.001:side+=1
            if p.x>0. and n.begins_with("Hind") or p.x<0. and n.begins_with("Fore"):both+=1
        if limbs.size()>1:both+=1
        var q=p*Vector3(1.,1.,-1.)
        var key=[(q*20000.).round(),names.size()>0 and weld.keys().size()>0 and udder[i]]
        if not weld.has(key):
            alone+=1
            continue
        var other=links[weld[key]]
        for b in links[i]:lopsided=maxf(lopsided,absf(links[i][b]-other.get(names.find(mirrored(names[b])),0.)))
    var jump=0.
    var at=Vector3.ZERO
    var jaw=names.find("Jaw")
    for e in range(0,edges.size(),2):
        var a=links[edges[e]]
        var b=links[edges[e+1]]
        # The lips part on purpose, so only what the jaw takes from other bones than the head counts.
        var d=absf(a.get(jaw,0.)+a.get(jaw-1,0.)-b.get(jaw,0.)-b.get(jaw-1,0.))*.5
        for k in rig.get_bone_count():if k!=jaw and k!=jaw-1:d+=absf(a.get(k,0.)-b.get(k,0.))*.5
        # Compare the change with the length of the edge, short loops may turn quickly.
        d*=minf(1.,.06/spans[e/2])
        if d>jump:
            jump=d
            at=points[edges[e]]
    print("Vertices %d, faces %d, edges %d"%[points.size(),areas.size(),spans.size()])
    print("Weights: other side %d, other leg %d, asymmetry %.4f (%d without a mirror), sharpest change %.2f at %s"%[side,both,lopsided,alone,jump,at])
    check(side==0,"No vertex follows a leg of the other side: %d"%side)
    check(both==0,"No vertex follows two legs: %d"%both)
    check(lopsided<.02,"Weights are symmetric: %f"%lopsided)
    check(jump<.75,"Weights change smoothly: %.2f at %s"%[jump,at])

func skin(sk):
    var m=[]
    for b in sk.get_bone_count():m.append(sk.get_bone_global_pose(b)*sk.get_bone_global_rest(b).affine_inverse())
    for i in points.size():
        var p=Vector3.ZERO
        var l=links[i]
        for b in l:p+=m[b]*points[i]*l[b]
        posed[i]=p
    return m

# Stretch of the edges, faces turned inside out and faces squeezed flat.
func measure(sk):
    var m=skin(sk)
    var out={long=1.,short=1.,bad=0,flips=0,flat=0,at_long=Vector3.ZERO,at_short=Vector3.ZERO,where=[]}
    for e in spans.size():
        var a=edges[2*e]
        var s=posed[a].distance_to(posed[edges[2*e+1]])/spans[e]
        if s>out.long:
            out.long=s
            out.at_long=points[a]
        if s<out.short:
            out.short=s
            out.at_short=points[a]
        if s>1.6 or s<.5:out.bad+=1
    for f in areas.size():
        var a=faces[3*f]
        var n=(posed[faces[3*f+1]]-posed[a]).cross(posed[faces[3*f+2]]-posed[a])
        # The normal the shader would light the face with.
        var turned=Vector3.ZERO
        var l=links[a]
        for b in l:turned+=m[b].basis*normals[f]*l[b]
        if l.has(eye[0]) or l.has(eye[1]):continue
        if n.dot(turned)<0.:
            out.flips+=1
            out.where.append(points[a])
        if n.length()<.2*areas[f]:out.flat+=1
    return out

func state(j):
    var x=herd.get_child(j).position.x-herd.deck.x
    match herd.phase[j]:
        herd.MEADOW:return "graze"
        herd.STALL:return "stall"
        herd.OUT:return "path back"
    # The steps after the stop still belong to the walk.
    if herd.held.has(j) and herd.still[j]>1.4:return "at stool"
    if herd.distance[j]>herd.turn(j):return "backing"
    if absf(x)>4.3 and absf(x)<7.8:return "ramp up" if x<0. else "ramp down"
    return "deck" if absf(x)<=4.3 else "path"

func run():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    herd=farm.get_node("Herd")
    herd.set_process(false)
    farm.set_process(false)
    farm.get_node("Player").set_physics_process(false)
    await process_frame
    rig=herd.rigs[0]
    hide=rig.get_node("Hide")
    eye=[rig.find_bone("EyeL"),rig.find_bone("EyeR")]
    var weld=load_mesh()
    udder.resize(points.size())
    for key in weld:udder[weld[key]]=key[1]
    posed.resize(points.size())
    check_weights(weld)
    var worst={}
    var n=herd.get_child_count()
    var feet=[]
    for k in 4:feet.append(rig.find_bone(FEET[k]+"Foot"))
    # Hooves: horizontal way of the lowest point while it touches the ground, height over it, prints in their order.
    var last=[]
    for i in 4*n:last.append(null)
    var prints=[]
    for i in 4*n:prints.append(null)
    var landed=[]
    for j in n:landed.append(-1)
    var strides=0
    var wrong=0
    var apart=0.
    var pairs=0
    var slip=0.
    var steps=0
    var fastest=0.
    var sunk=0.
    var hover=0.
    var broken=0
    var tilt=0.
    var bell=rig.find_bone("Bell")
    var spent=0
    var poses=0
    var t=0.
    var hold=0.
    var k_=0
    # The first lap, 25 poses a second. A cow stays at the stool for eight seconds.
    var dt=.04
    while herd.lap<1 and t<600.:
        hold=hold+dt if herd.at_stool>=0 else 0.
        herd.advance(dt,hold>8.)
        if hold>8.:hold=0.
        t+=dt
        var us=Time.get_ticks_usec()
        herd.pose(t)
        spent+=Time.get_ticks_usec()-us
        poses+=1
        k_+=1
        for r in herd.rigs:tilt=maxf(tilt,(r.global_basis*r.get_bone_global_pose(bell).basis).y.angle_to(Vector3.UP))
        for j in n:
            if herd.walk[j]<.99 or herd.phase[j]==herd.MEADOW:
                for k in 4:last[4*j+k]=null
                landed[j]=-1
                continue
            var sk=herd.rigs[j]
            var back=herd.where(j)[2]
            for k in 4:
                var m=sk.global_transform*sk.get_bone_global_pose(feet[k])*sk.get_bone_global_rest(feet[k]).affine_inverse()
                if not m.is_finite():broken+=1
                var side=Vector3(0.,0.,.229 if k%2 else -.229)
                var low=[INF,null,0]
                for q in 2:
                    var p=m*(HOOF[k/2][q]+side)
                    var h=p.y-herd.ground(p)-.036*back
                    if h<low[0]:low=[h,p,q]
                sunk=minf(sunk,low[0])
                hover=maxf(hover,low[0])
                var i=4*j+k
                if low[0]>.012:
                    last[i]=null
                    continue
                if last[i]!=null and last[i][1]==low[2]:
                    var d=Vector2(low[1].x-last[i][0].x,low[1].z-last[i][0].z).length()
                    slip+=d
                    steps+=1
                    fastest=maxf(fastest,d/dt)
                elif last[i]==null:
                    # At the full stride only: in bends and backwards the prints lie otherwise.
                    if herd.amble[j]<.99:landed[j]=-1
                    else:
                        if landed[j]>=0:
                            strides+=1
                            if AFTER[landed[j]]!=k:wrong+=1
                            if k>1 and prints[i-2]!=null:
                                apart+=Vector2(low[1].x-prints[i-2].x,low[1].z-prints[i-2].z).length()
                                pairs+=1
                        landed[j]=k
                    prints[i]=low[1]
                last[i]=[low[1],low[2]]
        if k_%12==0:
            var j=(k_/12)%n
            var s=state(j)
            if s=="graze" and k_%60 or s=="path back" and k_%36:continue
            var got=measure(herd.rigs[j])
            if not worst.has(s):worst[s]={n=0,long=1.,short=1.,bad=0,flips=0,flat=0,at_long=Vector3.ZERO,at_short=Vector3.ZERO,where={}}
            var w=worst[s]
            w.n+=1
            if got.long>w.long:
                w.long=got.long
                w.at_long=got.at_long
            if got.short<w.short:
                w.short=got.short
                w.at_short=got.at_short
            for key in ["bad","flips","flat"]:w[key]=maxi(w[key],got[key])
            for p in got.where:w.where[(p*20.).round()/20.]=w.where.get((p*20.).round()/20.,0)+1
    var all={long=1.,short=1.,bad=0,flips=0,flat=0}
    for s in worst:
        var w=worst[s]
        print("%-10s %3d poses  edges %.2f..%.2f  over the limit %3d  flipped %3d  flat %3d"%[s,w.n,w.short,w.long,w.bad,w.flips,w.flat])
        if "report" in OS.get_cmdline_user_args():
            var places=w.where.keys()
            places.sort_custom(func(a,b):return w.where[a]>w.where[b])
            print("    longest at ",w.at_long," shortest at ",w.at_short," flips ",places.slice(0,8))
        all.long=maxf(all.long,w.long)
        all.short=minf(all.short,w.short)
        for key in ["bad","flips","flat"]:all[key]=maxi(all[key],w[key])
    print("Worst: edges %.2f..%.2f, over the limit %d, flipped %d, flat %d"%[all.short,all.long,all.bad,all.flips,all.flat])
    print("Hooves: slide %.3f m/s on average, %.2f m/s at most, sunk %.4f, highest %.3f"%[slip/steps/dt,fastest,sunk,hover])
    print("Landings %d, out of order %d, hind print %.2f m from the fore one"%[strides,wrong,apart/pairs])
    print("Pose of the herd %.3f ms"%(spent*.001/poses))
    # The limits leave some room over the present numbers; the old rig gave 0.05..10.06, 178, 70 and 0.27 m/s.
    check(all.short>.08 and all.long<3.5,"The hide stretches: %.2f..%.2f"%[all.short,all.long])
    check(all.bad<150,"Few edges leave 0.5..1.6: %d"%all.bad)
    check(all.flips<25 and all.flat<25,"Faces turned inside out: %d, flat %d"%[all.flips,all.flat])
    check(worst["at stool"].flips==0 and worst["at stool"].long<2.5,"The cow at the stool is whole")
    check(rad_to_deg(tilt)<20.,"The bells hang down, also from a bent neck: %.0f degrees"%rad_to_deg(tilt))
    check(broken==0,"Legs without a pose: %d"%broken)
    check(slip/steps/dt<.02,"Hooves stand still: %.3f m/s"%(slip/steps/dt))
    check(sunk>-.01 and hover<.25,"Hooves on the ground: %.4f..%.3f"%[sunk,hover])
    check(strides>100 and wrong==0,"Hind, fore, other hind, other fore: %d of %d out of order"%[wrong,strides])
    print("Rig checks. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
