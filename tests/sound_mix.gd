extends SceneTree
# Listens to the running farm in real time: godot --headless -s res://tests/sound_mix.gd -- --sound [seconds] [x z yaw] [out.wav] [bus]
# Writes what the player hears there and prints how loud the left and the right ear are. With a bus only that one sounds,
# a deed is done again and again.
func _initialize():
    run.call_deferred()

func run():
    var a=OS.get_cmdline_user_args()
    a.remove_at(a.find("--sound"))
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.player.set_process_unhandled_input(false)
    if a.size()>3:
        farm.player.global_position=Vector3(float(a[1]),.03,float(a[2]))
        farm.player.rotation.y=deg_to_rad(float(a[3]))
    if a.size()>5:for i in range(1,AudioServer.bus_count):AudioServer.set_bus_mute(i,not AudioServer.get_bus_name(i) in ["Farm",a[5]])
    var tape=AudioEffectRecord.new()
    AudioServer.add_bus_effect(0,tape)
    await create_timer(4.5).timeout
    # One of each, so a short tape has them all.
    if a.size()>5 and farm.get_node("Sound").CALLS.has(a[5]):for i in 6:farm.get_node("Sound").call_out(a[5])
    tape.set_recording_active(true)
    var sound=farm.sound
    if a.size()>5 and (sound.DEEDS.has(a[5]) or sound.POURS.has(a[5])):
        # What is done, again and again: at the hands, at the feet or three metres away.
        var at=farm.player.global_position-farm.player.basis.z*(3. if a[5] in ["HoofGrass","HoofWood","HoofBarn","Bell","Hum","Graze"] else .8)+Vector3.UP*(0. if a[5].begins_with("Step") or a[5].begins_with("Hoof") else 1.)
        var end=sound.clock+float(a[0])
        while sound.clock<end:
            if sound.POURS.has(a[5]):sound.run(a[5],at)
            elif sound.clock-sound.said.get(a[5],-9.)>sound.deeds[a[5]].get_stream(0).get_length():sound.play(a[5],at)
            await process_frame
    else:await create_timer(float(a[0]) if a else 10.).timeout
    tape.set_recording_active(false)
    var wav=tape.get_recording()
    if a.size()>4:wav.save_to_wav(a[4])
    var sum=[0.,0.]
    var data=wav.data
    for i in range(0,data.size()-3,4):
        for k in 2:sum[k]+=pow(data.decode_s16(i+2*k)/32768.,2.)
    if AudioServer.get_bus_volume_db(0)!=0.:push_error("The farm did not come in: %.1f dB"%AudioServer.get_bus_volume_db(0))
    print("left %.1f dB, right %.1f dB"%[10.*log(sum[0]*4./data.size()+1e-10)/log(10.),10.*log(sum[1]*4./data.size()+1e-10)/log(10.)])
    farm.free()
    quit()
