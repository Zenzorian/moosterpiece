extends Node3D
# The paintings of the girl on the walls of the house, each in a narrow frame of pine.
# Half of the size of a painting in metres, and how wide and how thick its frame is.
const HALF=Vector2(.24,.16)
const WOOD=Vector2(.02,.018)
# Where they hang: two rows on the south wall of her room, read like a page by whoever stands before it. The next one after the last
# takes the place of the first, its file stays.
const PLACES=14
const NEAR=9.
static var moulding
# By place.
var hung={}

# Four sides that meet in the corners, seen from the front and from both edges. The painting faces +Z.
static func frame():
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings=[[WOOD.x,0.],[WOOD.x,WOOD.y],[0.,WOOD.y],[0.,.004]]
    for k in 4:for f in 3:
        var p=[]
        for c in [[k,f],[k+1,f],[k+1,f+1],[k,f+1]]:
            var corner=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)][c[0]%4]
            var at=corner*(HALF+Vector2.ONE*rings[c[1]][0])
            p.append(Vector3(at.x,at.y,rings[c[1]][1]))
        tool.set_normal((p[1]-p[0]).cross(p[3]-p[0]).normalized())
        tool.set_color(Color("c88b53")*[.8,1.,.72][f]*[.92,.97,1.04,.95][k])
        # The grain runs along each side. 1 is wood for the paint of the farm.
        tool.set_uv2(Vector2(1.,0.))
        for i in [0,2,1,0,3,2]:
            tool.set_uv(Vector2(p[i].x if k%2==0 else p[i].y,(p[i].y if k%2==0 else p[i].x)+p[i].z)*1.6+Vector2(k*.37,k*.21))
            tool.add_vertex(p[i])
    return tool.commit()

func show_work(i,img):
    img.generate_mipmaps()
    i%=PLACES
    if hung.has(i):hung[i].queue_free()
    hung[i]=hang(ImageTexture.create_from_image(img),Vector3(10.98-.66*(i%7),1.84-.44*(i/7),10.04),Vector3.FORWARD)

func hang(texture,at,out):
    if not moulding:moulding=frame()
    var n=MeshInstance3D.new()
    n.mesh=moulding
    n.material_override=preload("res://shaders/room.tres")
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var face=MeshInstance3D.new()
    face.mesh=QuadMesh.new()
    face.mesh.size=HALF*2.
    face.position.z=.005
    face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    face.material_override=ShaderMaterial.new()
    face.material_override.shader=preload("res://shaders/picture.gdshader")
    face.material_override.set_shader_parameter("picture",texture)
    n.add_child(face)
    # Nobody sees them from the yard.
    for m in [n,face]:m.visibility_range_end=NEAR
    add_child(n)
    n.look_at_from_position(at,at-out)
    return n
