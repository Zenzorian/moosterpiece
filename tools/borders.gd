extends "res://tools/yard.gd"
# Rebuild the three independently waterable beds. Dimensions are measured to the outer stones.
const STONE=[Color("c3a38a"),Color("c3b9aa"),Color("a8998e"),Color("b29479"),Color("cbbb96"),Color("968680")]
const PETALS=[Color("ffdd94"),Color("ff8c73"),Color("c93e58"),Color("fdb334"),Color("fff8db"),Color("8c88df")]
var status=OK
func stone_row(p,forward,outward,length):
    var count=roundi(length/.233)
    var step=length/count
    for i in count:
        var q=p+forward*((i+.5)*step)+outward*r(-.012,.012)
        var high=r(.045,.074)
        var w=step*.496
        var d=r(.072,.085)
        var c=STONE.pick_random()
        var rim=[]
        for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
            var a=forward*w*corner.x
            var b=outward*d*corner.y
            for k in 2:
                var v=a*r(.62,.86)+b if k==1 else a+b*r(.52,.8)
                rim.append(q+v*.87+U*(high-r(0.,.01)))
        for k in 8:
            var a=rim[k]
            var b=rim[(k+1)%8]
            var n=((a+b)*.5-q-U*high).normalized()
            var offset=n*.012-U*.018
            var idx=vertices.size()
            vert(a,U,c)
            vert(b,U,c)
            vert(q+U*high,U,c*1.058)
            tri(idx,idx+1,idx+2)
            plane(a,b,b+offset,a+offset,(n+U).normalized(),c*.953)
            plane(a+offset,b+offset,b+offset-U*.1,a+offset-U*.1,n,c*.74)

func spike(p,h,c):
    var lean=radial(randf()*TAU)
    rosette(p,.225,Color("447549"))
    for j in 3:
        var top=p+U*h*r(.68,1.02)+radial(j*2.39)*.124+lean*.088
        rod(p,top,.007,.003,FOLIAGE,4,0.,false)
        for l in 6:
            var a=p.lerp(top,.09+l*.082)
            leaf(a,a+radial(2.395*l)*.118+U*.073,.029,Color("5e8934"))
        for k in 15:
            var d=radial(k*2.39)
            var q=p.lerp(top,1.-.025*k)
            var v=.019+k*.0017
            var tint=c.lerp(Color("f9ddff"),.62*exp(-k*.32))
            flower(q+d*v*.72,d+U*.76,v,tint,5,CREAM)

func daisy(p,h,c):
    rosette(p,.204,Color("699331"))
    var leaves=Color("53842e")
    for j in 5:
        var tip=p+U*h*r(.7,1.11)+radial(j*2.4)*r(.081,.211)
        rod(p,tip,.006,.004,leaves,4,0.,false)
        for k in 5:
            var q=tip.lerp(p,.286+.123*k)
            leaf(q,q+radial(k*2.4)*r(.067,.147)+U*.077,.029,leaves)
        var normal=(tip-p).normalized()+radial(j*2.4)*.58
        flower(tip,normal,r(.055,.088),c,13,Color("a34919") if c.g<.82 else BRASS,2)

func peony(p,h,c):
    rosette(p,.237,Color("608039"))
    for j in 4:
        var d=radial(j*2.4)
        var end=p+U*h*r(.68,1.15)+d*r(.083,.197)
        rod(p,end,.008,.004,FOLIAGE,4,0.,false)
        for k in 8:
            var q=end.lerp(p,.16+.097*k)
            var axis=radial(k*2.4)
            leaf(q,q+axis*.138+U*.061,.05,Color("51723c")*r(.87,1.27))
        var n=(end-p).normalized()+d*.57
        if j==3:
            oval(end,Vector3(.031,.046,.029),c,6,4)
        else:
            var size=r(.081,.111)
            flower(end,n,size,c,9,Color("ffa32e"),3)
            flower(end+n.normalized()*.026,n,size*.64,c.lerp(CREAM,.23),7,c*.8,2)

func border(key,size,theme):
    var w=size.x
    var d=size.y
    start(key)
    plank(-X*(w-.111)*.5,X*(w-.111)*.5,d-.11,.032,Color("704a30"),U,0.)
    for sign_side in [-1,1]:
        stone_row(-X*w*.5+Z*(d-.158)*.5*sign_side,X,Z*sign_side,w)
        stone_row(-Z*(d-.32)*.5+X*(w-.158)*.5*sign_side,Z,X*sign_side,d-.32)
    for j in int(w*d*16.):
        var q=Vector3(r(.164-w*.5,w*.5-.164),.016,r(.164-d*.5,d*.5-.164))
        oval(q,Vector3(.045,.014,.036)*r(.43,1.18),Color("835339")*r(.63,1.27),5,2,.2)
    var first=vertices.size()
    # Back row of spires, medium groups and low spreading drifts facing the path.
    var along=X if theme==0 else Z
    var back=Z if theme==0 else X
    var width=w if theme==0 else d
    var depth=d if theme==0 else w
    var columns=maxi(2,roundi((width-.4)/.39))
    for row in 3:
        for j in columns:
            var q=along*((width-.511)*((j+.5+randf()*.59-.295)/columns-.5))+back*((row-1)*(depth-.56)*.5+r(-.056,.056))
            var zone=(j/3+theme)%4
            if row==2:
                if zone==1:peony(q,r(.55,.786),PETALS[1])
                else:spike(q,r(.634,1.015),[Color("7159c5"),Color("ee719b"),Color("9b66cb"),Color("678fe1")][zone])
            elif row==1:
                if j%5==0:rosette(q,.365,Color("63894c"))
                elif zone==0 or zone==3:peony(q,r(.354,.522),PETALS[1 if j%3 else 2])
                else:daisy(q,r(.386,.628),PETALS[[0,4,3,4][zone]])
            else:
                if j%4==1:rosette(q,r(.163,.25),Color("93b14d"))
                else:posy(q,r(.148,.251),[CREAM,Color("7da9ff"),Color("f38e3a"),CREAM][zone],8)
    for i in range(first,vertices.size()):
        var h=maxf(0.,vertices[i].y)
        extra[i]=Vector2(extra[i].x,h*h*.057+h*.014)
    finish()
    save_resource(key)
    start(key+"_damp_earth")
    var a=X*(w*.5-.136)
    var b=Z*(d*.5-.136)
    var p=U*.023
    plane(p-a-b,p+a-b,p+a+b,p-a+b,U,Color("382425"))
    finish(false)
    save_resource(key+"_damp_earth")
func save_resource(key):
    var code=ResourceSaver.save(item.mesh,"res://meshes/"+key+".res",ResourceSaver.FLAG_COMPRESS)
    if code!=OK:status=code
func _initialize():
    seed(527)
    noise.frequency=1.
    border("north_border",Vector2(10.53,1.4),0)
    border("west_border",Vector2(1.14,1.10),1)
    border("west_border_south",Vector2(1.14,1.8),2)
    print("Beds ",error_string(status)," faces ",tris)
    yard.free()
    quit(status)
