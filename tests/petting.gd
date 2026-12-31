extends "res://tests/moves.gd"
# Petting, see scripts/petting.gd: every side of a cow has its own movement, on the meadow, on her way, at the stool and in a stall. She
# stops for it and answers, the hand lies on her live skin, and the stool, the bench, walls and distance keep the key for themselves.

var herd
var petting
var heard=[]
# Places for the player in the cow's frame, on her left.
const PLACES={"face":Vector3(2.15,0.,.1),"cheek":Vector3(1.45,0.,.85),"neck":Vector3(.8,0.,.95),"side":Vector3(-.1,0.,1.1),"rump":Vector3(-1.4,0.,.6)}

func run():
    await load_farm()
    figure.hide()
    herd=farm.herd
    petting=farm.petting
    farm.sound.heard.connect(func(n,_at):heard.append(n))
    for n in [farm.milking,hands,farm.machines,herd]:n.set_process(true)
    player.set_physics_process(true)
    # At the stool on the deck, with the player on the ground.
    var j=herd.at_stool
    for key in ["cheek","neck","rump"]:await pet(j,key,1.,"at the stool")
    await pet(j,"rump",1.,"with a pail",func():farm.carry(farm.pail))
    farm.carry(null)
    check(herd.at_stool==j,"The cow stays at the stool")
    # The key at the stool: ahead of the player it sits down, past it the cow is petted.
    await stage(Vector3(-8.25,.03,-4.),0.)
    check(player.can_sit() and farm.standing("")=="E   Сесть     ","The stool ahead keeps its key")
    await stage(Vector3(-9.3,.03,-4.75),.35)
    check(player.can_sit() and farm.standing("R")=="Рябина     E   Почесать у хвоста     R","Beside the stool she can be petted: %s"%farm.standing("R"))
    await stage(Vector3(-9.3,.03,-4.75),PI)
    check(petting.find().is_empty(),"Not behind the back")
    await stage(Vector3(-9.3,.03,-2.5),0.)
    check(petting.find().is_empty(),"Not from afar")
    # On the meadow the nearest one, brought to the fence.
    j=6
    while herd.phase[j]!=herd.MEADOW:j-=1
    for key in PLACES:await pet(j,key,-1. if key=="side" else 1.,"on the meadow")
    # On the way home through the orchard, where another cow comes behind, and in a stall.
    herd.set_process(false)
    var out=-1
    while out<0:
        herd.advance(.05,herd.at_stool>=0 and herd.walk[herd.at_stool]==0.)
        for i in herd.get_child_count():if herd.phase[i]==herd.STALL and herd.timer[i]<.2:out=i
    herd.pose(herd.clock)
    herd.set_process(true)
    for key in ["face","cheek"]:await pet(out,key,1.,"in the stall")
    herd.set_process(false)
    while herd.phase[out]!=herd.OUT or herd.distance[out]<herd.clear[out]+3.:herd.advance(.05,herd.at_stool>=0 and herd.walk[herd.at_stool]==0.)
    herd.pose(herd.clock)
    herd.set_process(true)
    await pet(out,"side",1.,"on her way")
    var gone=herd.distance[out]
    await wait(120)
    check(herd.distance[out]>gone+.6,"She goes on after it: %.2f m"%(herd.distance[out]-gone))
    held(out)
    for n in [farm.machines,farm.milking,herd]:n.set_process(false)
    print("\nChecked the petting. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)

# A cow who stands on the way back for long: the next one waits behind her.
func held(out):
    herd.set_process(false)
    herd.pet(out,{turn=0.,roll=0.,neck=0.,head=0.,tail=0.})
    var near=INF
    for i in 6000:
        herd.advance(.05,herd.at_stool>=0 and herd.walk[herd.at_stool]==0.)
        if i%10:continue
        herd.pose(herd.clock)
        for k in herd.get_child_count():
            if k!=out and herd.phase[k]==herd.OUT:near=minf(near,herd.get_child(k).position.distance_to(herd.get_child(out).position))
    check(near>2.6 and near<4.,"The next cow stops behind her: %.2f m"%near)
    herd.petted=-1

func pet(j,key,side,where,before=null):
    var cow=herd.get_child(j)
    var at=PLACES[key]
    var place=cow.to_global(at*Vector3(1.,1.,side))
    # Beside the deck and not on its edge.
    if j==herd.at_stool:place=Vector3({"cheek":-6.8,"neck":-7.45,"rump":-9.4}[key],.03,-4.72)
    else:place.y=herd.ground(place)+.03
    var way=cow.global_position+cow.global_basis.x*clampf(at.x,-.6,1.3)-place
    player.set_physics_process(false)
    player.global_position=place
    player.rotation.y=atan2(-way.x,-way.z)
    player.eyes.rotation.x=-.12
    player.sight()
    if before:before.call()
    # A cow on her way does not wait for the test.
    for i in 3:await process_frame
    player.set_physics_process(true)
    var found=petting.find()
    var label="%s %s"%[key,where]
    check(found.get("key")==key and found.get("j")==j,"%s: found %s"%[label,found.get("key")])
    if not found:return
    var hand=0 if farm.carried else 1
    # How fond she got, how far from her live skin the palm was, how far it went on it, and to which side her muzzle turned.
    var seen=[0.,0.,0.,0.]
    var body=farm.milking.body
    var last=[null]
    var watch=func():
        seen[0]=maxf(seen[0],herd.fond[j])
        if hands.job[hand]<hands.Job.ACT or hands.reached[hand]<1.:return
        var pose=hands.model(hand).global_transform
        var palm=pose*Vector3(0.,-.024,-.062)
        # Seen from the bone that carries this side, the skin is that of the resting cow.
        var rig=cow.get_node("Rig")
        var b=rig.find_bone({"face":"Head","cheek":"Head","neck":"Neck"}.get(key,"Ribs"))
        var into=(rig.global_transform*rig.get_bone_global_pose(b)*rig.get_bone_global_rest(b).affine_inverse()).affine_inverse()
        var up=into.basis*pose.basis.y.normalized()
        # Not along the seam between her halves, a ray slips through there.
        var hit=body.intersect_ray(into*palm+up*.3+Vector3(0.,0.,.004),-up.normalized())
        seen[1]=maxf(seen[1],absf((into*palm).distance_to(hit.position)) if hit else 1.)
        if last[0]!=null:seen[2]+=last[0].distance_to(into*palm)
        last[0]=into*palm
        if key=="side":seen[3]=cow.to_local(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head"))*Vector3(.5,-.1,0.)).z*signf(side)
    process_frame.connect(watch)
    heard.clear()
    farm.sound.said.erase("Scratch")
    await act(label,petting.begin,func():return herd.petted==-1 and seen[0]==1. and hands.job[hand]!=hands.Job.ACT,0.,.2 if where=="at the stool" else .12)
    process_frame.disconnect(watch)
    var k=petting.SIDES[key]
    check(heard.count("Fond")==1 and heard.count("Stroke")==(0 if k.has("rub") else k.times[0]) and farm.sound.said.has("Scratch")==k.has("rub"),"%s: heard %s"%[label,heard])
    print("    off the skin %.3f, along it %.2f m, muzzle %.2f"%[seen[1],seen[2],seen[3]])
    check(seen[1]<(.05 if key!="neck" else .1) or key in ["side","neck"] and seen[1]<.12,"%s: the hand stays on the skin: %.3f"%[label,seen[1]])
    check(seen[2]>.4,"%s: the hand strokes: %.2f m"%[label,seen[2]])
    if key=="side":check(seen[3]>.1,"%s: she looks round at the player: %.2f"%[label,seen[3]])
