extends "res://tools/alpine.gd"
# Verify the saved transforms in the graphics backend against the terrain triangles.
var failures=0
var forest_count=0
var groves=[]
var counts=[0,0,0,0,0,0,0,0,0,0]
var tufts={}
func verify(condition,description):
    if not condition:
        if failures<8:printerr(description)
        failures+=1
func ground_check(pos,points):
    var sunk=0
    for p in points:
        var v=pos*p
        if v.y<=height(v.x,v.z):sunk+=1
    verify(sunk>0,"No ground contact at "+str(pos.origin))
    forest_count+=1
# Leaf cards (UV2.x 3 or 8) under a shader without LEAVES would show as whole rectangles.
func leaf_cards(farm):
    var checked=0
    for obj in farm.find_children("*","GeometryInstance3D",true,false):
        var mesh=obj.multimesh.mesh if obj is MultiMeshInstance3D else obj.mesh if obj is MeshInstance3D else null
        for s in mesh.get_surface_count() if mesh else 0:
            var m=obj.material_override if obj.material_override else mesh.surface_get_material(s)
            if not m is ShaderMaterial or not m.shader.code.contains("meadow.gdshaderinc") or m.shader.code.contains("LEAVES"):continue
            checked+=1
            var tags=mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV2]
            verify(not tags or not Array(tags).any(func(v):return absf(v.x-3.)<.4 or absf(v.x-8.)<.4),"Leaf cards without a cut-out: "+obj.name)
    verify(checked>250,"Lean materials checked: %d"%checked)
# A blade of the lawn is one triangle, and UV.x knows half of its width: the low quality widens it by that.
func lawn_blades(farm):
    var half=[0,0]
    for n in farm.get_node("Valley/Wind in the grass").get_children():
        var a=n.mesh.surface_get_arrays(0)
        var v=a[Mesh.ARRAY_VERTEX]
        half[int(n.name.begins_with("Spare "))]+=v.size()/3
        verify(a[Mesh.ARRAY_INDEX].size()==v.size(),"Shared corners in the lawn: "+n.name)
        for i in range(0,v.size(),300):
            var d=Vector3(a[Mesh.ARRAY_NORMAL][i].x,0.,a[Mesh.ARRAY_NORMAL][i].z).normalized()
            verify((v[i]+d*a[Mesh.ARRAY_TEX_UV][i+1].x*2.).distance_to(v[i+1])<.001,"Wrong width of a blade: "+n.name)
    verify(half[0]>100000 and absi(half[0]-half[1])<100,"Halves of the lawn: "+str(half))
    farm.free()
func _initialize():
    var farm=load("res://farm.tscn").instantiate()
    var valley=farm.get_node("Valley")
    terrain=valley.get_node("Pastures and bridle paths").mesh.surface_get_arrays(0)[0]
    var bark_count=0
    for obj in valley.get_children()+[farm.get_node("Courtyard/September apple")]:
        if not (obj.name.begins_with("Tree ") or obj.name=="September apple"):continue
        var arrays=obj.mesh.surface_get_arrays(0)
        ground_check(obj.transform,arrays[0])
        var p=obj.position
        var nearest=Vector2(clampf(p.x,-17.5,17.5),clampf(p.z,-9.,12.5))
        var close=nearest.distance_to(Vector2(p.x,p.z))<=5.
        var bark=obj.material_override.get_shader_parameter("bark")
        verify(close==(bark!=null),"Bark radius "+obj.name)
        if close:
            bark_count+=1
            verify(bark.get_width()==1024 and obj.material_override.get_shader_parameter("bark_strength")>0.,"Bark map")
            if obj.name=="September apple":
                var v=arrays[Mesh.ARRAY_TEX_UV]
                var seam=1
                while v[seam].y<1.:seam+=1
                verify(arrays[0][0].distance_to(arrays[0][seam])<.0001,"Closed trunk seam")
            else:
                var st=arrays[Mesh.ARRAY_TEX_UV]
                var tags=arrays[Mesh.ARRAY_TEX_UV2]
                for i in range(1,st.size()):
                    if tags[i].x!=1 and tags[i-1].x==1:
                        verify(is_equal_approx(st[i-1].y,1.),"Open bark seam "+obj.name)
        verify(obj.material_override.get_shader_parameter("plant") in [1,3],"Missing wind "+obj.name)
    for obj in farm.get_node("Alpine meadow").get_children():
        if not obj is MultiMeshInstance3D:continue
        var mm=obj.multimesh
        if obj.name.begins_with("Fir ridges") or obj.name.begins_with("Woodland") or obj.name.begins_with("Middle"):
            var roots=[]
            for p in mm.mesh.surface_get_arrays(0)[0]:
                if p.y<0:roots.append(p)
            for i in mm.instance_count:
                var tr=obj.transform*mm.get_instance_transform(i)
                ground_check(tr,roots)
                var here=Vector2(tr.origin.x,tr.origin.z)
                verify(here.distance_to(here.clamp(Vector2(-17.5,-9.),Vector2(17.5,12.5)))>5.,"Extra tree inside bark zone")
        if obj.name.begins_with("Woodland"):
            for i in mm.instance_count:
                var p=mm.get_instance_transform(i).origin
                var here=Vector2(p.x,p.z)
                var grove=obj.name.begins_with("Woodland grove")
                verify(grove or here.distance_to(here.clamp(Vector2(-17.5,-9.),Vector2(17.5,12.5)))>=20.,"Coarse crown by the fence")
                if grove:groves.append([here,mm.mesh])
        if obj.name.begins_with("Drift flat"):
            verify(mm.mesh.get_faces().size()==12,"Flat flowers "+obj.name)
            for i in mm.instance_count:
                var p=mm.get_instance_transform(i).origin
                var here=Vector2(p.x,p.z)
                verify(here.distance_to(here.clamp(Vector2(-17.5,-9.),Vector2(17.5,12.5)))>=FLAT,"Flat flowers by the fence")
        elif obj.name.begins_with("Drift") and obj.name.right(1) in ["6","7"]:
            for i in mm.instance_count:
                var p=mm.get_instance_transform(i).origin
                var here=Vector2(p.x,p.z)
                counts[int(here.length()*.1)]+=1
                tufts[Vector2i(floori(p.x*.5),floori(p.z*.5))]=1
                verify(beyond_fence(here)<=(12. if obj.name.right(1)=="6" else GONE),"Dense grass far from the fence")
    for k in range(16,20):
        var obj=valley.get_node("Tree %d"%k)
        groves.append([Vector2(obj.position.x,obj.position.z),obj.mesh])
    verify(groves.size()==25,"Groves by the fence")
    for i in groves.size():
        for j in i:verify(groves[i][1]!=groves[j][1] or groves[i][0].distance_to(groves[j][0])>10.,"Twin trees side by side")
    # The near ground covers the rim of the far land without a gap or a visible step.
    var rim=0
    for k in 8:
        for v in farm.get_node("Alpine meadow/Far land %d"%k).mesh.surface_get_arrays(0)[0]:
            var r=Vector2(v.x,v.z).length()
            if r<150. or r>160.:continue
            var step=height(v.x,v.z)-v.y
            verify(step>-.15 and step<1.3,"Seam %.2f at %s"%[step,v])
            rim+=1
    verify(rim>300,"Missing rim")
    verify(bark_count==6,"Five orchard trees and yard apple")
    print("Checked tree bases ",forest_count," detailed bark ",bark_count)
    verify(forest_count>300,"Missing trees")
    var last=999.
    for i in range(2,10):
        var density=counts[i]/(PI*100.*(2*i+1))
        print("Grass clumps/m², ",10*i,"–",10*(i+1)," m: ",snappedf(density,.001))
        if i>=4:verify(density<last and density>0. if i<8 else density<=last,"Density band "+str(i))
        last=density
    var focus=farm.get_node("Player/Eyes/Valley air").mesh.material
    var start=focus.get_shader_parameter("focus_distance")
    verify(start>=50. and start<=60. and focus.get_shader_parameter("falloff")>45.,"Progressive far focus")
    verify(focus.get_shader_parameter("blur_radius")>0. and focus.get_shader_parameter("haze")>0. and focus.get_shader_parameter("ground_fog")>0.,"Atmosphere")
    trails=valley.get_node("Pastures and bridle paths").material_override.get_shader_parameter("trails").get_image()
    # No bald spots: every square of 2 m off the trails has grass, as far as 35 m from the fence.
    var squares=0
    for x in range(-28,28):for z in range(-24,26):
        var mid=Vector2(x*2.+1.,z*2.+1.)
        if beyond_fence(mid)<1.5 or beyond_fence(mid)>35.:continue
        if range(9).any(func(k):return bare(mid.x+(k%3-1)*1.7,mid.y+(k/3-1)*1.7)):continue
        squares+=1
        verify(tufts.has(Vector2i(x,z)),"Bald spot at "+str(mid))
    verify(squares>900,"Squares of the meadow checked: %d"%squares)
    for i in 100:
        var t=PI*.5*i/99.
        verify(road(12.48+2.52*sin(t),-12.34-2.52*cos(t)),"Missing orchard turn")
        verify(road(14.+7.31*sin(t),10.1+6.22*cos(t)),"Missing road turn")
    verify(road(-6.7,10.9) and road(-5.05,10.9),"Paths to pump and trough")
    verify(not road(-7.7,2.) and not road(16.,13.),"Verge outside paths")
    for key in ["West border","West border south","North border"]:
        var bed=farm.get_node("Garden/"+key)
        var box=bed.get_node("Solid/Box")
        verify(box.position.y+box.shape.size.y*.5<.075,"Stone height")
        verify(bed.get_child(1).mesh.get_aabb().position.y<.03,"Soil height")
    farm.free()
    land.free()
    leaf_cards(load("res://farm.tscn").instantiate())
    lawn_blades(load("res://farm.tscn").instantiate())
    print("Vegetation failures ",failures)
    quit(0 if failures==0 else 1)
