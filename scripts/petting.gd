extends RefCounted
# Petting: any cow in reach that the player looks at, on the meadow, on her way, on the deck or in a stall, and both cats, see fur() and
# cat.gd. The side the player comes from decides what the hand does and how a cow answers. She stops for it, see herd.pet(), the hand lies on her live skin, bones and all.

# The cows by number, in the case in which the hint names them: flowers and a few usual names, most of them fit the coat, see PLAIN in
# herd.gd. To swap one, change it here and in language/*.po. Nobody may be called «Зорька», the story may need that name.
const NAMES=["Рябину","Ночку","Гвоздику","Мимозу","Ромашку","Розу","Бурёнку","Мальву","Примулу","Незабудку",
    "Вербу","Астру","Календулу","Звёздочку","Лилию","Фиалку","Ласточку","Магнолию","Камелию","Марту"]
# How near the skin has to be, how far to the side of the look, and how high above the feet a hand still gets.
const NEAR=1.25
const AHEAD=.85
const HIGH=1.85
# Beside the stool the key sits down, unless the player looks past it by this angle.
const ASIDE=.6
# Where the player stands before the skin: nobody shuffles about who is near enough already.
const STAND=[.58,.74]
# A hand may be so much too short: it has no arm, and she comes nearer herself.
const SHORT=.1
# How near a cat has to be: it may still make a step, and the player another one.
const CAT=1.5
# How far the hand is off the skin on its way back to the start of a stroke.
const LIFT=.07
# Bent fingers would go into the skin, the palm rises with them: degrees and metres.
const CLAW=[18.,.022]
# On a cat: how much the hand leans on the fingers, metres it goes into the fur, degrees more in every joint, and where on the hand the fur is.
const HUG=[.24,-.004,9.,.1]
# By side, in the cow's frame on her left, she looks along +X:
#   path   the ends of a stroke within her body, along from the skin is looked for
#          (off the middle plane, a ray along that slips through the seam between her halves)
#   drop   how much lower the path may go for a player who stands below her
#   slide  the path goes with the player along her body, between these X
#   look   where the player looks, from the middle of the path
#   times  strokes and their seconds, rub: the fingers scratch to and fro instead
#   comes  metres she brings the place nearer to the hand by it
#   pose   her answer in degrees: turn and roll of the head to the player, neck and head up, tail to the player
const SIDES={
    "face":{hint="Почесать %s",path=[Vector3(1.24,1.42,.012),Vector3(1.38,1.28,.012)],from=Vector3(1.,.9,0.),look=Vector3(0.,-.03,0.),
        times=[4,.6],rub=true,pose={turn=0.,roll=0.,neck=-3.,head=-9.,tail=0.}},
    "cheek":{hint="Почесать %s",path=[Vector3(1.33,1.24,0.),Vector3(1.22,1.17,0.)],from=Vector3(0.,.1,1.),look=Vector3(.06,.06,0.),
        times=[4,.6],rub=true,comes=.18,pose={turn=20.,roll=8.,neck=-3.,head=-3.,tail=0.}},
    "neck":{hint="Погладить %s",path=[Vector3(.77,1.25,0.),Vector3(.50,1.05,0.)],from=Vector3(0.,.25,1.),drop=.25,look=Vector3(.05,.08,0.),
        times=[3,1.],pose={turn=-6.,roll=-5.,neck=7.,head=10.,tail=0.}},
    "side":{hint="Погладить %s",path=[Vector3(.2,1.2,0.),Vector3(-.2,1.17,0.)],from=Vector3(0.,.35,1.),drop=.3,slide=[-.45,.3],look=Vector3(.3,.1,0.),
        times=[3,1.1],pose={turn=34.,roll=0.,neck=0.,head=-2.,tail=0.}},
    "rump":{hint="Почесать %s",path=[Vector3(-.62,1.4,0.),Vector3(-.76,1.38,0.)],from=Vector3(0.,.5,1.),drop=.4,look=Vector3(0.,-.03,0.),
        times=[5,.5],rub=true,pose={turn=14.,roll=0.,neck=5.,head=4.,tail=-24.}}}
# Points of the skin along a stroke.
const STEPS=9

var game
var player
var herd

func _init(farm):
    game=farm
    player=farm.player
    herd=farm.herd

# Which side of her a place in her frame is on.
func side(p):
    if p.x>1.05:return "face" if absf(p.z)<.9*(p.x-1.05) else "cheek"
    return "neck" if p.x>.58 else "side" if p.x>-.85 else "rump"

# The skin under a point of a path, or {}.
func skin(p,from):
    return game.milking.body.intersect_ray(p+from,-from.normalized())

# The path for a player at a place, in the cow's frame: its ends, the way out of her and the mirror.
func path(cow,key):
    var k=SIDES[key]
    var p=cow.to_local(player.global_position)
    var mirror=Vector3(1.,1.,-1. if p.z<0. else 1.)
    var off=Vector3.ZERO
    if k.has("slide"):off.x=clampf(p.x,k.slide[0],k.slide[1])
    if k.has("drop"):off.y=-clampf(k.path[0].y-cow.to_local(player.global_position+Vector3.UP*1.2).y,0.,k.drop)
    return {ends=[k.path[0]+off,k.path[1]+off],from=k.from*mirror,mirror=mirror.z}

# The cow the player can pet now: her number, the side of her and the path on it, or {}.
func find():
    if player.seated or player.resting or not player.enabled or game.scene or game.moves.busy() or player.can_rest():return {}
    var best={}
    # The nearest one, or rather the one ahead: a radian aside counts as a metre.
    var least=INF
    var ahead=-player.global_basis.z
    if player.can_sit() and ahead.angle_to((player.seat.global_position-player.global_position).slide(Vector3.UP))<ASIDE:return {}
    for j in herd.get_child_count():
        var cow=herd.get_child(j)
        if cow.global_position.distance_to(player.global_position)>3.2:continue
        var key=side(cow.to_local(player.global_position))
        var way=path(cow,key)
        var hit=skin((way.ends[0]+way.ends[1])*.5,way.from)
        if not hit:continue
        var at=cow.to_global(hit.position)
        var off=at-player.global_position
        var high=off.y
        off.y=0.
        var turn=ahead.angle_to(off) if off.length()>.3 else 0.
        var score=off.length()+turn
        if score>least or off.length()>NEAR or high>HIGH or turn>AHEAD:continue
        # Not through a wall.
        game.sight.global_position=player.eyes.global_position
        game.sight.target_position=game.sight.to_local(at)
        game.sight.force_raycast_update()
        if game.sight.is_colliding():continue
        reach(at,stand(at,cow.global_basis*way.from,key))
        if player.short>SHORT+SIDES[key].get("comes",0.):continue
        least=score
        best={j=j,key=key,way=way,score=score}
    # A cat, with both hands free: she kneels down to it, and a pail would go into the ground.
    for c in game.cats if not game.carried else []:
        if not c.visible or not c.clip in c.CALM or c.gulp>=0.:continue
        var off=c.global_position+Vector3.UP*.2-player.global_position
        var high=off.y
        off.y=0.
        var score=off.length()+ahead.angle_to(off)
        if score>least or off.length()>CAT or absf(high-.2)>.35 or ahead.angle_to(off)>AHEAD:continue
        game.sight.global_position=player.eyes.global_position
        game.sight.target_position=game.sight.to_local(c.global_position+Vector3.UP*.2)
        game.sight.force_raycast_update()
        if game.sight.is_colliding():continue
        least=score
        best={cat=c,score=score}
    return best

# Where the player stands to reach a point of the skin, with the way out of her there.
func stand(at,out,key):
    out=out.slide(Vector3.UP).normalized()
    var off=(player.global_position-at).slide(Vector3.UP)
    # A player inside of her comes out on that side.
    if off.normalized().dot(out)<.3 and key!="rump":off=out*maxf(off.length(),STAND[0])
    var to=at+off.normalized()*clampf(off.length(),STAND[0],STAND[1])
    to.y=player.global_position.y
    # The edge of the deck or a rail can be in the way.
    var stop=KinematicCollision3D.new()
    if player.test_move(player.global_transform.translated(Vector3.UP*.05),to-player.global_position,stop):to=player.global_position+stop.get_travel()
    return to

# What the hands reach for in a beat of moves.gd. From a place it also tells player.short.
func reach(at,from=null):
    var points=[at,null] if game.carried else [null,at]
    if from!=null:player.bend(points,Transform3D(Basis(Vector3.UP,atan2(from.x-at.x,from.z-at.z)),from))
    return points

func hint():
    var found=find()
    if found.has("cat"):return found.cat.own.pet
    return "E   "+tr(SIDES[found.key].hint)%tr(NAMES[found.j]) if found else ""

# Pet the cow in reach. Returns whether there is one.
func begin():
    var found=find()
    if not found:return false
    if found.has("cat"):
        found.cat.pet()
        game.moves.play(wait(found.cat,0))
        return true
    var j=found.j
    var cow=herd.get_child(j)
    var pose=SIDES[found.key].pose.duplicate()
    for n in ["turn","roll","tail"]:pose[n]*=found.way.mirror
    # A cow on her way takes a last step, one that eats raises her head, any other turns it. The hand comes after that.
    var pause=.9 if herd.phase[j] in [herd.MEADOW,herd.STALL] else .5 if herd.walk[j]>0. or found.key in ["face","cheek","neck"] else 0.
    herd.pet(j,pose)
    if pause==0.:
        game.moves.play(strokes(found))
        return true
    var at=cow.to_global((found.way.ends[0]+found.way.ends[1])*.5)
    game.moves.play([{time=pause,face=at,end=func():game.moves.queue.append_array(strokes(found))}])
    return true

# Until the cat stands still, a stride and a step away.
func wait(c,n):
    return [{time=.3 if n==0 else .1,face=c.global_position+Vector3.UP*.2,end=func():game.moves.queue.append_array(wait(c,n+1) if n<40 and not c.still() else fur(c))}]

# From the head of a cat down its back, whichever way it lies: the highest points of its fur in the pose of now over a line.
func fur(c):
    var mesh=c.model.find_children("*","MeshInstance3D",true,false)[0]
    var a=mesh.mesh.surface_get_arrays(0)
    var skin_of=mesh.skin
    var binds=range(skin_of.get_bind_count()).map(func(i):return c.bones.find_bone(skin_of.get_bind_name(i)) if skin_of.get_bind_name(i) else skin_of.get_bind_bone(i))
    var to=range(binds.size()).map(func(i):return c.bones.global_transform*c.bones.get_bone_global_pose(binds[i])*skin_of.get_bind_pose(i))
    var bone=func(n):return c.bones.global_transform*c.bones.get_bone_global_pose(c.bones.find_bone(n)).origin
    var ends=[bone.call("Head" if c.level<3 else "Ribs"),bone.call("Hips")]
    # Every vertex goes with its strongest bone: near enough to find the top.
    var width=a[Mesh.ARRAY_BONES].size()/a[Mesh.ARRAY_VERTEX].size()
    var points=a[Mesh.ARRAY_VERTEX]
    var all={}
    var low=Vector2(minf(ends[0].x,ends[1].x),minf(ends[0].z,ends[1].z))-Vector2.ONE*.02
    var box=Rect2(low,Vector2(absf(ends[0].x-ends[1].x),absf(ends[0].z-ends[1].z))+Vector2.ONE*.04)
    for v in points.size():
        var q=to[c.strong[v]]*points[v]
        if box.has_point(Vector2(q.x,q.z)):all[v]=q
    var line=[]
    for i in STEPS:
        var p=ends[0].lerp(ends[1],i/(STEPS-1.))
        var top=-1
        for v in all:
            if Vector2(all[v].x-p.x,all[v].z-p.z).length_squared()<.0004 and (top<0 or all[v].y>all[top].y):top=v
        if top<0:continue
        var bones=[]
        for e in width:if a[Mesh.ARRAY_WEIGHTS][top*width+e]>0.:bones.append([binds[a[Mesh.ARRAY_BONES][top*width+e]],a[Mesh.ARRAY_WEIGHTS][top*width+e]])
        line.append({at=a[Mesh.ARRAY_VERTEX][top],out=a[Mesh.ARRAY_NORMAL][top],bones=bones,rig=c.bones})
    var at=middle(line)
    var place=stand(at,player.global_position-at,"")
    # From the front or from behind the far end is beyond the arm.
    while line.size()>2:
        var off=[0,-1].map(func(i):return carried(line[i])[0].distance_to(place+Vector3.UP*.8))
        reach(carried(line[0 if off[0]>off[1] else -1])[0],place)
        # The wrist stays that far behind.
        if player.short<=HUG[3]-.062:break
        line.remove_at(0 if off[0]>off[1] else line.size()-1)
        at=live(line,.5)[0]
        place=stand(at,player.global_position-at,"")
    return stroke(line,{times=[3,1.4],hug=true,down=.9,up=.9},place,live(line,.3)[0],c.release)

func strokes(found):
    var k=SIDES[found.key]
    var cow=herd.get_child(found.j)
    var way=found.way
    var line=[]
    for i in STEPS:
        var hit=skin(way.ends[0].lerp(way.ends[1],i/(STEPS-1.)),way.from)
        if hit:line.append(bind(hit,cow))
    var at=middle(line)
    return stroke(line,k,stand(at,cow.global_basis*way.from,found.key),at+cow.global_basis*k.look,func():
        herd.petted=-1
        game.sound.play("Fond",game.sound.head(found.j)))

# The palm is flat: it does not turn with every bump. Returns the middle of the line.
func middle(line):
    var mean=line.reduce(func(sum,p):return sum+p.out,Vector3.ZERO)/line.size()
    for p in line:p.out=(p.out+mean*1.5).normalized()
    return live(line,.5)[0]

# The beats of the hand along a line on the skin, from a place, and what is over with them.
func stroke(line,k,place,face,over):
    var hand=0 if game.carried else 1
    # Where the hand is on the path, 0..1, how far off the skin, and how far the fingers are bent.
    var now=[0.,0.,0.]
    # The stroke that is heard.
    var way_on=[-1]
    var hold=[null,null]
    hold[hand]=func(h):
        var spot=live(line,now[0])
        if k.has("hug"):return hug(h,line,spot,now[1])
        # The fingers point away from the shoulder and up.
        var along=(spot[0]-player.shoulder(h)).normalized()+Vector3.UP*.5
        game.milking.hands.palm(h,spot[0]+spot[1]*now[1],spot[1],along,now[2])
    # The far end of the path, the elbow bends for the near one.
    var ends=[live(line,0.)[0],live(line,1.)[0]]
    var points=reach(ends[int(ends[1].distance_to(place+Vector3.UP)>ends[0].distance_to(place+Vector3.UP))])
    var n=k.times[0]
    return [{time=k.get("down",.45),stand=place,face=face,reach=points,grip=hold,each=func(u):now[1]=.12*(1.-smoothstep(.4,1.,u)),end=func():game.sound.play("Pat",live(line,0.)[0],-9.)},
        {time=n*k.times[1],reach=points,grip=hold,each=func(u):
            var t=u*n
            var skin_at=live(line,now[0])[0]
            if k.has("rub"):
                game.sound.run("Scratch",skin_at)
                now[0]=.5-.5*cos(PI*t)
                var bent=.5-.5*cos(TAU*2.*t)
                now[1]=.006+CLAW[1]*bent
                now[2]=CLAW[0]*bent
                return
            # Two thirds of a stroke lie on the hair, then the hand comes back through the air. The last one ends there.
            if u<1. and int(t)>way_on[0]:
                way_on[0]=int(t)
                game.sound.play("Stroke",skin_at)
            var share=fposmod(t,1.) if u<1. else 1.
            if t>n-1.:share*=.66
            now[0]=smoothstep(0.,.66,share)-smoothstep(.66,1.,share)
            now[1]=LIFT*sin(PI*clampf((share-.66)/.34,0.,1.)),
        end=over},
        {time=k.get("up",.5),free=true}]

# The hand on something as small as a cat: the roots of the fingers lie on the spine, the wrist is a little higher and the fingers bend down
# over the fur. They point away from her and, if the cat lies across, along its back to the left, as her right arm comes.
func hug(h,line,spot,off):
    var away=(spot[0]-player.shoulder(h)).slide(Vector3.UP).normalized()
    var spine=(live(line,1.)[0]-live(line,0.)[0]).slide(Vector3.UP).normalized()
    var aside=-player.global_basis.x.dot(spine)
    var along=(away+spine*aside*1.2).normalized()
    # On the steep back of a sitting cat the wrist would hang below the palm, out of reach.
    var out=(spot[1]+Vector3.UP).normalized()
    out=(out+along.slide(out).normalized()*HUG[0]).normalized()
    game.milking.hands.palm(h,spot[0]+out*(off+HUG[1]),out,along,HUG[2],HUG[3])

# A point of the skin with the bones that carry it.
func bind(hit,cow):
    var a=game.milking.coat
    var v=a[Mesh.ARRAY_INDEX][hit.face_index*3]
    var bones=[]
    for i in 4:if a[Mesh.ARRAY_WEIGHTS][v*4+i]>0.:bones.append([a[Mesh.ARRAY_BONES][v*4+i],a[Mesh.ARRAY_WEIGHTS][v*4+i]])
    return {at=hit.position,out=hit.normal,bones=bones,rig=cow.get_node("Rig")}

# The place on the line and the way out of the skin there, as she stands now.
func live(line,u):
    var n=u*(line.size()-1)
    var a=carried(line[int(n)])
    var b=carried(line[mini(int(n)+1,line.size()-1)])
    return [a[0].lerp(b[0],n-int(n)),a[1].lerp(b[1],n-int(n)).normalized()]

func carried(point):
    var rig=point.rig
    var at=Vector3.ZERO
    var out=Vector3.ZERO
    for b in point.bones:
        var t=rig.global_transform*rig.get_bone_global_pose(b[0])*rig.get_bone_global_rest(b[0]).affine_inverse()
        at+=t*point.at*b[1]
        out+=t.basis*point.out*b[1]
    return [at,out.normalized()]
