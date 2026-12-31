# The supper under the apple tree, the five rooms of the endings and the things of the father, see scripts/rooms.gd.
#   Blender -b --factory-startup --python-exit-code 1 -P Source/rooms.py -- [supper office ...]   -> meshes/end_*.glb
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shapes import *
from people import *
SETS={}
def scene(f):
    SETS[f.__name__]=f
    return f
WOOD,DARK,PALE,LINEN,STEEL='8a5a34','5c3d28','b98a58','f3ead2','9aa7ad'
WHITE,SKIN='d8d4cc','d9a68a'

# The old painter on whatever she sits on, her back to us. The right hand holds a brush.
def painter(p,yaw,seat,look,bow=.12,hand_at=(.19,.33,-.4),tip=(.12,.47,-.66),left=(-.12,.175,-.3),name='Painter',seated_on=True):
    with at(p,yaw):
        part(name,moved((0,seat,0)))
        j=seated(seat,bow)
        j['ha'][1]=P3(hand_at[0],seat+hand_at[1],hand_at[2])
        j['el'][1]=P3(.265,seat+.25,-.13)
        j['ha'][0]=P3(left[0],seat+left[1],left[2])
        j['el'][0]=P3(-.255,seat+.25,-.07)
        look={'hair':WHITE,'skin':SKIN,'style':'bun',**look}
        (skirt if look.get('skirt') else trousers)(j,look,**({'low':look['skirt']} if look.get('skirt') else {}))
        coat(j,look)
        arm(j,0,look,grip=.35,palm=(0,-1,0))
        if tip:arm(j,1,look,name+'Arm',name,grip=.75,way=(-.45,.25,-.8),palm=(-.6,-.3,.2),held=lambda c,d:brush(V(c)+V((-.02,.02,-.055)),d,(tip[0],seat+tip[1],tip[2])))
        else:arm(j,1,look,grip=.35,palm=(0,-1,0))
        head(j,look,name+'Head',name)
    return j

def stool(p,h,c=WOOD,yaw=0.):
    with at(p,yaw):
        lathe((0,h-.045,0),[(0,.0,c),(.004,.165,c),(.012,.178,tone(c,1.1)),(.032,.178,c),(.045,.165,c),(.045,0,c)],20,caps=(False,False))
        for i in range(4):
            a=pi/4+i*pi/2
            tube([(sin(a)*.12,h-.04,cos(a)*.12),(sin(a)*.155,h*.5,cos(a)*.155),(sin(a)*.19,.0,cos(a)*.19)],[.017,.02,.015],tone(c,.92),8)
        for i in range(4):
            a,b=pi/4+i*pi/2,pi/4+(i+1)*pi/2
            y,r=.2+.05*(i%2),.172
            stick((sin(a)*r,y,cos(a)*r),(sin(b)*r,y,cos(b)*r),.011,tone(c,.85),n=6)

def chair(p,yaw,c=WOOD,seat=.45):
    with at(p,yaw):
        box((0,seat-.02,0),(.42,.035,.41),c,bevel=.012)
        for x in (-1,1):
            tube([(x*.175,0,-.17),(x*.17,seat-.03,-.16)],[.017,.021],tone(c,.92),8)
            tube([(x*.18,0,.21),(x*.175,seat-.03,.175),(x*.18,seat+.22,.19),(x*.185,seat+.5,.235)],[.017,.02,.018,.015],tone(c,.92),8,soft=1)
            stick((x*.176,.2,-.165),(x*.18,.2,.19),.011,tone(c,.85),n=6)
        for z in (-.165,.19):stick((-.176,.26,z),(.176,.26,z),.011,tone(c,.85),n=6)
        for y,z in ((.2,.19),(.33,.208),(.46,.23)):
            tube([(-.18,seat+y,z),(0,seat+y+.012,z+.028),(.18,seat+y,z)],[.02,.03,.02],c,8,soft=2,flat=.42)

def plate(p,r=.115,c='f4efe4',rim='5f83a8'):
    lathe(p,[(0,.0,c),(.0,r*.55,c),(.006,r*.62,c),(.014,r*.96,rim),(.017,r,rim),(.013,r*.9,c),(.007,r*.6,c),(.006,0,c)],22,caps=(False,False))
def mug(p,c,full='6a4028',yaw=0.,k=1.):
    with at(p,yaw,k):
        lathe((0,0,0),[(0,0,c),(0,.036,c),(.004,.04,c),(.05,.0405,c),(.088,.043,tone(c,1.12)),(.09,.0405,tone(c,1.12)),(.086,.0385,tone(c,.8)),(.078,.038,full),(.078,0,full)],18,caps=(False,False))
        tube([(.038,.074,0),(.066,.074,0),(.075,.05,0),(.062,.026,0),(.038,.02,0)],.0062,c,7,soft=2)
def bottle(p,h,r,glass,cap_=None,full=None):
    c=full or glass
    lathe(p,[(0,0,c),(0,r*.9,c),(.01,r,c),(h*.55,r,c),(h*.68,r*.75,glass),(h*.78,r*.4,glass),(h*.95,r*.38,glass),(h*.955,r*.5,cap_ or glass),(h,r*.5,cap_ or glass),(h,0,cap_ or glass)],14,caps=(False,False))
# A bunch in whatever stands there: stems, leaves and flowers of a few strokes each.
def bunch(p,n,wide,high,colours,leaf='6f8f45',seed=3,size=.024):
    r=np.random.default_rng(seed)
    p=V(p)
    for i in range(n):
        a,w=i*2.4+r.uniform(-.3,.3),wide*sqrt((i+.5)/n)
        top=p+V((sin(a)*w,high*(1-.35*(w/wide)**2)*r.uniform(.85,1.1),cos(a)*w))
        tube([p+V((sin(a)*w*.1,0,cos(a)*w*.1)),p+V((sin(a)*w*.35,high*.5,cos(a)*w*.35)),top],.0028,tone(leaf,r.uniform(.8,1.)),5)
        c=colours[i%len(colours)]
        out=(top-p).normalized()
        u=out.orthogonal().normalized()
        w2=out.cross(u)
        s=size*r.uniform(.75,1.15)
        m=6
        for q in range(m):
            b=q*tau/m+r.uniform(-.15,.15)
            d=u*cos(b)+w2*sin(b)
            e=u*-sin(b)+w2*cos(b)
            add([top,top+d*s*.6+e*s*.32+out*s*.2,top+d*s*1.1+out*s*.12,top+d*s*.6-e*s*.32+out*s*.2],[[0,1,2,3],[3,2,1,0]],[tone(c,r.uniform(.88,1.1)),tone(c,.8)])
        body([egg(top+out*s*.12,(s*.3,)*3)],dyed('e0a83a' if c!='e0a83a' else '7a4a28'),h=s*.16,target=40)
    for i in range(n):
        a=i*1.7+.4
        o=p+V((sin(a)*wide*.2,high*r.uniform(.25,.6),cos(a)*wide*.2))
        d=V((sin(a),.35,cos(a))).normalized()
        e=d.cross(V((0,1,0))).normalized()
        l=wide*r.uniform(.45,.8)
        g=tone(leaf,r.uniform(.75,1.1))
        add([o,o+d*l*.5+e*l*.16,o+d*l-V((0,l*.25,0)),o+d*l*.5-e*l*.16],[[0,1,2,3],[3,2,1,0]],[g,tone(g,.85)])

@scene
def supper():
    # Around the middle of the table. He sits on the side of the barn, she on that of the house.
    part('Things')
    c='8a5a34'
    for i in range(5):box((-.32+i*.16,.725,0),(.155,.035,1.5),tone(c,shy(.07)),kind=Z,cell=.25)
    for x in (-.31,.31):
        for z in (-.64,.64):box((x,.355,z),(.065,.71,.065),tone(c,.85),bevel=.01)
        box((x,.65,0),(.03,.1,1.25),tone(c,.9))
    for z in (-.64,.64):box((0,.65,z),(.6,.1,.03),tone(c,.9))
    rim=lambda u,v:'b8503a' if min(u,1-u,v,1-v)<.055 and min(u,1-u,v,1-v)>.03 else 'f6efdc'
    drape((-.62,.76,-.98),(1.24,0,0),(0,0,1.96),(38,60),rim,[((0,.37,0),(.8,.75,1.5))],frames=60,stiff=.6)
    y=.757
    plate((-.02,y,.48));plate((.02,y,-.5))
    for z in (.48,-.5):
        body([egg((.0,y+.02,z),(.055,.022,.045)),egg((.03,y+.018,z+.03),(.03,.016,.028))],dyed('c98a4a',{1:'7a9a4a'}),k=.004,h=.006,target=160)
    mug((.13,y,.36),'e8dcc4');mug((-.16,y,-.4),'4f86a0',yaw=2.)
    # The pie with a piece out of it, bread, milk, apples and flowers.
    lathe((.12,y,0),[(0,0,'9aa7ad'),(0,.12,'9aa7ad'),(.03,.14,'9aa7ad'),(.034,.13,'d9a050'),(.045,.1,'c98238'),(.048,0,'c98238')],24,caps=(False,False))
    for i in range(5):stick((.02+i*.045,y+.05,-.1+abs(i-2)*.02),(.02+i*.045,y+.05,.1-abs(i-2)*.02),.007,'e2b060',n=6)
    body([egg((-.17,y+.045,.1),(.06,.05,.12),(0,25,0))],lambda p,w:np.where((np.sin(p[:,2]*110+p[:,0]*40)>.8)[:,None],np.array(rgb('e8c894')),np.array(rgb('b06a34'))),h=.009,target=420)
    bottle((-.2,y,-.14),.26,.042,'dfe8e4','c9402f','f6f1e4')
    lathe((.02,y,.24),[(0,0,'4f86a0'),(0,.045,'4f86a0'),(.05,.06,'4f86a0'),(.1,.045,'6fa3ba'),(.13,.05,'8fbccc'),(.13,.042,'2c5a70'),(.1,0,'2c5a70')],16,caps=(False,False))
    bunch((.02,y+.1,.24),13,.13,.2,['f4efe4','d9723c','8d7ab0','e0a83a'])
    for a in ((.25,.6),(.27,.5),(.2,-.24)):
        body([egg((a[0],y+.036,a[1]),(.037,.034,.037))],lambda p,w:np.array([mix('c9402f','e0a83a',max(0,min(1,(q-.77)*14+.2))) for q in p[:,1]]),h=.008,target=140)
        stick((a[0],y+.065,a[1]),(a[0]+.006,y+.085,a[1]),.0025,DARK,n=5)
    # The lamp on the branch.
    part('Lamp',(.1,2.95,.05))
    stick((.1,2.05,.05),(.1,2.95,.05),.004,'3a2c3c',n=5)
    lathe((.1,1.93,.05),[(0,.13,'2f5a58'),(.004,.132,'3f7a74'),(.05,.085,'3f7a74'),(.09,.035,'3f7a74'),(.125,.028,'c9a15a'),(.13,0,'c9a15a')],18,caps=(False,False))
    lathe((.1,1.93,.05),[(.002,.126,'f3e3bd'),(.048,.082,'f3e3bd'),(.088,.03,'f3e3bd')],18,caps=(False,True))
    lathe((.1,1.9,.05),[(0,0,'ffdf9a'),(.004,.022,'ffdf9a'),(.028,.036,'ffdf9a'),(.055,.03,'ffdf9a'),(.075,.015,'ffdf9a')],12,kind=GLOW,caps=(False,True))
    part('Things')
    # She leans back and laughs, one hand on the table.
    look=dict(coat='c9704a',legs='4a5a78',hair='6a3a22',style='plait',short=True,shoes='5a3a26',tail=[(0,.09,.115),(0,.02,.15),(.0,-.08,.16),(.0,-.19,.165),(0,-.28,.17)],turn=(16,0,0))
    chair((0,0,1.2),0)
    with at((0,0,1.17)):
        j=seated(.46,-.16)
        trousers(j,look)
        part('Girl',moved((0,.52,0)))
        j['ha'][1]=P3(.13,.79,-.46);j['el'][1]=P3(.24,.72,-.16)
        j['ha'][0]=P3(-.05,.98,-.09);j['el'][0]=P3(-.24,.76,-.1)
        coat(j,look,hem=.05)
        arm(j,1,look,grip=.2,way=(-.2,-.1,-1),palm=(0,-1,0))
        arm(j,0,look,grip=.25,way=(.75,.5,.1),palm=(.1,-.2,1))
        head(j,look,'GirlHead','Girl')
    # He is half up from his chair and shows with both arms how big it was.
    part('Things')
    look=dict(coat='3f5a78',legs='5a4a3c',hair='b9b4aa',beard='c9c4ba',style='short',knit=.0022,shoes='33281f',stout=1.13,collar='33496a',paws=1.12,big=1.2,turn=(6,0,0))
    chair((0,0,-1.3),pi)
    with at((0,0,-1.17),pi):
        j=seated(.5,.10,wide=.175,knee=.36,apart=.13)
        trousers(j,look)
        part('Man',moved((0,.56,0)))
        coat(j,look,hem=.07)
        for i,s in ((0,-1),(1,1)):
            j['el'][i]=P3(s*.36,.93,-.2);j['ha'][i]=P3(s*.33,1.2,-.36)
            arm(j,i,look,'ManArm%d'%i,'Man',grip=.12,way=(s*.1,.95,-.3),palm=(-s,0,-.25),fore=True)
        head(j,look,'ManHead','Man')

@scene
def people():
    looks=[dict(coat='6f7f8f',legs='4a4f63',collar='c9a15a'),dict(coat='b5644a',legs='5f6f86',skirt=.2,apron='f0e6d0',knit=.002),dict(coat='8a6a9a',legs='6a5a4a',skirt=.2,shawl='d8c8a8',check='8a6a9a'),dict(coat='5f7f86',legs='4a4f63',pin='d9a63c',spots=[(.05,.2,.03,'d9a63c'),(-.08,.1,.035,'b8402f')])]
    for i,l in enumerate(looks):
        part('Room')
        stool((i*1.1-1.65,0,0),.5)
        painter((i*1.1-1.65,0,0),.25,.5,l,name='P%d'%i)

# What the father brings: the chest, his cap and the mug, and the mug of the girl. Each stands at the origin.
@scene
def things():
    sea,iron,rope='2f5a66','8a6a3c','c9ae7a'
    part('Chest')
    for i in range(3):
        y=.075+i*.13
        box((0,y,.2),(.84,.126,.04),tone(sea,shy(.09)),bevel=.007)
        box((0,y,-.2),(.84,.126,.04),tone(sea,shy(.09)),bevel=.007)
        for x in (-.41,.41):box((x,y,0),(.04,.126,.37),tone(sea,shy(.09)),bevel=.007)
    box((0,.012,0),(.88,.024,.46),tone(sea,.7))
    for i in range(3):box((0,.442,-.163+i*.163),(.9,.05,.16),tone('3a6b78',shy(.09)),bevel=.009)
    box((0,.408,0),(.86,.03,.44),tone(sea,.7))
    for x in (-.29,.29):
        for z in (-.228,.228):box((x,.215,z),(.055,.42,.012),iron,bevel=.004,kind=METAL)
        box((x,.471,0),(.055,.012,.5),iron,bevel=.004,kind=METAL)
        for z in (-.252,.252):box((x,.445,z),(.055,.06,.01),iron,bevel=.004,kind=METAL)
        for z in (-.2,0,.2):body([egg((x,.479,z),(.011,.006,.011))],dyed('c9a15a'),h=.004,target=40,kind=METAL)
    box((0,.40,.246),(.085,.12,.018),'c9a15a',bevel=.006,kind=METAL)
    box((0,.375,.258),(.014,.03,.006),DARK,kind=METAL)
    # An anchor in white paint, worn off.
    w='dcd6c0'
    stick((0.,.1,.2225),(0,.30,.2225),.007,w,n=6)
    tube([(-.075,.165,.2225),(-.055,.115,.2225),(0,.092,.2225),(.055,.115,.2225),(.075,.165,.2225)],.0065,w,6,soft=2)
    stick((-.045,.265,.2225),(.045,.265,.2225),.006,w,n=6)
    tube([(.018*cos(a),.318+.018*sin(a),.2225) for a in (i*tau/10 for i in range(11))],.005,w,5)
    for x in (-1,1):
        tube([(x*.43,.3,-.085),(x*.455,.27,-.06),(x*.462,.235,0),(x*.455,.27,.06),(x*.43,.3,.085)],.013,rope,8,soft=2)
        for z in (-.085,.085):box((x*.436,.3,z),(.018,.05,.035),DARK)
    part('Cap')
    lathe((0,0,0),[(0,.094,'27324a'),(0,.098,'27324a'),(.045,.099,'27324a'),(.047,.102,'c9a15a'),(.052,.102,'c9a15a')],26,caps=(False,False))
    body([egg((0,.078,-.004),(.128,.028,.126)),egg((0,.09,.05),(.09,.026,.06))],dyed('f1ece0',None,lambda p:creases(p,34.),.12),k=.03,h=.0075,bump=lambda p:.003*creases(p,34.),target=1100)
    def peak(u,v):
        a=(u-.5)*2.1
        r=.098+.062*v*cos((u-.5)*pi)**.6
        return (sin(a)*r*.98,.012-.034*v*v-.006*v,cos(a)*r),'1c2233' if v<.86 else '3a4560'
    web(peak,16,6,thick=.004)
    tube([(sin(a)*.104,.018,cos(a)*.104) for a in (-1.+i*.2 for i in range(11))],.0045,'d9a63c',6,METAL)
    body([egg((0,.045,.103),(.02,.022,.007)),egg((0,.062,.103),(.009,.01,.006))],dyed('d9a63c'),k=.006,h=.004,target=160,kind=METAL)
    for x in (-1,1):body([egg((x*.03,.046,.1),(.018,.006,.005),(0,x*16,x*20))],dyed('d9a63c'),h=.004,target=70,kind=METAL)
    part('Mug');mug((0,0,0),'5f83a8')
    part('Own');mug((0,0,0),'e8dcc4')

def tubes_of_paint(p,yaw,n=6,wide=.42,lid=True):
    with at(p,yaw):
        box((0,.018,0),(wide,.036,.24),'c79a62',bevel=.004)
        for z in (-.118,.118):box((0,.04,z),(wide,.05,.008),'b98a58')
        for x in (-1,1):box((x*wide/2,.04,0),(.008,.05,.24),'b98a58')
        if lid:box((0,.15,-.17),(wide,.24,.01),'b98a58',(-24,0,0))
        cs=['b8402f','d9a63c','3f6fa0','5f8f4a','f4efe0','7a4a80','3a3a40','d9723c']
        for i in range(n):
            x=-wide/2+.045+i*(wide-.09)/(n-1)
            tube([(x,.046,-.085),(x,.046,.0),(x,.045,.05),(x,.043,.085)],[.0155,.0155,.013,.003],'e6e4dc',8,METAL,flat=.8)
            tube([(x,.0462,-.06),(x,.0462,.012)],[.0163,.0163],cs[i%8],8,flat=.82)
            stick((x,.046,-.108),(x,.046,-.083),.008,cs[i%8],n=7)

# Between two milkings, on the bench of the yard: the places are those of the yard.
@scene
def bench():
    painter((-4.72,0,2.3),pi/2+.35,.42,dict(coat='8a6a9a',legs='6a5a4a',skirt=.17,shawl='d8c8a8'),bow=.1,hand_at=(.17,.36,-.3),tip=(.1,.5,-.52),left=(-.2,.24,-.36))
    part('Things')
    canvas((-5.3,1.,2.72),.84,(-20,62,0))
    # Two mugs and the paints on the chest, the chest itself is that of the father.
    mug((-5.65,.482,3.6),'5f83a8',yaw=.6);mug((-5.88,.482,3.83),'e8dcc4',yaw=2.4)
    tubes_of_paint((-5.63,.482,3.92),.9,5,.3,False)

# --- what rooms are made of ---
# Boards side by side from a corner, across u and along v, with dark gaps. With cut they are of different lengths.
def boards(o,u,v,wide,c,kind=ANY,cell=.17,cut=0.,differ=.06,gap=.004,dark=.45):
    o,u,v=V(o),V(u),V(v)
    n=u.cross(v).normalized()
    sheet(o-n*.006,u,v,tone(c,dark),.5)
    k=max(1,round(u.length/wide))
    a,b=u/k,v.normalized()
    for i in range(k):
        s,end=0.,v.length
        t=rng.uniform(.3,1.)*cut if cut else end
        while s<end-.001:
            e=min(end,s+t)
            if end-e<cut*.25:e=end
            q=a.normalized()*gap*.5
            sheet(o+a*i+q+b*(s+(gap*.5 if s else 0)),a-q*2,b*(e-s-(gap if e<end else 0)),tone(c,shy(differ)),cell,kind)
            s=e
            t=cut*shy(.3)

# A wall between two places on the floor, the room on its left hand. A hole (from, to, lower, upper) has a reveal as deep as deep.
def wall(a,b,low,high,c,hole=None,deep=.16,reveal='efe6d2',cell=.16,make=None):
    a,b=V((a[0],0,a[1])),V((b[0],0,b[1]))
    u=(b-a).normalized()
    y=V((0,1,0))
    long=(b-a).length
    n=u.cross(y)
    make=make or (lambda o,p,q:sheet(o,p,q,c,cell))
    put=lambda s0,s1,y0,y1:make(a+u*s0+y*y0,u*(s1-s0),y*(y1-y0)) if s1-s0>.001 and y1-y0>.001 else None
    if not hole:return put(0,long,low,high)
    s0,s1,y0,y1=hole
    put(0,s0,low,high);put(s1,long,low,high);put(s0,s1,low,min(y0,high));put(s0,s1,max(y1,low),high)
    if low>y0:return
    p=lambda s,h:a+u*s+y*h
    back=-n*deep
    sheet(p(s0,y0),u*(s1-s0),back,reveal,cell);sheet(p(s1,y1),-u*(s1-s0),back,reveal,cell)
    sheet(p(s0,y0)+back,-back,y*(y1-y0),reveal,cell,flip=False)
    sheet(p(s1,y0),back,y*(y1-y0),reveal,cell)

# Real walls behind the painted ones, or the sun gets through at the corners. The holes are those of the back wall and of the left one.
def solid_walls(x0,x1,z0,z1,h,win,side,t=.15):
    c,g='b8ac98',.012
    def slab(a,b):
        a,b=V(a),V(b)
        if min(b-a)>.001:box((a+b)/2,b-a,c,bevel=.001,cell=3.,kind=ANY)
    slab((x0-t,h+g,z0-t),(x1+t,h+g+t,z1+t));slab((x0-t,-g-t,z0-t),(x1+t,-g,z1+t));slab((x1+g,-t,z0-t),(x1+g+t,h+t,z1+t));slab((x0-t,-t,z1+g),(x1+t,h+t,z1+g+t))
    for (p,q,y0,y1),make in ((win,lambda a,b,l,u:slab((a,l,z0-g-t),(b,u,z0-g))),(side,lambda a,b,l,u:slab((x0-g-t,l,a),(x0-g,u,b)))):
        e0,e1=(x0-t,x1+t) if q is win[1] else (z0-t,z1+t)
        make(e0,p-g,-t,h+t);make(q+g,e1,-t,h+t);make(p-g,q+g,-t,y0-g);make(p-g,q+g,y1+g,h+t)

# Flat things on the walls are a part of their own: they leave no shade in the baked light, see the end of this file.
def flat_part():
    old=current()
    if 'Frames' in PARTS:back_to(PARTS['Frames'])
    else:part('Frames')
    return old

# The rail over the panels and the board along the floor.
def rails(a,b,low,c):
    old=flat_part()
    u=V((b[0],0,b[1]))-V((a[0],0,a[1]))
    n=u.normalized().cross(V((0,1,0)))
    m=V((a[0]+b[0],0,a[1]+b[1]))/2
    along=abs(u.x)>.1
    box(m+n*.012+V((0,low+.01,0)),(u.length,.05,.03) if along else (.03,.05,u.length),c,kind=X if along else Z)
    box(m+n*.012+V((0,.06,0)),(u.length,.12,.026) if along else (.026,.12,u.length),c,kind=X if along else Z)
    back_to(old)

# The frame in the hole of a back wall at z, with n lights side by side and a bar across them at the share bar.
def window(x0,x1,y0,y1,z,n,c,bar=None,sill=.12):
    for x in (x0+.03,x1-.03):box((x,(y0+y1)/2,z-.06),(.06,y1-y0,.07),c,kind=Y)
    for y in (y0+.03,y1-.03):box(((x0+x1)/2,y,z-.06),(x1-x0-.12,.06,.07),c,kind=X)
    for i in range(1,n):box((x0+(x1-x0)*i/n,(y0+y1)/2,z-.06),(.045,y1-y0-.12,.06),c,kind=Y)
    if bar:box(((x0+x1)/2,y0+(y1-y0)*bar,z-.06),(x1-x0-.12,.032,.045),c,kind=X)
    # The trim round it and the board under it.
    for x in (x0-.045,x1+.045):box((x,(y0+y1)/2,z+.012),(.09,y1-y0+.09,.026),tone(c,.97),kind=Y)
    box(((x0+x1)/2,y1+.055,z+.016),(x1-x0+.26,.11,.034),tone(c,.97),kind=X)
    box(((x0+x1)/2,y0-.015,z+sill/2-.02),(x1-x0+.24,.03,sill),c,kind=X,bevel=.008)

def curtain(x0,x1,y0,y1,z,c,folds=6,deep=.035,tie=None,stripe=None):
    def f(u,v):
        pull=1.
        if tie:pull=1-.55*exp(-((v-tie)/.22)**2)
        a=x0+(x1-x0)*(u*pull)
        w=sin(u*folds*tau+1.2*v)*deep*(.55+.45*(1-v))
        col=tone(c,1+.10*sin(u*folds*tau+1.2*v+.6))
        if stripe and .06<v<.11:col=tone(stripe,1+.1*sin(u*folds*tau))
        return (a,y0+(y1-y0)*v+.008*sin(u*folds*tau)*(1-v),z+w),col
    web(f,folds*8,12,thick=.003,flip=x1<x0)

def papers(p,n,yaw=0.,size=(.21,.297),spread=6.):
    for i in range(n):
        box((p[0]+rng.uniform(-.006,.006),p[1]+.003+i*.004,p[2]+rng.uniform(-.006,.006)),(size[0],.0035,size[1]),['f6f0e0','efe6d0','f9f5ea'][i%3],(0,yaw+rng.uniform(-spread,spread),0),bevel=.001,kind=ANY)
def scribble(p,yaw,lines,wide=.15,c='5a5f78'):
    with at(p,radians(yaw)):
        for i in range(lines):
            z=-.09+i*.02
            w=wide*(1. if i<lines-1 else .55)
            tube([(-wide/2+w*t/9,0,z+.002*sin(t*2.7+i*3)) for t in range(10)],.0011,c,4,flat=.4)
def book(p,size,yaw,c):
    w,h,d=size
    with at(p,radians(yaw)):
        box((0,h/2,0),(w-.012,h-.008,d-.01),'efe4c8',bevel=.001)
        for y in (.003,h-.003):box((0,y,0),(w,.006,d),c,bevel=.002)
        box((-w/2+.002,h/2,0),(.007,h,d),tone(c,.9),bevel=.002)
def pot(p,r,h,c='b8623c'):
    lathe(p,[(0,0,c),(0,r*.7,c),(h*.8,r*.95,tone(c,1.06)),(h*.8,r*1.1,tone(c,1.06)),(h,r*1.12,c),(h,r*.98,'4a3426'),(h*.9,r*.95,'4a3426'),(h*.9,0,'4a3426')],16,caps=(False,False))
def jar(p,r,h,c,n=16):lathe(p,[(0,0,c),(0,r*.9,c),(h*.08,r,c),(h*.75,r,c),(h*.9,r*.84,tone(c,1.08)),(h,r*.9,tone(c,1.08)),(h,r*.8,tone(c,.6)),(h*.5,r*.8,tone(c,.45)),(h*.5,0,tone(c,.45))],n,caps=(False,False))
def brushes(p,h,n,seed=1,wide=.05):
    r=np.random.default_rng(seed)
    p=V(p)
    for i in range(n):
        a=i*2.4
        top=p+V((sin(a)*wide,h*r.uniform(.85,1.15),cos(a)*wide*.7))
        low=p+V((-sin(a)*wide*.25,.01,-cos(a)*wide*.25))
        d=(top-low)
        stick(low,low+d*.72,.0042,['b9783c','8a4a2c','d9a63c','3f6f86'][i%4],.0052,7)
        stick(low+d*.72,low+d*.82,.0055,'c9cdd0',.0065,7,METAL)
        tube([low+d*.82,low+d*.9,top],[.0065,.0085,.0012],['4a3028','b9965a','3a2a28'][i%3],7)
# A picture with its frame: the middle, the size, how it is turned, the colour and the breadth of the wood.
def framed(name,c,w,h,rot=(0,0,0),wood=WOOD,edge=.03,spot=(0,0,1,1),deep=.028):
    r,c=turn(rot),V(c)
    picture(name,c+r@V((-w/2,-h/2,.004)),r@V((w,0,0)),r@V((0,h,0)),spot)
    old=flat_part()
    for s in (-1,1):
        box(c+r@V((0,s*(h/2+edge/2),0)),(w+edge*2,edge,deep),wood,rot,bevel=min(.006,edge*.25),cell=.4)
        box(c+r@V((s*(w/2+edge/2),0,0)),(edge,h,deep),wood,rot,bevel=min(.006,edge*.25),cell=.4)
    box(c+r@V((0,0,-deep*.4)),(w+edge,h+edge,.006),PALE,rot,cell=.5)
    back_to(old)
# The labels of art/Labels.webp, four in a row, three rows.
LABEL=lambda i:(i%4/4,i%12//4/3,.25,1/3)

# Where the sun stands in a room turned by yaw, at this share of the day, see azimuth and altitude in scripts/daylight.gd.
def sunlight(t,yaw):
    h=[0.,.12,.30,.50,.72,.90,1.]
    a,e=(radians(np.interp(t,h,k)) for k in ([20.,41.,84.,128.,150.,164.,172.],[10.,23.,42.,52.,33.,12.,3.]))
    v=M.Rotation(-yaw,3,'Y')@V((cos(a)*cos(e),sin(e),sin(a)*cos(e)))
    return tuple(v)
def outdoors(name,f):
    old=current()
    part(name).out=True
    f()
    back_to(old)

# The wood behind the picture she signs, the picture itself comes in the game: the same place, breadth and lean as in CANVAS there.
def canvas(c,w,rot=(0,0,0),edge=0.,wood='efe6d2'):
    r=turn(rot)
    box(V(c)-r@V((0,0,.012)),(w+edge*2,w*2/3+edge*2,.02),wood,rot,bevel=.003)

# The office of a big farm on the upper floor: the window looks down into the yard, where the tanks have her label.
OFFICE=(.16,pi/2)
@scene
def office():
    part('Room')
    x0,x1,z0,z1,h=-3.2,3.,-1.3,5.,3.15
    win=(-2.7,2.3,.95,2.88)
    side=(1.6,4.6,.8,2.3) # the window on the left nobody sees, the sun comes through it
    boards((x0,0,z1),(x1-x0,0,0),(0,0,z0-z1),.17,'a9794a',Z,cut=2.2)
    plaster,green='f1e6cc','8fa08a'
    low=.88
    trim='f0e8d6'
    solid_walls(x0,x1,z0,z1,h,win,side)
    pan=lambda o,p,q:boards(o,p,q,.13,green,Y,.3,differ=.035,dark=.7)
    for a,b,hole in (((x0,z0),(x1,z0),(win[0]-x0,win[1]-x0,win[2],win[3])),((x0,z1),(x0,z0),(z1-side[1],z1-side[0],side[2],side[3])),((x1,z0),(x1,z1),None),((x1,z1),(x0,z1),None)):
        wall(a,b,low,h,plaster,hole)
        wall(a,b,0,low,green,hole if hole and hole[2]<low else None,make=pan)
        rails(a,b,low,trim)
    sheet((x0,h,z0),(x1-x0,0,0),(0,0,z1-z0),'f0eada',.25)
    for z in (.1,1.9,3.7):box(((x0+x1)/2,h-.07,z),(x1-x0,.16,.15),'8a6440',kind=X)
    window(*win,z0,6,'f4eddc',.72)
    # The desk along the window: a thick top on three blocks of drawers.
    for i in range(4):box((-.2,.748,-1.0+i*.25),(4.6,.05,.246),tone('8a5a38',shy(.06)),bevel=.008,kind=X)
    for x in (-2.2,-.95,1.8):
        box((x,.365,-.62),(.54,.71,.86),'6d4630',cell=.3)
        for y in (.17,.395,.61):
            box((x,y,-.182),(.47,.19,.02),'7d5238',bevel=.006,kind=X)
            lathe((x,y,-.172),[(0,.008,'c9a15a'),(.012,.009,'c9a15a'),(.018,.017,'c9a15a'),(.026,.014,'c9a15a'),(.028,0,'c9a15a')],10,(90,0,0),METAL,(False,False))
    y=.775
    papers((-1.75,y,-.5),7,12);scribble((-1.75,y+.032,-.5),12,8)
    papers((-1.42,y,-.72),3,-20);book((-2.2,y,-.62),(.24,.035,.32),-8,'7a3a34');book((-2.18,y+.035,-.6),(.22,.028,.3),6,'3f5f70')
    tubes_of_paint((-.86,y,-.38),.24,7,.44)
    stick((-.62,y+.008,-.2),(-.44,y+.008,-.3),.005,'b9783c',n=6)
    mug((.52,y,-.32),'5f83a8','4a2e1c',yaw=.5)
    jar((-2.42,y,-.3),.045,.11,'c9d0c8');brushes((-2.42,y+.02,-.3),.2,5,4,.035)
    # The telephone.
    with at((1.42,y,-.5),-.3):
        body([egg((0,.045,0),(.115,.05,.095)),egg((0,.03,.03),(.115,.035,.08))],dyed('26323c'),k=.03,h=.008,target=420,kind=METAL)
        lathe((0,.075,.035),[(0,.055,'e8e0cc'),(.008,.052,'e8e0cc'),(.009,.018,'c9a15a'),(.011,0,'c9a15a')],18,(38,0,0),caps=(False,False))
        tube([(-.115,.115,-.01),(-.1,.135,-.01),(0,.145,-.01),(.1,.135,-.01),(.115,.115,-.01)],[.026,.022,.015,.022,.026],'26323c',10,METAL,2)
    # A cup of the show, and the calendar cow.
    lathe((1.98,y,-.82),[(0,.05,'5c3d28'),(.03,.045,'5c3d28'),(.031,.02,'d9b04c'),(.07,.012,'d9b04c'),(.1,.05,'d9b04c'),(.17,.062,'e8c868'),(.18,.066,'e8c868'),(.175,.05,'9a7830'),(.12,.0,'9a7830')],18,kind=METAL,caps=(True,False))
    for s in (-1,1):tube([(1.98+s*.06,y+.165,-.82),(1.98+s*.1,y+.15,-.82),(1.98+s*.085,y+.11,-.82),(1.98+s*.05,y+.105,-.82)],.0055,'d9b04c',6,METAL,2)
    # The crate for bottles that holds the canvas, and the sheet that lay over it.
    for z in (-.9,-.54):
        for yy in (.83,.94,1.05):box((0,yy,z),(.64,.085,.018),tone('c99a5a',shy(.07)),kind=X)
    for x in (-.31,.31):
        for yy in (.83,.94,1.05):box((x,yy,-.72),(.018,.085,.34),tone('c99a5a',shy(.07)),kind=Z)
        for z in (-.88,-.56):box((x*.94,.94,z),(.03,.32,.03),'a87a42',kind=Y)
    box((0,.8,-.72),(.6,.02,.34),'a87a42')
    drape((-1.75,.05,.55),(1.5,0,.35),(.1,1.05,.75),(52,44),lambda u,v:'f3efe4',[((-1.1,.05,1.0),(.3,.1,.24))],frames=75,stiff=.25)
    canvas((0,1.53,-.62),1.2,(-7,0,0))
    # The cabinet of files and what stands on it.
    with at((2.62,0,.55),0):
        box((0,.68,0),(.66,1.32,.62),'7f949c',bevel=.012,kind=METAL)
        for i in range(4):
            yy=.2+i*.32
            box((0,yy,.315),(.6,.295,.02),'8ba1a9',bevel=.006,kind=METAL)
            box((0,yy+.05,.34),(.16,.022,.026),'d8dcde',bevel=.005,kind=METAL)
            box((0,yy+.1,.328),(.11,.045,.006),'f4efe0')
        pot((-.12,1.34,.02),.1,.16)
        for i in range(17):
            a=i*2.4
            l=.16+.05*(i%3)
            o=V((-.12,1.48,.02))
            d=V((sin(a),.95-.045*i,cos(a))).normalized()
            e=d.cross(V((0,1,0))).normalized()
            g=tone('5f8a4c',shy(.16))
            tip=o+d*l-V((0,.03+.002*i,0))
            mid=o+d*l*.55+V((0,.02,0))
            add([o,mid+e*.036,tip,mid-e*.036],[[0,1,2,3],[3,2,1,0]],[g,tone(g,.8)],ANY)
        book((.17,1.34,0),(.2,.05,.3),84,'a8623a');book((.17,1.39,.01),(.18,.04,.27),95,'3f5f70')
    # The first of the labels in its frame, the plan of the pastures, the boots.
    framed('Labels',(2.985,1.78,2.0),.5,.625,(0,-90,0),'8a5a34',.045,LABEL(0))
    for s in (-1,1):
        with at((2.72,0,1.25+s*.09),-1.25):
            tube([(0,.38,.03),(0,.2,.02),(0,.08,.01),(0,.05,-.03),(0,.045,-.13),(0,.04,-.17)],[.062,.055,.052,.055,.046,.026],'4a6a4c',10,soft=2)
            box((0,.012,-.05),(.085,.024,.27),'33422f',bevel=.008)
    # The lamp under the ceiling, off by day.
    stick((-.2,2.45,.6),(-.2,h,.6),.006,'3a3a40',n=6)
    lathe((-.2,2.3,.6),[(0,.2,'4f7a6a'),(.01,.2,'4f7a6a'),(.09,.1,'4f7a6a'),(.16,.04,'4f7a6a'),(.18,0,'4f7a6a')],20,caps=(False,False))
    lathe((-.2,2.3,.6),[(.002,.19,'f3ead2'),(.085,.094,'f3ead2'),(.15,.03,'f3ead2')],20,caps=(False,True))
    stool((.62,0,.55),.62,'8a5a34')
    painter((.62,0,.55),.25,.62,dict(coat='6f8296',legs='4a5068',collar='c9a15a',shoes='4a6a4c',glasses='c9a15a'),bow=.12,tip=(-.02,.56,-.82))
    # The yard, its zero is 4.4 metres under the floor.
    def yard():
        g=-4.4
        sheet((-16,g+.05,-4.5),(34,0,0),(0,0,-19),'cbb58c',1.6)
        steel='e6ebea'
        for i in range(5):
            x,z=-7.4+i*3.2,-12.5
            lathe((x,g,z),[(.5,1.2,'a9b4b8'),(.62,1.32,steel),(2.4,1.32,steel),(2.43,1.345,'c3ccce'),(2.5,1.345,'c3ccce'),(2.53,1.32,steel),(4.6,1.32,steel),(4.63,1.345,'c3ccce'),(4.7,1.345,'c3ccce'),(4.73,1.32,steel),(6.0,1.32,steel),(6.25,1.12,'d5dddd'),(6.42,.7,'d5dddd'),(6.5,.2,'b8c4c6'),(6.62,.2,'b8c4c6'),(6.63,0,'b8c4c6')],28,kind=METAL,caps=(True,False))
            for k in range(6):
                a=k*tau/6+.3
                stick((x+cos(a)*1.1,g,z+sin(a)*1.1),(x+cos(a)*1.1,g+.7,z+sin(a)*1.1),.09,'8a979c',n=8)
            # A ladder at the side.
            for s in (-.18,.18):stick((x+1.34,g+.4,z+.3+s),(x+1.34,g+6.3,z+.3+s),.025,'8a979c',n=6)
            for k in range(18):stick((x+1.34,g+.6+k*.32,z+.12),(x+1.34,g+.6+k*.32,z+.48),.016,'8a979c',n=5)
            def curve(u,v,x=x,z=z):
                a=pi/2+.62-u*1.24
                return V((x+cos(a)*1.335,g+2.9+v*2.05,z+sin(a)*1.335))
            picture('OutLabels',(0,0,0),(1.64,0,0),(0,2.05,0),LABEL(0),True,.2,curve)
        for i in range(4):stick((-7.4+i*3.2,g+1.2,-12.5),(-4.2+i*3.2,g+1.2,-12.5),.07,'b87a4a',n=8,kind=METAL)
        # Long red barns behind, one row after the other, up to the woods.
        for r in range(4):
            for i in range(7):
                x,z=(i-3)*9.6+(r%2)*3.4-2,-27-r*13.5
                w,d,y=6.6,9.,g+(0,.3,.5,.6)[r]
                red=tone('b0402e',shy(.06))
                box((x,y+1.4,z),(w,2.8,d),red,cell=2.,bevel=.04,kind=Y)
                for s in (-1,1):
                    web(lambda u,v,s=s:((x+s*(w/2+.35)*(1-v),y+2.62+v*2.0,z-d/2-.4+(d+.8)*u),tone('4b5a68',1+.05*sin(u*40)*sin(v*30))),8,4,thick=.12,flip=s<0)
                add([V((x-w/2,y+2.8,z+d/2)),V((x+w/2,y+2.8,z+d/2)),V((x,y+4.62,z+d/2))],[[0,1,2]],[red])
                box((x,y+1.25,z+d/2+.05),(2.3,2.5,.08),'f0e6d0',bevel=.02);box((x,y+1.2,z+d/2+.09),(2.,2.3,.06),tone(red,.85),bevel=.02)
                for s in (-1,1):box((x,y+1.2,z+d/2+.13),(.16,2.95,.04),'f0e6d0',(0,0,s*41),bevel=.01)
                box((x,y+3.35,z+d/2+.05),(.8,.7,.08),'f0e6d0',bevel=.02);box((x,y+3.35,z+d/2+.09),(.6,.5,.06),'5c3d38',bevel=.01)
                for s in (-1,1):box((x+s*w/2,y+1.4,z+d/2+.03),(.22,2.8,.12),'f0e6d0',bevel=.02)
                for s in (-1,1):
                    a=V((x+s*(w/2+.35),y+2.6,z+d/2+.42))
                    box((a+V((x,y+4.62,z+d/2+.42)))/2,(3.95,.2,.08),'f0e6d0',(0,0,-s*29.5),bevel=.02)
        # A white fence along the yard.
        for i in range(17):box((-16+i*2.1,g+.55,-20.5),(.12,1.1,.12),'f0e8d6',bevel=.01)
        for yy in (.45,.9):box((0.8,g+yy,-20.5),(34,.13,.05),'f0e8d6',bevel=.01,cell=2.)
    outdoors('Yard',yard)
    s=sunlight(*OFFICE)
    return dict(sky=(1.9,2.2,2.55),lamps=[('sun',s,'ffe3bd',1.05)],spp=128,bounce=2.2)

# The same house, a kitchen as large as they had always wanted it. All labels she has drawn hang there. The window looks at the barn.
KITCHEN=(.7,1.08)
@scene
def kitchen():
    part('Room')
    x0,x1,z0,z1,h=-3.4,3.4,-1.5,5.,2.85
    win=(.42,3.05,.95,2.4)
    side=(.3,2.9,.75,2.35)
    boards((x0,0,z1),(x1-x0,0,0),(0,0,z0-z1),.16,'b5793f',Z,cut=2.4,differ=.08)
    plaster,lower='f1e2bd','7fa6b0'
    low=.86
    trim='f4ead2'
    solid_walls(x0,x1,z0,z1,h,win,side)
    pan=lambda o,p,q:boards(o,p,q,.12,lower,Y,.3,differ=.03,dark=.75)
    for a,b,hole in (((x0,z0),(x1,z0),(win[0]-x0,win[1]-x0,win[2],win[3])),((x0,z1),(x0,z0),(z1-side[1],z1-side[0],side[2],side[3])),((x1,z0),(x1,z1),None),((x1,z1),(x0,z1),None)):
        wall(a,b,low,h,plaster,hole)
        wall(a,b,0,low,lower,hole if hole and hole[2]<low else None,make=pan)
        rails(a,b,low,trim)
    sheet((x0,h,z0),(x1-x0,0,0),(0,0,z1-z0),'f3e8cd',.25)
    for x in (-2.3,-.75,.8,2.35):box((x,h-.09,(z0+z1)/2),(.15,.18,z1-z0),'8f623a',kind=Z)
    window(*win,z0,2,'eef0e6',.5,.2)
    # Curtains with a red hem, geraniums on the board.
    stick((.12,2.56,-1.42),(3.32,2.56,-1.42),.013,'8a5a34',n=8)
    curtain(.16,.74,.9,2.56,-1.41,'fbf3de',5,.035,.42,'c9402f');curtain(3.3,2.76,.9,2.56,-1.41,'fbf3de',5,.035,.42,'c9402f')
    for x,k in ((1.12,3),(2.42,5)):
        pot((x,.955,-1.37),.075,.13);bunch((x,1.07,-1.37),9,.13,.2,['d9483c','e0705c'],'5c8a42',k,.03)
    # Her labels, ten here and four on the other wall.
    for i in range(10):framed('Labels',(-3.02+(i%5)*.68,2.24 if i<5 else 1.5,-1.478),.42,.525,(0,0,0),['8a5a34','4a4452','c9a15a'][i%3],.026,LABEL((0,1,3,5,2, 6,4,9,7,8)[i]))
    for i in range(4):framed('Labels',(3.378,1.88,-.72+i*.82),.42,.525,(0,-90,0),['8a5a34','4a4452'][i%2],.026,LABEL((10,11,4,0)[i]))
    # The table with a cloth over one end.
    for i in range(5):box((-.1,.755,-.75+i*.2),(3.,.05,.196),tone('b0743c',shy(.07)),bevel=.009,kind=X)
    for x in (-1.42,1.22):
        for z in (-.72,.02):lathe((x,0,z),[(0,.034,'8a5a30'),(.05,.042,'8a5a30'),(.1,.03,'8a5a30'),(.42,.045,'8a5a30'),(.56,.034,'8a5a30'),(.6,.05,'8a5a30'),(.73,.05,'8a5a30')],14)
    for z in (-.72,.02):box((-.1,.68,z),(2.6,.1,.03),'9a6636',kind=X)
    for x in (-1.42,1.22):box((x,.68,-.35),(.03,.1,.7),'9a6636',kind=Z)
    y=.782
    # A small easel on the table.
    canvas((-.5,1.23,-.5),1.15,(-8,0,0))
    for s in (-1,1):stick((-.5+s*.3,y,-.47),(-.5+s*.05,1.8,-.62),.013,'9a6636',.01,7)
    stick((-.5,y,-.86),(-.5,1.78,-.63),.012,'9a6636',.01,7);box((-.5,.83,-.45),(.78,.03,.06),'9a6636',(-8,0,0))
    jar((-1.18,y,-.22),.05,.13,'e8dcc4');brushes((-1.18,y+.02,-.22),.23,6,2,.045)
    tubes_of_paint((-1.02,y,.0),-.15,6,.36,False)
    lathe((-.62,y,-.02),[(0,0,'f4efe4'),(0,.1,'f4efe4'),(.012,.115,'f4efe4'),(.014,.108,'e8e0d0'),(.006,.1,'e8e0d0'),(.005,0,'e8e0d0')],20,caps=(False,False))
    for i,c in enumerate(['b8402f','3f6fa0','d9a63c','5f8f4a','f8f4ea']):body([egg((-.62+.065*cos(i*1.25),y+.01,-.02+.065*sin(i*1.25)),(.02,.008,.017),(0,i*50,0))],dyed(c),h=.005,target=70)
    mug((.56,y,-.16),'5f83a8',yaw=-.6)
    body([egg((1.02,y+.055,-.42),(.16,.07,.085),(0,18,0))],lambda p,w:np.where((np.sin(p[:,0]*62+p[:,2]*18)>.75)[:,None],np.array(rgb('ecd0a0')),np.array(rgb('b56e36'))),h=.01,target=560)
    box((1.02,y+.008,-.42),(.44,.018,.24),'9a6636',(0,18,0));bottle((.72,y,-.52),.27,.043,'dfe8e4','c9402f','f8f3e6')
    chair((1.55,0,.55),-2.2,'9a6636')
    # The range with its kettle.
    e='3f6472'
    with at((-2.86,0,.75)):
        box((0,.44,0),(.95,.8,1.25),e,bevel=.02,kind=METAL)
        box((0,.86,0),(1.0,.045,1.3),'3a4046',bevel=.01,kind=METAL)
        for z in (-.31,.31):
            box((.48,.5,z),(.03,.46,.52),tone(e,1.12),bevel=.012,kind=METAL);stick((.53,.7,z-.2),(.53,.7,z+.2),.013,'d8dcde',n=8,kind=METAL)
            lathe((0,.883,z),[(0,.17,'2c3136'),(.008,.165,'2c3136'),(.009,0,'2c3136')],20,kind=METAL,caps=(False,False))
        for k in range(5):lathe((.49,.8,-.44+k*.22),[(0,.026,'f0e8d6'),(.03,.023,'f0e8d6'),(.032,0,'f0e8d6')],12,(0,0,-90),caps=(False,False))
        lathe((-.02,.892,-.3),[(0,.12,'d9683c'),(.03,.135,'d9683c'),(.13,.105,'d9683c'),(.16,.06,'d9683c'),(.175,.05,'d9683c'),(.18,.012,'3a3036'),(.2,.02,'3a3036'),(.215,0,'3a3036')],20,kind=METAL,caps=(False,False))
        tube([(.08,.96,-.3),(.17,1.0,-.3),(.2,1.06,-.3)],[.022,.016,.012],'d9683c',8,METAL,1);tube([(-.02,1.03,-.41),(-.02,1.14,-.38),(-.02,1.17,-.3),(-.02,1.14,-.22),(-.02,1.03,-.19)],.009,'3a3036',7,ANY,2)
        lathe((.0,.89,.31),[(0,.15,'8fa7ae'),(.16,.155,'8fa7ae'),(.17,.165,'8fa7ae'),(.17,.15,'6f858c'),(.13,.145,'b5653a'),(.13,0,'b5653a')],20,kind=METAL,caps=(False,False))
    # The long low cupboard: bottles, a bowl of eggs, flowers.
    with at((3.05,0,.55)):
        box((0,.43,0),(.62,.78,2.7),'86aab2',bevel=.012);box((-.02,.85,0),(.7,.045,2.78),'b98a58',bevel=.01,kind=Z);box((.02,.03,0),(.56,.06,2.66),'56757e')
        for i in range(5):
            z=-1.07+i*.535
            box((-.318,.42,z),(.02,.66,.48),'93b6be',bevel=.006,kind=Y);box((-.332,.42,z),(.014,.5,.33),'82a6ae',bevel=.004,kind=Y)
            lathe((-.33,.5,z+.17*(1 if i%2 else -1)),[(0,.008,'c9a15a'),(.012,.009,'c9a15a'),(.02,.017,'c9a15a'),(.028,0,'c9a15a')],10,(0,0,90),METAL,(False,False))
        for i in range(4):bottle((.05,.873,-1.05+i*.16),.27,.043,'dfe8e4',['c9402f','5f83a8'][i%2],'f8f3e6')
        lathe((-.02,.873,-.2),[(0,.06,'f4efe4'),(.02,.09,'f4efe4'),(.09,.16,'f4efe4'),(.1,.165,'5f83a8'),(.095,.15,'e2dccc'),(.04,.08,'e2dccc'),(.035,0,'e2dccc')],22,caps=(False,False))
        for i in range(7):body([egg((-.02+.07*cos(i*.9)*(i>0),.93+.012*(i%2)+.03*(i==0),-.2+.07*sin(i*.9)*(i>0)),(.024,.024,.031),(i*20,i*50,0))],dyed(['e6b98e','f2dcc0','d99f72'][i%3]),h=.0065,target=90)
        lathe((.02,.873,.42),[(0,.06,'c9a15a'),(.06,.08,'c9a15a'),(.15,.055,'d9b46c'),(.2,.065,'d9b46c'),(.2,.055,'6a5028'),(.1,0,'6a5028')],18,caps=(False,False));bunch((.02,1.04,.42),15,.17,.26,['f4efe4','8d7ab0','e0a83a','d9723c'],seed=8,size=.03)
        book((.0,.873,.95),(.22,.04,.3),12,'a8503a');book((.0,.913,.95),(.2,.03,.27),-6,'d9b46c')
    # Pans over the range, a towel, the lamp.
    lathe((-.35,1.98,1.),[(0,.22,'d9683c'),(.012,.225,'d9683c'),(.1,.11,'d9683c'),(.17,.04,'d9683c'),(.2,0,'d9683c')],22,caps=(False,False));lathe((-.35,1.98,1.),[(.002,.215,'fbeec8'),(.095,.104,'fbeec8'),(.16,.03,'fbeec8')],22,caps=(False,True))
    stick((-.35,2.18,1.),(-.35,h,1.),.006,'3a3a40',n=6)
    # A rug of rags in rings.
    for i in range(9):
        a,b=i/9,(i+1)/9
        c=['c9604a','f0e2c0','5f83a8','e0b45c'][i%4]
        web(lambda u,v,a=a,b=b,c=c:((.35+sin(u*tau)*1.15*(a+(b-a)*v),.012-.004*(v>.9)*(b>.99),1.15+cos(u*tau)*.8*(a+(b-a)*v)),tone(c,1+.08*sin(u*150))),40,1,flip=True)
    stool((.1,0,.75),.55,'9a6636')
    painter((.1,0,.75),.25,.55,dict(coat='bf6248',legs='5a6a84',skirt=.2,apron='f4ecd8',knit=.0018,shoes='5a3a2c'),bow=.13,tip=(-.12,.42,-.86))
    # The girl who leads the cow, she has the halter in her hand.
    walker('Kid',(0,0,0),0,dict(coat='e08a3c',legs='4f688c',hair='8a4a22',style='pony',short=True,shoes='5a4a34',collar='f4ecd8'),k=.97)
    for k,p in PARTS.items():p.out=p.out or k.startswith('Kid')
    return dict(sky=(3.1,3.3,3.5),lamps=[('sun',sunlight(*KITCHEN),'ffdca0',1.05)],spp=128,bounce=3.)

# The wood of an easel for a canvas with this middle and lean.
def easel(x,z,low,top,c='a87440'):
    for s in (-1,1):stick((x+s*.36,0,z+.07),(x+s*.05,top,z-.19),.017,c,.013,8)
    stick((x,0,z-.62),(x,top-.1,z-.21),.016,c,.013,8)
    box((x,low-.02,z+.04),(.86,.035,.075),c,kind=X);box((x,low-.002,z+.072),(.86,.02,.012),c,kind=X)
    box((x,low-.3,z+.07),(.52,.03,.022),c,kind=X)
    box((x,top-.03,z-.18),(.16,.05,.03),c,kind=X)
    for s in (-1,1):body([egg((x+s*.21,low-.02,z+.085),(.016,.016,.01))],dyed('c9a15a'),h=.006,target=50,kind=METAL)

# An attic over the roofs of a city, it rains. Her farm is on all walls.
@scene
def attic():
    part('Room')
    z0,z1,a,ridge=-1.3,5.4,radians(44),3.42
    edge,low=3.1,1.
    up=V((-cos(a),sin(a),0))
    long=(ridge-low)/sin(a)
    top=edge-long*cos(a)
    plaster='e4d6ba'
    boards((-edge,0,z1),(2*edge,0,0),(0,0,z0-z1),.2,'9a6c44',Z,cut=2.2,differ=.09)
    # The gable wall of planks painted white, low walls, the slopes with their rafters.
    n=31
    for i in range(n):
        x0,x1=-edge+i*.2,-edge+(i+1)*.2
        h=lambda x:min(ridge,low+(edge-abs(x))*tan(a))
        k=max(1,ceil(max(h(x0),h(x1))/.17))
        c=tone(plaster,shy(.03))
        for j in range(k):
            q=[V((x0+.002,h(x0)*j/k,z0)),V((x1-.002,h(x1)*j/k,z0)),V((x1-.002,h(x1)*(j+1)/k,z0)),V((x0+.002,h(x0)*(j+1)/k,z0))]
            add(q,[[0,1,2,3]],[c],Y)
    sheet((-edge,0,z0-.006),(2*edge,0,0),(0,ridge,0),tone(plaster,.6),.5)
    sheet((-edge,0,z1),(0,0,z0-z1),(0,low,0),plaster);sheet((edge,0,z0),(0,0,z1-z0),(0,low,0),plaster)
    sheet((edge,0,z1),(-2*edge,0,0),(0,ridge,0),plaster,.4)
    left=V((cos(a),sin(a),0))
    sheet(V((-edge,low,z1))-left*.12,(0,0,z0-z1-.15),left*(long+.12),plaster)
    sheet((-top-.03,ridge,z1),(0,0,z0-z1-.15),(2*top+.06,0,0),plaster)
    # The right slope with the window: from here up the slope and along z.
    foot=V((edge,low,0))
    s0,s1,w0,w1=.62,2.18,-.75,1.9
    slope=lambda p,q,k,l:sheet(foot+up*p+V((0,0,k)),(0,0,l-k),up*(q-p),plaster)
    slope(-.12,s0,z0-.15,z1);slope(s1,long+.02,z0-.15,z1);slope(s0,s1,z0-.15,w0);slope(s0,s1,w1,z1)
    out=V((sin(a),cos(a),0))
    white='f4f0e4'
    corner=lambda p,k,d=0.:foot+up*p+V((0,0,k))+out*d
    sheet(corner(s0,w0),(0,0,w1-w0),out*.2,white);sheet(corner(s1,w1),(0,0,w0-w1),out*.2,white)
    sheet(corner(s1,w0),up*(s0-s1),out*.2,white);sheet(corner(s0,w1),up*(s1-s0),out*.2,white)
    for p in (s0+.03,s1-.03):box(corner(p,(w0+w1)/2,.14),(.06,.06,w1-w0),white,(0,0,-44),kind=Z)
    for k in (w0+.03,(w0+w1)/2,w1-.03):box(corner((s0+s1)/2,k,.14),(s1-s0,.055,.055),white,(0,0,-44),kind=ANY)
    for p in (s0-.05,s1+.05):box(corner(p,(w0+w1)/2,-.012),(.1,.026,w1-w0+.2),white,(0,0,-44),kind=Z)
    for k in (w0-.05,w1+.05):box(corner((s0+s1)/2,k,-.012),(s1-s0,.026,.1),white,(0,0,-44),kind=ANY)
    picture('Glass',corner(s0,w0,.15),V((0,0,w1-w0)),up*(s1-s0),(0,0,w1-w0,s1-s0))
    for z in (2.9,4.4):
        for s in (-1,1):box(V((s*(edge+top)/2,(low+ridge)/2,z))-V((s*sin(a),cos(a),0))*.06,(long,.13,.12),'8a5c38',(0,0,-s*44),kind=ANY)
    for s in (-1,1):box((s*(edge-.013),.06,(z0+z1)/2),(.026,.12,z1-z0),white,kind=Z)
    box((0,.06,z0+.013),(2*edge,.12,.026),white,kind=X)
    # Her farm, small and large, and what has not got a nail yet.
    for i,(x,y,w,c) in enumerate([(-2.05,1.25,.62,'8a5a34'),(-1.25,1.82,.55,'4a4452'),(-2.05,.65,.5,'c9a15a'),(.95,1.95,.6,'c9a15a'),(1.05,1.35,.5,'8a5a34'),(-.35,2.52,.5,'8a5a34'),(.38,2.46,.42,'4a4452')]):framed('Work%d'%i,(x,y,z0+.03),w,w*2/3,(0,0,rng.uniform(-1.,1.)),c,.024)
    for i in range(3):
        c=V((2.42+i*.05,.43,.05+i*.17))
        canvas(c,.95,(-12,-62,0));picture('Work%d'%(7+i),c+turn((-12,-62,0))@V((-.475,-.3167,.002)),turn((-12,-62,0))@V((.95,0,0)),turn((-12,-62,0))@V((0,.6333,0)))
    canvas((-.1,1.35,-.1),1.2,(-7,0,0))
    easel(-.1,-.06,.945,2.15)
    # The nail with the apron, the game makes the apron itself, and that with the key of the house.
    stick((2.02,1.56,z0),(2.02,1.565,z0+.05),.006,'3a3a40',.009,8)
    stick((.62,1.0,z0),(.62,1.005,z0+.035),.005,'3a3a40',.008,8)
    tube([(.62,.995,z0+.024),(.612,.95,z0+.022),(.62,.93,z0+.022),(.628,.95,z0+.022),(.62,.995,z0+.024)],.0022,'c9402f',5)
    tube([(.62+.02*sin(i*tau/10),.912+.02*cos(i*tau/10),z0+.022) for i in range(11)],.0055,'b08a48',6,METAL);stick((.62,.89,z0+.022),(.62,.80,z0+.022),.0055,'b08a48',n=6,kind=METAL)
    for y in (.806,.826):box((.634,y,z0+.022),(.024,.011,.006),'b08a48',kind=METAL,bevel=.001)
    # The table: the wireless, paints, a jar of brushes, tea.
    with at((-1.75,0,.35),.06):
        box((0,.68,0),(1.08,.045,.62),'8a5a34',kind=X,bevel=.008)
        for x in (-.47,.47):
            for z in (-.24,.24):stick((x,0,z),(x,.66,z),.02,'6d4630',.028,10)
        box((0,.6,.25),(.9,.09,.02),'7a4e2e',kind=X);box((0,.6,-.25),(.9,.09,.02),'7a4e2e',kind=X)
        y=.703
        with at((-.28,y,-.05),.16):
            box((0,.135,0),(.4,.26,.17),'8a4a2c',bevel=.03,kind=X)
            lathe((-.09,.14,.083),[(0,.092,'c9a15a'),(.006,.092,'c9a15a'),(.007,.082,'d9c08a'),(.004,0,'d9c08a')],24,(90,0,0),caps=(False,False))
            for i in range(5):box((-.09,.08+i*.03,.092),(.15-.012*(i-2)**2,.007,.004),'9a7a48',bevel=.001)
            box((.1,.18,.087),(.12,.06,.008),'f6e2a8',bevel=.002,kind=GLOW)
            for x in (.065,.135):lathe((x,.09,.083),[(0,.02,'e8dcc0'),(.018,.017,'e8dcc0'),(.019,0,'e8dcc0')],14,(90,0,0),caps=(False,False))
        tubes_of_paint((.16,y,.12),-.1,7,.4,False)
        jar((.36,y,-.12),.05,.13,'c9d4d2');brushes((.36,y+.02,-.12),.24,7,9,.045)
        mug((.02,y,.2),'c9604a','5a3a24',yaw=.9);papers((-.02,y,-.2),4,14,(.26,.19))
    for i,(c,h) in enumerate([('7a3a34',.045),('3f5f70',.04),('c99a4a',.05),('5f7a4c',.035)]):book((-2.75,.0+sum([.045,.04,.05][:i]),-.75),(.3-.015*i,h,.22),6*(i%2)-3+i*4,c)
    # The lamp that stands on the floor.
    lathe((-1.05,0,-.9),[(0,.14,'2f3338'),(.02,.14,'2f3338'),(.035,.03,'2f3338'),(.05,.013,'2f3338')],20,kind=METAL,caps=(False,False))
    tube([(-1.05,.04,-.9),(-1.05,1.0,-.9),(-1.05,1.78,-.9),(-.97,1.98,-.82),(-.83,2.05,-.66)],.011,'2f3338',8,METAL,2)
    lathe((-.8,2.05,-.63),[(0,.03,'c9683c'),(.03,.05,'c9683c'),(.17,.14,'c9683c'),(.172,.133,'fbe6b8'),(.035,.045,'fbe6b8')],20,(160,0,-22),caps=(True,False))
    body([egg((-.765,1.945,-.6),(.032,.04,.032))],dyed('fff0c8'),h=.012,target=120,kind=GLOW)
    # A rag, a palette on the floor by the stool, a bucket under the place where it drips.
    drape((.95,.02,1.25),(.34,0,.05),(-.04,.3,.24),(18,18),lambda u,v:mix('e8dcc4',['3f6fa0','c9402f','d9a63c'][int(u*5+v*7)%3],.8 if grain(V((u*7,v*7,3.)))>.25 else .06),[],frames=45,stiff=.6)
    lathe((2.55,0,1.75),[(0,.105,'8fa2aa'),(.24,.14,'a9bac0'),(.245,.147,'a9bac0'),(.25,.14,'a9bac0'),(.24,.133,'6f838c'),(.12,.12,'4a6070'),(.121,0,'5f7a8c')],20,kind=METAL,caps=(True,False))
    stool((.52,0,1.12),.5,'8a5a34')
    painter((.52,0,1.12),.22,.5,dict(coat='4f7f8a',legs='4a4f5f',shoes='6a4a34',knit=.0018,scarf='d9a63c'),bow=.14,tip=(-.16,.6,-.86))
    # The roofs of the city in the rain.
    part('City')
    r=np.random.default_rng(12)
    for i in range(26):
        x,z=5.6+r.uniform(0,13),-9+i*.95
        g=-2.6+r.uniform(-1.4,1.)-(x-5.6)*.03
        w,d,h=r.uniform(2.4,3.6),r.uniform(1.8,2.6),r.uniform(1.,1.7)
        wall_,roof_=['8d7f80','9a8a7c','7c8694'][i%3],['6a5058','56606f','7a5648'][i%3]
        box((x,g,z),(w,5.,d),wall_,cell=2.,bevel=.02)
        for s in (-1,1):web(lambda u,v,s=s:((x-w/2-.15+(w+.3)*u,g+2.45+h*v,z+s*(d/2+.2)*(1-v)),tone(roof_,1+.08*sin(u*31)*sin(v*17))),6,3,thick=.06,flip=s>0)
        for s in (-1,1):add([V((x+s*w/2,g+2.4,z-d/2)),V((x+s*w/2,g+2.4,z+d/2)),V((x+s*w/2,g+2.4+h*.95,z))],[[0,1,2] if s<0 else [2,1,0]],[rgb(wall_)])
        box((x+w*.25,g+2.7+h,z),(.34,1.1,.3),'8a6458',cell=1.);lathe((x+w*.25,g+3.25+h,z),[(0,.08,'a8705c'),(.22,.07,'a8705c'),(.23,0,'4a3a3a')],10)
        for k in range(3):
            lit=r.random()<.45
            box((x-w/2-.01,g+1.3,z+(k-1)*d*.28),(.03,.6,.34),'f4c878' if lit else '4f5a6a',bevel=.004,kind=GLOW if lit else ANY)
    # A church tower far behind them.
    box((21.,2.5,-3.),(2.2,9.,2.2),'8a8a94',cell=2.);lathe((21.,7.,-3.),[(0,1.75,'4f6a6a'),(.9,1.2,'4f6a6a'),(1.6,.8,'4f6a6a'),(4.4,.06,'4f6a6a')],8)
    return dict(sky=(1.05,1.22,1.5),lamps=[('point',(-.74,1.84,-.56),'ffc890',.8),('spot',(4.6,4.9,.7),'b4c8e0',9.,(-.2,.6,.4),30)],spp=160,bounce=1.4)

# The white hall in the evening, the last visitors go.
@scene
def hall():
    part('Room')
    x0,x1,z0,z1,h=-6.,6.,-3.,9.,5.
    white='f1ebdc'
    boards((x0,0,z1),(x1-x0,0,0),(0,0,z0-z1),.24,'b98f5e',Z,.34,cut=3.,differ=.07)
    door=(3.8,5.3,0.,2.6)
    wall((x0,z0),(x1,z0),0,h,white,(door[0]-x0,door[1]-x0,door[2],door[3]),deep=.3,reveal=white,cell=.24)
    for p,q in (((x0,z1),(x0,z0)),((x1,z0),(x1,z1)),((x1,z1),(x0,z1))):wall(p,q,0,h,white,cell=.28)
    for m,s in (((-1.1,.07,z0+.012),(9.8,.14,.024)),((5.65,.07,z0+.012),(.7,.14,.024)),((x0+.012,.07,3.),(.024,.14,12.)),((x1-.012,.07,3.),(.024,.14,12.))):box(m,s,'d9cfb8',cell=.5)
    # The ceiling between five long skylights.
    c='ece5d6'
    sky=[(-4.95+i*2.2,-3.85+i*2.2) for i in range(5)]
    sheet((x0,h,z0),(x1-x0,0,0),(0,0,1.5),c,.3);sheet((x0,h,4.5),(x1-x0,0,0),(0,0,4.5),c,.4)
    for p,q in zip([x0]+[b for a_,b in sky],[a_ for a_,b in sky]+[x1]):sheet((p,h,-1.5),(q-p,0,0),(0,0,6.),c,.3)
    for p,q in sky:
        sheet((p,h,-1.5),(0,0,6.),(0,.45,0),c,.3,flip=True);sheet((q,h,-1.5),(0,0,6.),(0,.45,0),c,.3)
        sheet((p,h,-1.5),(q-p,0,0),(0,.45,0),c,.3);sheet((p,h,4.5),(q-p,0,0),(0,.45,0),c,.3,flip=True)
        for i in range(5):box(((p+q)/2,h+.4,-1.5+i*1.5),(q-p,.06,.05),'f8f4e8')
        box(((p+q)/2,h+.4,1.5),(.04,.05,6.),'f8f4e8')
    # A rail with the lamps.
    box((-1.7,4.78,.6),(8.6,.035,.035),'4a4452');
    for x in (-5.4,-1.7,2.):stick((x,4.78,.6),(x,h,.6),.01,'4a4452',n=6)
    for x in (-3.4,0.):lathe((x,4.72,.6),[(0,.06,'3a3642'),(.2,.075,'3a3642'),(.202,.066,'fff0cc')],16,(118,0,0),METAL,(True,True))
    # The pictures: the last one, six more by the player, hers all, with their small cards.
    def hung(name,at_,w,yaw,wood='5c3d28',edge=.05):
        framed(name,at_,w,w*2/3,(0,yaw,0),wood,edge,deep=.05)
        t=turn((0,yaw,0))
        box(V(at_)+t@V((w/2+edge+.18,-w/3+.05,-.01)),(.13,.09,.01),'fbf8ee',(0,yaw,0),bevel=.002)
    hung('Work0',(-3.4,2.05,-2.965),1.5,0)
    for i in range(4):
        hung('Work%d'%(1+i*2),(-5.965,2.,-1.6+i*2.3),1.5,90);hung('Work%d'%(2+i*2),(5.965,2.,-1.6+i*2.3),1.5,-90)
    canvas((0,2.05,-2.875),3.3)
    for s in (-1,1):
        box((0,2.05+s*(1.1+.045),-2.9),(3.3+.18,.09,.12),'c9984a',kind=X,bevel=.018,cell=.3);box((s*(1.65+.045),2.05,-2.9),(.09,2.2,.12),'c9984a',kind=Y,bevel=.018,cell=.3)
        box((0,2.05+s*(1.1+.008),-2.875),(3.3,.016,.03),'7a4a28',kind=X,bevel=.002);box((s*(1.65+.008),2.05,-2.875),(.016,2.23,.03),'7a4a28',kind=Y,bevel=.002)
    box((1.98,1.15,-2.99),(.2,.13,.01),'fbf8ee',bevel=.002)
    for i in range(3):box((1.96,1.18-i*.025,-2.984),(.13-.03*(i==2),.006,.002),'6a6470',bevel=.0005)
    # The door frame, and the room behind with its own lamps.
    for x in (door[0]-.06,door[1]+.06):box((x,1.33,z0+.02),(.12,2.66,.05),'5c4a40',kind=Y)
    box((4.55,2.67,z0+.02),(1.74,.14,.05),'5c4a40',kind=X)
    boards((2.6,0,-3.),(7.,0,0),(0,0,-3.4),.24,'b98f5e',Z,.34,cut=3.)
    wall((2.6,-6.4),(9.6,-6.4),0,3.4,'ecd9b4',cell=.3);wall((2.6,-3.3),(2.6,-6.4),0,3.4,'ecd9b4',cell=.3);wall((9.6,-6.4),(9.6,-3.3),0,3.4,'ecd9b4',cell=.4)
    wall((9.6,-3.3),(door[1],-3.3),0,3.4,'ecd9b4',cell=.3);wall((door[0],-3.3),(2.6,-3.3),0,3.4,'ecd9b4',cell=.3)
    sheet((2.6,3.4,-6.4),(7.,0,0),(0,0,3.1),'ecd9b4',.4)
    hung('Work9',(5.0,1.75,-6.365),1.0,0,'c9984a',.04)
    # Her bench.
    for i in range(3):box((0,.455,1.72+i*.18),(2.2,.055,.172),'7a5236',kind=X,bevel=.01)
    for x in (-.85,.85):
        for z in (1.72,2.08):box((x,.215,z),(.07,.43,.07),'4a3a34',kind=Y)
        box((x,.4,1.9),(.06,.05,.42),'4a3a34',kind=Z)
    drape((-.78,.62,1.62),(.52,0,.1),(0,.02,.62),(28,30),lambda u,v:tone('b8893f',1.) if .1<v<.9 else '6a4a34',[((0,.455,1.9),(2.2,.055,.53))],frames=60,stiff=1.2)
    painter((.35,0,1.9),0.,.48,dict(coat='7d3646',skirt=.16,shoes='3a2c30',collar='f0e6d0',shawl='4a4a6a'),bow=.05,tip=None,left=(-.05,.18,-.3),hand_at=(.05,.19,-.31))
    for i,(p,yaw,look,k,hem) in enumerate([((3.9,0,-1.7),-.4,dict(coat='465672',legs='3a3f4c',hair='3a2c28',style='short',shoes='2f2a2c',collar='c9402f'),1.05,.42),
        ((3.3,0,-1.35),-.4,dict(coat='a8583c',legs='4a4452',hair='6a3a24',style='bun',shoes='4a3430',shawl='d9b46c'),.97,.36),((4.75,0,-2.5),0.,dict(coat='5f6a4c',legs='4a4038',hair='8a8a8c',style='short',shoes='3a302c'),1.02,.2)]):walker('Guest%d'%i,p,yaw,look,k,hem)
    return dict(sky=(1.3,1.45,1.9),lamps=[('spot',(0,4.6,.7),'ffe6c0',70.,(0,1.95,-2.9),30),('spot',(-3.4,4.6,.7),'ffe6c0',40.,(-3.4,1.9,-2.9),24),('point',(5.6,2.9,-4.8),'ffdcb0',2.2)],spp=256,bounce=1.5)

if __name__=='__main__':
    for name in sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [k for k in SETS if k!='people']:
        begin()
        done=SETS[name]() or {}
        obs=[build(p) for p in PARTS.values()]
        bpy.context.view_layer.update()
        light=None
        out=[o for o in obs if PARTS[o.name].out or 'sky' not in done]
        inside=[o for o in obs if o not in out]
        for group,others in ((out,inside),(inside,out)):
            for o in others:o.hide_render=True
            for o in group:o.hide_render=False
            # Glass lets the light through. Flat things on the wall and who walks away later leave no shade in what is baked behind them.
            glass=[o for o in group if o.name=='Glass']
            for o in group:o.hide_render=o.name.startswith(('Glass','Frames','Labels','Work','Guest'))
            rest=[o for o in group if o not in glass]
            if rest and group is out:shade([o for o in rest if PARTS[o.name].uvs is None],ground='sky' not in done)
            elif rest:light=bake(rest,done['sky'],done.get('lamps',()),done.get('spp',48),done.get('bounce',1.))
        export('meshes/end_%s.glb'%name,light)
