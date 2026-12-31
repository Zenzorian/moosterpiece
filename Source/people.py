# The people of the endings and of the supper: soft bodies in clothes on joints that are given by hand, seen from behind or from afar.
# In their own frame they look towards -z, y is up and x to their right. What moves in the game is a part of its own, see part().
from shapes import *

class Joints(dict):
    __getattr__=dict.__getitem__
def pair(x,y,z):return [np.array((-x,y,z),float),np.array((x,y,z),float)]
P3=lambda *a:np.array(a,float)

# On a seat of the height s, the back bent by bow. arms and legs may be replaced after this.
def seated(s,bow=.0,wide=.148,knee=.41,apart=.1):
    return Joints(hip=P3(0,s+.09,0),waist=P3(0,s+.25,-.01-.25*bow),chest=P3(0,s+.41,-.02-.7*bow),neck=P3(0,s+.53,-.04-1.05*bow),head=P3(0,s+.675,-.075-1.5*bow),
        sh=pair(wide,s+.475,-.02-.85*bow),el=pair(wide+.075,s+.24,-.08-.7*bow),ha=pair(.1,s+.17,-.33),
        hi=pair(.085,s+.085,-.02),kn=pair(apart,s+.075,-knee),an=pair(apart+.005,.09,-knee+.04),toe=pair(apart+.02,.035,-knee-.11))
def standing(k=1.,step=0.):
    j=Joints(hip=P3(0,.92,0),waist=P3(0,1.07,.01),chest=P3(0,1.24,.005),neck=P3(0,1.40,.0),head=P3(0,1.555,-.02),
        sh=pair(.165,1.335,.01),el=pair(.215,1.08,.03),ha=pair(.215,.85,-.05),hi=pair(.085,.88,0),kn=pair(.085,.48,-.015),an=pair(.085,.09,.02),toe=pair(.1,.035,-.12))
    return j

def head(j,look,name=None,parent=None):
    c=j.head
    old=current()
    if name:part(name,moved(j.neck),parent)
    big=look.get('big',1.16)
    turnd=look.get('turn',(0,0,0))
    r=turn(turnd)
    l=lambda x,y,z:tuple(V(c)+r@(V((x,y,z))*big))
    e=lambda p,s:egg(l(*p),[k*big for k in s],turnd)
    flesh=look.get('skin','d9a68a')
    prims=[e((0,0,0),(.074,.096,.090)),e((0,-.052,-.028),(.054,.052,.056)),cap(l(0,-.05,.02),tuple(j.neck+np.array((0,-.03,0))),.047,.052),e((0,-.012,-.092),(.012,.02,.018)),e((-.076,-.012,.004),(.012,.027,.018)),e((.076,-.012,.004),(.012,.027,.018))]
    body(prims,dyed(flesh,{4:tone(flesh,.93),5:tone(flesh,.93),3:mix(flesh,'c9705a',.25)}),k=.02*big,h=.008,target=look.get('fine',1.)*700)
    hair=look.get('hair','d8d4cc')
    back=np.array(r).T
    into=lambda p:((p-c)@np.array(r))/big
    knot={'bun':(0,.05,.105),'pony':(0,.03,.1),'plait':(0,-.02,.095),'short':(0,.06,.05)}[look.get('style','bun')]
    def grooves(p):
        q=into(p)-np.array(knot)
        a=np.arctan2(q[:,0],-q[:,2]+.3*q[:,1])
        return -.0032*np.sin(a*22+3*np.sin(q[:,1]*30))
    low=-.066 if look.get('style','bun')!='short' else -.052
    def face(p):
        q=into(p)
        return np.maximum((-.012-.85*q[:,1])-q[:,2],low-q[:,1])
    def strands(p,which):
        g=grooves(p)/.0032
        q=into(p)
        a=np.array(rgb(hair))
        return np.clip(a*(1.+.13*g+.5*(q[:,1]-.02))[:,None],0,1)
    crown=[e((0,.012,.012),(.087,.103,.101)),e((0,-.03,.04),(.07,.05,.06))]
    body(crown,strands,k=.03,h=.0068,bump=grooves,cut=face,target=look.get('fine',1.)*1300)
    s=look.get('style','bun')
    if s=='bun':
        def coil(p):
            q=into(p)-np.array((0,.052,.112))
            return -.004*np.sin(np.arctan2(q[:,1],q[:,0])*3+np.hypot(q[:,0],q[:,1])*190)
        body([e((0,.052,.112),(.046,.044,.036)),e((0,.045,.088),(.034,.034,.03))],lambda p,w:np.clip(np.array(rgb(hair))*(1.+28*coil(p))[:,None],0,1),k=.015,h=.0055,bump=coil,target=600)
        # A pencil keeps it together.
        if look.get('pin'):stick(l(-.075,.03,.125),l(.08,.08,.115),.0045,look['pin'],n=6)
    if s in ('pony','plait'):
        n=9
        way=[tuple(j.neck+P3(*q)) for q in look['tail']] if look.get('tail') else ([l(0,.03,.1),l(0,.02,.15),l(.005,-.07,.165),l(.01,-.17,.15),l(.012,-.25,.14)] if s=='pony' else [l(0,-.03,.09),l(.0,-.09,.115),l(.01,-.18,.135),l(.02,-.28,.135),l(.02,-.36,.12)])
        pts=[V(p) for p in way]
        f=[]
        for i in range(n+1):
            t=i/n*(len(pts)-1)
            a=min(int(t),len(pts)-2)
            q=pts[a].lerp(pts[a+1],t-a)
            f.append(q)
        if s=='plait':body([egg(tuple(q+V((.009*(-1)**i,0,0))),(.027*(1-.35*i/n),.03,.024*(1-.35*i/n)),(0,0,28*(-1)**i)) for i,q in enumerate(f[:-1])],lambda p,w:np.clip(np.array(rgb(hair))*(1.+.12*np.sin(p[:,1]*210)[:,None]),0,1),k=.006,h=.006,target=700)
        else:body([cap(tuple(a),tuple(b),.024*(1-.055*i)+.006,.024*(1-.055*(i+1))+.006) for i,(a,b) in enumerate(zip(f[:-1],f[1:]))],lambda p,w:np.clip(np.array(rgb(hair))*(1.+.13*np.sin(np.arctan2(p[:,0]-c[0],p[:,2]-c[2]-.14)*9))[:,None],0,1),k=.01,h=.006,bump=lambda p:-.0025*np.sin(np.arctan2(p[:,0]-c[0],p[:,2]-c[2]-.14)*9),target=600)
        ring_=f[0] if s=='pony' else f[-1]
        body([egg(tuple(ring_),(.026,.012,.026) if s=='pony' else (.018,.012,.018))],dyed(look.get('band','b8402f')),h=.005,target=120)
    if look.get('beard'):
        b=look['beard']
        body([e((0,-.058,-.045),(.062,.055,.052)),e((0,-.03,-.012),(.079,.04,.045)),e((0,-.1,-.05),(.04,.035,.035))],lambda p,w:np.clip(np.array(rgb(b))*(1.+.12*np.sin(p[:,0]*230+p[:,1]*60))[:,None],0,1),k=.025,h=.007,bump=lambda p:-.003*np.sin(p[:,0]*230+p[:,1]*60),cut=lambda p:into(p)[:,1]-.0-.35*into(p)[:,2]+.012,target=600)
    if look.get('glasses'):
        for x in (-1,1):tube([l(x*.036+.027*cos(a),-.004+.024*sin(a),-.094+.012*abs(cos(a))) for a in (i*tau/12 for i in range(13))],.0028,look['glasses'],5,METAL)
        for x in (-1,1):stick(l(x*.064,.0,-.085),l(x*.08,.004,.0),.0025,look['glasses'],n=5,kind=METAL)
    back_to(old)

def hand(p,way,palm,look,grip=.0,thumb=1,k=1.):
    # way is where the fingers point, palm where the inside looks, grip 0 flat .. 1 round something.
    d=V(way).normalized()
    n=(V(palm)-d*V(palm).dot(d)).normalized()
    s=d.cross(n)*thumb
    c=V(p)
    q=lambda a,b,e:tuple(c+(d*a+s*b+n*e)*k)
    flesh=look.get('skin','d9a68a')
    prims=[cap(q(-.02,0,0),q(.035,.012,0),.022*k,.02*k),cap(q(-.02,0,0),q(.035,-.014,0),.022*k,.02*k),cap(q(-.055,0,0),q(-.02,0,0),.02*k,.022*k)]
    for i in range(4):
        b=-.027+.018*i
        l=(.036,.042,.044,.038)[i]
        a1,a2=grip*1.25,grip*2.7
        m=(.045+l*.55*cos(a1),b,l*.55*sin(a1))
        prims+=[cap(q(.04,b,0),q(*m),.0095*k),cap(q(*m),q(m[0]+l*.6*cos(a2),b*(1-.2*grip),m[2]+l*.6*sin(a2)),.0092*k,.0078*k)]
    prims+=[cap(q(-.01,.022,.004),q(.02,.044-.018*grip,.014+.016*grip),.012*k,.0105*k),cap(q(.02,.044-.018*grip,.014+.016*grip),q(.046,.043-.026*grip,.02+.02*grip),.0105*k,.0085*k)]
    body(prims,dyed(flesh,{i:mix(flesh,'c9705a',.12) for i in (4,6,8,10,12)}),k=.008,h=.0062,target=520)

SLEEVE=.047
# With fore the part below the elbow turns by itself.
def arm(j,i,look,name=None,parent=None,grip=.3,way=None,palm=(0,-1,0),held=None,fore=False):
    old=current()
    if name:part(name,moved(j.sh[i]),parent)
    a,b,c=j.sh[i],j.el[i],j.ha[i]
    coat=look['coat']
    d=(c-b)/np.linalg.norm(c-b)
    short=look.get('short',False)
    # A rolled up sleeve ends below the elbow.
    end=b+(c-b)*(.12 if short else .82)
    w=look.get('stout',1.)
    bend=lambda p:np.exp(-((p-b)**2).sum(1)/.012)+.5*np.exp(-((p-a)**2).sum(1)/.02)+.25
    folds=lambda p:creases(p,34.,(1.,.6,1.))*bend(p)
    bits=[[cap(a,b,.062*w,.05*w)],[cap(b,end,.05*w,.043*w)]]
    for q in bits if fore else [bits[0]+bits[1]]:
        body(q,dyed(coat,None,folds,.2),k=.03,h=.0095,bump=lambda p:.007*folds(p)+look.get('knit',0)*np.sin(p[:,1]*260),target=900/(1+fore))
        if fore and q is bits[0]:part(name+'Fore',moved(b),name)
    body([cap(end-d*.012,end+d*.012,.046*w,.046*w)],dyed(look.get('cuff',tone(coat,.86))),h=.0085,target=160)
    flesh=look.get('skin','d9a68a')
    body([cap(end-d*.02,c-d*.05,.036*w if short else .027,.0235)],dyed(flesh),h=.008,target=220)
    hand(c-d*.0,way if way is not None else d,palm,look,grip,1 if i else -1,look.get('paws',1.))
    if held:held(c,d)
    back_to(old)

def shoe(j,i,look):
    t,a=j.toe[i],j.an[i]
    h=a.copy();h[1]=.035
    c=look.get('shoes','4a3028')
    base=t[1]
    yaw=degrees(atan2((h-t)[0],(h-t)[2]))
    body([egg((t+h)/2+P3(0,.012,0),(.046,.042,.12),(0,yaw,0)),cap(h+P3(0,.02,.015),a+P3(0,.03,0),.044,.045)],dyed(c,None,lambda p:creases(p,40.),.15),k=.04,h=.0085,cut=lambda p:base-.03-p[:,1],target=420)
    box(((t+h)/2)*P3(1,0,1)+P3(0,base-.026,0),(.074,.018,.225),tone(c,.6),(0,yaw,0),bevel=.008)

def trousers(j,look,i=None):
    c=look.get('legs','4a4f63')
    side=(0,1) if i is None else (i,)
    kn=lambda p:sum(np.exp(-((p-j.kn[s])**2).sum(1)/.012) for s in side)+.8*sum(np.exp(-((p-j.an[s])**2).sum(1)/.006) for s in side)+.25
    folds=lambda p:creases(p,30.,(1.,.5,1.))*kn(p)
    prims=[]
    for s in side:prims+=[cap(j.hi[s],j.kn[s],.088,.066),cap(j.kn[s],j.an[s]+P3(0,.035,0),.064,.056)]
    if i is None:prims+=[egg(j.hip,(.165,.105,.13))]
    body(prims,dyed(c,None,folds,.26),k=.035,h=.0115,bump=lambda p:.007*folds(p),target=1700 if i is None else 800)
    for s in side:shoe(j,s,look)

# From the hips over the knees, or straight down.
def skirt(j,look,low=.2):
    c=look.get('legs','4a4f63')
    sit=abs(j.kn[0][2]-j.hi[0][2])>.2
    if sit:
        k0,k1=j.kn
        m=(k0+k1)/2
        prims=[cap(j.hi[0],k0,.1,.082),cap(j.hi[1],k1,.1,.082),egg((j.hip+m)/2+P3(0,-.005,0),(.15,.075,.23)),egg(j.hip+P3(0,-.02,.015),(.165,.085,.14)),
            cap(k0+P3(0,-.01,0),(k0[0]-.03,low,k0[2]+.0),.08,.075),cap(k1+P3(0,-.01,0),(k1[0]+.03,low,k1[2]+.0),.08,.075),egg((0,(m[1]+low)/2,m[2]-.005),(.15,(m[1]-low)/2+.05,.07))]
        below=lambda p:np.clip((m[1]-.02-p[:,1])*7,0,1)
        folds=lambda p:below(p)*(.5+.5*np.sin(p[:,0]*62+1.5*np.sin(p[:,1]*9)))+.35*(1-below(p))*creases(p,20.)
        body(prims,dyed(c,None,folds,.3),k=.05,h=.0115,bump=lambda p:.011*folds(p),cut=lambda p:low-p[:,1]+.006*np.sin(p[:,0]*30),target=2100)
        for i in (0,1):body([cap(P3(j.an[i][0],low+.06,j.an[i][2]),j.an[i],.04,.034)],dyed(look.get('stockings','c9b49c')),h=.009,target=140)
    else:
        a=j.hip+P3(0,.05,0)
        folds=lambda p:np.clip((a[1]-p[:,1])*3,0,1)*(.5+.5*np.sin(np.arctan2(p[:,0],p[:,2])*11+2*np.sin(p[:,1]*7)))
        body([cap(a,(0,low+.02,.01),.13,.2),egg(j.hip,(.165,.11,.135))],dyed(c,None,folds,.3),k=.04,h=.0125,bump=lambda p:.016*folds(p),cut=lambda p:low-p[:,1],target=1700)
        for i in (0,1):body([cap(P3(j.an[i][0],low+.1,j.an[i][2]),j.an[i],.042,.034)],dyed(look.get('stockings','c9b49c')),h=.009,target=140)
    for i in (0,1):shoe(j,i,look)

# The upper part of the clothes, down to hem below the hips.
def coat(j,look,hem=.09):
    c=look['coat']
    w=look.get('stout',1.)
    s0,s1=j.sh
    sit=abs(j.kn[0][2]-j.hi[0][2])>.2
    prims=[egg(j.hip+P3(0,-.0,.005),(.172*w,.115,.14*w)),cap(j.hip,j.waist,.142*w,.132*w),cap(j.waist,j.chest,.13*w,.138*w),egg(j.chest+P3(0,.02,.012),(.172*w,.135,.122*w)),
        cap(s0+P3(.02,.012,0),s1+P3(-.02,.012,0),.056*w),cap(s0,s0*.85+j.el[0]*.15,.062*w),cap(s1,s1*.85+j.el[1]*.15,.062*w),cap(j.chest+P3(0,.08,0),j.neck+P3(0,-.015,.0),.09,.062)]
    bottom=j.hip[1]-hem
    # A coat that hangs.
    if hem>.2:prims.append(cap(j.hip,(0,bottom,.01),.15*w,.185*w))
    elif sit:prims.append(egg(j.hip+P3(0,-.04,.025),(.205*w,.085,.175*w)))
    at_waist=lambda p:np.exp(-((p[:,1]-j.waist[1]+.05)**2)/.006)+.4*np.exp(-((p[:,1]-j.chest[1]-.03)**2)/.01)+.2
    run=lambda p:np.clip((j.hip[1]+.04-p[:,1])*5,0,1)
    folds=lambda p:creases(p,24.,(.8,1.2,.8))*at_waist(p)*(1-run(p))+run(p)*(.5+.5*np.sin(np.arctan2(p[:,0],p[:,2]+.02)*(9 if hem>.2 else 13)))*(.9 if hem>.2 or sit else .4)
    knit=look.get('knit',0)
    f=dyed(c,None,folds,.22)
    def paint(p,which):
        x=f(p,which)
        if knit:x=x*(1+.05*np.sin(p[:,1]*260))[:,None]
        for (yy,half,colour) in look.get('stripes',()):x[np.abs(p[:,1]-j.hip[1]-yy)<half]=rgb(colour)
        if 'seam' in look:x[(np.abs(p[:,0])<.006)&(p[:,2]>0)]=tone(c,.8)
        for (a,b,r,colour) in look.get('spots',()):
            x[np.hypot(p[:,0]-a,p[:,1]-j.hip[1]-b)*(1+.5*np.sin(p[:,0]*90+p[:,1]*70))<r]=rgb(colour)
        return np.clip(x,0,1)
    body(prims,paint,k=.045,h=.0115,bump=lambda p:.009*folds(p)+knit*np.sin(p[:,1]*260),cut=lambda p:bottom-p[:,1]+.004*np.sin(p[:,0]*40),target=look.get('fine',1.)*2400)
    # The collar.
    tilt=degrees(atan2(j.neck[2]-j.chest[2],j.neck[1]-j.chest[1]))
    body([ring(j.neck+P3(0,-.008,.004),.062,.021,(tilt+8,0,0))],dyed(look.get('collar',tone(c,.88))),k=.01,h=.0085,target=360)
    if 'shawl' in look:
        sh=look['shawl']
        wr=lambda p:.5+.5*np.sin(np.arctan2(p[:,0],p[:,2]-.1)*17+3*p[:,1]*9)
        n=j.neck
        prims=[egg(n+P3(0,-.075,.035),(.2*w,.075,.13)),egg(j.chest+P3(0,.02,.075),(.13*w,.17,.075)),cap(s0+P3(0,.02,0),s0+P3(-.03,-.1,-.01),.078*w,.07*w),cap(s1+P3(0,.02,0),s1+P3(.03,-.1,-.01),.078*w,.07*w)]
        body(prims,dyed(sh,None,wr,.22),k=.05,h=.0105,bump=lambda p:.008*wr(p),target=1500)
    # The strings of an apron.
    if 'apron' in look:
        q=look['apron']
        z=lambda x:.0
        body([ring(j.waist+P3(0,-.05,.004),.139*w,.007,(tilt*.5,0,0),flat=.93)],dyed(q),h=.007,target=420)
        b=j.waist+P3(0,-.05,.142*w)
        for s in (-1,1):
            tube([b,b+P3(s*.035,.03,.012),b+P3(s*.07,.012,.01),b+P3(s*.04,-.01,.012),b],.0065,q,6,soft=2,flat=.6)
            tube([b,b+P3(s*.02,-.05,.016),b+P3(s*.035,-.12,.012)],[.007,.0075,.009],q,6,soft=1,flat=.5)

def brush(c,d,to,handle='b9783c',long=.25):
    c,to=V(c),V(to)
    w=(to-c).normalized()
    a=c-w*long*.45
    tube([a,a+w*long*.3,c+w*long*.2,c+w*long*.4],[.0025,.0052,.0058,.0045],handle,7)
    stick(c+w*long*.4,c+w*long*.5,.0052,'c9cdd0',.0056,7,METAL)
    tube([c+w*long*.5,c+w*long*.57,c+w*long*.66],[.0056,.0068,.001],'4a3028',7)

# Somebody on the feet who can walk: the legs turn at the hips and at the knees, the arms at the shoulders.
def walker(name,p,yaw,look,k=1.,hem=.09,way0=None,way1=None):
    with at(p,yaw,k):
        j=standing()
        part(name,moved((0,0,0)))
        coat(j,look,hem)
        head(j,look,name+'Head',name)
        for i in (0,1):
            arm(j,i,look,name+'Arm%d'%i,name,grip=.45,way=(0,-1,-.15),palm=((1,0,0),(-1,0,0))[i],held=look.get('held%d'%i))
            c=look.get('legs','4a4f63')
            part(name+'Leg%d'%i,moved(j.hi[i]),name)
            bend=lambda p:creases(p,30.,(1.,.5,1.))*(.25+np.exp(-((p-j.kn[i])**2).sum(1)/.012))
            body([cap(j.hi[i],j.kn[i],.088,.066)],dyed(c,None,bend,.26),h=.0115,bump=lambda p:.006*bend(p),target=420)
            part(name+'Shin%d'%i,moved(j.kn[i]),name+'Leg%d'%i)
            body([cap(j.kn[i],j.an[i]+P3(0,.035,0),.064,.056)],dyed(c,None,bend,.26),h=.0115,bump=lambda p:.006*bend(p),target=420)
            shoe(j,i,look)
    return j
