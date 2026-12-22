# Skin relief of the young hand, run by hands.py: carve a dense copy, then bake its shape and tint to two textures.
# Lengths are in centimetres, the back of the hand faces +Z.
BLANK=.96 # above this U and V the textures stay neutral
bpy.context.view_layer.objects.active=dense;pick(dense)
for _ in range(3):
    m=dense.modifiers.new('d','SUBSURF');m.levels=1;m.subdivision_type='SIMPLE';bpy.ops.object.modifier_apply(modifier='d')
m=dense.modifiers.new('s','SMOOTH');m.factor=.5;m.iterations=24;bpy.ops.object.modifier_apply(modifier='s')
count=len(dense.data.vertices)
P=np.empty(count*3);dense.data.vertices.foreach_get('co',P);P=P.reshape(-1,3)/CM
Q=np.empty(count*3);dense.data.vertices.foreach_get('normal',Q);Q=Q.reshape(-1,3)
step=lambda x:(lambda t:t*t*(3-2*t))(np.clip(x,0,1))
bell=lambda x,w:np.exp(-(x/w)**2)
def cloud(scale,seed):return np.array([noise.noise(V(q)*scale+V((seed,seed*1.7,0))) for q in P])
wob,mottle,pores=cloud(1.1,3),cloud(.55,9),cloud(9.,5)
high=np.zeros(count);tint=np.ones((count,3))
def stain(amount,colour):
    global tint
    tint*=1-np.clip(amount,0,1)[:,None]*(1-np.array(colour))
def fold(line,depth,mask,width=.06,colour=(.90,.78,.74)):
    # A crease: a groove with a soft ridge on both sides.
    global high
    g=bell(line,width)*mask
    high+=depth*(.45*bell(line,width*2.6)*mask-1.45*g);stain(g*.8,colour)
def depth(pts,radii):
    # How far a point is from a finger, minus the finger's own radius.
    best=np.full(count,9.)
    for a,b,ra,rb in zip(pts,pts[1:],radii,radii[1:]):
        d=np.array(b-a);t=np.clip((P-np.array(a))@d/(d@d),0,1)
        best=np.minimum(best,np.linalg.norm(P-np.array(a)-t[:,None]*d,axis=1)-(ra+(rb-ra)*t))
    return best
near=np.array([depth(p,r) for p,r,_ in digits]);owner=near.argmin(0)
for k,(pts,radii,axis) in enumerate(digits):
    mine=(owner==k)*step((.6-near[k])/.4)
    for j in (1,2):
        along=((pts[j]-pts[j-1]).normalized()+(pts[j+1]-pts[j]).normalized()).normalized();back=np.array(axis.cross(along).normalized())
        if back@np.array(pts[j]-(pts[j-1]+pts[j+1])/2)<0:back=-back
        s=(P-np.array(pts[j]))@np.array(along)+.10*wob;side=(P-np.array(pts[j]))@np.array(axis)/radii[j];up=Q@back
        top=mine*step((up-.25)/.4)*step((1.15-abs(side))/.5)
        for x in ((-.13,.15) if j==1 else (0,)):fold(s-x*(1-.35*side*side),.006,top,.05,(.97,.92,.90))
        stain(top*bell(s,.6)*.25,(1.,.92,.90))
        under=mine*step((-up-.15)/.4)
        fold(s,.014,under,.05,(.94,.84,.80))
    # Where the finger grows out of the palm.
    if k<4:
        d=(pts[1]-pts[0]).normalized();s=(P-np.array(pts[0]))@np.array(d)+.08*wob
        fold(s-1.75,.012,mine*step((-Q[:,2]-.1)/.4),.05,(.94,.84,.80))
    # The fold of skin round the nail.
    bone,a,b,nout,r=nails[k];d=(b-a).normalized();side=d.cross(nout).normalized();mid=b+d*r*.28+nout*r*.60;rel=P-np.array(mid)
    x,y=rel@np.array(side),rel@np.array(d)
    edge=np.maximum(abs(x)-r*.70,np.maximum(-y-r*1.02,-9))
    at=mine*(Q@np.array(nout)>-.2)*step((y+r*1.02+.35)/.2)*step((r*.9-y)/.3)
    high+=.018*bell(edge-.07,.07)*at;stain(bell(edge,.035)*at*.55,(.94,.80,.77))
def path(pts):
    # A smooth curve through points on the back or in the palm, as distance and position along it, seen from above.
    c=np.array(pts,float);c=np.vstack([2*c[0]-c[1],c,2*c[-1]-c[-2]]);line=[]
    for a,b,e,f in zip(c,c[1:],c[2:],c[3:]):
        for t in np.linspace(0,1,9)[:-1]:line.append(.5*(2*b+(e-a)*t+(2*a-5*b+4*e-f)*t*t+(3*b-a-3*e+f)*t**3))
    line=np.array(line+[c[-2]]);best=np.full(count,9.);where=np.zeros(count)
    for i,(a,b) in enumerate(zip(line,line[1:])):
        d=b-a;t=np.clip((P[:,:2]-a)@d/(d@d),0,1);r=np.linalg.norm(P[:,:2]-a-t[:,None]*d,axis=1)
        where=np.where(r<best,(i+t)/(len(line)-1),where);best=np.minimum(best,r)
    return best,where
body=step((near.min(0)+.1)/.5);upper=body*step((Q[:,2]-.15)/.4);palm=np.maximum(body,.0)*step((-Q[:,2]-.15)/.4)
for l in ([(2.7,5.6),(1.25,6.1),(-.4,6.6),(-1.25,7.3)],[(-2.3,5.6),(-.8,5.2),(.95,4.4),(2.2,3.5)],[(-2.2,5.8),(-1.0,5.0),(-.4,3.7),(-.4,2.3),(-.65,1.2)]):
    d,t=path(l);fold(d+.04*wob,.014,palm*step(t/.2)*step((1-t)/.25),.06,(.94,.83,.79))
tint*=1+.012*pores[:,None]
stain(step((mottle-.05)/.5)*.15,(1.,.94,.92))
P=P+Q*high[:,None]
dense.data.vertices.foreach_set('co',(P*CM).ravel());dense.data.update()
dense.data.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT').data.foreach_set('color',np.hstack([np.clip(tint*.8,0,1),np.ones((count,1))]).ravel())
for f in dense.data.polygons:f.use_smooth=True
pick(hand);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=radians(62),island_margin=.004);bpy.ops.object.mode_set(mode='OBJECT')
for l in hand.data.uv_layers[0].data:l.uv=l.uv*BLANK
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=1;scene.cycles.device='CPU'
mat=bpy.data.materials.new('Tint');mat.use_nodes=True;n=mat.node_tree.nodes;n.clear()
a=n.new('ShaderNodeVertexColor');a.layer_name='Tint';e=n.new('ShaderNodeEmission');o=n.new('ShaderNodeOutputMaterial')
mat.node_tree.links.new(a.outputs[0],e.inputs[0]);mat.node_tree.links.new(e.outputs[0],o.inputs[0]);dense.data.materials.append(mat)
mat=bpy.data.materials.new('Bake');mat.use_nodes=True;slot=mat.node_tree.nodes.new('ShaderNodeTexImage');mat.node_tree.nodes.active=slot;hand.data.materials.append(mat)
bpy.ops.object.select_all(action='DESELECT');dense.select_set(True);hand.select_set(True);bpy.context.view_layer.objects.active=hand
rigged=[m for m in hand.modifiers if m.type=='ARMATURE']
for file,kind,blank in (('Hand','EMIT',(.8,.8,.8,1)),('HandRelief','NORMAL',(.5,.5,1,1))):
    img=bpy.data.images.new(file,1024,1024,alpha=False);img.colorspace_settings.name='Non-Color';slot.image=img
    bpy.ops.object.bake(type=kind,use_selected_to_active=True,cage_extrusion=.0014,max_ray_distance=.0030,margin=8,use_clear=True)
    px=np.array(img.pixels[:]).reshape(1024,1024,4);k=int(1024*(BLANK+.003));px[k:,k:]=blank
    px[px[:,:,:3].sum(2)==0]=blank # between the islands, for the mipmaps
    img.pixels=px.ravel();img.filepath_raw=root+'/art/'+file+'.png';img.file_format='PNG';img.save()
hand.data.materials.clear();bpy.data.objects.remove(dense)
