# The milk truck after the drawing of six views: 5.9 by 2.1 metres (2.36 with the mirrors), 2.3 high, up to 6000 triangles.
#   Blender -b --factory-startup --python-exit-code 1 -P Source/milk_truck.py   -> meshes/milk_truck.glb, Source/MilkTruck.blend
# All places are in millimetres of the drawing: s from the front bumper to the back, w from the middle to the side, h from the ground.
import bpy
from math import *
from mathutils import Vector as V
LONG=5900
def rgb(h):return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def mix(a,b,k):return a+(b-a)*k
def ease(x):return (lambda t:t*t*(3-2*t))(min(1.,max(0.,x)))
def tone(c,k):return tuple(min(1.,max(0.,x*k)) for x in c)
BODY,BLUE,DEEP,CREAM,TANK=rgb('6aadc6'),rgb('4283a3'),rgb('2c6d86'),rgb('fbeac8'),rgb('cbdae1')
GREY,STEEL,SHADE,DARK=rgb('b0c4cf'),rgb('93a9b6'),rgb('728b99'),rgb('46606f')
TYRE,RIM,GLASS,HOSE,ORANGE,RED=rgb('8397a2'),rgb('d2c7b5'),rgb('bcdde4'),rgb('7fb497'),rgb('dd9f3f'),rgb('c8704a')
CALM=7 # the kind of paint with weaker strokes, the others are 4, metal, and 0
AXLES=(850,4750)
HUB=470

class Part:
    def __init__(self):self.vs,self.faces,self.tints,self.kinds=[],[],[],[]
now=Part()
side=1 # -1 mirrors: the left of the truck
PARTS={}
def part(f):
    PARTS[f.__name__]=f
    return f
def both(f):
    global side
    for side in (-1,1):f()
    side=1
def P(s,w,h):return V((w*side,LONG/2-s,h))/1000
def D(s,w,h):return V((w*side,-s,h)).normalized()

# A surface through rows of points, a row of one point is a tip. The colour is one, a list for the bands between the rows or a function
# of the band and the place in it. There None leaves a hidden face out, and a function in place of a colour paints every corner.
# Caps close the first and the last row. The whole surface looks away from its middle, or from core.
def skin(rows,color,loop=True,caps='',kind=4,core=None):
    n=max(len(r) for r in rows)
    pick=lambda i,j:color(i,j) if callable(color) else color[i] if isinstance(color,list) else color
    first=[]
    for r in rows:
        first.append(len(now.vs))
        now.vs+=r
    out=[]
    for i in range(len(rows)-1):
        for j in range(n if loop else n-1):
            k=(j+1)%n
            q=[]
            for r,x in ((i,j),(i,k),(i+1,k),(i+1,j)):
                v=first[r]+(x if len(rows[r])>1 else 0)
                if v not in q:q.append(v)
            if pick(i,j) is not None:out.append((q,pick(i,j)))
    if '0' in caps:out.append(([first[0]+j for j in range(n)][::-1],pick(0,0)))
    if '1' in caps:out.append(([first[-1]+j for j in range(n)],pick(len(rows)-2,0)))
    core=core or sum((p for r in rows for p in r),V())/sum(len(r) for r in rows)
    way=0
    for q,_ in out:
        p=[now.vs[i] for i in q]
        way+=sum(((p[i]-p[0]).cross(p[i+1]-p[0]) for i in range(1,len(p)-1)),V()).dot(sum(p,V())/len(p)-core)
    for q,c in out:
        q=q[::-1] if way<0 else q
        now.faces.append(q)
        now.tints.append([c(now.vs[i]) if callable(c) else c for i in q])
        now.kinds.append(kind)

# Turned round an axis: steps are (way along it, radius, colour from here on).
def lathe(at,axis,steps,n,**more):
    u=axis.orthogonal().normalized() if abs(axis.z)>.9 else axis.cross(V((0,0,1))).normalized()
    v=axis.cross(u)
    ring=lambda a,r:[at+axis*a/1000+(u*cos(t)+v*sin(t))*r/1000 for t in (j*tau/n for j in range(n))] if r else [at+axis*a/1000]
    skin([ring(a,r) for a,r,_ in steps],[c for _,_,c in steps[:-1]],**more)

def tube(path,r,n,color,hint=V((0,0,1)),**more):
    rows=[]
    for i,p in enumerate(path):
        t=path[min(i+1,len(path)-1)]-path[max(i-1,0)]
        u=hint.cross(t).normalized()
        v=t.cross(u).normalized()
        rows.append([p+(u*cos(a)+v*sin(a))*r/1000 for a in ((j+.5)*tau/n for j in range(n))])
    skin(rows,color,**more)

# The outline moved inwards, it goes round counterclockwise or clockwise.
def inset(p,by):
    m=len(p)
    turn=copysign(1,sum(p[i-1][0]*p[i][1]-p[i][0]*p[i-1][1] for i in range(m)))
    out=[]
    for i in range(m):
        a,b,c=(V(p[k%m]) for k in (i-1,i,i+1))
        e,f=(b-a).normalized(),(c-b).normalized()
        n=V((-e.y-f.y,e.x+f.x))*turn
        out.append(tuple(b+n*by*2/max(n.length_squared,1.)))
    return out
PLANES={'side':lambda a,b,c:P(a,c,b),'top':lambda a,b,c:P(a,b,c),'front':lambda a,b,c:P(c,a,b)}
# An outline on the side (s,h), top (s,w) or front (w,h) plane drawn out from a to b. Caps: which ends are closed, bevel cuts their edges.
def prism(outline,plane,a,b,color,caps='01',bevel=0,kind=4):
    at=PLANES[plane]
    way=copysign(bevel,b-a)
    small=inset(outline,bevel) if bevel else outline
    rows,tints=[(outline,a),(outline,b)],[color]
    if bevel and '0' in caps:rows[:1],tints=[(small,a),(outline,a+way)],[tone(color,1.10)]+tints
    if bevel and '1' in caps:rows[-1:],tints=[(outline,b-way),(small,b)],tints+[tone(color,1.10)]
    skin([[at(x,y,d) for x,y in o] for o,d in rows],tints,kind=kind)
    middle=at(sum(x for x,_ in outline)/len(outline),sum(y for _,y in outline)/len(outline),(a+b)/2)
    for c in caps:face([at(x,y,a if c=='0' else b) for x,y in small],color,middle,kind)
def box(s,w,h,color,plane='side',**more):
    x,y,deep={'side':(s,h,w),'top':(s,w,h),'front':(w,h,s)}[plane]
    prism([(x[0],y[0]),(x[1],y[0]),(x[1],y[1]),(x[0],y[1])],plane,*deep,color,**more)
# One flat face that looks away from core.
def face(points,color,core,kind=4):
    first=len(now.vs)
    now.vs+=points
    n=sum(((points[i]-points[0]).cross(points[i+1]-points[0]) for i in range(1,len(points)-1)),V())
    q=list(range(first,first+len(points)))
    now.faces.append(q if n.dot(sum(points,V())/len(points)-core)>0 else q[::-1])
    now.tints.append([color]*len(points))
    now.kinds.append(kind)

@part
def frame():
    @both
    def _():
        box((180,5720),(360,470),(793,1000),STEEL,caps='1')
        # The fuel tank under the running board and the springs.
        prism([(1622,520),(1660,480),(2210,480),(2246,520),(2246,700),(2210,737),(1660,737),(1622,700)],'side',470,850,GREY,caps='1')
        for s in AXLES:
            prism([(s-560,660),(s-540,720),(s,600),(s+540,720),(s+560,660),(s,520)],'side',375,455,SHADE,caps='1')
    tube([P(s,290,h) for s,h in ((1500,600),(3500,590),(4500,640),(5560,640))],45,5,GREY)

@part
def axles():
    for s in AXLES:tube([P(s,-720,HUB),P(s,720,HUB)],52,6,STEEL)
    lathe(P(AXLES[1],0,HUB),D(1,0,0),[(-170,80,STEEL),(-15,245,GREY),(15,245,GREY),(140,150,GREY),(185,0,GREY)],10)
    tube([P(s,0,h) for s,h in ((1500,620),(4560,HUB))],45,4,GREY)
    box((330,1460),(-330,330),(470,1040),DARK) # stands for the engine: no light through the arches

# s and w are its middle.
def wheel(s,w,wide,rear=False,inner=False):
    n=24
    half=wide/2
    at,out=P(s,w,HUB),D(0,1,0)
    lug=lambda j:tone(TYRE,.78 if j%2 else 1.05)
    # The tread, the lugs on the shoulder (None) and the side. The back of a wheel is open, only the inner one of a pair closes it.
    tread=tone(TYRE,.76)
    steps=[(-half,0,TYRE),(-half,HUB,tread),(half,HUB,TYRE)] if inner else [(-half,HUB,tread),(half-24,HUB,None),(half,424,TYRE),(half-4,300,TYRE)]
    ring=lambda a,r:[at+out*a/1000+V((0,cos(t),sin(t)))*r/1000 for t in (j*tau/n for j in range(n))] if r else [at+out*a/1000]
    skin([ring(a,r) for a,r,_ in steps],lambda i,j:steps[i][2] or lug(j),core=at,kind=CALM)
    if inner:return
    # The rim, the disc and the hub. The disc of a rear wheel is grey, as on the drawing.
    disc=GREY if rear else CREAM
    lathe(at,out,[(half-8,310,CREAM),(half+7,262,RIM),(half-52,182,disc),(half-52,70,disc)],14,core=at-out*.5)
    lathe(at,out,[(half-52,84,CREAM),(half+10,74,CREAM),(half+20,0,CREAM)],8)
    for k in range(8):
        t=(k+.5)*tau/8
        u,v=V((0,cos(t),sin(t))),V((0,-sin(t),cos(t)))
        p=at+out*(half-13)/1000+u*.223
        slope=(out*-56+u*-78).normalized()
        face([p+slope*.026,p+v*.040,p-slope*.026,p-v*.040],DARK,at)
        t=k*tau/8
        p=at+out*(half-48)/1000+V((0,cos(t),sin(t)))*.130
        face([p+V((0,a,b))*.015 for a,b in ((1,0),(0,1),(-1,0),(0,-1))],SHADE,at)

@part
def front_wheels():both(lambda:wheel(AXLES[0],830,232))
@part
def rear_wheels():
    both(lambda:wheel(AXLES[1],888,225,True))
    both(lambda:wheel(AXLES[1],662,225,True,True))

# ---- The tank: an oval of 1660 by 1120, 3100 long.
MID=1553
ENDS=(2580,5680)
BANDS=(3210,5050)
def oval(s,k,grow=0,n=28,part=None):
    return [P(s,(830*k+grow)*sin(t),MID+(560*k+grow)*cos(t)) for t in (j*tau/n for j in (part or range(n)))]
@part
def tank():
    dish=((0,0),(14,.5),(52,.76),(96,.90),(146,.975),(205,1.))
    # The front one is close to the cab and does with fewer rings.
    rows=[(ENDS[0]+a,k) for a,k in dish if not k in (.5,.975)]+[(ENDS[1]-a,k) for a,k in dish[::-1]]
    def tint(i,j):
        base=TANK if i==3 else tone(TANK,.965)
        return lambda p:tuple(mix(a,b,ease((1.5-p.z)/.42)) for a,b in zip(base,rgb('a3b8c4'))) # the belly is darker
    skin([oval(s,k) if k else [P(s,0,MID)] for s,k in rows],tint,kind=CALM)
@part
def tank_bands():
    around=range(-10,11)
    for s in BANDS:
        rows=[oval(s+a,1,g,part=around) for a,g in ((-49,-8),(-49,15),(49,15),(49,-8))]
        skin(rows,[tone(BLUE,1.12),BLUE,tone(BLUE,1.12)],loop=False,core=P(s,0,MID))
        for j in range(-9,10,2):
            a,b=oval(s,1,17.5,part=(j,j+1))
            p,along=(a+b)/2,(b-a).normalized()
            face([p+along*.013,p+V((0,.013,0)),p-along*.013,p-V((0,.013,0))],TANK,P(s,0,MID))
        @both
        def _():
            box((s-108,s+108),(350,560),(973,1006),DEEP,caps='1')
            prism([(350,1000),(500,1000),(560,1140),(350,1064)],'front',s-60,s+60,DEEP)
@part
def hatch():
    at=P(4032,0,0)
    lathe(at,V((0,0,1)),[(2090,220,GREY),(2197,220,SHADE),(2197,260,TANK),(2246,260,TANK),(2246,112,SHADE),(2266,140,CREAM),(2288,134,CREAM),(2288,0,CREAM)],14)
    for k in range(8):
        t=k*tau/8
        lathe(at+V((cos(t),sin(t),0))*.207,V((0,0,1)),[(2247,24,ORANGE),(2268,0,ORANGE)],4)
    box((3936,4128),(-21,21),(2280,2300),STEEL,'top',caps='1')
@part
def emblem():
    # Drawn on the flat side view and laid on the curved wall.
    def on(x,y,lift):
        c=830*sqrt(1-(y/560)**2)
        n=V((c/830**2,y/560**2)).normalized()*lift
        return P(4130+x,c+n.x,MID+y+n.y)
    @both
    def _():
        n=18
        core=P(4130,0,MID)
        ring=lambda r,lift:[on(r*cos(t),r*sin(t),lift) for t in (j*tau/n for j in range(n))]
        skin([[on(0,0,15)],ring(150,15),ring(286,14),ring(299,-4)],[DEEP,DEEP,rgb('b7dae6')],core=core)
        for k in range(8):
            t=k*tau/8
            leaf=lambda r,q:on(r*cos(t)-q*sin(t),r*sin(t)+q*cos(t),21)
            skin([[leaf(r,-q),leaf(r,q)] if q else [leaf(r,0)] for r,q in ((55,10),(125,28),(188,47),(232,37),(255,0))],CREAM,loop=False,core=core)
        n=8 # of the ring
        skin([ring(62,12),ring(56,29),[on(0,0,34)]],ORANGE,core=core)

# ---- The cab. Above the belt its sides lean inwards, the windshield is two panes with the middle in front.
BELT=1491
def wall(h):return 899-max(0,h-BELT)*.1295-max(0,h-2035)*.3
def cab_ring(h,grow=0):
    # Half of the outline from the middle of the front to the middle of the back.
    k=(h-1625)/505
    up=max(0,(h-BELT)/628)
    W,R=wall(h),2500-57*up
    if k>=0:front=[(1339+232*k,0),(1410+230*k,W-114),(1465+205*k,W-36),(1520+200*k,W)]
    else:front=[(1400,0),(1420,W-122),(1460,W-36),(1506,W)]
    half=front+[(R-150,W),(R-42,W-42),(R,W-150),(R,0)]
    return [(s+(-grow if i<3 else grow if i>5 else 0),w+(grow if 0<w else 0)) for i,(s,w) in enumerate(half)]
def around(half,heights):
    # Both sides of it.
    pts=[(s,w,h) for (s,w),h in zip(half,heights)]
    return [P(*p) for p in pts]+[P(s,-w,h) for s,w,h in pts[-2:0:-1]]
@part
def cab():
    light=rgb('b7dae6')
    rows=[around(cab_ring(h,g),[h]*8) for h,g in ((745,-28),(782,0),(1448,0),(1453,9),(1486,9),(1491,0),(1625,0),(2035,0),(2125,0))]
    bands=[tone(BODY,.8),BODY,light,light,light,BODY,BODY,BODY]
    skin(rows,lambda i,j:None if i<5 and j in (0,13) else bands[i],core=P(2000,0,1400),kind=CALM)
@part
def roof():
    half=cab_ring(2075,14)
    edge=[2100,2092,2086,2104,2112,2092,2084,2098]
    rows=[around([(s,w-22) for s,w in cab_ring(2075)],[e+6 for e in edge]),around(half,edge)]
    for by,h in ((30,2168),(95,2216),(190,2241),(300,2250)):
        rows.append(around([(1990+(s-1990)*(1-by/460),w*(1-by/840)) for s,w in half],[h]*8))
    skin(rows,[tone(CREAM,.62),CREAM,CREAM,CREAM,CREAM],core=P(1990,0,1700))
    face(rows[-1],CREAM,P(1990,0,1700))

# The surface of the windshield: across from 0 in the middle to 1 at the pillar.
def pane(u,h,lift=0):
    a,b=cab_ring(h)[:2] if u<=1 else cab_ring(h)[1:3]
    u=u if u<=1 else (u-1)*10
    return P(mix(a[0],b[0],u)-lift*.9,mix(a[1],b[1],u),h+lift*.42)
@part
def windshield():
    core=P(2000,0,1500)
    @both
    def _():
        rim=[(0,1636),(1.0,1636),(1.055,1656),(1.055,1990),(1.0,2056),(.88,2084),(0,2088)]
        hole=[(.025,1688),(.97,1668),(1.0,1684),(1.0,1980),(.945,2034),(.85,2054),(.025,2058)]
        skin([[pane(u,h,2) for u,h in rim],[pane(u,h,17) for u,h in hole],[pane(u,h,7) for u,h in hole]],[CREAM,tone(CREAM,.7)],core=core)
        face([pane(u,h,7) for u,h in hole],GLASS,core,CALM)
        for u in (.30,.38):face([pane(u,1985,10),pane(u+.022,1985,10),pane(u+.142,1860,10),pane(u+.12,1860,10)],rgb('ffffff'),core)
        # The wiper.
        face([pane(u,h,19) for u,h in ((.42,1682),(.445,1682),(.60,1752),(.58,1756))],DARK,core)
        face([pane(u,h,22) for u,h in ((.34,1748),(.34,1738),(.88,1724),(.88,1734))],DARK,core)
def flank(s,h,lift=0):return P(s,wall(h)+lift,h)
def stripe(path,wide,color,lift,core):
    # A thin line on the side of the cab.
    for (a,b),(c,d) in zip(path,path[1:]):
        n=V((b-d,c-a)).normalized()*wide/2
        face([flank(a+n.x,b+n.y,lift),flank(c+n.x,d+n.y,lift),flank(c-n.x,d-n.y,lift),flank(a-n.x,b-n.y,lift)],color,core)
@part
def doors():
    @both
    def _():
        core=P(2000,0,1400)
        seam=tone(BODY,.62)
        stripe([(1520,1440),(1520,815),(1545,790),(2400,790),(2421,815),(2421,1440)],8,seam,4,core)
        stripe([(1545,1495),(1700,2040),(1745,2075),(2300,2075),(2352,2030),(2405,1495)],8,seam,4,core)
        rim=[(1596,1540),(1716,1975),(1770,2028),(2275,2028),(2322,1980),(2358,1540)]
        hole=[(1640,1576),(1752,1962),(1788,1990),(2252,1990),(2284,1960),(2314,1576)]
        skin([[flank(s,h,2) for s,h in rim],[flank(s,h,18) for s,h in hole],[flank(s,h,6) for s,h in hole]],[BLUE,tone(BLUE,.75)],core=core)
        face([flank(s,h,6) for s,h in hole],GLASS,core,CALM)
        stripe([(1838,1580),(1838,1986)],16,STEEL,11,core)
        for s in (1965,2020):face([flank(s+a,h,9) for a,h in ((70,1950),(88,1950),(-32,1740),(-50,1740))],rgb('ffffff'),core)
        # The handle, the hinges, the mirror on its arm.
        box((2180,2336),(899,930),(1364,1388),CREAM,caps='1')
        for h in (1294,914):box((1492,1530),(890,914),(h-38,h+38),CREAM,caps='1')
        at=P(1662,1104,1658)
        tube([P(1511,890,1438),P(1650,1078,1620)],11,4,GREY,caps='')
        lathe(P(1511,890,1438),D(0,1,0),[(0,30,GREY),(26,0,GREY)],6)
        lathe(at,D(1,0,0),[(-46,0,CREAM),(-24,56,CREAM),(18,76,GLASS),(18,0,GLASS)],10)
@part
def hood():
    rows=[]
    stations=((143,440,1452,1350),(186,492,1535,1330),(300,530,1592,1080),(485,566,1622,1080),(823,622,1649,1080),(1150,676,1643,1080),(1410,714,1624,800),(1492,728,1530,800))
    for s,W,H,low in stations:
        half=[(w,max(h,low)) for w,h in ((0,H),(.60*W,H-9),(.80*W,H-50),(.94*W,H-122),(W,H-225),(W+4,low))]
        rows.append([P(s,-w,h) for w,h in half[:0:-1]]+[P(s,w,h) for w,h in half])
    skin(rows,BODY,loop=False,core=P(900,0,1000),kind=CALM)
    face(rows[0],BODY,P(900,0,1000),CALM)
@part
def front_fenders():
    # The outline of the side view; behind it the arch of the wheel, a blue lip and the dark inside.
    line=[(109,745),(109,1040),(135,1235),(205,1312),(310,1372),(485,1414),(729,1427),(955,1404),(1143,1339),(1300,1228),(1405,1090),(1462,900),(1484,652)]
    @both
    def _():
        rows=[]
        for i,(s,h) in enumerate(line):
            d=V((s-AXLES[0],h-480))
            R=d.length
            d.normalize()
            k=i/(len(line)-1)
            W=1050-45*(1-ease(i/1.5))-45*ease((k-.7)/.3)
            f=1-ease(i/4) # the front corner is rounder, the lamp stands out of it
            r=lambda by:max(632,R-by)
            sec=[(W-505,r(120)),(W-390,r(28)),(W-262,r(0)),(W-130,r(26+70*f)),(W-38,r(104+75*f)),(W,r(230+85*f)),(W,618),(W-14,535),(W-420,535)]
            rows.append([P(AXLES[0]+d.x*q,w,480+d.y*q) for w,q in sec])
        skin(rows,lambda i,j:(BODY,BODY,BODY,BODY,BODY,BODY,BLUE,DARK)[j],loop=False,core=P(850,800,480),kind=CALM)
@part
def grille():
    outer=[(604,770),(590,1050),(574,1285),(530,1356),(410,1391)]
    inner=[(540,812),(530,1050),(515,1262),(478,1316),(380,1336)]
    ring=lambda o,s:[P(s,w,h) for w,h in o]+[P(s,-w,h) for w,h in o[::-1]]
    core=P(400,0,1000)
    skin([ring(outer,262),ring(outer,140),ring(outer,112),ring(inner,104),ring(inner,152)],[BODY,tone(CREAM,.92),CREAM,tone(CREAM,.6)],core=core)
    face(ring(inner,152),DEEP,core)
    for h,W in ((1198,528),(1046,536),(893,540)):
        box((116,152),(-W,W),(h-37,h+37),CREAM,'front',caps='0',bevel=8)
    for k in range(-5,6):
        if k:face([P(149,k*95+a,h) for a,h in ((-5,830),(5,830),(5,1310),(-5,1310))],rgb('6faebf'),core)
@part
def lamps():
    @both
    def _():
        lathe(P(262,788,1136),D(-1,0,0),[(0,92,CREAM),(110,132,CREAM),(176,124,CREAM),(170,98,GLASS),(196,0,GLASS)],12)
        box((92,150),(650,762),(857,899),CREAM,'front',caps='0')
@part
def bumper():
    half=[(6,0),(6,900),(28,968),(84,998),(297,1000),(297,930)]
    out=half+[(s,-w) for s,w in half[:0:-1]]
    prism(out,'top',641,788,CREAM,caps='1',bevel=14)
    for w in (-836,-412,412,836):
        lathe(P(7,w,714),D(-1,0,0),[(0,18,STEEL),(7,0,STEEL)],5)
@part
def running_boards():
    @both
    def _():
        box((1453,2530),(780,1022),(540,620),GREY,'top',caps='')
        box((1445,2538),(780,1031),(620,658),CREAM,'top',caps='')
        face([P(s,w,658) for s,w in ((1445,780),(2538,780),(2538,1031),(1445,1031))],GREY,P(2000,900,500))
        for k in range(8):
            s=1530+k*130
            face([P(s+a,w,662) for a,w in ((-6,815),(6,815),(6,1010),(-6,1010))],SHADE,P(2000,900,500))

# ---- What hangs on the sides. The hose, the tap and the step are on the left, the box and the bracket on the right.
def left(f):
    global side
    side=-1
    f()
    side=1
@part
def hose():
    @left
    def _():
        at=(3050,800)
        path=[P(2962,900,505),P(2872,905,590),P(2795,915,690)]
        for k in range(22):
            t=radians(185-k*36)
            r=mix(288,222,ease((k-8)/4))
            path.append(P(at[0]+r*cos(t),mix(930,868,ease((k-5)/7))-60*max(0,k-19),at[1]+r*sin(t)))
        tube(path,33,5,HOSE,V((1,0,0)),kind=0)
        way=D(2962-2872,-5,505-590)
        lathe(P(2950,900,517),way,[(0,38,TANK),(56,46,CREAM),(92,46,DARK),(92,0,DARK)],6)
        for s in (2871,3221):
            box((s-35,s+35),(968,985),(962,1149),CREAM)
            box((s-22,s+22),(560,968),(1112,1136),SHADE,'top')
@part
def tap():
    @left
    def _():
        tube([P(3462,880,906),P(3820,880,906),P(3885,880,880),P(3907,880,820),P(3907,880,776)],34,6,GREY,V((1,0,0)),caps='0')
        for s in (3472,3575):lathe(P(s,880,906),D(1,0,0),[(0,0,TANK),(0,54,TANK),(30,54,TANK),(30,0,TANK)],6)
        lathe(P(3758,800,906),D(0,1,0),[(0,72,GREY),(138,72,TANK),(152,0,TANK)],8)
        lathe(P(3758,880,0),V((0,0,1)),[(960,15,STEEL),(1022,15,ORANGE),(1022,86,ORANGE),(1054,86,ORANGE),(1054,0,ORANGE)],7)
        lathe(P(3907,880,0),V((0,0,-1)),[(-792,44,CREAM),(-766,44,DARK),(-766,0,DARK)],6)
        tube([P(3758,800,906),P(3758,460,906)],40,5,GREY)
@part
def step():
    @left
    def _():
        box((3471,4120),(833,1035),(599,681),CREAM,bevel=10,caps='1')
        for s in (3532,3862):box((s,s+34),(960,1000),(400,600),SHADE,'top',caps='')
        box((3509,4096),(900,1035),(363,410),GREY,'top')
        for s in (3560,3795,4030):face([P(s+a,1039,640+b) for a,b in ((13,0),(0,13),(-13,0),(0,-13))],DARK,P(s,800,640))
        box((3600,3990),(460,840),(640,672),STEEL,'top')
@part
def locker():
    box((2729,3562),(470,972),(516,938),BLUE,bevel=12,caps='1')
    core=P(3145,700,727)
    face([P(s,977,h) for s,h in ((2764,550),(3527,550),(3527,904),(2764,904))],TANK,core)
    for s in (2876,3418):
        box((s-35,s+35),(960,994),(832,915),CREAM,caps='1')
        face([P(s+a,981,h) for a,h in ((-48,540),(48,540),(48,568),(-48,568))],DARK,core)
    box((3069,3225),(970,992),(765,820),CREAM,caps='1')
    # The bracket behind it.
    prism([(3651,753),(3978,753),(4186,535),(3840,535)],'side',700,760,STEEL,caps='1')
    for s,h in ((3790,712),(3925,712),(3905,582),(4040,582)):face([P(s+a,764,h+b) for a,b in ((13,0),(0,13),(-13,0),(0,-13))],TANK,P(s,700,h))

# ---- The back.
@part
def rear_fenders():
    @both
    def _():
        rows=[]
        n=10
        for i in range(n+1):
            t=radians(170-160*i/n)
            at=lambda w,by:P(4766+(660-by)*cos(t),w,478+(690-by)*sin(t))
            rows.append([at(519,0),at(948,0),at(1012,0),at(1050,20),at(1050,78),at(1040,20),at(519,20)])
        skin(rows,lambda i,j:(BODY,BLUE,BODY,tone(BODY,1.05),BLUE,DARK)[j],loop=False,core=P(4766,790,478),kind=CALM)
        box((5368,5430),(553,1017),(303,625),DARK,'front',kind=0)
@part
def rear_bumper():
    core=P(5700,0,700)
    box((5400,5890),(-1000,1000),(666,752),STEEL,'top',caps='0')
    box((5500,5900),(-1017,1017),(750,797),CREAM,'top',caps='')
    face([P(s,w,797) for s,w in ((5500,-1017),(5900,-1017),(5900,1017),(5500,1017))],GREY,core)
    for s in (5580,5660,5740,5820):face([P(s+a,w,801) for a,w in ((-5,-990),(5,-990),(5,990),(-5,990))],SHADE,core)
    for w in (-920,-442,442,920):face([P(5894,w+a,709+b) for a,b in ((14,0),(0,14),(-14,0),(0,-14))],TANK,core)
@part
def rear_lights():
    core=P(5600,0,900)
    box((5610,5738),(-942,942),(799,1028),DEEP,'top',caps='1')
    face([P(5744,w,h) for w,h in ((-281,853),(281,853),(281,965),(-281,965))],GREY,core)
    @both
    def _():
        face([P(s,947,h) for s,h in ((5617,815),(5734,815),(5734,985),(5617,985))],STEEL,core)
        prism([(585,834),(870,834),(887,851),(887,964),(870,981),(585,981),(568,964),(568,851)],'front',5734,5748,TANK,caps='1')
        for w,r,c in ((805,50,ORANGE),(662,60,RED)):
            lathe(P(5745,w,908),D(1,0,0),[(0,r,c),(22,r*.86,c),(29,0,c)],6)
        tube([P(5690,960,1000),P(5690,955,1248),P(5690,560,1248)],14,4,GREY,V((0,1,0)))
        tube([P(5690,615,1000),P(5690,615,1248)],12,4,GREY,V((0,1,0)))
        box((5470,5640),(378,462),(1000,1143),SHADE,'top',caps='1')
@part
def outlet():
    lathe(P(5630,0,1219),D(1,0,0),[(0,73,GREY),(58,73,GREY),(58,47,CREAM),(76,44,CREAM),(76,0,CREAM)],9)

# ---- The object of one part. Colours lie on the corners of the faces, sharp edges are found by their angle.
BASE={} # the colours before the shade
def build(name):
    global now
    now=Part()
    PARTS[name]()
    old=bpy.data.objects.get(name)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(now.vs,[],now.faces)
    paint=mesh.color_attributes.new(name='Paint',type='BYTE_COLOR',domain='CORNER')
    kind=mesh.attributes.new(name='kind',type='INT',domain='FACE')
    for p,c,k in zip(mesh.polygons,now.tints,now.kinds):
        kind.data[p.index].value=k
        for i,x in zip(p.loop_indices,c):paint.data[i].color_srgb=(*x,1)
    mesh.shade_smooth()
    mesh.set_sharp_from_angle(angle=radians(34))
    BASE[name]=[x for c in now.tints for x in c]
    if old:old.data=mesh
    else:
        old=bpy.data.objects.new(name,mesh)
        bpy.context.scene.collection.objects.link(old)
    return old
# Hollows are darker: from every corner some rays look for something near, the ground too. The shaders of the farm have no other such shade.
def shade():
    from mathutils.bvhtree import BVHTree
    vs,fs=[],[]
    for name in PARTS:
        if name=='outlet':continue # it would leave a streak on the large faces of the tank
        m=bpy.data.objects[name].data
        n=len(vs)
        vs+=[v.co.copy() for v in m.vertices]
        fs+=[[n+i for i in p.vertices] for p in m.polygons]
    tree=BVHTree.FromPolygons(vs,fs)
    FAR,RAYS=.55,28
    dirs=[]
    for i in range(RAYS):
        z,a=sqrt(1-(i+.5)/RAYS),i*2.39996
        dirs.append(V((sqrt(1-z*z)*cos(a),sqrt(1-z*z)*sin(a),z)))
    for name in PARTS:
        m=bpy.data.objects[name].data
        paint=m.color_attributes['Paint'].data
        done={}
        for p in m.polygons:
            for l in p.loop_indices:
                v=m.loops[l].vertex_index
                n=m.corner_normals[l].vector
                key=(v,round(n.x,1),round(n.y,1),round(n.z,1))
                if key not in done:
                    turn=n.to_track_quat('Z','Y')
                    # A little towards the middle of the face, so an edge does not start inside of its neighbour.
                    at=m.vertices[v].co.lerp(p.center,.04)+n*.006
                    hid=0
                    for d in dirs:
                        r=turn@d
                        far=tree.ray_cast(at,r,FAR)[3]
                        if far is None and r.z<0:far=-at.z/r.z
                        if far is not None and far<FAR:hid+=1-far/FAR
                    done[key]=max(.56,1-.55*(hid/RAYS)**.9)
                paint[l].color_srgb=(*tone(BASE[name][l],done[key]),1)
        m.update()
def count(o):return sum(len(p.vertices)-2 for p in o.data.polygons)

# The game takes one mesh. Its shaders read the colour as it is painted, and UV2 is (kind of paint, wind): shaders/meadow.gdshaderinc.
def export(path):
    bpy.ops.object.select_all(action='DESELECT')
    for name in PARTS:bpy.data.objects[name].select_set(True)
    truck=bpy.data.objects['frame']
    bpy.context.view_layer.objects.active=truck
    bpy.ops.object.join()
    truck.name='MilkTruck'
    m=truck.data
    m.name='MilkTruck'
    m.materials.append(bpy.data.materials.new('Paint')) # meshes/milk_truck.glb.import puts brush.tres in its place
    raw=[x for c in m.color_attributes['Paint'].data for x in c.color_srgb]
    m.color_attributes.remove(m.color_attributes['Paint'])
    m.color_attributes.new(name='Colour',type='FLOAT_COLOR',domain='CORNER').data.foreach_set('color',raw)
    m.color_attributes.active_color_index=0
    m.uv_layers.new(name='UVMap').data.foreach_set('uv',[0.]*len(m.loops)*2)
    uv=[0.]*len(m.loops)*2
    for p in m.polygons:
        for l in p.loop_indices:uv[2*l:2*l+2]=(m.attributes['kind'].data[p.index].value,1.) # glTF turns the second one over
    m.uv_layers.new(name='Kind').data.foreach_set('uv',uv)
    bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_materials='EXPORT',export_vertex_color='NAME',export_vertex_color_name='Colour',export_all_vertex_colors=False,export_animations=False,export_yup=True)

if bpy.app.background:
    for o in list(bpy.data.objects):bpy.data.objects.remove(o)
    total=0
    for name in PARTS:
        n=count(build(name))
        total+=n
        print('%-16s %5d'%(name,n))
    shade()
    print('TRIANGLES',total,flush=True)
    assert total<=6000
    if __name__=='__main__':
        import os
        root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=root+'/Source/MilkTruck.blend')
        export(root+'/meshes/milk_truck.glb')
