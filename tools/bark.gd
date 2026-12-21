extends SceneTree
# Packed, periodic surface data, in linear space. R relief, G/B gradients, A lichen.
const N=1024
var noises=[]
var knots=[Vector4(.225,.349,.043,.074),Vector4(.733,.641,.067,.102),Vector4(.419,.891,.021,.054),Vector4(.921,.187,.032,.052)]

func make_noise(x,y,salt):
    var rng=RandomNumberGenerator.new()
    rng.seed=salt
    var values=PackedFloat32Array()
    for i in x*y:values.append(rng.randf_range(-1.,1.))
    noises.append([x,y,values])

func field(i,u,v):
    var data=noises[i]
    var w=data[0]
    var h=data[1]
    var values=data[2]
    var a=fposmod(u*w,w)
    var b=fposmod(v*h,h)
    var x=int(a)
    var y=int(b)
    var xn=(x+1)%w
    var yn=(y+1)%h
    var f=smoothstep(0.,1.,a-x)
    return lerpf(lerpf(values[y*w+x],values[y*w+xn],f),lerpf(values[yn*w+x],values[yn*w+xn],f),smoothstep(0.,1.,b-y))

func bake():
    for s in [[5,4],[11,14],[27,28],[64,19],[126,44],[29,6],[89,103],[244,137],[9,12],[42,59]]:
        make_noise(s[0],s[1],724+noises.size()*53)
    var height=PackedFloat32Array()
    var lichen=PackedFloat32Array()
    height.resize(N*N)
    lichen.resize(N*N)
    for j in N:
        var v=float(j)/N
        for i in N:
            var u=float(i)/N
            var coarse=field(0,u,v)
            var warp=field(1,u,v)
            var chip=field(2,u,v)
            var speck=field(7,u,v)
            var a=u+.032*coarse+.010*warp+.0034*chip+.0012*speck
            var b=v+.038*field(8,u,v)+.012*chip
            # Deflect fibres around elliptical knots and incise their concentric rings.
            var scar=0.
            for k in knots:
                var x=(u-k.x)/k.z
                var y=(v-k.y)/k.w
                var r=x*x+y*y
                if r>5.:continue
                a-=x*k.z*1.14*exp(-r*.72)
                var t=sqrt(r)+.044*chip+.017*speck
                scar+=(-.36*exp(-12.*r)+.118*sin(t*16.7+.6*warp))*(1.-smoothstep(.52,1.4,t))
            var ridges=field(5,a,b)
            var plates=field(3,a,b)
            var grooves=field(4,a,b)
            var cut=1.-smoothstep(.018,.168,absf(ridges+.14*plates))
            var split=1.-smoothstep(.013,.115,absf(plates+.21*grooves))
            var fleck=field(6,a,b)
            var h=.538+.146*ridges+.108*plates+.071*grooves+.037*chip+.024*fleck+.016*speck
            h-=cut*(.265+.113*warp)+split*(.132+.094*chip)
            h+=.088*smoothstep(.35,.72,plates+.38*grooves)+scar
            var id=j*N+i
            height[id]=clampf(h,0.,1.)
            lichen[id]=smoothstep(.61,1.07,field(8,u+.28,v)+.37*field(9,a,b)+.293*fleck+.114*speck)
    var map=Image.create(N,N,false,Image.FORMAT_RGBA8)
    for y in N:
        for x in N:
            var i=y*N+x
            var dx=height[y*N+(x+N-2)%N]-height[y*N+(x+2)%N]
            var dy=height[((y+N-2)%N)*N+x]-height[((y+2)%N)*N+x]
            map.set_pixel(x,y,Color(height[i],clampf(.5+dx*.85,0,1),clampf(.5+dy*.85,0,1),lichen[i]))
    map.generate_mipmaps()
    return ResourceSaver.save(ImageTexture.create_from_image(map),"res://art/OrchardBark.res",ResourceSaver.FLAG_COMPRESS)

func unwrap(path):
    var original=load(path)
    var arrays=original.surface_get_arrays(0)
    var uv=arrays[Mesh.ARRAY_TEX_UV]
    var tags=arrays[Mesh.ARRAY_TEX_UV2]
    var k=0
    # Each trunk, major limb and root is a strip with a doubled seam.
    while k<tags.size():
        if tags[k].x!=1.:
            k+=1
            continue
        var start=k
        while k<tags.size() and tags[k].x==1.:k+=1
        var circumference=uv[k-1].y
        if circumference<.001:return ERR_INVALID_DATA
        for j in range(start,k):
            uv[j].y/=circumference
    arrays[Mesh.ARRAY_TEX_UV]=uv
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(original.surface_get_primitive_type(0),arrays)
    mesh.surface_set_material(0,original.surface_get_material(0))
    mesh.resource_name=original.resource_name
    return ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)

func _initialize():
    var status=bake()
    for i in range(1,6):
        if status==OK:status=unwrap("res://meshes/tree_%02d.res"%i)
    print("Bark ",error_string(status))
    quit(status)
