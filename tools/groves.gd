extends "res://tools/alpine.gd"
# Give the broadleaf trees around the yard the crowns of Valley/Tree 16-19. Run after alpine.gd, with a window:
# -s res://tools/groves.gd
const REACH=20.
const KINDS=["tree_16","tree_17","tree_18","tree_19"]
func beyond(p):
    var here=Vector2(p.x,p.z)
    return here.distance_to(here.clamp(Vector2(-17.5,-9.),Vector2(17.5,12.5)))
func _initialize():
    if DisplayServer.get_name()=="headless":
        printerr("MultiMesh transforms are lost without a window")
        quit(1)
        return
    seed(1916)
    terrain=load("res://meshes/pastures_and_bridle_paths.res").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    land=load("res://landscape.scn").instantiate()
    var near=[]
    for obj in land.get_children():
        if not obj.name.begins_with("Woodland") or obj.name.begins_with("Woodland grove"):continue
        var mm=obj.multimesh
        var far=[]
        for i in mm.instance_count:
            var tr=mm.get_instance_transform(i)
            if beyond(tr.origin)<REACH:near.append(tr)
            else:far.append(tr)
        if far.size()==mm.instance_count:continue
        mm.instance_count=far.size()
        for i in far.size():mm.set_instance_transform(i,far[i])
        if far.is_empty():obj.free()
    if near.is_empty():
        print("GROVES are already there")
        land.free()
        quit()
        return
    # Each tree takes the kind whose nearest twin stands farthest away.
    var taken=[]
    var farm=load("res://farm.tscn").instantiate()
    for k in KINDS.size():taken.append([farm.get_node("Valley/Tree "+KINDS[k].right(2)).position])
    farm.free()
    near.sort_custom(func(a,b):return beyond(a.origin)<beyond(b.origin))
    var tiles={}
    for old in near:
        var p=old.origin
        var kind=0
        var best=-1.
        for k in KINDS.size():
            var gap=INF
            for q in taken[k]:gap=minf(gap,Vector2(p.x-q.x,p.z-q.z).length())
            if gap>best:
                best=gap
                kind=k
        taken[kind].append(p)
        var m=load("res://meshes/%s.res"%KINDS[kind])
        # The old crowns reach 1.13 of their scale.
        var h=1.13*old.basis.y.length()/m.get_aabb().end.y
        var low=height(p.x,p.z)
        for step in 9:
            var q=p+radius(step*TAU/9.)*.4*h
            low=minf(low,height(q.x,q.z))
        var size=Vector3(randf_range(.9,1.12),randf_range(.92,1.1),randf_range(.9,1.12))*h
        var cell=[kind,floori(p.x/32.),floori(p.z/32.)]
        if not tiles.has(cell):tiles[cell]=[]
        tiles[cell].append(Transform3D(Basis(Vector3.UP,randf()*TAU)*Basis.from_scale(size),Vector3(p.x,low+.08*h,p.z)))
        print("%s at %s, size %.2f, nearest twin %.1f m"%[KINDS[kind],p.snapped(Vector3.ONE*.1),h,best])
    for cell in tiles:batch(load("res://meshes/%s.res"%KINDS[cell[0]]),tiles[cell],"Woodland grove %s %d %d"%[KINDS[cell[0]].right(2),cell[1],cell[2]],true)
    var packed=PackedScene.new()
    packed.pack(land)
    print("LAND ",ResourceSaver.save(packed,"res://landscape.scn",ResourceSaver.FLAG_COMPRESS)," ",near.size()," trees")
    land.free()
    quit()
