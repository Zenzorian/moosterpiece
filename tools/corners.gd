extends SceneTree

# Closes the holes of three edges in a mesh: the planks of the deck came from MooTest with every corner cut off and left open.
# Arguments: files in meshes/. Then pack.gd on the same files. What is closed stays as it is.
# shortcut: the levels of detail stay open, they begin where a corner is less than a pixel.

# The holes of a surface: three edges [from, to] each, vertex numbers as the triangle beside the edge has them.
static func holes(a):
    var v=a[Mesh.ARRAY_VERTEX]
    var ix=a[Mesh.ARRAY_INDEX]
    var ids={}
    var id=[]
    for p in v:
        var k=Vector3i((p*2000.).round())
        if not ids.has(k):ids[k]=ids.size()
        id.append(ids[k])
    var edges={}
    for t in range(0,ix.size(),3):
        for i in 3:
            var e=[ix[t+i],ix[t+(i+1)%3],t]
            var k=Vector2i(mini(id[e[0]],id[e[1]]),maxi(id[e[0]],id[e[1]]))
            if k.x!=k.y:edges[k]=edges.get(k,[])+[e]
    # Along the edge of the hole, against the triangles round it.
    var next={}
    for k in edges:
        if edges[k].size()==1:
            var e=edges[k][0]
            next[id[e[1]]]=next.get(id[e[1]],[])+[e]
    var out=[]
    for p in next:
        if next[p].size()!=1:continue
        var ring=[next[p][0]]
        while ring.size()<3 and next.get(id[ring[-1][0]],[]).size()==1:ring.append(next[id[ring[-1][0]]][0])
        # A triangle on its own is a petal or a blade, not a hole.
        if ring.size()==3 and id[ring[2][0]]==p and p<mini(id[ring[1][1]],id[ring[2][1]]) and ring[0][2]!=ring[1][2]:out.append(ring)
    return out

func _initialize():
    var failed=0
    for file in OS.get_cmdline_user_args():
        var path="res://meshes/"+file
        var mesh=load(path)
        var parts=[]
        var closed=0
        for s in mesh.get_surface_count():
            var a=mesh.surface_get_arrays(s)
            for ring in holes(a):
                closed+=1
                var b=ring.map(func(e):return a[Mesh.ARRAY_VERTEX][e[1]])
                # Godot turns the front of a triangle clockwise.
                var normal=(b[2]-b[0]).cross(b[1]-b[0]).normalized()
                # The wood of the first edge goes on over the corner.
                var uv=a[Mesh.ARRAY_TEX_UV]
                var to=uv[ring[0][0]]-uv[ring[0][1]]
                for i in 3:
                    a[Mesh.ARRAY_INDEX].append(a[Mesh.ARRAY_VERTEX].size())
                    a[Mesh.ARRAY_COLOR].append(a[Mesh.ARRAY_COLOR][ring[0][1]])
                    a[Mesh.ARRAY_TEX_UV].append(uv[ring[0][1]]+[Vector2.ZERO,to,to*.5+to.orthogonal()*.87][i])
                    a[Mesh.ARRAY_NORMAL].append(normal)
                    a[Mesh.ARRAY_VERTEX].append(b[i])
            a[Mesh.ARRAY_TANGENT]=null
            var lods={}
            for l in RenderingServer.mesh_get_surface(mesh.get_rid(),s).get("lods",[]):
                lods[l.edge_length]=PackedInt32Array(range(l.index_data.size()/2).map(func(j):return l.index_data.decode_u16(j*2)))
            parts.append([a,lods,mesh.surface_get_material(s),mesh.surface_get_name(s)])
        if closed>0:
            mesh.clear_surfaces()
            for s in parts.size():
                mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts[s][0],[],parts[s][1])
                mesh.surface_set_material(s,parts[s][2])
                mesh.surface_set_name(s,parts[s][3])
            failed+=int(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)!=OK)
        print("%s: closed %d corners"%[file,closed])
    print("Files not saved: %d"%failed)
    quit(mini(failed,1))
