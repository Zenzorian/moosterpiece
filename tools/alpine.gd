extends SceneTree
# Build the valley as native meshes and instanced flower patches. Run with -s res://tools/alpine.gd
var land=Node3D.new()
var terrain:PackedVector3Array
var soil:PackedColorArray
var contacts=Image.create(1536,1536,false,Image.FORMAT_R8)
var wood=load("res://shaders/tree.tres")
var blades=load("res://shaders/grass.tres")
var paint:Material=load("res://shaders/brush.tres")
var noise=FastNoiseLite.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var attrib=PackedVector2Array()
var indices=PackedInt32Array()
var uvs=PackedVector2Array()

func n(x,z):
    return noise.get_noise_2d(x,z)
func point(p,c,normal,k=7.,wave=0.):
    uvs.append(Vector2.ZERO)
    vertices.append(p)
    normals.append(normal)
    colors.append(c)
    attrib.append(Vector2(k,wave))
func tri(a,b,c):
    indices.append(a)
    indices.append(b)
    indices.append(c)
func face(a,b,c,d,tint,normal,k=7.,wave=0.):
    var i=vertices.size()
    point(a,tint*.85,normal,k,wave)
    point(b,tint,normal,k,wave)
    point(c,tint*1.08,normal,k,wave)
    point(d,tint,normal,k,wave)
    tri(i,i+1,i+2)
    tri(i,i+2,i+3)
func finish():
    var data=[]
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=vertices
    data[Mesh.ARRAY_NORMAL]=normals
    data[Mesh.ARRAY_COLOR]=colors
    data[Mesh.ARRAY_TEX_UV2]=attrib
    data[Mesh.ARRAY_TEX_UV]=uvs
    data[Mesh.ARRAY_INDEX]=indices
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,paint)
    vertices=PackedVector3Array()
    normals=PackedVector3Array()
    colors=PackedColorArray()
    attrib=PackedVector2Array()
    uvs=PackedVector2Array()
    indices=PackedInt32Array()
    return mesh
func add(obj,label,shadows=false):
    obj.name=label
    land.add_child(obj,true)
    obj.owner=land
    obj.cast_shadow=1 if shadows else 0
    return obj
func radius(t):
    return Vector3(cos(t),0,sin(t))
func coord(x):
    var a=absf(x)
    # Invert the quadratic spacing of the ground outside the farm.
    var i=a*6. if a<22.5 else 135.+(sqrt(.1296+.0729*(a-22.5))-.36)/.03645
    return clampf(214.+signf(x)*i,0,427.99)
func height(x,z):
    var a=coord(x)
    var b=coord(-z)
    var k=int(b)*429+int(a)
    # Use the same diagonal as the actual terrain index buffer, including on steep slopes.
    var u=a-int(a)
    var v=b-int(b)
    var hi=terrain[k+430].y
    var lo=terrain[k].y
    if v>u:return lo*(1.-v)+terrain[k+429].y*(v-u)+hi*u
    return lo*(1.-u)+terrain[k+1].y*(u-v)+hi*v
func road(x,z):
    var c=soil[roundi(coord(-z))*429+roundi(coord(x))]
    return c.r>c.g*1.04
func ranges(layer):
    var count=960
    var rows=53
    var base=[56.,90.,133.][layer]
    var rise=[16.,41.,70.][layer]
    var slope=[Color("427564"),Color("435d83"),Color("636f9c")][layer]
    var sun=[Color("a7ae59"),Color("b5a17c"),Color("c4a599")][layer]
    var points=[]
    for i in count:
        var t=TAU*i/count
        var v=radius(t)
        var phase=layer*19.
        var mass=.615+.12*sin(5*t+phase)+.12*cos(10*t-phase)+.083*abs(sin(16*t+phase))
        var peak=mass+.172*n(v.x*6+phase,v.z*6)+.054*n(v.x*31,v.z*31+phase)+.018*n(v.x*96,v.z*96)
        for j in rows:
            var k=float(j)/(rows-1)
            var u=k+.055*n(12*v.x+phase,12*v.z)
            var d=base*(.67+u*.97)+4.*n(24*v.x+k*4,24*v.z-k*2)
            var p=v*d
            var ridged=1.-abs(n(v.x*27+k*2.2+phase,v.z*27+k*5))
            var roll=peak*.48+ridged*.29+.105*n(p.x*.23+phase,p.z*.23)+.05*n(p.x*.83,p.z*.83)
            var crown=lerpf(roll,peak,smoothstep(.43,.74,k))
            var h=rise*(crown*pow(k/.74,1.34) if k<.74 else peak*(1.-(k-.74)*3.66))
            p.y=h-1.35
            points.append(p)
    for i in count:
        for j in rows:
            var id=i*rows+j
            var v=points[id]
            var across=points[((i+1)%count)*rows+j]-points[((i-1+count)%count)*rows+j]
            var up=points[i*rows+min(j+1,rows-1)]-points[i*rows+max(0,j-1)]
            var norm=across.cross(up).normalized()
            var light=norm.dot(Vector3(-.65,.54,.53).normalized())
            var tint=slope.lerp(sun,.09+.65*smoothstep(.37,.78,light))
            var stria=n(v.x*.255,v.z*.255)
            if layer>0:
                tint=tint.lerp(Color("b5c4d6"),.27*smoothstep(.62,1.,v.y/rise))
                var snow=smoothstep(.745,.851,v.y/rise+stria*.086+norm.y*.046)
                tint=tint.lerp(Color("fff4dd") if light>.34 else Color("b9bfd5"),snow)
            else:
                tint=tint.lerp(Color("286057"),.61*smoothstep(.15,.44,stria+.24))
            point(v,tint*(1.+.079*stria),norm,8.+layer)
            if j>0:
                var nxt=((i+1)%count)*rows+j
                tri(id-1,id,nxt)
                tri(id-1,nxt,nxt-1)
    var m=add(MeshInstance3D.new(),"Range "+str(layer))
    m.mesh=finish()
func bloom(style):
    var palette=[Color("fff8dc"),Color("ffbe31"),Color("ea442b"),Color("9670c5"),Color("647ced"),Color("ff89a1")]
    var tint=palette[style]
    for k in 4:
        var p=radius(k*2.4)*randf_range(.037,.25)
        var h=randf_range(.304,.55)+(.26 if style==3 else 0.)
        var tilt=radius(randf()*TAU)
        var bud=p+Vector3.UP*h+tilt*.095
        var stem=Vector3(.004,0,.003)
        var green=Color("678436")*randf_range(.69,1.26)
        face(p-stem,p+stem,bud+stem,bud-stem,green,Vector3.UP,2,.017)
        for l in 3:
            var start=p.lerp(bud,.2+.121*l)
            var v=radius(2.39*l+k)
            var w=v.cross(Vector3.UP)*.021
            var end=start+v*.125+Vector3.UP*.076
            var mid=start.lerp(end,.49)+Vector3.UP*.022
            face(start,mid-w,end,mid+w,green,Vector3.UP,2,.017)
        if style==3:
            for l in 18:
                var v=radius(l*2.4)
                var start=bud-Vector3.UP*(l*.0115)
                var w=v.cross(Vector3.UP)*.019
                var end=start+v*(.019+l*.0016)
                var c=tint.lerp(Color("553b9e"),l*.043)
                face(start,end-w,end+Vector3.UP*.04,end+w,c,Vector3.UP,2,.017)
        else:
            var petals=6 if style==0 or style==4 else 5
            var norm=(Vector3.UP+tilt*randf_range(.38,1.7)).normalized()
            var right=norm.cross(Vector3.FORWARD).normalized()
            var front=norm.cross(right)
            var size=randf_range(.042,.071)*(.72 if style==1 else 1.)
            for j in petals:
                var a=j*TAU/petals
                var v=right*cos(a)+front*sin(a)
                var w=norm.cross(v)*size*(.31 if style==0 else .62)
                var tip=bud+v*size+norm*(.028 if style==2 else .014)
                face(bud,tip-w-v*.016,tip,tip+w-v*.016,tint*randf_range(.87,1.19),(norm+.22*v).normalized(),2,.017)
            var u=right*size*.27
            var w=front*size*.27
            var disk=bud+norm*.009
            face(disk-u,disk-w,disk+u,disk+w,Color("562739") if style==2 else Color("ffab1c"),norm,2,.017)
    return finish()
func sprig(count=22):
    for k in count:
        var p=radius(k*2.4)*randf_range(.02,.29)-Vector3.UP*.044
        var dir=radius(randf()*TAU)
        var w=dir*(.031 if count>10 else .049)
        var tip=p+Vector3.UP*randf_range(.19,.53)+dir.cross(Vector3.UP)*.13
        var c=Color("839c39").lerp(Color("e6c44d"),randf()*.63)
        var norm=(dir*.4+Vector3.UP).normalized()
        var i=vertices.size()
        point(p-w,c*.59,norm,2)
        point(p+w,c*.64,norm,2)
        point(tip,c*1.13,norm,2,.084)
        tri(i,i+1,i+2)
    return finish()
func tuft(p,r,tint,sides,tree=false):
    var first=vertices.size()
    for k in 6:
        var a=-PI*.5+k*.2*PI
        for j in sides:
            var dir=radius(j*TAU/sides+k*.29)*cos(a)+Vector3.UP*sin(a)
            var pos=p+dir*r*randf_range(.81,1.16)
            var c=tint*randf_range(.93,1.08)*(.79+dir.y*.24)
            point(pos,c,dir,7.)
            if k:
                var i=first+k*sides+j
                var b=first+k*sides+(j+1)%sides
                tri(i-sides,i,b)
                tri(i-sides,b,b-sides)
    if tree:
        for k in 27:
            var dir=(radius(k*2.41)+Vector3.UP*randf_range(-.83,1.04)).normalized()
            var center=p+dir*r*.928
            var side=dir.cross(Vector3.UP)*r.x*.34
            var top=Vector3.UP*r.y*.39
            var c=tint*(1.04+.27*dir.y)
            var i=vertices.size()
            face(center-side-top,center+side-top,center+side+top,center-side+top,c,dir,3,.017)
            uvs[i]=Vector2(0,0)
            uvs[i+1]=Vector2(1,0)
            uvs[i+2]=Vector2(1,1)
            uvs[i+3]=Vector2(0,1)
func forest(style):
    var bark=Color("584332")
    if style==2:
        tuft(Vector3.ZERO,Vector3(1.,.67,.83),Color("968878"),9)
        return finish()
    for j in 6:
        var a=radius(j*TAU/6)
        var b=radius((j+1)*TAU/6)
        var root=Vector3.UP*.089
        face(a*.087-Vector3.UP*.145,b*.087-Vector3.UP*.145,b*.043+root,a*.043+root,bark*.78,a,1.)
        face(a*.043+root,b*.043+root,b*.011+Vector3.UP*.847,a*.011+Vector3.UP*.847,bark,a,1.)
        # Attach the broad boughs to the trunk instead of placing loose clumps.
        if style==1:
            var e=radius(j*2.4)
            var w=e.cross(Vector3.UP)*.026
            var fork=Vector3.UP*(.193+.026*j)
            var end=e*.289+Vector3.UP*.572
            face(fork-w,fork+w,end+w*.39,end-w*.39,bark,e,1.)
            face(fork-Vector3.UP*.05,fork+Vector3.UP*.05,end+Vector3.UP*.014,end-Vector3.UP*.014,bark*.87,w.normalized(),1.)
    if style==0:
        for layer in 6:
            var center=Vector3.UP*(.22+.123*layer)
            var r=.206-layer*.024
            for j in 13:
                var a=radius(j*TAU/13+layer)
                var b=radius((j+1)*TAU/13+layer)
                var col=Color("326056").lerp(Color("789646"),.071*layer+randf()*.18)
                var tip=center+(a+b)*r*.56-Vector3.UP*randf_range(.021,.091)
                if j%3==0:
                    # The fringed tips fold into the darker foliage from 20 to 65 metres.
                    var right=(b-a)*.123
                    var up=Vector3.UP*.078
                    var mid=tip+up*.438
                    var idx=vertices.size()
                    face(mid-right-up,mid+right-up,mid+right+up,mid-right+up,col*1.15,(a+Vector3.UP*.47).normalized(),3,.012)
                    uvs[idx]=Vector2(0,0)
                    uvs[idx+1]=Vector2(1,0)
                    uvs[idx+2]=Vector2(1,1)
                    uvs[idx+3]=Vector2(0,1)
                if j%2==0:
                    var twig=center+Vector3.UP*.111
                    var w=(b-a)*.054
                    face(twig-w,twig+w,tip+w*.21,tip-w*.21,Color("365848"),a)
                    face(tip-(b-a)*.087,tip-Vector3.UP*.032,tip+(b-a)*.087,twig,col*1.14,(a+Vector3.UP*.38).normalized(),7.,.011)
                face(center+a*r*.92,tip,center+b*r*.94,center+Vector3.UP*(.32-.019*layer),col,(a+Vector3.UP*.41).normalized())
    else:
        for j in 7:
            var center=radius(j*2.4)*(.257 if j<5 else .067)+Vector3.UP*(randf_range(.49,.71) if j<5 else .832)
            var c=Color("387347").lerp(Color("aac348"),randf_range(.05,.88))
            tuft(center,Vector3(.288,.276,.262),c,9,true)
    return finish()
func batch(m,places,label,shadows=false):
    if places.is_empty():return
    var meshes=MultiMesh.new()
    meshes.transform_format=MultiMesh.TRANSFORM_3D
    meshes.mesh=m
    meshes.instance_count=places.size()
    for i in places.size():
        meshes.set_instance_transform(i,places[i])
    var obj=add(MultiMeshInstance3D.new(),label,shadows)
    obj.multimesh=meshes
    obj.extra_cull_margin=.36
    if label.begins_with("Drift"):
        obj.material_override=blades
        obj.visibility_range_end=103.
    elif label.begins_with("Fir ridges") or label.begins_with("Woodland"):
        obj.material_override=wood

func place(x,z,h,stretch=1.):
    return Transform3D(Basis(Vector3.UP,randf()*TAU).scaled(Vector3(h,h*stretch,h)),Vector3(x,height(x,z)-.013,z))
func shade_root(p,radius_m):
    var x0=roundi(768.+p.x*7.)
    var z0=roundi(768.+p.z*7.)
    var r=radius_m*7.
    for z in range(-ceili(r),ceili(r)+1):
        for x in range(-ceili(r),ceili(r)+1):
            var t=sqrt(float(x*x+z*z))/r
            if t>=1.:continue
            var shade=.59*exp(-15.*t*t)+.32*(1.-smoothstep(.0,1.,t))
            var old=contacts.get_pixel(x0+x,z0+z).r
            contacts.set_pixel(x0+x,z0+z,Color(maxf(old,shade),0,0))

func plant_tree(group,p,h):
    for step in 7:
        var off=radius(step*TAU/7.)*.68
        if road(p.x+off.x,p.z+off.z):return
    if road(p.x,p.z):return
    # Sink the flared base past the downhill edge even beside abrupt changes of slope.
    var tr=place(p.x,p.z,h)
    var low=tr.origin.y
    for step in 9:
        var q=p+radius(step*TAU/9.)*.087*h
        low=minf(low,height(q.x,q.z))
    tr.origin.y=minf(tr.origin.y,low+h*.133)
    group.append(tr)
    shade_root(p,h*.375)

func seed_field():
    var blooms=[]
    for k in 6:blooms.append(bloom(k))
    var grass=sprig()
    var trees=[forest(0),forest(1),forest(2)]
    var islands=[[],[],[]]
    for i in 2350:
        var p=radius(randf()*TAU)*randf_range(32.,102.)
        if abs(p.x-16)<4 or abs(p.z-11)<3:continue
        var cover=n(p.x*.065,p.z*.065)
        if cover<.034 or (p.x< -24 and abs(p.z)<15 and abs(p.x)<34):continue
        var type=0 if randf()>.18 else 1
        var h=randf_range(2.25,5.93)*(.67+cover*.63)
        plant_tree(islands[type],p,h)
    for i in 82:
        var p=radius(randf()*TAU)*randf_range(19.,45.)
        if abs(p.x-16)<3.7 or abs(p.z-11)<3.7 or abs(p.z+6.2)<2.:continue
        var type=2 if i%3 else 1
        if type==1 and p.x< -15 and abs(p.z)<9.:continue
        plant_tree(islands[type],p,randf_range(.32,1.4) if type==2 else randf_range(2.3,5.3))
    # Per-grove bounds let Godot cull whole stands outside the frustum and shadow cascades.
    for k in 3:
        var tiles={}
        for tr in islands[k]:
            var cell=Vector2i(floori(tr.origin.x/32.),floori(tr.origin.z/32.))
            if not tiles.has(cell):tiles[cell]=[]
            tiles[cell].append(tr)
        for cell in tiles:
            var label=["Fir ridges","Woodland","Mossy rocks"][k]+" %d %d"%[cell.x,cell.y]
            batch(trees[k],tiles[cell],label,true)
    # Scatter in overlapping altitude bands. Switch to lighter clumps over a broad area.
    seed(24802)
    var light=sprig(9)
    var palette=[Color("fff2cb"),Color("fbb53a"),Color("ee5732"),Color("ab8ae6"),Color("7399ef"),Color("ff8a9d")]
    for l in 11:
        var q=radius(l*2.4)*randf_range(.04,.41)
        var tip=q+Vector3.UP*randf_range(.32,.57)
        var w=radius(l*1.798)*.064
        var f=w.cross(Vector3.UP)
        face(q-w*.11-Vector3.UP*.056,q+w*.11-Vector3.UP*.056,tip+w*.08,tip-w*.08,Color("829c43"),Vector3.UP,2,.035)
        face(tip-w,tip-f,tip+w+Vector3.UP*.042,tip+f,palette[l%6],Vector3.UP,2,.041)
    var wash=finish()
    for ix in range(-7,7):
        for iz in range(-7,7):
            var patches=[[],[],[],[],[],[],[],[],[]]
            var base=Vector2(ix+.5,iz+.5)*14.
            if base.length()>108.:continue
            for j in 2910:
                var x=(ix+randf())*14.
                var z=(iz+randf())*14.
                var dist=Vector2(x,z).length()
                if dist>99.:continue
                if abs(x-16.32)<2.37 and z<9. or abs(z-11.32)<2.5 and x<15.:continue
                if x< -11. and abs(z+6.2)<1.23:continue
                if x> -12.8 and x<12.8 and z> -9. and z<7.8:continue
                if x>12. and z>7.5 and Vector2(x-12.5,z-7.5).length()<6.:continue
                if road(x,z):continue
                var bed=n(.18*x,.29*z)*.68+.31*n(.71*x,.64*z)
                var zone=dist+n(.088*x,.094*z)*8.+bed*3.
                var fade=1.-smoothstep(24.,87.,zone)
                if randf()>fade*fade:continue
                var coarse=randf()<smoothstep(24.,54.,zone)
                var patch=-1
                if j<1764:
                    var edge=maxf(-x-12.,maxf(x-22.,absf(z)-20.))
                    if randf()<smoothstep(-3.,1.,edge+bed*2.):
                        patch=7 if coarse else 6
                elif bed>-.225 and randf()<.685+bed:
                    var a=n(.127*x+41,.23*z)+randf_range(-.167,.167)
                    patch=0 if a<-.38 else 3 if a<-.16 else 4 if a<-.048 else 1 if a<.24 else 2 if a<.45 else 5
                    if randf()<.24:patch=0
                    if coarse:patch=8 if randf()<.53 else -1
                if patch<0:continue
                var tr=place(x,z,randf_range(.67,1.34)*(.79+.21*fade))
                # Follow the local slope at each tuft, leaving the stems upright.
                var dx=(height(x+.19,z)-height(x-.19,z))/.38
                var dz=(height(x,z+.19)-height(x,z-.19))/.38
                tr.basis.x.y=tr.basis.x.x*dx+tr.basis.x.z*dz
                tr.basis.z.y=tr.basis.z.x*dx+tr.basis.z.z*dz
                patches[patch].append(tr)
            for k in 9:
                var m=grass if k==6 else light if k==7 else wash if k==8 else blooms[k]
                batch(m,patches[k],"Drift %d %d %d"%[ix,iz,k])
func _initialize():
    land.name="Alpine meadow"
    seed(736)
    noise.seed=282
    noise.frequency=1.
    noise.fractal_octaves=3
    var ground=load("res://meshes/pastures_and_bridle_paths.res")
    terrain=ground.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    soil=ground.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
    for j in 3:ranges(j)
    seed_field()
    # Include authored orchard trees and the courtyard apple without modifying the ground mesh.
    var farm=load("res://farm.tscn").instantiate()
    for obj in farm.get_node("Valley").get_children():
        if obj.name.begins_with("Tree "):shade_root(obj.position,2.12)
    shade_root(farm.get_node("Courtyard/September apple").position,1.48)
    farm.free()
    contacts.generate_mipmaps()
    var code=ResourceSaver.save(ImageTexture.create_from_image(contacts),"res://meshes/root_shade.res",ResourceSaver.FLAG_COMPRESS)
    if code!=OK:
        quit(code)
        return
    var packed=PackedScene.new()
    packed.pack(land)
    print("LAND ",ResourceSaver.save(packed,"res://landscape.scn",ResourceSaver.FLAG_COMPRESS)," ",land.get_child_count())
    land.free()
    quit()
