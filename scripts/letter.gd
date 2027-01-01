extends Control
# The post of the evening: a postcard lies on the desk with an envelope clipped behind it, from the school there is only an envelope. Both
# hands lift it. E plays one long movement: the envelope comes out from behind the card, a finger goes under the flap and throws it back, two
# fingers push the letter up, the hand takes it by its edge and draws it out, and opens it. Then the text stands on the paper in
# letters as sharp as those of the menu. Nothing gets past it but R, and the answers under it if it asks.
# Where the paper is and what the hands do are functions of the time alone: the paper has its place, and a hand holds a place on the paper.
# tests/letter.gd measures that no finger goes through it. What came is in story.gd, evening.gd calls advance().
const Paper=preload("res://scripts/paper_button.gd")
const INK=Color("2c3f63")
const SHEET=Color("f3e9d2")
# The envelope of the father, its inside and the stripes of the air mail, and the one of the school, whose picture is its other side.
const AIR=[Color("d3dfe2"),Color("8ea9b8"),[Color("b8452f"),Color("35608f")]]
const PLAIN=[Color("f1ead2"),Color("cbb591"),[]]
# In metres: the card, the envelope around it and the open sheet. Folded across it is as large as the card.
const CARD=Vector2(.18,.1272)
const ENVELOPE=Vector2(.192,.1357)
const SHEET_=Vector2(.18,.2544)
const HALF=Vector2(SHEET_.x,SHEET_.y*.5)
# From the back of the envelope to the pocket, where the letter lies between them, and how thick a sheet is.
const DEEP=.0018
const THIN=.0002
# How far down the pocket is cut out and the flap reaches, half its width there and at its tip.
const CUT=.062
const FLAP=.076
const TIP=[.016,.007]
# How far the flap is turned up: closed, with the fingertip under it, thrown back, on the desk.
const HINGE=[.004,.26,4.1,3.09]
# Before the eyes the paper has its back to the lamp: so much brighter it is there.
const BRIGHT=1.35
# Where the post, the envelope at work and the open sheet are, seen from the eyes when they rest at LEVEL, and how the first two are tilted.
const LEVEL=-.3
const SEEN=Vector3(0.,.006,-.32)
const LEANS=Vector3(-.12,0.,.015)
const WORK=Vector3(-.012,-.012,-.385)
const TILT=Vector3(-.2,.05,.06)
const HELD=Vector3(0.,.0151,-.373)
# How far the view closes in on them.
const CLOSE=40.
# On the desk: the card goes to the left of the sheet, the envelope before it.
const ASIDE=Transform3D(Basis(Vector3.UP,.2),Vector3(-.32,.001,-.105))
const EMPTY=Transform3D(Basis(Vector3.UP,.3),Vector3(-.375,.003,.02))
# The halves never lie quite flat again, in radians. The crease: metres from it and how light the paper is there, above and below it.
const FOLD=.06
const CREASE=[[0.,.62,.74],[.0007,.8,1.],[.004,.9,1.],[.016,.965,1.],[HALF.y,1.,1.]]
# Where the hands take the paper, metres from its edge to the middle of the thumb, and where the leaf is lifted, metres from the fold.
const GRASP=.019
# The arms come from below: so steep the fingers go up behind the paper.
const AIM=1.05
const LOW=-.034
# By the side the edge is between the thumb and the palm: there they come more from the side.
const SIDE=.45
# So far behind the paper the fingers of the left hand come while the right one still holds it.
const UNDER=.019
const EDGE=.0145
const NIPPED=.01
const LEAF=.091
# Metres: how far the envelope slides out, the fingers push the letter up and the hand draws it out.
const SLIDE=.1
const PUSH=.085
const DRAW=.066
# Seconds: the look goes down to the desk, the hands take the card, the sheet goes back.
const LOOK=[1.,2.6]
# It is set on its near edge, so steep, before it rises.
const STAND=[.42,1.]
const STEEP=.9
const TAKE=1.85
const DOWN=1.8
const FALLS=[1.31,1.5]
# After R, from and to: the envelope of the father slides out from under the clip, the card goes to the desk, the envelope before her. The
# one of the school turns its flap to her instead.
const SLIP=[.15,.95]
const LAID=[.8,1.75]
const NEAR=[.95,2.]
const TURN=[.35,1.4]
# After HANDED, when the left hand has the envelope, by the father and by the school, both go the same way: the flap gapes, goes up, the
# letter is pushed up, drawn out, comes before the eyes, the empty envelope goes to the desk, the letter opens and comes to rest.
const HANDED=[2.6,1.8]
const GAPE=[.3,.65]
const LIFT=[.72,1.7]
const PUSHED=[1.95,2.45]
const PULL=[3.05,3.9]
const FREE=[3.75,4.6]
const GONE=[3.8,4.7]
# The left hand takes the letter over, only then the right one lets go of it and opens it.
const OVER=5.5
const OPEN=[6.25,7.25]
const STILL=7.55
# How far the envelope is tilted to the hand that draws the letter out.
const ROLL=-.3
# So long nobody can go on: whoever still presses E from the flight has not looked at it.
const LEAST=1.6
const EASE=.5
# The text on the sheet, shares of its size, and the letters, as large as they fit.
const MARGIN=Vector2(.09,.07)
const LARGE=36
const SMALL=18
const GAP=16
const LINE=56.
enum {LIES,TAKEN,CARD_,OPENS,READ,ANSWER,BACK,REST}

var evening
var game
var player
var hands
# See post() in story.gd.
var post
var step=LIES
var t=0.
# The place of the resting eyes. Seconds after E when both letters go the same way.
var view=Transform3D.IDENTITY
var handed=0.
# 0..1: how far the card is lifted and the movements after E have come.
var up=0.
var tipped=0.
var slip=0.
var laid=0.
var turned=0.
var near=0.
var gape=0.
var lift=0.
var pushed=0.
var pull=0.
var free_=0.
var gone=0.
var open=0.
# What each hand does in this step, one after the other: from, to, what it holds then, called with the hand and how far it is away from it,
# 0..1, and how far it goes round on its way, seen from the eyes.
var legs=[[],[]]
# How paper is bent: from which height of its mesh on and how much, see picture.gdshader.
var bends={}
# The card is null if there is only an envelope.
var card
var envelope=Node3D.new()
var flap
var halves=[]
var wide=0.
var text=Label.new()
var sign_=Label.new()
var row=HBoxContainer.new()
var remark=preload("res://scripts/voice.gd").new()
var hint=""
# The hands lie on the desk again and evening.gd may go on.
var done=false

func _ready():
    evening=get_parent()
    game=evening.game
    player=game.player
    hands=game.milking.hands
    post=game.story.post()
    wide=player.eyes.fov
    var look=player.eyes.rotation
    player.eyes.rotation=Vector3(LEVEL,0.,0.)
    player.sight()
    view=player.eyes.global_transform
    player.eyes.rotation=look
    player.sight()
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    mouse_filter=MOUSE_FILTER_IGNORE
    if post.clip:
        card=thing(quad(CARD),game)
        var clip=thing(wire(),card,Color("5f6b7a"))
        clip.position=Vector3(-.055,CARD.y*.5-.006,.0008)
    game.add_child(envelope)
    build()
    # The post has one picture: on the card, or on the back of the envelope.
    if post.picture:
        var side=card if card else thing(quad(ENVELOPE),envelope)
        side.material_override.set_shader_parameter("picture",load(post.picture))
        if not card:side.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(0.,0.,-DEEP-.0003))
    handed=HANDED[0 if card else 1]
    for i in 2:halves.append(thing(half(i),game))
    for n in [flap]+halves:n.extra_cull_margin=.2
    text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    text.add_theme_constant_override("paragraph_spacing",GAP)
    text.add_theme_constant_override("line_spacing",0)
    text.text=post.text
    sign_.text=post.sign_
    sign_.visible=post.sign_!=""
    sign_.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    for l in [text,sign_]:
        l.add_theme_color_override("font_color",INK)
        l.mouse_filter=MOUSE_FILTER_IGNORE
        l.modulate.a=0.
        add_child(l)
    row.add_theme_constant_override("separation",36)
    row.alignment=BoxContainer.ALIGNMENT_CENTER
    add_child(row)
    row.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
    row.grow_vertical=GROW_DIRECTION_BEGIN
    row.offset_bottom=-12.
    row.hide()
    for way in post.replies:
        var b=Paper.new()
        b.text=post.replies[way]
        b.add_theme_font_size_override("font_size",32)
        b.add_theme_color_override("font_focus_color",Color("ae3924"))
        b.pressed.connect(answer.bind(way))
        row.add_child(b)
    add_child(remark)
    remark.low()
    advance(0.)

func _exit_tree():
    for n in [card,envelope]+halves:if n:n.queue_free()
    if player:
        player.eyes.fov=wide
        player.eyes.rotation.y=0.
        hands.opposed=[0.,0.]
    leave_mouse()

# In her hands, so the pictures she paints do not have it.
func thing(mesh,into,colour=Color.WHITE):
    var n=MeshInstance3D.new()
    n.mesh=mesh
    n.material_override=game.painter.finish_of(colour)
    n.material_override.set_shader_parameter("glare",game.painter.LAMP)
    n.material_override.set_shader_parameter("thin",true)
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    n.layers=game.painter.OWN
    into.add_child(n)
    return n

func quad(size_):
    var q=QuadMesh.new()
    q.size=size_
    return q

# One colour or one for each corner, seen from +Z or from behind.
func shape(tool,points,colours,z=0.,back=false):
    tool.set_normal(Vector3.FORWARD if back else Vector3.BACK)
    for i in points.size()-2:for k in [0,i+1,i+2]:
        tool.set_color(colours[k] if colours is Array else colours)
        tool.add_vertex(Vector3(points[k].x,points[k].y,z))

func line(tool,a,b,wide_,colour,z):
    var side=(b-a).orthogonal().normalized()*wide_*.5
    shape(tool,[a-side,a+side,b+side,b-side],colour,z)

# The slanting stripes of the air mail inside of an edge.
func stripes(tool,a,b,colours,z):
    if not colours:return
    var along=(b-a).normalized()
    var into=along.orthogonal()*-.0042
    var n=int(a.distance_to(b)/.0085)
    var beat=a.distance_to(b)/n
    for i in n:
        var from=a+along*beat*(i+.05)
        shape(tool,[from,from+along*beat*.52,from+along*beat*.9+into,from+along*beat*.38+into],colours[i%2],z)

func made(paint):
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    paint.call(tool)
    return tool.commit()

# The envelope with its flap towards +Z: the back, the pocket glued of three flaps, and the one that opens.
func build():
    var look=AIR if card else PLAIN
    var w=ENVELOPE.x*.5
    var h=ENVELOPE.y*.5
    var seam=look[0]*Color(.8,.78,.76)
    thing(made(func(tool):
        var all=[Vector2(-w,h),Vector2(-w,-h),Vector2(w,-h),Vector2(w,h)]
        shape(tool,all,look[1],-DEEP)
        shape(tool,all,look[0],-DEEP-.0002,true)
        var low=Vector2(0.,h-CUT)
        shape(tool,[low,Vector2(-w,h),Vector2(-w,-h),Vector2(w,-h),Vector2(w,h)],look[0])
        for x in [-w,w]:
            line(tool,Vector2(x,-h),low-Vector2(0.,.012),.0007,seam,.0001)
            line(tool,Vector2(x,h),low,.0006,seam,.0001)
        for e in [[all[0],all[1]],[all[1],all[2]],[all[2],all[3]]]:stripes(tool,e[0],e[1],look[2],.0002)),envelope)
    flap=thing(made(func(tool):
        # In rows, so that it can bend.
        var rows=range(13).map(func(i):return broad((FLAP-.004)*i/12.))+[broad(FLAP)]
        for i in rows.size()-1:
            var p=[rows[i]*Vector2(-1.,1.),rows[i+1]*Vector2(-1.,1.),rows[i+1],rows[i]]
            shape(tool,p,look[0],.0002)
            shape(tool,p,look[1],0.,true)
            for k in [0,2]:line(tool,p[k],p[k+1],.0011,seam,.0003)
        line(tool,rows[-1]*Vector2(-1.,1.),rows[-1],.0011,seam,.0003)
        stripes(tool,Vector2(w-.008,0.),Vector2(.008-w,0.),look[2],.0003)),envelope)
    flap.position=Vector3(0.,h,.0006)

# The right edge of the flap so far down from its hinge.
func broad(down):
    return Vector2(remap(down,0.,FLAP-.004,ENVELOPE.x*.5,TIP[0]) if down<=FLAP-.004 else remap(down,FLAP-.004,FLAP,TIP[0],TIP[1]),-down)

# The upper or the lower half of the sheet, darker towards the fold: there the paper has been pressed.
func half(i):
    var side=1.-i*2.
    return made(func(tool):
        # The last strip is wide and has to bend.
        var strips=CREASE.slice(0,-1)+range(1,9).map(func(k):return [lerpf(CREASE[-2][0],HALF.y,k/8.),lerpf(CREASE[-2][1],1.,k/8.),1.])
        for k in strips.size()-1:
            var rows=[strips[k],strips[k+1]].map(func(r):return [side*(r[0]-HALF.y*.5),SHEET*Color(r[1+i],r[1+i],r[1+i])])
            var x=HALF.x*.5
            var p=[Vector2(-x,rows[0][0]),Vector2(x,rows[0][0]),Vector2(x,rows[1][0]),Vector2(-x,rows[1][0])]
            var c=[rows[0][1],rows[0][1],rows[1][1],rows[1][1]]
            for back in [false,true]:shape(tool,p,c,THIN*(-.5 if back else .5),back))

# A paper clip: a flat wire along two bends.
func wire():
    var way=[]
    for bend in [[0.,.0035,0.,PI],[-.02,.0035,PI,TAU],[-.003,.0022,0.,PI]]:
        for i in 7:way.append(Vector2.from_angle(lerpf(bend[2],bend[3],i/6.))*bend[1]+Vector2(0. if way.size()<14 else -.0013,bend[0]))
    way.append(way[-1]+Vector2(0.,-.012))
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    tool.set_normal(Vector3.BACK)
    tool.set_color(Color.WHITE)
    for i in way.size()-1:
        var side=(way[i+1]-way[i]).orthogonal().normalized()*.0007
        for p in [way[i]-side,way[i]+side,way[i+1]+side,way[i]-side,way[i+1]+side,way[i+1]-side]:tool.add_vertex(Vector3(p.x,p.y,0.))
    return tool.commit()

func desk():
    return Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),evening.SHEET+Vector3(0.,.009,0.))

# Something that lies on the desk beside the sheet.
func beside(where):
    return Transform3D(where.basis*desk().basis,evening.SHEET+where.origin)

# Seen from the resting eyes, so the look can go after the hands.
func seen(place_,turn=Vector3.ZERO):
    return view*Transform3D(Basis.from_euler(turn),place_)

# From one place to another in a bow.
func bow(a,b,share,way):
    var at=a.interpolate_with(b,share)
    at.origin+=view.basis*way*sin(PI*share)
    return at

# Where the post is as it came: on the desk where a sheet lies, then before the eyes.
func lifted():
    var edge=Vector3.DOWN*ENVELOPE.y*.5
    return bow(desk()*Transform3D(Basis(Vector3.RIGHT,STEEP*tipped),edge-Basis(Vector3.RIGHT,STEEP*tipped)*edge),seen(SEEN,LEANS),up if step<BACK else 1.,Vector3(0.,.01,.02))

# The card gives way a little to the left while the envelope is drawn out, then it goes to its place on the desk.
func card_at():
    var from=lifted()*Transform3D(Basis(Vector3.BACK,.045*slip),Vector3(-.026,-.004,0.)*slip)
    var to=dropped(ASIDE,LAID[1])
    var at=bow(from,to,laid,Vector3(-.07,0.,.06))
    # Upright until it is out of the way of the envelope.
    at.basis=Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(),smoothstep(.2,1.,laid)))
    return at

# On the desk with the far edge first; the one she holds falls down when she lets go of it.
func dropped(where,end):
    var tilt=.35*(1.-smoothstep(end+.18,end+.33,t) if step==OPENS else 0.)
    return beside(where)*Transform3D(Basis(Vector3.UP,tilt),Vector3(0.,0.,(ENVELOPE.x*.5+.045)*sin(tilt)))

# The envelope sits a little askew under the clip, slides out to the right and comes before her. The one of the school comes with its picture
# to her and turns on the hand that holds it from below. At work it gives way to every touch, and sinks while the letter is drawn out.
func work():
    var roll=Basis(Vector3.BACK,ROLL*then([PUSHED[1]-.2,PULL[0]+.1]))
    var held=Vector3(-.075,-.02,0.)
    var at=seen(WORK+Vector3(0.,.005*sin(PI*lift)-.03*pushed+.012*sin(PI*minf(1.,pull*2.5))*(1.-pull)-.05*pull,-.006*sin(PI*gape)),TILT+Vector3(-.06*sin(PI*lift),0.,.03*sin(PI*pushed)+.07*pull))*Transform3D(roll,held-roll*held)
    if card:return (lifted()*Transform3D(Basis(Vector3.BACK,-.05-.03*slip),Vector3(.002+SLIDE*slip,-.002-.006*slip,-.003))).interpolate_with(at,near)
    return lifted().interpolate_with(at,near)*Transform3D(Basis(Vector3.UP,PI*(1.-turned)),Vector3.ZERO)

func envelope_at():
    return bow(work(),dropped(EMPTY,handed+GONE[1]),gone,Vector3(-.05,.01,.04))

# The middle of the letter, folded or open: in the envelope, before the eyes, where it hangs from one hand until the other one comes, and
# when it is read on the desk.
func letter_at():
    # It is let go of a little above the desk.
    if step>=BACK:return desk().translated(Vector3.UP*.05*(0. if step==REST else 1.-part(FALLS))).interpolate_with(seen(HELD),up)
    var hangs=1.-open
    return bow(work()*Transform3D(Basis.IDENTITY,Vector3(0.,PUSH*pushed+DRAW*pull,-DEEP*.6)),seen(HELD+Vector3(.006,-.012,.012)*hangs,Vector3(-.1,-.12,-.05+.05*sin(7.*(t-handed-FREE[0]))*exp(-1.6*absf(t-handed-FREE[1]))*free_)*hangs),free_,Vector3(.012,.01,.015))

# The place x, y of a mesh when it is bent, with +Z out of the paper there.
func bent(at,bend,x,y):
    var a=(y-bend.x)*bend.y
    var p=Vector3(x,bend.x+sin(a)/bend.y,(1.-cos(a))/bend.y) if absf(bend.y)>.001 else Vector3(x,y,0.)
    return at*Transform3D(Basis(Vector3.RIGHT,a),p)

func on(n,x,y):
    return bent(n.global_transform,bends.get(n,Vector2.ZERO),x,y)

func give(n,from,much):
    bends[n]=Vector2(from,much)
    n.material_override.set_shader_parameter("curl",bends[n])

# How far the flap is turned up. The hand that takes the letter pushes it further back.
func hinge():
    return lerpf(lerpf(lerpf(HINGE[0],HINGE[1],gape),HINGE[2],lift)+.3*then([PUSHED[1]+.1,PULL[0]])*(1.-free_),HINGE[3],gone)

func place():
    if card:
        card.global_transform=card_at()
        card.material_override.set_shader_parameter("tint",tone(1.-laid))
    envelope.global_transform=envelope_at()
    var light=tone(1.-gone)*(1. if card else 1.-.35*sin(PI*turned))
    for n in envelope.get_children():n.material_override.set_shader_parameter("tint",light)
    flap.rotation.x=-hinge()
    # It grows out of the back and closes over the pocket.
    flap.position.z=lerpf(.0006,-DEEP-.0003,smoothstep(.1,.5,lift))
    # The tip of the flap goes first while the finger lifts it, then the air holds it back.
    give(flap,0.,3.4*gape*(1.-smoothstep(0.,.55,lift))-2.2*sin(PI*smoothstep(.4,1.,lift)))
    flap.material_override.set_shader_parameter("tint",light*shy(hinge()))
    # The fold is across the middle of the open sheet, folded the upper half lies on the lower one. Out of the envelope it springs open a little,
    # and more when nobody holds it at the fold.
    var far=Vector3.DOWN*HALF.y*.5
    var at=letter_at().translated_local(-far*(1.-open))
    var ajar=gap()
    # The hand leads and the fold follows.
    var lag=.07*sin(PI*open)
    var after=t-handed-OPEN[1] if step==OPENS else 9.
    var turns=[lerpf(PI-ajar,FOLD,open)+lag,-FOLD*open]
    give(halves[0],-HALF.y*.5,-lag/LEAF+.9*sin(15.*after)*exp(-9.*after)*float(after>0.))
    give(halves[1],HALF.y*.5,.5*sin(PI*open))
    for i in 2:
        halves[i].material_override.set_shader_parameter("tint",tone(1.)*(shy(PI-turns[0]) if i==0 else 1.))
        halves[i].global_transform=at*Transform3D(Basis(Vector3.RIGHT,turns[i]),Vector3.ZERO)*Transform3D(Basis.IDENTITY,far*(i*2.-1.))

# How far the folded letter springs open, in radians.
func gap():
    return .004+.06*smoothstep(.75,1.,pull)+.06*free_+.32*then([OVER-.35,OVER])

# A leaf that turns its face up to the lamp on its way would flash white.
func shy(turn):
    return 1.-.4*sin(turn)**2*smoothstep(PI*.6,PI*.45,turn)

func tone(share):
    return Vector3.ONE*lerpf(1.,BRIGHT,up*share)

# Both hands go over to this.
func take(what):
    for i in 2:
        game.moves.grip[i]=what
        game.moves.turn[i]+=1

# What the hands do in this step after what they have done so far.
func lead(left,right):
    for i in 2:legs[i]=[[0.,0.,legs[i][-1][2] if legs[i] else rest,Vector3.ZERO]]+[left,right][i]

# A hand between two places on the paper: it lets go of one the way it came, flies in a bow, opens wider than it has to and comes to the other
# one along its own edge. The fingers come a little later than the wrist.
func drive(hand):
    var i=legs[hand].size()-1
    while t<legs[hand][i][0]:i-=1
    var leg=legs[hand][i]
    var u=clampf((t-leg[0])/maxf(leg[1]-leg[0],.001),0.,1.)
    if i==0 or u==1.:
        leg[2].call(hand,0.)
        return
    legs[hand][i-1][2].call(hand,smoothstep(0.,.42,u))
    var model=hands.model(hand)
    var from=model.global_transform
    var was=hands.turned[hand].duplicate()
    var thumb=hands.opposed[hand]
    leg[2].call(hand,1.-smoothstep(.55,1.,u))
    var share=ease_(clampf((u-.15)/.7,0.,1.))
    model.global_transform=bow(from,model.global_transform,share,leg[3])
    share=ease_(clampf((u-.2)/.7,0.,1.))
    hands.opposed[hand]=lerpf(thumb,hands.opposed[hand],share)
    for n in 15:hands.bend(hand,n/3,n%3,lerpf(was[n],hands.turned[hand][n],share))

func ease_(x):
    return x*x*x*(x*(x*6.-15.)+10.)

# On the desk beside the sheet.
func rest(hand,_away):
    hands.opposed[hand]=0.
    evening.lay(hand)

# Lift the hand as far as a finger would be in the desk.
func over(hand):
    var low=INF
    for i in 5:for k in 3:
        var joint=hands.rigs[hand].get_bone_global_pose(hands.rigs[hand].find_bone(hands.NAMES[i]+str(k+1)))
        low=minf(low,hands.model(hand).to_global(joint*Vector3(0.,hands.THICK[i][3] if k==2 else 0.,0.)).y-hands.THICK[i][maxi(k*2-2,0)])
    hands.model(hand).global_position.y+=maxf(0.,evening.SHEET.y-low)

# The post is pressed between the hands to come off the desk.
const LOOSE=[16.,30.,14.,20.,34.,16.,24.,36.,18.,28.,36.,18.,14.,2.,14.]
func squeeze(hand,away):
    var side=hand*2.-1.
    hands.opposed[hand]=.3
    hands.touch(hand,0,lifted()*Vector3(side*(ENVELOPE.x*.5+.008+.04*away),.012,-.001),Vector3(-side*.62,-.5,-.6),Vector3(side*.35,.8,-.3),LOOSE)
    over(hand)

# The left edge of the card. Behind it is the envelope at first.
func card_edge(hand,away):
    hands.hold(hand,card.global_transform*Transform3D(Basis.IDENTITY,Vector3(-CARD.x*.5+EDGE-.007,.012,.0003)),SIDE,.15,lerpf(.0067,.0008,part([SLIP[1]-.1,SLIP[1]+.15]) if step==OPENS else 0.),away)

# The right edge of the envelope with two fingertips: the thumb lies on the card before it, lifts while that slides from under it and comes down
# on the envelope.
func envelope_edge(hand,away):
    var over=1.-smoothstep(.3,.6,slip)
    hands.nip(hand,envelope.global_transform*Transform3D(Basis.IDENTITY,Vector3(ENVELOPE.x*.5-NIPPED,.01,.0004+.0016*over-DEEP*.5)),.35,DEEP+.001+.0034*over+.006*sin(PI*smoothstep(0.,.6,slip)),away)

# The envelope of the school by its left edge and from below, with the picture towards her.
func page_edge(hand,away):
    hands.hold(hand,envelope.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(ENVELOPE.x*.5-EDGE,.036,-DEEP-.0008)),SIDE,.15,DEEP+.0016,away)

func page_foot(hand,away):
    hands.nip(hand,envelope.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(.045,-ENVELOPE.y*.5+NIPPED-.0025,-DEEP*.5)),PI*.5,DEEP+.004,away)

# Out of the way of the turning envelope.
func aside(hand,_away):
    hands.opposed[hand]=.3
    hands.touch(hand,0,seen(Vector3(-.2,-.125,-.34)).origin,view.basis*Vector3(.45,.75,-.5),view.basis*Vector3(-.5,.3,.8),LOOSE)

# The lower left corner of the envelope, to have it open.
func corner(hand,away):
    hands.hold(hand,envelope.global_transform*Transform3D(Basis.IDENTITY,Vector3(-ENVELOPE.x*.5+GRASP+.012,LOW,.0006)),AIM,.1,DEEP+.0012+UNDER*(0. if card else 1.-then([.2,.5])),away,.001)

# The index finger slides up under the tip of the flap and carries it over; the others keep off the paper.
const POINTS=[12.,12.,6.,-6.,78.,44.,2.,82.,56.,6.,82.,66.,20.,8.,20.]
func under(hand,away):
    var round_=hands.THICK[0][2]+.004
    # It stays behind when the flap falls back.
    var turn=hinge()
    if turn>2.1:turn=2.1+.6*(1.-exp((2.1-turn)/.6))
    var way=smoothstep(0.,1.,turn/PI)
    var at=envelope.global_transform
    var skin=bent(at*Transform3D(Basis(Vector3.RIGHT,-turn),flap.position),bends[flap],.004,-.066)
    var before=at*Vector3(.05,ENVELOPE.y*.5-FLAP-.05,.02)
    var after=skin.origin+view.basis*Vector3(.05,-.02,.07)
    hands.opposed[hand]=.4
    hands.touch(hand,0,(skin.origin-skin.basis.z*round_).lerp(before.lerp(after,smoothstep(.05,.3,lift)),away),
        at.basis*Vector3(-.6,.74,-.3).lerp(Vector3(-.36,.34,-.86),way),at.basis*Vector3(.1,.25,1.).lerp(Vector3(.1,.95,.3),way),POINTS)

# Two fingertips on the letter in the cut of the pocket: with these bends both touch it.
const PADS=[40.,24.,10.,33.,48.,24.,24.,60.,30.,28.,64.,32.,18.,4.,16.]
func push(hand,away):
    var at=letter_at()*Transform3D(Basis.IDENTITY,Vector3(-.004,ENVELOPE.y*.5-.042,.0012))
    hands.opposed[hand]=.4
    hands.touch(hand,0,at*Vector3(0.,0.,hands.THICK[0][2])+view.basis*Vector3(.05,-.03,.06)*away,at.basis*Vector3(-.42,.5,-.75),at.basis*Vector3(-.3,.5,.3),PADS)

# The right edge of the folded letter, near the fold, with two fingertips.
func fold(hand,away):
    hands.nip(hand,letter_at()*Transform3D(Basis.IDENTITY,Vector3(HALF.x*.5-NIPPED,HALF.y*.5-.02,.02*sin(gap())*.5)),.35,.002+.03*sin(gap()),away)

# The lower half by its left edge, and the leaf by its right one: the thumb goes under it and is on top when it lies open.
func half_edge(hand,away):
    hands.hold(hand,on(halves[1],-HALF.x*.5+EDGE,.005),SIDE,.15,.001+UNDER*(1.-then([OVER,OVER+.3])),away)

func leaf_edge(hand,away):
    hands.hold(hand,on(halves[0],HALF.x*.5-EDGE,LEAF-HALF.y*.5),lerpf(-.3,SIDE,open),.15,.001+.005*sin(PI*open),away,.007*(1.-open)**2)

# Where the paper has room for the text in the window, above the line with the name.
func room():
    var at=letter_at()
    var a=player.eyes.unproject_position(at*Vector3(-SHEET_.x*.5,SHEET_.y*.5,0.))
    var z=player.eyes.unproject_position(at*Vector3(SHEET_.x*.5,-SHEET_.y*.5,0.))
    return Rect2(a+(z-a)*MARGIN,(z-a)*(Vector2.ONE-MARGIN*2.)-Vector2(0.,LINE if sign_.visible else 0.))

func fit():
    var r=room()
    var size_=letters(r.size)
    for l in [text,sign_]:l.add_theme_font_size_override("font_size",size_)
    text.position=r.position
    text.size=r.size
    sign_.position=r.position+Vector2(0.,r.size.y)
    sign_.size=Vector2(r.size.x-12.,LINE)

# The largest letters with which the text has room.
func letters(place_):
    var font=get_theme_default_font()
    var parts=tr(text.text).split("\n")
    var size_=LARGE
    while size_>SMALL:
        var high=GAP*(parts.size()-1)
        for p in parts:high+=font.get_multiline_string_size(p,HORIZONTAL_ALIGNMENT_LEFT,place_.x,size_).y
        if high<=place_.y:break
        size_-=1
    return size_

# E: the envelope off the card and open, or the read letter back on the desk.
func next():
    if t<LEAST or not step in [CARD_,READ]:return
    game.sound.cue("SheetClose")
    begin(OPENS if step==CARD_ else BACK)
    if step==BACK:game.story.read()

func answer(way):
    if step!=ANSWER:return
    game.story.read(way)
    leave_mouse()
    row.hide()
    begin(BACK)

func leave_mouse():
    if row.visible and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func begin(to):
    step=to
    t=0.
    match step:
        TAKEN:
            lead([[0.,.42,squeeze,Vector3(0.,.03,0.)],[.6,1.22,card_edge if card else page_edge,Vector3(-.07,.03,0.)]],
                [[.06,.42,squeeze,Vector3(0.,.03,0.)],[1.05,TAKE,envelope_edge if card else page_foot,Vector3(.06,-.03,0.)]])
            take(drive)
        OPENS:
            var h=handed
            lead(([[LAID[1]-.15,h,corner,Vector3(-.1,-.02,.05)]] if card else [[1.,h,corner,Vector3.ZERO]])+[[h+GONE[1]-.15,h+OVER,half_edge,Vector3(-.08,-.04,.04)]],
                [[h,h+LIFT[0],under,Vector3(.06,-.03,.07)],[h+LIFT[1]-.4,h+PUSHED[0],push,Vector3(.02,0.,.03)],[h+PUSHED[1]-.02,h+PULL[0],fold,Vector3(.06,.02,.04)],[h+OVER-.02,h+OPEN[0],leaf_edge,Vector3(.0,-.02,.05)]])
        CARD_:lead([] if card else [[.05,.95,aside,Vector3(-.09,0.,0.)]],[])
        BACK:lead([[.95,1.75,rest,Vector3(-.07,.025,.04)]],[[1.,DOWN,rest,Vector3(.09,.025,.03)]])
        _:lead([],[])

# 0..1 within the seconds of a movement of this step.
func part(span):
    return ease_(clampf((t-span[0])/(span[1]-span[0]),0.,1.))

# The same after HANDED: nothing of it has begun before R, and all is over when the letter is read.
func then(span):
    return part([span[0]+handed,span[1]+handed]) if step==OPENS else float(step>OPENS)

# One movement flows into the next: where the paper is. What the hands do on it is in begin().
func unfold(dt):
    slip=part(SLIP) if card else 1.
    laid=part(LAID)
    turned=part(TURN)
    near=part(NEAR if card else TURN)
    gape=then(GAPE)
    lift=then(LIFT)
    pushed=then(PUSHED)
    pull=then(PULL)
    free_=then(FREE)
    gone=then(GONE)
    open=then(OPEN)
    # The look goes a little after the hands and comes to rest on the sheet.
    var down=sin(PI*laid)*float(card!=null)
    player.eyes.rotation.x=LEVEL-.05*down-.025*(near-pull)+.03*sin(PI*pull)-.03*sin(PI*gone)
    player.eyes.rotation.y=.045*down-.02*sin(PI*lift)+.035*sin(PI*gone)-.02*sin(PI*open)
    player.eyes.fov=CLOSE-3.*(near-free_)
    for at in [[LIFT[0],"SheetOpen"],[PULL[0]+.1,"SheetClose"],[OPEN[0]+.1,"SheetOpen"]]:
        if t-handed>=at[0] and t-handed-dt<at[0]:game.sound.cue(at[1])

func advance(dt):
    t+=dt
    var ink=0.
    match step:
        LIES:
            player.eyes.rotation.x=lerpf(-.16,-.62,smoothstep(LOOK[0],LOOK[1],t))
            if t>=LOOK[1]+.3:
                game.sound.cue("SheetOpen")
                begin(TAKEN)
        TAKEN:
            # First the hands come to it, then it rises.
            tipped=part(STAND)
            up=part([STAND[1]-.3,TAKE-.1])
            player.eyes.rotation.x=lerpf(-.62,LEVEL,up)
            if t>=TAKE:begin(CARD_)
        OPENS:
            unfold(dt)
            if t>=handed+STILL:begin(READ)
        READ:
            ink=smoothstep(0.,EASE,t)
            # The answers come when there was time to read.
            if post.replies and t>=LEAST:begin(ANSWER)
        ANSWER:ink=1.
        BACK:
            ink=1.-smoothstep(0.,EASE*.5,t)
            up=1.-part([.1,1.2])
            player.eyes.rotation.x=lerpf(-.62,LEVEL,up)
            if t>=DOWN:
                take(evening.lay)
                begin(REST)
        REST:
            if post.say:
                remark.text=post.say
                var end=remark.long(remark.text)
                remark.modulate.a=smoothstep(.2,.9,t)*(1.-smoothstep(end,end+.5,t))
                done=t>=end
            else:done=t>=.4
    if step!=OPENS:player.eyes.fov=lerpf(wide,CLOSE,up)
    player.sight()
    place()
    fit()
    text.modulate.a=ink
    sign_.modulate.a=ink
    row.visible=step==ANSWER
    # The menu on Esc takes the mouse away again.
    if step==ANSWER and not get_tree().paused:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    mouse_filter=MOUSE_FILTER_STOP if step==ANSWER else MOUSE_FILTER_IGNORE
    hint="E   "+("Отложить письмо" if step==READ else "Отсоединить конверт" if post.clip else "Открыть конверт") if t>=LEAST and step in [CARD_,READ] else ""
