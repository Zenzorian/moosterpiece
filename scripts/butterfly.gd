extends Node3D
# Local figure eight with a second slower drift along the border.
@export var phase=0.
var time=0.
@onready var wings=[$Left,$Right]
func _process(delta):
    time+=delta
    var t=time*.78+phase
    var drift=.72*sin(t)+.28*sin(2.17*t)
    var h=.21*sin(1.34*t)+.088*cos(4.12*t)
    var direction=Vector3(.72*cos(t)+.608*cos(2.17*t),.28*cos(1.34*t),.776*cos(1.94*t))
    var center=Vector3(drift,h,.4*sin(1.94*t))
    var transform_local=Basis.looking_at(direction.normalized(),Vector3.UP)
    var beat=.41+.95*sin(t*44.+1.9*sin(3.2*t))
    $Body.transform=Transform3D(transform_local,center)
    for i in 2:
        wings[i].transform=Transform3D(transform_local*Basis(Vector3.BACK,beat*(1. if i else -1.)),center)
