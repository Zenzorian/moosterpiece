"""Paint three sky layers. The layers, positions, sizes and shapes of the clouds come from the farm's own
layout; the painting method (piles of shaded puffs repainted with brush strokes) comes from MooTest.
Run from the project root: Blender -b --factory-startup --python tools/cumulus.py
"""
import math
import random
import sys
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from painter import Brushes, fbm, paint, ramp, rgb, save_png

randomizer = random.Random(5042)
rand = randomizer.uniform
rng = np.random.default_rng(12)
W = 8192
PPD = W/360
ROWS = [684, 1024, 2048]            # 30, 45 and 90 degrees of elevation, repeated in shaders/sky.gdshader
UNIT = 360/4096                     # cloud sizes are given in pixels of a 4096 wide panorama
# Banks drift all the way round, so the light is fixed to the cloud and not to the azimuth of the sun.
SUN = np.array([-.62,.74,.2], 'f')
STROKES = [(30,19,11),(52,32,18),(80,50,27)]


def lobes(size, loft):
    """Broken shelf of little lobes and a handful of overlapping, larger towers: x, y, z, radius."""
    out = []
    for i in range(14):
        t = (i-6.5)/6
        radius = rand(.14,.27)*(1.07-.27*abs(t))
        out.append((t,rand(.018,.08),rand(-.19,.19),radius))
    crest = rand(-.56,.56)
    for i in range(7):
        t = (i-3)*.278+rand(-.09,.09)
        radius = rand(.19,.34) + math.exp(-((t-crest)*2.2)**2)*rand(.1,.21)
        out.append((t,radius*rand(.62,1.28),rand(-.135,.135),radius))
    s = size*UNIT
    return [(a*s,b*loft*s,c*s,r*s*math.sqrt(loft)) for a,b,c,r in out]


def puffs(az, base, size, loft):
    """One cumulus in degrees: x, y, z, r of each puff, then x, y, r of the mass it belongs to."""
    out = [(x,y,z,r,x,y,r) for x,y,z,r in lobes(size,loft)]
    level = list(out)
    for scale,kids in ((.55,9),(.45,6)):
        nxt = []
        for x,y,z,r,mx,my,mr in level:
            for _ in range(kids):
                a,f = rng.uniform(-.4,np.pi+.4),rng.random()
                nxt.append((x+np.cos(a)*r*.9*f**.5,y+np.sin(a)*r*.9*f**.5,
                            z+r*.85*(1-f)**.5,r*scale*rng.uniform(.6,1.15),mx,my,mr))
        out += nxt
        level = nxt
    p = np.array(out,'f')
    p[:,[0,4]] += az
    return p[p[:,1]>-p[:,3]*.2], base, float((p[:,1]+p[:,3]).max())


def bank(count, layer):
    out = []
    for i in range(count):
        az = 360*(i+rand(.02,.96))/count
        lat = rand(*[(6,16),(12,32),(19,53)][layer])
        size = rand(*[(22,52),(48,100),(78,154)][layer])
        if layer == 2 and i%4 == 2:
            lat = rand(53,66)
        loft = rand(.53,1.05) if i%4 else rand(.36,.59)
        out.append(puffs(az,lat,size,loft))
        # The old volumetric bake drew these numbers too: the next clouds keep their places.
        for _ in range(21*4*3):
            rand(0,1)
    return out


def render(clouds, H):
    rough = fbm(H,W,H//64,rng,4,aspect=W/H)-.5
    alpha = np.zeros((H,W),'f')
    col = np.zeros((H,W,3),'f')
    ang = np.zeros((H,W),'f')
    for p,base,height in clouds:
        depth = np.full((H,W),-1e9,'f')
        nrm = np.zeros((H,W,3),'f')
        for x,y,z,r,mx,my,mr in p:
            el = base+y
            sx = 1/max(.3,np.cos(np.radians(min(el,80))))
            cx,cy,rp = x*PPD,H-el*PPD,r*PPD
            y0 = max(0,int(cy-rp*1.2))
            y1 = min(H,int(cy+rp*1.2)+1,int(H-(base-p[:,3].max()*.1)*PPD))
            if y1 <= y0:
                continue
            xs = np.arange(int(cx-rp*sx*1.2),int(cx+rp*sx*1.2)+1)
            ys = np.arange(y0,y1)
            ix = np.ix_(ys,xs%W)
            dx,dy = np.meshgrid((xs-cx)/sx/rp,(cy-ys)/rp)
            d2 = (dx*dx+dy*dy)*(1+rough[ix]*.8)
            dz = np.sqrt(np.clip(1-d2,0,1))
            zz = z+dz*r
            hit = (d2<1)&(zz>depth[ix])
            d = depth[ix]; d[hit] = zz[hit]; depth[ix] = d
            # Light falls on the big lump first, the small puff only modulates it.
            lx,ly = (x-mx+dx*r)/mr/1.5,(y-my+dy*r)/mr/1.5
            n3 = np.stack([lx*.8+dx*.32,ly*.8+dy*.32+.1,.35+dz*.4],-1)
            q = nrm[ix]; q[hit] = n3[hit]; nrm[ix] = q
        yy,xx = np.nonzero(depth>-1e8)
        n = nrm[yy,xx]
        n /= np.linalg.norm(n,axis=1,keepdims=True)+1e-6
        rel = np.clip(((H-yy)/PPD-base)/height,0,1)
        lit = np.clip(((n*SUN).sum(1)+.1)/.95,0,1)*(.5+.5*np.clip(rel*2.4,0,1))+rough[yy,xx]*.12
        c = ramp(lit,[(0,rgb("8096c2")),(.2,rgb("9db0d4")),(.36,rgb("c3cde4")),(.46,rgb("efe6e4")),
                      (.6,rgb("fff6e4")),(1,rgb("fffefa"))])
        haze = np.clip(1-(H-yy)/PPD/24,0,1)[:,None]**1.4*.6
        c = c*(1-haze)+np.array(rgb("d3e6f3"),'f')*haze
        soft = np.clip((rel+.03)*9,0,1)
        a0 = alpha[yy,xx]
        t = np.where(a0>0,soft,1)[:,None]
        col[yy,xx] = c*t+col[yy,xx]*(1-t)
        alpha[yy,xx] = np.maximum(a0,soft)
        ang[yy,xx] = np.arctan2(-n[:,1],n[:,0])+np.pi/2
    return alpha,col,ang


def brush(alpha, col, ang, lengths):
    H = len(alpha)
    out = np.zeros((H,W,4),'f')
    out[...,:3] = np.where(alpha[...,None]>0,col,np.array(rgb("eef1f5"),'f'))
    out[...,3] = np.clip(alpha*1.6-.6,0,1)      # underpainting, so no sky shows between strokes
    yy,xx = np.nonzero(alpha>.3)
    for length,density,op in zip(lengths,(2.,1.5,.45),(.95,.9,.85)):
        n = int(len(yy)/(length*length/2.6)*density)
        k = rng.integers(0,len(yy),n)
        c = np.hstack([col[yy[k],xx[k]],alpha[yy[k],xx[k]][:,None]])
        paint(out,c,xx[k],yy[k],0,(ang[yy[k],xx[k]]+rng.normal(0,.35,n))%np.pi,
              Brushes(rng,[length],aspect=2.6),rng,jitter=.014,impasto=.07,opacity=op,wrap_y=False)
    return out


def cirrus(out):
    """Thin sweeping dry strokes high in the sky."""
    H = len(out)
    for _ in range(26):
        az,el,L = rng.uniform(0,W),rng.uniform(32,74),rng.uniform(300,900)
        a = rng.normal(-.25,.15)
        m = int(L/6)
        t = np.linspace(-.5,.5,m)
        x = az+t*L*np.cos(a)+rng.normal(0,14,m)
        y = H-el*PPD+t*L*np.sin(a)+60*t*t+rng.normal(0,16,m)
        c = np.hstack([np.tile(rgb("f6f8fb"),(m,1)),(.3*(1-(2*np.abs(t))**2)*rng.random(m))[:,None]])
        keep = out[np.clip(y,0,H-1).astype(int),x.astype(int)%W,3]<.05
        paint(out,c[keep],x[keep],y[keep],0,np.full(keep.sum(),a%np.pi),
              Brushes(rng,[110],aspect=9,bristle=.9),rng,jitter=.01,impasto=.03,opacity=.7,wrap_y=False)
    return out


if __name__ == "__main__":
    sky = []
    for layer,count in enumerate([54,32,19]):
        sky.append(brush(*render(bank(count,layer),ROWS[layer]),STROKES[layer]))
        print("bank",layer,flush=True)
    cirrus(sky[2])
    save_png("art/Cumulus.png",np.vstack(sky))
