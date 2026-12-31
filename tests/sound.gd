extends SceneTree
# The music goes round without a gap or a click: plays it past the end faster than real time. Every sound of the farm has its own
# volume and stands in the world. tests/sound_mix.gd listens to them.
var failures=0
var tally=[]

func _initialize():
    run.call_deferred()

func check(ok,text):
    if ok:return
    failures+=1
    push_error(text)

func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    await process_frame
    var music=farm.get_node("Sound/Music")
    check(music.stream.loop,"The music loops")
    check(music.playing or DisplayServer.get_name()=="headless","The music plays")
    var long=music.stream.get_length()
    check(absf(long-512.)<.001,"Eight pieces of 64 s: %.3f"%long)
    var play=music.stream.instantiate_playback()
    play.start(long-3.)
    var last=Vector2.ZERO
    var at=0
    var joint=0.
    var usual=0.
    var quiet=0
    var worst=0
    var rate=AudioServer.get_mix_rate()
    while at<rate*6.:
        for v in play.mix_audio(1.,4096):
            at+=1
            var step=(v-last).length()
            last=v
            quiet=quiet+1 if v.length()<.00001 else 0
            if at<rate:continue
            worst=maxi(worst,quiet)
            if absf(at/rate-3.)<.05:joint=maxf(joint,step)
            else:usual=maxf(usual,step)
    check(play.get_loop_count()==1,"Went round once")
    check(worst<rate*.002,"No gap: %d silent samples"%worst)
    check(joint<=usual,"No click where it goes round: %.4f, usual %.4f"%[joint,usual])
    play=null
    sounds(farm)
    await deeds(farm)
    farm.free()
    print("Checked the music. Sides %s. Step where it goes round %.4f, usual %.4f, silent %d. Failures: %d"%[tally,joint,usual,worst,failures])
    quit(1 if failures else 0)

func sounds(farm):
    var sound=farm.get_node("Sound")
    check(AudioServer.get_bus_index("Music")>0 and sound.music.bus=="Music","The music has its own volume")
    for n in sound.LOOPS.keys()+sound.CALLS.keys():
        var bus=AudioServer.get_bus_index(n)
        check(bus>0 and AudioServer.get_bus_send(bus)==("Farm" if n!="Radio" else "Music"),"%s has its own volume"%n)
    for n in sound.loops:
        for p in sound.loops[n]:check(p.bus==n and (p.stream.loop_mode if p.stream is AudioStreamWAV else p.stream.loop) and not p.stream.instantiate_playback()==null,"%s goes on"%n)
    sound._process(0.)
    var feet=farm.player.global_position
    check(sound.loops.Wind[0].global_position.x<feet.x-5. and sound.loops.Wind[1].global_position.x>feet.x+5.,"Wind on both sides of the player")
    for n in sound.CALLS:
        for i in 20:
            var p=sound.call_out(n)
            check(p.bus==n and p.stream and p.global_position.y>.05 and p.global_position.length()<90.,"%s calls from the farm: %s"%[n,p.global_position])
            check(p.volume_db>=sound.SPREAD[0]-.01 and p.volume_db<=sound.SPREAD[1]+.01,"%s has a loudness of its own"%n)
            if n in ["Sparrow","Dove"]:check(p.global_position.y>4. and p.global_position.x>0.,"%s sits on the barn"%n)
        sound.wait[n]=.01
    sound._process(.02)
    for n in sound.CALLS:check(sound.wait[n]>=sound.CALLS[n].every[0],"%s rests before it calls again"%n)
    # One after another they come from different sides, and all sides get some.
    var turn=0.
    var sides=[0,0,0,0]
    for i in 1600:
        var was=sound.last
        sound.call_out(sound.CALLS.keys().pick_random())
        turn+=absf(angle_difference(was,sound.last))/1600.
        sides[int(fposmod(sound.last,TAU)/TAU*4.)%4]+=1
    check(rad_to_deg(turn)>80.,"The next voice comes from another side: %.0f degrees"%rad_to_deg(turn))
    tally=sides
    check(sides.min()>120,"Voices from all sides: %s"%[sides])

# What the player and the cows do: every sound has its files and its volume, and the ground makes the steps.
func deeds(farm):
    var sound=farm.sound
    for n in sound.DEEDS.keys()+sound.POURS.keys():
        var bus=AudioServer.get_bus_index(n)
        check(bus>0 and AudioServer.get_bus_send(bus)=="Farm","%s has its own volume"%n)
    for n in sound.CUES:
        var p=sound.cues[n]
        check(AudioServer.get_bus_index(n)>0 and p.bus==n and AudioServer.get_bus_send(AudioServer.get_bus_index(n))=="Menu","%s has its own volume"%n)
        check(p.stream.get_stream(0) and p.stream.get_stream(0).get_length()<4. and p.can_process(),"%s is there"%n)
    # The buttons and Esc are heard also while the menu stops the game.
    var cues=[]
    var note=func(n,_at):cues.append(n)
    sound.heard.connect(note)
    farm.pause.toggle()
    for n in sound.CUES:check(sound.cues[n].can_process(),"%s is heard on Esc"%n)
    var b=preload("res://scripts/paper_button.gd").new()
    root.add_child(b)
    b.mouse_entered.emit()
    b.pressed.emit()
    b.disabled=true
    b.mouse_entered.emit()
    b.free()
    farm.pause.toggle()
    check(cues==["Away","Hover","Press","Away"],"The menu is heard: %s"%[cues])
    # The pencil does not begin again while it is heard, and only a sheet that was not there rustles.
    cues.clear()
    farm.pause.options.sliders.music.value=.3
    farm.pause.options.sliders.music.value=.4
    farm.hints.text="R   Полить цветы"
    farm.hints.text="R   Поставить ведро"
    check(cues==["Pencil","Slip"],"The slider and a new hint: %s"%[cues])
    # A skill that is too dear or closed, one that can be bought, and the sheet itself.
    cues.clear()
    var up=farm.upgrades
    up.toggle()
    var click=InputEventMouseButton.new()
    click.button_index=MOUSE_BUTTON_LEFT
    click.pressed=true
    var key=up.SKILLS.keys().filter(func(k):return up.price(k)>0 and up.open(k))[0]
    click.position=up.menu.corner+up.menu.cell(key)*up.menu.K
    farm.money=0
    up.menu._gui_input(click)
    farm.money=up.price(key)
    up.menu._gui_input(click)
    farm.money=0
    up.toggle()
    check(cues==["SheetOpen","Denied","Press","SheetClose"],"The sheet is heard: %s"%[cues])
    sound.heard.disconnect(note)
    for n in sound.deeds:
        var all=sound.deeds[n]
        check(all.streams_count==sound.DEEDS[n].files and all.playback_mode==AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS,"%s has another file each time"%n)
        for i in all.streams_count:
            var s=all.get_stream(i)
            check(s and not s.loop and s.get_length()<3.,"%s is short"%n)
    for place in [[Vector3(-8.39,.56,-5.9),"Wood"],[Vector3(-12.,.35,-5.9),"Wood"],[Vector3(5.,0.,-5.75),"Barn"],[Vector3(-6.,0.,3.),"Earth"],[Vector3(-12.,0.,3.),"Grass"]]:
        check(sound.ground(place[0])==place[1],"%s is %s, not %s"%[place[0],place[1],sound.ground(place[0])])
    var heard=[]
    sound.heard.connect(func(n,_at):heard.append(n))
    # A walk over the lawn: the boots are heard at their own beat.
    farm.player.set_physics_process(false)
    farm.player.global_position=Vector3(-14.,.03,0.)
    for i in 10:await physics_frame
    heard.clear()
    for i in 180:
        farm.player.velocity=Vector3(0.,0.,2.65)
        farm.player.global_position.z+=2.65/60.
        await physics_frame
    var steps=heard.filter(func(n):return n.begins_with("Step"))
    check(steps.size()>=6 and steps.size()<=8 and steps.count("StepGrass")>=5,"Steps in 3 s on the lawn: %s"%[steps])
    # A jet is heard once: on the steel first, in the milk later.
    farm.player.velocity=Vector3.ZERO
    var m=farm.milking
    farm.player.seated=true
    while farm.herd.at_stool<0:farm.herd.advance(.05,false)
    farm.herd.pose(0.)
    for full in [false,true]:
        for n in [farm.herd,farm.machines,farm.moves]:n.set_process(false)
        m.set_process(false)
        m.pail=m.capacity*float(full)*.6
        m.head[0]=0.
        sound.clock+=1.
        heard.clear()
        for i in 12:
            m.jet[0]=.05
            m.pour(1./60.)
        check(heard==["SquirtFull" if full else "SquirtEmpty"],"One jet, one sound: %s"%[heard])
    # Nobody hears a hoof far away.
    heard.clear()
    sound.play("HoofGrass",farm.player.global_position+Vector3.RIGHT*60.)
    check(heard.is_empty(),"A far hoof is silent")
    sound.run("Tank",farm.player.global_position)
    for i in 10:
        sound.run("Tank",farm.player.global_position)
        sound._process(1./60.)
    check(sound.pours.Tank.volume_linear==1.,"The milk runs")
    for i in 10:sound._process(1./60.)
    check(sound.pours.Tank.volume_linear==0. and sound.pours.Watering.volume_linear==0.,"The milk has run out")
    # A run is heard in the breath after a while, a walk is not, and a rest calms it.
    farm.player.seated=false
    for a in [[4.5,8.,1.,0.],[0.,1.,0.,1.],[0.,6.,0.,0.],[2.65,8.,0.,0.]]:
        farm.player.velocity=Vector3(0.,0.,a[0])
        for i in roundi(a[1]*60.):sound._process(1./60.)
        check(sound.pours.Jog.volume_linear==a[2] and sound.pours.Pant.volume_linear==a[3],"The breath at %.2f m/s: %.1f, %.1f"%[a[0],sound.pours.Jog.volume_linear,sound.pours.Pant.volume_linear])
    farm.player.velocity=Vector3.ZERO
    farm.player.seated=true
    # The cooler hums once it is there.
    farm.machines.advance(0.)
    check(not sound.said.has("Cooler"),"No cooler yet")
    farm.machines.care[3]=true
    farm.machines.advance(0.)
    check(sound.said.get("Cooler")==sound.clock and sound.pours.Cooler.position.distance_to(farm.tank.global_position)<2.,"The cooler at the tank")
    farm.machines.care[3]=false
    # Two brushes at once: the nearest is heard, whichever comes first.
    var feet=farm.player.global_position
    for order in [[1.,5.],[5.,1.]]:
        sound.clock+=1.
        for d in order:sound.run("Washer",feet+Vector3.RIGHT*d)
        check(is_equal_approx(sound.pours.Washer.position.distance_to(feet),1.),"The nearest brush: %s"%[order])
    # In the barn there is another air, and the wind stays outside.
    farm.player.global_position=Vector3(5.,.03,-5.75)
    for i in 60:sound._process(1./60.)
    var wind=sound.loops.Wind[0].volume_db
    check(sound.loops.Barn[0].volume_linear==1.,"The air of the barn")
    farm.player.global_position=Vector3(-14.,.03,0.)
    for i in 60:sound._process(1./60.)
    check(sound.loops.Barn[0].volume_linear==0. and sound.loops.Wind[0].volume_db>wind+8.,"Outside is the wind")
    # The wireless plays once it is bought. In the barn the other music is silent, outside the wireless is faint.
    for own in [false,true]:
        farm.herd.music=own
        for place in [Vector3(5.,.03,-5.75),Vector3(-14.,.03,0.)]:
            farm.player.global_position=place
            for i in 60:sound._process(1./60.)
            var radio=sound.loops.Radio[0]
            check((sound.mute or radio.stream_paused!=own) and sound.music.volume_linear==(0. if own and place.x>0. else 1.),"The music at %s with the wireless %s: %.2f"%[place,own,sound.music.volume_linear])
            check(is_equal_approx(radio.volume_db,0. if place.x>0. else -sound.MUFFLE),"The wireless at %s: %.1f dB"%[place,radio.volume_db])
    check(sound.within(sound.LOOPS.Radio.at[0]) and sound.loops.Radio[0].can_process(),"The wireless is in the barn")
    farm.herd.music=false
    # Now and then a cow on the meadow takes a bite and a drop falls into the trough.
    heard.clear()
    farm.player.global_position=farm.herd.get_child(farm.herd.phase.find(farm.herd.MEADOW)).global_position+Vector3.RIGHT*3.
    for i in 6000:sound._process(1./60.)
    farm.player.global_position=farm.trough.global_position+Vector3.RIGHT*2.
    for i in 6000:sound._process(1./60.)
    # A cow on the platform breathes beside the player.
    for i in 40:farm.herd.advance(.05,false)
    farm.player.global_position=sound.head(farm.herd.at_stool)
    for i in 6000:
        farm.herd.clock+=1./60.
        sound._process(1./60.)
    for n in ["Graze","Drip","Breath","Tail"]:check(heard.count(n)>3 and heard.count(n)<100,"%s now and then: %d in 300 s"%[n,heard.count(n)])
