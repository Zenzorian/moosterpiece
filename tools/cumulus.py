"""Generate a seamless hand-brushed cloud belt, with royal blue negative space."""
import numpy as np
from PIL import Image,ImageDraw
import random,math
rng=random.Random(137)
W,H=5120,1024
def noise(w,h):
    a=np.random.default_rng(w*17+h).random((h,w)).astype('f')
    return np.asarray(Image.fromarray(np.hstack([a,a,a])).resize((W*3,H),Image.Resampling.BICUBIC))[:,W:2*W]-.5
def col(hex):
    return np.array(list(bytes.fromhex(hex)),dtype='f')
def mix(a,b,t):
    return a+(b-a)*np.asarray(t,dtype='f').clip(0,1)[...,None]
X=np.arange(W,dtype='f')[None,:]
Y=np.arange(H,dtype='f')[:,None]
n=noise(84,23);n2=noise(327,74)
grit=noise(1264,424)
brush=Image.new('L',(W,H),128)
d=ImageDraw.Draw(brush)
for i in range(92000):
    x=rng.randrange(W);y=rng.randrange(H);w=rng.randrange(3,23);h=rng.randrange(2,9)
    a=rng.randint(-4,5)
    d.polygon([(x-w,y-a),(x-w*.64,y-h-a),(x+w,y+a-h*.3),(x+w*.74,y+h+a),(x-w*.11,y+h)],rng.randint(77,182))
dab=(np.asarray(brush).astype('f')-128)/128
fract=16*n2+7*grit+5*dab+2*noise(2700,880)
xx=X+fract+19*n
yy=Y+fract*.79+n*17
sky=mix(col('1853a1'),col('469fdb'),(Y/H-.12)*1.54)
sky=mix(sky,col('ffefc8'),(Y/H-.64)*3.05)
sky=sky+np.expand_dims(n*9+dab*6+grit*3,-1)
veil=noise(37,113)+.35*noise(123,210)
sky=mix(sky,col('ffedd1'),(veil-.29)*.27)
for layer,count in enumerate([27,13,7]):
    for j in range(count):
        center=W*((j+rng.uniform(.12,.94))/count)
        base=rng.uniform(824,944)-layer*47
        unit=rng.uniform(.71,1.4)*[54,107,186][layer]
        if layer==2:unit=[195,128,279,143,247,185,273][j]
        main=rng.uniform(-.5,.5)
        puff=[(i*.21,.12,.25+rng.random()*.102) for i in range(-5,6)]
        for k in range(11):
            dx=(k-5)*.221+rng.uniform(-.07,.07)
            height=math.exp(-((dx-main)*1.94)**2)
            rad=(.26+height*.36)*rng.uniform(.69,1.18)
            h=.16+.72*height+rng.uniform(-.07,.11)
            puff.append((dx,h,rad))
            for b in range(4):
                angle=rng.random()*math.pi*2
                puff.append((dx+.81*rad*math.cos(angle),h+.79*rad*math.sin(angle),rad*rng.uniform(.24,.55)))
        for off in [0,-W,W]:
            cx=center+off
            l=max(0,int(cx-unit*1.8-30));r=min(W,int(cx+unit*1.8+30))
            top=max(0,int(base-unit*2.15-30));bottom=min(H,int(base+unit*.39+44))
            if l>=r:continue
            sl=np.s_[top:bottom,l:r]
            u=(xx[sl]-cx)/unit;v=(base-yy[sl])/unit
            dist=np.full(u.shape,-10.,'f')
            light=dist.copy()
            for dx,h,rad in puff:
                a=u-dx;b=v-h
                ds=(rad*rad-a*a-b*b)/(2*rad)
                np.maximum(dist,ds,out=dist)
                np.maximum(light,ds+.26*b-.14*a+.11*h,out=light)
            area=np.minimum(dist,v+.033+.054*n2[sl]-.095*u*u)
            shade=.52*v+.76*(light-dist)+.13*n2[sl]+.066*dab[sl]+.06*grit[sl]
            shade=.58*shade+.42*np.round(shade*6)/6
            clouds=mix(col('7485ad'),col('d7d6dc'),(shade+.04)*2.6)
            clouds=mix(clouds,col('ffedcb'),(shade-.33)*2.48)
            clouds=mix(clouds,col('fff9e4'),(shade-.558)*3.88)
            clouds=mix(clouds,col('ffe6be'),np.clip(1-dist*unit/11,0,1)*np.clip(v*1.25,0,1)*.72)
            sky[sl]=mix(sky[sl],clouds,np.clip(area*unit*.43+.4,0,1)*[.49,.83,.97][layer])
Image.fromarray(sky.clip(0,255).astype('uint8')).save('art/Cumulus.png')
