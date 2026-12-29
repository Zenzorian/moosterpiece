extends SceneTree

# After tidy.gd: store the vertices compressed, 24 bytes instead of 40. Shapes, vertex order, levels of detail,
# materials and metadata stay. Needs a window: headless the MultiMeshes would be saved empty.
# Arguments: files in meshes/ to do, all of them and the scenes without any.
# The skeleton rewrites the vertices of the cow anyway, and the washing reads her exact shape.
# The far land is kilometres wide: rounded to 10 cm its parts could come apart at the seams.
const SKIP=["hazel.res"]
const CUSTOM=0xffff<<Mesh.ARRAY_FORMAT_CUSTOM_BASE
const PACKED=Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
var before=0
var after=0

func bytes(surface):
    return surface.vertex_data.size()+surface.get("attribute_data",PackedByteArray()).size()

# Godot stores normal and tangent as one rotation, and near 0 and 180 degrees the normal comes back wrong or upside down.
# No shader reads the tangent, so each vertex takes the one that turns this rotation as near to 90 degrees as its normal allows.
func tangents(normals):
    var out=PackedFloat32Array()
    out.resize(normals.size()*4)
    for i in normals.size():
        var n=normals[i].normalized()
        var a=n.cross(Vector3.RIGHT if absf(n.x)<.7 else Vector3.UP).normalized()
        var b=n.cross(a)
        var p=a.x+b.y
        var q=b.x-a.y
        var turn=atan2(q,p)+acos(clampf((1.-n.z)/maxf(sqrt(p*p+q*q),1e-6),-1.,1.))
        var t=a*cos(turn)+b*sin(turn)
        out[i*4]=t.x
        out[i*4+1]=t.y
        out[i*4+2]=t.z
        out[i*4+3]=1.
    return out

func pack(mesh):
    if mesh.get_blend_shape_count()>0:return false
    var parts=[]
    for s in mesh.get_surface_count():
        var format=mesh.surface_get_format(s)
        if format&PACKED or not format&Mesh.ARRAY_FORMAT_NORMAL:return false
        var raw=RenderingServer.mesh_get_surface(mesh.get_rid(),s)
        before+=bytes(raw)
        var wide=raw.vertex_count>65536
        var lods={}
        for l in raw.get("lods",[]):
            var data=l.index_data
            var ix=PackedInt32Array()
            if wide:ix=data.to_int32_array()
            else:
                ix.resize(data.size()/2)
                for j in ix.size():ix[j]=data.decode_u16(j*2)
            lods[l.edge_length]=ix
        var arrays=mesh.surface_get_arrays(s)
        arrays[Mesh.ARRAY_TANGENT]=tangents(arrays[Mesh.ARRAY_NORMAL])
        parts.append([mesh.surface_get_primitive_type(s),arrays,lods,format&CUSTOM,mesh.surface_get_material(s),mesh.surface_get_name(s)])
    mesh.clear_surfaces()
    for s in parts.size():
        var p=parts[s]
        mesh.add_surface_from_arrays(p[0],p[1],[],p[2],p[3]|PACKED)
        mesh.surface_set_material(s,p[4])
        mesh.surface_set_name(s,p[5])
        after+=bytes(RenderingServer.mesh_get_surface(mesh.get_rid(),s))
    return parts.size()>0

func _initialize():
    if DisplayServer.get_name()=="headless":
        push_error("Run without --headless")
        quit(1)
        return
    var failed=0
    var args=OS.get_cmdline_user_args()
    var files=Array(args if args else DirAccess.get_files_at("res://meshes")).filter(func(f):return f.get_extension()=="res" and not f in SKIP and not f.begins_with("far_land_")).map(func(f):return "res://meshes/"+f)
    for path in files+([] if args else ["res://courtyard.scn","res://landscape.scn","res://parcel.scn"]):
        var what=load(path)
        var own=what._bundled.variants if what is PackedScene else [what]
        var changed=false
        for v in own:
            if v is MultiMesh:v=v.mesh
            # What lies in another file is packed there.
            if v is ArrayMesh and v.resource_path.begins_with(path):changed=pack(v) or changed
        if changed:failed+=int(ResourceSaver.save(what,path,ResourceSaver.FLAG_COMPRESS)!=OK)
    print("Vertices %.1f -> %.1f MB. Files not saved: %d"%[before/1e6,after/1e6,failed])
    quit(mini(failed,1))
