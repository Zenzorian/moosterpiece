extends SceneTree
# What the walls of the barn and of the house hide is not drawn: meshes/walls.occ, sheets in the middle of the walls and under the roofs,
# open where there is a window or a door. Move a wall, a window or a door, and run this again. tests/house.gd looks through the openings,
# tests/occluder_views.gd compares the pictures with and without it.
const House=preload("res://tools/cottage.gd")
# The height of the windows and how much wider than the glass they are left open.
const OPEN=[1.,2.6]
const SPARE=.13
var points=PackedVector3Array()
var order=PackedInt32Array()

func sheet(a,b,c,d):
    var n=points.size()
    points.append_array([a,b,c,d])
    order.append_array([n,n+1,n+2,n,n+2,n+3])

# A wall from a to b, x and z, between two heights.
func wall(a,b,low,high):
    sheet(Vector3(a.x,low,a.y),Vector3(b.x,low,b.y),Vector3(b.x,high,b.y),Vector3(a.x,high,a.y))

# An outer wall of the house, along x or z, with the windows that are in it.
func pierced(a,b,high):
    var along=(b-a).normalized()
    var at=0.
    wall(a,b,0.,OPEN[0])
    wall(a,b,OPEN[1],high)
    var windows=House.WINDOWS.map(func(w):return Vector2(w[0].x,w[0].z)-a).filter(func(p):return absf(p.cross(along))<.2).map(func(p):return p.dot(along))
    windows.sort()
    for w in windows:
        wall(a+along*at,a+along*(w-House.GLASS[0]-SPARE),OPEN[0],OPEN[1])
        at=w+House.GLASS[0]+SPARE
    wall(a+along*at,b,OPEN[0],OPEN[1])

# Both sides of a roof along x: the middle, half of the width, the heights of the eaves and of the ridge.
func roof(z,half,low,high):
    for s in [-half,half]:sheet(Vector3(2.,low,z+s),Vector3(13.,low,z+s),Vector3(13.,high,z),Vector3(2.,high,z))

func _initialize():
    # The barn: long walls up to the windows, and piers beside the gates.
    for z in [-9.,-2.5]:wall(Vector2(2.55,z),Vector2(12.45,z),0.,2.3)
    for x in [2.5,12.5]:
        wall(Vector2(x,-9.),Vector2(x,-7.1),0.,3.3)
        wall(Vector2(x,-4.4),Vector2(x,-2.5),0.,3.3)
    roof(-5.75,3.7,3.5,6.3)
    # The house, with the front door in the west.
    for z in [7.5,12.5]:pierced(Vector2(2.55,z),Vector2(12.45,z),2.75)
    pierced(Vector2(12.5,7.55),Vector2(12.5,12.45),2.75)
    wall(Vector2(2.5,7.5),Vector2(2.5,9.),0.,2.75)
    wall(Vector2(2.5,10.3),Vector2(2.5,12.5),0.,2.75)
    roof(10.,2.95,2.9,5.4)
    # Inside: the wall between the girl and the kitchen up to her door, and the long one.
    wall(Vector2(6.55,7.58),Vector2(6.55,9.05),.1,3.2)
    wall(Vector2(6.55,10.1),Vector2(12.4,10.1),.1,3.2)
    var o=ArrayOccluder3D.new()
    o.set_arrays(points,order)
    quit(ResourceSaver.save(o,"res://meshes/walls.occ"))
