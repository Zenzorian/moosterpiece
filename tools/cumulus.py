"""Bake three sky layers. Each cloud is lit through a small 3D density grid.
RGB encodes direct light, transmission and coverage. Run from the project root.
"""
import math
import random
import numpy as np
from PIL import Image

randomizer = random.Random(5042)
rand = randomizer.uniform
rng = np.random.default_rng(148)
W, H = 4096, 1024
RAD = W / (2 * math.pi)


def noise(w, h, out):
    a = rng.random((h, w), dtype=np.float32)
    return np.asarray(Image.fromarray(a).resize(out, Image.Resampling.BICUBIC)) - .5


def volume(size, loft, elevation):
    # A broken shelf of little lobes and a handful of overlapping, larger towers.
    n = min(72, max(26, int(size * .7)))
    w, h, d = 3*n, 2*n, int(1.44*n)
    z, y, x = [a.astype('f') for a in np.ogrid[:d, :h, :w]]
    x, y, z = x/n-1.5, 1.42-y/n, .72-z/n
    form = np.full((d, h, w), -1, 'f')
    lobes = []
    for i in range(14):
        t = (i-6.5)/6
        radius = rand(.14,.27)*(1.07-.27*abs(t))
        lobes.append((t,rand(.018,.08),rand(-.19,.19),radius))
    crest = rand(-.56,.56)
    for i in range(7):
        t = (i-3)*.278+rand(-.09,.09)
        radius = rand(.19,.34) + math.exp(-((t-crest)*2.2)**2)*rand(.1,.21)
        lobes.append((t, radius*rand(.62,1.28),rand(-.135,.135),radius))
    for a,b,c,r in lobes.copy():
        for _ in range(4):
            az = rand(0, math.tau)
            el = rand(-.3,1.43)
            scale = rand(.18,.49)
            v = r*(1-scale*.68)
            lobes.append((a+math.cos(az)*math.cos(el)*v,b+math.sin(el)*v,
                          c+math.sin(az)*math.cos(el)*v,r*scale))
    # Look slightly up at the undersides of banks that are higher in the sky.
    tilt = min(.59, elevation*.84)
    vy = (y*math.cos(tilt)-z*math.sin(tilt))/loft
    vz = z*math.cos(tilt)+y*math.sin(tilt)
    for a,b,c,r in lobes:
        segment = slice(max(0,int((a+1.45-r)*n)),int((a+1.55+r)*n))
        f = form[:,:,segment]
        dist = ((x[:,:,segment]-a)**2+(vy-b)**2+(vz-c)**2)
        np.maximum(f,(r*r-dist)/max(.08,2*r),out=f)
    # Flatten the condensation base only. Self-shadowing follows the actual thickness.
    np.minimum(form,vy+.095+.022*np.sin(x*8),out=form)
    density = (form*(24*n/55)+.46).clip(0,1) * (17/n)
    shadow = np.zeros_like(density)
    for row in range(1,h):
        prev = shadow[:,row-1,:]+density[:,row-1,:]
        shadow[1:,row,1:] = .62*prev[1:,:-1]+.38*prev[:-1,:-1]
    direct = np.exp(-shadow*.79)
    trans = np.exp(-np.cumsum(density,axis=0))
    weights = -np.diff(trans,axis=0,prepend=np.ones_like(trans[:1]))
    coverage = 1-trans[-1]
    light = (weights*direct).sum(axis=0) / np.maximum(.001,coverage)
    light = light*.79+.25*(y[0]+.25).clip(0,1)
    light = .71*light+.29*np.round(6*light)/6
    return np.stack([light,np.exp(-density.sum(axis=0)*.16),coverage],-1)


def bank(count, layer):
    canvas = np.zeros((H,W,3),'f')
    for i in range(count):
        angle = math.tau*(i+rand(.02,.96))/count
        lat = math.radians(rand(*[(6,16),(12,32),(19,53)][layer]))
        size = rand(*[(22,52),(48,100),(78,154)][layer])
        if layer == 2 and i%4 == 2:
            lat = math.radians(rand(53,66))
        loft = rand(.53,1.05) if i%4 else rand(.36,.59)
        data = volume(size,loft,lat)
        # Project tangent-space cloud onto the sphere, so its proportions don't
        # depend on latitude. Sample across longitude zero when necessary.
        half = int(1.6*size/max(.18,math.cos(lat+size*.95/RAD)))
        cx, cy = round(angle*RAD), round(lat*RAD)
        row = np.arange(max(2,int(cy-.95*size)),min(H-2,int(cy+1.55*size)))
        col = np.arange(cx-half,cx+half)
        delta = col[None,:]/RAD-angle
        height = row[:,None]/RAD
        vx = np.cos(height)*np.sin(delta)
        vy = np.sin(height)*math.cos(lat)-np.cos(height)*np.cos(delta)*math.sin(lat)
        vz = np.sin(height)*math.sin(lat)+np.cos(height)*np.cos(delta)*math.cos(lat)
        shape = (len(col),len(row))
        def wrinkle():
            return sum(amp*noise(max(2,shape[0]//k),max(2,shape[1]//k),shape)
                       for k,amp in [(19,6.),(7,3.1),(3,1.95),(1,.86)])
        u = ((vx*RAD/vz+wrinkle())/size+1.5)/3
        v = (1.42-(vy*RAD/vz+wrinkle())/size)/2
        # Bilinear lookup with blank margins.
        scale = data.shape[0]//2
        x,y = (u*(3*scale-1.001)).clip(0,3*scale-1.001),(v*(2*scale-1.001)).clip(0,2*scale-1.001)
        a,b = x.astype(int),y.astype(int)
        sx,sy = (x-a)[...,None],(y-b)[...,None]
        puff = ((1-sx)*data[b,a]+sx*data[b,a+1])*(1-sy)+((1-sx)*data[b+1,a]+sx*data[b+1,a+1])*sy
        at = np.ix_(H-1-row,col%W)
        old = canvas[at]
        opacity = puff[:,:,2:3]*(vz>0)[...,None]
        old *= 1-opacity
        old[:,:,:2] += puff[:,:,:2]*opacity
        old[:,:,2:3] += opacity
        canvas[at] = old
    return canvas


if __name__ == "__main__":
    sky = np.vstack([bank(count,i) for i,count in enumerate([54,32,19])])
    Image.fromarray((sky.clip(0,1)*255).astype('uint8')).save('art/Cumulus.png')
