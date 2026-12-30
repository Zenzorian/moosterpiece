# The ginger and white cat, read by cats.py: a small young Turkish Angora with long hair in locks, a full ruff and a tail like a brush.
# Her body is not built of balls: it is the detailed model in Source/CatGingerHigh.blend, made by Source/cat_sculpt/build.sh. Here it is turned
# into a field of distances, the cage of cats.py is laid on that field and takes over the relief of the locks as a map of normals.
# Everything stands in the units of cats.py, a centimetre of the finished cat is 1/SCALE of them.
import openvdb as vdb
FILES=('CatGinger.blend','CatGinger.png','cat_ginger.glb');SCALE=.8
HIGH=os.environ.get('HIGH',root+'/Source/CatGingerHigh.blend');assert os.path.exists(HIGH),HIGH+' is missing, make it with Source/cat_sculpt/build.sh'
# ---- The joints ----
HEAD=V((0,17.4,31.5)) # middle of the skull; the face is measured from here
FORE=[(3.6,9.6,28.0),(4.3,13.6,20.8),(4.3,7.6,13.4),(3.9,9.2,4.4),(4.2,11.2,1.3)] # shoulder blade, shoulder, elbow, wrist, ball of the paw
HIND=[(4.0,-12.6,23.4),(4.9,-8.2,13.4),(4.2,-17.2,7.4),(4.2,-15.8,2.0),(4.6,-13.6,1.2)] # hip, knee, hock, heel of the paw, ball
TOED=(4.2,(0,10.5,21,33,60,96,126,154,180)) # below which height and at which degrees from the front the columns of a paw stand to meet its toes
PAWS=((4.2,11.4),(4.6,-13.6));TOE=1.06 # where the paws stand and how broad they are
SPINE=[('Hips',-12,26.0),('Loin',-6.5,26.6),('Spine',-2.2,26.0),('Ribs',1.4,25.4),('Chest',6,25.0),('Neck',10.4,26.6),('Nape',12.4,29.4),('Head',14.6,32.0)]
CROWN=(24,32.6) # where the bone of the head ends
FY=-6.0 # how far the face stands from where cats.py expects it
RISE,ALONG,COLLAR=(0,.65,.76),(0,.80,.60),False # the way of the neck where it leaves the shoulders and where it enters the head
# The tail of the model hangs down close to the rump. Here it is lifted off by so many degrees about its root, or skin and bones could not part it from the thighs.
LIFT,ROOTED=28,np.array((0,-15.,27.));lifted=np.array(Matrix.Rotation(radians(-LIFT),3,'X'))
raise_=lambda q:(np.asarray(q,float)-ROOTED)@lifted.T+ROOTED
lower=lambda p:(np.asarray(p,float)-ROOTED)@lifted+ROOTED
TAIL=[tuple(q) for q in raise_([(0,-15.0,27.0),(0,-16.6,22.6),(0,-18.2,17.8),(0,-20.0,13.2),(0,-22.8,9.2),(0,-26.0,5.8),(0,-29.4,3.0)])]
# ---- The field ----
with bpy.data.libraries.load(HIGH) as (_,to_):to_.meshes=['CatGingerHigh']
DETAIL=bpy.data.objects.new('High',to_.meshes[0]);bpy.context.collection.objects.link(DETAIL);DETAIL.scale=[1/SCALE]*3
HV=np.empty(len(DETAIL.data.vertices)*3,np.float32);DETAIL.data.vertices.foreach_get('co',HV);HV=HV.reshape(-1,3)/SCALE;HF=np.empty(len(DETAIL.data.loops),np.int32);DETAIL.data.loops.foreach_get('vertex_index',HF);HF=HF.reshape(-1,4)
# The model stands with straight hind legs under her belly, there the hanging tail hides that the rump juts out over the heels like a wedge.
# So the legs are set back, up to the heels behind the rump, and get a hock: how far at which height; the belly before them stays.
SETZ=np.arange(0,45,.05);SET=np.interp(SETZ,(0,2,4,7.2,10.5,14,18,22),(3.4,3.4,4.1,4.9,3.3,1.2,.3,0));SET=np.convolve(np.pad(SET,60,'edge'),(lambda k:k/k.sum())(np.exp(-.5*(np.arange(-60,61)*.05/.8)**2)),'valid')
def set_back(y,z):t=np.clip((-2.5-np.asarray(y,float))/4.5,0,1);return y-np.interp(z,SETZ,SET)*t*t*(3-2*t)
def before(p):
    # Where a place of the skin was on the model as it stood.
    p=np.array(p,float).reshape(-1,3).copy();y=p[:,1].copy()
    for _ in range(12):p[:,1]=y+(p[:,1]-set_back(p[:,1],p[:,2]))
    return p
CELL,LOW,HI=.125,np.array((-84,-300,-10)),np.array((84,220,344))
def soft(D,s):
    s/=CELL;r=int(3*s+.5);k=np.exp(-.5*(np.arange(-r,r+1)/s)**2).astype(np.float32);k/=k.sum()
    for a in range(3):E=np.pad(D,[(r,r) if i==a else (0,0) for i in range(3)],'edge');D=sum(np.take(E,range(j,j+D.shape[a]),a)*k[j] for j in range(2*r+1))
    return D
def probe(D,p):
    # The field at any places, straight between the points of the grid.
    q=np.clip(np.asarray(p,float).reshape(-1,3)/CELL-(0,*LOW[1:]),0,np.array(D.shape)-1.001);i=q.astype(int);t=q-i;out=0
    for c in np.ndindex(2,2,2):out=out+np.prod(np.where(c,t,1-t),1)*D[tuple((i+c).T)]
    return out
def fields():
    step=lambda x:(lambda t:t*t*(3-2*t))(np.clip(x,0,1))
    g=vdb.FloatGrid.createLevelSetFromPolygons(HV/CELL,triangles=np.concatenate([HF[:,[0,1,2]],HF[:,[0,2,3]]]).astype(np.uint32),halfWidth=14.);D=np.zeros(HI-LOW+1,np.float32);g.copyToArray(D,ijk=tuple(int(q) for q in LOW))
    D=((D+D[::-1])/2)[84:]*CELL;x,y,z=[np.arange(n)*CELL+o for n,o in zip(D.shape,(0,*LOW[1:]*CELL))];X,Y,Z=x[:,None,None],y[None,:,None],z[None,None]
    # The tail: what stands out behind the rump, and in front, where it has grown together with the rump, a round core.
    seat=np.interp(z,(15,16,17,18,20,22,24,26),(-16.,-16.5,-16.9,-17.2,-17.1,-16.7,-16.2,-15.6));brush=soft(np.maximum(np.maximum(D,Y-seat[None,None]-.2),np.where(Z>14.5,X-np.interp(z,(15,18,20,22,26),(3.1,3.1,2.8,2.5,2.2))[None,None],-9)),.35)
    # The rump behind it runs on from both sides, a little rounder; below there is nothing but the tail.
    k=int(4.2/CELL);E=D.copy()
    for i in range(k+1):
        b=.8*(1-(i/k)**2);n=int(round(b/CELL));E[i]=np.roll(D[k],-n,0)
    w=(1-step((Z-25)/3.5))*step((Z-14.5)/1.5)*step((-13-Y)/1.5)*(X<=4.2);D=D*(1-w)+E*w;D=np.maximum(D,np.where((Z<16)&(Y<-14),-15.9-Y,-9))
    # The skull runs on under the ears, from the arch behind them to the one in front of them.
    a=np.radians(np.arange(0,91,1.));ys=y[(y>=14.2)&(y<=22)];r=np.arange(.5,14,.05);ray=lambda v:np.array([r[np.argmax(probe(D,np.c_[np.sin(q)*r,0*r+v,31+np.cos(q)*r])>0)] for q in a])
    back,front,crown=ray(14.2),ray(21.9),np.array([r[np.argmax(probe(D,np.c_[0*r,0*r+v,31+r])>0)] for v in ys])
    for v,top in zip(ys,crown):
        t=(v-14.2)/7.7;arch=back*(1-t)+front*t;arch=arch*(1+(top/arch[0]-1)*np.clip(1.6-a/a[45],0,1));arch=arch+np.maximum(8.8-arch,0)*step((np.degrees(a)-36)/13)*step((v-16)/1.5)*step((21.6-v)/1.4);j=int(round((v-LOW[1]*CELL)/CELL));q=np.degrees(np.arctan2(x[:,None],np.maximum(z[None]-31,1e-3)));cut=np.hypot(x[:,None],z[None]-31)-np.interp(q,np.degrees(a),arch);D[:,j]=np.where((z[None]>31)&(q<62),np.maximum(D[:,j],cut),D[:,j])
    # The face and the paws keep their forms, of the body only the great ones are left; the locks go into the map of normals.
    w=np.maximum(step((Y-18.5)/2.5)*step((Z-24.5)/2),step((5-Z)/1.5)*(Y>-15.5)).astype(np.float32);D=soft(D,.42)*(1-w)+soft(D,.16)*w
    # Between the legs the hair of the belly is all tatters, there only a calm underside is left.
    w=(step((3.4-X)/1.6)*step((Z-6.5)/1.5)*step((14.5-Z)/2)*step((Y+15)/2)*step((15-Y)/2)).astype(np.float32);D=D*(1-w)+soft(D,.9)*w
    for k,h in enumerate(z):
        if h<22.5:i=np.interp(y,set_back(y,h),np.arange(len(y)));j=np.minimum(i.astype(int),len(y)-2);t=(i-j).astype(np.float32);D[:,:,k]=D[:,j,k]*(1-t)+D[:,j+1,k]*t
    # Between the hind legs the hair would hang down to the knees and be torn by them: there the crotch is lifted.
    up=np.interp(y,(-16,-14,-12,-8,-5,-2),(9,13,15,14.4,12.4,9.5))[None,:,None];w=(step((4.4-X)/1.4)*step((-1-Y)/2)*step((17-Z)/2)*step((Z-5)/2)).astype(np.float32)
    D=np.maximum(D,np.minimum(up-(X/2.1)**2*2.5-Z,2.1-X)).astype(np.float32);D=D*(1-w)+soft(D,.6)*w
    return D,brush
BODY,BRUSH=fields()
k=(HV[:,2]<22)&(HV[:,1]>np.interp(HV[:,2],(16,16.1,17,18,20,22),(-15.5,-16.7,-17.1,-17.4,-17.3,-16.9)));HV[k,1]=set_back(HV[k,1],HV[k,2]);DETAIL.data.vertices.foreach_set('co',(HV*SCALE).ravel().astype(np.float32));DETAIL.data.update()
CORE=[(raise_(a),raise_(b),ra,rb) for (a,ra),(b,rb) in zip(*(lambda c:(c[:-1],c[1:]))([((0,-14.6,27.6),2.2),((0,-15.9,23.5),2.7),((0,-17.3,19.),2.8),((0,-19.,15.),2.6)]))]
def tail_(p):
    d=probe(BRUSH,lower(p))
    for a,b,ra,rb in CORE:l=b-a;t=np.clip((p-a)@l/(l@l),0,1);d=np.minimum(d,np.linalg.norm(p-a-t[:,None]*l,axis=1)-(ra+(rb-ra)*t))
    return d
# The armpit of cats.py wants to know the trunk without the fore leg and the leg without the trunk. The trunk runs on from the ribs behind
# the leg to the breast before it, the upper arm is a rod inside the shoulder that passes into the leg of the model.
FORMS=['ribs','limb'];ARM=(1,)
DEPTH=(0,.1,.3,.5,.75,1,1,1,1,.9,.65,.35,.1,0,0,0) # between her legs the breast hangs low, there the armpit reaches further round than his
def trunk_(D,a=5.,b=14.2):
    i,j=[int(round((q-LOW[1]*CELL)/CELL)) for q in (a,b)];E=D.copy();z=(np.arange(D.shape[2])+LOW[2])*CELL
    for k in range(i,j+1):t=(k-i)/(j-i);E[:,k]=np.maximum(D[:,i]*(1-t)+D[:,j]*t,7-z)
    w=np.clip((z-15)/3,0,1);w=(w*w*(3-2*w)).astype(np.float32);return D*w+E*(1-w)
TRUNK_=trunk_(BODY)
def limb_(p):
    d=np.full(len(p),99.)
    for a,b,ra,rb in (((3.8,9.5,9),(4.3,10.1,14),3.1,3.5),((4.3,10.1,14),(4.6,11.6,20),3.5,3.9)):a,l=np.array(a),np.subtract(b,a);t=np.clip((p-a)@l/(l@l),0,1);d=np.minimum(d,np.linalg.norm(p-a-t[:,None]*l,axis=1)-(ra+(rb-ra)*t))
    w=np.clip((p[:,2]-9)/2,0,1);return probe(BODY,p)*(1-w)+d*w
def shape(p):
    p=np.array(p,float).reshape(-1,3).copy();p[:,0]=abs(p[:,0])
    if FORMS==['limb']:return limb_(p)
    a,b=probe(BODY if 'limb' in FORMS else TRUNK_,p),tail_(p);z=np.clip((26.5-p[:,2])/2.5,0,1);k=1.6+2.8*z*z*(3-2*z);h=np.maximum(k-abs(a-b),0)/k;return np.minimum(a,b)-h*h*k*.25
slope.__defaults__=(.15,)
S=1.1
LONG,SMALL,AHEAD=0,0,0;ROOT=(0,14.6,32.0);NAPE=31.4 # nothing is drawn out at the end
MIDDLE=(0,15,31.5) # the head is enlarged round this place in the texture
def onward(p,start):
    # How far a place is on the way from the neck to the face.
    y,z=(p.y,p.z) if isinstance(p,V) else p.T[1:];return 24.9-start+(y-HEAD.y)*.85+(z-HEAD.z)*.5
body=lambda p:p.y<18.5 or p.z<25 # all but the face, there the cage is evened out
SEAT=(0,-.5,3) # how much of the shin the skin over the legs feels, and from where to where across the body a thigh takes it along
FUR=1.5 # how much further from the bones the skin lies than on a short-haired cat
LEATHER=False # her nose is in the relief
EVEN,EVENAT=4,26 # how long and from where the skin round the mouth is evened out
NOSE,EARBACK=1.77,.6 # how far the nose lies under the middle of the head; how much further back the back of the ear bulges
LINER=.36 # how broad the dark line round the eyes is
GAPE,PADS,LOOK,EYE,CHIN=40,1.25,.72,2.72,(.6,1.15) # where the mouth ends, degrees from the side; how broad the pads of the lips and how large the eyes are, how far apart; how far under the lips the two rows of the chin run
WHISK=(1.25,1.3) # how long and how thick the whiskers are
SHIN=4;BREAK=30 # how much shorter than his the legs are, and how many degrees the top line may bend in 2 cm
calm=lambda p:onward(p,17)<0 # where the weights are evened out
# Stations along the body: the highest and the lowest point of each ring, Y and Z.
RINGS=[(-15.8,29.4,-15.8,14),(-13.4,31.4,-13.4,13.5),(-10.5,32,-10.5,14.4),(-7.6,32.2,-7.6,13.7),(-5,32,-5,12.3),(-3.2,31.6,-3.2,11),(-1.6,31.2,-1.6,10.4),(0,31,0,10.2),(1.5,30.8,1.5,10),(3.1,30.9,3.1,10),
    (4.8,31.4,5.0,10.4),(6.4,32,7.6,10.8),(8.0,33,10.2,11.2),(9.5,34.2,12.8,11.9),(10.8,35.6,15.4,13.4),(12.0,36.7,17.8,16),(13.2,37.5,19.6,19.2),(14.5,38.1,20.5,22),(15.8,38.4,20.8,24.2),(17.2,38.5,21.0,25.5),(18.6,38.5,21.6,26.3),(20.0,38.2,22.2,26.3),(21.3,37.4,22.4,26.2),(22.3,36.6,22.6,26.2),
    (23.0,35.7,22.8,26.2),(23.6,34.6,23.0,26.2),(24.1,33.4,23.2,26.2),(24.6,32.0,23.4,26.2)]
RINGS=[(a,b,float(set_back(c,d)) if c>-15 else c,d) for a,b,c,d in RINGS]
AXIS=[((a+c)/2,(b+d)/2,math.degrees(atan2(c-a,b-d))) for a,b,c,d in RINGS]
HINDAT,FOREAT,HOLE=(0,4),(10,14),(8,12) # rows and columns taken by a leg
FAN={i:radians(a) for i,a in ((0,150),(1,166),(2,169),(3,166),(4,150),(10,150),(11,166),(12,169),(13,166),(14,154))} # where the belly begins between the legs
# The legs: height, X, Y, lean back in degrees and down towards the belly.
LEGS=[(HINDAT,[(13.8,4.5,-10.4,-2,47),(12.4,4.4,-10.3,-8,40),(11.0,4.2,-10.4,-14,31),(9.7,4.0,-10.8,-18,21),(8.4,3.9,-11.0,-16,12),(7.2,3.8,-11.4,-8,4),(5.9,3.9,-11.6,0),(4.6,4.05,-11.5,0),(3.5,4.2,-11.2,0),(2.6,4.4,-10.7,0),(1.7,4.6,-10.4,0),(.5,4.8,-10.2,0)]),
    (FOREAT,[(14.2,4.6,9.6,0,47),(12.9,4.5,9.7,0,40),(11.6,4.3,9.7,0,31),(10.3,4.1,9.7,0,21),(8.9,3.9,9.5,0,12),(6.8,3.8,9.6,0),(5.0,3.9,9.7,0),(3.7,3.95,10.0,0),(2.8,4.1,10.5,0),(1.8,4.25,11.1,0),(.5,4.25,11.3,0)])]
LEGS[0]=(HINDAT,[(z,x,float(set_back(y,z)),lean+math.degrees(atan2(np.interp(z+.5,SETZ,SET)-np.interp(z-.5,SETZ,SET),1)),*roll) for z,x,y,lean,*roll in LEGS[0][1]])
EARAT,EARUP,EARTO,EARLONG=((4.4-HEAD.x)/S,(19.4-HEAD.y)/S,(37.0-HEAD.z)/S),(.345,.10,.93),(.25,1,0),5.1
earwide=lambda t:2.25*np.maximum(1-np.maximum(t,0)**1.5,0)**.88+.03
from mathutils.bvhtree import BVHTree
NET=BVHTree.FromObject(DETAIL,bpy.context.evaluated_depsgraph_get()) # in centimetres
def fitted(p,inner):
    # A point of the ear goes onto the ear of the detailed model, from the front or from behind.
    hit=lambda s:NET.ray_cast((V((p.x,p.y+s*8,p.z)))*SCALE,(0,-s,0),16*SCALE)[0]
    a=hit(1);q=a if inner else hit(-1)
    if a is None or q is None:return NET.find_nearest(p*SCALE)[0]/SCALE
    return V((p.x,q.y/SCALE if inner else max(q.y,a.y-4.2*SCALE)/SCALE,p.z))
def footed(rows,up):
    # The foot of an ear: its back and its edges run down the ear of the model until they reach the skull, the bowl goes straight in.
    foot_=[q-up*1.2 for q in rows[0]]
    for j in (0,4,5,6,7):
        q=rows[1][j].copy()
        for _ in range(60):
            if shape(q)[0]<.03:break
            n=NET.find_nearest(q*SCALE)[1];d=-V(slope([q])[0]);d-=n*d.dot(n);q=NET.find_nearest((q+d.normalized()*.12)*SCALE)[0]/SCALE
        foot_[j]=q-V(slope([q])[0])*.3
    return foot_
# The great locks that stand off the body and break its outline: the tip and the root as seen along the last triple, breadth, thickness, on both
# sides or only where they are. The rest of the hair lies closer than half a centimetre and is left to the map of normals.
FRONT,ASIDE,UNDER=(.25,1,0),(1,.15,0),(0,0,-1)
LOCKS=[((3.48,21,17.4),(3.9,21,23.2),2.7,.6,(0,1,0),2),((4.7,18.5,15.6),(6.0,18,19.4),1.7,.5,(.5,1,0),2),((4.35,17,13.4),(5.8,16,16.2),1.4,.5,(.5,1,0),2),
    ((7.6,15.9,16.0),(8,15.4,22),2.5,.5,ASIDE,2),((8.7,15.5,23.5),(9,17,28.2),2.8,.5,ASIDE,2),((9,13.1,25.6),(9,14.2,29),1.6,.5,ASIDE,2),
    ((-1.04,18,13.1),(-2.0,18,17.2),2.1,.6,FRONT,1),((2.6,18,13.1),(2.4,18,16.2),1.6,.5,FRONT,1),((1.37,17,11.9),(.9,17,14.6),1.5,.5,FRONT,1),((-1.1,16,11.7),(-1.2,16,14.2),1.4,.5,FRONT,1),((3.05,16,11.8),(3.6,16,14.3),1.3,.5,FRONT,1),((-3.5,16,11.9),(-4.0,16,14.3),1.3,.5,FRONT,1),
    ((4.45,0,10),(5.6,2.6,11),1.5,.5,(.5,0,-1),2),((1.4,-.7,9),(2.9,2.4,9),1.6,.5,UNDER,2),((3.6,-3.3,10),(4.6,-1.0,11),1.5,.5,(.5,0,-1),2),((-.2,-.3,9),(-.9,2.8,9),1.4,.5,UNDER,1),
    ((-.36,-14.5,31),(-.3,-11.9,32),1.7,.4,(0,-.57,.82),1)]
# Small ones round the tail, so that its outline is not a polygon; places on the hanging tail of the model.
BRISTLES=[((.5,-28.1,2.2),(.8,-25.2,4.0),1.5,.4,(0,.55,-.83),1),((-.7,-25.4,2.6),(-.9,-22.6,5.0),1.6,.4,(0,.55,-.83),1),
    ((3,-25.6,5.0),(2.8,-22.6,8.3),1.7,.4,(1,0,0),2),((2.6,-21.9,7.4),(2.6,-19.6,11),1.6,.4,(1,.2,0),2),((.7,-26.8,9.9),(.6,-24.2,11.9),1.6,.4,(0,-.6,.8),1),((-.8,-29,6.8),(-.7,-27,9.3),1.5,.4,(0,-.8,.6),1)]
def locks():
    global CAGE
    cover=lambda way:BVHTree.FromPolygons(way(np.array([v.co for v in cat.data.vertices])).tolist(),[f.vertices[:] for f in cat.data.polygons]);CAGE,HUNG=cover(lambda p:p),cover(lower);vs,fs=[],[]
    for tip,root_,wide,thick,o,sides in LOCKS+BRISTLES:
        cage_,lift=(HUNG,.15) if (tip,root_,wide,thick,o,sides) in BRISTLES else (CAGE,.02);first=len(vs)
        for s in (1,-1)[:sides]:
            a,b,o_=[V((q[0]*s,q[1],q[2])) for q in (root_,tip,o)];o_.normalize();aside_=o_.cross(b-a).normalized()
            def high(net,k,p):h=net.ray_cast((p+o_*(9-p.dot(o_)+a.dot(o_)))*k,-o_,24*k)[0];return h.dot(o_)/k if h else -99
            put=lambda p,h:p+o_*(h-p.dot(o_));top,low=[],[]
            for t in (0,.3,.6,.85):
                c=a.lerp(b,t);skin_=high(cage_,1,c);ridge=max(high(NET,SCALE,c),skin_+lift) if t else skin_-.1;w=wide/2*min(1,.5+1.5*t)*(1-t)**.6;side_=[c-aside_*w,c+aside_*w];side_=[put(q,max(high(cage_,1,q)-.12,ridge-thick)) for q in side_]
                top+=[side_[0],put(c,ridge),side_[1]];low+=side_ if t else []
            end=put(b,max(high(NET,SCALE,a.lerp(b,.96)),high(cage_,1,b)+lift*2));k=len(vs);n_=k+len(top)+1;vs+=top+[end]+low+[end];new=[[k+3*i+j,k+3*i+j+1,k+3*i+j+4,k+3*i+j+3] for i in range(3) for j in (0,1)]+[[k+9,k+10,k+12],[k+10,k+11,k+12]]
            under_=[[n_+2*i,n_+2*i+2,n_+2*i+3,n_+2*i+1] for i in (0,1)]+[[n_+4,n_+6,n_+5]];q=new[0];turned=(vs[q[1]]-vs[q[0]]).cross(vs[q[3]]-vs[q[0]]).dot(o_)<0;fs+=[q[::-1] for q in new+under_] if turned else new+under_
        if cage_ is HUNG:vs[first:]=[V(q) for q in raise_(np.array(vs[first:]))]
    assert max(abs(x) for q in vs for x in q)<60;pieces.append(mesh('Lock',vs,fs));print('LOCKS',len(fs),flush=True)
def hang(o):
    # A lock goes with the skin under it.
    for v in o.data.vertices:
        q,_,f,_=CAGE.find_nearest(v.co);w={}
        for k in cat.data.polygons[f].vertices:
            for n,g in W[k].items():w[n]=w.get(n,0)+g/((cat.data.vertices[k].co-q).length+.05)
        yield w
# The opening of the eyes is an almond, slanted, its upper lid flatter than the lower.
def almond(k,h):return 1.50*k,(.95 if h>0 else 1.05)*h*(.84+.16*abs(h))-.28*max(-k,0)**3+.08*max(k,0)**2
# ---- The coat, called by cat_coat.py. The patches and the colours are taken from photographs of the real cat ----
INK=dict(soft=(.50,.29,.16),line=(.23,.125,.09),corner=(.34,.17,.15),under=(.96,.93,.88),groove=(.66,.44,.42),lips=(.56,.35,.34),lip=(.86,.76,.73),dots=(.78,.71,.68),toes=(.70,.64,.62),pads=(.86,.60,.57),
    nose=(.84,.55,.52),inside=(.86,.63,.56),hair=(.16,.30,.33),behind=(.72,.44,.22),edge=(.80,.58,.38))
HN=np.zeros_like(HV);q=np.cross(HV[HF[:,2]]-HV[HF[:,0]],HV[HF[:,3]]-HV[HF[:,1]])
for i in range(4):
    for a in range(3):HN[:,a]+=np.bincount(HF[:,i],q[:,a],len(HV)).astype(np.float32)
HN/=np.maximum(np.linalg.norm(HN,axis=1),1e-9)[:,None]
def spread(v,s,size=.3):
    # The mean of v over the skin of the detailed model within about s of any place.
    lo=HV.min(0)-1.5;i=((HV-lo)/size+.5).astype(int);dims=i.max(0)+6;flat=np.ravel_multi_index(i.T,dims);v=np.c_[np.ones(len(HV)),v]
    grid=[soft(np.bincount(flat,a,dims.prod()).reshape(dims).astype(np.float32),s*CELL/size) for a in v.T]
    def at(q):
        q=np.clip((q-lo)/size,0,dims-1.001);i=q.astype(int);t=q-i;out=0
        for c in np.ndindex(2,2,2):
            j=tuple((i+c).T);out=out+np.prod(np.where(c,t,1-t),1)[:,None]*np.stack([g[j] for g in grid],1)
        return out[:,1:]/np.maximum(out[:,:1],1e-6)
    return at
def on_tail(p):q=p.copy();q[:,0]=abs(q[:,0]);return np.concatenate([probe(BODY,i)-tail_(j) for i,j in zip(np.array_split(q,40),np.array_split(p,40))])
def lie(p,n):
    # First as a hand would comb her: back along the body, down the ruff and the legs, outwards from the nose, along the tail.
    tail=on_tail(p)>0;y,z=p[:,1],p[:,2];side=np.array((0,-1,-.45))*np.ones_like(p);k=lambda t:np.clip(t,0,1)[:,None]
    for a,way in ((step((y-7)/6)*step((36-z)/5),(0,-.25,-1)),(step((13-z)/4),(0,-.15,-1)),(step((3.2-z)/1.4),(0,1,-.35))):side=side*(1-k(a))+np.array(way)*k(a)
    a=k(step(onward(p,16.5)/4));side=side*(1-a)+unit(p-np.array(H(0,6.4,-1.2)))*a
    for a_,b_ in zip(TAIL,TAIL[1:]):
        l=np.subtract(b_,a_);near_=np.exp(-(np.linalg.norm(p-np.add(a_,b_)/2,axis=1)/4)**2);side=np.where(tail[:,None],side*.3+unit(l[None])*near_[:,None]*3,side)
    side=unit(side-n*(side*n).sum(1)[:,None]);cross_=np.cross(n,side)
    # Then the locks of the model turn it: along a lock its skin changes least.
    ns=unit(spread(HN,1.)(HV));g=HN-ns*(HN*ns).sum(1)[:,None];six=((0,0),(1,1),(2,2),(0,1),(0,2),(1,2));t=spread(np.stack([g[:,i]*g[:,j] for i,j in six],1),.7)(np.where(tail[:,None],lower(p),p))
    T=np.empty((len(p),3,3))
    for k_,(i,j) in enumerate(six):T[:,i,j]=T[:,j,i]=t[:,k_]
    back=lambda v:np.where(tail[:,None],v@lifted,v);u,v=back(side),back(cross_);of=lambda a,b:np.einsum('ni,nij,nj->n',a,T,b);size=np.trace(T,axis1=1,axis2=2)+1e-6
    turn_=.5*np.arctan2(-2*of(u,v),of(v,v)-of(u,u)+.35*size);turn_*=1-step(onward(p,18)/3)*(~tail);return unit(side*np.cos(turn_)[:,None]+cross_*np.sin(turn_)[:,None])
def patches(p):
    # How far a place lies inside the ginger, less than nothing in the white. X is her right.
    p=before(p);x,y,z=p.T;ax=abs(x);to=lambda v,a,b:np.interp(v,a,b)
    ys=(-17,-15,-13,-11,-9,-7.5,-6,-4,-2,0,2,4,6,7.5,9);right=(26,22,17.5,16,18.5,21.5,19.8,17.8,17,17.2,17.8,18.8,21,28,40);left=(26,22,17.8,16.8,20.5,24.4,23.6,19.6,17.2,16.6,17.4,19.8,24.5,31,40)
    a=step((x+3)/6);saddle=np.minimum(z-(to(y,ys,left)*(1-a)+to(y,ys,right)*a),(8.4-.25*ax-y)*1.2)
    face=np.minimum(ax-to(z,(29,31,32,33,34,35,36,37),(9,2.3,1.35,1.05,.62,.1,-1.5,-6)),z-to(ax,(2,3.5,5,6.5,8,10),(31.2,30.9,30.3,29.4,28.7,28.3)))
    mask=np.minimum(face,y-to(z,(28,30,32,34,35.4,36.4),(18,16.4,15.7,15.2,13.2,11.4))+np.where(z>33.6,.25*np.maximum(4-ax,0),0))
    hock=.7-np.linalg.norm((p-(5.0,-14.6,6.0))/(1,1,1.2),axis=1);return np.maximum(np.maximum(saddle,mask),hock)
def ramp(t,*stops):t=np.clip(t,0,1)*(len(stops)-1);return np.stack([np.interp(t,range(len(stops)),c) for c in zip(*stops)],1)
def colours():
    global COPY,COAT
    COPY=copied();_,there,deep=COPY;tail=on_tail(p)
    # How far a place stands out of the hair round it: the tops of the locks are light, between them it is dark.
    bump=lambda s:(deep*((there-spread(HV,s)(there))*n_there).sum(1));n_there=np.where((tail>0)[:,None],n@lifted,n);h1=np.clip(bump(.45)/.07,-1,1);h2=np.clip(bump(1.2)/.25,-1,1)
    tatter=hair(.75,3.4,12);along=np.zeros(len(p));best=np.full(len(p),99.);far=0
    for a_,b_ in zip(TAIL,TAIL[1:]):
        l=np.subtract(b_,a_);t=np.clip((p-a_)@l/(l@l),0,1);d=np.linalg.norm(p-a_-t[:,None]*l,axis=1);k=d<best;best[k]=d[k];along[k]=(far+t*np.linalg.norm(l))[k];far+=np.linalg.norm(l)
    along/=far;brush=step((tail+.6)/1.2)
    # The edge of a patch runs along the hair in tatters: every lock takes its colour from further up.
    free=(1-.65*short)*(1-.35*head);inside=patches(p-f*(.9*free)[:,None])+free*np.clip(.35*tatter+.2*lock+.25*h2+.55*strand+.30*fine,-1.5,1.5)+.10*(1-free)*strand
    red=step(inside/(.5+3.6*free)+.5)*(1-brush)+brush
    spine=step((z-26)/5)*(1-head)*(1-brush);stripe=head*np.clip(np.maximum(mark((1.55,3.6,2.9),(.40,2.8,1.7)),np.maximum(mark((.55,2.6,4.1),(.30,2.6,1.6)),mark((4.3,4.2,.35),(1.7,2.2,.50))))*(1+.35*strand),0,1)
    t=.53+.08*h1+.07*h2+.04*strand+.03*fine+.03*lock+.10*wide-.05*spine+.04*step((22-z)/5)*(1-brush)*(1-head)+.17*(1-step((inside-.5)/(1+4.5*free)))*(1-brush)-.27*stripe
    ginger=ramp(t,(.38,.19,.09),(.58,.335,.155),(.765,.495,.265),(.885,.67,.41),(.96,.81,.58))
    cream=ramp(t+.15,(.66,.47,.26),(.82,.65,.40),(.915,.80,.57),(.97,.90,.73),(1,.965,.87));pale=brush*step((along-.06)/.55)*np.clip(.88+.08*tatter-.18*step((n[:,2]-.1)/.8),0,1);ginger=ginger*(1-pale[:,None])+cream*pale[:,None]
    w=.72+.055*h1+.05*h2+.025*strand+.02*fine+.025*lock+.04*short;white=ramp(w,(.74,.68,.64),(.865,.82,.78),(.935,.905,.87),(.98,.96,.92),(1,.985,.955))
    # Between the two lies a light apricot, so that the one runs softly into the other.
    half=(white+ginger)*(.525,.525,.50);a,b_=np.clip(2*red,0,1)[:,None],np.clip(2*red-1,0,1)[:,None];col=(white*(1-a)+half*a)*(1-b_)+ginger*b_;dim=sh[:,None];col=col*(dim+(1-dim)*np.array((.38,.24,.26)))
    COAT=col.copy();return col,amount*(strand*.32+lock*.2+.22*h1)+.16*fine
def over():
    # The leather of the nose, which is part of her skin, and the ears: pink with long white hair across, outside like the coat.
    wing=np.interp(z,(28.75,29.0,29.35,29.7,30.1,30.45,30.7),(0,.14,.46,.92,1.0,.78,.0));leather=skin_*step((y-23.2)/.5)*step((wing-ax)/.10+.5)*(z>28.6)*(z<30.8)
    pink=tone(INK['nose'])*(1+.03*fine+.10*np.exp(-(((ax-.2)/.5)**2+((z-30.25)/.22)**2)))[:,None];hole=np.exp(-(((ax-.60)/.27)**2+((z-29.60-.30*(ax-.6))/.13)**2));pink=pink*(1-hole[:,None]*tone((.55,.72,.70)))*(1-.35*np.exp(-(ax/.05)**2)*step((29.5-z)/.2))[:,None]
    col[:]=col*(1-leather[:,None])+pink*leather[:,None]
    # The lids are light behind their dark edge, or a closed eye would be a hole.
    a=(near_*step((-.025-r)/.05)*.9)[:,None];col[:]=col*(1-a)+tone((.74,.50,.31))*a
    ear=kind==3
    for s in (-1,1):
        k=ear&(x*s>0);up,to=[np.array(q)*(s,1,1)/np.linalg.norm(q) for q in (EARUP,EARTO)];across=np.cross(up,to);across*=np.sign(across[0])*s;g=p[k]-np.array(H(*EARAT))*(s,1,1);t=np.clip(g@up/EARLONG,0,1);a=g@across/earwide(t) # -1 at the inner edge, 1 at the outer
        front=step((n[k]@to+.05)/.3);u,v=g@across,g@up;grass=.5*lock[k]+.35*strand[k];dice=np.random.default_rng(3)
        skin=ramp(.30+.62*t+.10*np.clip(-a,-1,1)+.05*wide[k],(.64,.35,.30),(.80,.51,.44),(.90,.65,.57),(.955,.78,.70))
        for i in range(64):
            # One hair of the fan: it springs from the side of the head, bends over and ends beyond the outer edge.
            h=.45+3.1*dice.random()**.8;w=float(earwide(h/EARLONG));q0,q1=np.array((-w*dice.uniform(.35,.95),h)),np.array((w*dice.uniform(.55,1.1),h+dice.uniform(-.35,.35)));up_=dice.uniform(.15,.5);thick=dice.uniform(.035,.075);light=dice.uniform(.86,1.)
            j=np.clip((u-q0[0])/(q1[0]-q0[0]),0,1);far_=np.hypot(u-q0[0]-j*(q1[0]-q0[0]),v-q0[1]-j*(q1[1]-q0[1])-up_*4*j*(1-j));on_=step((thick*(1-.75*j)*step(j/.12)-far_)/.03+.5)[:,None]*.9;skin=skin*(1-on_)+tone((.99,.955,.905))*light*on_
        fringe=step((.15-t+.045*grass)/.06)[:,None];soft_=COAT[k]*.45+tone((.90,.69,.44))*(1+.06*grass)[:,None]*.55;skin=skin*(1-fringe)+soft_*fringe;edge_=step((abs(a)-.86+.03*grass)/.10)[:,None];skin=skin*(1-edge_)+soft_*edge_
        col[k]=(skin*front[:,None]+COAT[k]*(1-front)[:,None])*sh[k][:,None]**.3
def plant():pass
# The sun is kept out from behind the locks, and from between the hind legs, where the skin folds as she walks. Centimetres of the finished cat.
def hidden(p,n):
    if shape((np.array(p)/SCALE+np.array(n)*.6)[None])[0]<-.1:return .9
    y=before(np.array(p)/SCALE)[0,1]*SCALE;return float(.9*ease((.45-n[0]*(1 if p.x>0 else -1)*max(0,min(1,abs(p.x)/2-1)))/.5)*ease((4.6-abs(p.x))/1.6)*ease((15.5-p.z)/3.5)*ease((p.z-3)/2)*ease((-1.5-y)/2)*ease((y+15.5)/2.5))
GENTLE=.5 # how much of the relief is left in the map of normals, 1 is all of it
STEEP=.45 # how far a lock may turn from the skin of the cage, or the undercuts would be black
def copied():
    # Every texel looks along the normal of the cage for the skin of the detailed model near it: the normal there, how far to trust it, the place.
    def see(p,n):
        # The normal of the model there and how far to trust it: nothing where it is far away or turned from the cage.
        out,sure,spot=n.copy(),np.zeros(len(p),np.float32),p.copy();todo=np.arange(len(p));face=np.full(len(p),-1);place=np.zeros_like(p)
        for reach in (1.5,.4):
            a,d=((p[todo]+n[todo]*reach)*SCALE).tolist(),(-n[todo]).tolist();cast_=NET.ray_cast;got=[(k,h[0][:],h[2]) for k,h in zip(todo.tolist(),(cast_(i,j,(reach+.8)*SCALE) for i,j in zip(a,d))) if h[0]]
            if not got:continue
            k=np.array([g[0] for g in got]);f=np.array([g[2] for g in got]);x_=np.array([g[1] for g in got],np.float32)/SCALE
            c=HF[f];w=1/(((HV[c]-x_[:,None])**2).sum(2)+1e-5);m_=unit((HN[c]*w[:,:,None]).sum(1));up_=(m_*n[k]).sum(1);good=up_>.08;k,m_,x_,up_=k[good],m_[good],x_[good],up_[good,None]
            m_=np.where(up_<STEEP,n[k]*STEEP+unit(m_-n[k]*up_)*(1-STEEP**2)**.5,m_)
            out[k]=m_;spot[k]=x_;sure[k]=1-step((np.linalg.norm(x_-p[k],axis=1)-.8)/.6);todo=np.setdiff1d(todo,k)
        return out,sure,spot
    c=corner[tri];fur_=np.isin(kind,(0,3));P0,N0=p[fur_].astype(np.float32),n[fur_].astype(np.float32);away=on_tail(P0);places=P0.copy()
    # Near the root of the tail the pictures of the rump and of the lifted tail run into each other.
    much=np.where(kind[fur_]==0,step(.5+away/1.6),0).astype(np.float32);on=np.zeros_like(N0);total=np.zeros(len(P0),np.float32)
    for w,there,back_ in ((1-much,lambda q,v:(q,v),lambda v:v),(much,lambda q,v:(lower(q).astype(np.float32),(v@lifted).astype(np.float32)),lambda v:v@lifted.T)):
        k=np.nonzero(w>0)[0];m_,s_,x_=see(*there(P0[k],N0[k]));most=w[k]>=.5;places[k[most]]=x_[most];on[k]+=back_(m_)*(w[k]*s_)[:,None];total[k]+=w[k]*s_
    # Where the lifted tail leaves the rump there is nothing to copy.
    total*=1-np.where(kind[fur_]==0,np.exp(-(away/.9)**2)*step((27-P0[:,2])/2.5)*step((-13-P0[:,1])/1.5),0)
    # Where the copy breaks off it fades over the width of one cell of the cage.
    c_,w=c[fur_],bary[ys,xs][fur_];held=np.bincount(c_.ravel(),(w*total[:,None]).ravel())/np.maximum(np.bincount(c_.ravel(),w.ravel()),1e-6);total*=step(((held[c_]*w).sum(1)-.45)/.45)
    # Round the eyes the lids of the cage are finer than those of the model.
    e_=P0-np.array(middle);e_[:,0]=abs(P0[:,0])-middle.x;total*=np.where(kind[fur_]==0,step((np.linalg.norm(e_,axis=1)-BALL*1.12)/.35),1);on=unit(on*(total/np.maximum(np.linalg.norm(on,axis=1),1e-6))[:,None]+N0*(1-total)[:,None])
    print('RELIEF trusted',float((total>.5).mean().round(3)),flush=True);there,deep=p.astype(np.float32),np.zeros(len(p),np.float32);there[fur_]=places;deep[fur_]=total;return on,there,deep
def emboss():
    # The locks of the detailed model as a map of normals.
    c=corner[tri];fur_=np.isin(kind,(0,3));on=COPY[0]
    # Into the frame of the corner the texel lies between, as the engine will take it out again.
    m.calc_tangents(uvmap='UVMap');L=len(m.loops);T3,S3,N3=np.empty(L*3,np.float32),np.empty(L,np.float32),np.empty(L*3,np.float32);m.loops.foreach_get('tangent',T3);m.loops.foreach_get('bitangent_sign',S3);m.loops.foreach_get('normal',N3);T3,N3=T3.reshape(-1,3),N3.reshape(-1,3)
    l_=loops_of[tri[fur_]];assert all(m.loops[int(i)].vertex_index==j for i,j in zip(l_[:2000,0],c[fur_][:2000,0]));w=bary[ys,xs][fur_][:,:,None];mix=lambda a:unit((a[l_]*w).sum(1));B3=np.cross(N3,T3)*S3[:,None]
    frame=np.stack([mix(T3),mix(B3),mix(N3)],2).astype(float);v=unit(np.linalg.solve(frame,on[:,:,None].astype(float))[:,:,0]);v[:,2]=np.maximum(v[:,2],.05);v=unit(unit(v)*GENTLE+(0,0,1-GENTLE))
    deep_=np.zeros((SIZE,SIZE,4),np.float32);deep_[:]=(.5,.5,1,1);deep_[ys[fur_],xs[fur_],:3]=v*.5+.5
    img=bpy.data.images.new('CatGingerRelief',SIZE,SIZE,alpha=False);img.colorspace_settings.name='Non-Color';img.pixels.foreach_set(deep_.ravel());img.filepath_raw=root+'/art/CatGingerRelief.png';img.file_format='PNG';img.save()
