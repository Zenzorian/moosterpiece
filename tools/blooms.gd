extends SceneTree

# After borders.gd, tidy.gd and pack.gd: tell the three beds which flower opens when, see shaders/bed.gdshader and soak() in game.gd.
# Every vertex of a flower gets its middle and the share of the bloom that opens it, everything else gets zeros.
# Shapes, vertex order, colours and levels of detail stay, a second run only rounds them once more. Works without a window.
const BEDS=["west_border","north_border","west_border_south"]
const HALF=Mesh.ARRAY_CUSTOM_RGBA_HALF<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

# The flowers of flower() in yard.gd: petals of four points that all begin in the middle, then the ball of the heart.
# [first point, point after the last one, petals, middle]
func flowers(points,kinds):
    var out=[]
    var i=0
    while i<points.size()-4:
        var n=0
        while i+4*n+3<points.size() and points[i+4*n]==points[i] and range(4).all(func(k):return absf(kinds[i+4*n+k].x-2.)<.1):n+=1
        if n<5:
            i+=1
            continue
        var end=i+4*n
        # Six by four points in a wide flower, four by three in a small one, all of the plain kind.
        while end<points.size() and absf(kinds[end].x)<.1 and points[end].distance_to(points[i])<.06 and end-i-4*n<24:end+=1
        out.append([i,end,n,points[i]])
        i=end
    return out

func times(list):
    var out=[]
    var single=0
    var k=0
    while k<list.size():
        var n=list[k][2]
        if n==5:
            # A spire of fifteen, listed from its tip: it opens from below, and the spires do not go in step.
            var late=fposmod(out.size()/15*.618,1.)
            for i in 15:out.append(.05+.95*clampf((1.-i/14.)*.8+.2*late,0.,1.))
            k+=15
            continue
        single+=1
        var t=.05+.95*fposmod(single*.618,1.)
        out.append(t)
        k+=1
        # The second ring of a peony belongs to the first one.
        if k<list.size() and list[k][3].distance_to(list[k-1][3])<.03:
            out.append(t)
            k+=1
    return out

func _initialize():
    var failed=0
    for key in BEDS:
        var mesh=load("res://meshes/"+key+".res")
        var raw=RenderingServer.mesh_get_surface(mesh.get_rid(),0)
        var wide=raw.vertex_count>65536
        var lods={}
        for l in raw.get("lods",[]):
            var ix=PackedInt32Array()
            if wide:ix=l.index_data.to_int32_array()
            else:for j in l.index_data.size()/2:ix.append(l.index_data.decode_u16(j*2))
            lods[l.edge_length]=ix
        var a=mesh.surface_get_arrays(0)
        var list=flowers(a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_TEX_UV2])
        var when=times(list)
        var data=PackedByteArray()
        data.resize(raw.vertex_count*8)
        for k in list.size():
            var c=list[k][3]
            for v in range(list[k][0],list[k][1]):
                for j in 4:data.encode_half(v*8+j*2,[c.x,c.y,c.z,when[k]][j])
        a[Mesh.ARRAY_CUSTOM0]=data
        var mat=mesh.surface_get_material(0)
        mesh.clear_surfaces()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods,HALF|Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
        mesh.surface_set_material(0,mat)
        print(key,": points ",raw.vertex_count,", flowers ",list.size(),", spires ",list.filter(func(f):return f[2]==5).size()/15.," petals ",list.map(func(f):return f[2]).reduce(func(d,n):
            d[n]=d.get(n,0)+1
            return d,{}))
        failed+=int(ResourceSaver.save(mesh,mesh.resource_path,ResourceSaver.FLAG_COMPRESS)!=OK)
    print("Not saved: ",failed)
    quit(mini(failed,1))
