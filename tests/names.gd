extends SceneTree
# The names of the cows: one for each, in every language another one and never the wrong one of the father. The slates of the barn show
# who stands there, through a round of twenty cows and at night.
const Names=preload("res://scripts/names.gd")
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
    for n in [farm,farm.herd,farm.milking,farm.machines,farm.names]:n.set_process(false)
    var herd=farm.herd
    var names=farm.names
    check(Names.NAMES.size()==herd.SPOTS.size() and Names.NAMES[0]=="Рябина","Twenty names, the first is Рябина: %d"%Names.NAMES.size())
    # The daisy, as each language calls it.
    var wrong=RegEx.create_from_string("(?i)ромашк|daisy|c(h)?amomile|margarita|manzanilla|菊|डेज़ी|बबून|أقحوان|بابونج")
    for code in Settings.LANGUAGES:
        TranslationServer.set_locale(code)
        var said={}
        for n in Names.NAMES:
            said[tr(n)]=true
            check(code=="ru" or n in load("res://language/%s.po"%code).get_message_list(),"%s: no name for %s"%[code,n])
            check(wrong.search(tr(n))==null,"%s: nobody is called %s"%[code,tr(n)])
        check(said.size()==Names.NAMES.size(),"%s: two cows have one name"%code)
        # On the slates, with the first nine at home.
        herd.grow(20)
        herd.asleep=true
        names._process(0.)
        for s in herd.STALLS:
            var label=names.chalk[s]
            var wide=label.font.get_string_size(tr(label.text),HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x*label.pixel_size
            check(label.text==Names.NAMES[s] and wide<=names.ROOM+.001 and label.pixel_size*label.font_size>.07,"%s: %s on slate %d, %.2f m wide, %.3f m tall"%[code,tr(label.text),s,wide,label.pixel_size*label.font_size])
        herd.asleep=false
    TranslationServer.set_locale("ru")
    # Every cow finds her name over her stall, and a free stall has none.
    var seen={}
    var places={}
    for i in 40000:
        herd.advance(.05,herd.at_stool>=0)
        if i%20:continue
        names._process(0.)
        for s in herd.STALLS:
            var here=range(20).filter(func(j):return herd.stall[j]==s and herd.phase[j] in [herd.IN,herd.STALL])
            check(names.chalk[s].text==(Names.NAMES[here[0]] if here else ""),"Slate %d says \"%s\" for %s"%[s,names.chalk[s].text,here])
            if here:
                seen[here[0]]=true
                places[s]=places.get(s,{})
                places[s][here[0]]=true
        if failures>5 or seen.size()==20 and herd.lap>0:break
    check(places.values().any(func(p):return p.size()>1),"More than one cow has stood in one stall")
    print("Slates: %d cows seen, by stall %s"%[seen.size(),places.values().map(func(p):return p.size())])
    print("Checked the names. Failures: ",failures)
    quit(0 if failures==0 else 1)
