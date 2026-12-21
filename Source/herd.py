"""Build the editable dairy cow, its deformation skeleton and Godot mesh stream.
Blender --background --factory-startup --python-exit-code 1 -P Source/herd.py
Coordinates in metres. +X points towards the muzzle. The ground is at Z = 0.
"""
import bpy, os, struct, math, random
from mathutils import Vector as V, noise, Matrix
from math import sin, cos, pi, exp
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
random.seed(211)
rand=random.uniform
def rgb(h):
    return V([int(h[i:i+2],16)/255 for i in (0,2,4)])
def sat(x):return max(0,min(1,x))
def ease(x):
    t=sat(x)
    return t*t*(3-2*t)
def mix(a,b,t):return rgb(a).lerp(rgb(b),sat(t))
def fall(p,c,r):
    return exp(-sum(((x-y)/v)**2 for x,y,v in zip(p,c,r)))
def vert(x,y,z):return V((x,y,z))
X,Y,Z=vert(1,0,0),vert(0,1,0),vert(0,0,1)
def set_active(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
def modify(obj,kind,**kw):
    set_active(obj)
    m=obj.modifiers.new(kind,kind)
    for k,v in kw.items():setattr(m,k,v)
    bpy.ops.object.modifier_apply(modifier=m.name)
def geometry(name,vs,fs,sub=0):
    m=bpy.data.meshes.new(name)
    m.from_pydata(vs,[],fs);m.update()
    obj=bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(obj)
    if sub:modify(obj,'SUBSURF',levels=sub)
    return obj
def rings(name,rows,sub=1,closed=False,caps=True):
    n=len(rows[0])
    fs=[]
    for i in range(len(rows) if closed else len(rows)-1):
        a=i*n;b=((i+1)%len(rows))*n
        for j in range(n):
            k=(j+1)%n
            fs.append((a+j,a+k,b+k,b+j))
    vs=[v for row in rows for v in row]
    if not closed and caps:fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
    return geometry(name,vs,fs,sub)
def loft(rows,axis=0,sub=2,n=16):
    a,b=[(Y,Z),(Z,X),(X,Y)][axis]
    return rings('Sculpt',[[vert(x,y,z)+a*(r*cos(2*pi*j/n))+b*(s*sin(2*pi*j/n)) for j in range(n)] for x,y,z,r,s in rows],sub)
def egg(p,s,rot=(0,0,0),n=16):
    from mathutils import Euler
    mat=Euler(rot).to_matrix()
    rows=[]
    for j in range(n//2+1):
        t=pi*(j+.015)/(n//2+.03)-pi*.5
        rows.append([V(p)+mat@vert(s[0]*cos(t)*cos(i*2*pi/n),s[1]*cos(t)*sin(i*2*pi/n),s[2]*sin(t)) for i in range(n)])
    return rings('Sculpt',rows,0)
def tube(pts,radii,n=8,sub=1,closed=False):
    rows=[]
    pts=list(map(V,pts));u=None
    for i,p in enumerate(pts):
        prev=pts[i-1] if i or closed else pts[0]
        nex=pts[(i+1)%len(pts)] if closed or i+1<len(pts) else pts[-1]
        t=(nex-prev).normalized()
        if u is None:u=t.orthogonal()
        u=(u-t*u.dot(t)).normalized();v=t.cross(u)
        r=radii[i] if isinstance(radii,list) else radii
        rows.append([p+(u*cos(j*2*pi/n)+v*sin(j*2*pi/n))*r for j in range(n)])
    return rings('Line',rows,sub,closed)
def merge(objects):
    set_active(objects[0])
    for obj in objects:obj.select_set(True)
    bpy.ops.object.join()
    return bpy.context.object
def union(obs,voxel,iters):
    o=merge(obs);o.data.remesh_voxel_size=voxel
    bpy.ops.object.voxel_remesh()
    modify(o,'SMOOTH',factor=.82,iterations=iters)
    return o

bones=[]
def joint(name,parent,p):
    bones.append((name,parent,V(p)))
joint('Barrel',None,(0,0,1.03))
joint('Ribs','Barrel',(-.08,0,1.06))
joint('Neck','Barrel',(.62,0,1.17))
joint('Head','Neck',(1.065,0,1.345))
joint('Jaw','Head',(1.172,0,1.246))
joint('Bell','Neck',(.989,0,.953))
joint('Tail','Barrel',(-.888,0,1.414))
joint('Switch','Tail',(-1.014,0,.859))
sides=[(-1,'R'),(1,'L')]
for s,side in sides:
    joint('Ear'+side,'Head',(1.116,.153*s,1.478))
    joint('Eye'+side,'Head',(1.317,.169*s,1.385))
    for back,x in [(False,.557),(True,-.704)]:
        name=('Hind' if back else 'Fore')+side
        joint(name,'Barrel',(x,.229*s,.945))
        joint(name+'Shin',name,(x+(-.067 if back else .015),.229*s,.493))
        joint(name+'Foot',name+'Shin',(x-.019,.229*s,.154))
ids={n:i for i,(n,par,p) in enumerate(bones)}
def skin(p):
    x,y,z=p
    if x>.625 and z>.81:
        t=ease((x-.625)/.36)
        a=ease((x-1.009)/.195)
        return {'Barrel':1-t,'Neck':t*(1-a),'Head':a}
    if abs(x)>.245 and z<1.125:
        leg=('Fore' if x>0 else 'Hind')+('L' if y>0 else 'R')
        t=ease((1.12-z)/.42)*ease((abs(x)-.245)/.25)
        k=ease((.615-z)/.237)
        a=ease((.224-z)/.119)
        return {'Barrel':1-t,leg:t*(1-k),leg+'Shin':t*k*(1-a),leg+'Foot':t*a}
    r=ease((.58-abs(x+.05))/.42)*ease((z-.52)/.21)
    return {'Barrel':1-r,'Ribs':r}
def tail_skin(p):
    t=ease((1.07-p.z)/.37)
    return {'Tail':1-t,'Switch':t}
def preview(p):
    x,y,z=p
    r=noise.noise_vector(p*3.1)[0]*.086+noise.noise_vector(p*9)[1]*.038
    d=min(((x+.64)**2+(.84*(z-1.20))**2)**.5-.39,((x-.395)**2+(z-1.37)**2)**.5-.375,((x-.01)**2+(z-.88)**2)**.5-.115,.77-x)
    if x>1.09:d=.061+.012*sin(x*37)-abs(y)
    if z<.63:d=.66-z
    return mix('fff1d9','a04e2d',ease(.5-(d+r)*38))
# 0 hide, 1 leather, 2 brass, 3 eyes, 4 muzzle, 5 matte, 6 catchlight, 7 forelock, 8 horn, 9 mane, 10 ear
pieces=[]
def finish(o,name,color,bone='Barrel',mode=5):
    o.name=name
    # Simplify the planar areas before painting and binding, retaining the silhouette.
    if len(o.data.vertices)>300 and name!='Velvet muzzle':
        modify(o,'DECIMATE',ratio=(.49 if name in ("Cheeks and blaze","Continuous hide") else .32) if len(o.data.vertices)>1200 else .532)
    mesh=o.data
    pigment=mesh.color_attributes.new(name='Gouache',type='BYTE_COLOR',domain='POINT')
    render=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='POINT')
    attr=mesh.attributes.new(name='Surface',type='INT',domain='POINT')
    groups={}
    for v in mesh.vertices:
        p=v.co;i=v.index
        c=rgb(color) if isinstance(color,str) else color(p)
        painted=c if mode!=0 else V([a*b for a,b in zip(c,preview(p))])
        pigment.data[i].color_srgb=(*painted,1)
        render.data[i].color_srgb=(*c,1)
        attr.data[i].value=mode
        w=bone(p) if callable(bone) else {bone:1}
        for nm,k in w.items():
            if k<.0001:continue
            q=round(k*255)
            if q:groups.setdefault((nm,q),[]).append(i)
    for (nm,q),indices in groups.items():
        group=o.vertex_groups.get(nm) or o.vertex_groups.new(name=nm)
        group.add(indices,q/255,'REPLACE')
    for f in mesh.polygons:f.use_smooth=True
    mesh.color_attributes.active_color_index=0
    pieces.append(o)
    return o

# The entire torso, brisket, withers, hips, knees and hocks are a single deforming skin.
body=[loft([(-.954,0,1.18,.04,.14),(-.898,0,1.17,.26,.331),(-.75,0,1.144,.36,.406),
    (-.607,0,1.098,.382,.437),(-.48,0,1.037,.357,.452),(-.265,0,1.01,.438,.483),
    (.015,0,1.016,.456,.485),(.247,0,1.045,.42,.441),(.408,0,1.076,.366,.441),
    (.54,0,1.088,.342,.467),(.674,0,1.104,.318,.416),(.773,0,1.111,.263,.338),
    (.91,0,1.196,.203,.282),(1.054,0,1.284,.177,.243),(1.16,0,1.335,.131,.156)],n=24)]
body.append(loft([(.613,0,.765,.107,.093),(.718,0,.827,.099,.164),(.802,0,.903,.078,.173),
                  (.95,0,1.034,.056,.165),(1.12,0,1.18,.054,.116)]))
for s,side in sides:
    y=.229*s
    body.append(loft([(-.701,y,.058,.064,.054),(-.706,y,.124,.059,.061),(-.741,y,.178,.072,.064),
        (-.74,y,.231,.057,.054),(-.749,y,.359,.055,.051),(-.786,y,.47,.071,.071),
        (-.79,y,.52,.085,.068),(-.754,y,.564,.093,.079),(-.671,y,.684,.145,.103),
        (-.641,y,.776,.19,.138),(-.65,y*.94,.884,.226,.161),(-.702,y*.95,1.103,.236,.175),
        (-.699,y*.95,1.326,.192,.153),(-.626,y*1.03,1.426,.133,.103),(-.603,y,1.487,.061,.058)],2))
    body.append(loft([(.569,y,.064,.064,.059),(.551,y,.137,.062,.055),(.536,y,.187,.069,.063),
        (.539,y,.232,.051,.047),(.554,y,.38,.052,.046),(.56,y,.448,.057,.051),
        (.577,y,.49,.074,.065),(.581,y,.539,.075,.063),(.558,y,.594,.077,.066),
        (.54,y,.714,.126,.095),(.518,y,.819,.153,.121),(.535,y*.96,.94,.17,.142),
        (.57,y*.88,1.142,.206,.174),(.512,y*.85,1.324,.163,.139),(.452,y*.7,1.491,.096,.075)],2))
# Broad ilia, a defined shoulder blade and narrower lumbar region.
for sign,_ in sides:
    body.extend([egg((-.556,.281*sign,1.321),(.156,.084,.145),(.12*sign,-.25,0),20),
                 egg((.569,.26*sign,1.077),(.142,.086,.248),(0,.28,.036*sign),20)])
torso=union(body,.015,9)
for v in torso.data.vertices:
    x,y,z=v.co
    sign=1 if y>=0 else -1
    q=vert(x,abs(y),z)
    # The flank hollows in front of the pelvis. Ribs turn towards the sternum.
    v.co.y*=1-.114*ease((z-.645)/.355)*ease((.84-abs(x))/.312)
    v.co.y+=sign*(.016*fall(q,(-.553,.344,1.339),(.104,.111,.092))
        -.008*fall(q,(-.371,.362,1.217),(.143,.155,.197))
        +.035*fall(q,(.586,.299,1.022),(.129,.143,.22))
        -.029*fall(q,(.354,.356,1.096),(.067,.13,.176))
        +.007*sin(49*(x+.19*(z-1.12)))*fall(q,(.021,.392,1.129),(.304,.162,.237)))
    v.co.z+=.038*fall(q,(.483,.03,1.52),(.137,.142,.123))+.026*fall(q,(-.592,.136,1.47),(.152,.18,.14))
    v.co.z+=.084*fall(q,(.19,.028,.557),(.45,.311,.195))+.04*fall(q,(.521,.128,.675),(.29,.27,.177))
    v.co.z-=.029*fall(q,(-.275,.13,1.5),(.241,.34,.124))
    v.co.z-=.02*fall(q,(.742,.03,.779),(.09,.065,.153))
    # Tendon relief, fetlocks and hocks.
    below=ease((.825-z)/.28)
    if below>0 and abs(x)>.39:
        v.co.y-=sign*(abs(y)-.229)*.12*below
        if x<0:v.co.x-=.032*fall(q,(-.834,.228,.51),(.089,.143,.091))
        else:v.co.x+=.016*fall(q,(.631,.228,.515),(.057,.132,.063))
torso.data.update()
def hide(p):
    x,y,z=p;y=abs(y)
    q=vert(x,y,z)
    shadow=1-.19*fall(q,(-.512,.15,.65),(.32,.21,.19))-.165*fall(q,(.851,.199,1.161),(.077,.18,.4))
    shadow-=.067*fall(q,(-.424,.34,1.2),(.122,.13,.235))+.12*fall(q,(.356,.34,.998),(.115,.184,.236))
    shadow-=.10*fall(q,(.744,.22,1.03),(.083,.134,.22))
    shadow-=.039*fall(q,(-.36,.312,1.2),(.1,.12,.137))+.083*fall(q,(.603,.319,.861),(.21,.122,.064))
    shadow*=.82+.18*ease(z/.46)
    return mix('b9a49e','fffdf7',sat((z-.15)/1.245+.32*y))*(shadow*(.988+.035*noise.noise_vector(p*5)[1]))
finish(torso,'Continuous hide',hide,skin,0)
# Fitted horn-coloured hoof walls, soles, coronary bands and dewclaws.
for s,side in sides:
    for back,x in [(True,-.703),(False,.567)]:
        foot=('Hind' if back else 'Fore')+side+'Foot'
        for sign in [-1,1]:
            y=.229*s+.036*sign
            hoof=loft([(x+.04,y,.003,.096,.03),(x+.04,y,.006,.104,.036),(x+.031,y,.022,.112,.039),
                      (x+.012,y,.071,.093,.039),(x-.002,y,.106,.074,.036),(x-.008,y,.118,.071,.031)],
                      2,1,12)
            for v in hoof.data.vertices:
                v.co.x=x+(v.co.x-x)*.83
                v.co.y=y+(v.co.y-y)*.88
                v.co.z*=.91
            hoof.data.update()
            finish(hoof,'Cloven hoof',lambda p:mix('322425','897062',p.z*7.6),foot,8)
            finish(egg((x-.085,y,.151),(.019,.017,.032),(0,.37,0),12),'Dewclaw','644339',foot)
# Sculpt the udder as a blended form with a shallow median groove.
forms=[egg((-.539,0,.645),(.296,.208,.216),n=26)]
for s,side in sides:
    forms.append(egg((-.524,s*.096,.596),(.196,.126,.154),n=18))
    for dx in [-.079,.079]:
        a=-.518+dx
        forms.append(loft([(a,s*.106,.359,.011,.011),(a,s*.106,.363,.022,.023),(a,s*.106,.407,.026,.024),
                         (a,s*.1,.455,.033,.031),(a,s*.1,.504,.046,.038)],2,2,12))
mammary=union(forms,.007,5)
for v in mammary.data.vertices:
    x,y,z=v.co
    v.co.z+=.018*exp(-(y/.031)**2)*ease((.603-z)/.126)
    v.co.x+=.038*ease((x+.591)/.275)
mammary.data.update()
def blush(p):
    x,y,z=p
    c=mix('c17160','f7b39a',ease((z-.349)/.148))
    return c*(1-.18*ease((z-.505)/.156)-.095*exp(-(y/.04)**2))
finish(mammary,'Udder',blush,'Barrel',4)
# Skull with a long nasal bridge, distinct cheek muscles and a broad poll.
skull=[loft([(.985,0,1.35,.073,.119),(1.06,0,1.353,.147,.19),(1.131,0,1.365,.19,.241),
           (1.233,0,1.367,.207,.241),(1.298,0,1.342,.192,.214),(1.354,0,1.309,.162,.18),
           (1.421,0,1.238,.126,.149),(1.478,0,1.191,.137,.134),(1.543,0,1.163,.117,.099)],n=24)]
for s,side in sides:
    skull+=[egg((1.212,.117*s,1.272),(.127,.077,.126),(0,.18,0),22),
            egg((1.276,.138*s,1.412),(.098,.068,.067),(0,-.18,-s*.34),20)]
head=union(skull,.0075,7)
for v in head.data.vertices:
    x,y,z=v.co
    q=vert(x,abs(y),z)
    v.co.y+=(1 if y>0 else -1)*(.014*fall(q,(1.226,.172,1.268),(.08,.062,.064))-.016*fall(q,(1.357,.143,1.316),(.045,.077,.043)))
    v.co.z+=.014*fall(q,(1.303,.146,1.442),(.071,.05,.041))
head.data.update()
def cheek(p):
    x,y,z=p;q=vert(x,abs(y),z)
    value=.99-.37*fall(q,(1.314,.184,1.387),(.085,.066,.062))-.21*fall(q,(1.138,.18,1.485),(.122,.061,.061))
    value-=.25*fall(q,(1.267,.032,1.552),(.117,.105,.044))+.18*fall(q,(1.527,.13,1.165),(.05,.048,.106))
    return mix('cfac98','fff8ec',(z-1.085)*2.6)*value
finish(head,'Cheeks and blaze',cheek,'Head',0)
finish(loft([(1.102,0,1.196,.096,.084),(1.208,0,1.17,.149,.084),(1.329,0,1.126,.127,.093),
             (1.416,0,1.064,.108,.066),(1.51,0,1.035,.128,.064),(1.572,0,1.054,.107,.047)],sub=2),
       'Jaw',lambda p:mix('ebba9c','a76654',ease((p.x-1.385)/.17)),'Jaw')
finish(egg((1.526,0,1.075),(.113,.137,.042),(0,-.062,0),24),'Lower lip','ab6255','Jaw',4)
# Indent both nostril seats and tint their rolled edges. Flecks on the muzzle are local.
snout=loft([(1.405,0,1.167,.093,.078),(1.462,0,1.156,.148,.094),(1.516,0,1.147,.177,.099),
            (1.582,0,1.15,.173,.102),(1.642,0,1.157,.131,.094),(1.665,0,1.162,.079,.069),(1.668,0,1.156,.032,.034)],sub=3,n=20)
for v in snout.data.vertices:
    x,y,z=v.co
    q=vert(x,abs(y),z)
    dy=(abs(y)-.092)/.033
    dz=(z-1.182-.156*(abs(y)-.092))/.019
    depression=ease((x-1.567)/.035)*ease(1.4-dy*dy-dz*dz)
    v.co.x-=.026*depression+.005*fall(q,(1.664,0,1.12),(.022,.008,.048))
    v.co.z+=.004*cos(y*28)
snout.data.update()
def velvet(p):
    x,y,z=p;q=vert(x,abs(y),z)
    shade=mix('ae5653','ffc1a5',ease((z-1.043)/.209))*(1-.21*fall(q,(1.636,.098,1.184),(.035,.047,.031)))
    dy=(abs(y)-.092)/.032
    dz=(z-1.179-.156*(abs(y)-.092))/.018
    return shade.lerp(rgb('41202a'),ease((x-1.567)/.026)*ease(1.36-dy*dy-dz*dz))
finish(snout,'Velvet muzzle',velvet,'Head',4)
rng=random.Random(895)
for sign,_ in sides:
    for j in range(19):
        q=vert(1.82,rng.uniform(.091,.161)*sign,rng.uniform(1.092,1.155))
        ok,pt,norm,_=snout.ray_cast(q,-X)
        if not ok:continue
        d=vert(.45,sign*.69,rng.uniform(-.94,.21))*rng.uniform(.014,.036)
        finish(tube([pt-norm*.001,pt+d*.61,pt+d-Z*.004],[.00092,.00056,.0001],5,0),'Whisker','dcaf90','Head')

for s,side in sides:
    finish(tube([(1.411,.105*s,1.119),(1.441,.126*s,1.093),(1.511,.144*s,1.082),
            (1.581,.124*s,1.068),(1.622,.087*s,1.069),(1.639,0,1.077)],[.001,.005,.005,.006,.005,.004]),'Mouth line','613534','Head')
    ridge=[]
    for k in range(13):
        a=-.19+k*.292
        u=.092+.039*cos(a)
        h=1.179+.156*(u-.092)+.023*sin(a)
        ok,pos,normal,_=snout.ray_cast(vert(1.82,u*s,h),-X)
        ridge.append(pos)
    finish(tube(ridge,[.001+.006*sin(k*pi/12) for k in range(13)],8,1),'Nasal rim','ed9381','Head',4)
    for j in range(14):
        u=rand(.012,.124);v=rand(1.112,1.155)
        ok,pos,normal,_=snout.ray_cast(vert(1.82,u*s,v),-X)
        if ok:
            r=rand(.0013,.0036)
            finish(egg(pos,(r,r,r),n=6),'Freckle',random.choice(['b16059','c87768','efaa8e']),'Head',4)
    # An almond-shaped lid built in the tangent plane of each eye.
    eye='Eye'+side
    anchor=vert(1.317,s*.169,1.385)
    outward=vert(.494,s*.869,0);tangent=vert(.869,-s*.494,0)
    def E(u,h,d):
        return anchor+tangent*u+Z*(h-.126*u)+outward*d
    # The orbital mound supports both lids, even in a grazing-angle view.
    finish(egg(E(-.003,.001,-.012),(.081,.034,.061),(0,.097,-s*.517),26),
           'Orbit',lambda p:cheek(p)*1.11,'Head',0)
    def lens(name,dx,z,d,r,col,mode=3):
        finish(egg(E(dx,z,d-.006),r,(0,.097,-s*.517),22),name,col,eye,mode)
    lens('Limbic ring',0,0,.013,(.057,.027,.041),'291c1c')
    lens('Iris',.004,-.001,.024,(.044,.021,.034),lambda p:mix('a55d27','3a211b',(p.z-1.352)/.054))
    lens('Pupil',.006,.003,.031,(.033,.018,.019),'17131e')
    lens('Cloud glint',.018,.015,.046,(.007,.005,.007),'fff6df',6)
    lens('Eye sparkle',-.013,.009,.046,(.003,.002,.003),'a6d3d9',6)
    finish(tube([E(-.063,0,.003),E(-.044,.033,.031),E(-.014,.043,.033),E(.018,.043,.033),E(.048,.026,.024),E(.061,0,.003)],
                [.002,.009,.01,.009,.007,.001],10,2),'Upper lid','382322',eye)
    finish(tube([E(-.058,-.002,.004),E(-.038,-.031,.023),E(0,-.041,.024),E(.035,-.032,.024),E(.059,-.006,.008)],
                [.001,.005,.006,.005,.002],8,2),'Lower lid','845033',eye)
    for k in range(6):
        u=-.044+k*.011
        finish(tube([E(u,.031+.001*k,.025),E(u-.006,.044,.043),E(u-.018,.048+rand(.001,.008),.05)],
                    [.003,.002,.0002],6,1),'Lashes','342126',eye)
    finish(tube([E(-.07,.045,-.012),E(-.036,.063,.014),E(.003,.068,.01),E(.042,.056,-.006)],
               [.001,.011,.009,.001],9,2),'Brow','d59458','Head',9)
    # Horn growth rings, asymmetric tips and taper.
    horn=[(1.112,s*.125,1.521,.059,.063),(1.108,s*.165,1.555,.052,.054),
          (1.103,s*.212,1.586,.042,.04),(1.11,s*.251,1.62,.03,.031),
          (1.14,s*.28,1.666,.02,.022),(1.176,s*.296,1.706,.009,.012),(1.196,s*.297,1.731,.001,.002)]
    finish(tube([q[:3] for q in horn],[q[3]*.88 for q in horn],14,2),'Horn',lambda p:mix('785038','ffedc6',ease((p.z-1.521)/.101))*(1-.26*ease((p.z-1.673)/.057)),'Head',8)
    for k in range(4):
        t=k*.007
        finish(tube([(1.11+(.052-t*.31)*cos(j*pi/10),s*(.169+t+(.05-t*.29)*sin(j*pi/10)),1.553+t) for j in range(20)],
                   .003,6,1,True),'Horn rings','d0a16b','Head',8)
    # Cupped ears with rolled margins and a golden ear tag.
    ear='Ear'+side
    def earshape(t,v,inner):
        broad=sin(pi*(t*.94+.027))**.73
        return vert(1.119-.067*t+.041*broad*(v*v)+.016*broad+(.005 if inner else 0),s*(.134+t*.251),
              1.477+.087*t-.106*t*t+.072*v*broad-.033*t**4)
    for inner in (False,True):
        rows=[]
        for k in range(13):
            t=k/12 if not inner else .121+.78*k/12
            width=.725 if inner else 1
            row=[]
            for j in range(16):
                theta=j*2*pi/16
                row.append(earshape(t,width*sin(theta),inner)+X*(.005 if inner else .019)*(cos(theta)-1))
            rows.append(row)
        if s>0:rows.reverse()
        finish(rings('Pinna',rows,1),'Inner ear' if inner else 'Ear',lambda p:mix('a35242','f4aa87',ease((abs(p.y)-.177)/.18)) if inner else rgb('fff8ea'),ear,5 if inner else 10)
    for i in range(4):
        t=.18+.045*i
        finish(tube([earshape(t,-.46,True),earshape(t+.12,-.25,True)+X*.013,earshape(t+.30,-.31,True)+X*.008],
                     [.002,.005,.0004],6,1),'Ear wisps','f6cca2',ear,7)
    for j in range(13):
        t=.18+j*.048+rng.uniform(-.014,.014)
        q=earshape(t,.74,True)
        finish(tube([q,q+vert(.009,.008*s,-.009),q+vert(.015,.022*s,rng.uniform(-.026,-.012))],[.002,.0014,.0001],5,0),'Ear fringe','d69464',ear,7)
    if s<0:
        center=earshape(.65,-.59,False)
        finish(egg(center+X*.012,(.014,.014,.014),n=12),'Tag pin','eba838',ear,2)
        pts=[(-.011,0),(.011,0),(.012,-.026),(.043,-.047),(.041,-.095),(-.041,-.095),(-.043,-.047),(-.012,-.026)]
        plate=[center+vert(.007+ofs,b,a) for ofs in (-.004,.004) for b,a in pts]
        tag=geometry('Ear tag',plate,[tuple(range(8)),tuple(reversed(range(8,16)))]+[(i,i+8,8+(i+1)%8,(i+1)%8) for i in range(8)])
        modify(tag,'BEVEL',width=.0023,segments=2)
        finish(tag,'Ear tag','f8b235',ear)
        finish(egg(center+vert(.013,0,-.031),(.003,.006,.006),n=10),'Rivet','654328',ear,2)
        # The number is set by each cow's material.
        finish(geometry('Mark',[center+vert(.012,b,a) for b,a in [(-.033,-.087),(.033,-.087),(.033,-.047),(-.033,-.047)]],[(0,1,2,3)]),'Number','ffba38',ear,11)
# Twisting strands vary in length so the fringe has a broken edge.
for j in range(18):
    side=(j-8.5)/8.5
    y=side*.114;length=(1-side*side)*rand(.082,.139)+.034
    tip=vert(1.34+.031*(1-side*side),y*.73+.018,1.54-length*.61)
    start=vert(1.129,y*.79,1.547)
    pts=[start,vert(1.171,y,1.625-.043*abs(side)),vert(1.264,y-.023,1.634-.041*abs(side)+.012*sin(j*3)),
         vert(1.334,y-.032+.018*sin(j*2.03),1.591-.048*abs(side)),tip,tip+vert(-.014,.022,-.018)]
    r=rand(.008,.017)
    finish(tube(pts,[r*.47,r,r*1.3,r,.006,.0006],8,2),'Forelock',random.choice(['f2ce91','fbe2b2','f9e6c2','ffe9c5','d9a96b']),'Head',7)

# Fine light curls over the main forelock.
for j in range(29):
    d=rand(-.098,.098)
    mid=vert(1.264,d-.015,1.635-.036*abs(d/.1))
    tip=vert(1.363,d*.8+.016,rand(1.431,1.529))
    finish(tube([mid-X*.079-Z*.036,mid,mid+vert(.072,-.032,-.036),tip+vert(.022,-.031,.012),tip],
           [.002,.006,.004,.002,.0003],6,2),'Wisps',random.choice(['cf9a67','ffefce','f5d39b']),'Head',7)
# The switch lags a little behind the root of the tail.
finish(tube([(-.78,0,1.47),(-.89,0,1.436),(-.965,0,1.356),(-.996,0,1.196),
             (-1.012,.015,.918),(-1.026,.011,.671),(-1.04,0,.53)],
            [.073,.063,.046,.036,.03,.021,.024],12,2),'Tail', 'fff4df',tail_skin,0)
for i in range(15):
    angle=i*2*pi/15;v=vert(cos(angle),sin(angle),0)
    end=rand(.272,.437)
    finish(tube([vert(-1.033,.011,.668),vert(-1.039,0,.573)+v*.018,vert(-1.052,0,.459)+v*.042,
            vert(-1.063,.024,end+.047)+v*.033,vert(-1.023,.044,end)+v*.05],
           [.006,.024,.029,.018,.001]),'Switch',random.choice(['deab69','eccf9d','f6dca6']),'Switch',9)
def band(t,dx=0,r=0):
    return vert(.915-.102*sin(t)+dx,(.243+r-.015*sin(t))*cos(t),1.19+(.328+r)*sin(t)+dx*.37)
angles=[2*pi*k/48 for k in range(48)]
rows=[[band(t,dx,r) for dx,r in [(-.052,0),(-.052,.009),(-.047,.014),(.047,.014),(.052,.009),(.052,0),(.047,-.005),(-.047,-.005)]] for t in angles]
finish(rings('Leather',rows,1,True),'Leather collar','fffaed','Neck',1)
for dx in (-.041,.041):
    finish(tube([band(t,dx,.014) for t in angles],.0027,6,1,True),'Welt','efb674','Neck')
for s,side in sides:
    for t in [-.81,-.32,.18,.66]:
        m=t if s>0 else pi-t
        finish(egg(band(m,0,.015),(.014,.011,.012),n=12),'Brass studs','f0b445','Neck',2)
    finish(tube([band(a if s>0 else pi-a,x,.019) for a,x in [(-.13,-.06),(-.17,-.06),(-.17,.055),(-.13,.06),(.10,.06),(.12,.06),(.12,-.06),(.09,-.06)]],.0065,8,2,True),'Buckle','d99542','Neck',2)
finish(tube([(1.015,.028,.887),(1.015,0,.826),(1.015,-.028,.887)],[.018,.022,.018],10,1),'Keeper','ffecd8','Neck',1)
finish(tube([(1.013+.039*cos(t),0,.844+.048*sin(t)) for t in angles],.009,8,0,True),'Bell ring','cb8643','Bell',2)
finish(loft([(1.023,0,h,r,r*.85) for h,r in [(.716,.083),(.72,.088),(.727,.089),(.751,.07),(.797,.063),(.82,.045),(.825,.025),(.826,.021)]],2,2,22),'Cowbell',lambda p:mix('99501b','ffc55a',(p.z-.713)/.083),'Bell',2)
for z,r in [(.723,.086),(.757,.069),(.764,.068)]:
    finish(tube([(1.023+r*cos(t),.85*r*sin(t),z) for t in angles],.0037,6,0,True),'Bell rim','ffd77d','Bell',2)
finish(egg((1.023,0,.706),(.021,.025,.031)),'Clapper','914929','Bell',2)

# Extend the nasal bridge and narrow the muzzle together with lip, whiskers and nostrils.
# The head stays hinged at the poll and the eye and ear pivots remain in place.
for obj in pieces:
    for v in obj.data.vertices:
        x,y,z=v.co
        if x>1.323:
            t=ease((x-1.323)/.215)
            v.co.x+=.033*t
            v.co.z-=.044*t
            v.co.y*=1.-.135*t
        if 'Forelock' in obj.name or 'Wisps' in obj.name:
            v.co.z-=.019*ease((z-1.509)/.116)
    obj.data.update()
cow=merge(pieces)
cow.name='Hazel | dairy herd'
m=cow.data
m.name='Dairy cow'
m.color_attributes.active_color_index=m.color_attributes.find('Gouache')
mat=bpy.data.materials.new('Chestnut and cream | gouache')
mat.use_nodes=True
nodes=mat.node_tree.nodes
attr=nodes.new('ShaderNodeVertexColor');attr.layer_name='Gouache';attr.location=(-350,320)
mat.node_tree.links.new(attr.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
m.materials.append(mat)
m.calc_loop_triangles()
def xyz(p):return (p.x,p.z,p.y)
print('COW',len(m.vertices),len(m.loop_triangles),len(bones),flush=True)
with open(root+'/Source/Heifer.bin','wb') as fp:
    def put(fmt,*values):fp.write(struct.pack('<'+fmt,*values))
    put('i',len(bones))
    for nm,parent,p in bones:
        put('B',len(nm));fp.write(nm.encode('ascii'))
        put('i3f',ids.get(parent,-1),*xyz(p))
    put('ii',len(m.vertices),len(m.loop_triangles))
    paint=m.color_attributes['Pigment'].data
    surface=m.attributes['Surface'].data
    for v in m.vertices:
        c=paint[v.index].color_srgb
        influences=[(ids[cow.vertex_groups[g.group].name],g.weight) for g in v.groups if g.weight>0]
        influences.sort(key=lambda pair:-pair[1])
        assert 0<len(influences)<=4
        total=sum(w for i,w in influences)
        influences.extend([(0,0)]*(4-len(influences)))
        put('6f4B4B4f',*xyz(v.co),*xyz(v.normal),*[round(sat(k)*255) for k in c[:3]],surface[v.index].value,
            *[i for i,w in influences],*[w/total for i,w in influences])
    for face in m.loop_triangles:put('3i',*face.vertices)
rig=bpy.data.armatures.new('Dairy skeleton')
arm=bpy.data.objects.new('Hazel | rig',rig)
bpy.context.collection.objects.link(arm)
set_active(arm)
bpy.ops.object.mode_set(mode='EDIT')
for nm,parent,p in bones:
    b=rig.edit_bones.new(nm);b.head=p
    child=next((q for key,par,q in bones if par==nm and (key.endswith(('Shin','Foot')) or key in ['Switch','Head'])),None)
    b.tail=child if child is not None else p+X*.107
    if parent:b.parent=rig.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
cow.parent=arm
cow.modifiers.new('Skin','ARMATURE').object=arm
arm.hide_set(True)
set_active(cow)
cow.select_set(False)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        a=area.spaces.active;a.overlay.show_overlays=False;a.shading.color_type='VERTEX'
        rv=a.region_3d;rv.view_location=vert(.21,0,.875);rv.view_distance=3.52
        rv.view_rotation=vert(-.54,1,-.183).to_track_quat('-Z','Y')
bpy.ops.wm.save_as_mainfile(filepath=root+'/Source/Heifer.blend')
