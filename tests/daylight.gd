extends SceneTree
# Check the daylight clock independently of the GPU.
var failed=false
func _initialize():
    run.call_deferred()

func check(ok,message):
    if not ok:
        failed=true
        push_error(message)

func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    var light=farm.daylight_cycle
    var herd=farm.herd
    var sun=farm.sun
    var prev=sun.basis.z
    for i in 1001:
        var t=i*.001
        farm.daylight(t)
        check(sun.basis.z.angle_to(prev)<.01,"Jump in solar path at %s"%t)
        check(sun.basis.z.y>0. and sun.light_energy>0.,"No daylight")
        prev=sun.basis.z
    check(light.local_air.flies.visible and not light.local_air.dust.visible and not light.local_air.beams[0].visible,"Dusk")
    farm.daylight(.5)
    check(not light.local_air.flies.visible and light.local_air.dust.visible,"Noon")
    check(light.local_air.beams.all(func(b):return b.visible),"Sunbeams at noon")
    # A cow walks over the trail next to the player: one puff, and not another at once.
    var trail=Vector3(-13.6,0.,-6.2)
    farm.player.global_position=trail+Vector3(2.,0.,2.)
    herd.walk[0]=1.
    var puffs=[0]
    farm.effects.child_entered_tree.connect(func(n):if str(n.name).begins_with("hoof"):puffs[0]+=1)
    light.local_air.hoof(0,trail)
    light.local_air.hoof(0,trail)
    check(puffs[0]==1,"Dust under a hoof: %d"%puffs[0])
    var air=light.local_air
    air.active=true
    for f in air.flocks:
        var counts=[]
        for i in 12:
            f.rest=0.
            air.fly(f,.01)
            counts.append(f.node.multimesh.visible_instance_count)
            check(f.node.visible and f.node.position.y>10.,"Birds in the sky")
            for j in 42:
                if f.node.visible:air.fly(f,1.)
            check(not f.node.visible and f.rest>=f.kind.rest[0],"The sky rests after the birds")
        check(counts.min()>=f.kind.birds[0] and counts.max()<=f.kind.birds[1],"The size of a flock: %s"%[counts])
        check(f.kind.birds[1]==1 or counts.max()-counts.min()>3,"Wedges of different sizes: %s"%[counts])
    check(sun.directional_shadow_blend_splits,"A hard border of the shadow cascades on the trees")
    check(light.valley.get_shader_parameter("mist_amount")==0.,"Midday mist")
    farm.daylight(0.)
    check(light.valley.get_shader_parameter("mist_amount")>.0,"Dawn mist")
    herd.trips.fill(1.)
    light.update(60.)
    var earlier=light.phase
    check(is_equal_approx(earlier,1./3.),"First lap")
    herd.grow(15)
    light.update(.1)
    check(light.phase>=earlier,"Backwards after growth")
    herd.trips.fill(3.)
    light.update(.05)
    check(light.phase-earlier<.001,"Jump after growth")
    light.update(130.)
    check(is_equal_approx(light.phase,1.),"End of day")
    herd.dawn()
    var turn=light.sky.get_shader_parameter("day_turn")
    farm.day+=1
    light.update(.01)
    check(not is_equal_approx(light.sky.get_shader_parameter("day_turn"),turn),"The same clouds the next day")
    check(light.phase==0. and light.last_day==2,"Return to morning")
    light.original=true
    light.apply(.5)
    check(not light.local_air.dust.visible and not light.local_air.smoke.visible,"Preview effects")
    farm.free()
    print("Daylight checks: ","FAILED" if failed else "OK")
    quit(1 if failed else 0)
