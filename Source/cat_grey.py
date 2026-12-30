# The grey cat, read by cats.py: a stocky British tom with a little Maine Coon in him, his short dense fur and his collar.
FILES=('Cat.blend','CatGrey.png','cat_grey.glb')
# ---- The joints ----
# He stands as a live cat does: long bones after tomcats (Vet. Sci. 2024, 11, 522), joints half open, the spine close under the back,
# the hip almost under the root of the tail and the knee level with the belly,
# the elbow level with the breast bone, the hock a quarter of the way up. tests/cats.gd measures it.
HEAD=V((0,23.4,36.8)) # middle of the skull; the face is measured from here
FORE=[(4.0,10.5,30.8),(4.7,15.4,24.2),(4.7,6.4,16.4),(4.0,7.5,5.0),(3.9,9.4,1.3)] # shoulder blade, shoulder, elbow, wrist, ball of the paw
HIND=[(4.0,-13.0,27.5),(5.2,-6.0,16.7),(4.6,-17.1,8.4),(4.4,-15.6,2.0),(4.4,-13.0,1.2)] # hip, knee, hock, heel of the paw, ball
DENT,TOED=(.20,.15),None # how deep and how broad the furrows between the toes are; below which height and at which degrees from the front the columns of a paw stand to meet its toes
PAWS=((3.9,9.4),(4.4,-13.0));TOE=.9 # where the paws stand and how broad they are
TAIL=[(0,-16.0,27.0),(0,-20.6,25.4),(0,-25.2,22.8),(0,-29.9,20.4),(0,-35.2,19.7),(0,-40.2,18.5),(0,-45.2,18.5)]
SPINE=[('Hips',-12.4,27.2),('Loin',-6.7,27.7),('Spine',-2.6,27.8),('Ribs',.9,27.4),('Chest',6.2,26.8),('Neck',12.0,27.6),('Nape',14.2,29.8),('Head',18.6,34.1)]
CROWN=(29,37.8) # where the bone of the head ends
FY=0 # how far the face stands from where cats.py expects it
CENTRE,ALONG=V((0,16.9,32.0)),V((0,.71,.704)) # the middle of the collar and the way of the neck through it
RISE,COLLAR=(0,.80,.60),True # the way of the neck where it leaves the shoulders
# ---- The forms ----
# The trunk: rump, a round belly with a small pouch, ribs, breast, and the blades of the shoulders a little over the back.
ball((0,-11.2,25.4),(7.4,6.3,6.9));ball((0,-1.4,23.5),(9.3,9.6,8.3),4);ball((0,6,23.4),(8.5,9.2,8.6),4);ball((0,11.9,24.3),(7.3,6.3,7.4),4);ball((0,-.4,17.9),(5.2,5.6,2.9),4)
ball((0,-12.4,26.2),(4.6,4.2,3.6),3);ball((0,-6.6,26.6),(5.8,5.6,5.0),4);ball((0,5.2,26.7),(5.4,9.8,4.1),4);ball((0,8.8,27.5),(4.6,6.2,4.2),4)
# The neck goes forward out of the shoulders and is thinner than the head.
ball((0,13.0,28.0),(7.2,5.8,6.8),4,turn('X',44));ball((0,17.0,32.0),(5.8,4.9,5.4),3,turn('X',46))
ball((0,14.8,26.0),(5.5,3.7,5.6),3,turn('X',12))
rod(TAIL,(2.75,2.3,2.2,2.25,2.2,1.95,1.35),2.3)
ball((3.9,11.8,26.6),(2.7,3.4,5.6),3,turn('X',28))
ARM=len(FORMS);ball((5.0,10.4,20.8),(3.3,4.2,5.4),2.4,turn('X',-38))
rod([(4.8,10.2,19.6),(4.75,7.9,15.6),(4.5,7.3,11.0),(4.05,7.6,5.4),(3.95,8.6,2.7)],(3.5,2.95,2.4,1.85,1.85),2.6);ball((5.4,5.6,15.4),(1.6,2.2,3.2),2.2,turn('X',-14));ARM=range(ARM,len(FORMS))
# The thigh: the muscle in front of the bone, the knee, and the muscles behind it, which run from the seat down to the calf. Without them the
# rump stands out behind the legs like a wedge.
ball((5.3,-9.4,21.2),(4.1,5.0,7.2),1.8,turn('X',30));ball((5.4,-6.6,16.4),(2.9,2.7,3.6),1.6,turn('X',30))
rod([(4.3,-13.7,22.6),(4.9,-12.6,16.8),(4.8,-13.8,12.4)],(3.2,2.8,1.9),3,2)
rod([(5.2,-7.0,15.9),(4.95,-11.3,12.4),(4.6,-16.4,8.7),(4.5,-16.3,5.4),(4.4,-15.1,2.7)],(2.7,2.3,1.6,1.55,1.7),1.6);ball((4.6,-17.9,8.7),(1.0,1.0,1.4),1)
paws()
# The head: a round skull, heavy cheeks, a short broad muzzle over a firm chin.
S=1.2
lump((0,0,.1),(4.95,5.5,4.95),2);lump((0,2.2,1.7),(4.3,3.0,2.6),2.5);lump((3.3,.8,-1.75),(3.45,4.1,3.3),2.5,turn('Z',14));lump((2.3,-1.0,2.6),(2.4,2.6,2.0),2.5)
lump((0,2.6,-2.9),(3.0,3.3,1.9),2.5);lump((0,4.75,-.75),(1.4,2.7,1.45),1.5,turn('X',-26));lump((2.45,3.8,2.0),(1.9,1.35,.8),1.2,turn('Y',10))
lump((2.4,3.7,-1.5),(1.7,1.7,1.3),1.8);lump((0,5.2,-3.85),(1.6,1.65,1.1),1.3);lump((1.35,5.65,-2.45),(1.7,1.75,1.35),.8);lump((0,6.0,-1.9),(.95,.95,.8),.9)
# The scruff: one muscle from the shoulders to the back of the skull. Without it the top line breaks at the withers, at the collar and behind the ears.
rod([(0,12.8,29.5),(0,18.6,35.8)],(4.4,4.3),3)
for depth,c,r in ((-.12,(0,7.4,-2.5),(.3,1.2,.8)),(-.14,(1.5,6.0,-3.3),(1.6,1.6,.35)),(-.35,(1.5,4.8,.3),(.65,1.2,.8)),(-.25,(0,4.8,1.5),(1.1,1.1,.8)),(-.22,(3.3,4.6,-2.5),(.7,1.5,1.3))):
    MARKS.append((depth,np.array(H(*c)),np.array(r)*S))
MARKS+=[(-.45,np.array((4.8,1.9,17.0)),np.array((2.6,1.6,4)))]

# He is modelled short with a large head, that is easier to lay the cage on. At the end his back is pulled out between the legs
# and the head shrinks to its true size.
LONG,SMALL,AHEAD=6,.10,.4
MIDDLE,ROOT=(0,18,35.4),(0,18.5,33.4) # the head is enlarged round the first in the texture and shrinks to the second
NAPE=32.4 # the height where the neck passes into the head
def onward(p,start):return p.y-start+(p.z-NAPE)*.35 if isinstance(p,V) else p[:,1]-start+(p[:,2]-NAPE)*.35 # how far a place is on the way from the neck to the face
body=lambda p:p.y<24 # all but the face, there the cage is evened out
SEAT=(.5,.4,2.6) # how much of the shin the skin over the legs feels, and from where to where across the body a thigh takes it along
FUR=0 # how much further from the bones the skin lies than on a short-haired cat
locks=lambda:None # his hair has no locks
LEATHER=True # his nose is a piece of its own
EVEN,EVENAT=4,23 # how long and from where the skin round the mouth is evened out
NOSE,EARBACK=1.92,0 # how far the nose lies under the middle of the head; how much further back the back of the ear bulges
LINER=1 # how broad the dark line round the eyes is
GAPE,PADS,LOOK,EYE,CHIN=46,1,1,2.95,(.75,1.45) # where the mouth ends, degrees from the side; how broad the pads of the lips and how large the eyes are, how far apart; how far under the lips the two rows of the chin run
fitted,footed=lambda p,inner:p,lambda rows,up:rows[0] # his ears stay as they are written here
WHISK=(1,1) # how long and how thick the whiskers are
DEPTH=(0,.1,.3,.5,.75,1,1,1,.8,.45,.15,0,0,0,0,0) # how deep the armpit is, for each column of the leg from the front round the outer side
SHIN=0;SCALE=1;BREAK=13 # how much shorter than his own the legs are, and how many degrees the top line may bend in 2 cm
calm=lambda p:p.y<12.5 or p.z<24 # where the weights are evened out, the neck keeps its clean cuts for the collar
# Stations along the body: Y and Z of the axis and how far the ring leans back, degrees.
AXIS=[(-15.2,25.8,0),(-12.6,25.3,0),(-9.6,24.6,0),(-6.8,23.8,0),(-4.2,23.3,0),(-1.9,23.2,0),(.4,23.3,0),(2.6,23.5,0),(4.6,23.7,2),(6.9,23.9,6),(9.2,24.2,12),(11.4,25.2,22),(13.2,26.8,34),
    (15.0,29.0,45),(16.8,31.3,49),(18.4,33.3,45),(20.0,34.8,37),(21.6,35.7,28),(22.9,36.2,20),(24.1,36.4,13),(25.2,36.4,7),(26.2,36.2,3),(27.1,35.9,0),(27.9,35.5,-2),(28.6,35.0,-3),(29.2,34.6,-3)]
HINDAT,FOREAT,HOLE,FAN=(0,4),(8,12),(8,12),{} # rows and columns taken by a leg
# The legs: height, X, Y, lean back in degrees and down towards the belly.
LEGS=[(HINDAT,[(19.0,5.2,-10.2,-5,31),(16.8,5.2,-9.5,-14,22),(14.8,5.1,-9.8,-24,12),(13.0,4.95,-11.1,-34),(11.2,4.8,-13.5,-36),(9.4,4.6,-15.9,-18),(7.4,4.5,-16.6,4),(5.4,4.45,-16.2,8),(3.7,4.4,-15.2,-6),(2.6,4.4,-14.0,-8),(1.5,4.4,-13.3,0),(.6,4.4,-13.2,0)]),
    (FOREAT,[(18.6,4.8,8.9,0,46),(17.6,4.8,8.3,0,38),(16.6,4.75,7.7,0,30),(14.8,4.7,7.2,0,12),(12.8,4.6,7.1,0),(10.4,4.5,7.2,0),(8.2,4.3,7.3,0),(6.5,4.15,7.5,0),(5.1,4.05,7.7,0),(3.8,4.0,8.2,0),(2.6,3.9,9.0,0),(1.5,3.9,9.4,0),(.6,3.9,9.4,0)])]
EARAT,EARUP,EARTO,EARLONG=(3.75,-.5,2.75),(.36,-.05,.93),(.56,.83,.04),6.3
earwide=lambda t:2.75*np.maximum(1-np.maximum(t,0)**1.7,0)**.62+.02
# The opening of the eyes: the upper lid is flatter than the lower one, the outer corner is higher, the inner one runs down to the nose.
def almond(k,h):return 1.38*k,(.70 if h>0 else .98)*h*(.80+.20*abs(h))-.27*max(-k,0)**3+.10*max(k,0)**2
# ---- The coat, called by cat_coat.py ----
INK=dict(soft=(.25,.24,.26),line=(.105,.09,.10),corner=(.12,.10,.11),under=(.62,.63,.65),groove=(.20,.175,.185),lips=(.17,.145,.155),lip=(.27,.245,.255),dots=(.24,.23,.245),toes=(.20,.19,.205),pads=(.36,.30,.315),nose=(.235,.205,.22),inside=(.275,.235,.235),hair=(.10,.10,.105),behind=(.42,.425,.45),edge=(.56,.57,.595))
def lie(p,n):
    x,y,z=p.T;q=p-np.array(HEAD);head=step(onward(p,16.5)/3)[:,None]
    side=np.array((0,-1,-.28))*np.ones_like(p);front=np.array((0,-.1,-1))
    a=(step((n[:,1]-.1)/.6)*step((y-6)/5))[:,None];side=side*(1-a)+front*a
    leg=step((17-z)/5)*step((abs(x)-1.5)/1.5)*(y>-23);a=leg[:,None];side=side*(1-a)+np.array((0,-.2,-1))*a
    a=(step((3.4-z)/1.4)*(y>-23))[:,None];side=side*(1-a)+np.array((0,1,-.35))*a
    face=unit(q-np.array((0,6.6,-1.2))*S);side=side*(1-head)+face*head
    return unit(side-n*(side*n).sum(1)[:,None])
def colours():
    # The colour of the hair and how it stands up or lies, for the light.
    tint(np.ones(len(p)),(.485,.488,.496))
    back=step((z-20.5)/11)*(1-head);tint(.45*back,(.405,.406,.415))
    tint(.55*step((19-z)/5)*step((5.5-ax)/2)*step((-n[:,2]-.2)/.6),(.53,.51,.505))
    limb=step((13-z)/9)*(y>-23);tint(.75*limb,(.590,.595,.605))
    tint(.5*step((-18.5-y)/6),(.415,.42,.445))
    tint(.95*muzzle,(.675,.680,.690));tint(.55*mark((0,6,-.6),(.9,2.5,1.4))*head,(.56,.565,.585))
    # The ghost of a tabby pattern on the forehead: two dark bands from the brows to the ears, a light one between them.
    tint(.95*head*mark((2.3,2.6,2.6),(1.2,3.4,1.6)),(.315,.315,.332));tint(.7*head*mark((0,3.2,3.0),(.6,3,2.4)),(.60,.607,.62))
    tint(.55*head*step((qx-2.9)/2.0)*step((.6-qz)/2.5),(.565,.572,.588))
    tint(.45*head*mark((0,6.0,-4.3),(1.5,1.5,.7)),(.50,.49,.49))
    value=1+amount*(.040*strand+.034*fine+.018*lock)+.06*wide+short*.05*fine
    col=fur*value[:,None]
    light=np.clip((strand+.5*fine-1.0)/1.6,0,1)*(.13+.08*limb+.05*head)*(1-.6*short);col=col*(1-light[:,None])+tone((.750,.752,.762))*light[:,None]
    gap=np.clip((-lock-.55*strand-1.25)/1.3,0,1)*.09*(1-short);col=col*(1-gap[:,None])+tone((.265,.255,.275))*gap[:,None]
    return col*sh[:,None],amount*(strand*.6+lock*.5)+.3*fine
def over():pass # nothing more to paint
hidden=lambda p,n:0 # no skin of his is kept from the sun
def plant():
    # Tufts: one triangle each, scattered where the skin has none of its own detail.
    face_free=~((hy>-1.5)&(hz<2.6)&((abs(hx)<3.4)|(hz<-3))&(hz>-7))*np.where((hy>-3)&(hz>1),.25,1)
    sole=(at_[:,2]>1.2)*(abs((at_-np.array(CENTRE))@np.array(ALONG)-.7)>1.7) # nor through the collar
    like=(shape(at_)>-.4)*(1.+1.6*step((at_[:,1]-14)/4)*(hy<3)+.9*step((17-at_[:,2])/4)*(at_[:,2]>4)+.9*(at_[:,1]<-22)+1.0*step((abs(at_[:,0])-5)/2)*(at_[:,1]<-4))*face_free*sole
    number=min(int(os.environ.get('TUFTS',5000)),LIMIT-spent-WHISKERS);chance=like*area;chosen=rng.choice(len(tris),number,p=chance/chance.sum())
    for k in chosen:
        u,v=rng.random(2)
        if u+v>1:u,v=1-u,1-v
        w=np.array((1-u-v,u,v));c=corner[tris[k]];p0=w@P[c];n0=w@N[c];n0/=np.linalg.norm(n0);d0=w@flow[c];d0/=max(np.linalg.norm(d0),1e-6);side=np.cross(n0,d0)
        q0=(p0-np.array(HEAD))/S;long=(1.25 if p0[2]>13 else .85)+(.5 if 14<p0[1]<22 else 0)+(.35 if p0[1]<-22 else 0);long*=rng.uniform(.75,1.25);wide_=rng.uniform(.17,.27);d1=d0+side*rng.uniform(-.25,.25)
        tri3=[p0+side*wide_-n0*.10,p0-side*wide_-n0*.10,p0+d1*long+n0*long*rng.uniform(.05,.13)]
        # The picture goes on under the tuft: its corners take the place they lie over.
        base=P[c];M_=np.stack([base[1]-base[0],base[2]-base[0]],1);uvs=UV[loops_of[tris[k]]]
        for i,pt in enumerate(tri3):
            # shortcut: the tip looks at most .5 cm ahead, or it would leave the island of the texture.
            look=pt if i<2 else p0+d1*.5;s_,*_=np.linalg.lstsq(M_,look-base[0],rcond=None);s_=np.clip(s_,-.25,1.25)
            vs_.append(pt);uv_.append((uvs[0]+(uvs[1]-uvs[0])*s_[0]+(uvs[2]-uvs[0])*s_[1]+.5)/SIZE);co_.append((0,0,1 if i==2 else 0,1));no_.append(n0)
        we_.extend([weigh(w,c)]*3)
    faces_.extend([3*k,3*k+1,3*k+2] for k in range(number))
