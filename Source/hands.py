"""Build the right hand and right boot of the milker, a girl in her teens: slim fingers, smooth skin; the game mirrors them for the left ones.
Both float without a body: the wrist and the shin melt into the air, COLOR.a says how solid they are.
Blobs are fused into a sculpt and wrapped in quads. The hand is bound to a palm and fifteen finger bones.
Soft folds at the joints, lines of the palm and beds of the nails are carved on a dense copy and baked to art/Hand.png and art/HandRelief.png.
Blender --background --factory-startup --python-exit-code 1 -P Source/hands.py
Metres. The palm faces -Z, the fingers point along +Y. The hand is modelled at rest, the way it hangs in the air:
the index finger almost straight, the others a little more bent one after another, the thumb beside the palm.
The boot stands on Z=0 with the ankle over the origin and the toes along +Y.
"""
import bpy, bmesh, os, sys
import numpy as np
from math import sin, cos, pi, radians
from mathutils import Vector as V, Matrix, noise
from mathutils.bvhtree import BVHTree
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
CM=.01
def ease(x):
    t=max(0,min(1,x));return t*t*(3-2*t)
def rgb(h):return V([int(h[i:i+2],16)/255 for i in (0,2,4)])
def pick(o):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
    return o
def mesh(name,vs,fs):
    m=bpy.data.meshes.new(name);m.from_pydata([V(v) for v in vs],[],fs);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    return o
def rings(name,rows,capped=True):
    n=len(rows[0]);fs=[((i*n+j),(i*n+(j+1)%n),((i+1)*n+(j+1)%n),((i+1)*n+j)) for i in range(len(rows)-1) for j in range(n)]
    if capped:
        a=list(range(n));b=[len(rows)*n-n+k for k in a]
        for ring in (a[::-1],b):fs+=[(ring[k],ring[k+1],ring[n-k-2],ring[n-k-1]) for k in range(n//2-1)]
    return mesh(name,[p for r in rows for p in r],fs)
def blob(p,r,turn=Matrix.Identity(3),n=14):
    # An ellipsoid in centimetres.
    rows=[]
    for i in range(n//2+1):
        t=pi*(i+.02)/(n//2+.04)-pi/2
        rows.append([(V(p)+turn@V((r[0]*cos(t)*cos(2*pi*j/n),r[1]*cos(t)*sin(2*pi*j/n),r[2]*sin(t))))*CM for j in range(n)])
    return rings('Blob',rows)
def chain(pts,radii,flat=1.):
    radii=[1.07*x for x in radii]
    out=[]
    for a,b,ra,rb in zip(pts,pts[1:],radii,radii[1:]):
        n=max(2,int((b-a).length/.28));turn=(b-a).to_track_quat('Y','Z').to_matrix()
        for k in range(n+1):
            t=k/n;r=ra+(rb-ra)*t;out.append(blob(a.lerp(b,t),(r,r,r*flat),turn))
    return out
# Joints in centimetres, the crease of the wrist is Y=0 and the hand is 17 long: knuckle, lengths of the segments, radii at the
# joints, the angle of every segment below the plane of the palm, and how far the finger spreads.
FINGERS=[('Index',(-2.45,8.0,.10),(3.9,2.3,2.0),(.82,.72,.64,.50),(7,21,29),-8),('Middle',(-.74,8.35,.26),(4.3,2.65,2.1),(.83,.73,.65,.51),(12,32,43),-2),
    ('Ring',(.94,8.0,.14),(3.95,2.5,2.05),(.79,.69,.62,.49),(18,42,55),5),('Little',(2.42,7.2,-.14),(3.1,1.8,1.8),(.68,.59,.53,.43),(22,47,60),13)]
THUMB=[V((-1.35,1.6,-.85)),V((-3.25,4.15,-1.85)),V((-4.20,6.60,-2.55)),V((-4.55,8.75,-3.10))]
THUMB_R=(.95,.86,.74,.52)
bones=[('Palm',None,V((0,0,0)),V((0,6,0)))]
SOLID,GONE=-2.6,-8.2 # the wrist is whole above the first height and gone at the second, as in limb() of shaders/skin.gdshaderinc
blobs=[];nails=[];digits=[]
for name,base,lengths,radii,angles,spread in FINGERS:
    aim=lambda a:V((sin(radians(spread))*cos(radians(a)),cos(radians(spread))*cos(radians(a)),-sin(radians(a))))
    side=V((cos(radians(spread)),-sin(radians(spread)),0));pts=[V(base)]
    for l,a in zip(lengths,angles):pts.append(pts[-1]+aim(a)*l)
    blobs+=chain(pts,radii,.95)
    # Soft pads under the segments, and the bones of the hand towards the wrist.
    for k in range(3):
        d=(pts[k+1]-pts[k]).normalized();inward=d.cross(side).normalized();inward=inward if inward.z<0 else -inward
        blobs.append(blob(pts[k].lerp(pts[k+1],.52)+inward*.17*radii[k+1],(radii[k+1]*.94,lengths[k]*.36,radii[k+1]*.92),d.to_track_quat('Y','Z').to_matrix()))
        bones.append((name+str(k+1),name+str(k) if k else 'Palm',pts[k],pts[k+1]))
    blobs+=chain([V((base[0]*.52,1.3,.12)),pts[0]+V((0,-.5,-.12))],(1.05,.86),.8)
    nails.append((name+'3',pts[2],pts[3],-inward,radii[3]*1.06));digits.append((pts,radii,side))
# Webs between the fingers.
for a,b in zip(FINGERS,FINGERS[1:]):blobs.append(blob((V(a[1])+V(b[1]))/2+V((0,.45,-.30)),(.50,.85,.55)))
blobs+=chain(THUMB,THUMB_R,.94)
for k in range(3):bones.append(('Thumb%d'%(k+1),'Thumb%d'%k if k else 'Palm',THUMB[k],THUMB[k+1]))
d=(THUMB[3]-THUMB[2]).normalized();out=V((-.80,0,.60));out=(out-d*out.dot(d)).normalized()
blobs.append(blob(THUMB[2].lerp(THUMB[3],.55)-out*.10,(.62,.95,.60),d.to_track_quat('Y','Z').to_matrix()))
nails.append(('Thumb3',THUMB[2],THUMB[3],out,.60));digits.append((THUMB,THUMB_R,d.cross(out).normalized()))
# Middle of the palm, the row of the knuckles, the ball of the thumb, the edge of the palm, the skin to the index finger, the wrist.
blobs+=[blob((0,4.3,-.12),(2.75,4.2,1.02)),blob((-.05,6.9,-.08),(2.95,1.9,.92)),blob((-2.05,3.15,-1.0),(1.08,2.6,.90),Matrix.Rotation(.56,3,'Z')),
    blob((1.80,3.3,-.72),(1.05,2.9,.92)),blob((0,.7,-.16),(2.30,2.3,1.42)),blob((-1.35,1.5,-.70),(1.10,1.9,.98),Matrix.Rotation(.35,3,'Z')),blob((1.35,1.5,-.45),(1.05,2.1,.98))]
blobs+=chain([V((-2.75,4.3,-1.35)),V((-2.72,5.3,-1.02)),V((-2.55,6.4,-.55)),V((-2.42,7.3,-.25))],(.80,.62,.62,.70),1.)
ARM=[(2.0,2.2,1.22),(1.0,2.16,1.40),(0,2.10,1.50),(-1.0,2.03,1.53),(-2.5,2.05,1.58),(-4.5,2.18,1.74),(-7,2.40,1.98),(-10,2.70,2.3)]
blobs.append(rings('Blob',[[V((w*cos(2*pi*k/28),y,t*sin(2*pi*k/28)))*CM for k in range(28)] for y,w,t in ARM]))
def join(parts):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join()
    return parts[0]
def wrap(parts,name,voxel,faces):
    # Fuse the blobs, smooth the seams and lay quads on the result.
    o=join(parts);o.name=name
    o.data.remesh_voxel_size=voxel;bpy.ops.object.voxel_remesh()
    m=o.modifiers.new('s','SMOOTH');m.factor=.6;m.iterations=14;bpy.ops.object.modifier_apply(modifier='s')
    shape=BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get())
    bpy.ops.object.quadriflow_remesh(mode='FACES',target_faces=faces,use_mesh_symmetry=False,use_preserve_sharp=False,use_preserve_boundary=False)
    for v in o.data.vertices:v.co=shape.find_nearest(v.co)[0]
    assert all(len(f.vertices)==4 for f in o.data.polygons)
    # One closed skin without holes: nothing has grown together.
    assert len(o.data.polygons)<2*faces and len(o.data.vertices)-len(o.data.edges)+len(o.data.polygons)==2,name
    return o,shape
def cut(o,at,out):
    b=bmesh.new();b.from_mesh(o.data)
    bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=V(at),plane_no=V(out),clear_outer=True)
    b.to_mesh(o.data);b.free()
def solid(o,axis,whole,gone):
    for v,c in zip(o.data.vertices,o.data.color_attributes['Colour'].data):c.color=(*c.color[:3],ease((v.co[axis]/CM-gone)/(whole-gone)))
def slices(rims,out,colour,group=None):
    # Domes nested in the melting end, thinner and thinner, or one could look into the hollow model.
    parts=[]
    for i,rim in enumerate(rims):
        mid=sum(rim,V())/len(rim);rise=V(out)*.75*(rim[0]-mid).length
        rows=[[mid+(p-mid)*.98*cos(t)+rise*sin(t) for p in rim] for t in (0,.35,.7,1.05,1.35,1.56)]
        if (rim[1]-rim[0]).cross(rim[0]-mid).dot(V(out))<0:rows=rows[::-1]
        o=dress(rings('Slice',rows,False),colour,group);parts.append(o)
        for c in o.data.color_attributes['Colour'].data:c.color=(*c.color[:3],1-ease(i/len(rims)))
    return parts
def outward(o):
    pick(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
hand,sculpt=wrap(blobs,'Hand',.0011,2600)
dense=hand.copy();dense.data=hand.data.copy();bpy.context.collection.objects.link(dense)
rig=bpy.data.armatures.new('Hand rig');arm=bpy.data.objects.new('Rig',rig);bpy.context.collection.objects.link(arm)
pick(arm);bpy.ops.object.mode_set(mode='EDIT')
for name,parent,a,b in bones:
    e=rig.edit_bones.new(name);e.head=a*CM;e.tail=b*CM
    if parent:e.parent=rig.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
pick(hand);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
cut(hand,(0,GONE*CM,0),(0,-1,0))
assert all(v.groups for v in hand.data.vertices)
RAYS=[V((cos(k*2.39996)*(1-h*h)**.5,sin(k*2.39996)*(1-h*h)**.5,h)) for k in range(64) for h in [1-(2*k+1)/64]]
def light(p,n):
    # Ambient light between the fingers.
    lit=all_=0
    for d in RAYS:
        w=n.dot(d)
        if w>.05:
            all_+=w
            if not sculpt.ray_cast(p+n*.0015,d,.035)[0]:lit+=w
    return lit/all_
tips=[p[3]*CM for p,_,_ in digits];joints=[q*CM for p,_,_ in digits for q in p[1:3]]
def skin(v):
    # Even and fair, a little rosier at the finger tips, over the joints and in the palm.
    p,n=v.co,v.normal
    red=.9*max(ease(1.2-(p-t).length/.014) for t in tips)+.35*max(ease(1.3-(p-j).length/.012) for j in joints)+.35*ease((-n.z-.1)/.8)
    return rgb('f6cdb4').lerp(rgb('f0a793'),min(1,.62*red))*(.74+.26*light(p,n))
def dress(o,colour,group=None):
    a=o.data.color_attributes.new(name='Colour',type='FLOAT_COLOR',domain='POINT')
    for v in o.data.vertices:
        a.data[v.index].color=(*(colour(v) if callable(colour) else rgb(colour)),1)
        if group:(o.vertex_groups.get(group) or o.vertex_groups.new(name=group)).add([v.index],1,'REPLACE')
    for f in o.data.polygons:f.use_smooth=True
    return o
dress(hand,skin)
plates=[];N=7
bound=BVHTree.FromObject(hand,bpy.context.evaluated_depsgraph_get())
def follow(o):
    # Bind the points of a nail like the skin under them, or they part when a finger bends.
    for v in o.data.vertices:
        face=hand.data.polygons[bound.find_nearest(v.co)[2]]
        for i in face.vertices:
            for g in hand.data.vertices[i].groups:
                name=hand.vertex_groups[g.group].name
                (o.vertex_groups.get(name) or o.vertex_groups.new(name=name)).add([v.index],g.weight/4,'ADD')
    return o
for bone,a,b,out,r in nails:
    d=(b-a).normalized();side=d.cross(out).normalized();mid=b+d*r*.28+out*r*.60;rows=[]
    for i in range(N):
        y=(i/(N-1)*2-1)*r*1.02;half=r*.70*(1-.55*max(0,abs(2*i/(N-1)-1)-.45)**1.0)
        row=[]
        for j in range(N):
            x=(j/(N-1)*2-1)*half
            row.append((mid+d*y+side*x+out*(r*.40-r*.44*(x/r)**2-r*.10*(y/r)**2))*CM)
        rows.append(row)
    # A plate that follows the finger tip, sunk a little at its rim: a pale half moon at the root, a white edge.
    vs=[];tone=[]
    for i,row in enumerate(rows):
        for j,p in enumerate(row):
            hit,n,_,_=sculpt.find_nearest(p);rim=i in (0,N-1) or j in (0,N-1)
            vs.append(hit+n*(-.0004 if rim and i!=N-1 else .0007))
            low=i/(N-1)+.35*(2*j/(N-1)-1)**2
            tone.append(rgb('f0b3a6').lerp(rgb('f8d6c9'),.8*ease((.28-low)/.12)).lerp(rgb('faeee2'),ease((i/(N-1)-.82)/.12)))
    plates.append(follow(dress(mesh('Nail',vs,[(N*i+j,N*i+j+1,N*i+j+N+1,N*i+j+N) for i in range(N-1) for j in range(N-1)]),lambda v:tone[v.index])))
SKIN='f5c9b0' # inside the melting ends
exec(open(root+'/Source/skin.py').read())
rims=[]
for k in range(10):
    mid=V((0,SOLID-.2-k*(SOLID-GONE)/10.5,0))*CM
    rims.append([sculpt.ray_cast(mid,V((cos(2*pi*j/24),0,sin(2*pi*j/24))))[0] for j in range(24)])
outward(hand)
for o in plates:outward(o)
extra=plates+slices(rims,(0,-1,0),SKIN,'Palm')
# Nails and layers take the blank corner of the textures.
for o in extra:
    uv=o.data.uv_layers.new(name=hand.data.uv_layers[0].name)
    pick(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project();bpy.ops.object.mode_set(mode='OBJECT')
    for l in uv.data:l.uv=(BLANK+.005+l.uv[0]*.99*(1-BLANK-.01),BLANK+.005+l.uv[1]*.99*(1-BLANK-.01))
solid(hand,1,SOLID,GONE)
hand=join([hand]+extra)
pick(hand);bpy.ops.object.vertex_group_limit_total(limit=4);bpy.ops.object.vertex_group_normalize_all(lock_active=False)
for v in hand.data.vertices:assert v.groups
def oval(z,w,front,back,n=28,wave=0,y=0):
    return [V((w*cos(2*pi*k/n)*(1+wave*cos(pi*k)),y+(front if sin(2*pi*k/n)>0 else back)*sin(2*pi*k/n)*(1+wave*cos(pi*k)),z))*CM for k in range(n)]
# The boot: a round toe cap, the instep, the heel and a short shaft with a rolled collar.
boot,last=wrap([blob((0,14.6,4.0),(5.1,6.0,4.0)),blob((0,5.5,3.2),(4.2,8.0,3.2)),blob((0,9,5.2),(4.7,8.5,4.9)),blob((0,3.5,7.6),(4.4,6.4,5.6),Matrix.Rotation(-.55,3,'X')),blob((0,-2.6,5.0),(4.5,5.0,5.2)),
    rings('Blob',[oval(z,w,f,b) for z,w,f,b in ((3,4.4,5.5,6.0),(6,4.5,5.4,6.0),(9,4.6,5.3,5.8),(12,4.8,5.4,5.8),(16,5.0,5.6,6.0))])],'Boot',.0022,900)
cut(boot,(0,0,13.2*CM),(0,0,1));cut(boot,(0,0,1.6*CM),(0,0,-1))
def leather(v):
    x,y,z=v.co/CM
    c=rgb('7d4f35').lerp(rgb('9a6743'),.5+.5*noise.noise(v.co*45))
    toe=ease((y-11.5+.25*x*x*.2)/.8)
    return c.lerp(rgb('653c28'),.75*toe)*(.72+.28*ease((z-1.5)/4))
def outline(z,grow):
    # The welt follows the boot, wide at the ball of the foot and narrow at the arch.
    row=[]
    for k in range(36):
        d=V((cos(2*pi*k/36),1.0*sin(2*pi*k/36),0));hit=last.ray_cast(V((0,(6+9.5*sin(2*pi*k/36))*CM,2.4*CM)),V((cos(2*pi*k/36),.35*sin(2*pi*k/36),0)))[0]
        p=(hit or V((0,6*CM,0)))+d*grow*CM
        row.append(V((p.x,p.y,z*CM)))
    return row
wear=[dress(boot,leather),dress(rings('Sole',[outline(*r) for r in ((0,.05),(.25,.45),(1.5,.5),(1.9,.3),(2.1,-.4))]),lambda v:rgb('3a2a23') if v.co.z<.017 else rgb('c79a62'))]
wear.append(dress(rings('Collar',[oval(z,w,f,b) for z,w,f,b in ((12.4,4.7,5.3,5.7),(12.6,5.35,5.95,6.35),(13.3,5.55,6.15,6.55),(13.9,5.3,5.9,6.3),(13.9,4.8,5.4,5.8),(12.9,4.6,5.2,5.6))],False),'5d3826'))
sock=[(12.8,4.35,4.9,5.2),(14.6,4.5,5.0,5.3),(16.4,4.55,5.05,5.35),(17.0,4.45,4.95,5.25)]
wear.append(dress(rings('Sock',[oval(*r,48,.022) for r in sock],False),lambda v:rgb('f1e6cb')*(.80+.20*ease((v.co.z/CM-13.6)/1.2))*(.93 if v.index%2 else 1.) if not 15.3<v.co.z/CM<16.6 else rgb('b4553f')))
shin=lambda z:oval(z,4.15+.02*z,4.55+.02*z,4.85+.02*z,24)
wear.append(dress(rings('Shin',[shin(z) for z in (15.5,16.5,17.5,18.5,19.5,20.5,21.5,22.5,23.5)],False),SKIN))
# Laces across the instep, laid on the leather.
for y in (3.4,5.6,7.8):
    row=[]
    for k in range(9):
        a=(k/8-.5)*1.5
        hit,n,_,_=last.ray_cast(V((0,(y-1.2)*CM,5*CM)),V((sin(a),.45,cos(a))).normalized())
        row.append((hit+n*.0012,n))
    side=[(row[min(k+1,8)][0]-row[max(k-1,0)][0]).normalized() for k in range(9)]
    wear.append(dress(rings('Lace',[[p+(d.cross(n)*cos(t)*.0042+n*sin(t)*.0026) for t in [2*pi*j/6 for j in range(6)]] for (p,n),d in zip(row,side)]),'e9c987'))
boot=join(wear);outward(boot)
solid(boot,2,17.4,23.5) # limb() of shaders/skin.gdshaderinc has the same, scaled by .9
boot=join([boot]+slices([shin(17.4+.6*k) for k in range(10)],(0,0,1),SKIN))
boot.scale=(.9,)*3;pick(boot);bpy.ops.object.transform_apply(location=False,rotation=False)
print('QUADS',len(hand.data.polygons),'BOOT',len(boot.data.polygons),flush=True)
def save(name,parts):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.export_scene.gltf(filepath=root+'/meshes/'+name,use_selection=True,export_materials='NONE',export_vertex_color='ACTIVE',export_active_vertex_color_when_no_material=True,export_animations=False,export_yup=True)
save('hand.glb',[hand,arm]);save('boot.glb',[boot])
boot.location.x=.25
bpy.ops.wm.save_as_mainfile(filepath=root+'/Source/Hand.blend')
