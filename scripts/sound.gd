extends Node
# The music and the sounds of the farm. Every sound has a bus of its own name in default_bus_layout.tres, its volume is set there or by
# AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Cow"),-8.). All farm sounds go through the bus Farm. The files are mono and
# equally loud: left, right and distance come from the place of the source in the world.

# Seconds in which everything comes in when the game opens.
const RISE=4.
# How far apart left and right are, 1 is the soft way of the engine.
const WIDE=1.4
# Sounds that go on. unit: metres at which a source is as loud as its bus, late: decibels it gains by the evening, at: where the sources are.
const LOOPS={
    "Wind":{unit=12.,late=-5.,at=[Vector3(-12.,2.,0.),Vector3(12.,2.,0.)]},
    "Leaves":{unit=7.,late=-4.,at=[Vector3(-4.3,4.,2.6),Vector3(-8.,5.,-14.),Vector3(5.,5.,-14.),Vector3(-1.,5.,22.)]},
    # The air of the barn, only for a player who is inside.
    "Barn":{unit=12.,late=0.,at=[Vector3.ZERO]},
    # The old wireless of the skill "Классика в коровнике", at the wall. Its bus goes to Music: the slider of the music is for it too.
    "Radio":{unit=4.,late=0.,at=[Vector3(7.5,2.,-8.8)]},
    # As hard as it rains, see rain.gd, made by Source/rain.py.
    "Rain":{unit=12.,late=0.,at=[Vector3.ZERO],file="rain.wav"},
}
# Decibels the wind and the leaves lose behind the walls, and the seconds from outside to inside.
const MUFFLE=9.
const DOOR=.8
# Voices that come now and then, each time from another side and with another loudness. files: how many there are, every: seconds from one
# to the next, from: where, see place(), sing: seconds it goes on, for a file that goes round, ease: seconds in which it comes and goes.
const CALLS={
    "Lark":{files=3,every=[42.,100.],unit=26.,late=-12.,from="sky"},
    "Blackbird":{files=5,every=[24.,66.],unit=11.,late=4.,from="tree"},
    "Tit":{files=3,every=[42.,108.],unit=9.,late=-8.,from="tree"},
    "Chaffinch":{files=3,every=[42.,102.],unit=11.,late=-5.,from="tree"},
    "Sparrow":{files=4,every=[27.,78.],unit=8.,late=-6.,from="roof"},
    "Cuckoo":{files=2,every=[150.,330.],unit=45.,late=0.,from="wood"},
    "Dove":{files=3,every=[75.,180.],unit=12.,late=2.,from="roof"},
    "Cow":{files=6,every=[48.,126.],unit=11.,late=0.,from="herd"},
    "Cricket":{sing=[7.,18.],every=[5.,13.],unit=6.,late=7.,from="grass"},
    "Grasshopper":{sing=[7.,15.],every=[9.,19.],unit=7.,late=-5.,from="grass"},
    "Bee":{sing=[7.,14.],every=[14.,28.],unit=2.5,late=-30.,from="flowers"},
    "Fly":{sing=[4.,9.],every=[18.,42.],unit=1.5,late=-6.,from="flies"},
    "Timber":{files=2,every=[50.,130.],unit=6.,late=2.,from="boards"},
    "Apple":{files=1,every=[80.,200.],unit=4.,late=0.,from="apple"},
    "Dog":{files=4,every=[170.,400.],unit=45.,late=3.,from="village"},
    "Rooster":{files=1,every=[160.,340.],unit=45.,late=-16.,from="village"},
    # The father on the day he is home, see father.gd, made by Source/whistle.py: the fourth file is the call for the cow.
    "Whistle":{files=3,every=[22.,48.],unit=13.,late=0.,from="father",kind="wav"},
    "Tractor":{sing=[14.,28.],ease=5.,every=[260.,560.],unit=45.,late=-8.,from="village"},
}
# Where the father whistles: behind the house, by the tank, in the orchard, behind the barn. He is never in sight.
const FATHER=[Vector3(6.,1.6,14.5),Vector3(-19.,1.6,12.),Vector3(-3.,1.6,-15.),Vector3(9.,1.6,-11.5)]
# What the player and the cows do, play() starts it where it happens. gap: seconds in which it does not come again, far: metres from
# which nobody hears it, like: whose files it has, low: how much deeper it plays them.
const DEEDS={
    "SquirtEmpty":{files=2,unit=1.,gap=.2},
    "SquirtFull":{files=1,unit=1.,gap=.2},
    "Pat":{files=8,unit=1.},
    "Wring":{files=1,unit=1.},
    "Scoop":{files=1,unit=1.},
    "PailPut":{files=2,unit=1.5},
    "Coins":{files=3,unit=1.},
    "StoolSit":{files=1,unit=1.},
    "StoolRise":{files=1,unit=1.},
    "Sigh":{files=2,unit=1.},
    "StepGrass":{files=6,unit=1.6},
    "StepWood":{files=5,unit=1.6},
    "StepEarth":{files=6,unit=1.6},
    "HoofGrass":{files=5,unit=3.,far=24.},
    "HoofWood":{files=4,unit=3.,far=30.},
    "Bell":{files=4,unit=4.,far=45.,gap=1.2},
    # The bell at the platform: those of the cows, much deeper.
    "Call":{files=4,like="Bell",low=.5,unit=8.},
    "Dip":{files=1,unit=1.},
    "PailTake":{files=1,unit=1.5},
    "Squeeze":{files=3,unit=1.,gap=.2},
    "LastDrops":{files=1,unit=1.,gap=.2},
    "Funnel":{files=3,unit=1.,gap=.2},
    "Tray":{files=1,unit=1.},
    "Intake":{files=1,unit=1.},
    "CupOn":{files=1,unit=1.5,far=24.},
    "CupOff":{files=4,unit=1.5,far=24.},
    "Sensor":{files=1,unit=2.,far=24.},
    "Build":{files=1,unit=4.},
    "BenchSit":{files=1,unit=1.},
    "BenchRise":{files=1,unit=1.},
    "StoolLift":{files=1,unit=1.},
    "StoolPut":{files=1,unit=1.},
    "Slosh":{files=4,unit=1.},
    "StepBarn":{files=7,unit=1.6},
    "HoofBarn":{files=5,unit=3.,far=24.},
    "Hum":{files=1,unit=3.,gap=6.},
    "Graze":{files=6,unit=2.5,far=20.,gap=.8},
    "Drip":{files=4,unit=1.5,far=16.,gap=1.},
    "Creak":{files=2,unit=1.,gap=.9},
    "Pump":{files=3,unit=1.},
    "Puff":{files=2,unit=1.},
    "Snort":{files=1,unit=2.,far=16.},
    "Breath":{files=2,unit=1.5,far=8.,gap=4.},
    "Tail":{files=1,unit=2.,far=10.,gap=9.},
    "Cloth":{files=2,unit=1.,gap=1.5},
    "Spill":{files=2,unit=1.2},
    "Lamp":{files=1,unit=2.,far=16.,gap=.3},
    # The palm on the hair, once for each way of it, and the cow who likes it.
    "Stroke":{files=7,unit=1.},
    "Fond":{files=3,unit=2.},
    # The pencil on the sheet, the same files as for a slider. file: their name if it is not that of the deed.
    "Draw":{files=2,unit=1.,gap=.24,like="pencil"},
}
# How often a second one of the grazing cows takes a bite, most of them too far away to be heard, and a drop falls into the trough.
const GRAZE=.8
const DRIP=.2
# The same for a breath of a cow that stands on the platform.
const BREATH=.5
# How far the tail has to swing to slap the flank, degrees, see herd.swish().
const SLAP=20.
# The interface and the signs of the day, cue() plays them on both ears. off: semitones the pitch may be off.
# gap: seconds in which it does not come again.
const CUES={
    "Buy":{files=1,off=0.},
    "Hover":{files=1,off=1.},
    "Press":{files=2,off=.7},
    "Away":{files=1,off=.5},
    "SheetOpen":{files=1,off=0.},
    "SheetClose":{files=1,off=0.},
    "Denied":{files=1,off=.5},
    "Morning":{files=1,off=0.},
    "Evening":{files=1,off=0.},
    # The pencil of a slider and a new sheet of the hints.
    "Pencil":{files=2,off=.7,gap=.3},
    "Slip":{files=1,off=1.,gap=3.},
}
# How often a bell rings when its cow puts a hoof down.
const RING=.12
# Streams from a pail, the cloth on the udder, the brushes of the autowasher, the milking machines and the milk in their hoses, the cooler
# of the tank, the breath on a run and after it, fingers that scratch a cow. They go on as long as run() is called, and the seconds they fade in. hold: seconds they wait for the next call, the mouse does not move in every frame.
const POURS={"Tank":{unit=1.2},"Watering":{unit=1.2},"Wipe":{unit=1.,hold=.1},"WipeDry":{unit=1.,hold=.1},"Washer":{unit=2.},"Milker":{unit=2.},"Hose":{unit=1.2},
    "Cooler":{unit=1.5},"Jog":{unit=1.},"Pant":{unit=1.},"Scratch":{unit=1.}}
const FADE=.12
# Seconds of running until the player is out of breath and of rest until it is calm again, and from which share on it is heard.
const WIND=[8.,6.]
const TIRED=.4
# Metres a second between walking and running, see player.pace().
const RUN=3.5
# Decibels a voice is quieter or louder than its bus, and metres it is off its place.
const SPREAD=[-10.,2.]
const SHIFT=3.
# Seconds in which a singing insect comes in and goes.
const EASE=1.5
const Soil=preload("res://scripts/terrain_height.gd")
# Pixels of the shrunk map of the trails to a metre.
const TRAILS=3.
# Behind the fields, always on the same side.
const VILLAGE=Vector3(62.,5.,-44.)
const FLOWERS=["Garden/West border","Garden/North border","Garden/West border south","Courtyard/Climbing roses","Courtyard/Woodland border"]
# Tests without a window end before the sound server lets go of a playing stream. tests/sound_mix.gd asks for the sound.
var mute=DisplayServer.get_name()=="headless" and not "--sound" in OS.get_cmdline_user_args()
var music=AudioStreamPlayer.new()
var loops={}
var voices={}
var wait={}
# The direction the last voice came from, seen from the player.
var last=0.
var deeds={}
var pours={}
var cues={}
# How far the player is inside the barn, 0..1, and when the milk pail or the intake was last on its way.
var indoors=0.
var last_mix=Vector2.INF
var slid=0.
# How much the player is out of breath, 0..1.
var winded=0.
# Seconds since the start and when each deed was heard last.
var clock=0.
var said={}
var trails=preload("res://meshes/trails.res").get_image()
# For the tests: a deed is heard.
signal heard(n,at)
@onready var game=get_parent()
@onready var trees=game.find_children("Tree ??","Node3D",true,false)
@onready var roof=game.get_node("Barn/Barn · overlapping slate")
@onready var barn=roof.global_transform*roof.mesh.get_aabb()

func _ready():
    music.name="Music"
    music.bus="Music"
    # It goes on in the menu on Esc.
    music.process_mode=PROCESS_MODE_ALWAYS
    music.stream=preload("res://sound/music.ogg")
    music.stream.loop=true
    add_child(music)
    for n in LOOPS:
        var stream=load("res://sound/farm/"+LOOPS[n].get("file",n.to_lower()+".ogg"))
        # A wav goes round by its import.
        if stream is AudioStreamOggVorbis:stream.loop=true
        loops[n]=[]
        for i in LOOPS[n].at.size():
            var p=source(n,LOOPS[n],stream,LOOPS[n].at[i])
            loops[n].append(p)
            # The same file, so each source begins at another point of it and has a slightly other voice.
            p.pitch_scale=1. if n=="Wind" else 1.+.035*(i-1)
            if not mute:p.play(stream.get_length()*i/LOOPS[n].at.size())
    # Another piece each time. It plays on with the menu on Esc, as the music does.
    loops.Radio[0].process_mode=PROCESS_MODE_ALWAYS
    loops.Radio[0].seek(randf()*loops.Radio[0].stream.get_length())
    for n in CALLS:
        if CALLS[n].has("sing"):
            voices[n]=load("res://sound/farm/%s.ogg"%n.to_lower())
            voices[n].loop=true
        else:voices[n]=several("farm/"+n.to_lower(),CALLS[n].files,CALLS[n].get("kind","ogg"))
        wait[n]=randf_range(RISE,CALLS[n].every[1])
    for n in DEEDS:
        deeds[n]=several("deeds/"+DEEDS[n].get("like",n).to_snake_case(),DEEDS[n].files)
        deeds[n].random_volume_offset_db=1.5
        deeds[n].random_pitch_semitones=.7
    for n in POURS:
        var stream=load("res://sound/deeds/%s.ogg"%n.to_lower())
        stream.loop=true
        pours[n]=source(n,POURS[n],stream,Vector3.ZERO)
        pours[n].volume_linear=0.
    for n in CUES:
        cues[n]=AudioStreamPlayer.new()
        cues[n].name=n
        cues[n].bus=n
        cues[n].stream=several("deeds/"+n.to_snake_case(),CUES[n].files)
        cues[n].stream.random_pitch_semitones=CUES[n].off
        # The menu on Esc stops the game.
        cues[n].process_mode=PROCESS_MODE_ALWAYS
        add_child(cues[n])
    # The buttons do not know the farm.
    add_to_group("cues")
    trails.resize(int(224*TRAILS),int(224*TRAILS),Image.INTERPOLATE_NEAREST)
    game.player.boots.landed.connect(step)
    game.herd.stepped.connect(hoof)
    game.herd.tray_moved.connect(slide)
    if mute:return
    music.play()
    var settings=preload("res://scripts/settings.gd")
    AudioServer.set_bus_volume_linear(0,0.)
    create_tween().tween_method(func(v):AudioServer.set_bus_volume_linear(0,v*settings.loud("sound")),0.,1.,RISE)

# The files of one sound: each time another one, never the same twice in a row.
func several(path,files,kind="ogg"):
    var r=AudioStreamRandomizer.new()
    for i in files:r.add_stream(-1,load("res://sound/%s_%d.%s"%[path,i+1,kind]))
    return r

func source(n,k,stream,at):
    var p=AudioStreamPlayer3D.new()
    p.name=n
    p.bus=n
    p.stream=stream
    p.unit_size=k.unit
    p.panning_strength=WIDE
    # Right beside a source it is not louder than at half that distance.
    p.max_db=6.
    # The highs stay, crickets and small birds have nothing else.
    p.attenuation_filter_cutoff_hz=20500.
    p.position=at
    add_child(p)
    return p

# A deed at a place of the world, quiet: decibels off.
func play(n,at,quiet=0.,pitch=1.):
    var k=DEEDS[n]
    # Before the first frame a saved farm is put together and the opening menu seats the player on the bench.
    if clock==0.:return
    if clock-said.get(n,-INF)<k.get("gap",0.) or at.distance_to(game.player.global_position)>k.get("far",INF):return
    said[n]=clock
    heard.emit(n,at)
    if mute:return
    var p=source(n,k,deeds[n],at)
    # The stream itself moves the volume 1.5 dB both ways.
    p.volume_db=quiet-1.5
    p.pitch_scale=pitch*k.get("low",1.)
    p.finished.connect(p.queue_free)
    p.play()

# A pail is poured out, called every frame while it lands at a place. Of a few places in one frame the nearest is heard.
func run(n,at):
    var feet=game.player.global_position
    if said.get(n)==clock and pours[n].position.distance_to(feet)<at.distance_to(feet):return
    pours[n].position=at
    said[n]=clock

func cue(n):
    # The clock of the farm stands still on Esc.
    var now=Time.get_ticks_msec()*.001
    if now-said.get(n,-INF)<CUES[n].get("gap",0.):return
    said[n]=now
    heard.emit(n,Vector3.ZERO)
    if not mute:cues[n].play()

# The milk pail or the intake sets out for the udder or comes back.
func slide(_share):
    var tray=game.herd.tray
    if clock-slid>.3 and tray>0. and tray<1. and game.carried!=game.milk_pail:
        play("Intake" if game.machines.pipes else "Tray",game.machines.intake.global_position if game.machines.pipes else game.milk_pail.global_position)
    slid=clock

func step(at,speed):
    play("Step"+ground(at),at,lerpf(-9.,0.,speed))
    if game.carried:play("Creak",game.carried.global_position+Vector3.UP*.3,lerpf(-9.,0.,speed))
    var full=game.contents!=game.Fill.EMPTY if game.carried==game.pail else game.carried==game.milk_pail and game.milking.pail>1.
    if game.carried and full:play("Slosh",game.carried.global_position,lerpf(-9.,0.,speed))

func hoof(j,at):
    var n=ground(at)
    play("Hoof"+(n if n!="Earth" else "Grass"),at)
    # Every bell has a voice of its own.
    if randf()<RING:play("Bell",at+Vector3.UP*1.1,0.,.9+.02*(j*7%11))

# What lies at a place: whatever is above the soil is made of boards.
func ground(at):
    if at.y-Soil.height(game.herd.terrain,at.x,at.z)>.06:return "Wood"
    if within(at):return "Barn"
    var c=trails.get_pixelv((Vector2(at.x,at.z)*TRAILS+trails.get_size()*.5).clamp(Vector2.ZERO,trails.get_size()-Vector2i.ONE))
    return "Earth" if maxf(c.r,c.g)>.2 else "Grass"

# The nose of a cow on the platform.
func head(j):
    return game.herd.get_child(j).to_global(Vector3(1.2,1.3,0.))

# Over the roof is outside.
func within(at):
    return at.y<barn.end.y and barn.has_point(Vector3(at.x,barn.get_center().y,at.z))

func _process(dt):
    clock+=dt
    for n in pours:
        var p=pours[n]
        p.volume_linear=move_toward(p.volume_linear,1. if clock-said.get(n,-INF)<maxf(dt*1.5,POURS[n].get("hold",0.)) else 0.,dt/FADE)
        if not mute and p.playing!=(p.volume_linear>0.):p.playing=not p.playing
    var fast=game.player.standing_free() and Vector2(game.player.velocity.x,game.player.velocity.z).length()>RUN
    winded=move_toward(winded,float(fast),dt/WIND[int(not fast)])
    if winded>TIRED:run("Jog" if fast else "Pant",game.player.eyes.global_position+Vector3.DOWN*.3)
    var t=game.herd.progress()
    # Barn, radio and rain have their own levels below.
    var mix=Vector2(t,indoors)
    if mix!=last_mix:
        last_mix=mix
        for n in ["Wind","Leaves"]:
            var db=LOOPS[n].late*t-MUFFLE*indoors
            for p in loops[n]:p.volume_db=db
    indoors=move_toward(indoors,float(within(game.player.eyes.global_position)),dt/DOOR)
    loops.Barn[0].volume_linear=indoors
    # The walls keep the wireless in, and beside it the other music is silent.
    loops.Radio[0].stream_paused=not game.herd.music
    loops.Radio[0].volume_db=-MUFFLE*(1.-indoors)
    music.volume_linear=1.-indoors*float(game.herd.music)
    loops.Barn[0].position=game.player.eyes.global_position
    var wet=game.rain.now
    loops.Rain[0].position=game.player.eyes.global_position
    loops.Rain[0].stream_paused=wet==0.
    loops.Rain[0].volume_linear=wet*(1.-.6*indoors)
    # The wind is all around: it goes with the player but does not turn with the head.
    for i in 2:loops.Wind[i].position=game.player.global_position+LOOPS.Wind.at[i]
    if randf()<dt*DRIP:play("Drip",game.trough.global_position+Vector3.UP*game.moves.POOL)
    if randf()<dt*BREATH:
        var j=game.herd.held.pick_random()
        if game.machines.standing(j):play("Breath",head(j))
    for j in game.herd.get_child_count():
        if absf(game.herd.swish(game.herd.clock+j*3.54))>SLAP:play("Tail",game.herd.get_child(j).to_global(Vector3(-1.,1.,0.)))
    if randf()<dt*GRAZE:
        var j=randi()%game.herd.get_child_count()
        if game.herd.phase[j]==game.herd.MEADOW:play("Graze",game.herd.get_child(j).to_global(Vector3(1.2,.2,0.)))
    for n in CALLS:
        wait[n]-=dt
        if wait[n]>0.:continue
        wait[n]=randf_range(CALLS[n].every[0],CALLS[n].every[1])
        # In the rain only the cows and the village are heard.
        if wet>.3 and not CALLS[n].from in ["herd","village","boards"]:continue
        if n=="Whistle" and not game.father.near():continue
        call_out(n,t)

func call_out(n,t=0.):
    var k=CALLS[n]
    # Of a few places the one farthest from the side of the last voice.
    var at=place(k.from)
    for i in 4:
        var other=place(k.from)
        if absf(angle_difference(side(other),last))>absf(angle_difference(side(at),last)):at=other
    last=side(at)
    var p=source(n,k,voices[n],at)
    p.volume_db=k.late*t+randf_range(SPREAD[0],SPREAD[1])
    p.pitch_scale=randf_range(.96,1.04)
    if n in ["Bee","Fly"]:fly(p,k.from)
    if mute:
        p.queue_free()
        return p
    if k.has("sing"):
        var full=p.volume_linear
        p.volume_linear=0.
        p.play(randf()*p.stream.get_length())
        var song=p.create_tween()
        song.tween_property(p,"volume_linear",full,k.get("ease",EASE))
        song.tween_property(p,"volume_linear",0.,k.get("ease",EASE)).set_delay(randf_range(k.sing[0],k.sing[1]))
        song.tween_callback(p.queue_free)
    else:
        p.finished.connect(p.queue_free)
        p.play()
    return p

# He calls the cow.
func summon(at):
    heard.emit("Summon",at)
    if mute:return
    var p=source("Whistle",CALLS.Whistle,preload("res://sound/farm/whistle_4.wav"),at)
    p.finished.connect(p.queue_free)
    p.play()

func side(at):
    var d=at-game.player.global_position
    return atan2(d.x,-d.z)

func place(from):
    var off=Vector3(randf_range(-SHIFT,SHIFT),0.,randf_range(-SHIFT,SHIFT))
    match from:
        "sky":return game.player.global_position+around(randf_range(12.,40.))+Vector3.UP*24.
        "tree":return trees.pick_random().global_position+off+Vector3.UP*randf_range(3.5,6.) if randf()<.8 else LOOPS.Leaves.at[0]
        "father":return FATHER.pick_random()+off*.4
        "roof":return Vector3(randf_range(barn.position.x,barn.end.x),barn.end.y,randf_range(barn.position.z,barn.end.z))
        "wood":return around(70.)+Vector3.UP*8.
        "flowers":return middle(FLOWERS.pick_random())
        "village":return VILLAGE+off
        "apple":return Vector3(LOOPS.Leaves.at[0].x,.1,LOOPS.Leaves.at[0].z)+off*.6
        # The barn or the platform.
        "boards":return place("roof") if randf()<.5 else game.herd.station+Vector3(randf_range(-1.,8.),.4,0.)
        "flies":
            # Round a cow on the platform, or in the barn.
            var held=game.herd.held.filter(func(j):return j>=0)
            return head(held.pick_random()) if held else Vector3(barn.get_center().x,1.6,barn.get_center().z)+off
        "grass":
            var at=game.player.global_position+around(randf_range(4.,13.))
            at.y=.1
            # Not inside the barn.
            return at if not within(at) else game.player.global_position+Vector3(-9.,.1,0.)
        "herd":
            # Every second moo is from the pastures around, or all of them would come from one side.
            if randf()<.5:return game.player.global_position+around(randf_range(26.,45.))+Vector3.UP*1.4
            return game.herd.get_child(randi()%game.herd.get_child_count()).global_position+Vector3.UP*1.4

func around(far):
    return Vector3.FORWARD.rotated(Vector3.UP,randf()*TAU)*far

func middle(path):
    var bed=game.get_node(path)
    return bed.global_transform*bed.mesh.get_aabb().get_center()

# A bee goes from one flower bed to another and hangs over it, a fly from cow to cow.
func fly(bee,from):
    var to=place(from)+Vector3(randf_range(-.6,.6),randf_range(.1,.5),randf_range(-.6,.6))
    var way=bee.create_tween().set_trans(Tween.TRANS_SINE)
    way.tween_property(bee,"position",to,maxf(1.5,bee.position.distance_to(to)/1.3))
    way.tween_callback(fly.bind(bee,from)).set_delay(randf_range(.5,3.))
