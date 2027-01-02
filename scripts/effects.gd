extends Node3D
# Quiet painted effects of what the player does: burst(kind,place) shows one and forgets it, keep() goes on while it is called.
# Only water, rings on it and dust, drawn by shaders/spark.gdshader. The wet udder is in shaders/hide.gdshader.

enum {DROP,PUFF,RING}
const WATER=["cfe6ee","a9d2e2"]
# shape, amount, seconds, size and speed in metres from..to, the cone they fly in, how they fall, the radius they start in or the hoop
# they start on, how they grow, and burst: 1 is all at once, 0 spreads them over the seconds.
const KINDS={
    "splash":{shape=DROP,amount=26,life=.55,size=[.010,.026],speed=[.6,1.6],cone=20.,fall=9.8,hoop=.18,colors=WATER},
    "plop":{shape=DROP,amount=6,life=.34,size=[.007,.015],speed=[.4,.95],cone=34.,fall=9.8,room=.05,colors=WATER},
    "patter":{shape=DROP,amount=4,life=.28,size=[.006,.014],speed=[.35,.85],cone=46.,fall=9.8,room=.02,colors=["ffffff"]},
    "drip":{shape=DROP,amount=9,life=.5,size=[.009,.016],speed=[0.,.05],cone=10.,fall=9.8,room=.10,burst=0.,colors=WATER},
    "trickle":{shape=DROP,amount=1,life=.42,size=[.008,.013],speed=[0.,.05],cone=10.,fall=9.8,room=.04,colors=["b59a7c"]},
    # The last mud of a washed udder, see milking.gd.
    "melt":{shape=PUFF,amount=4,life=1.2,size=[.05,.10],speed=[.02,.08],cone=70.,fall=.06,room=.02,burst=.5,grow=Vector2(.5,1.3),colors=["8a6244b0","ab8460a0"]},
    # Milk that flies from a teat to the cat, see cat.gd for its speed.
    "squirt":{shape=DROP,amount=64,life=.5,size=[.02,.036],speed=[5.95,6.05],cone=.4,fall=9.8,room=.003,burst=.55,colors=["fbf6ea"]},
    "wave":{shape=RING,amount=2,life=1.3,size=[.58,.62],speed=[0.,0.],cone=0.,fall=0.,room=.01,grow=Vector2(.5,1.),burst=.6,colors=["dceff460"]},
    # Over the hot mug on the bench, see father.gd.
    "steam":{shape=PUFF,amount=3,life=2.2,size=[.05,.09],speed=[.05,.10],cone=12.,fall=-.02,room=.012,burst=0.,grow=Vector2(.4,1.),colors=["ffffff38","f4f1ea30"]},
    "ring":{shape=RING,amount=1,life=.8,size=[.24,.27],speed=[0.,0.],cone=0.,fall=0.,room=.01,grow=Vector2(.25,1.),colors=["d5edf358"]},
    "dust":{shape=PUFF,amount=13,life=.8,size=[.10,.18],speed=[.03,.12],cone=40.,fall=-.05,hoop=.2,push=.7,grow=Vector2(.5,1.),colors=["e2cda6a0","d0b48aa0"]},
    # Feed that falls into a tub from the pail and from a spout of the feeder.
    "feed":{shape=DROP,amount=7,life=.36,size=[.012,.030],speed=[.1,.5],cone=28.,fall=9.8,room=.05,colors=["ffffff","d8d0b8"]},
    "grain":{shape=DROP,amount=7,life=.58,size=[.012,.028],speed=[.05,.3],cone=9.,fall=9.8,room=.03,colors=["ffffff","d8d0b8"]},
    # Under a hoof on the trail: larger and paler than the sand it hangs over.
    "hoof":{shape=PUFF,amount=14,life=1.2,size=[.22,.38],speed=[.04,.12],cone=60.,fall=-.04,hoop=.14,push=.6,grow=Vector2(.45,1.),colors=["fbecd2d0","eedabcd0"]},
}
var quad=QuadMesh.new()
var paints={}

# The shader takes a tenth of a second when it is first needed: a splash under the ground, while the farm loads.
func _ready():
    burst("splash",Vector3.DOWN*3.)

func paint(kind):
    if not paints.has(kind):
        var mat=ShaderMaterial.new()
        mat.shader=preload("res://shaders/spark.gdshader")
        mat.set_shader_parameter("shape",KINDS[kind].shape)
        mat.set_shader_parameter("grow",KINDS[kind].get("grow",Vector2.ONE))
        mat.set_shader_parameter("bristle",preload("res://art/Gouache.png"))
        paints[kind]=mat
    return paints[kind]

# out is the way they fly, tint colors them, on is a node to follow while they start.
func burst(kind,place,out=Vector3.UP,tint=Color.WHITE,on=self):
    var k=KINDS[kind]
    var p=CPUParticles3D.new()
    p.name=kind
    p.mesh=quad
    p.material_override=paint(kind)
    p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.one_shot=true
    p.amount=k.amount
    p.lifetime=k.life
    p.explosiveness=k.get("burst",1.)
    p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING if k.has("hoop") else CPUParticles3D.EMISSION_SHAPE_SPHERE
    p.emission_sphere_radius=k.get("room",0.)
    p.emission_ring_axis=Vector3.UP
    p.emission_ring_radius=k.get("hoop",0.)
    p.emission_ring_inner_radius=k.get("hoop",0.)*.8
    p.radial_accel_min=k.get("push",0.)
    p.radial_accel_max=k.get("push",0.)
    p.direction=out
    p.spread=k.cone
    p.gravity=Vector3.DOWN*k.fall
    p.initial_velocity_min=k.speed[0]
    p.initial_velocity_max=k.speed[1]
    p.scale_amount_min=k.size[0]
    p.scale_amount_max=k.size[1]
    p.particle_flag_align_y=k.shape==DROP
    var colors=Gradient.new()
    colors.interpolation_mode=Gradient.GRADIENT_INTERPOLATE_CONSTANT
    colors.offsets=PackedFloat32Array(range(k.colors.size()).map(func(i):return float(i)/k.colors.size()))
    colors.colors=PackedColorArray(k.colors.map(func(c):return Color(c)*tint))
    p.color_initial_ramp=colors
    p.finished.connect(p.queue_free)
    # The first dabs come out as soon as it is in the tree.
    p.position=on.to_local(place)
    on.add_child(p,true)

# Something that goes on, called every frame: the kinds come so many times a second.
func keep(chance,kinds,place,out=Vector3.UP,tint=Color.WHITE):
    if randf()<chance:for kind in kinds:burst(kind,place,out,tint)
