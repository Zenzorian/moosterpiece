# Where the cats of the farm stay and how they walk from place to place, see cat.gd. A point is x, z and the way the cat looks there in
# degrees, 0 is east and 90 south. Between two points a way is an arc, a straight line and an arc, never sharper than BEND: in a closer
# one the paws would turn on the ground. tests/cat_day.gd walks all of them.
const BEND=1.1
const PLACES={
    # Under the eaves of the barn, and before the porch: there they sleep.
    barn=[7.,-1.7,0.],
    porch=[-2.,9.3,150.],
    # Behind the platform, where the player on the stool sees them under the cow.
    milk=[-8.4,-7.9,45.],
    lawn=[5.5,1.2,160.],
    flowers=[6.5,4.7,0.],
    bench=[-9.2,3.6,-60.],
    pump=[-9.,10.,-20.],
    fence=[-15.6,2.,-90.],
    meadow=[-12.,7.,-45.],
    east=[15.,3.5,90.]}
# The path of the cows lies between the yard and the platform: a cat stops before it on either side and looks. Back from the platform
# there is no room to turn, so the way goes under the fence, along the orchard and under it again.
# A way begins and ends straight where the cat goes on, or it would turn on the spot.
const KERB=[-14.17,-3.4,-90.]
const STRIP=[[-14.17,-6.5,-90.],[-12.,-8.22,0.]]
const ORCHARD=[[-5.28,-9.3,-90.],[-9.5,-10.7,180.],[-14.17,-9.3,90.],[-14.17,-8.,90.]]
const BACK=[-14.17,-3.2,90.]
# What a way goes round, by its first and last place.
const VIA={
    "barn>porch":[[-1.,7.,90.]],
    "barn>bench":[[-5.,5.,180.]],
    "barn>fence":[[-11.,1.,135.]],
    "barn>milk":[[-11.,-1.,180.]],
    "back>barn":[[-3.,-1.,45.]],
    "porch>lawn":[[-3.,7.,315.]],
    "porch>flowers":[[1.,5.,0.]],
    "porch>pump":[[-7.,11.,135.]],
    "porch>east":[[-1.,5.,0.]],
    "lawn>porch":[[-1.,7.,90.]],
    "lawn>bench":[[-5.,5.,180.]],
    "lawn>fence":[[-11.,1.,135.]],
    "flowers>porch":[[1.,5.,90.]],
    "flowers>bench":[[-1.,5.,135.]],
    "flowers>pump":[[-3.,5.,135.]],
    "flowers>fence":[[-9.,1.,135.]],
    "flowers>meadow":[[-3.,5.,135.]],
    "back>flowers":[[-9.,-1.,0.]],
    "bench>barn":[[-5.,1.,0.]],
    "bench>porch":[[-3.,1.,45.]],
    "bench>lawn":[[-5.,1.,0.]],
    "bench>flowers":[[-5.,1.,315.]],
    "bench>east":[[-5.,1.,0.]],
    "pump>lawn":[[-5.,7.,0.]],
    "pump>flowers":[[1.,5.,0.]],
    "pump>meadow":[[-11.,9.,135.]],
    "pump>east":[[1.,5.,0.]],
    "fence>flowers":[[-3.,1.,0.]],
    "fence>east":[[-11.,1.,315.]],
    "meadow>barn":[[-5.,1.,0.]],
    "meadow>lawn":[[-9.,7.,0.]],
    "meadow>flowers":[[-9.,5.,0.]],
    "meadow>pump":[[-9.,7.,135.]],
    "east>porch":[[1.,5.,135.]],
    "east>pump":[[-3.,5.,135.]],
    "east>fence":[[-9.,5.,180.]],
    "east>meadow":[[-3.,5.,135.]]}

static func spot(p):
    return Vector2(p[0],p[1])

# The ways one after the other from a point to a place: between them the cat waits for the cows.
static func legs(from,here,to):
    if here=="milk":return [curve([from]+ORCHARD),curve([ORCHARD[-1],BACK]+VIA.get("back>"+to,[])+[PLACES[to]])]
    if to=="milk":return [curve([from]+VIA.get(here+">milk",[])+[[-14.17,-2.9,-90.],KERB]),curve([KERB]+STRIP+[PLACES.milk])]
    return [curve([from]+VIA.get(here+">"+to,[])+[PLACES[to]])]

static func curve(points):
    var c=Curve3D.new()
    c.bake_interval=.02
    for i in points.size()-1:link(c,points[i],points[i+1])
    return c

# The shortest of the four ways of two arcs and a line.
static func link(c,from,to):
    var a=[deg_to_rad(from[2]),deg_to_rad(to[2])]
    var best=null
    for s in [[1.,1.],[-1.,-1.],[1.,-1.],[-1.,1.]]:
        var m=[0,1].map(func(i):return spot([from,to][i])+Vector2.from_angle(a[i]+s[i]*PI*.5)*BEND)
        var off=m[1]-m[0]
        var line=off.length()
        var u=off.angle() if line>.0001 else a[0]
        if s[0]!=s[1]:
            if line<2.*BEND:continue
            u+=s[0]*asin(2.*BEND/line)
            line=sqrt(line*line-4.*BEND*BEND)
        var arcs=[arc(s[0]*(u-a[0])),arc(s[1]*(a[1]-u))]
        var all=(arcs[0]+arcs[1])*BEND+line
        if best==null or all<best[0]:best=[all,s,arcs,line]
    var p=spot(from)
    var way=a[0]
    for k in 3:
        if k==1:
            if best[3]<.001:continue
            var q=p+Vector2.from_angle(way)*best[3]
            add(c,p,q,way,way,best[3]/3.)
            p=q
            continue
        var left=best[2][k>>1]
        var s=best[1][k>>1]
        var n=ceili(left/(PI*.5)-.001)
        for i in n:
            var by=left/n
            var q=p+(Vector2.from_angle(way+s*PI*.5)-Vector2.from_angle(way+s*PI*.5+s*by))*BEND
            add(c,p,q,way,way+s*by,4./3.*tan(by*.25)*BEND)
            p=q
            way+=s*by

static func arc(by):
    by=fposmod(by,TAU)
    return 0. if by>TAU-.001 or by<.001 else by

static func add(c,p,q,from,to,reach):
    var out=Vector2.from_angle(from)*reach
    var into=Vector2.from_angle(to)*reach
    if c.point_count==0:c.add_point(Vector3(p.x,0.,p.y))
    c.set_point_out(c.point_count-1,Vector3(out.x,0.,out.y))
    c.add_point(Vector3(q.x,0.,q.y),-Vector3(into.x,0.,into.y))
