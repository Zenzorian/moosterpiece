extends Node3D
# One warm day of rain near the end of the summer, SCENARIO.md. It falls while the cows are milked, at noon and in the evening the sky is
# clear. daylight.gd asks share() for the light of the hour, the pail at the platform fills by itself, and the roof of the barn leaks.
const DAY=10
# Hours of the day, see daylight.gd: the end of the first shower, the second one from its first to its last drop.
const HOURS=[.36,.45,.54,.62,.80,.89]
# Seconds until the empty pail is full.
const FILL=24.
# The drops: how far around the player, how high over the eyes and how fast they fall.
const WIDE=8.
const HIGH=7.
const SPEED=9.
const LEAK=Vector3(3.9,.02,-4.7)

@onready var game=get_parent()
# How hard it rains now, 0..1.
var now=0.
# How much the pail has caught, 0..1.
var caught=0.
var drops
var next=0.

# In a sky of its own, for the light: at a time of a day.
static func share(day,t):
    if day!=DAY:return 0.
    return maxf(1.-smoothstep(HOURS[0],HOURS[1],t),smoothstep(HOURS[2],HOURS[3],t)*(1.-smoothstep(HOURS[4],HOURS[5],t)))

func fill():
    drops=GPUParticles3D.new()
    # Where they stop: the ground, the roofs and the crowns of the trees, looked at once from above.
    var ground=GPUParticlesCollisionHeightField3D.new()
    ground.size=Vector3(64.,16.,52.)
    ground.position=Vector3(0.,7.,2.)
    ground.resolution=GPUParticlesCollisionHeightField3D.RESOLUTION_1024
    add_child(ground)
    var splash=particles(3600,.28,.07,1)
    drops=particles(5200,(HIGH+4.)/SPEED,.5,0)
    var m=drops.process_material
    m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
    m.emission_box_extents=Vector3(WIDE,1.,WIDE)
    m.direction=Vector3(.06,-1.,.03)
    m.spread=.6
    m.initial_velocity_min=SPEED*.9
    m.initial_velocity_max=SPEED
    m.collision_mode=ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
    m.sub_emitter_mode=ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
    m.sub_emitter_amount_at_collision=1
    drops.sub_emitter=drops.get_path_to(splash)

func particles(n,life,size,kind):
    var p=GPUParticles3D.new()
    p.amount=n
    p.lifetime=life
    p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.visibility_aabb=AABB(Vector3(-WIDE,-HIGH-6.,-WIDE)*1.2,Vector3(WIDE*2.,HIGH+9.,WIDE*2.)*1.2)
    # Fine steps, or a drop is far under the ground before it stops.
    p.fixed_fps=60
    p.emitting=kind==0
    var m=ParticleProcessMaterial.new()
    m.gravity=Vector3.ZERO
    m.scale_min=size*.7
    m.scale_max=size
    p.process_material=m
    p.draw_pass_1=QuadMesh.new()
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://shaders/rain.gdshader")
    mat.set_shader_parameter("splash",kind==1)
    p.material_override=mat
    add_child(p)
    return p

func advance(dt):
    var gone=now==0.
    now=share(game.day,game.daylight_cycle.phase)
    if now>0. and not drops:fill()
    if drops:
        drops.visible=now>0.
        drops.emitting=now>0.
        drops.amount_ratio=maxf(.05,now)*(.5 if game.daylight_cycle.low else 1.)
        drops.global_position=game.player.eyes.global_position+Vector3.UP*HIGH
    var open=game.carried!=game.pail and game.contents==game.Fill.EMPTY and not game.machines.spring
    caught=caught+dt*now/FILL if open and now>.2 else 0. if not open else caught
    if caught>=1.:
        caught=0.
        game.set_level(game.Fill.FRESH)
    if gone and now==0.:return
    next-=dt*now
    if next>0.:return
    next=randf_range(.9,1.7)
    if game.player.global_position.distance_to(LEAK)<14.:
        game.effects.burst("plop",LEAK)
        game.sound.play("Drip",LEAK)

func _process(dt):
    advance(dt)
