extends "res://tools/vessels.gd"
# The bell beside the west ramp that calls the herd: the post with its arm, the shell and the rope with the clapper, three pieces. The shell
# and the rope hang from 0, scripts/bell.gd turns them there and knows how long the rope is. Pack the files with tools/pack.gd.
const PARTS={"post":"bell_post","shell":"bell_shell","rope":"bell_rope"}

func post():
    plank(Vector3(0.,-.06,0.),Vector3(0.,.07,0.),.27,.27,Color("a9a39a"),Z,4.)
    plank(Vector3(0.,.07,0.),Vector3(0.,2.16,0.),.13,.13,WOOD,Z)
    plank(Vector3(-.105,2.175,0.),Vector3(.105,2.175,0.),.21,.04,CREAM*.93)
    plank(Vector3(-.09,2.,0.),Vector3(.62,2.,0.),.085,.1,WOOD*1.06)
    plank(Vector3(.045,1.60,0.),Vector3(.345,1.965,0.),.07,.07,WOOD*.94,Z)
    for side in [-1.,1.]:
        for at in [Vector3(-.03,1.985,0.),Vector3(.03,2.015,0.)]:stud(at+Z*side*.065,Z*side,.016,.014,DARK)
    # The strap over the arm that holds the bell.
    plank(Vector3(.5,2.054,-.05),Vector3(.5,2.054,.05),.05,.008,DARK,U,4.)
    for side in [-1.,1.]:plank(Vector3(.5,2.058,side*.047),Vector3(.5,1.925,side*.047),.05,.008,DARK,Z,4.)
    rod(Vector3(.5,1.93,-.058),Vector3(.5,1.93,.058),.011,.011,GOLD,8,4.)

func shell():
    var inside=GOLD*.42
    turned(up([[.012,.014,DARK],[-.040,.014,DARK],[-.040,.030,DARK],[-.052,.034,GOLD],[-.060,.062,GOLD],[-.075,.078,GOLD],[-.110,.084,GOLD],[-.170,.090,GOLD],
        [-.176,.095,GOLD*.86],[-.186,.095,GOLD],[-.192,.092,GOLD],[-.225,.106,GOLD],[-.250,.128,GOLD],[-.262,.130,GOLD],[-.264,.120,GOLD]]),24)
    turned(up([[-.264,.120,GOLD],[-.250,.112,inside],[-.190,.082,inside],[-.080,.070,inside],[-.064,0.,inside]]),24,1.,true)

func rope():
    turned(up([[-.045,.007,DARK],[-.205,.007,DARK],[-.212,.020,DARK],[-.228,.032,DARK],[-.246,.032,DARK],[-.262,.020,DARK],[-.268,.0,DARK]]),10)
    var hemp=Color("d8b67a")
    turned(up([[-.262,0.,hemp],[-.262,.018,hemp],[-.285,.018,hemp],[-.292,.0105,hemp],[-.640,.0105,hemp],[-.646,.0175,WOOD],[-.652,.021,WOOD],[-.700,.024,WOOD],[-.748,.021,WOOD],[-.754,.0175,WOOD],
        [-.758,.0105,hemp],[-.772,.021,hemp],[-.792,.021,hemp],[-.802,.012,hemp],[-.850,.020,hemp*.9],[-.852,0.,hemp*.8]]),10)

func _initialize():
    var status=OK
    for what in PARTS:
        tris=0
        start(what)
        call(what)
        finish()
        print("%s: %d triangles, %s"%[what,tris,item.mesh.get_aabb()])
        var err=ResourceSaver.save(item.mesh,"res://meshes/%s.res"%PARTS[what],ResourceSaver.FLAG_COMPRESS)
        if err!=OK:status=err
    yard.free()
    quit(status)
