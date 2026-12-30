extends SceneTree
# The cats: the budget of triangles, the bones the animations need, the skin that follows them.
# Godot --headless -s res://tests/cats.gd

const LIMIT=6000
const BONES=["Hips","Loin","Spine","Ribs","Chest","Neck","Nape","Head","Jaw","Tongue","Tag","EarL","EarR","LidL","LidR","Tail1","Tail6",
    "ShoulderL","ArmL","ForearmL","HandL","ShoulderR","ArmR","ForearmR","HandR","ThighL","ShinL","HockL","FootL","ThighR","ShinR","HockR","FootR",
    "HalfThighL","HalfThighR","HalfArmL","HalfArmR","Belly"]
# What follows a clip that is played once: it must begin and end in the first frame of these.
const LOOPS=["stand","walk","trot","sit","lie","sleep_side","sleep_curl","eat"]
const OWN={"grey":["lounge"],"ginger":["run","stalk","ambush","play_back","wash_side"]} # loops of one cat alone
const ONCE={"sit_down":["stand","sit"],"stand_up":["sit","stand"],"lie_down":["sit","lie"],"curl_up":["lie","sleep_curl"],"stretch":["stand","stand"],"wash":["sit","sit"],
    "yawn":["sit","sit"],"meow":["stand","stand"],"nuzzle":["stand","stand"],"jump_up":["stand","stand"],"jump_down":["stand","stand"]}
const PLAY={"grey":{},"ginger":{"pounce":["ambush","stand"],"swat":["stand","stand"],"hop":["stand","stand"],"roll_over":["stand","play_back"],"roll_up":["play_back","stand"]}}
# Metres a second at which the paws do not slide.
const SPEED={"grey":{"walk":.5036,"trot":.8},"ginger":{"walk":.5368,"trot":1.15,"run":3.,"stalk":.25}}
var failures=0

func check(ok,text):
    if not ok:failures+=1
    print("ok   " if ok else "FAIL ",text)

# The furthest any bone is from its place in the other moment, in metres.
func apart(bones,player,a,at,b,then):
    var places=[]
    for c in [[a,at],[b,then]]:
        player.play(c[0])
        player.seek(c[1],true)
        places.append(range(bones.get_bone_count()).map(func(k):return bones.get_bone_global_pose(k).origin))
    var far=0.
    for k in places[0].size():far=maxf(far,places[0][k].distance_to(places[1][k]))
    return far

func moves(cat,bones,kind):
    var player=cat.find_children("*","AnimationPlayer",true,false)[0]
    var loops=LOOPS+OWN[kind]
    var speed=SPEED[kind]
    var once=ONCE.merged(PLAY[kind])
    var lost=(loops+once.keys()).filter(func(n):return not player.has_animation(n))
    check(lost.is_empty() and player.get_animation_list().size()==loops.size()+once.size(),"%d clips, missing: %s"%[player.get_animation_list().size(),lost])
    for n in loops:
        var clip=player.get_animation(n)
        check(clip.loop_mode==Animation.LOOP_LINEAR and apart(bones,player,n,0.,n,clip.length-.0001)<.004,n+" goes round without a jerk")
    for n in once:
        var ends=[apart(bones,player,n,0.,once[n][0],0.),apart(bones,player,n,player.get_animation(n).length,once[n][1],0.)]
        check(player.get_animation(n).loop_mode==Animation.LOOP_NONE and ends.max()<.004,"%s joins %s and %s, off by %.1f and %.1f mm"%[n,once[n][0],once[n][1],ends[0]*1000.,ends[1]*1000.])
        # Compared with itself a clip must differ somewhere, or the poses are not read at all.
        check(range(1,8).any(func(k):return apart(bones,player,n,0.,n,player.get_animation(n).length*k/8.)>.01),n+" moves")
    for n in speed:
        # The lowest paw stands: it must go back exactly as fast as the cat goes forward. The place is
        # the ball of the paw, ahead of the wrist or the heel: the heel comes up first and rolls over it.
        var worst=0.
        var feet=["FootL","FootR","HandL","HandR"].map(func(b):return bones.find_bone(b))
        player.play(n)
        for foot in feet:
            var rest=bones.get_bone_global_rest(foot)
            var ball=rest.affine_inverse()*Vector3(rest.origin.x,.013,rest.origin.z-(.019 if "Hand" in bones.get_bone_name(foot) else .024))
            var seen=[]
            var steps=int(round(player.get_animation(n).length*30.))
            for f in steps:
                player.seek(f/30.,true)
                seen.append(bones.get_bone_global_pose(foot)*ball)
            var floor_=seen.map(func(p):return p.y).min()
            for f in steps-1:
                if seen[f].y<floor_+.002 and seen[f+1].y<floor_+.002:worst=maxf(worst,absf((seen[f+1].z-seen[f].z)*30.-speed[n]))
            # A hind leg must reach well behind the hip and under the belly, or he minces.
            if n=="walk" and "Foot" in bones.get_bone_name(foot):
                var way=seen.map(func(p):return p.z)
                check(way.max()-way.min()>{"grey":.27,"ginger":.19}[kind],"%s swings over %.1f cm"%[bones.get_bone_name(foot),(way.max()-way.min())*100.])
        # The last frame before a paw lands is in here too, hence the margin.
        check(worst<.08,"%s at %.2f m/s, a standing paw slides %.3f m/s at most"%[n,speed[n],worst])
    player.stop()

func live(a,bones):
    # The proportions of live tomcats, Vet. Sci. 2024, 11, 522: long bones to the height at the withers.
    var back=0.
    for p in a[Mesh.ARRAY_VERTEX]:
        if absf(p.x)<.03 and absf(p.z+.07)<.012:back=maxf(back,p.y)
    for b in [["ArmL","ForearmL",.384],["ForearmL","HandL",.372],["ThighL","ShinL",.416],["ShinL","HockL",.430]]:
        var share=bones.get_bone_global_rest(bones.find_bone(b[0])).origin.distance_to(bones.get_bone_global_rest(bones.find_bone(b[1])).origin)/back
        check(absf(share/b[2]-1.)<.1,"%s is %.3f of the withers, %.1f cm, live cats have %.3f"%[b[0],share,back*100.,b[2]])
    # He stands on straight legs: the belly is 40 to 50 % of the withers over the ground, no joint is folded, the feet are close together.
    var belly=9.
    for p in a[Mesh.ARRAY_VERTEX]:
        if absf(p.x)<.02 and absf(p.z-.04)<.05:belly=minf(belly,p.y)
    check(belly/back>.4 and belly/back<.5,"the belly is %.1f cm over the ground, %.2f of the withers"%[belly*100.,belly/back])
    # A standing cat is deeper than wide, also a stout one; seen from above he is no barrel.
    var wide=0.
    for p in a[Mesh.ARRAY_VERTEX]:
        if absf(p.z-.02)<.06 and p.y>.15:wide=maxf(wide,2.*absf(p.x))
    check(wide<back-belly and wide>.8*(back-belly),"the trunk is %.1f cm wide and %.1f deep"%[wide*100.,(back-belly)*100.])

# How a cat stands, he and she alike.
func stance(a,bones,kind):
    # The rump goes straight down into the thigh: standing, it does not stick out behind the heels like a wedge.
    # Beside the tail, which hangs at the same height.
    # At what heights to look, metres: her legs are shorter, her tail lower.
    var high={"grey":[.2,.245,.05,.1],"ginger":[.12,.2,.035,.08]}[kind]
    var rump=0.
    var heel=0.
    for p in a[Mesh.ARRAY_VERTEX]:
        if absf(p.x)>.03 and p.y>high[0] and p.y<high[1]:rump=maxf(rump,p.z)
        if absf(p.x)>.015 and p.y>high[2] and p.y<high[3]:heel=maxf(heel,p.z)
    check(rump<heel,"the rump ends %.1f cm ahead of the heels"%((heel-rump)*100.))
    var place=func(b):return bones.get_bone_global_rest(bones.find_bone(b)).origin
    for j in [["ShoulderL","ArmL","ForearmL",90,120],["ArmL","ForearmL","HandL",115,145],["ThighL","ShinL","HockL",90,125],["ShinL","HockL","FootL",105,135]]:
        var bend=rad_to_deg((place.call(j[0])-place.call(j[1])).angle_to(place.call(j[2])-place.call(j[1])))
        check(bend>j[3] and bend<j[4],"%s stands at %.0f degrees, %d to %d"%[j[1],bend,j[3],j[4]])

# She is laid over the detailed model Source/CatGingerHigh.blend that Pavlo accepted: these places were measured on it, in metres.
func alike(a,skin):
    var at={"back":0.,"chest":9.,"rump":-9.,"belly":9.,"breadth":0.}
    for p in a[Mesh.ARRAY_VERTEX]:
        if absf(p.x)<.03 and absf(p.z-.09)<.03:at.back=maxf(at.back,p.y)
        if p.y>.12 and p.y<.19:at.chest=minf(at.chest,p.z)
        if absf(p.x)<.05 and absf(p.z)<.05:at.belly=minf(at.belly,p.y)
        # Without the whiskers.
        if p.y>.12 and p.z>-.12:at.breadth=maxf(at.breadth,2.*absf(p.x))
    # Beside the tail, where the rump is steep and corners are few.
    for y in [.16,.18,.20,.22]:
        var hit=skin.intersect_ray(Vector3(.045,y,.6),Vector3.FORWARD)
        if hit:at.rump=maxf(at.rump,hit.position.z)
    var want={"back":.260,"chest":-.168,"rump":.132,"belly":.064,"breadth":.154}
    for k in want:check(absf(at[k]-want[k])<.008,"%s at %.1f cm, %.1f on the detailed model"%[k,at[k]*100.,want[k]*100.])

# Her patches as on the photographs of the real cat: seen along a ray, ginger, white, or the pink of the nose.
func patches(a,skin):
    var coat=load("res://shaders/cat_ginger.tres").get_shader_parameter("coat").get_image()
    coat.decompress()
    for q in [["the crown","ginger",Vector3(.01,.6,-.136),Vector3.DOWN],["the collar behind the head","white",Vector3(.01,.6,-.078),Vector3.DOWN],["the back","ginger",Vector3(.01,.6,0.),Vector3.DOWN],
            ["the forehead","ginger",Vector3(.003,.290,-.6),Vector3.BACK],["the blaze","white",Vector3(.003,.258,-.6),Vector3.BACK],["the nose","pink",Vector3(.002,.241,-.6),Vector3.BACK],["the chest","white",Vector3(.003,.170,-.6),Vector3.BACK],
            ["the right cheek","ginger",Vector3(.056,.250,-.6),Vector3.BACK],["the left cheek","ginger",Vector3(-.056,.250,-.6),Vector3.BACK],["the right flank","ginger",Vector3(.6,.185,0.),Vector3.LEFT],["the left flank","ginger",Vector3(-.6,.185,0.),Vector3.RIGHT],
            ["the right thigh","white",Vector3(.6,.10,.084),Vector3.LEFT],["the left thigh","white",Vector3(-.6,.10,.084),Vector3.RIGHT]]:
        var hit=skin.intersect_ray(q[2],q[3])
        var seen=Color.BLACK
        if hit:
            var i=[0,1,2].map(func(k):return a[Mesh.ARRAY_INDEX][hit.face_index*3+k])
            var w=Geometry3D.get_triangle_barycentric_coords(hit.position,a[Mesh.ARRAY_VERTEX][i[0]],a[Mesh.ARRAY_VERTEX][i[1]],a[Mesh.ARRAY_VERTEX][i[2]])
            var uv=(a[Mesh.ARRAY_TEX_UV][i[0]]*w.x+a[Mesh.ARRAY_TEX_UV][i[1]]*w.y+a[Mesh.ARRAY_TEX_UV][i[2]]*w.z)*coat.get_width()
            seen=Color(0,0,0)
            for y in range(-4,5):
                for x in range(-4,5):seen+=coat.get_pixel(int(uv.x)+x,int(uv.y)+y)/81.
        var kind="ginger" if seen.r-seen.b>.28 and seen.g-seen.b>.1 else "pink" if seen.r-seen.g>.2 else "white" if seen.b>.65 else "nothing"
        check(kind==q[1],"%s is %s, meant %s (%.2f %.2f %.2f)"%[q[0],kind,q[1],seen.r,seen.g,seen.b])

func _initialize():
    test.call_deferred()

func test():
    for kind in ["grey","ginger"]:
        var path="res://meshes/cat_%s.glb"%kind
        print("-- ",kind)
        var cat=load(path).instantiate()
        root.add_child(cat)
        await process_frame
        var mesh=cat.find_children("*","MeshInstance3D",true,false)[0]
        var bones=cat.find_children("*","Skeleton3D",true,false)[0]
        var triangles=0
        for s in mesh.mesh.get_surface_count():triangles+=mesh.mesh.surface_get_array_index_len(s)/3
        check(triangles<=LIMIT,"%s: %d triangles of %d"%[path.get_file(),triangles,LIMIT])
        # Only he wears a collar with a name.
        var needed=BONES.filter(func(b):return kind=="grey" or b!="Tag")
        var lost=needed.filter(func(b):return bones.find_bone(b)<0)
        check(lost.is_empty(),"bones, missing: %s"%[lost])
        var a=mesh.mesh.surface_get_arrays(0)
        var box=mesh.mesh.get_aabb()
        var tall=[.38,.48] if kind=="grey" else [.325,.343]
        check(abs(box.position.y)<.004 and box.end.y>tall[0] and box.end.y<tall[1],"stands on the ground, %.3f m high"%box.end.y)
        stance(a,bones,kind)
        if kind=="grey":live(a,bones)
        else:
            var skin=mesh.mesh.generate_triangle_mesh()
            alike(a,skin)
            patches(a,skin)
        # Fur wound inside out is lit from behind and makes black specks all over him.
        var ids=a[Mesh.ARRAY_INDEX]
        var dark=0
        for i in range(0,ids.size(),3):
            var c=[ids[i],ids[i+1],ids[i+2]].map(func(k):return a[Mesh.ARRAY_VERTEX][k])
            if (c[2]-c[0]).cross(c[1]-c[0]).dot(a[Mesh.ARRAY_NORMAL][ids[i]]+a[Mesh.ARRAY_NORMAL][ids[i+1]]+a[Mesh.ARRAY_NORMAL][ids[i+2]])<0.:dark+=1
        check(dark<60,"triangles lit from behind: %d"%dark)
        # Every vertex hangs on bones, and every bone but the root of a chain moves something.
        var n=a[Mesh.ARRAY_VERTEX].size()
        var per=a[Mesh.ARRAY_BONES].size()/n
        var loose=0
        var strap=0
        var moved={}
        for i in n:
            var sum=0.
            for k in per:
                var w=a[Mesh.ARRAY_WEIGHTS][i*per+k]
                sum+=w
                if w>.99 and mesh.skin.get_bind_name(a[Mesh.ARRAY_BONES][i*per+k])==&"Nape":strap+=1
                if w>.3:moved[mesh.skin.get_bind_name(a[Mesh.ARRAY_BONES][i*per+k])]=true
            if abs(sum-1.)>.02:loose+=1
        # The collar has 112 corners; hung on several bones it would stretch.
        if kind=="grey":check(strap>=112,"the collar hangs on one bone, corners there: %d"%strap)
        check(loose==0,"weights add up to one, wrong: %d"%loose)
        var idle=needed.filter(func(b):return not moved.has(StringName(b)))
        check(idle.is_empty(),"bones that move no skin: %s"%[idle])
        check(load("res://shaders/cat_%s.tres"%kind).get_shader_parameter("coat")!=null,"the coat is painted")
        if kind=="ginger":
            # Every texel of the map is a normal that points out of the skin, and the locks turn it.
            var map=load("res://shaders/cat_ginger.tres").get_shader_parameter("relief").get_image()
            map.decompress()
            var turned=0
            for y in range(0,map.get_height(),16):
                for x in range(0,map.get_width(),16):
                    var c=map.get_pixel(x,y)
                    if Vector2(c.r-.5,c.g-.5).length()>.05:turned+=1
            check(turned>map.get_width()*map.get_height()/256/5 and a[Mesh.ARRAY_TANGENT]!=null,"the relief of the locks is there, %d of %d texels turned"%[turned,map.get_width()*map.get_height()/256])
        moves(cat,bones,kind)
        cat.free()
    print("Failures: ",failures)
    quit(1 if failures else 0)
