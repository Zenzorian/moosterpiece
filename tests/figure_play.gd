extends SceneTree

# Play the game through the eyes of the stick figure: the camera is its head and follows every bend and nod of the body.
var farm=load("res://farm.tscn").instantiate()
var figure=preload("res://scripts/figure.gd").new()

func _initialize():
    start.call_deferred()

func start():
    root.add_child(farm)
    farm.add_child(figure)
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    figure.camera.make_current()
    process_frame.connect(follow)

func follow():
    figure.pose(farm.player,farm.milking.hands,farm.player.bow)
