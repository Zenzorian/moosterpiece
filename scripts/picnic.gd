extends Node3D
# What lies on the bench under the apple tree: the mug, the basket of apples and the book. The player looks at a thing and the key R takes
# it: a sip, a few bites or a look into the book, then it goes back. tools/yard.gd made them one piece with the bench, so they are cut out
# of it while the farm loads. The mug there was put together of short rods, tools/mug.gd makes a smooth one for its place.
const Painter=preload("res://scripts/painter.gd")
# Where they are, in the frame of the bench: boxes round the whole things.
const MUG=AABB(Vector3(.16,.4507,.025),Vector3(.18,.13,.12))
const BOOK=AABB(Vector3(.32,.4507,-.14),Vector3(.33,.07,.28))
const BASKET=AABB(Vector3(-.58,.57,-.11),Vector3(.36,.22,.34))
# An apple is thicker than anything else there, and only its stem and its leaf have so few points.
const APPLE=.06
const STEM=24
const HANDLE=.05
# How far the eyes may be from a thing, and how far aside the look: radians past its own size in metres. The nearest to the look for its size wins.
const NEAR=1.75
const ASIDE=.07
const WIDE={mug=.07,apple=.17,book=.11}
const HINTS={mug="R   Отпить из кружки",apple="R   Взять яблоко",book="R   Открыть книгу"}
# Before the face, from the eyes of a player who looks straight ahead: the lips, the place to look at a thing, and that of the book.
const LIPS=Vector3(0.,-.085,-.075)
const LOOK=Vector3(.03,-.14,-.34)
const READ=Vector3(0.,-.17,-.36)
# How far the mug tips, and how far the book lies back and its cover opens.
const TIP=.75
const BACK=.75
const OPEN=2.95
# How the right hand holds the open book by the edge of its pages and the left one its cover: the fingers behind, the thumb on the page. The wrist
# in the frame of a slab whose back is at y=0 and whose edge is at z=.09, its turn, the bends of the fingers, of the thumb on the page and beside
# the edge, where nothing that swings past hits it, and the turn of the thumb about itself. Found by a search for the least skin in the paper.
const PAGES=[Vector3(-.08,-.018,.123),Vector3(.003,-.756,-2.909),[.4,3.6,1.1,5.5,1.6,3.2,6.2,7.4,5.2,11.2,7.8,6.5],[36.7,17.1,6.4],[60.,48.,46.]]
const COVER=[Vector3(-.079,-.022,.136),Vector3(.001,-.534,-2.959),[5.4,1.9,2.9,5.7,7.2,4.5,7.6,9.3,6.2,15.6,5.3,4.3],[15.,16.9,17.7],[22.5,47.3,46.2]]
# The slab of the pages in the book, that of the cover in its own frame: there it is seen from the other side.
const SLABS=[Transform3D(Basis.IDENTITY,Vector3(0.,-.006,0.)),Transform3D(Basis(Vector3.RIGHT,Vector3.DOWN,Vector3.BACK),Vector3(0.,.011,.09))]
# The left hand lifts the cover so far, from there it falls shut. And how far a hand comes from beside the book.
const LIFT=.45
const BESIDE=.16
# How far the edge of the lying book comes up before the fingers go under it.
const TILT=.36
const BACK_EDGE=Vector3(0.,-.006,-.09)
# Where the mug and the book lie now: with room for the hand in front of the book and for the book on its way up past the arm of the bench, the
# mug beside that hand. tests/book.gd measures it.
const MUG_AT=Vector3(.19,.451,.145)
const BOOK_AT=Vector3(.33,.46,-.045)
const SLANT=.1
const OVER=.5
const NEARER=-.11
# A bite: how wide, and where the next one is, in turns of the apple.
const BITE=.62
const BITES=[0.,-.95,.9]
const FLESH=Color("ffe694")

@onready var game=get_parent()
@onready var player=game.player
@onready var hands=game.milking.hands
var mug
var book
# The cover on its hinge.
var cover=Node3D.new()
# In the order she takes them, and how many of them are eaten today.
var apples=[]
var eaten=0
var day=0
# The thing in the hands, where it lay and where it goes, and how far it is on the way, 0..1.
var held
var lay=Transform3D.IDENTITY
var goal
var way=0.

func _ready():
    var bench=player.bench
    mug=thing(pieces(bench,MUG),Vector3(.275,.451,.083),bench)
    mug.mesh=preload("res://meshes/mug.res")
    var parts=pieces(bench,BOOK)
    # The lower board, the pages, the upper board and the band on it, from below.
    parts.sort_custom(func(a,b):return middle(a).y<middle(b).y)
    book=thing(parts.slice(0,2),Vector3(.485,.46,0.),bench,Basis(Vector3.UP,.31))
    book.add_child(cover)
    cover.position=Vector3(0.,.041,-.09)
    var lid=thing(parts.slice(2),Vector3(.485,.46,0.),bench,Basis(Vector3.UP,.31))
    lid.reparent(cover)
    mug.global_transform=bench.global_transform*Transform3D(Basis.IDENTITY,MUG_AT)
    book.global_transform=bench.global_transform*Transform3D(Basis(Vector3.UP,SLANT),BOOK_AT)
    for side in [[book,Vector3(0.,.0402,.002),0.],[cover,Vector3(0.,-.0035,.092),PI]]:side[0].add_child(page(side[1],side[2]))
    var basket=game.get_node("Courtyard/Windfalls")
    var found=pieces(basket,BASKET,func(size,n):return size[size.min_axis_index()]>=APPLE or n<=STEM)
    var fruit=found.filter(func(p):return p[0].size()>STEM).map(func(p):return [p])
    # The stem begins over the middle of its apple, the leaf where the stem ends.
    for p in found:
        if p[0].size()>STEM:continue
        var off=func(a):
            var top=middle(a[0])+Vector3.UP*bulk(a[0])*1.6
            return Array(p[0]).map(func(v):return v.distance_to(top)).min()
        fruit.reduce(func(a,b):return a if off.call(a)<off.call(b) else b).append(p)
    for p in fruit:
        apples.append(thing(p,middle(p[0]),basket))
        apples[-1].set_meta("size",bulk(p[0]))
    # Those under the handle last, it is in the way of the hand. The others from the front.
    var turn=func(a):
        var z=basket.to_local(a.global_position).z
        return z-(1. if absf(z-BASKET.get_center().z)<HANDLE else 0.)
    apples.sort_custom(func(a,b):return turn.call(a)>turn.call(b))
    day=game.day

# The full basket of the next morning.
func _process(_dt):
    if game.day==day:return
    day=game.day
    eaten=0
    for a in apples:a.show()

func bounds_of(faces):
    var box=AABB(faces[0][0],Vector3.ZERO)
    for v in faces[0]:box=box.expand(v)
    return box

func middle(faces):
    return bounds_of(faces).get_center()

# Half the height.
func bulk(faces):
    return bounds_of(faces).size.y*.5

# Take the connected pieces that lie in a box out of a mesh: for each its points, normals and colours, three for a face. fits
# chooses by the size and the number of points.
func pieces(node,box,fits=null):
    var a=node.mesh.surface_get_arrays(0)
    var v=a[Mesh.ARRAY_VERTEX]
    var index=a[Mesh.ARRAY_INDEX]
    # Points at the same place belong together, whatever their normals.
    var at={}
    var root_=PackedInt32Array()
    root_.resize(v.size())
    var near=box.grow(.3)
    for i in v.size():
        root_[i]=i
        if near.has_point(v[i]):root_[i]=at.get_or_add(Vector3i((v[i]*4000.).round()),i)
    var find=func(i):
        while root_[i]!=i:i=root_[i]
        return i
    for t in range(0,index.size(),3):
        for k in 2:
            var p=find.call(index[t+k])
            var q=find.call(index[t+k+1])
            root_[maxi(p,q)]=mini(p,q)
    var bounds={}
    var many={}
    for i in index:
        var r=find.call(i)
        many[r]=many.get(r,0)+1
        bounds[r]=bounds[r].expand(v[i]) if bounds.has(r) else AABB(v[i],Vector3.ZERO)
    var out={}
    for r in bounds:if box.encloses(bounds[r]) and (not fits or fits.call(bounds[r].size,many[r])):out[r]=[PackedVector3Array(),PackedVector3Array(),PackedColorArray()]
    var rest=PackedInt32Array()
    for i in index:
        var r=find.call(i)
        if not out.has(r):
            rest.append(i)
            continue
        for k in 3:out[r][k].append(a[[Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR][k]][i])
    a[Mesh.ARRAY_INDEX]=rest
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    node.mesh=mesh
    return out.values()

# A node of its own from some pieces, in the place they have in the mesh of another one.
func thing(list,at,from,turn=Basis.IDENTITY):
    var n=MeshInstance3D.new()
    var into=Transform3D(turn,at).affine_inverse()
    var all=[PackedVector3Array(),PackedVector3Array(),PackedColorArray()]
    for p in list:
        for i in p[0].size():
            all[0].append(into*p[0][i])
            all[1].append(into.basis*p[1][i])
        all[2].append_array(p[2])
    n.mesh=mesh_of(all)
    # The strokes go with the thing.
    n.material_override=preload("res://shaders/truck.tres")
    add_child(n)
    n.global_transform=from.global_transform*Transform3D(turn,at)
    return n

func mesh_of(all):
    var a=[]
    a.resize(Mesh.ARRAY_MAX)
    a[Mesh.ARRAY_VERTEX]=all[0]
    a[Mesh.ARRAY_NORMAL]=all[1]
    a[Mesh.ARRAY_COLOR]=all[2]
    var uv=PackedVector2Array()
    uv.resize(all[0].size())
    a[Mesh.ARRAY_TEX_UV2]=uv
    var mesh=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    return mesh

# A page with lines nobody can read.
func page(at,turn):
    var n=MeshInstance3D.new()
    n.mesh=QuadMesh.new()
    n.mesh.size=Vector2(.16,.232)
    var img=Image.create_empty(160,232,true,Image.FORMAT_RGB8)
    img.fill(Color("fff3d6"))
    var dice=RandomNumberGenerator.new()
    dice.seed=7+int(turn)
    for y in range(24,206,9):
        var x=18+(12 if dice.randf()<.2 else 0)
        var end=142 if dice.randf()>.2 else 90
        while x<end:
            var long=dice.randi_range(5,17)
            img.fill_rect(Rect2i(x,y,mini(long,end-x),2),Color("8d8071"))
            x+=long+4
    img.generate_mipmaps()
    n.material_override=Painter.finish_of(Color.WHITE)
    n.material_override.set_shader_parameter("picture",ImageTexture.create_from_image(img))
    # The head of the page is at one end of the book, its left edge at the spine or, on the cover, its right one.
    n.transform=Transform3D(Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)*Basis(Vector3.UP,turn),at)
    return n

# What she looks at, or "". With use she takes it.
func offer(use):
    if not (player.resting or player.can_rest()):return ""
    var eyes=player.eyes.global_transform
    var best=""
    var least=1.
    var things={mug=mug,book=book}
    if eaten<apples.size():things.apple=apples[eaten]
    for k in things:
        var off=things[k].global_position+Vector3.UP*.04-eyes.origin
        var past=(-eyes.basis.z).angle_to(off)/(ASIDE+WIDE[k]/off.length())
        if off.length()<NEAR and past<least:
            least=past
            best=k
    if not best:return ""
    if use:{mug=sip,apple=bite,book=read}[best].call()
    return HINTS[best]

# A frame from the way out of a thing under the palm and the way the fingers point.
func frame(out,along):
    along=along.slide(out).normalized()
    return Basis(out.cross(along),out,along)

# Before her face, whatever she looks at.
func face(at):
    return player.global_transform*Transform3D(Basis.IDENTITY,player.eyes.position+at)

# Every frame of a beat: the thing is on its way between the bench and where it goes.
func carry(share):
    way=share
    held.global_transform=lay.interpolate_with(goal.call(),smoothstep(0.,1.,way)).translated(Vector3.UP*.06*sin(PI*way))

# Where she stands to take it. On the bench she stays.
func place(at):
    return player.global_position if player.resting else game.moves.by(at,.56)

func begin(n,to):
    held=n
    lay=n.global_transform
    way=0.
    goal=to

# The beats that take a thing: reach for it, and bring it where goal says while she looks there.
func fetch(at,reach,grip,look):
    return [{time=.6,stand=place(at),face=at,reach=reach,grip=grip},
        {time=.85,face=look,grip=grip,each=carry}]

# Straight ahead of where she will stand or of the bench, so high over the eyes.
func ahead(at,high):
    var from=place(at)
    return from+(Vector3.FORWARD.rotated(Vector3.UP,player.facing) if player.resting else (at-from).slide(Vector3.UP).normalized())*2.+Vector3.UP*(player.eyes.position.y+high)

func back(at,reach,grip):
    return [{time=.8,face=at,reach=reach,grip=grip,each=func(u):carry(1.-u)},
        {time=.5,back=true,free=true}]

func sip():
    var at=mug.global_position+Vector3.UP*.06
    var right=(at-place(at)).slide(Vector3.UP).normalized().cross(Vector3.UP)
    var tip=[0.]
    # The palm is on her side of it, the handle stays on the other one.
    var rest=mug.global_basis
    # The hand comes down to it from above, over the book.
    var above=[0.]
    var hold=[null,func(h):
        var b=mug.global_basis*rest.inverse()
        hands.palm(h,mug.to_global(Vector3.UP*(.055+above[0]))+b*right*.05,b*right,b*Vector3.UP.cross(right),34.)]
    begin(mug,func():
        var turn=Basis(Vector3.RIGHT,TIP*tip[0])
        var at_=face(LIPS+Vector3(0.,-.045,-.05)*(1.-tip[0]))
        var b=at_.basis*turn*Basis(right,Vector3.UP,right.cross(Vector3.UP)).inverse()*rest
        # The near rim stays at the lips.
        return Transform3D(b,at_.origin-at_.basis*turn*Vector3(0.,.117,.05)))
    var reach=[null,at]
    var beats=fetch(at,reach,hold,ahead(at,-.9))
    beats[0].each=func(u):above[0]=.13*(1.-smoothstep(.55,1.,u))
    beats.append({time=.45,face=ahead(at,-.1),grip=hold,each=func(u):
        tip[0]=smoothstep(0.,1.,u)
        carry(1.),end=func():game.sound.play("Slosh",player.eyes.global_position,-9.)})
    beats.append({time=1.1,grip=hold,each=func(u):
        tip[0]=1.+.07*sin(TAU*2.*u)
        carry(1.)})
    beats.append({time=.5,face=ahead(at,-.9),grip=hold,each=func(u):
        tip[0]=1.-smoothstep(0.,1.,u)
        carry(1.)})
    var end=back(at,reach,hold)
    end[0].end=func():game.sound.play("CupOn",at,-9.)
    game.moves.play(beats+end)

func bite():
    var n=apples[eaten]
    var at=n.global_position
    var ahead_=(at-place(at)).slide(Vector3.UP).normalized()
    var size=n.get_meta("size")
    var whole=n.mesh
    var rest=n.global_basis
    var own=frame(Vector3.UP,ahead_)
    # How near it is to the mouth, and how far it is turned in the hand.
    var near=[0.,0.]
    var pose=func():return player.global_basis*frame(Vector3(.42,-.12,-.9).normalized(),Vector3(-.75,.66,0.))*Basis(Vector3.UP,near[1])
    var hold=[null,func(h):
        var b=n.global_basis*rest.inverse()*own*Basis(Vector3.UP,near[1]*way).inverse()
        hands.palm(h,n.global_position+b.y*size*.9,b.y,b.z,26.)]
    begin(n,func():return Transform3D(pose.call()*own.inverse()*rest,face(LOOK.lerp(LIPS+Vector3(0.,-.01,-size*.75),near[0])).origin))
    var beats=fetch(at,[null,at],hold,ahead(at,-.75))
    beats[0].end=func():game.sound.play("Pat",at,-14.)
    for i in BITES.size():
        beats.append({time=.42,grip=hold,each=func(u):
            near[0]=smoothstep(0.,1.,u)
            near[1]=lerpf(BITES[maxi(i-1,0)],BITES[i],near[0])
            carry(1.),end=func():
                n.mesh=bitten(n.mesh,n.global_transform.affine_inverse()*face(LIPS).origin,size,i==0)
                game.sound.play("Graze",player.eyes.global_position)})
        beats.append({time=.7 if i<BITES.size()-1 else .45,grip=hold,each=func(u):
            near[0]=1.-smoothstep(0.,.7,u)
            carry(1.)})
    # What is left of it goes away under the view.
    beats.append({time=.6,back=true,grip=hold,each=func(u):
        carry(1.)
        n.global_position+=player.global_basis*Vector3(.2,-.36,.2)*u*u,end=func():
            n.hide()
            n.mesh=whole
            n.global_transform=lay
            eaten+=1})
    beats.append({time=.4,free=true})
    game.moves.play(beats)

# The mesh of an apple with a bite out of it, at the side of a point: what is in reach of the teeth goes in to where they met.
func bitten(mesh,to,size,first):
    var a=mesh.surface_get_arrays(0)
    var all=[a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_NORMAL],a[Mesh.ARRAY_COLOR]]
    # It has too few faces for that.
    if first:for k in 2:all=finer(all)
    var out=to.normalized()
    var c=out*size*1.02
    var wide=size*BITE
    for i in all[0].size():
        var off=all[0][i]-c
        if off.length()>wide or off.dot(out)<-wide*.9:continue
        var high=off.dot(out)
        var aside=off-out*high
        all[0][i]=c+aside-out*sqrt(maxf(0.,wide*wide-aside.length_squared()))*.8
        all[1][i]=(c-all[0][i]).normalized()
        # The peel shows in a thin line at the edge.
        all[2][i]=FLESH if aside.length()<wide*.93 else all[2][i].lerp(FLESH,.4)
    return mesh_of(all)

func finer(all):
    var out=[PackedVector3Array(),PackedVector3Array(),PackedColorArray()]
    for t in range(0,all[0].size(),3):
        for k in 3:
            var p=[all[k][t],all[k][t+1],all[k][t+2]]
            var m=[0,1,2].map(func(i):return p[i].lerp(p[(i+1)%3],.5))
            for v in [p[0],m[0],m[2],m[0],p[1],m[1],m[2],m[1],p[2],m[0],m[1],m[2]]:out[k].append(v)
    return out

# A hand at the edge of a slab: thumb 0..1 from beside it to on the page, away from it by some metres.
func clasp(h,slab,grip,thumb,away):
    var at=Transform3D(Basis.from_euler(grip[1]),grip[0]+Vector3.BACK*away)
    var bends=grip[2]+range(3).map(func(k):return lerpf(grip[4][k],grip[3][k],thumb))
    hands.put(h,slab*at,bends)

# The right hand takes the book by its edge and keeps it. Its thumb throws the cover open, it falls on the fingers of the left hand, then both
# thumbs lie on the pages. The left hand lifts the cover again, and it falls shut. No skin goes through the book: tests/book.gd.
func read():
    var at=book.global_position+Vector3.UP*.04
    var open=[0.]
    # By hand: how far it is from its edge, 0..1, and how far its thumb is on the page. And how far the cover is open that the left hand holds.
    var off=[1.,1.]
    var thumb=[0.,0.]
    var hinge=[1.]
    var left=func(h):clasp(h,goal.call()*Transform3D(Basis(Vector3.RIGHT,-OPEN*hinge[0]),cover.position)*SLABS[1],COVER,thumb[0],off[0]*BESIDE)
    var right=func(h):clasp(h,(lay if way==0. else book.global_transform)*SLABS[0],PAGES,thumb[1],off[1]*BESIDE)
    begin(book,func():return face(READ+Vector3(.08*smoothstep(0.,1.,open[0]),0.,0.))*Transform3D(Basis(Vector3.RIGHT,PI*.5-BACK)*Basis(Vector3.RIGHT,Vector3.UP,Vector3.BACK)*Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3.ZERO))
    # It lies with its edge up when the hand comes and goes.
    var flat=lay
    lay*=Transform3D(Basis(Vector3.RIGHT,-TILT),BACK_EDGE).translated_local(-BACK_EDGE)
    var prop=func(share):book.global_transform=flat.interpolate_with(lay,smoothstep(0.,1.,share))
    var turn=func(share):
        open[0]=share
        cover.rotation=Vector3(-OPEN*share,0.,0.)
        carry(1.)
    var both=[left,right]
    # She leans less than the arms would like: right over the book she would not see her hand take it.
    var reach=[null,at+player.bench.global_basis.x*NEARER]
    var beats=fetch(at,reach,both,ahead(at,-1.))
    # Beside the book first, then along the bench to it. The left hand waits where the cover will be.
    beats.insert(1,{time=.6,reach=reach,grip=both,each=func(u):
        prop.call(u/.5)
        off[1]=1.-smoothstep(.35,1.,u),end=func():game.sound.play("Cloth",at,-6.)})
    beats.append({time=.45,grip=both,each=func(u):
        off[0]=1.-smoothstep(.5,1.,u)
        carry(1.)})
    beats.append({time=.9,grip=both,each=func(u):
        turn.call(smoothstep(0.,1.,u))
        thumb[1]=smoothstep(.45,1.,u),end=func():game.sound.cue("Slip")})
    beats.append({time=.3,grip=both,each=func(u):
        thumb[0]=smoothstep(0.,1.,u)
        carry(1.)})
    beats.append({time=2.6,grip=both,each=func(_u):carry(1.)})
    beats.append({time=.3,grip=both,each=func(u):
        for i in 2:thumb[i]=1.-smoothstep(0.,1.,u)
        carry(1.)})
    beats.append({time=.6,grip=both,each=func(u):
        turn.call(1.-LIFT*u*u)
        hinge[0]=open[0]})
    beats.append({time=.4,grip=both,each=func(u):
        turn.call((1.-LIFT)*(1.-u)*(1.+.3*u))
        hinge[0]=lerpf(1.-LIFT,1.,smoothstep(0.,1.,u))
        off[0]=smoothstep(0.,1.,u)})
    var end=back(at,reach,both)
    end.insert(1,{time=.45,reach=reach,grip=both,each=func(u):
        off[1]=smoothstep(0.,.7,u)
        # Out over the back of the bench, or it would graze the arm when it floats back.
        off[0]=1.+OVER*smoothstep(0.,1.,u)
        prop.call((1.-u)/.35),end=func():game.sound.play("StoolPut",at,-14.)})
    game.moves.play(beats+end)
