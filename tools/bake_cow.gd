extends SceneTree

# Simplified index buffers for the distance. Godot picks one by its error on screen, also for shadows.
static func with_lods(data):
    var source=ImporterMesh.new()
    source.add_surface(Mesh.PRIMITIVE_TRIANGLES,data,[],{},null,"",Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
    source.generate_lods(25.,60.,[])
    var mesh=source.get_mesh()
    mesh.resource_name="Hazel"
    return mesh

# Rebuild the shared mesh from the original Blender authoring script.
# Keep the bones and the material instances in farm.tscn. The joints travel with the mesh, scripts/herd.gd sets them.
func _initialize():
    var file=FileAccess.open("res://Source/Heifer.bin",FileAccess.READ)
    if not file:
        printerr("Run Blender with Source/herd.py first.")
        quit(1)
        return
    var scene=load("res://farm.tscn").instantiate()
    var skeleton=scene.get_node("Herd/Heifer1/Rig")
    var count=file.get_32()
    assert(count==skeleton.get_bone_count())
    var joints=PackedVector3Array()
    for i in count:
        var label=file.get_buffer(file.get_8()).get_string_from_ascii()
        var parent=file.get_32()
        var pivot=Vector3(file.get_float(),file.get_float(),-file.get_float())
        assert(skeleton.get_bone_name(i)==label)
        assert(skeleton.get_bone_parent(i)==parent or (parent==4294967295 and i==0))
        joints.append(pivot)
    scene.free()
    var n=file.get_32()
    var triangles=file.get_32()
    var positions=PackedVector3Array()
    var normals=PackedVector3Array()
    var colors=PackedColorArray()
    var uv=PackedVector2Array()
    var kinds=PackedFloat32Array()
    var bones=PackedInt32Array()
    var weights=PackedFloat32Array()
    var tag=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
    for i in n:
        var v=Vector3(file.get_float(),file.get_float(),-file.get_float())
        positions.append(v)
        normals.append(Vector3(file.get_float(),file.get_float(),-file.get_float()))
        var r=file.get_8()
        var g=file.get_8()
        var b=file.get_8()
        var mode=file.get_8()
        colors.append(Color8(r,g,b,mode))
        uv.append(tag.pop_front() if mode==11 else Vector2.ZERO)
        kinds.append_array(PackedFloat32Array([v.x,v.y,v.z,mode]))
        for j in 4:bones.append(file.get_8())
        for j in 4:weights.append(file.get_float())
    var data=[]
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=positions
    data[Mesh.ARRAY_NORMAL]=normals
    data[Mesh.ARRAY_COLOR]=colors
    data[Mesh.ARRAY_TEX_UV]=uv
    var second=PackedVector2Array()
    second.resize(n)
    data[Mesh.ARRAY_TEX_UV2]=second
    data[Mesh.ARRAY_CUSTOM0]=kinds
    data[Mesh.ARRAY_INDEX]=file.get_buffer(12*triangles).to_int32_array()
    data[Mesh.ARRAY_BONES]=bones
    data[Mesh.ARRAY_WEIGHTS]=weights
    assert(file.get_position()==file.get_length() and tag.is_empty())
    var mesh=with_lods(data)
    mesh.set_meta("joints",joints)
    var path="res://meshes/hazel.res"
    if OS.get_cmdline_user_args().has("--check"):
        path="user://verify-hazel.res"
    var result=ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
    print(path," ",n," vertices, ",triangles," triangles, ",error_string(result))
    quit(result)
