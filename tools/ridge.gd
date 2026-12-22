extends "res://tools/tidy.gd"
# Keep the mountains in the north only: everywhere else MooTest's far land sinks to low hills.
# Run once with --headless -s res://tools/ridge.gd. Sunk meshes are marked and skipped, so to try
# other numbers restore meshes/far_land_*.res from commit a9c3b4f first.
const WOODS=1250. # The far trees stand up to here on the old heights.

func sink(y,x,z):
    var r=Vector2(x,z).length()
    var side=smoothstep(32.,64.,absf(rad_to_deg(atan2(x,-z))))*smoothstep(WOODS,1900.,r)
    var foot=.085*r
    if side==0. or y<=foot:return y
    # Slopes start as they were and level out, a fifth of the height above stays as the skyline.
    var bend=.02*r
    return lerpf(y,foot+.2*(y-foot)+.8*bend*(1.-exp((foot-y)/bend)),side)

func _initialize():
    var failed=0
    for k in 8:
        var mesh=load("res://meshes/far_land_%d.res"%k)
        if mesh.has_meta("north_only"):continue
        var a=mesh.surface_get_arrays(0)
        var v=a[Mesh.ARRAY_VERTEX]
        var n=a[Mesh.ARRAY_NORMAL]
        for i in v.size():
            var p=v[i]
            # The new slope by the chain rule, so the eight parts still meet without a seam.
            var up=(sink(p.y+.5,p.x,p.z)-sink(p.y-.5,p.x,p.z))/n[i].y
            var dx=sink(p.y,p.x+.5,p.z)-sink(p.y,p.x-.5,p.z)
            var dz=sink(p.y,p.x,p.z+.5)-sink(p.y,p.x,p.z-.5)
            n[i]=Vector3(n[i].x*up-dx,1.,n[i].z*up-dz).normalized()
            v[i].y=sink(p.y,p.x,p.z)
        a[Mesh.ARRAY_VERTEX]=v
        a[Mesh.ARRAY_NORMAL]=n
        mesh.clear_surfaces()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
        tidy(mesh)
        mesh.set_meta("north_only",true)
        failed+=int(ResourceSaver.save(mesh,mesh.resource_path,ResourceSaver.FLAG_COMPRESS)!=OK)
    print("Far land files not saved: ",failed)
    quit(mini(failed,1))
