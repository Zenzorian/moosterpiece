extends MeshInstance3D
# The apron of the mother on a nail in the barn. After the second letter the girl may put it on or take it for her brushes, once: a choice
# of story.gd. The cloth is made here, for the finale too.
const NAIL=Vector3(2.6,1.74,-3.72)
const LINEN=Color("f6e8c8")
const BLUE=Color("5f83a8")
# Metres: from the nail to the bib, from there to the hem, half the width at the top, at the waist and at the hem.
const STRAP=.17
const LONG=.86
const HALF=[.115,.215,.25]
const ROWS=16
const COLS=14

@onready var game=get_parent()

func _ready():
    mesh=cloth()
    material_override=preload("res://shaders/brush.tres")
    hang()

func hang():
    global_transform=Transform3D(Basis(Vector3.UP,PI*.5),NAIL)

# A point of the cloth: u from -1 to 1 across, v from 0 at the bib to 1 at the hem.
static func at(u,v):
    var wide=lerpf(HALF[0],HALF[1],smoothstep(.16,.36,v)) if v<.36 else lerpf(HALF[1],HALF[2],(v-.36)/.64)
    # It hangs by the bib: the sides sink and the skirt falls in folds.
    var fold=.024*smoothstep(.2,1.,v)*(sin(u*7.+1.1)+.45*sin(u*15.+v*2.))
    return Vector3(u*wide*(1.-.1*v),-STRAP-v*LONG-.045*u*u*smoothstep(.2,.5,v),.03+fold+.012*(1.-u*u))

# paint: a colour for a spot, it gets the point and the colour of the linen there.
static func cloth(paint=func(_u,_v,c):return c):
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var strip=func(points,colour):
        for i in points.size()-1:
            var side=(points[i+1]-points[i]).cross(Vector3.BACK).normalized()*.009
            for p in [points[i]-side,points[i+1]+side,points[i]+side,points[i]-side,points[i+1]-side,points[i+1]+side]:spot(tool,p,colour)
    for i in ROWS:for j in COLS:
        for c in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
            var v=float(i+c[0])/ROWS
            var u=float(j+c[1])/COLS*2.-1.
            var edge=v>.93 or v<.03
            var pale=LINEN.darkened(.05*sin(u*23.)*sin(u*23.))
            spot(tool,at(u,v),paint.call(u,v,BLUE if edge else pale))
    # The pocket with its blue rim, and a patch the mother has sewn on.
    for part in [[-.42,.5,.46,.66,LINEN.darkened(.1),.007],[-.42,.5,.44,.475,BLUE,.009],[.2,.52,.76,.86,Color("c9a06a"),.006]]:
        for i in 4:for c in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
            spot(tool,at(lerpf(part[0],part[1],(i+c[1])/4.),lerpf(part[2],part[3],c[0]))+Vector3.BACK*part[5],part[4])
    # The strap over the nail, the ties at the waist.
    strip.call([at(-.94,0.),Vector3(-.03,-.03,.02),Vector3(0.,.006,.018),Vector3(.03,-.03,.02),at(.94,0.)],BLUE)
    for side in [-1.,1.]:strip.call([at(side,.36),at(side,.36)+Vector3(.03*side,-.12,.01),at(side,.36)+Vector3(.012*side,-.33,.0)],BLUE)
    tool.index()
    tool.generate_normals()
    return tool.commit()

static func spot(tool,p,colour):
    tool.set_color(colour)
    tool.set_uv(Vector2.ZERO)
    tool.set_uv2(Vector2.ZERO)
    tool.set_smooth_group(0)
    tool.add_vertex(p)

# Both hands take it by the bib. Worn it goes up over the head, for the brushes it is folded and carried off under the arm.
func take(way):
    var hold=func(i):game.milking.hands.fist(i,corner(i),-(global_basis.y.normalized()+global_basis.z.normalized()*.8).normalized())
    var from=global_transform
    game.moves.play([{time=.7,stand=NAIL+Vector3(.55,0.,0.),face=NAIL+Vector3.DOWN*.3,reach=[corner(0),corner(1)],grip=[hold,hold]},
        {time=1.1 if way=="farm" else .9,face=NAIL+Vector3.DOWN*.45,grip=[hold,hold],each=func(u):carry(from,way,u),end=func():game.story.choices.apron=way},
        {time=.4,back=true,free=true}])
    game.sound.play("Cloth",NAIL)

func corner(i):
    return to_global(at(i*2.-1.,.04)+Vector3.BACK*.01)

func carry(from,way,u):
    var player=game.player
    var body=player.global_basis
    var chest=player.to_global(player.chest())
    # Off the nail first, then up over the eyes or down to the hip.
    var off=from.translated(from.basis.z*.1+Vector3.UP*.06)
    var goal=Transform3D(body.rotated(body.x,-.7),chest+body*Vector3(0.,.5,-.2)) if way=="farm" else Transform3D(body.scaled_local(Vector3(1.,.3,1.)),chest+body*Vector3(0.,-.32,-.36))
    global_transform=from.interpolate_with(off,smoothstep(0.,.25,u)).interpolate_with(goal,smoothstep(.2,1.,u))

func _process(_dt):
    visible=game.moves.busy() or not game.story.choices.has("apron")
