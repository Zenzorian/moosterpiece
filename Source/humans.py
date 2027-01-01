# The father and the daughter: bodies, clothes and hair of MakeHuman, set into their poses and painted. Source/rooms.py puts them into the
# supper and into the rooms of the endings, see human() in Source/people.py.
#   BLENDER_USER_RESOURCES=<a folder of its own> Blender -b --factory-startup --python-exit-code 1 -P Source/humans.py -- <archives> [Man ...]
#   -> Source/Humans.npz. <archives> is the folder with add-on-mpfb-v2.0.18.zip and makehuman_system_assets_cc0.zip, see README.
# A figure looks towards -z, y is up and x to its right, the place under the middle of its seat is the zero. Metres.
import bpy,sys,os,glob,json,zipfile,copy
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from math import *
from mathutils import kdtree
from mathutils.bvhtree import BVHTree
from shapes import rgb,turn
HERE=os.path.dirname(os.path.abspath(__file__))
ADDON='bl_ext.user_default.mpfb'

# The add-on goes into the folder of BLENDER_USER_RESOURCES: the settings of the Blender on this computer stay as they are.
def begin(archives):
    assert os.environ.get('BLENDER_USER_RESOURCES'),'BLENDER_USER_RESOURCES names a folder of its own for the add-on'
    find=lambda n:next(iter(glob.glob(archives+'/**/'+n,recursive=True)),None)
    import addon_utils
    if not os.path.isdir(bpy.utils.resource_path('USER')+'/extensions/user_default/mpfb'):
        bpy.ops.extensions.package_install_files(filepath=find('add-on-mpfb-v*.zip'),repo='user_default',enable_on_install=False)
    addon_utils.enable(ADDON,default_set=True)
    data=bpy.utils.resource_path('USER')+'/makehuman/'
    if not os.path.isdir(data):
        with zipfile.ZipFile(find('makehuman_system_assets_cc0.zip')) as z:z.extractall(data,[n for n in z.namelist() if n.startswith(('clothes/','hair/'))])
    return data

# From Blender, where the bodies look towards -y, and back.
C=np.array(((-1.,0,0),(0,0,1.),(0,1.,0)))
unit=lambda v:np.asarray(v,float)/max(np.linalg.norm(v),1e-9)
def frame(d,n):
    d=unit(d)
    n=unit(np.asarray(n,float)-d*(np.asarray(n,float)@d))
    return np.stack([d,n,np.cross(d,n)],1)
def about(axis,a):
    x,y,z=unit(axis)
    k=np.array(((0,-z,y),(z,0,-x),(-y,x,0)))
    return np.eye(3)+sin(a)*k+(1-cos(a))*(k@k)

# One mesh of MakeHuman: its places at rest, its faces, how much each bone holds of each place.
class Cloth:
    def __init__(self,ob,bones,kind):
        me=ob.data
        keys=me.shape_keys
        co=np.zeros(len(me.vertices)*3)
        (ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data if keys else me).vertices.foreach_get('co',co)
        self.kind,self.rest=kind,co.reshape(-1,3)@C.T
        self.faces=[list(p.vertices) for p in me.polygons]
        names={g.index:g.name for g in ob.vertex_groups}
        self.groups={}
        self.w=np.zeros((len(co)//3,len(bones)))
        for v in me.vertices:
            for g in v.groups:
                n=names[g.group]
                if n in bones:self.w[v.index,bones[n]]=g.weight
                elif g.weight>.5:self.groups.setdefault(n,set()).add(v.index)
        # What nothing holds goes with its neighbour.
        lost=self.w.sum(1)<1e-4
        if lost.any() and not lost.all():
            t=kdtree.KDTree(len(lost))
            for i in np.flatnonzero(~lost):t.insert(self.rest[i],i)
            t.balance()
            for i in np.flatnonzero(lost):self.w[i]=self.w[t.find(self.rest[i])[1]]
        self.w/=np.maximum(self.w.sum(1,keepdims=True),1e-9)
        # Cloth is sewn together from the islands of its texture, hair lies in separate locks.
        uv=me.uv_layers.active
        flat=np.zeros(len(me.loops)*2)
        if uv:uv.data.foreach_get('uv',flat)
        flat=np.round(flat.reshape(-1,2),5)
        loops=np.zeros(len(me.loops),int);me.loops.foreach_get('vertex_index',loops)
        self.uv=np.zeros((len(co)//3,2));self.uv[loops]=flat
        spans=[list(p.loop_indices) for p in me.polygons]
        def joined(ids):
            up=list(range(max(ids)+1))
            def root(a):
                while up[a]!=a:up[a]=up[up[a]];a=up[a]
                return a
            for l in spans:
                for i in l[1:]:up[root(ids[i])]=root(ids[l[0]])
            return np.array([root(ids[l[0]]) for l in spans])
        corner={}
        self.isle=joined([corner.setdefault((v,*q),len(corner)) for v,q in zip(loops.tolist(),flat.tolist())])
        self.lock=joined(loops.tolist())
    # Only the faces of the mask, or only the places of it and the faces between them.
    def pick(self,m):
        used=np.zeros(len(self.rest),bool)
        used[[i for f,ok in zip(self.faces,m) if ok for i in f]]=True
        to=np.cumsum(used)-1
        c=copy.copy(self)
        c.faces=[[int(to[i]) for i in f] for f,ok in zip(self.faces,m) if ok]
        c.used,c.isle,c.lock=used,self.isle[m],self.lock[m]
        c.rest,c.w,c.uv=self.rest[used],self.w[used],self.uv[used]
        return c
    def keep(self,m):return self.pick(np.array([all(m[i] for i in f) for f in self.faces]))
    def faced(self,f):return np.array([f(self.rest[q]) for q in self.faces])
    # Each face in four.
    def finer(self):
        c=copy.copy(self)
        mids={}
        far=[]
        def mid(ids):
            k=tuple(sorted(ids))
            if k not in mids:mids[k]=len(self.rest)+len(far);far.append(k)
            return mids[k]
        c.faces,isle,lock=[],[],[]
        for f,i,l in zip(self.faces,self.isle,self.lock):
            m=mid(f)
            e=[mid((f[j],f[(j+1)%len(f)])) for j in range(len(f))]
            c.faces+=[[f[j],e[j],m,e[j-1]] for j in range(len(f))]
            isle+=[i]*len(f);lock+=[l]*len(f)
        for k in ('rest','w','uv'):
            v=getattr(self,k)
            setattr(c,k,np.concatenate([v,np.array([v[list(q)].mean(0) for q in far])]))
        c.isle,c.lock=np.array(isle),np.array(lock)
        c.rest=calm(c.rest,c.near(),1,.4)
        return c
    def near(self):
        e=np.array([(f[i-1],f[i]) for f in self.faces for i in range(len(f))])
        return np.concatenate([e,e[:,::-1]])

def normals(p,faces):
    n=np.zeros_like(p)
    for size in (3,4):
        f=np.array([q for q in faces if len(q)==size])
        if not len(f):continue
        q=np.cross(p[f[:,2]]-p[f[:,0]],p[f[:,-1]]-p[f[:,1]])
        for i in range(size):np.add.at(n,f[:,i],q)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
def calm(p,e,times,k=.5):
    n=np.maximum(np.bincount(e[:,0],minlength=len(p)),1)[:,None]
    for _ in range(times):
        s=np.stack([np.bincount(e[:,0],p[e[:,1],i],len(p)) for i in range(p.shape[1])],1)
        p=p+(s/n-p)*k
    return p

class Human:
    def __init__(self,data,tall,age,male=0.,weight=.5,muscle=.45,bust=.5,clothes=(),hair=''):
        from bl_ext.user_default.mpfb.services.humanservice import HumanService as H
        for o in list(bpy.data.objects):bpy.data.objects.remove(o)
        b=H.create_human(macro_detail_dict=dict(gender=male,age=age,muscle=muscle,weight=weight,proportions=.5,height=.5,cupsize=bust,firmness=.35,race=dict(asian=0.,caucasian=1.,african=0.)))
        rig=H.add_builtin_rig(b,'game_engine')
        self.bones={n.name:i for i,n in enumerate(rig.data.bones)}
        self.head=np.array([n.head_local for n in rig.data.bones])@C.T
        self.tail=np.array([n.tail_local for n in rig.data.bones])@C.T
        self.up=[self.bones[n.parent.name] if n.parent else -1 for n in rig.data.bones]
        things=[(b,'body')]
        for n in clothes:things.append((H.add_mhclo_asset(f'{data}clothes/{n}/{n}.mhclo',b,subdiv_levels=0),n))
        things.append((H.add_mhclo_asset(f'{data}hair/{hair}/{hair}.mhclo',b,asset_type='Hair',subdiv_levels=0),hair))
        for o,_ in things:
            for m in o.modifiers:m.show_viewport=False
        bpy.context.view_layer.update()
        self.cloth={k:Cloth(o,self.bones,k) for o,k in things}
        body=self.cloth['body']
        skin=np.zeros(len(body.rest),bool);skin[list(body.groups['body'])]=True
        self.k=tall/np.ptp(body.rest[skin,1])
        self.floor=body.rest[skin,1].min()
        for c in self.cloth.values():c.rest=(c.rest-(0,self.floor,0))*self.k
        self.head,self.tail=((q-(0,self.floor,0))*self.k for q in (self.head,self.tail))
        m=np.zeros(len(body.rest),bool);m[list(body.groups['helper-skirt'])]=True
        self.skirt=body.keep(m)
        self.hidden=np.zeros(len(body.rest),bool)
        for n,g in body.groups.items():
            if n.startswith('Delete'):self.hidden[list(g)]=True
        self.skin=skin
        m=skin&(self.cloth['body'].w[:,[self.bones[n+s] for n in ('thigh_','calf_') for s in 'lr']+[self.bones['pelvis'],self.bones['spine_01']]].sum(1)>.4)
        self.skin_of_legs=self.cloth['body'].keep(m)
        self.R=np.repeat(np.eye(3)[None],len(self.bones),0)
        self.move=np.zeros(3)
    # Where the joints are, from the root down.
    def joints(self):
        at=self.head.copy()
        for i,u in enumerate(self.up):at[i]=self.move+self.head[i] if u<0 else at[u]+self.R[u]@(self.head[i]-self.head[u])
        return at
    def at(self,n):return self.joints()[self.bones[n]]
    # All that hangs on a bone turns with it.
    def spin(self,n,r):
        i=self.bones[n]
        old=self.R[i].copy()
        for j in range(i,len(self.up)):
            u=j
            while u>i:u=self.up[u]
            if u==i:self.R[j]=r@old.T@self.R[j]
    def skinned(self,c):
        at=self.joints()
        p=np.zeros_like(c.rest)
        for i in range(len(at)):
            m=c.w[:,i]>0
            if m.any():p[m]+=c.w[m,i:i+1]*((c.rest[m]-self.head[i])@self.R[i].T+at[i])
        # Where the joints fold the surface gets back the shape it has at rest (Mancewicz and others, Delta Mush, 2014).
        e=c.near()
        q0,q1=calm(c.rest,e,14),calm(p,e,14)
        def frames(q):
            n=normals(q,c.faces)
            t=np.zeros_like(q);t[e[:,0]]=q[e[:,1]]-q[e[:,0]]
            t-=n*(t*n).sum(1,keepdims=True)
            t/=np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-9)
            return np.stack([n,t,np.cross(n,t)],2)
        f0,f1=frames(q0),frames(q1)
        return q1+np.einsum('nij,nkj,nk->ni',f1,f0,c.rest-q0)
    # Two bones reach for a place, the joint between them points towards the hint. side is the axis of that joint at rest.
    def reach(self,a,b,c,to,hint,side=None):
        i,j,k=(self.bones[n] for n in (a,b,c))
        at=self.joints()[i]
        l0,l1=np.linalg.norm(self.head[j]-self.head[i]),np.linalg.norm(self.head[k]-self.head[j])
        d=np.asarray(to,float)-at
        l=min(np.linalg.norm(d),(l0+l1)*.997)
        d=unit(d)
        h=np.asarray(hint,float)-at
        h=unit(h-d*(h@d))
        x=(l*l+l0*l0-l1*l1)/(2*l)
        mid=at+d*x+h*sqrt(max(0,l0*l0-x*x))
        end=at+d*l
        r0,r1=self.head[j]-self.head[i],self.head[k]-self.head[j]
        n0=np.cross(r0,r1) if side is None else np.array(side,float)
        n1=np.cross(mid-at,end-mid)
        if side is not None and n1@n0<0:n1=-n1
        self.spin(a,frame(mid-at,n1)@frame(r0,n0).T)
        self.spin(b,frame(end-mid,n1)@frame(r1,n0).T)
        return np.linalg.norm(np.asarray(to,float)-end)
    def hand(self,s,way,palm,grip,thumb=.35):
        b=self.bones
        h=self.head
        n=lambda k:b[k+'_'+s]
        d0=h[n('middle_01')]-h[n('hand')]
        n0=np.cross(h[n('index_01')]-h[n('hand')],h[n('pinky_01')]-h[n('hand')])*(1 if s=='l' else -1)
        # The palm looks where the fingers bend to.
        f=self.tail[n('middle_03')]-h[n('middle_01')]
        if (f-d0*(f@d0)/(d0@d0))@n0<0:n0=-n0
        r=frame(way,palm)@frame(d0,n0).T
        fore=unit(self.R[n('lowerarm')]@(h[n('hand')]-h[n('lowerarm')]))
        # Half of the turn of the hand comes from the forearm.
        rel=r@self.R[n('lowerarm')].T
        twist=2*atan2(np.array((rel[2,1]-rel[1,2],rel[0,2]-rel[2,0],rel[1,0]-rel[0,1]))@fore/2,1+np.trace(rel)) if np.trace(rel)>-.99 else 0
        self.spin('lowerarm_'+s,about(fore,twist)@self.R[n('lowerarm')])
        self.spin('hand_'+s,r)
        for k,more in (('index',.9),('middle',1.),('ring',1.05),('pinky',1.1)):
            for i,a in enumerate((.95,1.25,.8)):
                j=n(f'{k}_0{i+1}')
                d=self.tail[j]-h[j]
                self.spin(f'{k}_0{i+1}_{s}',self.R[j]@about(np.cross(d,n0),a*grip*more))
        for i,a in enumerate((.5,.5,.6)):
            j=n(f'thumb_0{i+1}')
            d=self.tail[j]-h[j]
            self.spin(f'thumb_0{i+1}_{s}',self.R[j]@about(np.cross(d,n0*.7+unit(h[n('pinky_01')]-h[n('index_01')])),a*thumb))
    # bends: how far forward the pelvis, the parts of the spine, the neck and the head lean, in degrees.
    def sit(self,o):
        for n,a in zip(('pelvis','spine_01','spine_02','spine_03','neck_01'),o['bends']):self.spin(n,np.array(turn((-a,0,0))))
        self.spin('head',np.array(turn(o.get('look',(0,0,0)))))
        hips=(self.at('thigh_l')+self.at('thigh_r'))/2
        seat=o['seat']
        self.move+=np.array((0,seat+.088,o.get('back',.0)))-hips
        for _ in range(3):
            for i,s in enumerate('lr'):
                ankle=np.array(o['feet'][i],float)
                self.reach('thigh_'+s,'calf_'+s,'foot_'+s,ankle,ankle+(0,1.,-3.),(1,0,0))
                yaw=o.get('toes',(8,-8))[i]
                self.spin('foot_'+s,np.array(turn((0,yaw,0))));self.spin('ball_'+s,np.array(turn((0,yaw,0))))
            # The soles on the floor.
            shoe=self.skinned(self.shoes())
            for i in (0,1):
                side=shoe[(shoe[:,0]<(o['feet'][0][0]+o['feet'][1][0])/2)==(i==0)]
                o['feet'][i]=(o['feet'][i][0],o['feet'][i][1]-side[:,1].min(),o['feet'][i][2])
        for s,a in zip('lr',o.get('shrug',(0,0))):self.spin('clavicle_'+s,about((0,0,1),radians(a)*(1 if s=='r' else -1))@self.R[self.bones['clavicle_'+s]])
        if 'lap' in o:
            # The left hand lies on the thigh, this share of the way to the knee.
            a,b=self.at('thigh_l'),self.at('calf_l')
            d=unit(b-a)
            up=unit(np.array((0,1.,0))-d*d[1])
            to=a+(b-a)*o['lap']+up*(.135 if o.get('skirted') else .108)+(.015,0,0)
            o['hands'][0]=(to,o['hands'][0][1],d+up*-.1+np.array((.25,0,0)),-up,.2)
        for s,(to,hint,way,palm,grip) in zip('lr',o['hands']):
            short=self.reach('upperarm_'+s,'lowerarm_'+s,'hand_'+s,to,hint)
            if short>.01:print('  the hand',s,'is %.2f m too far'%short)
            self.hand(s,way,palm,grip)
    def shoes(self):return next(c for k,c in self.cloth.items() if k.startswith('shoes'))

def image(data,n,what):
    f=f'{data}clothes/{n}/{n}_{what}.png'
    if not os.path.exists(f):return None
    im=bpy.data.images.load(f)
    im.scale(512,512)
    p=np.array(im.pixels[:],np.float32).reshape(512,512,-1)[:,:,:3].mean(2)
    bpy.data.images.remove(im)
    return p
# The folds: those of the photograph on the cloth, and those of its shape.
def folds(c,p,pic,strong=.8,dark=.30):
    e=c.near()
    n=normals(p,c.faces)
    long=np.bincount(e[:,0],np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1),len(p))/np.maximum(np.bincount(e[:,0],minlength=len(p)),1)
    q=calm(p,e,2)
    hump=((q-calm(q,e,3))*n).sum(1)/np.maximum(long,1e-4)
    k=1+np.clip(hump*2.2,-dark,.16)
    if pic is not None:
        u=(np.clip(c.uv,0,.999)*512).astype(int)
        l=calm(pic[u[:,1],u[:,0]][:,None],e,1)[:,0]
        for i in np.unique(c.isle):
            m=np.unique([q for f,k_ in zip(c.faces,c.isle) if k_==i for q in f])
            l[m]/=max(l[m].mean(),1e-3)
        k*=1+np.clip((l-1)*strong,-.45,.22)
    return k

def smaller(p,faces,target):
    me=bpy.data.meshes.new('m')
    me.from_pydata(p.tolist(),[],[[int(i) for i in f] for f in faces])
    ob=bpy.data.objects.new('m',me)
    bpy.context.scene.collection.objects.link(ob)
    tri=sum(len(f)-2 for f in faces)
    if tri>target:
        d=ob.modifiers.new('d','DECIMATE');d.ratio=target/tri
    done=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    vs=np.array([v.co for v in done.vertices])
    fs=[list(q.vertices) for q in done.polygons]
    bpy.data.objects.remove(ob);bpy.data.meshes.remove(me)
    return vs,fs

# What the game turns by itself: these bones and all behind them. Both sides of a joint keep a strip of the other one, a little deeper, so that no
# gap opens.
def cut(out,c,h,p,color,target,parts,base):
    vs,fs=smaller(p,c.faces,target)
    t=kdtree.KDTree(len(p))
    for i,q in enumerate(p):t.insert(q,i)
    t.balance()
    near=np.array([t.find(v)[1] for v in vs])
    n=normals(vs,fs)
    share={}
    for name,bones in parts.items():share[name]=c.w[:,[i for b,i in h.bones.items() if b in bones]].sum(1)[near]
    rest=1-sum(share.values()) if share else np.ones(len(vs))
    share[base]=rest
    for name,w in share.items():
        own=[f for f in fs if max(w[i] for i in f)>.12] if len(share)>1 else fs
        if not own:continue
        used=sorted({i for f in own for i in f})
        to={i:k for k,i in enumerate(used)}
        v=vs-n*(.004*np.clip((.5-w)/.3,0,1))[:,None]
        out.append((name,v[used],[[to[i] for i in f] for f in own],np.clip(color[near][used],0,1)))

ARM=lambda s,fore=False:{b+'_'+s for b in (['upperarm'] if not fore else [])+['lowerarm','hand']+[f'{k}_0{i}' for k in ('thumb','index','middle','ring','pinky') for i in (1,2,3)]}
SKIN='d9a68a'
def paint(h,data,look):
    out=[]
    parts={}
    if 'head' in look['moves']:parts['Head']={'head'}
    for i,s in enumerate('lr'):
        if 'fore' in look['moves']:parts['Arm%d'%i]={'upperarm_'+s};parts['Fore%d'%i]=ARM(s,True)
        elif 'arm%d'%i in look['moves']:parts['Arm%d'%i]=ARM(s)
    has=lambda c,parts:{k:b for k,b in parts.items() if c.w[:,[h.bones[x] for x in b]].sum()>1}
    seat=look['pose']['seat']
    def flat(p):
        edge=seat+.004-np.clip(np.hypot(p[:,0],p[:,2])-.16,0,1)*.9
        m=(p[:,1]>seat-.1)&(np.hypot(p[:,0],p[:,2])<.3)
        p[m,1]=np.maximum(p[m,1],edge[m])
        return p
    def piece(c,colour,target,strong=.8,pic=None,parts_=None,base='Body',dark=.3,blow=0.,fit=True):
        p=h.skinned(c)
        if blow:p=p+normals(p,c.faces)*blow
        if fit:p=flat(p)
        tint=np.array(rgb(colour))[None]*folds(c,p,pic,strong,dark)[:,None]
        cut(out,c,h,p,tint,target,has(c,parts if parts_ is None else parts_),base)
        return p
    suit=next(c for k,c in h.cloth.items() if k in look['clothes'] and not k.startswith('shoes'))
    pic=image(data,suit.kind,'diffuse') if look.get('photo',True) else None
    low=np.zeros(len(suit.faces),bool)
    for i in np.unique(suit.isle):
        m=suit.isle==i
        low[m]=min(suit.rest[q,1].min() for q,ok in zip(suit.faces,m) if ok)<.4
    if (~low).any():
        top=suit.pick(~low)
        hem=top.rest[:,1].min()+.05
        if 'sleeve' in look:
            # Rolled up over the elbows.
            top=top.keep(top.w[:,[h.bones['lowerarm_l'],h.bones['lowerarm_r']]].sum(1)+2*top.w[:,[h.bones['hand_l'],h.bones['hand_r']]].sum(1)<look['sleeve'])
        if look.get('shawl'):
            c,p,t,top=shawl(h,look,top)
            cut(out,c,h,p,t,1800,{},'Body')
        piece(top,look['coat'],4200,.8,pic,blow=look.get('loose',0.))
    # What lies under the hem would only look through it.
    if not look.get('skirt'):
        under=low if look['clothes'][0]=='male_casualsuit01' else low&suit.faced(lambda q:q[:,1].min()<hem)
        piece(suit.pick(under),look['legs'],2600,.5,pic,base='Legs',parts_={})
    for side in (0,1):
        s=h.shoes()
        if not look.get('skirt'):s=s.pick(np.array([(s.lock==i).sum()>300 for i in s.lock]))
        piece(s.keep((s.rest[:,0]>0)==(side==1)),look['shoes'],650,.9,image(data,s.kind,'diffuse'),base='Legs',parts_={},fit=False)
    if look.get('skirt'):skirt(h,look,out,hem,top,flat)
    # The skin that looks out of the clothes: the head with the neck, the hands.
    b=h.cloth['body']
    w=lambda *n:b.w[:,[h.bones[x] for x in n]].sum(1)
    head=w('head')+w('neck_01')
    shown=h.skin&~h.hidden
    flesh=np.array(rgb(SKIN))
    red=np.array(rgb('c9705a'))
    def skin(m,target,base):
        c=b.keep(m)
        p=h.skinned(c)
        t=flesh[None]*folds(c,p,None)[:,None]
        # Ears, nose and the joints of the fingers are redder.
        at=h.joints()
        tips=c.w[:,[h.bones[f'{k}_0{i}_{s}'] for k in ('index','middle','ring','pinky') for i in (2,3) for s in 'lr']].sum(1)
        q=c.rest-h.head[h.bones['head']]
        face=c.w[:,h.bones['head']]
        warm=np.clip(tips*.22+face*np.clip((np.abs(q[:,0])-.066*h.k)*30,0,.3)+face*np.exp(-((q[:,0]/.018)**2+((q[:,1]-.062*h.k)/.02)**2))*(q[:,2]<-.09)*.35,0,.4)[:,None]
        cut(out,c,h,p,t*(1-warm)+red*warm,target,has(c,parts),base)
    bare='sleeve' in look
    for s in 'lr':
        arm=w('hand_'+s,*ARM(s,True)-{'lowerarm_'+s,'hand_'+s})
        fore=w('lowerarm_'+s)+arm
        skin(h.skin&(fore>.35 if bare else (arm>.02)&~h.hidden),1500 if bare else 1100,'Body')
    skin(shown&(head>.02)&(w('clavicle_l','clavicle_r')<.5)|h.skin&(head>.6),2600,'Body')
    look['more'](h,data,look,out,piece,parts)
    at=h.joints()
    marks={n:(at[i]).tolist() for n,i in h.bones.items()}
    marks.update({n+'.tail':(at[i]+h.R[i]@(h.tail[i]-h.head[i])).tolist() for n,i in h.bones.items()})
    marks['head.turn']=h.R[h.bones['head']].tolist()
    marks['skull']=(at[h.bones['head']]+h.R[h.bones['head']]@(np.array((0,.085*h.k,.01)))).tolist()
    if 'tie' in look:marks['tie']=look['tie']
    return out,marks

# A long skirt, the one of the body of MakeHuman. It falls over the knees as cloth while she sits down.
def skirt(h,look,out,hem,top,flat):
    c=h.skirt
    seat=look['pose']['seat']
    k=c.rest[:,1]
    c=c.keep(k>look['skirt']-.03).finer()
    # Wide enough for the steps of a farm.
    r=c.rest.copy()
    wide=1+.22*np.clip((.9*h.k-r[:,1])/.7,0,1)
    r[:,0]*=wide;r[:,2]*=wide
    c.rest=r
    leg=h.skin_of_legs
    final=h.R.copy(),h.move.copy()
    frames=46
    to=lambda p:(p@C.T).tolist()
    def mesh(name,q,p):
        me=bpy.data.meshes.new(name);me.from_pydata(to(p),[],q.faces)
        ob=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(ob)
        return ob
    for o in list(bpy.data.objects):bpy.data.objects.remove(o)
    # From standing to sitting: the joints turn evenly.
    def sitting(t):
        t=t*t*(3-2*t)
        for i in range(len(h.up)):
            m=final[0][i]
            a=acos(max(-1,min(1,(np.trace(m)-1)/2)))
            ax=np.array((m[2,1]-m[1,2],m[0,2]-m[2,0],m[1,0]-m[0,1]))
            h.R[i]=about(ax,a*t) if a>1e-5 else np.eye(3)
        stand=np.array((0,0,final[1][2]))
        h.move=stand+(final[1]-stand)*t
    sitting(0)
    ob=mesh('skirt',c,h.skinned(c))
    col=mesh('legs',leg,h.skinned(leg))
    places=[]
    for i in range(frames):
        sitting(min(1,i/(frames*.55)))
        places.append((h.skinned(leg),h.skinned(c)))
    h.R,h.move=final
    # The body moves by shape keys, the waist of the skirt goes with it.
    for o,which in ((col,0),(ob,1)):
        o.shape_key_add(name='Basis')
        for i in range(0,frames,3):
            s=o.shape_key_add(name='%d'%i)
            s.data.foreach_set('co',(places[i][which]@C.T).ravel())
            for f_,v in ((i-3,0.),(i,1.),(i+3,0. if i+3<frames else 1.)):
                s.value=v;s.keyframe_insert('value',frame=f_+1)
    for o in (col,ob):
        for a in (o.data.shape_keys.animation_data.action.layers[0].strips[0].channelbags[0].fcurves):
            for q in a.keyframe_points:q.interpolation='LINEAR'
    bpy.ops.mesh.primitive_cylinder_add(radius=.19,depth=.05,location=(0,0,seat-.026))
    stool=bpy.context.object
    for o,th in ((col,.006),(stool,.004)):
        o.modifiers.new('c','COLLISION');o.collision.thickness_outer=th;o.collision.cloth_friction=12.
    g=ob.vertex_groups.new(name='pin')
    p0=c.rest[:,1]
    for i,y in enumerate(p0):
        v=min(1,max(0,(y-(p0.max()-.16))/.08))
        if v>0:g.add([i],v,'REPLACE')
    m=ob.modifiers.new('cloth','CLOTH')
    m.settings.quality=8;m.settings.mass=.25;m.settings.bending_stiffness=.9
    m.settings.tension_stiffness=m.settings.compression_stiffness=m.settings.shear_stiffness=14.
    m.settings.air_damping=3.;m.settings.vertex_group_mass='pin'
    m.collision_settings.collision_quality=4;m.collision_settings.distance_min=.006
    m.collision_settings.use_self_collision=True;m.collision_settings.self_distance_min=.005
    last=frames+34
    m.point_cache.frame_end=last
    for f_ in range(1,last+1):bpy.context.scene.frame_set(f_)
    done=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    p=np.array([v.co for v in done.vertices])@C.T
    for o in list(bpy.data.objects):bpy.data.objects.remove(o)
    tint=np.array(rgb(look['legs']))[None]*folds(c,p,None)[:,None]
    p=calm(p,c.near(),4)
    # It ends just under the coat: what the coat covers would only look through it.
    coat=BVHTree.FromPolygons(flat(h.skinned(top)).tolist(),top.faces)
    def covered(v):
        at,n,_,d=coat.find_nearest(v)
        v=np.array(v)-at
        return d<.1 and v@n<.015 and (d<.004 or abs(v@n)>.9*d)
    bare=(c.rest[:,1]<hem+.05)&~np.array([covered(v) for v in p])
    part=c.pick(np.array([any(bare[i] for i in f) for f in c.faces]))
    cut(out,part,h,p[part.used],tint[part.used],2800,{},'Legs')

# A shawl over the back and the shoulders, a corner of it hangs down behind. top loses what lies under it.
def shawl(h,look,top):
    body=h.cloth['body']
    r=body.rest
    neck=h.head[h.bones['neck_01']]
    x,y=np.abs(r[:,0]),neck[1]+.035-r[:,1]
    low=np.where(r[:,2]>.0,.40-.75*x,.27-.35*x)+.006*np.sin(r[:,0]*90)
    inside=lambda more:h.skin&(y>-.012)&(y<low-more)&(x<.235-more)&(body.w[:,[h.bones['lowerarm_l'],h.bones['lowerarm_r'],h.bones['head']]].sum(1)<.05)
    c=body.keep(inside(0))
    p=h.skinned(c)
    e=c.near()
    p=calm(p,e,8)
    n=normals(p,c.faces)
    # Out of the coat, and a little more.
    t=kdtree.KDTree(len(top.rest))
    q=h.skinned(top)
    for i,v in enumerate(q):t.insert(v,i)
    t.balance()
    near=[[i for _,i,_ in t.find_n(v,6)] for v in p]
    for _ in range(3):
        deep=np.array([((q[i]-v)@m).max() for i,v,m in zip(near,p,n)])
        p=calm(p+n*np.maximum(0,deep+.012)[:,None],e,1)
        n=normals(p,c.faces)
    w=.5+.5*np.sin(np.arctan2(p[:,0],p[:,2]+.1)*19+p[:,1]*23)
    p=p+n*(.009-.006*w)[:,None]
    tint=np.array(rgb(look['shawl']))[None]*(folds(c,p,None)*(1.06-.16*w))[:,None]
    t=kdtree.KDTree(len(r))
    for i in np.flatnonzero(h.skin):t.insert(r[i],i)
    t.balance()
    under=inside(.07)
    bare=np.array([not under[t.find(v)[1]] for v in top.rest])
    return c,p,tint,top.pick(np.array([any(bare[i] for i in f) for f in top.faces]))

# The beard: the skin of the chin and of the cheeks, grown out.
def beard(colour,many):
    def f(h,data,look,out,piece,parts):
        b=h.cloth['body']
        q=b.rest-h.head[h.bones['head']]
        head=h.skin&(b.w[:,h.bones['head']]>.5)
        nose=q[np.flatnonzero(head)[np.argmin(q[head,2])]]
        d=nose[1]-q[:,1]
        mouth=(q[:,0]/.026)**2+((d-.032)/.0075)**2<1
        edge=.012+.9*np.clip(np.abs(q[:,0])-.03,0,1)*(q[:,2]>nose[2]+.055)*-.9+.25*np.clip(q[:,2]-nose[2]-.03,0,1)
        c=b.keep(h.skin&(b.w[:,[h.bones['head'],h.bones['neck_01']]].sum(1)>.9)&(b.w[:,h.bones['head']]>.25)&(d>edge)&(d<.115)&(q[:,2]<nose[2]+.118)&~mouth)
        p=h.skinned(c)
        n=normals(p,c.faces)
        g=c.rest-h.head[h.bones['head']]
        long=np.clip((nose[1]-g[:,1])/.07,.25,1)*.017
        wave=np.sin(g[:,0]*260+g[:,1]*70)
        p=calm(p,c.near(),2)+n*(long+.0025*wave)[:,None]
        cut(out,c,h,p,np.array(rgb(colour))[None]*(1+.1*wave)[:,None],many,{},'Head')
    return f
def both(*f):return lambda *a:[g(*a) for g in f]

# The hair is kept without its loose strands: they need a texture with holes.
def hair(strands,cap,tail=None):
    def f(h,data,look,out,piece,parts):
        c=h.cloth[look['hair'][0]]
        size=np.bincount(c.lock)
        im=bpy.data.images.load(glob.glob(f"{data}hair/{c.kind}/*diffuse.png")[0])
        im.scale(512,512)
        pic=np.array(im.pixels[:],np.float32).reshape(512,512,-1)[:,:,:3].mean(2)
        for i in np.flatnonzero(size>=strands):
            lock=c.pick(c.lock==i)
            many=cap if lock.rest[:,1].max()>h.head[h.bones['head'],1]+.12*h.k else tail
            if not many:continue
            if look['hair'][0]!='ponytail01':
                piece(lock.finer() if many==cap else lock,look['hair'][1],many,.9,pic,base='Head',parts_={},dark=.35,fit=False)
                continue
            # Combed back to where it is tied.
            lock=lock.finer()
            p=h.skinned(lock)
            tie=lock.rest[np.argmax(lock.rest[:,2])]
            q=lock.rest-tie
            comb=np.sin(np.arctan2(q[:,0],q[:,1])*19+2.*np.sin(q[:,2]*26))*np.clip(np.hypot(q[:,0],q[:,1])/.05,0,1)
            p=p+normals(p,lock.faces)*(.0035+.0022*comb)[:,None]
            cut(out,lock,h,p,np.array(rgb(look['hair'][1]))[None]*(folds(lock,p,None)*(.98+.11*comb))[:,None],many,{},'Head')
            i=h.bones['head']
            look['tie']=(h.joints()[i]+h.R[i]@(tie-h.head[i])).tolist()
    return f

WHO={}
# She paints: the right hand holds a brush, the left one lies on the thigh.
def painter(seat,feet=.22,right=(.19,.33,-.4),left=(-.12,.175,-.3),look=(-4,0,0),bends=(-12,2,10,17,24),**more):
    return dict(seat=seat,bends=bends,look=look,feet=[(-.115,.08,-feet),(.115,.08,-feet+.03)],toes=(10,-10),
        hands=[((left[0],seat+left[1],left[2]),(-.5,seat+.1,.1),(.3,-.25,-1.),(.1,-1.,.1),.3),((right[0],seat+right[1],right[2]),(.5,seat+.1,-.05),(-.45,.25,-.8),(-.6,-.3,.2),.75)],**more)
OLD=dict(tall=1.60,age=.84,weight=.56)
BUN=dict(hair=('ponytail01','d8d4cc'),more=hair(400,2400))
WHO['Man']=dict(tall=1.77,age=.74,male=1.,weight=.72,muscle=.55,clothes=('male_casualsuit02','shoes01'),hair='short02',moves=('head','fore'),
    pose=dict(seat=.5,bends=(-6,4,10,14,12),look=(4,0,0),feet=[(-.15,.08,-.32),(.15,.08,-.26)],toes=(14,-14),shrug=(10,10),
        hands=[((s*.35,1.2,-.38),(s*.9,.7,-.1),(s*.1,.95,-.3),(-s,0,-.25),.12) for s in (-1,1)]),
    look=dict(coat='3f5a78',legs='5a4a3c',shoes='33281f',photo=False,loose=.006,hair=('short02','b9b4aa'),more=both(hair(400,1700),beard('c9c4ba',700))))
WHO['Girl']=dict(tall=1.65,age=.5,weight=.45,muscle=.5,clothes=('male_casualsuit03','shoes01'),hair='braid01',moves=('head',),
    pose=dict(seat=.46,bends=(-12,-9,-7,-4,2),look=(16,0,0),feet=[(-.1,.08,-.36),(.1,.08,-.28)],toes=(8,-8),
        hands=[((-.05,.98,-.14),(-.5,.5,.1),(.75,.5,.1),(.1,-.2,1),.25),((.13,.805,-.42),(.5,.5,-.1),(-.2,-.1,-1),(0,-1,0),.15)]),
    look=dict(coat='c9704a',legs='4a5a78',shoes='5a3a26',photo=False,sleeve=.35,hair=('braid01','6a3a22'),more=hair(250,1100,420)))
WHO['Office']=dict(OLD,clothes=('male_casualsuit01','shoes01'),hair='ponytail01',pose=painter(.62,lap=.27),moves=('head','arm1'),
    look=dict(BUN,coat='6f8296',legs='4a5068',shoes='4a6a4c'))
WHO['Kitchen']=dict(OLD,clothes=('male_casualsuit02','shoes01'),hair='ponytail01',pose=painter(.55,lap=.27,skirted=1),moves=('head','arm1'),
    look=dict(BUN,coat='bf6248',legs='5a6a84',shoes='5a3a2c',skirt=.2,photo=False))
WHO['Bench']=dict(OLD,clothes=('male_casualsuit03','shoes01'),hair='ponytail01',pose=painter(.42,.33,(.17,.36,-.3),lap=.33,skirted=1),moves=('head','arm1'),
    look=dict(BUN,coat='8a6a9a',legs='6a5a4a',shoes='4a3028',skirt=.17,shawl='d8c8a8',photo=False))
WHO['Attic']=dict(OLD,clothes=('male_casualsuit02','shoes01'),hair='ponytail01',pose=painter(.5,.3,lap=.3),moves=('head','arm1'),
    look=dict(BUN,coat='4f7f8a',legs='4a4f5f',shoes='6a4a34',photo=False))
WHO['Hall']=dict(OLD,clothes=('male_casualsuit05','shoes01'),hair='ponytail01',pose=painter(.48,.34,(.05,.19,-.31),(-.05,.18,-.3),bends=(-10,0,6,12,20)),moves=('head',),
    look=dict(BUN,coat='7d3646',legs='4a4f63',shoes='3a2c30',skirt=.16,shawl='4a4a6a'))

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:]
    data=begin(args[0])
    file=HERE+'/Humans.npz'
    have=dict(np.load(file)) if os.path.exists(file) else {}
    for name in args[1:] or WHO:
        o=dict(WHO[name])
        look,pose,moves=o.pop('look'),o.pop('pose'),o.pop('moves')
        h=Human(data,**o)
        h.sit(json.loads(json.dumps(pose)))
        out,marks=paint(h,data,dict(look,clothes=o['clothes'],pose=pose,moves=moves))
        have={k:v for k,v in have.items() if not k.startswith(name+'.')}
        have[name+'.marks']=np.array(json.dumps(marks))
        total=0
        for i,(part,v,f,c) in enumerate(out):
            tris=np.array([(q[0],q[j],q[j+1]) for q in f for j in range(1,len(q)-1)],np.int32)
            total+=len(tris)
            for k,x in (('v',v.astype(np.float32)),('f',tris),('c',np.round(c*255).astype(np.uint8))):have[f'{name}.{i:02d}.{part}.{k}']=x
        print('%-8s %6d triangles, %d pieces'%(name,total,len(out)),flush=True)
    np.savez_compressed(file,**have)
    print('Humans.npz %.2f MB'%(os.path.getsize(file)/1e6))
