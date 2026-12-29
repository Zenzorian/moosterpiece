# The coat of the cat, run by cats.py: the texture is painted texel by texel from the place on the body, the hair is drawn along
# the way it lies, then tufts and whiskers are planted. COLOR: red 1 on the eyes, blue how light a tip of hair is.
SIZE=int(os.environ.get('COAT',2048))
PART={'Cat':0,'Nose':2,'Ear':3,'Collar':4,'Ring':5,'Tag':6,'Tongue':7,'Fang':8,'Eye':9}
for o in [cat]+pieces:
    a=o.data.attributes.new('part','INT','FACE');kind=PART[o.name.rstrip('LR') if o.name!='Collar' else o.name]
    for f in o.data.polygons:a.data[f.index].value=1 if kind==0 and f.index>=SKIN else kind
    n=o.data.attributes.new('n','FLOAT_VECTOR','POINT')
    for v,q in zip(n.data,o.data.vertex_normals):v.vector=q.vector
bpy.ops.object.select_all(action='DESELECT')
for o in [cat]+pieces:o.select_set(True)
bpy.context.view_layer.objects.active=cat;bpy.ops.object.join();m=cat.data
count=len(m.vertices);P=np.empty(count*3,np.float32);m.vertices.foreach_get('co',P);P=P.reshape(-1,3)
N=np.empty(count*3,np.float32);m.attributes['n'].data.foreach_get('vector',N);N=N.reshape(-1,3)
face_part=np.empty(len(m.polygons),np.int32);m.attributes['part'].data.foreach_get('value',face_part)
part=np.zeros(count,np.int32)
for f,k in zip(m.polygons,face_part):part[list(f.vertices)]=k
step=lambda x:(lambda t:t*t*(3-2*t))(np.clip(x,0,1))
unit=lambda v:v/np.maximum(np.linalg.norm(v,axis=1),1e-6)[:,None]
# ---- Which way the hair lies ----
def lie(p,n):
    x,y,z=p.T;q=p-np.array(HEAD);head=step((y-16.5+(z-NAPE)*.35)/3)[:,None]
    side=np.array((0,-1,-.28))*np.ones_like(p);front=np.array((0,-.1,-1))
    a=(step((n[:,1]-.1)/.6)*step((y-6)/5))[:,None];side=side*(1-a)+front*a
    leg=step((17-z)/5)*step((abs(x)-1.5)/1.5)*(y>-23);a=leg[:,None];side=side*(1-a)+np.array((0,-.2,-1))*a
    a=(step((3.4-z)/1.4)*(y>-23))[:,None];side=side*(1-a)+np.array((0,1,-.35))*a
    face=unit(q-np.array((0,6.6,-1.2))*S);side=side*(1-head)+face*head
    return unit(side-n*(side*n).sum(1)[:,None])
flow=lie(P,N)
# Outside the ear hair runs up to the tip, inside it leans outwards.
for s in (-1,1):
    k=(part==3)&(P[:,0]*s>0);up=np.array(EARUP)*(s,1,1);flow[k]=unit(up*np.ones_like(P[k])+np.where((N[k]@(np.array(EARTO)*(s,1,1))>.2)[:,None],np.array((1.2*s,0,0)),0))
# ---- Soft shade between the legs, under the chin and behind the ears ----
shade_=np.ones(count)
for h,w in ((1.,.35),(2.5,.35),(5.,.30)):shade_-=w*np.clip(1-shape(P+N*h)/h,0,1)
# The armpits stay light: a raised paw opens them and draws the skin out, a shadow painted there would be a dirty spot.
pit_=np.exp(-(((np.c_[abs(P[:,0]),P[:,1:]]-(4.4,7.5,17.8))/(4.2,5,3.6))**2).sum(1)**2);shade_=np.maximum(shade_,.75*pit_)
shade_=np.where(np.isin(part,(0,3,4)),.50+.50*np.clip(shade_,0,1)**.8,1)
# ---- Unwrap with the head, the paws and the tag enlarged ----
def swell(p,k):
    p=V(p)
    if k==6:return p+(p-TAG)*2.2
    if k in (2,3):return p+(p-HEAD)*.9
    f=.9*ease((p.y-16+(p.z-NAPE)*.35)/6);q=p+(p-V((0,18,35.4)))*f
    if p.z<6 and abs(p.x)>1.5:c=V((4.2*(1 if p.x>0 else -1),9 if p.y>-3 else -15,0));q=p+(p-c)*.4*ease((5.6-p.z)/3)
    return q
m.uv_layers.new(name='UVMap')
# How the skin falls apart into islands depends on the angle; where two parts of a rolled island lie over each other, a smaller one is tried.
for limit in (66,60,54,48,42,36):
    for v in m.vertices:v.co=swell(v.co,part[v.index])
    pick(cat);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=radians(limit),island_margin=.0025);bpy.ops.object.mode_set(mode='OBJECT')
    m.vertices.foreach_set('co',P.ravel());m.update()
    uv=m.uv_layers['UVMap'].data
    for f in m.polygons:
        if face_part[f.index]==9:
            for i in f.loop_indices:
                p=V(P[m.loops[i].vertex_index]);s=1 if p.x>0 else -1;p.x*=s;uv[i].uv=(.5+.5*s*(p-middle).dot(aside)/BALL,.5+.5*(p-middle).dot(rise)/BALL)
    # What lies under every texel
    m.calc_loop_triangles()
    UV=np.empty(len(m.loops)*2,np.float32);uv.foreach_get('uv',UV);UV=UV.reshape(-1,2)*SIZE-.5
    twice=0;where=np.full((SIZE,SIZE),-1,np.int32);bary=np.zeros((SIZE,SIZE,3),np.float32);corner=np.array([[m.loops[i].vertex_index for i in t.loops] for t in m.loop_triangles])
    for k,t in enumerate(m.loop_triangles):
        if face_part[t.polygon_index]==9:continue
        a,b,c=UV[list(t.loops)];lo=np.maximum(np.floor(np.minimum(np.minimum(a,b),c)).astype(int)-2,0);hi=np.minimum(np.ceil(np.maximum(np.maximum(a,b),c)).astype(int)+3,SIZE)
        det=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(det)<1e-6:continue
        X,Y=np.meshgrid(np.arange(lo[0],hi[0]),np.arange(lo[1],hi[1]))
        v=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/det;w=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/det;u=1-v-w
        # A texel belongs to the triangle that covers it; two texels round an island are kept for the mipmaps.
        deep_=np.minimum(np.minimum(u,v),w);reach=2.2*max((b-a)@(b-a),(c-a)@(c-a),(c-b)@(c-b))**.5/abs(det)
        box=where[lo[1]:hi[1],lo[0]:hi[0]];old=bary[lo[1]:hi[1],lo[0]:hi[0]];take=(deep_>=0)|((deep_>-reach)&(box<0))
        twice+=((deep_>.02)&(box>=0)&(old.min(-1)>.02)).sum()
        box[take]=k;old[take]=np.stack([u,v,w],-1)[take]
    print('OVERLAP',limit,twice)
    if twice<SIZE*SIZE*.00002:break
else:raise AssertionError('two parts share a place in the texture')
ys,xs=np.nonzero(where>=0);tri=where[ys,xs];b=bary[ys,xs];c=corner[tri]
blend=lambda a:(a[c]*b[:,:,None]).sum(1)
p,n,f=blend(P),unit(blend(N)),unit(blend(flow));sh=(shade_[c]*b).sum(1).astype(np.float32);kind=face_part[np.array([t.polygon_index for t in m.loop_triangles])][tri]
print('TEXELS',len(p),round(len(p)/SIZE**2,2),flush=True)
# ---- Noise and hair ----
lattice=np.random.default_rng(5).random((64,64,64),np.float32)
def cloud(p):
    i=np.floor(p).astype(np.int32);t=p-i;t=t*t*(3-2*t);out=0
    for dx in (0,1):
        for dy in (0,1):
            for dz in (0,1):
                w=(t[:,0] if dx else 1-t[:,0])*(t[:,1] if dy else 1-t[:,1])*(t[:,2] if dz else 1-t[:,2])
                out=out+w*lattice[(i[:,0]+dx)&63,(i[:,1]+dy)&63,(i[:,2]+dz)&63]
    return out
TILT=np.array(Matrix.Rotation(.7,3,'X')@Matrix.Rotation(.5,3,'Z'),np.float32)
pulled=stretch(p)[0].astype(np.float32)
def hair(freq,long,samples,lean=0):
    # Noise smeared along the hair: strands as wide as the grain and as long as asked.
    d=f if not lean else unit(f+np.cross(n,f)*(lean*(cloud(p*.35)-.5))[:,None]);out=0
    for s in np.linspace(-.5,.5,samples):out=out+cloud(((pulled+d*(s*long))@TILT)*freq)
    out/=samples;return (out-out.mean())/out.std()
x,y,z=p.T;ax=abs(x);q=(p-np.array(HEAD,np.float32))/S;qx=abs(q[:,0]);qy,qz=q[:,1],q[:,2]
head=step((y-17+(z-NAPE)*.35)/3);muzzle=head*np.exp(-(((qx-1.2)/1.6)**2+((qz+2.4)/1.1)**2))*step((qy-4.6)/1.2)
short=np.clip(muzzle+head*step((qy-1.0)/3.5),0,1)
strand=hair(9.5,.55,8,.8);fine=hair(14.,.5,6,.8);lock=hair(1.5,1.3,8,1.5);wide=cloud(p*.22)-.5
def mark(c,r):return np.exp(-(((qx-c[0])/r[0])**2+((qy-c[1])/r[1])**2+((qz-c[2])/r[2])**2))
tone=np.array
fur=tone((.485,.488,.496))*np.ones_like(p)
def tint(amount,colour):
    global fur
    a=np.clip(amount,0,1)[:,None];fur=fur*(1-a)+tone(colour)*a
back=step((z-20.5)/11)*(1-head);tint(.45*back,(.405,.406,.415))
tint(.55*step((19-z)/5)*step((5.5-ax)/2)*step((-n[:,2]-.2)/.6),(.53,.51,.505))
limb=step((13-z)/9)*(y>-23);tint(.75*limb,(.590,.595,.605))
tint(.5*step((-18.5-y)/6),(.415,.42,.445))
tint(.95*muzzle,(.675,.680,.690));tint(.55*mark((0,6,-.6),(.9,2.5,1.4))*head,(.56,.565,.585))
# The ghost of a tabby pattern on the forehead: two dark bands from the brows to the ears, a light one between them.
tint(.95*head*mark((2.3,2.6,2.6),(1.2,3.4,1.6)),(.315,.315,.332));tint(.7*head*mark((0,3.2,3.0),(.6,3,2.4)),(.60,.607,.62))
tint(.55*head*step((qx-2.9)/2.0)*step((.6-qz)/2.5),(.565,.572,.588))
tint(.45*head*mark((0,6.0,-4.3),(1.5,1.5,.7)),(.50,.49,.49))
amount=(1-.45*short)
value=1+amount*(.040*strand+.034*fine+.018*lock)+.06*wide+short*.05*fine
col=fur*value[:,None]
light=np.clip((strand+.5*fine-1.0)/1.6,0,1)*(.13+.08*limb+.05*head)*(1-.6*short);col=col*(1-light[:,None])+tone((.750,.752,.762))*light[:,None]
gap=np.clip((-lock-.55*strand-1.25)/1.3,0,1)*.09*(1-short);col=col*(1-gap[:,None])+tone((.265,.255,.275))*gap[:,None]
col*=sh[:,None]
def stain(amount,colour):
    global col
    a=np.clip(amount,0,1)[:,None];col=col*(1-a)+tone(colour)*a
skin_=kind==0
# The rims of the eyes, dark skin and the corner by the nose.
e=p.copy();e[:,0]=ax;e=e-np.array(middle,np.float32);eu,eh,ed=e@np.array(aside,np.float32),e@np.array(rise,np.float32),e@np.array(out,np.float32)
line_=np.array([almond(cos(a),sin(a)) for a in np.linspace(0,2*pi,49)]);near_=skin_&(ed>.0)&(abs(eu)<3.2)&(abs(eh)<2.6);i=np.nonzero(near_)[0];g=np.stack([eu[i],eh[i]],1)
# How far a place is from the edge of the lids, less than nothing inside.
r=np.full(len(p),9.);r[i]=np.min([np.linalg.norm(g-a-np.clip((g-a)@(b1-a)/((b1-a)@(b1-a)),0,1)[:,None]*(b1-a),axis=1) for a,b1 in zip(line_,line_[1:])],0)
r[i]*=np.where(np.sum([((a[1]>g[:,1])!=(b1[1]>g[:,1]))&(g[:,0]<(b1[0]-a[0])*(g[:,1]-a[1])/(b1[1]-a[1]+1e-9)+a[0]) for a,b1 in zip(line_,line_[1:])],0)%2,-1,1)
# A dark line as if drawn with a brush, broad above and at the outer corner, and a soft shade round it.
broad=.10+.08*step((eh+.1)/.5)+.12*step((eu-.7)/.7);stain(near_*.30*(1-step((r-broad)/.95)),(.25,.24,.26));stain(near_*.95*(1-step((r-broad)/.10)),(.105,.09,.10))
stain(near_*.85*np.exp(-(((eu+1.55)/.26)**2+((eh+.36)/.17)**2)),(.12,.10,.11))
stain(near_*.40*np.exp(-((r-.52)/.20)**2)*(eh<.1),(.62,.63,.65))
# The groove under the nose, the lips, and the roots of the whiskers.
L=LIPS+.12-.42*np.exp(-((ax-1.35)/.75)**2)+.25*step((ax-2.0)/1.2);ahead=skin_&(y>25)
stain(ahead*.80*np.exp(-(ax/.09)**2)*step((z-L+.1)/.2)*step((TIP-.5-z)/.3),(.20,.175,.185))
stain(ahead*.90*np.exp(-((z-L)/np.where(z<L,.16,.08))**2)*(1-step((ax-1.5)/1.1)),(.17,.145,.155))
stain(ahead*.42*np.exp(-((z-L+.18)/.34)**2)*(1-step((ax-2.6)/1.2)),(.27,.245,.255))
for i in range(4):
    for j in range(4):
        cx,cz=1.0+.52*j+.12*(i%2),-1.95-.36*i-.05*j
        stain(ahead*.62*(((qx-cx)/.10)**2+((qz-cz)/.07)**2<1),(.24,.23,.245))
# The toes and the pads of the paws.
for px,py in PAWS:
    py-=.4
    foot=skin_&(z<4)&(abs(y-py)<5.5)&(ax>1.5)
    for dx in (-1.12,0,1.12):stain(foot*.72*np.exp(-((ax-px-dx*TOE*(1+.05*(y-py)))/.13)**2)*step((y-py-1.2)/.9)*step((2.9-z)/.5)*(n[:,2]>-.5),(.20,.19,.205))
    under=foot*step((-n[:,2]-.55)/.2)
    pad=np.minimum(((ax-px)/(1.35*TOE))**2+((y-py+.6)/.95)**2,np.min([((ax-px-dx*TOE)/(.50*TOE))**2+((y-py-dy)/.62)**2 for dx,dy in ((-1.6,1.5),(-.56,2.3),(.56,2.3),(1.6,1.5))],0))
    stain(under*step((1.15-pad)/.2),(.36,.30,.315))
# Parts that are not fur.
def paint(k,colour):col[kind==k]=(colour if colour.ndim==2 else np.ones_like(p)*colour)[kind==k] if isinstance(colour,np.ndarray) else tone(colour)
mouthy=step((y-26.2)/4.2)[:,None];paint(1,tone((.17,.07,.08))*(1-mouthy)+tone((.62,.33,.34))*mouthy)
paint(7,(tone((.80,.45,.46))*(1+.05*fine)[:,None]));paint(8,(.93,.91,.86))
nose=tone((.235,.205,.22))*(1+.06*fine)[:,None];hole=np.exp(-(((ax-.58)/.26)**2+((z-TIP-.05-.35*(ax-.58))/.15)**2));nose*=(1-.8*hole)[:,None]*(1-.45*np.exp(-(ax/.05)**2)*step((TIP-z)/.2))[:,None]
nose+=.10*np.exp(-((z-TIP-.48)/.14)**2)[:,None];paint(2,nose)
# Ears: like the coat behind, dark skin with light hair in front, a bright edge.
ear=kind==3
for s in (-1,1):
    k=ear&(x*s>0);g=p[k]-np.array(H(*EARAT))*np.array((s,1,1));up=np.array(EARUP)*(s,1,1);to=np.array(EARTO)*(s,1,1);up=up/np.linalg.norm(up);t=np.clip(g@up/EARLONG,0,1)
    front=step((n[k]@to+.05)/.3);h=np.clip(strand[k]*.5+.5*fine[k],-1.5,1.5);a=(tone((.275,.235,.235))*(.80+.45*t)[:,None]*(1+.10*h)[:,None]+tone((.10,.10,.105))*np.clip(h-.7,0,1)[:,None])
    b_=tone((.42,.425,.45))*(1+.10*h)[:,None];w=earwide(t)
    acr=np.cross(up,to);acr/=np.linalg.norm(acr);rim_=step((abs(g@acr-(.30*t)*np.sign(acr[0])*s)/w-.80)/.16)
    c_=a*front[:,None]+b_*(1-front)[:,None];c_=c_*(1-.8*rim_[:,None])+tone((.56,.57,.595))*.8*rim_[:,None];col[k]=c_*sh[k][:,None]**.6
# The strap is woven, the bone is white enamel with a paw, the name and a heart.
weave=(p-np.array(CENTRE))@np.array(ALONG);strap=tone((.13,.30,.56))*(1+.10*np.sin(np.arctan2(x,(p-np.array(CENTRE))@np.array(DOWN))*70)*np.sin(weave*14))[:,None];strap*=(1-.35*step((abs(weave)-.42)/.12))[:,None];paint(4,strap)
paint(5,(.72,.70,.66))
words=bpy.data.curves.new('Name','FONT');words.body='Річард';words.font=bpy.data.fonts.load(root+'/fonts/'+[q for q in sorted(os.listdir(root+'/fonts')) if q.endswith('.ttf')][0]);words.size=1.25;words.offset=.012;words.align_x='CENTER'
o=bpy.data.objects.new('Name',words);bpy.context.collection.objects.link(o);g=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();g.calc_loop_triangles()
ink=[np.array([g.vertices[k].co.xy for k in t.vertices]) for t in g.loop_triangles];every=np.concatenate(ink);mid=(every.max(0)+every.min(0))/2;print('NAME',every.max(0)-every.min(0),len(ink));assert len(ink)>20
tag=(kind==6)&(n[:,1]>.5);tx,tz=-(x-TAG.x)[tag],(z-TAG.z)[tag] # seen from the front, X runs to the left
drawn=np.zeros(tag.sum(),bool);T=np.stack([tx,tz],1)
fit=min(2.35/np.ptp(every[:,0]),.95/np.ptp(every[:,1]))
for a,b1,c1 in ink:
    a,b1,c1=[(k-mid)*fit+np.array((.10,-.02)) for k in (a,b1,c1)];cr=lambda u,v,w:(v[0]-u[0])*(w[:,1]-u[1])-(v[1]-u[1])*(w[:,0]-u[0]);i,j,k=cr(a,b1,T),cr(b1,c1,T),cr(c1,a,T)
    drawn|=((i>=0)&(j>=0)&(k>=0))|((i<=0)&(j<=0)&(k<=0))
paw=np.zeros_like(drawn)
for cx,cz,r1,r2 in ((-1.72,-.50,.19,.15),(-1.95,-.24,.07,.10),(-1.80,-.14,.07,.10),(-1.63,-.14,.07,.10),(-1.48,-.24,.07,.10)):paw|=((tx-cx)/r1)**2+((tz-cz)/r2)**2<1
hx,hz=(tx-1.78)/.17,(tz-.50)/.17;heart=(hx**2+hz**2-1)**3-hx**2*hz**3<0
paint(6,(.90,.885,.86));face_=np.ones((tag.sum(),3))*tone((.93,.915,.89));face_[drawn|paw]=(.17,.15,.17);face_[heart]=(.75,.16,.18);col[tag]=face_
# ---- The picture. Alpha is the hair alone, the shader lights and breaks the edge with it ----
relief=np.where(np.isin(kind,(0,3)),.5+.14*(amount*(strand*.6+lock*.5)+.3*fine),.5)
picture=np.zeros((SIZE,SIZE,4),np.float32);picture[:]=(.45,.46,.48,.5);picture[ys,xs,:3]=np.clip(col,0,1);picture[ys,xs,3]=np.clip(relief,.02,1)
img=bpy.data.images.new('CatGrey',SIZE,SIZE,alpha=True);img.alpha_mode='CHANNEL_PACKED';img.pixels.foreach_set(picture.ravel());img.filepath_raw=root+'/art/CatGrey.png';img.file_format='PNG';img.save()
# ---- Tufts: one triangle each, rooted in the skin, coloured like the coat under them, lighter at the tip ----
paint_=m.color_attributes.new(name='Colour',type='FLOAT_COLOR',domain='POINT')
for v in m.vertices:paint_.data[v.index].color=(1 if part[v.index]==9 else 0,0,0,1)
spent=len(m.loop_triangles);rng=np.random.default_rng(8);WHISKERS=52
tris=np.array([k for k,t in enumerate(m.loop_triangles) if face_part[t.polygon_index]==0]);A,B,C=[P[corner[tris][:,i]] for i in range(3)]
area=np.linalg.norm(np.cross(B-A,C-A),axis=1)/2;at_=(A+B+C)/3;hx,hy,hz=((at_-np.array(HEAD))/S).T
face_free=~((hy>-1.5)&(hz<2.6)&((abs(hx)<3.4)|(hz<-3))&(hz>-7))*np.where((hy>-3)&(hz>1),.25,1)
sole=(at_[:,2]>1.2)*(abs((at_-np.array(CENTRE))@np.array(ALONG)-.7)>1.7) # nor through the collar
like=(shape(at_)>-.4)*(1.+1.6*step((at_[:,1]-14)/4)*(hy<3)+.9*step((17-at_[:,2])/4)*(at_[:,2]>4)+.9*(at_[:,1]<-22)+1.0*step((abs(at_[:,0])-5)/2)*(at_[:,1]<-4))*face_free*sole
number=min(int(os.environ.get('TUFTS',5000)),LIMIT-spent-WHISKERS);chance=like*area;chosen=rng.choice(len(tris),number,p=chance/chance.sum())
vs_,uv_,co_,no_,we_=[],[],[],[],[]
groups=[{cat.vertex_groups[g.group].name:g.weight for g in v.groups} for v in m.vertices]
loops_of=np.array([list(t.loops) for t in m.loop_triangles])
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
    mix={}
    for i,g in zip(w,c):
        for name,t in groups[g].items():mix[name]=mix.get(name,0)+t*i
    we_+=[mix]*3
# Whiskers and brows: two pieces, the last a point.
white=np.mean([UV[i] for t in m.loop_triangles if face_part[t.polygon_index]==8 for i in t.loops][:3],0)/SIZE;faces_=[[3*k,3*k+1,3*k+2] for k in range(number)]
def whisker(a,d,sag,wide_):
    k=len(vs_);a,d=np.array(a),np.array(d);sidew=np.cross(d,(0,1,0));sidew/=np.linalg.norm(sidew)
    for t,w in ((0,1),(.5,.7),(1,0)):
        c=a+d*t+np.array((0,-.35*t*t*np.linalg.norm(d)*.4,-sag*t*t))
        for e in ((-1,1) if w else (0,)):vs_.append(c+sidew*wide_*w*e);uv_.append(white);co_.append((0,0,.4,1));no_.append((0,.3,.95));we_.append({'Head':1})
    faces_.extend([[k,k+1,k+3],[k,k+3,k+2],[k+2,k+3,k+4]])
for s in (-1,1):
    for i,(qx_,qz_,lx,ly,lz) in enumerate(((1.9,-2.0,6.2,.4,1.2),(2.1,-2.3,7.0,.2,.4),(2.0,-2.6,6.6,.3,-.7),(1.7,-2.9,5.4,.9,-1.7),(2.3,-1.9,4.6,-.4,1.9),(1.5,-2.5,4.6,1.4,-.4))):
        whisker(cast(H(qx_*s*.4,2,qz_),(qx_*s*.6,4.5,0))[0],(lx*s,ly,lz),1.1,.021)
    for qx_,l in ((2.1,(1.0,1.4,3.4)),(2.7,(1.7,1.0,2.9))):whisker(cast(H(qx_*s,0,2.1),(0,1,0))[0],(l[0]*s,l[1],l[2]),.3,.012)
tufts=mesh('Tufts',vs_,faces_);layer=tufts.data.uv_layers.new(name='UVMap')
for l in tufts.data.loops:layer.data[l.index].uv=uv_[l.vertex_index]
a=tufts.data.color_attributes.new(name='Colour',type='FLOAT_COLOR',domain='POINT')
for k,c in enumerate(co_):a.data[k].color=c
a=tufts.data.attributes.new('n','FLOAT_VECTOR','POINT')
for k,n1 in enumerate(no_):a.data[k].vector=n1
bind(tufts,we_)
bpy.ops.object.select_all(action='DESELECT');cat.select_set(True);tufts.select_set(True);bpy.context.view_layer.objects.active=cat;bpy.ops.object.join();m=cat.data
for f_ in m.polygons:f_.use_smooth=True
keep=[V(v.vector) for v in m.attributes['n'].data]
for name in ('n','part'):m.attributes.remove(m.attributes[name])
# ---- Metres, and out ----
def pull(p):return V(stretch(p)[0][0])*.01
for v,n1 in zip(m.vertices,keep):n1.y/=stretch(v.co)[1][0];n1.normalize();v.co=pull(v.co)
m.normals_split_custom_set_from_vertices(keep)
pick(arm);bpy.ops.object.mode_set(mode='EDIT')
ends=[(e,pull(e.head),pull(e.tail),e.roll) for e in arm.data.edit_bones]
for e,a,b,r in ends:e.head=a;e.tail=b;e.roll=r
bpy.ops.object.mode_set(mode='OBJECT')
for b1 in arm.data.bones:b1.use_deform=True
m.calc_loop_triangles();total=len(m.loop_triangles);print('TRIANGLES',total,'VERTICES',len(m.vertices),'BONES',len(arm.data.bones),flush=True);assert total<=LIMIT
m.color_attributes.active_color_index=0
for o in list(bpy.data.objects):
    if o not in (cat,arm):bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=root+'/Source/Cat.blend')
# The moves go last: they put the clips into the file and write the glb.
exec(compile(open(root+'/Source/cat_moves.py').read(),root+'/Source/cat_moves.py','exec'))
