extends SceneTree
# The flower beds: which flower opens when (tools/blooms.gd), a pail of water opens some more, they never go back, and a saved game keeps them.
const Saves=preload("res://scripts/saves.gd")
var failures=0
var farm
func _initialize():
    run.call_deferred()
func check(ok,text):
    if not ok:failures+=1
    print("ok   " if ok else "FAIL ",text)

# The shares at which the flowers of a bed open, one for each flower.
func opening(bed):
    var a=bed.mesh.surface_get_arrays(0)
    var data:PackedByteArray=a[Mesh.ARRAY_CUSTOM0].to_byte_array() if a[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array else a[Mesh.ARRAY_CUSTOM0]
    var points=a[Mesh.ARRAY_VERTEX]
    var out={}
    var wide=0.
    for v in points.size():
        var w=data.decode_half(v*8+6)
        if w<.001:continue
        var c=Vector3(data.decode_half(v*8),data.decode_half(v*8+2),data.decode_half(v*8+4))
        out[c]=w
        wide=maxf(wide,c.distance_to(points[v]))
    return [out.values(),wide]

func share(times,i):
    var bloom=farm.beds[i].get_instance_shader_parameter("bloom")
    return times.filter(func(w):return smoothstep(w-.05,w,bloom)>.5).size()/float(times.size())

func start():
    var f=load("res://farm.tscn").instantiate()
    root.add_child(f)
    for n in [f,f.herd,f.milking,f.machines,f.cats[0],f.cats[1]]:n.set_process(false)
    f.player.set_physics_process(false)
    return f

# A pail of water over bed i, as the player does it.
func water(i,fill=farm.Fill.MUDDY):
    var player=farm.player
    var spots=[Vector3(.1,.03,8.1),Vector3(6.,.03,4.9),Vector3(.1,.03,11.5)]
    player.global_position=spots[i]
    player.rotation.y=PI if i==1 else -PI*.5
    farm.carried=farm.pail
    farm.set_level(fill)
    await physics_frame
    check(farm.interact(false)=="R   Полить цветы","The bed %d can be watered"%i)
    farm.interact(true)
    farm.moves.finish()

func run():
    farm=start()
    farm._process(0.)
    var times=[]
    for i in 3:
        var bed=farm.beds[i]
        var got=opening(bed)
        times.append(got[0])
        check(got[0].size()>=19 and got[0].min()>0. and got[0].max()<=1.001 and got[1]<.2,"%s: %d flowers, the widest %.0f cm"%[bed.name,got[0].size(),got[1]*200.])
        check(bed.find_children("*","MeshInstance3D",true,false).size()==1,"There is no second layer of flowers")
        var first=share(got[0],i)
        check(first>.15 and first<.45,"On the first day %.0f %% are open"%(first*100.))
    # One pail: the bed that got it opens, the others wait for theirs.
    var before=range(3).map(func(i):return share(times[i],i))
    await water(0)
    check(farm.bloom[0]>0. and farm.bloom[1]==0. and farm.bloom[2]==0.,"Only the watered bed answers")
    farm._process(1./60.)
    check(share(times[0],0)-before[0]<.05,"Not at a stroke")
    for k in 60*8:farm._process(1./60.)
    check(farm.blown==farm.bloom,"After eight seconds all of it is to be seen")
    # Every pail opens at least one flower more in every bed, after ten it is in full bloom.
    for i in 3:
        var pails=int(i==0)
        while farm.bloom[i]<1.:
            var was=share(times[i],i)
            await water(i)
            for k in 9:farm._process(1.)
            pails+=1
            check(share(times[i],i)>was or was>.97,"%s, pail %d: %.0f %% open"%[farm.beds[i].name,pails,share(times[i],i)*100.])
        check(pails==10 and share(times[i],i)==1.,"In full bloom after %d pails"%pails)
    for k in 600:farm._process(1.)
    farm.day+=30
    farm._process(1.)
    check(farm.bloom==[1.,1.,1.] and farm.wet==[0.,0.,0.] and share(times[0],0)==1.,"Dry for a month they do not wither")
    # With own water for the washers nothing muddies the pail any more: until the last bed is in full bloom clean water does it too.
    farm.machines.spring=true
    farm.bloom=[.9,1.,1.]
    farm.carried=null
    for fill in [farm.Fill.EMPTY,farm.Fill.FRESH]:
        farm.set_level(fill)
        farm.player.global_position=farm.rack+Vector3(0.,.03,.6)
        check(farm.interact(false)=="R   Взять ведро для воды","The pail for the beds: "+farm.interact(false))
    await water(0,farm.Fill.FRESH)
    check(farm.bloom[0]==1. and farm.contents==farm.Fill.EMPTY,"Clean water opens the last flowers")
    farm.carried=null
    farm.player.global_position=farm.rack+Vector3(0.,.03,.6)
    check(farm.interact(false)=="У автомойки своя вода, ведро не нужно","The pail has served: "+farm.interact(false))
    farm.machines.spring=false
    for k in 60:farm._process(1.)
    # A saved game, and an old one that knows nothing of it.
    farm.bloom=[.3,1.,0.]
    var kept=bytes_to_var(var_to_bytes(Saves.collect(farm)))
    farm.free()
    farm=start()
    Saves.fill(farm,kept)
    check(farm.bloom==[.3,1.,0.],"The save keeps them: %s"%[farm.bloom])
    farm.free()
    kept["."].erase("bloom")
    farm=start()
    Saves.fill(farm,kept)
    farm._process(0.)
    check(farm.bloom==[0.,0.,0.] and share(times[1],1)==before[1],"An old save begins with the modest beds")
    print("Checked the beds. Failures: ",failures)
    quit(0 if failures==0 else 1)
