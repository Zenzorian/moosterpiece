extends SceneTree
# The names of the cows, scripts/petting.gd: one for each, another one in every language, and the hint says it whole to a player who
# looks at her.
const Settings=preload("res://scripts/settings.gd")
var failures=0
func _initialize():
    run.call_deferred()
func check(condition,msg):
    if not condition:
        failures+=1
        print("FAIL ",msg)

func run():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for n in [farm,farm.herd,farm.milking,farm.machines,farm.cats[0],farm.cats[1]]:n.set_process(false)
    var herd=farm.herd
    var player=farm.player
    var names=farm.petting.NAMES
    player.set_physics_process(false)
    check(names.size()==herd.SPOTS.size() and names[0]=="Рябину","Twenty names, the first is Рябина: %d"%names.size())
    check(not names.any(func(n):return n.begins_with("Зор")),"Nobody is called Зорька")
    var probe=preload("res://scripts/paper_button.gd").new()
    farm.hints.get_parent().add_child(probe)
    probe.key="E"
    for code in Settings.LANGUAGES:
        TranslationServer.set_locale(code)
        var said={}
        for n in names:
            check(code=="ru" or n in load("res://language/%s.po"%code).get_message_list(),"%s: no name for %s"%[code,n])
            for side in farm.petting.SIDES.values():
                probe.text=tr(side.hint)%tr(n)
                said[probe.text]=true
                check(tr(n) in probe.text and probe.get_minimum_size().x<farm.hints.size.x*.5,"%s: \"%s\" is too wide, %d"%[code,probe.text,probe.get_minimum_size().x])
        check(said.size()==names.size()*2,"%s: two cows have one name, or the verbs are one: %d"%[code,said.size()])
    TranslationServer.set_locale("ru")
    probe.free()
    # Every cow on the meadow is called by her own name when the player comes up to her side and looks at her.
    herd.grow(20)
    herd.pose(0.)
    var met={}
    for j in 20:
        var cow=herd.get_child(j)
        for side in [1.,-1.]:
            var place=cow.to_global(Vector3(-.1,0.,1.1*side))
            place.y=herd.ground(place)+.03
            var way=cow.global_position-place
            player.global_position=place
            player.rotation.y=atan2(-way.x,-way.z)
            player.eyes.rotation.x=-.12
            player.sight()
            for i in 2:await physics_frame
            var found=farm.petting.find()
            if found.get("j")!=j:continue
            met[j]=true
            check(farm.standing("")=="E   Погладить %s     "%names[j],"The hint beside cow %d: %s"%[j,farm.standing("")])
            break
    check(met.size()>=15,"Cows met on the meadow: %d"%met.size())
    print("Checked the names. Cows met: %d. Failures: %d"%[met.size(),failures])
    quit(0 if failures==0 else 1)
