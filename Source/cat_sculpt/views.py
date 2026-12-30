# The 60 views: what is cat and what is background, and the normals with the viewer's tone filter (three.js, ACES, exposure 1) turned back.
import bpy,os,re,sys;sys.path.insert(0,__import__('os').path.dirname(__file__))
from cam import *
R=os.environ['REFS']+'/'
def get(p):
    i=bpy.data.images.load(p);q=np.empty(len(i.pixels),np.float32);i.pixels.foreach_get(q);w,h=i.size;bpy.data.images.remove(i);return q.reshape(h,w,4)[::-1][...,:3].copy()
def grow(m,s):
    for _ in range(s):m=m|np.roll(m,1,0)|np.roll(m,-1,0)|np.roll(m,1,1)|np.roll(m,-1,1)
    return m
def flood(free): # what of free is joined to the border of the picture
    out=np.zeros_like(free);out[0]=free[0];out[-1]=free[-1];out[:,0]=free[:,0];out[:,-1]=free[:,-1]
    while 1:
        n=grow(out,1)&free
        for ax in (0,1): # sweep whole runs at once
            for flip in (0,1):
                a=np.flip(n,ax) if flip else n;f=np.flip(free,ax) if flip else free
                idx=np.arange(a.shape[ax]).reshape((-1,1) if ax==0 else (1,-1));last=np.maximum.accumulate(np.where(a,idx,-1),ax);wall=np.maximum.accumulate(np.where(~f,idx,-1),ax);b=(last>wall)&f
                n=n|(np.flip(b,ax) if flip else b)
        if (n==out).all():return out
        out=n
names=sorted(n for n in os.listdir(R+'color') if n.startswith('el'));assert len(names)==60;M=[];N=[];A=[]
for n in names:
    el,az=re.match(r'el([+-]\d+)_az(\d+)',n).groups();c=get(R+'color/'+n);q=get(R+'normals/'+n)
    chroma=q.max(-1)-q.min(-1);m=(chroma>.10)|(q.max(-1)>.55);mc=c.max(-1)>.42
    if el=='+00' and 20<=int(az)<=80:m[637:,236:648]=mc[637:,236:648]
    m=~flood(~m)
    M.append(m);N.append((q*255).round().astype(np.uint8));A.append((int(el),int(az)))
M,N,A=np.array(M),np.array(N),np.array(A);np.savez(G+'views.npz',mask=M,ang=A)
AI=np.array([[.59719,.35458,.04823],[.07600,.90834,.01566],[.02840,.13383,.83777]]);O=np.array([[1.60475,-.53108,-.07367],[-.10208,1.10813,-.00605],[-.00327,-.07276,1.07602]])
lin=lambda x:np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4);enc=lambda x:np.where(x<=.0031308,12.92*x,1.055*np.clip(x,1e-9,None)**(1/2.4)-.055)
def undo(c):
    y=np.clip(lin(c)@np.linalg.inv(O).T,1e-5,.98) # y=(v(v+a)-b)/(v(cv+d)+e)
    a,b,cc,d,e=.0245786,.000090537,.983729,.4329510,.238081;qa=1-y*cc;qb=a-y*d;qc=-b-y*e;v=(-qb+np.sqrt(np.maximum(qb*qb-4*qa*qc,0)))/(2*qa)
    return enc(np.clip(v@np.linalg.inv(AI).T*.6,0,1.2))*2-1
P=N[M];code=P[:,0].astype(np.int64)*65536+P[:,1].astype(np.int64)*256+P[:,2];u,inv=np.unique(code,return_inverse=True);c=np.stack([u>>16,(u>>8)&255,u&255],1)/255.
n=undo(c);l=np.linalg.norm(n,axis=1);cnt=np.bincount(inv);print('SEE colours',len(u),'length',np.percentile(np.repeat(l,np.minimum(cnt,50)),[1,10,50,90,99]).round(3),'bluest',undo(np.array([[.624,.573,.882]])).round(3))
n/=np.maximum(l,1e-6)[:,None];out=np.zeros(N.shape,np.float32);out[M]=n[inv]
for i,(e,a) in enumerate(A): # the site's panel lies here
    if e==0 and 20<=a<=80:out[i,636:,234:650]=0
np.save(G+'normals.npy',out.astype(np.float16));q=out[M];q=q[np.abs(q).sum(1)>0];print('SEE z below 0: %.3f'%(q[:,2]<0).mean(),'mean',q.mean(0).round(3))
