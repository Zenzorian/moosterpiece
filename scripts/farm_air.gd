extends Node3D
# Local, shadowless details. No light volumes, extra shadow maps or screen passes.
var beams=[]
var smoke
var flies
var dust
var beam_material=ShaderMaterial.new()

func _ready():
    birds()
    get_parent().herd.stepped.connect(hoof)
    leaves=motes(3,4,7.,Vector3(-4.1,3.55,2.65),Vector3(1.41,.24,1.5),Vector3(.16,-.58,-.09),.145,24.)
    seeds=motes(4,16,11.,Vector3(-13.,1.25,3.),Vector3(4.5,.79,5.),Vector3(.54,.012,-.18),.045,20.)
    beam_material.shader=preload("res://shaders/sunbeam.gdshader")
    for x in [4.167,7.5,10.833]:
        var b=MeshInstance3D.new()
        b.mesh=QuadMesh.new()
        b.material_override=beam_material
        b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        b.position=Vector3(x,2.775,-2.78)
        b.custom_aabb=AABB(Vector3(-5,-3.2,-5),Vector3(10,3.8,5.6))
        b.visibility_range_end=23.
        add_child(b)
        beams.append(b)
    smoke=motes(0,13,7.,Vector3(8.98,6.41,11.34),Vector3(.075,.06,.075),Vector3(.38,.57,-.1),1.06,65.)
    dust=motes(1,95,6.,Vector3(7.5,1.1,-4.44),Vector3(4.,1.21,1.81),Vector3(.028,.036,-.014),.021,18.)
    flies=motes(2,28,8.,Vector3(0,1.,-13.8),Vector3(12.,.66,1.38),Vector3(.045,.014,.05),.158,32.)

func motes(kind,n,life,at,extent,velocity,size,limit):
    var p=GPUParticles3D.new()
    p.position=at
    p.amount=n
    p.lifetime=life
    p.fixed_fps=24
    # Only what is in the air when the farm loads. For the rest these seconds would fall on one frame of the game.
    p.preprocess=0. if kind in [1,2] else life*.74
    p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.visibility_range_end=limit
    var span=extent+velocity.abs()*life+Vector3.ONE*size*3.+Vector3.ONE
    p.visibility_aabb=AABB(-span,span*2.)
    var m=ParticleProcessMaterial.new()
    m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
    m.emission_box_extents=extent
    m.direction=velocity.normalized()
    m.spread=3. if kind==3 else 12.
    m.gravity=Vector3.ZERO
    m.initial_velocity_min=velocity.length()*(.93 if kind==3 else .73)
    m.initial_velocity_max=velocity.length()
    m.scale_min=size*.62
    m.scale_max=size
    p.process_material=m
    p.draw_pass_1=QuadMesh.new()
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://shaders/airborne.gdshader")
    mat.set_shader_parameter("grain",preload("res://art/Gouache.png"))
    mat.set_shader_parameter("kind",kind)
    mat.set_shader_parameter("reach",limit)
    p.material_override=mat
    add_child(p)
    return p

func show_motes(p,amount):
    p.visible=amount>.001
    p.material_override.set_shader_parameter("amount",amount)

func paint(t,sun,details):
    active=details and t<.95
    show_motes(leaves,.96 if details else 0.)
    show_motes(seeds,.85*(1.-smoothstep(.76,.98,t)) if details else 0.)
    var light=smoothstep(.18,.57,sun.y)*smoothstep(.14,.51,sun.z) if details else 0.
    for b in beams:b.visible=light>.001
    beam_material.set_shader_parameter("strength",.15*light)
    beam_material.set_shader_parameter("sun",sun)
    show_motes(dust,.7*light)
    show_motes(smoke,(1.-smoothstep(.02,.34,t)+smoothstep(.71,.99,t)) if details else 0.)
    show_motes(flies,smoothstep(.91,1.,t) if details else 0.)

# Two kinds cross the sky from any side, each in its own time: lone birds low over the yard and wedges high above it.
const KINDS=[{"birds":[1,1],"size":1.5,"height":[11.,17.],"aside":18.,"span":120.,"pace":8.,"rest":[15.,50.]},
    {"birds":[5,21],"size":2.7,"height":[44.,68.],"aside":60.,"span":220.,"pace":11.,"rest":[50.,120.]}]
var flocks=[]
# Their own chance: the seeded one of the game stays as it is.
var chance=RandomNumberGenerator.new()
var active=false
var last_puff=-10.
var seeds
var leaves
func birds():
    var mesh=SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Half a bird from above: the neck and the body, the tail, the wing to the elbow and to the tip. The last two are the body from the side.
    for side in [-1.,1.]:
        for p in [Vector3(0.,0.,.4),Vector3(.045,0.,.1),Vector3(0.,0.,-.22),
                  Vector3(0.,0.,-.15),Vector3(.075,0.,-.33),Vector3(0.,0.,-.3),
                  Vector3(.02,0.,.15),Vector3(.23,.035,.2),Vector3(.21,.03,.04),
                  Vector3(.02,0.,.15),Vector3(.21,.03,.04),Vector3(.02,0.,-.04),
                  Vector3(.23,.035,.2),Vector3(.58,.01,.02),Vector3(.21,.03,.04),
                  Vector3(0.,0.,.4),Vector3(0.,.05*side,.08),Vector3(0.,0.,-.25)]:
            mesh.set_uv(Vector2(0.,p.x/.58))
            mesh.add_vertex(p*Vector3(side,1.,1.))
    var shape=mesh.commit()
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://shaders/birds.gdshader")
    for kind in KINDS:
        var flock=MultiMeshInstance3D.new()
        flock.multimesh=MultiMesh.new()
        flock.multimesh.transform_format=MultiMesh.TRANSFORM_3D
        flock.multimesh.mesh=shape
        flock.multimesh.instance_count=kind.birds[1]
        flock.extra_cull_margin=1.6
        flock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        flock.material_override=mat
        flock.hide()
        add_child(flock)
        flocks.append({"kind":kind,"node":flock,"flight":0.,"rest":kind.rest[0],"course":Vector3.ZERO})

func gather(f):
    var kind=f.kind
    var node=f.node
    # Small wedges come more often than large ones.
    var n=int(lerpf(kind.birds[0],kind.birds[1]+.999,pow(chance.randf(),1.4)))
    node.multimesh.visible_instance_count=n
    for i in n:
        var row=(i+1)/2
        var side=1. if i%2 else -1.
        var place=Vector3(side*row*2.5,0.,-row*2.2)+Vector3(chance.randf_range(-.5,.5),chance.randf_range(-.4,.4),chance.randf_range(-.5,.5))
        node.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*kind.size),place))
    node.rotation=Vector3(0.,chance.randf()*TAU,0.)
    var aside=chance.randf_range(-kind.aside,kind.aside)
    f.course=Vector3(-6.,0.,0.)+node.basis.orthonormalized()*Vector3(aside,chance.randf_range(kind.height[0],kind.height[1]),-kind.span)
    f.flight=0.
    node.show()

func fly(f,dt):
    var node=f.node
    if not node.visible:
        if active:f.rest-=dt
        if f.rest>0.:return
        gather(f)
    f.flight+=dt*f.kind.pace
    # Out of nothing and back again, both ends are far beyond the fence.
    node.scale=Vector3.ONE*clampf(minf(f.flight,f.kind.span*2.-f.flight)/15.,.01,1.)
    node.position=f.course+node.basis.z.normalized()*f.flight
    if f.flight>f.kind.span*2.:
        node.hide()
        f.rest=chance.randf_range(f.kind.rest[0],f.kind.rest[1])

func _process(dt):
    for f in flocks:fly(f,dt)

func hoof(j,at):
    var farm=get_parent()
    if not active or farm.herd.clock-last_puff<.94 or farm.herd.walk[j]<.7:return
    if at.distance_squared_to(farm.player.global_position)>144. or farm.sound.ground(at)!="Earth":return
    if farm.sound.barn.has_point(Vector3(at.x,farm.sound.barn.get_center().y,at.z)):return
    last_puff=farm.herd.clock
    farm.effects.burst("hoof",at)
