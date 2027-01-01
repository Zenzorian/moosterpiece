extends "res://tests/story.gd"
# The hands that open the letters, without a window, 1/60 s after 1/60 s from the desk to the desk, for the father and for the school: no skin goes
# through paper, whatever moves is held by somebody, and nothing starts or stops with a jerk. The skin is that of the model, bent as in the game;
# the paper is the card, the back and the pocket of the envelope, its flap and both halves of the letter with their bends.
# -- report prints the worst moments of every finger and sheet.
# Metres the skin may give where it presses on paper, and how much of it may come out on the side of the eyes, metres a fingertip may be off the paper it holds and two hands off the paper between them, and seconds paper may fall or spring by itself.
const SOFT=.0025
const SEEN=.001
# The web of the thumb takes the edge of the paper: there the skin gives more.
const WEB=.004
const TOUCH=.003
const CRADLE=.012
const ALONE=.22
# Metres a second and a second squared, for the wrists.
const FAST=1.6
const HARD=22.
const STEP=1./60.
var letter
var skin=[]
var axes=[]
# The deepest by finger and sheet: metres, when.
var deep={}
# The worst of every tenth of a second.
var moments={}
var clock=0.

# Every other point of the hand by the bone that has most of it, with the point inside under it: if the way between them goes through
# paper, the skin does.
func points():
    var hands=farm.milking.hands
    var rig=hands.rigs[0]
    var shape=hands.model(0).find_children("*","MeshInstance3D",true,false)[0]
    var a=shape.mesh.surface_get_arrays(0)
    skin=range(16).map(func(_b):return [])
    axes=range(16).map(func(b):return [rig.get_bone_global_rest(b).affine_inverse(),.02])
    for i in 5:for k in 2:
        var b=rig.find_bone(hands.NAMES[i]+str(k+1))
        axes[b][1]=rig.get_bone_global_rest(b).origin.distance_to(rig.get_bone_global_rest(b+1).origin)
    for v in range(0,a[Mesh.ARRAY_VERTEX].size(),2):
        var p=a[Mesh.ARRAY_VERTEX][v]
        # Behind the wrist it melts away.
        if p.z>.02:continue
        var pulls=[]
        for k in 4:if a[Mesh.ARRAY_WEIGHTS][v*4+k]>.01:pulls.append([shape.skin.get_bind_bone(a[Mesh.ARRAY_BONES][v*4+k]) if shape.skin.get_bind_bone(a[Mesh.ARRAY_BONES][v*4+k])>=0 else rig.find_bone(shape.skin.get_bind_name(a[Mesh.ARRAY_BONES][v*4+k])),a[Mesh.ARRAY_WEIGHTS][v*4+k]])
        pulls.sort_custom(func(x,y):return x[1]>y[1])
        var b=pulls[0][0]
        var local=axes[b][0]*p
        skin[b].append([p,pulls,Vector3(p.x*.8,-.003,p.z) if b==0 else axes[b][0].affine_inverse()*Vector3(0.,clampf(local.y,0.,axes[b][1]),0.)])

func rect(size):
    var h=size*.5
    return PackedVector2Array([Vector2(-h.x,-h.y),Vector2(h.x,-h.y),Vector2(h.x,h.y),Vector2(-h.x,h.y)])

# Name, place, bend, outline.
func sheets():
    var w=letter.ENVELOPE.x*.5
    var h=letter.ENVELOPE.y*.5
    var e=letter.envelope.global_transform
    var tongue=PackedVector2Array([Vector2(-w,0.),Vector2(-letter.TIP[0],.004-letter.FLAP),Vector2(-letter.TIP[1],-letter.FLAP),Vector2(letter.TIP[1],-letter.FLAP),Vector2(letter.TIP[0],.004-letter.FLAP),Vector2(w,0.)])
    var all=[["back",e.translated_local(Vector3(0.,0.,-letter.DEEP)),Vector2.ZERO,rect(letter.ENVELOPE)],
        ["pocket",e,Vector2.ZERO,PackedVector2Array([Vector2(0.,h-letter.CUT),Vector2(-w,h),Vector2(-w,-h),Vector2(w,-h),Vector2(w,h)])],
        ["flap",letter.flap.global_transform,letter.bends[letter.flap],tongue]]
    for i in 2:all.append([["leaf","half"][i],letter.halves[i].global_transform,letter.bends[letter.halves[i]],rect(letter.HALF)])
    if letter.card:all.append(["card",letter.card.global_transform,Vector2.ZERO,rect(letter.CARD)])
    for s in all:s.append(s[1].affine_inverse())
    return all

# A place in the world as it is on the sheet laid flat: x, y and the height over it.
func flat(sheet,p):
    p=sheet[4]*p
    if absf(sheet[2].y)<.001:return p
    var r=1./sheet[2].y
    var arm=Vector2(p.y-sheet[2].x,p.z-r)
    var a=atan2(arm.x,-arm.y*signf(r))
    return Vector3(p.x,sheet[2].x+a*absf(r),(absf(r)-arm.length())*signf(r))

# From a point to the nearest place of the sheet.
func off(sheet,p):
    var q=flat(sheet,p)
    var at=Vector2(q.x,q.y)
    var beside=0.
    if not Geometry2D.is_point_in_polygon(at,sheet[3]):
        beside=INF
        for i in sheet[3].size():beside=minf(beside,at.distance_to(Geometry2D.get_closest_point_to_segment(at,sheet[3][i],sheet[3][(i+1)%sheet[3].size()])))
    return Vector2(beside,q.z).length()

# Whether a sheet hides this place from the eyes.
func between(sheet,p):
    var a=flat(sheet,p)
    var b=flat(sheet,farm.player.eyes.global_position)
    if a.z*b.z>=0.:return false
    var through=a.lerp(b,a.z/(a.z-b.z))
    return Geometry2D.is_point_in_polygon(Vector2(through.x,through.y),sheet[3])

func limit(what):
    return WEB if "Index1" in what or "Thumb1" in what else SEEN if " out of " in what else SOFT

func note(what,much):
    var at=roundi(clock*10.)
    if much>limit(what) and much>moments.get(at,[0.])[0]:moments[at]=[much,what,letter.step,letter.t]
    if much>deep.get(what,[0.])[0]:deep[what]=[much,clock,letter.step]

func pierced(all):
    var hands=farm.milking.hands
    var eyes=all.map(func(s):return signf(flat(s,farm.player.eyes.global_position).z))
    for hand in 2:
        var rig=hands.rigs[hand]
        var at=hands.model(hand).global_transform
        var bones=range(16).map(func(b):return at*rig.get_bone_global_pose(b)*axes[b][0])
        for b in 16:
            # A finger far from the paper cannot be in it.
            var middle=at*rig.get_bone_global_pose(b)*Vector3(0.,.045 if b==0 else axes[b][1]*.5,0.)
            var reach=.075 if b==0 else axes[b][1]*.5+.012
            var near=all.filter(func(s):return absf((s[4]*middle).z)<reach+.03 and off(s,middle)<reach)
            if not near:continue
            for v in skin[b]:
                var seen=null
                var p=Vector3.ZERO
                var all_=0.
                for pull in v[1]:
                    p+=bones[pull[0]]*v[0]*pull[1]
                    all_+=pull[1]
                p/=all_
                var core=bones[b]*v[2]
                for s in near:
                    var q=flat(s,p)
                    var c=flat(s,core)
                    if q.z*c.z>=0.:continue
                    var through=c.lerp(q,c.z/(c.z-q.z))
                    if not Geometry2D.is_point_in_polygon(Vector2(through.x,through.y),s[3]):continue
                    if seen==null:seen=not all.any(func(o):return o!=s and between(o,p))
                    note("%s %s %s the %s"%[["left","right"][hand],rig.get_bone_name(b),"out of" if seen and q.z*eyes[all.find(s)]>0. else "in",s[0]],absf(q.z))

# A finger that is through the paper as a whole: the line from the palm along its joints to the tip.
func speared(all):
    var hands=farm.milking.hands
    for hand in 2:
        var balls=balls_(hand)
        for i in 5:
            var rig=hands.rigs[hand]
            var last=hands.model(hand).global_transform*rig.get_bone_global_pose(rig.find_bone(hands.NAMES[i]+"1")).origin
            for k in 3:
                var ball=balls[i*3+k]
                for s in all:
                    var a=flat(s,last)
                    var b=flat(s,ball[0])
                    if a.z*b.z>=0.:continue
                    var through=a.lerp(b,a.z/(a.z-b.z))
                    if Geometry2D.is_point_in_polygon(Vector2(through.x,through.y),s[3]):note("%s %s right through the %s"%[["left","right"][hand],ball[2],s[0]],ball[1]+minf(absf(a.z),absf(b.z)))
                last=ball[0]

# Nor does paper through paper, looked at along a net of lines.
func crossed(all):
    for a in all:for b in all:
        if a[0]==b[0] or a[0] in ["back","pocket","flap"] or b[0] in ["leaf","half"] or a[0]!="card" and b[0]=="card":continue
        var size=letter.CARD if a[0]=="card" else letter.HALF
        var spots=[]
        for i in 9:for k in 7:spots.append(flat(b,letter.bent(a[1],a[2],size.x*(i/8.-.5),size.y*(k/6.-.5)).origin))
        for i in 9:for k in 7:for to in [i*7+k+7,i*7+k+1]:
            if to>=63 or to==i*7+k+1 and k==6:continue
            var p=spots[i*7+k]
            var q=spots[to]
            if p.z*q.z>=0.:continue
            var through=p.lerp(q,p.z/(p.z-q.z))
            if Geometry2D.is_point_in_polygon(Vector2(through.x,through.y),b[3]):note("%s in the %s"%[a[0],b[0]],maxf(absf(p.z),absf(q.z)))

# The tips of a hand, the index finger first and the thumb last: metres from their skin to any of these sheets.
func tips(hand,all,names):
    var hands=farm.milking.hands
    var least=[]
    for i in 5:
        var p=hands.model(hand).global_transform*(hands.rigs[hand].get_bone_global_pose(hands.rigs[hand].find_bone(hands.NAMES[i]+"3"))*Vector3(0.,hands.THICK[i][3],0.))
        var gap=INF
        for s in all:if s[0] in names:gap=minf(gap,off(s,p)-hands.THICK[i][2])
        least.append(gap)
    return least

# Held between the thumb and a finger, between two hands, or pushed by two fingers in the envelope.
func grasped(all,names,push=false):
    var both=[tips(0,all,names),tips(1,all,names)]
    for h in both:if h[4]<TOUCH and h.slice(0,4).min()<TOUCH:return true
    # On its edge it stands on the desk.
    return push and maxf(both[1][0],both[1][1])<TOUCH or letter.step==letter.TAKEN and letter.up<.05 or touches(0,all,names) and touches(1,all,names)

# Some part of the hand is at the paper.
func touches(hand,all,names):
    return balls_(hand).any(func(b):return all.any(func(s):return s[0] in names and off(s,b[0])-b[1]<CRADLE))

# The joints and the palm as balls.
func balls_(hand):
    var hands=farm.milking.hands
    var balls=[]
    for i in 5:for k in 3:
        var pose=hands.rigs[hand].get_bone_global_pose(hands.rigs[hand].find_bone(hands.NAMES[i]+str(k+1)))
        balls.append([hands.model(hand).global_transform*(pose*Vector3(0.,hands.THICK[i][3],0.) if k==2 else hands.rigs[hand].get_bone_global_pose(hands.rigs[hand].find_bone(hands.NAMES[i]+str(k+2))).origin),hands.THICK[i][2 if k==2 else k],hands.NAMES[i]+str(k+1)])
    for p in [Vector3(-.015,-.003,-.06),Vector3(.015,-.003,-.06),Vector3(0.,-.003,-.03)]:balls.append([hands.model(hand).global_transform*p,.013,"Palm"])
    return balls

# Hands do not go through each other either, nor into the desk.
func apart():
    var both=[balls_(0),balls_(1)]
    for a in both[0]:for b in both[1]:note("left %s in the right %s"%[a[2],b[2]],a[1]+b[1]-a[0].distance_to(b[0]))
    for i in 2:for b in both[i]:note("%s %s in the desk"%[["left","right"][i],b[2]],Evening.SHEET.y-b[0].y+b[1])

func opened(day):
    var name_="father" if day==1 else "school"
    stage()
    if day!=1:
        story.letters=4
        story.answers=["show","cows","show","cows"]
    var scene=evening_of(day)
    letter=scene.letter
    var hands=farm.milking.hands
    if not skin:points()
    deep={}
    moments={}
    clock=0.
    var was={}
    var speed={}
    var fastest=[0.,0.]
    var hardest=[0.,0.]
    var alone={}
    var longest={}
    var least=INF
    var frame=0
    var told={}
    while letter.step!=letter.REST:
        if letter.step==letter.CARD_ and letter.t>=letter.LEAST+.1:letter.next()
        if letter.step==letter.READ and letter.t>.3 and not letter.post.replies:letter.next()
        if letter.step==letter.ANSWER and letter.t>.3:letter.answer(letter.post.replies.keys()[0])
        scene.advance(STEP)
        hands._process(STEP)
        clock+=STEP
        frame+=1
        if letter.step==letter.LIES:continue
        if not told.has(letter.step):told[letter.step]=clock
        var all=sheets()
        # The look at the skin is the dear one.
        if frame%2==0:
            pierced(all)
            crossed(all)
        apart()
        speared(all)
        for hand in 2:
            var p=hands.model(hand).global_position
            if was.has(hand):
                var v=(p-was[hand])/STEP
                if speed.has(hand):
                    var a=(v-speed[hand]).length()/STEP
                    if a>hardest[0]:hardest=[a,clock,hand]
                    if v.length()>fastest[0]:fastest=[v.length(),clock,hand]
                speed[hand]=v
            was[hand]=p
        # What moves, and with it what lies in it or is clipped to it.
        var packed=letter.slip<1. and letter.card!=null and letter.step<=letter.OPENS
        var inside=letter.pull<.95 and letter.step<=letter.OPENS
        var things={letter=[letter.halves[1],["half","leaf"]],envelope=[letter.envelope,["back","pocket"]]}
        if letter.card:things.card=[letter.card,["card"]]
        for k in things:
            var p=things[k][0].global_transform*Vector3(.05,.03,0.)
            # Out of the envelope the letter hangs in the air if nobody holds it.
            var moves=was.has(k) and p.distance_to(was[k])/STEP>.02 or k=="letter" and not inside and letter.step<=letter.READ
            was[k]=p
            var names=things[k][1].duplicate()
            if packed:names+=["card","back","pocket"]
            if letter.pull==0. and k=="letter" and letter.pushed in [0.,1.]:names+=["back","pocket"]
            alone[k]=alone.get(k,0.)+STEP if moves and not grasped(all,names,inside and k=="letter") else 0.
            if alone[k]>longest.get(k,[0.])[0]:longest[k]=[alone[k],clock]
        for hand in 2:for i in 5:least=minf(least,(hands.model(hand).global_transform*hands.rigs[hand].get_bone_global_pose(hands.rigs[hand].find_bone(hands.NAMES[i]+"3"))).origin.y-Evening.SHEET.y)
        if letter.step==letter.READ and letter.t<STEP*1.5:for hand in 2:
            var h=tips(hand,all,["half","leaf"])
            check(h[4]<TOUCH and h.slice(0,4).min()<TOUCH,"%s: hand %d holds the open sheet, thumb %.1f mm, fingers %.1f mm"%[name_,hand,h[4]*1000.,h.slice(0,4).min()*1000.])
    var names=deep.keys()
    names.sort_custom(func(a,b):return deep[a][0]>deep[b][0])
    if "report" in OS.get_cmdline_user_args():
        print(name_," steps begin ",told)
        var last=""
        for k in moments:
            if moments[k][1]==last and moments[k][0]<deep[last][0]:continue
            last=moments[k][1]
            print("  %d %.2f  %4.1f mm %s"%[moments[k][2],moments[k][3],moments[k][0]*1000.,moments[k][1]])
    var worst=names[0] if names else ""
    print("%s: deepest %.1f mm %s; wrists %.2f m/s at %.2f, %.1f m/s2 at %.2f; alone %s; R at %.2f, tips %.0f mm over the desk"%[name_,deep[worst][0]*1000. if worst else 0.,worst,fastest[0],fastest[1],hardest[0],hardest[1],longest,told[letter.OPENS],least*1000.])
    for k in names:check(deep[k][0]<=limit(k),"%s: %.1f mm of the %s at %.2f s"%[name_,deep[k][0]*1000.,k,deep[k][1]])
    check(fastest[0]<FAST and hardest[0]<HARD,"%s: a jerk of a hand, %s %s"%[name_,fastest,hardest])
    for k in longest:check(longest[k][0]<=ALONE,"%s: the %s moves by itself for %.2f s until %.2f"%[name_,k,longest[k][0],longest[k][1]])
    drop()

func check_all():
    root.size=Vector2i(1440,810)
    for day in [1,Story.EIGHTH]:opened(day)
    print("Checked the hands on the letters. Failures: ",failures.size())
    quit(0 if failures.is_empty() else 1)
