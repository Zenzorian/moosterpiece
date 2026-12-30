extends SceneTree
# All the moves of a cat on the farm, a film for the eye, about a minute.
# Godot --resolution 1280x720 --fixed-fps 30 --write-movie previews/cat/moves.avi -s res://tests/cat_film.gd        after --: ginger, or nothing for the grey one, then names of clips, to film only them

# Clip, what is written, seconds (0 is one round), the camera and what it looks at, both as seen by the cat.
const SCENES={"grey":[
    ["stand","Стоит",6.,Vector3(-1.0,.5,-.95),Vector3(0,.18,.03)],
    ["walk","Идёт",4.5,Vector3(1.35,.38,-.25),Vector3(0,.17,.05)],
    ["walk","Идёт, спереди",3.4,Vector3(-.55,.45,-1.35),Vector3(0,.18,0)],
    ["trot","Ленивая рысь",3.6,Vector3(1.45,.38,-.2),Vector3(0,.17,.05)],
    ["sit_down","Садится",0.,Vector3(1.2,.42,-.55),Vector3(0,.18,.05)],
    ["sit","Сидит",7.,Vector3(-.75,.45,-1.05),Vector3(0,.2,.03)],
    ["wash","Умывается",0.,Vector3(.55,.45,-1.05),Vector3(0,.23,-.05)],
    ["yawn","Зевает",0.,Vector3(.35,.42,-.85),Vector3(0,.3,-.1)],
    ["lie_down","Ложится",0.,Vector3(1.15,.45,-.6),Vector3(0,.15,.02)],
    ["lie","Лежит",5.,Vector3(-.65,.42,-1.1),Vector3(0,.13,-.03)],
    ["curl_up","Сворачивается",0.,Vector3(-.95,.85,-.55),Vector3(-.08,.07,.08)],
    ["sleep_curl","Спит клубком",4.,Vector3(-.95,.85,-.55),Vector3(-.08,.07,.08)],
    ["sleep_side","Спит на боку",6.,Vector3(-.95,.75,-.35),Vector3(0,.06,.02)],
    ["stretch","Потягивается",0.,Vector3(1.35,.42,-.35),Vector3(0,.17,.03)],
    ["meow","Мяукает",0.,Vector3(-.4,.42,-.9),Vector3(0,.3,-.18)],
    ["nuzzle","Подставляет голову под руку",0.,Vector3(-.8,.5,-.9),Vector3(0,.24,.0)],
    ["eat","Ест",0.,Vector3(-.85,.4,-.85),Vector3(0,.12,-.08)],
    ["stand_up","Встаёт",0.,Vector3(1.2,.42,-.55),Vector3(0,.18,.05)],
    ["jump_up","Запрыгивает",0.,Vector3(1.9,.6,-.7),Vector3(0,.3,-.2)],
    ["jump_down","Спрыгивает",0.,Vector3(1.9,.6,-1.3),Vector3(0,.25,-.35)],
    ["lounge","Сидит по-человечески",8.,Vector3(.25,.42,-1.15),Vector3(0,.18,0)]],"ginger":[
    ["stand","Стоит",6.,Vector3(-.8,.42,-.8),Vector3(0,.15,.0)],
    ["walk","Идёт",3.8,Vector3(1.1,.32,-.2),Vector3(0,.16,.05)],
    ["walk","Идёт, спереди",3.,Vector3(-.45,.38,-1.1),Vector3(0,.16,0)],
    ["trot","Рысь",3.2,Vector3(1.2,.32,-.2),Vector3(0,.16,.05)],
    ["run","Бежит",2.4,Vector3(1.35,.32,-.15),Vector3(0,.15,.03)],
    ["run","Бежит, спереди",2.,Vector3(-.6,.4,-1.2),Vector3(0,.14,0)],
    ["sit_down","Садится",0.,Vector3(.95,.35,-.5),Vector3(0,.15,.02)],
    ["sit","Сидит",8.,Vector3(-.6,.38,-.85),Vector3(0,.17,.0)],
    ["wash","Умывается",0.,Vector3(.5,.38,-.8),Vector3(0,.18,-.05)],
    ["yawn","Зевает",0.,Vector3(.3,.35,-.75),Vector3(0,.22,-.08)],
    ["lie_down","Ложится",0.,Vector3(.95,.38,-.5),Vector3(0,.12,.0)],
    ["lie","Лежит",5.,Vector3(-.55,.36,-.9),Vector3(0,.1,-.03)],
    ["curl_up","Сворачивается",0.,Vector3(-.8,.7,-.45),Vector3(-.05,.06,.03)],
    ["sleep_curl","Спит клубком",4.,Vector3(-.8,.7,-.45),Vector3(-.05,.06,.03)],
    ["sleep_side","Спит на боку",6.,Vector3(-.8,.62,-.35),Vector3(0,.05,.0)],
    ["stretch","Потягивается",0.,Vector3(1.1,.35,-.3),Vector3(0,.15,.0)],
    ["meow","Мяукает",0.,Vector3(-.4,.36,-.85),Vector3(0,.2,-.08)],
    ["nuzzle","Подставляет голову под руку",0.,Vector3(-.7,.42,-.75),Vector3(0,.2,.0)],
    ["eat","Ест",0.,Vector3(-.7,.33,-.7),Vector3(0,.1,-.08)],
    ["stand_up","Встаёт",0.,Vector3(.95,.35,-.5),Vector3(0,.15,.02)],
    ["jump_up","Запрыгивает",0.,Vector3(1.8,.55,-.7),Vector3(0,.28,-.2)],
    ["jump_down","Спрыгивает",0.,Vector3(1.8,.55,-1.2),Vector3(0,.23,-.32)],
    ["stalk","Крадётся",4.,Vector3(1.1,.28,-.25),Vector3(0,.12,.03)],
    ["stalk","Крадётся, спереди",3.,Vector3(-.45,.28,-1.05),Vector3(0,.12,0)],
    ["ambush","Затаилась и виляет задом",3.,Vector3(.75,.34,.75),Vector3(0,.1,.03)],
    ["pounce","Прыгает из засады",0.,Vector3(1.75,.45,-.6),Vector3(0,.14,-.36)],
    ["swat","Бьёт лапой бабочку",0.,Vector3(1.05,.35,-.75),Vector3(0,.2,-.02)],
    ["hop","Подскакивает боком",0.,Vector3(.5,.4,-1.2),Vector3(-.1,.15,0)],
    ["hop","Подскакивает, сбоку",0.,Vector3(1.2,.35,-.2),Vector3(-.1,.15,0)],
    ["roll_over","Валится на спину",0.,Vector3(-.75,.6,-.75),Vector3(.06,.08,0)],
    ["play_back","Играет на спине",6.4,Vector3(-.75,.6,-.75),Vector3(.06,.08,0)],
    ["play_back","Играет на спине, сверху",3.2,Vector3(-.15,1.05,-.35),Vector3(.12,.05,0)],
    ["roll_up","Перекатывается и вскакивает",0.,Vector3(-.75,.6,-.75),Vector3(.06,.08,0)],
    ["wash_side","Моет лапу лёжа",6.,Vector3(-.7,.45,-.6),Vector3(0,.07,-.02)]]}
# When the cat is in the air, seconds, how far and high the film throws him, how far to the right and how high the arc is.
const AIR={"grey":{"jump_up":[.95,1.33,.64,.36,0.,.16],"jump_down":[.80,1.13,.64,-.36,0.,.056]},"ginger":{"jump_up":[.70,1.05,.64,.36,0.,.16],"jump_down":[.60,.90,.64,-.36,0.,.056],"pounce":[.36,.70,.72,0.,0.,.13],"hop":[.34,.62,0.,0.,-.2,.07]}}
const SPEED={"grey":{"walk":.5036,"trot":.8},"ginger":{"walk":.5368,"trot":1.15,"run":3.,"stalk":.25}}

func _initialize():
    film.call_deferred()

func film():
    var only=Array(OS.get_cmdline_user_args())
    var kind="ginger" if "ginger" in only else "grey"
    only.erase(kind)
    var leaps=AIR[kind]
    var speed=SPEED[kind]
    var farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    for other in ["Milking/Hands","Player/Boots","Canvas","Valley/Wind in the grass","Valley/Buttercups and chicory"]:farm.get_node(other).hide() # the grass covers the paws
    farm.get_node("Player").set_physics_process(false)
    farm.get_node("Player").set_process_unhandled_input(false)
    farm.get_node("Herd").set_process(false)
    farm.show_hints=false
    farm.moves.set_process(false)
    AudioServer.set_bus_mute(0,true)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    await process_frame
    farm.set_process(false)
    farm.daylight(.42)
    var cat=load("res://meshes/cat_%s.glb"%kind).instantiate()
    farm.add_child(cat)
    cat.find_children("*","MeshInstance3D",true,false)[0].material_override=load("res://shaders/cat_%s.tres"%kind)
    var player=cat.find_children("*","AnimationPlayer",true,false)[0]
    player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    var box=MeshInstance3D.new()
    box.mesh=BoxMesh.new()
    box.mesh.size=Vector3(.7,.36,.7)
    box.material_override=StandardMaterial3D.new()
    box.material_override.albedo_color=Color("7d6248")
    box.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    farm.add_child(box)
    var eyes=Camera3D.new()
    farm.add_child(eyes)
    eyes.make_current()
    eyes.fov=34
    var layer=CanvasLayer.new()
    root.add_child(layer)
    var title=Label.new()
    title.position=Vector2(40,28)
    title.add_theme_font_size_override("font_size",40)
    title.add_theme_color_override("font_outline_color",Color(0,0,0,.6))
    title.add_theme_constant_override("outline_size",10)
    layer.add_child(title)
    var herd=farm.get_node("Herd")
    for s in SCENES[kind]:
        if not only.is_empty() and not s[0] in only:continue
        title.text=s[1]
        player.play(s[0])
        player.seek(0.,true)
        var length=s[2] if s[2]>0. else player.get_animation(s[0]).length+(.3 if s[0]!="eat" else 0.)
        var home=Transform3D(Basis(Vector3.UP,PI*.86),Vector3(-9.6,0,3.4))
        box.visible=s[0] in leaps and leaps[s[0]][3]!=0.
        var t=0.
        while t<length:
            var at=home*Vector3(0,0,speed.get(s[0],0.)*((length/4. if s[0]=="run" else 0.)-t))
            at.y=herd.ground(at)
            if s[0] in leaps:
                var a=leaps[s[0]]
                var u=clampf((t-a[0])/(a[1]-a[0]),0.,1.)
                var from=.36 if a[3]<0. else 0.
                at=home*Vector3(a[4]*u,0,-a[2]*u)
                at.y=herd.ground(home.origin)+from+a[3]*u+a[5]*4.*u*(1.-u)
                var edge=home*Vector3(0,0,-a[2]-.2 if a[3]>0. else .13)
                box.global_transform=Transform3D(home.basis,Vector3(edge.x,herd.ground(home.origin)+.18,edge.z))
            cat.global_transform=Transform3D(home.basis,at)
            var stage=cat.global_transform if s[0] in speed else Transform3D(home.basis,Vector3(home.origin.x,herd.ground(home.origin),home.origin.z))
            eyes.global_position=stage*s[3]
            eyes.look_at(stage*s[4])
            await process_frame
            # A covered window is not drawn, the film would repeat its last frame.
            if not DisplayServer.window_can_draw():RenderingServer.force_draw(false)
            player.advance(1./30.)
            t+=1./30.
    quit()
