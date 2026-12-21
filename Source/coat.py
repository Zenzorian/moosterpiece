"""Tileable short strokes for the direction of the coat. Run from project root."""
import numpy as np
from PIL import Image,ImageDraw
import random,math
rng=random.Random(451)
N=1024
out=np.full((N,N),128.,dtype=float)
for total,width,length,contrast in [(8200,9,68,35),(48000,3.1,41,42),(74000,1.4,23,39)]:
    layer=Image.new('L',(N,N),128)
    brush=ImageDraw.Draw(layer)
    for _ in range(total):
        x,y=rng.random()*N,rng.random()*N
        d=length*rng.uniform(.48,1.34)
        h=d*(rng.uniform(-.105,.105)+.12*math.cos(y*math.pi/128+x*math.pi/256))
        w=width*rng.uniform(.56,1.18)
        value=128+rng.randint(-contrast,contrast)
        for u in (x,x-N) if x+d>=N else (x,):
            for v in (y,y-N,y+N) if min(y,N-y)<40 else (y,):
                brush.polygon([(u,v),(u+d*.46,v+h*.4-w*.53),(u+d,v+h),(u+d*.33,v+h*.35+w*.6)],value)
    out+=np.array(layer,dtype=float)-128
Image.fromarray(out.clip(0,255).astype('uint8')).convert('RGB').save('art/Coat.png')
