extends SceneTree

# Last step after any generator: drop zero-area triangles and give the
# heavy meshes lighter versions for the distance. Shapes and vertex order do not change.
# Arguments: files in meshes/ to do, all of them and the scenes without any.
const HEAVY=1500
# The herd reads this grid by vertex order. The cow gets her levels in bake_cow.gd.
const SKIP=["pastures_and_bridle_paths.res","hazel.res"]
const CUSTOM=0xffff<<Mesh.ARRAY_FORMAT_CUSTOM_BASE
var before=0
var after=0

func solid(a):
    var v=a[Mesh.ARRAY_VERTEX]
    var ix=a[Mesh.ARRAY_INDEX]
    if ix==null or ix.is_empty():ix=PackedInt32Array(range(v.size()))
    var out=PackedInt32Array()
    for t in range(0,ix.size(),3):
        var p=v[ix[t]]
        if (v[ix[t+1]]-p).cross(v[ix[t+2]]-p).length()<1e-9:continue
        out.append_array(ix.slice(t,t+3))
    before+=ix.size()/3
    after+=out.size()/3
    return out

func tidy(mesh):
    var parts=[]
    var gain=false
    for s in mesh.get_surface_count():
        if mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES or mesh.get_blend_shape_count()>0:return false
        var flags=mesh.surface_get_format(s)&CUSTOM
        var a=mesh.surface_get_arrays(s)
        var was=[mesh.surface_get_array_index_len(s),mesh.surface_get_array_len(s)]
        a[Mesh.ARRAY_INDEX]=solid(a)
        if a[Mesh.ARRAY_INDEX].is_empty():return false
        if was[0]==0:
            # Loose triangles: share the equal vertices. Indexed meshes keep their vertex order.
            var st=SurfaceTool.new()
            st.create_from_arrays(a)
            st.deindex()
            st.index()
            a=st.commit_to_arrays()
        var lods={}
        if a[Mesh.ARRAY_INDEX].size()/3>=HEAVY:
            var source=ImporterMesh.new()
            source.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,"",flags)
            source.generate_lods(25.,60.,[])
            for k in source.get_surface_lod_count(0):lods[source.get_surface_lod_size(0,k)]=source.get_surface_lod_indices(0,k)
        gain=gain or lods.size()>0 or was!=[a[Mesh.ARRAY_INDEX].size(),a[Mesh.ARRAY_VERTEX].size()]
        parts.append([a,lods,flags,mesh.surface_get_material(s),mesh.surface_get_name(s)])
    if not gain:return false
    mesh.clear_surfaces()
    for p in parts:
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,p[0],[],p[1],p[2])
        var s=mesh.get_surface_count()-1
        mesh.surface_set_material(s,p[3])
        mesh.surface_set_name(s,p[4])
    return true

func _initialize():
    var failed=0
    var args=OS.get_cmdline_user_args()
    for file in args if args else DirAccess.get_files_at("res://meshes"):
        if file in SKIP or file.get_extension()!="res":continue
        var mesh=load("res://meshes/"+file)
        if mesh is ArrayMesh and tidy(mesh):failed+=int(ResourceSaver.save(mesh,mesh.resource_path,ResourceSaver.FLAG_COMPRESS)!=OK)
    for path in [] if args else ["res://courtyard.scn","res://landscape.scn","res://parcel.scn"]:
        var scene=load(path)
        var seen={}
        for v in scene._bundled.variants:
            if v is MultiMesh:v=v.mesh
            if v is ArrayMesh and not seen.has(v) and v.resource_path.begins_with(path):
                seen[v]=true
                tidy(v)
        failed+=int(ResourceSaver.save(scene,path,ResourceSaver.FLAG_COMPRESS)!=OK)
    print("Triangles ",before," -> ",after,". Files not saved: ",failed)
    quit(mini(failed,1))
