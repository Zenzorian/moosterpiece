extends SceneTree
# All the moves of the cat on the farm, a film for the eye, about a minute.
# Godot --resolution 1280x720 --fixed-fps 30 --write-movie previews/cat/moves.avi -s res://tests/cat_film.gd        after --: names of clips, to film only them

# Clip, what is written, seconds (0 is one round), the camera and what it looks at, both as seen by the cat.
const SCENES=[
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
    ["lounge","Сидит по-человечески",8.,Vector3(.25,.42,-1.15),Vector3(0,.18,0)]]
# When the cat is in the air, seconds, and how far and high the film throws him.
const AIR={"jump_up":[.95,1.33,.64,.36],"jump_down":[.80,1.13,.64,-.36]}
const SPEED={"walk":.5036,"trot":.8}

func _initialize():
    film.call_deferred()

func film():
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
    var cat=load("res://meshes/cat_grey.glb").instantiate()
    farm.add_child(cat)
    cat.find_children("*","MeshInstance3D",true,false)[0].material_override=load("res://shaders/cat_grey.tres")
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
    var only=OS.get_cmdline_user_args()
    for s in SCENES:
        if not only.is_empty() and not s[0] in only:continue
        title.text=s[1]
        player.play(s[0])
        player.seek(0.,true)
        var length=s[2] if s[2]>0. else player.get_animation(s[0]).length+(.3 if s[0]!="eat" else 0.)
        var home=Transform3D(Basis(Vector3.UP,PI*.86),Vector3(-9.6,0,3.4))
        box.visible=s[0] in AIR
        var t=0.
        while t<length:
            var at=home*Vector3(0,0,-SPEED.get(s[0],0.)*t)
            at.y=herd.ground(at)
            if s[0] in AIR:
                var a=AIR[s[0]]
                var u=clampf((t-a[0])/(a[1]-a[0]),0.,1.)
                var from=.36 if a[3]<0. else 0.
                at=home*Vector3(0,0,-a[2]*u)
                at.y=herd.ground(home.origin)+from+a[3]*u+.16*4.*u*(1.-u)*(1. if a[3]>0. else .35)
                var edge=home*Vector3(0,0,-a[2]-.2 if a[3]>0. else .13)
                box.global_transform=Transform3D(home.basis,Vector3(edge.x,herd.ground(home.origin)+.18,edge.z))
            cat.global_transform=Transform3D(home.basis,at)
            var stage=cat.global_transform if s[0] in SPEED else Transform3D(home.basis,Vector3(home.origin.x,herd.ground(home.origin),home.origin.z))
            eyes.global_position=stage*s[3]
            eyes.look_at(stage*s[4])
            await process_frame
            # A covered window is not drawn, the film would repeat its last frame.
            if not DisplayServer.window_can_draw():RenderingServer.force_draw(false)
            player.advance(1./30.)
            t+=1./30.
    quit()
