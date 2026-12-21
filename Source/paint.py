"""Make tileable paint, sky and cutout textures. Run from project root with Pillow and numpy."""
import random as r, math as m
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
r.seed(83)
rng=np.random.default_rng(14)
N=1024
def noise(x,y):
    a=rng.random((y,x)).astype('f')
    img=Image.fromarray(np.tile(a,(3,3))).resize((N*3,N*3), Image.Resampling.BICUBIC)
    return np.asarray(img)[N:2*N,N:2*N]-.5
def save(name,a):
    a.save('art/'+name+'.png')
def stroke(d,x,y,w,h,tilt,v):
    points=[(-.5,0),(-.44,-.37),(-.32,-.5),(.1,-.38),(.51,.05),(.4,.1),(.48,.32),(.15,.29),(.33,.56),(-.09,.39),(-.48,.32)]
    poly=[(int(x+u*w),int(y+b*h+u*w*tilt)) for u,b in points]
    for dx in ([0,N] if x<w else [0,-N] if x>N-w else [0]):
        for dy in ([0,N] if y<h+w*abs(tilt) else [0,-N] if y>N-h-w*abs(tilt) else [0]):
            d.polygon([(a+dx,b+dy) for a,b in poly],v)
def paint(wood):
    base=128+noise(5,17 if wood else 5)*64+noise(11,86 if wood else 12)*39+noise(24,220 if wood else 28)*24
    for n,w,h,k in [(3000,105,34,22),(12000,48,12,18),(35000,19,4,11)]:
        a=Image.new('L',(N,N),128)
        d=ImageDraw.Draw(a)
        for i in range(n):
            x,y=r.random()*N,r.random()*N
            stroke(d,x,y,w*r.uniform(.35,1.6)*(2 if wood else 1),h*r.uniform(.36,1.4)*(.23 if wood else 1),.02*m.sin(x/65+y/90) if wood else r.uniform(-.65,.27)+.38*m.sin(x/80+y/90),128+r.randint(-k,k))
        base+=np.asarray(a).astype('f')-128
    return base
b=paint(False)
w=paint(True)
yy,xx=np.mgrid[:N,:N]
w=w[(yy+np.round(noise(5,12)*5+noise(3,3)*18).astype(int))%N,xx]
c=noise(6,7)*185+noise(15,18)*78+noise(32,48)*32+noise(92,100)*10+(b-128)*.35+123
save('Gouache',Image.fromarray(np.clip(np.stack((b,w,c),2),0,255).astype('uint8')))
# Small broken clusters of paired leaves. Channels vary light within a single branch.
im=Image.new('RGBA',(512,512),(200,200,200,0))
d=ImageDraw.Draw(im)
def leaf(x,y,l,t,w,n):
    a,b=m.cos(t)*l,m.sin(t)*l
    d.polygon([(x+a*u-b*v*w,y+b*u+a*v*w) for u,v in [(0,0),(.26,-.43),(.54,-.5),(1,0),(.52,.45),(.16,.32)]],(n,n,n,255))
for i in range(85):
    t=r.random()*6.28
    rad=r.random()**.57*183
    x,y=256+m.cos(t)*rad,256+m.sin(t)*rad
    for j in range(6):
        leaf(x,y,r.uniform(29,71),t+r.uniform(-1.75,1.75),r.uniform(.32,.75),r.randint(145,255))
save('Leaves',im)
