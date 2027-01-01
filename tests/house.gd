extends "res://tests/check.gd"
# The house: the player gets into every open room and to every thing in it, nowhere is a place she cannot leave, the fourth room is shut.
const FLOOR=.1
# The way in, then through the rooms and back to the porch.
const WAY=[[3.2,9.65],[4.24,8.55],[5.9,8.4],[5.9,9.51],[7.2,9.4],[7.05,8.55],[7.05,9.1],[8.2,9.1],[8.2,8.55],[9.2,8.6],[9.9,8.8],[10.7,8.8],[7.2,9.5],[5.9,9.51],[4.59,9.8],[4.59,11.2],[3.72,11.3],
    [3.75,12.],[4.59,11.2],[4.59,9.8],[5.9,9.8],[7.,10.55],[7.3,11.6],[6.7,11.75],[7.3,10.6],[8.1,10.55],[7.,10.45],[4.5,9.65],[.9,9.65]]
var body=PhysicsShapeQueryParameters3D.new()

func fits(at):
    body.transform=Transform3D(Basis.IDENTITY,Vector3(at.x,FLOOR+.035+.875,at.y))
    return farm.get_world_3d().direct_space_state.intersect_shape(body,1).is_empty()

func check_all():
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    player=farm.get_node("Player")
    herd=farm.get_node("Herd")
    player.set_physics_process(false)
    herd.set_process(false)
    farm.set_process(false)
    await physics_frame
    await place(Vector3(.9,.35,9.65))
    for p in WAY:await walk(p[0],p[1])
    # Every free place of the rooms hangs together with the entrance.
    body.shape=player.get_node("Capsule").shape
    body.exclude=[player.get_rid()]
    var cells={}
    for i in 98:for j in 48:
        var p=Vector2(2.6+i*.1,7.6+j*.1)
        if fits(p):cells[Vector2i(i,j)]=p
    var reached={}
    var next=[Vector2i(8,20)]
    check(cells.has(next[0]),"The entrance is free")
    while next:
        var c=next.pop_back()
        if reached.has(c) or not cells.has(c):continue
        reached[c]=true
        for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:next.append(c+d)
    # The room of the parents is an empty box behind its door, no way leads there.
    var shut=Rect2(8.56,10.16,3.86,2.26)
    var pockets=0
    for c in cells:
        if shut.has_point(cells[c]):check(not reached.has(c),"The shut room is open at %s"%cells[c])
        else:pockets+=int(not reached.has(c))
    # Behind the easel there is a corner of two hand spans, more would be a part of a room cut off.
    check(pockets<25,"%d free cells out of reach"%pockets)
    print("Free cells of 10 cm: ",reached.size())
    # Push against everything from many places and come back: nothing holds her.
    var spots=reached.keys().filter(func(c):return c.x%9==0 and c.y%6==0)
    for c in spots:
        var from=cells[c]
        for k in 8:
            await place(Vector3(from.x,FLOOR+.02,from.y))
            var way=Vector3.RIGHT.rotated(Vector3.UP,k*TAU/8.)
            for i in 30:
                player.travel(way*2.65,1./60.)
                await physics_frame
            var stop=player.position
            for i in 6:
                player.travel(-way*2.65,1./60.)
                await physics_frame
            check(player.position.distance_to(stop)>.15 and absf(player.position.y-FLOOR)<.4,"Held at %s, pushed %s from %s"%[stop,way,from])
    print("Pushed from ",spots.size()," places")
    see_through()
    print("Failures: ",failures.size())
    quit(mini(failures.size(),1))

# The sheets of tools/occluder.gd must leave every opening free: what they cover is not drawn.
func see_through():
    var sheets=farm.get_node("Walls").occluder
    var lines=[]
    for w in preload("res://tools/cottage.gd").WINDOWS:
        for side in [-.6,.6]:for y in [1.1,2.48]:
            var p=w[0]+w[1].cross(Vector3.UP)*side+Vector3.UP*y
            lines.append([p-w[1]*.5,p+w[1]*.6])
    for i in WAY.size()-1:lines.append([Vector3(WAY[i][0],1.7,WAY[i][1]),Vector3(WAY[i+1][0],1.7,WAY[i+1][1])])
    # The windows of the barn, and its gates from end to end.
    for x in [3.6,7.5,11.4]:for y in [2.45,3.1]:lines.append([Vector3(x,y,-9.6),Vector3(x,y,-1.9)])
    for z in [-6.9,-4.6]:for y in [.1,2.9]:lines.append([Vector3(0.,y,z),Vector3(15.,y,z)])
    for l in lines:
        for i in range(0,sheets.indices.size(),3):
            var t=range(i,i+3).map(func(k):return sheets.vertices[sheets.indices[k]])
            check(Geometry3D.segment_intersects_triangle(l[0],l[1],t[0],t[1],t[2])==null,"A sheet of the occluder is before the view %s"%[l])
