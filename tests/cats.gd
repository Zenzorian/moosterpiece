extends SceneTree
# The cats: the budget of triangles, the bones the animations need, the skin that follows them.
# Godot --headless -s res://tests/cats.gd

const LIMIT=6000
const BONES=["Hips","Spine","Ribs","Chest","Neck","Head","Jaw","Tongue","Tag","EarL","EarR","LidL","LidR","Tail1","Tail6",
    "ShoulderL","ArmL","ForearmL","HandL","ShoulderR","ArmR","ForearmR","HandR","ThighL","ShinL","HockL","FootL","ThighR","ShinR","HockR","FootR"]
var failures=0

func check(ok,text):
    if not ok:failures+=1
    print("ok   " if ok else "FAIL ",text)

func _initialize():
    for path in ["res://meshes/cat_grey.glb"]:
        var cat=load(path).instantiate()
        root.add_child(cat)
        var mesh=cat.find_children("*","MeshInstance3D",true,false)[0]
        var bones=cat.find_children("*","Skeleton3D",true,false)[0]
        var triangles=0
        for s in mesh.mesh.get_surface_count():triangles+=mesh.mesh.surface_get_array_index_len(s)/3
        check(triangles<=LIMIT,"%s: %d triangles of %d"%[path.get_file(),triangles,LIMIT])
        var lost=BONES.filter(func(b):return bones.find_bone(b)<0)
        check(lost.is_empty(),"bones, missing: %s"%[lost])
        var a=mesh.mesh.surface_get_arrays(0)
        var box=mesh.mesh.get_aabb()
        check(abs(box.position.y)<.004 and box.end.y>.38 and box.end.y<.48,"stands on the ground, %.3f m high"%box.end.y)
        # The proportions of live tomcats, Vet. Sci. 2024, 11, 522: long bones to the height at the withers.
        var back=0.
        for p in a[Mesh.ARRAY_VERTEX]:
            if absf(p.x)<.03 and absf(p.z+.07)<.012:back=maxf(back,p.y)
        for b in [["ArmL","ForearmL",.384],["ForearmL","HandL",.372],["ThighL","ShinL",.416],["ShinL","HockL",.430]]:
            var share=bones.get_bone_global_rest(bones.find_bone(b[0])).origin.distance_to(bones.get_bone_global_rest(bones.find_bone(b[1])).origin)/back
            check(absf(share/b[2]-1.)<.1,"%s is %.3f of the withers, %.1f cm, live cats have %.3f"%[b[0],share,back*100.,b[2]])
        # Every vertex hangs on bones, and every bone but the root of a chain moves something.
        var n=a[Mesh.ARRAY_VERTEX].size()
        var per=a[Mesh.ARRAY_BONES].size()/n
        var loose=0
        var moved={}
        for i in n:
            var sum=0.
            for k in per:
                var w=a[Mesh.ARRAY_WEIGHTS][i*per+k]
                sum+=w
                if w>.3:moved[mesh.skin.get_bind_name(a[Mesh.ARRAY_BONES][i*per+k])]=true
            if abs(sum-1.)>.02:loose+=1
        check(loose==0,"weights add up to one, wrong: %d"%loose)
        var idle=BONES.filter(func(b):return not moved.has(StringName(b)))
        check(idle.is_empty(),"bones that move no skin: %s"%[idle])
        check(load("res://shaders/cat_grey.tres").get_shader_parameter("coat")!=null,"the coat is painted")
        cat.free()
    print("Failures: ",failures)
    quit(1 if failures else 0)
