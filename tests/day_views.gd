extends "res://tests/views.gd"

# The herd's day: grazing in the morning, the chute, the deck at midday, the far end of the barn, the orchard and the meadow in the evening.
var herd
var hold=0.
var t=0.

# One step of the day; the cow at the stool is released after three seconds.
func step():
    hold=hold+.05 if herd.at_stool>=0 else 0.
    herd.advance(.05,hold>3.)
    if hold>3.:hold=0.
    t+=.05

func until(done):
    while not done.call() and t<1200.:step()
    herd.pose(t)

func render():
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.day=2
    for floating in ["Milking/Hands","Player/Boots"]:farm.get_node(floating).hide()
    var cam=farm.get_node("Player/Eyes")
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Player").set_process_unhandled_input(false)
    herd=farm.get_node("Herd")
    herd.set_process(false)
    farm.set_process(false)
    farm.hints.text=""
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.daylight(.02)
    herd.pose(3.)
    await view(cam,"Morning",Vector3(-17.,1.87,-8.25),Vector3(-21.,.4,-10.4),62)
    until(func():return herd.phase[1]==herd.IN and herd.distance[1]>herd.ENTRY.x-herd.station.x+2.)
    farm.daylight(.08)
    await view(cam,"Chute",Vector3(-15.32,1.68,-5.31),Vector3(-26.,.5,-6.6),60)
    until(func():return herd.at_stool==3)
    farm.daylight(.5)
    await view(cam,"Midday",Vector3(-7.7,2.58,1.29),Vector3(-4.55,1.13,-5.82),47)
    until(func():return range(herd.get_child_count()).any(func(j):return herd.phase[j]==herd.OUT and absf(herd.route[j].sample_baked(herd.distance[j]).x-herd.EXIT.x-.38)<.15))
    farm.daylight(.6)
    await view(cam,"BarnExit",Vector3(16.98,1.63,-3.5),Vector3(12.63,1.61,-5.97),58)
    until(func():return range(herd.get_child_count()).any(func(j):return herd.phase[j]==herd.OUT and absf(herd.route[j].sample_baked(herd.distance[j]).x+1.)<.2))
    farm.daylight(.85)
    await view(cam,"OrchardTrail",Vector3(-6.7,1.68,-14.22),Vector3(.7,1.42,-14.96),58)
    until(func():return herd.noon)
    farm.daylight(.97)
    await view(cam,"Evening",Vector3(-17.,1.87,-8.25),Vector3(-21.,.4,-10.4),62)
    quit()
