"""What moves the cats: poses, steps and clips written by hand. The poses themselves stand in Source/cat_grey_moves.py and
Source/cat_ginger_moves.py. Reads the .blend of the cat, adds the clips and writes his glb. CAT=ginger takes her, without it the grey one.
Blender --background --factory-startup --python-exit-code 1 -P Source/cat_moves.py        also run by cats.py
A pose is a set of numbers: where the hips are, how the back bends, where every paw stands. The legs reach for their paws by
themselves, so a paw that stands does not slide. Centimetres and degrees; pitch lifts the nose, yaw turns left, roll leans to the right.
"""
import bpy, os, math
import numpy as np
from math import sin, cos, pi, radians, degrees, sqrt
from mathutils import Vector as V, Matrix, Quaternion
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAT=os.environ.get('CAT','grey');BLEND,GLB={'grey':('Cat.blend','cat_grey.glb'),'ginger':('CatGinger.blend','cat_ginger.glb')}[CAT]
bpy.ops.wm.open_mainfile(filepath=root+'/Source/'+BLEND)
arm=bpy.data.objects['Rig'];cat=bpy.data.objects['Cat'];FPS=30
REST={b.name:b.matrix_local.copy() for b in arm.data.bones};UP={b.name:b.parent.name if b.parent else None for b in arm.data.bones}
AT={b.name:b.head_local*100 for b in arm.data.bones};TIP={b.name:b.tail_local*100 for b in arm.data.bones}
def ease(x):
    t=max(0,min(1,x));return t*t*(3-2*t)
def turn(p,y=0,r=0):return Matrix.Rotation(radians(y),3,'Z')@Matrix.Rotation(radians(p),3,'X')@Matrix.Rotation(radians(r),3,'Y')

# ---- A pose ----
LEGS=('fl','fr','hl','hr')
KEYS=['x','y','z','hp','hy','hr_']+[s+a for s in ('a','b','c','n') for a in 'pyr']+['Hp','Hy','Hr'] # hips, a for Loin and Spine, b Ribs, c Chest, n for Neck and Nape, and the head in the world
KEYS+=[l+a for l in LEGS for a in ('x','y','z','p','w','r','k')]+['hlm','hrm','sl','sr','slz','srz'] # paws: place, turn, how far elbow or knee stands out; metatarsus; shoulder blades
KEYS+=['t%d%s'%(k,a) for k in range(1,7) for a in 'pw']+['el','er','lid','jaw','tongue','lift','breath','tag','belly'] # tail links in the world, ears back, lids, mouth; the belly out, cm
N={k:i for i,k in enumerate(KEYS)}
BALL={'fl':TIP['HandL'],'fr':TIP['HandR'],'hl':TIP['FootL'],'hr':TIP['FootR']}
STAND=np.zeros(len(KEYS))
def put(p,**c):
    q=p.copy()
    for k,v in c.items():q[N[k]]=v
    return q
def add(p,**c):
    q=p.copy()
    for k,v in c.items():q[N[k]]+=v
    return q
def tail(pitch,yaw):return {'t%d%s'%(k+1,a):v[k] for a,v in (('p',pitch),('w',yaw)) for k in range(6)}
STAND=put(STAND,**{l+a:BALL[l][i] for l in LEGS for i,a in enumerate('xyz')},**tail([-30,-47,-52,-43,-24,-6],[0]*6))

# ---- From a pose to the bones ----
missed={};LIES=(1.5,.12);FULL=8 # how high the last link of a lying tail is and how much higher each one before it; how far the belly comes out, cm for a radian of the fold
def frame(d,n):
    # A leg bone is turned by its direction and by the side its joint bends to.
    d=d.normalized();n=(n-d*n.dot(d)).normalized();return Matrix((d,n,d.cross(n))).transposed()
def limb(D,place,names,a,c,across,out,want):
    # Two bones from a to c. The joint is a hinge across the body: an elbow bends behind the line of the leg wherever the leg points,
    # a knee in front of it, and out turns it away from the body.
    up,low,end=names;l1,l2=(AT[low]-AT[up]).length,(AT[end]-AT[low]).length;line=c-a;far=line.length
    if far>(l1+l2)*.998:missed[want]=max(missed.get(want,0),far-(l1+l2)*.998);line*=(l1+l2)*.998/far
    line=line if line.length>abs(l1-l2)+.2 else line.normalized()*(abs(l1-l2)+.2);d=line.length;u=line.normalized();outer=across-u*across.dot(u)
    side=(u.cross(across)*(1 if want[0]=='f' else -1)+outer*out).normalized();x=(l1*l1-l2*l2+d*d)/(2*d);j=a+u*x+side*sqrt(max(l1*l1-x*x,0))
    r1,r2=AT[low]-AT[up],AT[end]-AT[low];rest=r1.cross(r2);n=(j-a).cross(a+line-j)
    if n.length<1e-3:n=u.cross(side)*(1 if rest.x*u.cross(side).x>0 else -1)
    D[up]=frame(j-a,n)@frame(r1,rest).transposed();D[low]=frame(a+line-j,n)@frame(r2,rest).transposed()
    place[up],place[low],place[end]=a,j,a+line
def solve(p):
    g=lambda k:p[N[k]]
    D={'Hips':turn(g('hp'),g('hy'),g('hr_'))};place={'Hips':AT['Hips']+V((g('x'),g('y'),g('z')))}
    def follow(b,own=None,fixed=None):
        u=UP[b];place[b]=place[u]+D[u]@(AT[b]-AT[u]);D[b]=fixed if fixed is not None else D[u]@own if own is not None else D[u].copy()
    for b,s,f in (('Loin','a',.5),('Spine','a',.5),('Ribs','b',1),('Chest','c',1),('Neck','n',.5),('Nape','n',.5)):follow(b,turn(g(s+'p')*f,g(s+'y')*f,g(s+'r')*f))
    follow('Head',fixed=turn(g('Hp'),g('Hy'),g('Hr')))
    for l,side,s in (('fl','L',-1),('fr','R',1)):
        follow('Shoulder'+side,turn(g('s'+side.lower())));place['Shoulder'+side]+=D['Chest']@V((0,0,g('s'+side.lower()+'z')))
        a=place['Shoulder'+side]+D['Shoulder'+side]@(AT['Arm'+side]-AT['Shoulder'+side]);H=turn(g(l+'p'),g(l+'w'),g(l+'r'))
        c=V([g(l+k) for k in 'xyz'])-H@(BALL[l]-AT['Hand'+side]);k=radians(g(l+'k'))
        limb(D,place,('Arm'+side,'Forearm'+side,'Hand'+side),a,c,D['Chest'].col[0],s*math.tan(k),l);D['Hand'+side]=H
    for l,side,s in (('hl','L',-1),('hr','R',1)):
        a=place['Hips']+D['Hips']@(AT['Thigh'+side]-AT['Hips']);F=turn(g(l+'p'),g(l+'w'),g(l+'r'));M=turn(g(l+'m'),g(l+'w'),g(l+'r'));k=radians(g(l+'k'))
        heel=V([g(l+k_) for k_ in 'xyz'])-F@(BALL[l]-AT['Foot'+side]);c=heel-M@(AT['Foot'+side]-AT['Hock'+side])
        limb(D,place,('Thigh'+side,'Shin'+side,'Hock'+side),a,c,D['Hips'].col[0],s*math.tan(k),l)
        D['Hock'+side]=M;D['Foot'+side]=F;place['Foot'+side]=place['Hock'+side]+M@(AT['Foot'+side]-AT['Hock'+side])
    between=lambda a,b:D[a].to_quaternion().slerp(D[b].to_quaternion(),.5).to_matrix()
    for side in 'LR':
        for b,u in (('Thigh','Hips'),('Arm','Shoulder'+side)):place['Half'+b+side]=place[b+side];D['Half'+b+side]=between(u,b+side)
    # The belly lies between the pelvis and the ribs; when the back folds over it, it has to go somewhere.
    fold=max(0,-math.asin(max(-1,min(1,(D['Hips'].transposed()@D['Chest'])[2][1]))));D['Belly']=between('Loin','Ribs')
    place['Belly']=sum((place[b]+D[b]@(AT['Belly']-AT[b]) for b in ('Loin','Ribs')),V((0,0,0)))/2-D['Belly'].col[2]*(FULL*fold+g('belly'))
    for k in range(1,7):
        b='Tail%d'%k;u=UP[b];place[b]=place[u]+D[u]@(AT[b]-AT[u]);r=TIP[b]-AT[b];e,w=radians(g('t%dp'%k)),radians(g('t%dw'%k))
        # A link that would go into the ground lies down on it.
        low=(LIES[0]+(6-k)*LIES[1]-place[b].z)/r.length;e=max(e,math.asin(max(-1,min(.5,low))));d=V((sin(w)*cos(e),-cos(w)*cos(e),sin(e)))
        D[b]=(D[u]@r).rotation_difference(d).to_matrix()@D[u]
    if 'Tag' in AT:follow('Tag',fixed=turn(g('tag'),g('Hy')*.5))
    return D,place
ORDER=[b.name for b in arm.data.bones] # parents come first
def bases(p):
    # What Blender wants: every bone against its parent.
    g=lambda k:p[N[k]];D,place=solve(p);world={};out={}
    for b in ORDER:
        own=Matrix.Identity(4)
        if b in D:world[b]=Matrix.Translation(place[b]*.01)@D[b].to_4x4()@REST[b].to_3x3().to_4x4()
        else:
            if b=='Jaw':own=Matrix.Rotation(radians(-26*g('jaw')),4,'X')
            elif b=='Tongue':own=Matrix.Translation((0,.034*g('tongue'),.004*g('tongue')))@Matrix.Rotation(radians(-24*g('tongue')+30*g('lift')),4,'X')
            elif b[:3]=='Lid':own=Matrix.Rotation(radians((72 if b[3]=='L' else -72)*g('lid')),4,'Y')@Matrix.Scale(1+.14*max(0,g('lid')),4)
            elif b[:3]=='Ear':
                # Back and flat, or a small twitch.
                s=-1 if b[3]=='L' else 1;t=turn(g('el' if b[3]=='L' else 'er')*.8,-s*g('el' if b[3]=='L' else 'er')*.6,s*g('el' if b[3]=='L' else 'er')*.35);r=REST[b].to_3x3();own=(r.transposed()@t@r).to_4x4()
            world[b]=world[UP[b]]@REST[UP[b]].inverted()@REST[b]@own
        out[b]=(REST[b].inverted()@world[b]) if not UP[b] else (REST[UP[b]].inverted()@REST[b]).inverted()@world[UP[b]].inverted()@world[b]
    s=1+g('breath')*.01
    for b,k in (('Spine',s),('Chest',1/s)):out[b]=out[b]@Matrix.Diagonal((k,1,k,1))
    return out,world

# ---- The skin, to know what touches the ground ----
me=cat.data;REAL=np.array([v.co for v in me.vertices]);names=[g.name for g in cat.vertex_groups];W=np.zeros((len(REAL),len(names)))
for v in me.vertices:
    for g in v.groups:W[v.index,g.group]=g.weight
W/=W.sum(1)[:,None];HOMO=np.c_[REAL,np.ones(len(REAL))]
TRUNK=W[:,[names.index(b) for b in ('Hips','Loin','Spine','Ribs','Chest','Belly','Tail1','ThighL','ThighR','HalfThighL','HalfThighR')]].sum(1)>.8;SKULL=W[:,[names.index(b) for b in ('Head','Jaw')]].sum(1)>.9
WHISKER=np.zeros(len(REAL),bool)
def skin(p):
    world=bases(p)[1];M=np.array([world[b]@REST[b].inverted() for b in names]);return np.einsum('vb,bij,vj->vi',W,M,HOMO)[:,:3]*100
def down(p,floor=-.4,part=TRUNK):
    # Lets the body down until it touches the ground; the paws stay where they are.
    for _ in range(4):p=add(p,z=floor-skin(p)[part,2].min())
    return p
def inside(p,leg,at,p_=0,w=0,r=0,m=None,k=None):
    # A paw given as if the cat stood, carried along with the hips.
    D=turn(p[N['hp']],p[N['hy']],p[N['hr_']]);c=AT['Hips']+V((p[N['x']],p[N['y']],p[N['z']]))+D@(V(at)-AT['Hips']);e=(D@turn(p_,w,r)).to_euler('YXZ')
    q=put(p,**{leg+'x':c.x,leg+'y':c.y,leg+'z':c.z,leg+'p':degrees(e.x),leg+'w':degrees(e.z),leg+'r':degrees(e.y)})
    if m is not None:q=put(q,**{leg+'m':m})
    if k is not None:q=put(q,**{leg+'k':k})
    return q

def coil(p,bends):
    # Bends the back along the ground however the cat is rolled: how far each part turns left and how far it dips.
    D=turn(p[N['hp']],p[N['hy']],p[N['hr_']])
    for s,(left,dip) in zip('abcn',bends):
        E=turn(0,left)@D;ahead=E@V((0,1,0));E=Matrix.Rotation(radians(-dip),3,V((ahead.y,-ahead.x,0)).normalized())@E;e=(D.transposed()@E).to_euler('YXZ')
        p=put(p,**{s+'p':degrees(e.x),s+'y':degrees(e.z),s+'r':degrees(e.y)});D=E
    return p
def held(p,leg):D,place=solve(p);return D['Chest'].transposed()@(V([p[N[leg+k]] for k in 'xyz'])-place['Chest'])

# ---- Clips ----
LEGKEYS={l:[N[l+a] for a in 'xyzpwrk']+([N[l+'m']] if l[0]=='h' else []) for l in LEGS}
SPEED={} # metres a second for the clips that go somewhere
class Clip:
    """Key poses, steps of single paws, and small motion on top. Parts may follow late: the head leads, the tail comes last."""
    late={'t%d'%k:.05*k for k in range(1,7)}
    def __init__(self,name,length,keys,loop=False,steps=(),over=None,lag=True):
        self.name,self.length,self.keys,self.loop,self.steps,self.over=name,length,keys,loop,steps,over
        self.lag=np.zeros(len(KEYS))
        if lag and not loop:
            for k,i in N.items():
                if k[0]=='t' and k[1:2].isdigit():self.lag[i]=.05*int(k[1])
    def at(self,t):
        p=np.empty(len(KEYS));T=np.array([k[0] for k in self.keys]);P=np.array([k[1] for k in self.keys])
        # The delay of the tail fades out before the end, so the clip ends in its last pose.
        for lag in np.unique(self.lag):
            u=t-lag*min(1,max(0,(self.length-t)/.4)) if lag else t;i=max(0,min(len(T)-2,int(np.searchsorted(T,u,'right')-1)));m=self.lag==lag
            if len(T)==1:p[m]=P[0][m]
            else:
                w=ease((u-T[i])/(T[i+1]-T[i]));p[m]=(P[i]*(1-w)+P[i+1]*w)[m]
        for leg in {s[0] for s in self.steps}:
            k=LEGKEYS[leg];now=P[0][k].copy()
            for _,t0,t1,to,lift in [s for s in self.steps if s[0]==leg]:
                w=ease((t-t0)/(t1-t0));now=now*(1-w)+to[k]*w
                if 0<w<1:now[2]+=lift*sin(pi*w);now[3]-=(14 if leg[0]=='f' else 8)*sin(pi*w)
            p[k]=now
        return self.over(t,p) if self.over else p
wave=lambda t,T,phase=0:sin(2*pi*(t/T+phase))
bell=lambda t,a,b:ease((t-a)/(b-a)*2) if t<(a+b)/2 else ease((b-t)/(b-a)*2) # up and back between two moments
hold=lambda t,a,b,c,d:ease((t-a)/(b-a))*(1-ease((t-c)/(d-c))) # up, stays, back
def blink(p,t,*when):
    for w in when:p[N['lid']]=max(p[N['lid']],bell(t,w,w+.32))
    return p
def twitch(p,t,ear,when):p[N[ear]]+=22*bell(t,when,when+.22);return p
def breathe(p,t,T,much=1.6):p[N['breath']]=much*(.5+.5*wave(t,T,-.25));return p
def swish(p,t,T,much,rise=0):
    for k in range(1,7):p[N['t%dw'%k]]+=much*(k/6)**1.4*wave(t,T,-.07*k);p[N['t%dp'%k]]+=rise*(k/6)**2*wave(t,T,-.07*k+.2)
    return p
CLIPS=[]
def clip(*a,**k):CLIPS.append(Clip(*a,**k))
def mix(a,b,w,**c):return put(a*(1-w)+b*w,**c)
def pose_of(base,over_,t=0):return over_(t,base.copy())
FIRST=lambda name:next(c for c in CLIPS if c.name==name).at(0) # one-shot clips begin and end in the first frame of a loop
between=lambda t,L:ease(t/.3)*ease((L-t)/.3)
def track(u,*keys):
    # A value that goes round with the step, smooth between its keys.
    k=[(keys[-1][0]-1,keys[-1][1]),*keys,(keys[0][0]+1,keys[0][1])]
    for (a,x),(b,y) in zip(k,k[1:]):
        if a<=u<=b:return x+(y-x)*ease((u-a)/(b-a))
def gait(name,T,stride,duty,phases,lift,wide,over,trail=1):
    # trail: how much of its speed a paw keeps when it leaves the ground, 1 is all of it.
    # Paws on the ground go back at one speed, so the cat does not slide at SPEED. After live cats (Front. Vet. Sci. 2026, 1816089):
    # a fore paw stands 62 % of the step and a hind one 58 %, and the prints lie almost in one line, 3.5 and 2.5 cm apart.
    SPEED[name]=stride*.01/T
    def body(t,p):
        f=t/T
        for l,ph in phases.items():
            u=(f+ph)%1;fore=l[0]=='f';d=duty[not fore];S=stride*d;y0=p[N[l+'y']]+(.9 if fore else .4)
            if u<d:y=S*(.5-u/d)
            else:
                # In the air it starts and ends at the speed of the ground.
                w=(u-d)/(1-d);v=-S/d*(1-d)*trail;y=-S/2*(1+2*w)*(1-w)**2+S/2*w*w*(3-2*w)+v*(w*(1-w)**2-w*w*(1-w))
            off=(1-d)
            z=track(u,(0,0),(d*.80,0),(d,1.3),(d+off*.45,lift[not fore]),(d+off*.8,lift[not fore]*.45))
            if fore:
                pit=track(u,(0,2),(.08,0),(d*.70,0),(d,-34),(d+off*.40,-66),(d+off*.85,4));p[N['s'+l[1]]]+=25*y/S;p[N['s'+l[1]+'z']]+=track(u,(0,-.3),(d*.5,.9),(d,.1),(d+off*.5,-.5))
            else:
                pit=track(u,(0,2),(.08,0),(d*.72,0),(d,-38),(d+off*.35,-58),(d+off*.85,4));p[N[l+'m']]+=track(u,(0,24),(d*.45,4),(d*.8,-10),(d,-34),(d+off*.35,-30),(d+off*.8,18))
            p[N[l+'y']]=y0+y;p[N[l+'z']]+=z;p[N[l+'p']]+=pit
        return over(t,p,f)
    f,h=wide[0]/2,wide[1]/2;clip(name,T,[(0,put(STAND,flx=-f,frx=f,hlx=-h,hrx=h,flk=6,frk=6,hlk=4,hrk=4))],True,over=body)

# ---- The poses and the clips of each cat ----
MINE=root+'/Source/cat_%s_moves.py'%CAT;exec(compile(open(MINE).read(),MINE,'exec'))

# ---- Out ----
me.calc_loop_triangles();FACES=np.array([t.vertices for t in me.loop_triangles])
def volume(z):
    c=z.mean(0);a,b,d=(z[FACES[:,k]]-c for k in range(3));return float(np.einsum('ij,ij->i',a,np.cross(b,d)).sum())
FULLNESS=volume(skin(STAND))
def hips(p):
    # How far the thighs are bent up from where they stand, degrees.
    D=solve(p)[0];out=[]
    for s in 'LR':r=AT['Shin'+s]-AT['Thigh'+s];q=D['Hips'].transposed()@D['Thigh'+s]@r;out.append(degrees(math.atan2(q.y,-q.z)-math.atan2(r.y,-r.z)))
    return max(out)
def write():
    for a in list(bpy.data.actions):bpy.data.actions.remove(a)
    arm.animation_data_clear();data=arm.animation_data_create();worst={};low={}
    for b in arm.pose.bones:b.rotation_mode='QUATERNION'
    for c in CLIPS:
        n=round(c.length*FPS);short={};rows=[];assert abs(n/FPS-c.length)<1e-6,c.name
        for f in range(n+1):
            p=c.at(0 if c.loop and f==n else f/FPS);assert np.isfinite(p).all(),(c.name,f);missed.clear();rows.append(bases(p)[0]) # what a clip tried on the way does not count
            for k,v in missed.items():short[k]=max(short.get(k,0),v)
        low[c.name]=round(min(skin(c.at(f/FPS))[:,2].min() for f in range(0,n,5)),1)
        # A leg folded past its joint or a back bent too far squeezes the body flat, that is how torn skin begins.
        seen=[c.at(f/FPS) for f in range(0,n,5)];thin=min(volume(skin(p)) for p in seen)/FULLNESS;up=max(hips(p) for p in seen)
        assert (thin>.6 and up<90) if 'curl' in c.name else (thin>.83 and up<70),(c.name,'volume %.2f, thigh %.0f'%(thin,up))
        # An upper arm that swings further than a live one drags the belly along or sticks out through the back.
        far=max(degrees((D['Chest'].transposed()@D['Arm'+k]).to_quaternion().angle) for D in (solve(p)[0] for p in seen) for k in 'LR');assert far<95,(c.name,'arm %.0f'%far)
        if short:worst[c.name]={k:round(v,1) for k,v in short.items()}
        act=bpy.data.actions.new(c.name+('-loop' if c.loop else ''));act.use_fake_user=True;slot=act.slots.new('OBJECT','Rig');bag=act.layers.new('all').strips.new(type='KEYFRAME').channelbag(slot,ensure=True);frames=np.arange(n+1,dtype=np.float32)
        for b in ORDER:
            parts=[m[b].decompose() for m in rows];Q=[]
            for _,q,_ in parts:
                if Q and q.dot(Q[-1])<0:q=-q
                Q.append(q)
            for path,vals,still in (('location',[x[0] for x in parts],(0,0,0)),('rotation_quaternion',Q,None),('scale',[x[2] for x in parts],(1,1,1))):
                vals=np.array(vals,np.float32)
                if still and abs(vals-np.array(still)).max()<1e-4:continue
                for i in range(vals.shape[1]):
                    fc=bag.fcurves.new('pose.bones["%s"].%s'%(b,path),index=i,group_name=b);fc.keyframe_points.add(n+1);fc.keyframe_points.foreach_set('co',np.stack([frames,vals[:,i]],1).ravel())
                    fc.keyframe_points.foreach_set('interpolation',np.ones(n+1,np.int32));fc.update()
        track=data.nla_tracks.new();track.name=act.name;strip=track.strips.new(act.name,0,act);strip.action_slot=slot;track.mute=True
    print('CLIPS',len(CLIPS),'SECONDS',round(sum(c.length for c in CLIPS),1),'SPEED',{k:round(v,3) for k,v in SPEED.items()});print('OUT OF REACH',worst);print('LOWEST',low,flush=True)
    # A leg may be short of its paw by a little; the skin may press into the grass, only the jump down reaches over an edge.
    assert all(v<=2 for w in worst.values() for v in w.values()) and all(v>-3 for k,v in low.items() if k!='jump_down')
write()
for b in arm.pose.bones:b.matrix_basis=Matrix.Identity(4)
bpy.context.scene.render.fps=FPS;bpy.context.scene.frame_end=300
bpy.ops.object.select_all(action='DESELECT');cat.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
# Godot must keep the tracks that do not change (remove_immutable_tracks=false in the .import), or a sitting cat hangs in the air.
bpy.ops.export_scene.gltf(filepath=root+'/meshes/'+GLB,export_tangents=CAT!='grey',use_selection=True,export_materials='NONE',export_vertex_color='ACTIVE',export_active_vertex_color_when_no_material=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_optimize_animation_size=True,export_optimize_animation_keep_anim_armature=True,export_yup=True)
