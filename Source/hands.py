"""Build the milker's right hand with its forearm, sleeve and skeleton; the game mirrors it for the left one.
Blobs are fused into a sculpt, wrapped in quads and bound to sixteen finger bones and an arm bone.
Blender --background --factory-startup --python-exit-code 1 -P Source/hands.py
Metres. The palm faces -Z, the fingers point along +Y and are already closed round a pole along X.
"""
import bpy, os, sys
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
# Joints in centimetres: knuckle, segment lengths, radii at the joints and the angle of every segment below the palm plane.
FINGERS=[('Index',(-2.95,8.7,.05),(4.2,2.5,2.05),(.98,.86,.76,.62),(54,113,158)),('Middle',(-.88,9.0,.2),(4.55,2.85,2.15),(1.0,.88,.78,.64),(55,115,160)),
    ('Ring',(1.17,8.6,.1),(4.25,2.6,2.1),(.95,.83,.74,.61),(52,112,158)),('Little',(3.05,7.75,-.2),(3.45,2.05,1.9),(.84,.72,.65,.55),(42,104,152))]
THUMB=[V((-2.3,2.3,-1.0)),V((-4.35,4.9,-2.7)),V((-4.45,6.9,-5.1)),V((-3.7,8.75,-6.75))]
bones=[('Palm',None,V((0,0,0)),V((0,6,0))),('Arm','Palm',V((0,0,0)),V((0,-10,0)))]
blobs=[];nails=[]
for name,base,lengths,radii,angles in FINGERS:
    pts=[V(base)]
    for l,a in zip(lengths,angles):pts.append(pts[-1]+V((0,cos(radians(a)),-sin(radians(a))))*l)
    blobs+=chain(pts,radii,.94)
    # Pads on the palm side of the segments, and the bones of the hand towards the wrist.
    for k in range(3):
        d=(pts[k+1]-pts[k]).normalized();inward=V((0,-sin(radians(angles[k])),-cos(radians(angles[k]))))
        blobs.append(blob(pts[k].lerp(pts[k+1],.55)+inward*.2*radii[k+1],(radii[k+1]*.92,lengths[k]*.34,radii[k+1]*.9),d.to_track_quat('Y','Z').to_matrix()))
        bones.append((name+str(k+1),name+str(k) if k else 'Palm',pts[k],pts[k+1]))
    blobs.append(blob(pts[1]-inward*0+V((0,.12,.05)),(radii[1]*1.02,)*3))
    blobs.append(blob(pts[0]+V((0,-.1,.22)),(.92,1.05,.82)))
    blobs+=chain([V((base[0]*.55,1.2,.35)),pts[0]+V((0,-.6,-.15))],(1.25,1.0),.8)
    nails.append((name+'3',pts[2],pts[3],-inward,radii[3]))
blobs+=chain(THUMB,(1.45,1.12,.98,.74),.92)
for k in range(3):bones.append(('Thumb%d'%(k+1),'Thumb%d'%k if k else 'Palm',THUMB[k],THUMB[k+1]))
d=(THUMB[3]-THUMB[2]).normalized();out=V((-1,-.1,-.35));out=(out-d*out.dot(d)).normalized()
nails.append(('Thumb3',THUMB[2],THUMB[3],out,.80))
# Ball of the thumb, edge of the palm, hollow palm, web of the thumb.
blobs+=[blob((-2.35,3.6,-1.15),(1.45,2.9,1.25),Matrix.Rotation(-.38,3,'Z')),blob((2.55,3.6,-.85),(1.35,3.0,1.15)),blob((0,4.6,-.05),(3.6,4.2,1.2)),blob((0,7.4,-.25),(3.7,1.6,1.1)),
    blob((-3.35,5.6,-1.2),(1.0,1.7,1.0),Matrix.Rotation(-.5,3,'Z')),blob((0,1.2,-.1),(2.75,1.9,1.65))]
ARM=[(2.2,2.7,1.5),(1.2,2.72,1.68),(.2,2.6,1.78),(-.9,2.52,1.84),(-2.4,2.54,1.94),(-4.4,2.72,2.14),(-7,3.05,2.5),(-10,3.5,3.0),(-13.5,3.85,3.45),(-18.5,4.1,3.8),(-23,4.05,3.85),(-28,4.1,3.95)]
blobs.append(rings('Blob',[[V((w*cos(2*pi*k/28),y,t*sin(2*pi*k/28)))*CM for k in range(28)] for y,w,t in ARM]))
blobs.append(blob((2.0,-1.1,.95),(.75,.8,.8))) # the wrist bone
for o in blobs:o.select_set(True)
bpy.context.view_layer.objects.active=blobs[0];bpy.ops.object.join();hand=bpy.context.object;hand.name='Hand'
hand.data.remesh_voxel_size=.0013;bpy.ops.object.voxel_remesh()
m=hand.modifiers.new('s','SMOOTH');m.factor=.6;m.iterations=6;bpy.ops.object.modifier_apply(modifier='s')
sculpt=BVHTree.FromObject(hand,bpy.context.evaluated_depsgraph_get())
bpy.ops.object.quadriflow_remesh(mode='FACES',target_faces=2700,use_mesh_symmetry=False,use_preserve_sharp=False,use_preserve_boundary=False)
for v in hand.data.vertices:v.co=sculpt.find_nearest(v.co)[0]
assert all(len(f.vertices)==4 for f in hand.data.polygons)
print('HAND',len(hand.data.polygons),flush=True)
rig=bpy.data.armatures.new('Hand rig');arm=bpy.data.objects.new('Rig',rig);bpy.context.collection.objects.link(arm)
pick(arm);bpy.ops.object.mode_set(mode='EDIT')
for name,parent,a,b in bones:
    e=rig.edit_bones.new(name);e.head=a*CM;e.tail=b*CM
    if parent:e.parent=rig.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
pick(hand);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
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
tips=[b*CM for name,_,_,b in bones if name.endswith('3')];joints=[a*CM for name,_,a,_ in bones if name[-1] in '23']+[a*CM for name,_,a,_ in bones if name[-1]=='1' and name!='Thumb1']
def skin(v):
    p,n=v.co,v.normal
    red=max(ease(1.25-(p-t).length/.011) for t in tips)+.75*max(ease(1.3-(p-j).length/.010)*ease(n.dot((p-j).normalized())) for j in joints)
    c=rgb('e6ab8b').lerp(rgb('d27f68'),min(1,.62*red+.18*ease((-n.z-.2)/.6)))
    return c*(.50+.50*light(p,n))*(1+.05*noise.noise(p*90))
def dress(o,colour,group=None):
    a=o.data.color_attributes.new(name='Colour',type='FLOAT_COLOR',domain='POINT')
    for v in o.data.vertices:
        a.data[v.index].color=(*(colour(v) if callable(colour) else rgb(colour)),1)
        if group:(o.vertex_groups.get(group) or o.vertex_groups.new(name=group)).add([v.index],1,'REPLACE')
    for f in o.data.polygons:f.use_smooth=True
    return o
parts=[dress(hand,skin)]
for bone,a,b,out,r in nails:
    d=(b-a).normalized();side=d.cross(out).normalized();mid=b+d*r*.28+out*r*.60;rows=[]
    for i in range(5):
        y=(i/4*2-1)*r*1.02;half=r*.70*(1-.55*max(0,abs(i/2-1)-.45)**1.0)
        row=[]
        for j in range(5):
            x=(j/4*2-1)*half
            row.append((mid+d*y+side*x+out*(r*.40-r*.44*(x/r)**2-r*.10*(y/r)**2))*CM)
        rows.append(row)
    # A plate that follows the finger tip, sunk a little at its rim.
    vs=[]
    for i,row in enumerate(rows):
        for j,p in enumerate(row):
            hit,n,_,_=sculpt.find_nearest(p);rim=i in (0,4) or j in (0,4)
            vs.append(hit+n*(-.0004 if rim and i!=4 else .0007))
    parts.append(dress(mesh('Nail',vs,[(5*i+j,5*i+j+1,5*i+j+6,5*i+j+5) for i in range(4) for j in range(4)]),'e2a78f',bone))
def ring(y,w,t,n=20,wave=0):
    return [V((w*cos(2*pi*j/n)*(1+wave*noise.noise(V((j*.9,y*.45,3)))),y+wave*2*sin(j*1.9+y),t*sin(2*pi*j/n)*(1+wave*noise.noise(V((j*.9,y*.45,7))))))*CM for j in range(n)]
sleeve=[(-22.4,4.2,4.0,0),(-21.8,4.5,4.3,0),(-21.9,4.85,4.65,.02),(-23.2,5.0,4.8,.03),(-24.8,5.0,4.8,.03),(-25.7,4.85,4.65,.02),(-25.8,4.65,4.45,0),(-26.6,4.75,4.55,.06),(-29,4.95,4.8,.09),(-32,5.1,5.0,.09),(-36,5.3,5.2,.08),(-41,5.5,5.4,.08),(-47,5.7,5.6,.07),(-55,5.9,5.9,.06),(-66,6.1,6.1,.05),(-80,6.3,6.3,.03),(-120,6.6,6.6,.02)]
def cloth(v):
    y=v.co.y/CM;fold=.5+.5*noise.noise(v.co*55)
    return rgb('5f86a6').lerp(rgb('86a9c1'),fold)*(.80 if -26.2<y<-25.5 else 1.)*(.66 if y>-22.5 and (v.co.xz.length/CM)<4.4 else 1)
parts.append(dress(rings('Sleeve',[ring(*s[:3],wave=s[3]) for s in sleeve],False),cloth,'Arm'))
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=hand;bpy.ops.object.join()
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.vertex_group_limit_total(limit=4);bpy.ops.object.vertex_group_normalize_all(lock_active=False)
for v in hand.data.vertices:assert v.groups
print('QUADS',len(hand.data.polygons),flush=True)
out=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else root+'/meshes/hand.glb'
bpy.ops.object.select_all(action='DESELECT');hand.select_set(True);arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=out,use_selection=True,export_materials='NONE',export_vertex_color='ACTIVE',export_active_vertex_color_when_no_material=True,export_animations=False,export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=(os.path.splitext(out)[0] if '--' in sys.argv else root+'/Source/Hand')+'.blend')
