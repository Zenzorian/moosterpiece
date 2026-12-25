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

# One tiny mesh for a loose flock. A pass lasts about 16 s, followed by a long rest.
var flock=MeshInstance3D.new()
var flight=0.
var active=false
var last_puff=-10.
var seeds
var leaves
func birds():
    var mesh=SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    var positions=[Vector3.ZERO,Vector3(2.2,-.45,-2.3),Vector3(-1.73,.61,-3.4)]
    for j in positions.size():
        for side in [-1.,1.]:
            for p in [Vector2(0,.28),Vector2(.15,.06),Vector2(0,-.25),
                      Vector2(.06,.09),Vector2(.46,-.17),Vector2(.105,-.12),
                      Vector2(0.,-.09),Vector2(.033,-.18),Vector2(.114,-.36)]:
                mesh.set_uv(Vector2(j,p.x/.46))
                mesh.add_vertex(positions[j]+Vector3(p.x*side,p.x*.08,p.y))
    flock.mesh=mesh.commit()
    flock.extra_cull_margin=1.6
    flock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://shaders/birds.gdshader")
    flock.material_override=mat
    flock.hide()
    add_child(flock)

func _process(dt):
    flight=fmod(flight+dt,87.)
    flock.visible=active and flight<17.
    if flock.visible:
        flock.position=Vector3(-30.+flight*.58,10.8+sin(flight*.7),-61.+flight*7.7)
        # Out of nothing and back within a second and a half, both ends are sixty metres away.
        flock.scale=Vector3.ONE*clampf(minf(flight,17.-flight)/1.5,.01,1.)

func hoof(j,at):
    var farm=get_parent()
    if not active or farm.herd.clock-last_puff<.94 or farm.herd.walk[j]<.7:return
    if at.distance_squared_to(farm.player.global_position)>144. or farm.sound.ground(at)!="Earth":return
    if farm.sound.barn.has_point(Vector3(at.x,farm.sound.barn.get_center().y,at.z)):return
    last_puff=farm.herd.clock
    farm.effects.burst("hoof",at)
