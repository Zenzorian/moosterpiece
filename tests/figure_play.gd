extends SceneTree

# Play the game through the eyes of the stick figure: the camera is its head and follows every bend and nod of the body.
var farm=load("res://farm.tscn").instantiate()
var figure=preload("res://scripts/figure.gd").new()
var bow=0.

func _initialize():
    start.call_deferred()

func start():
    root.add_child(farm)
    farm.add_child(figure)
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    figure.camera.make_current()
    process_frame.connect(follow)

func follow():
    var dt=root.get_process_delta_time()
    # She leans to the udder on the stool. The hips do not follow each of the long quick steps of the boots.
    bow=move_toward(bow,.7 if farm.player.seated else 0.,dt*1.2)
    figure.pose(farm.player,farm.milking.hands,bow,0.,1.-exp(-dt*3.))
