"""The poses and the clips of the ginger cat, young and playful. Read by Source/cat_moves.py, which says what a pose is."""
# ---- The poses everything goes between ----
LIES=(2.4,.05)
# She sits with a round back: were it straight, the ruff would be pressed between the chin and the breast and fall in.
# The belly is drawn in, or its long hair comes out in front of the fore paws.
SIT=down(put(STAND,y=.8,z=-10,hp=50,ap=-10,bp=-10,cp=-10,np=-16,Hp=0,fly=9,fry=9,flx=-2.6,frx=2.6,hlm=80,hrm=80,belly=-4,hlx=-5.6,hrx=5.6,hlw=11,hrw=-11,hly=1,hry=1,hlk=28,hrk=28,
    **tail([-60,-50,-30,-10,0,4],[34,70,102,128,150,168])))
LIE=down(put(STAND,z=-10.5,hp=2,ap=2,bp=1,cp=-2,np=-10,Hp=2,sl=-4,sr=-4,flx=-2.9,fly=15.0,flz=1.1,frx=2.2,fry=16.5,frz=1.1,flw=-4,frw=14,flk=26,frk=26,hly=-3.5,hry=-3.5,hlx=-6.2,hrx=6.2,hlm=78,hrm=78,hlk=34,hrk=34,hlw=12,hrw=-12,
    **tail([-60,-40,-20,0,0,0],[24,50,76,100,120,136])),-1.0)
# Asleep on her side, all stretched out.
SIDE=down(put(STAND,z=-12,hr_=82,ap=5,bp=4,cp=3,ay=4,by=-2,cy=-2,ny=8,Hp=-6,Hy=10,Hr=76,lid=1,el=6,er=6,**tail([-10,-6,0,0,0,0],[4,-6,-16,-26,-36,-44])))
for _ in range(2):
    for l,at,k in (('fl',(0,15.5,7.5),10),('fr',(2.4,13,4.0),-25)):SIDE=inside(SIDE,l,at,-50,k=k)
    for l,at,k in (('hl',(0,-15,3.5),8),('hr',(2.2,-17.5,4.0),-30)):SIDE=inside(SIDE,l,at,-50,m=-30,k=k)
    SIDE=down(SIDE)
CURL=put(STAND,z=-12,hr_=58,Hp=-14,Hy=200,Hr=22,lid=1,el=8,er=8,sl=6,sr=6,flk=10,frk=-20,hlk=10,hrk=-30,**tail([-30,-14,0,0,0,0],[-42,-74,-104,-130,-152,-172]))
CURL=down(put(coil(CURL,((46,0),(38,4),(40,8),(44,14))),flx=-12,fly=-9,flz=2.0,flw=150,flk=35,frx=-13.5,fry=-11,frz=1.2,frw=170,hlx=-7,hly=-9,hlz=3.0,hlw=80,hlm=76,hlk=60,hrx=-8,hry=-12,hrz=1.2,hrw=86,hrm=60),-1.0)
EAT=put(STAND,belly=-2.5,z=-2.6,hp=-6,ap=-5,bp=-3,cp=-2,np=-60,Hp=-48,sl=14,sr=14,flx=-3.3,frx=3.3,fly=9.6,fry=8.6,flk=12,frk=12,el=6,er=6,lid=.2,**tail([-34,-40,-30,-10,4,10],[4,8,16,26,36,46]))

# ---- The clips ----
UPRIGHT=tail([28,52,70,80,78,58],[0]*6) # the tail she carries when she is glad
# Standing: she cannot keep still, the head turns quickly to this and that, the tail plays.
def over(t,p):
    a=wave(t,6);look=hold(t,.7,1.0,1.9,2.2)-1.1*hold(t,2.2,2.55,3.4,3.7)+.5*hold(t,4.4,4.65,5.3,5.6)
    p=add(p,x=.35*a,hr_=.8*a,ay=1.0*a,z=-.15-.1*wave(t,3),Hy=26*look,ny=8*look,Hr=5*bell(t,2.5,3.6)-8*hold(t,4.4,4.65,5.3,5.6),Hp=5*hold(t,.7,1.0,1.9,2.2))
    return blink(twitch(twitch(swish(breathe(p,t,2),t,3,14,8),t,'er',1.5),t,'el',4.0),t,.62,2.3,4.3)
clip('stand',6,[(0,STAND)],True,over=over)
# She walks lightly on short quick steps, the tail straight up with its tip bent over.
def over(t,p,f):
    a=wave(f,1,.10);b=wave(f,.5,.12)
    p=add(p,z=-.5+.45*b,x=.5*wave(f,1,.60),hr_=2.6*a,hy=4.6*wave(f,1,.32),hp=.8*b,ay=-3*wave(f,1,.32),by=-2.2*wave(f,1,.32),cy=-1.2*wave(f,1,.32),ar=-1.8*a,br=-1.0*a,cr=-.8*a,np=1.4*wave(f,.5,.4),Hp=2+1.6*wave(f,.5,.35),belly=-2.2)
    p=put(p,**UPRIGHT);return swish(p,t,19/30,10,5)
gait('walk',19/30,34,(.60,.56),{'hl':0,'fl':.75,'hr':.5,'fr':.25},(3.4,3.4),(2.8,2.6),over)
def over(t,p,f):
    b=wave(f,.5,.02)
    p=add(p,z=-.6+.9*b,hr_=1.6*wave(f,1,.1),hy=2.6*wave(f,1,.3),ay=-2.2*wave(f,1,.3),by=-1.6*wave(f,1,.3),hp=1.4*wave(f,.5,.3),np=1.8*wave(f,.5,.25),Hp=1+1.8*wave(f,.5,.2),el=4,er=4,belly=-2.2,fly=.7,fry=.7,hly=-.6,hry=-.6)
    p=put(p,**tail([22,44,60,70,68,46],[0]*6));return swish(p,t,.4,7,10)
gait('trot',.4,46,(.40,.40),{'hl':0,'fr':.02,'hr':.5,'fl':.52},(4.2,3.6),(2.8,2.6),over)
# A gallop: both hind paws push, she flies stretched out, lands on the fore paws one after the other and gathers under herself.
def over(t,p,f):
    g=wave(f,1,.17) # 1 gathered, the back round; -1 stretched out
    p=add(p,y=.8+1.2*g,z=-.9+1.0*wave(f,.5,-.02)+.9*g,hp=-1+9*g+4*wave(f,1,-.12),ap=-8.5*g,bp=-7*g,cp=-2*g,np=-4+6*wave(f,1,.42),Hp=-2+3*wave(f,1,.40),el=14,er=14,belly=-5,hly=-1.1,hry=-1.1,fly=.8,fry=-.1)
    p=put(p,**tail([16,26,34,36,28,10],[0]*6));return swish(p,t,1/3,3,14)
gait('run',1/3,100,(.155,.15),{'hl':0,'hr':.93,'fl':.52,'fr':.41},(4.4,3.2),(3.0,3.4),over,trail=.5)
# Sitting: she looks about and cannot leave the end of her tail in peace.
def over(t,p):
    a=hold(t,1.0,1.4,2.5,2.8)-1.2*hold(t,4.4,4.75,5.9,6.3);p=add(p,Hy=-24*a,ny=-8*a,Hr=4*a-9*hold(t,5.0,5.25,5.6,5.9),Hp=3*abs(a));p[N['t6p']]+=16*bell(t,.5,1.2)+20*bell(t,3.0,3.8)+14*bell(t,3.9,4.5)+18*bell(t,6.4,7.2);p[N['t5p']]+=6*bell(t,3.0,3.8)
    p[N['lid']]=max(p[N['lid']],.45*hold(t,6.6,7.0,7.4,7.8));return blink(twitch(twitch(breathe(p,t,8/3),t,'el',3.2),t,'er',5.4),t,.7,2.6,4.3)
clip('sit',8,[(0,SIT)],True,over=over)
def over(t,p):
    p=add(p,Hp=-1-2*wave(t,7,-.1),Hy=16*hold(t,2.6,3.1,4.3,4.8),ny=5*hold(t,2.5,3.0,4.2,4.7));p[N['lid']]=max(.1,.95*hold(t,.5,1.1,1.8,2.3));p[N['t6p']]+=24*bell(t,2.0,2.8)+20*bell(t,4.9,5.7);return twitch(breathe(p,t,7/3,2.0),t,'er',3.7)
clip('lie',7,[(0,LIE)],True,over=over)
# She runs in her sleep: the paws twitch, twice and once more.
def over(t,p):
    p=breathe(p,t,3,3.2)
    for k,(leg,at) in enumerate((('fl',3.4),('fl',3.72),('hl',3.6),('fl',4.5))):d=bell(t,at,at+.24);p[N[leg+'p']]-=18*d;p[N[leg+'y']]-=.6*d
    p=twitch(p,t,'el',1.6);p[N['t6w']]-=12*bell(t,3.3,4.3);return p
clip('sleep_side',6,[(0,SIDE)],True,over=over)
def over(t,p):p=breathe(p,t,3,3.4);p=add(p,Hp=.8*wave(t,3,-.2),t6w=5*bell(t,1.4,2.4));return twitch(p,t,'el',4.2)
clip('sleep_curl',6,[(0,CURL)],True,over=over)
def over(t,p):
    up=hold(t,3.1,3.5,4.1,4.5);b=wave(t,.4);p=add(p,np=1.4*b*(1-up)+22*up,Hp=2.2*wave(t,.4,.1)*(1-up)+30*up,Hy=14*up,Hr=4*wave(t,5/3),jaw=(.16+.16*wave(t,.4,.25))*(1-.35*up),tongue=.16*max(0,wave(t,.4,.4))*(1-up),lid=-.1*up)
    return swish(breathe(p,t,2.5),t,2.5,8,4)
clip('eat',5,[(0,EAT)],True,over=over)

S0,I0,L0,C0=FIRST('stand'),FIRST('sit'),FIRST('lie'),FIRST('sleep_curl')
# She sits down at once, the hind paws hop in, and is up again just as quickly.
half=add(mix(S0,I0,.5),z=.6,hp=-6,Hp=-6,np=-3)
clip('sit_down',1.3,[(0,S0),(.3,add(S0,hp=6,z=-1.1,y=.6,Hp=-4,np=-3)),(.65,half),(1.05,add(I0,z=-.25,Hp=-4)),(1.3,I0)],steps=[('hl',.1,.38,add(I0,hlm=-26,hly=-4),1.8),('hr',.32,.62,add(I0,hrm=-18,hry=-2),1.8),('hl',.6,.9,I0,1.1),('hr',.72,1.05,I0,.9),('fl',.45,.65,I0,.6),('fr',.7,.9,I0,.6)],over=lambda t,p:blink(p,t,.8))
clip('stand_up',1.1,[(0,I0),(.25,add(I0,y=1.4,hp=-4,np=-6,Hp=-5)),(.6,add(mix(I0,S0,.6),y=1.3,Hp=-5,np=-4)),(.9,add(S0,y=.4,z=.4,Hp=3)),(1.1,S0)],steps=[('hl',.3,.6,add(S0,hly=2),1.6),('hr',.48,.8,S0,1.8),('hl',.75,1.0,S0,1.1),('fl',.2,.4,S0,.6),('fr',.42,.62,S0,.6)])
low=add(mix(I0,L0,.55),z=.8,Hp=-5,np=-3)
clip('lie_down',1.7,[(0,I0),(.3,add(I0,y=.5,Hp=-6,np=-4)),(.85,low),(1.3,add(L0,z=-.15,Hp=-5)),(1.7,L0)],steps=[('fl',.12,.42,add(I0,fly=4,flz=.1),2.0),('fr',.36,.7,add(I0,fry=7),2.0),('fl',.62,.95,L0,1.8),('fr',1.0,1.5,L0,2.6),('hl',.5,1.0,L0,.6),('hr',.65,1.15,L0,.6)],over=lambda t,p:blink(p,t,1.15))
PAWS=[(leg,held(L0,leg),held(C0,leg)) for leg in ('fl','fr')]
def over(t,p):
    # As with the grey cat the fore paws go round with the breast.
    D,place=solve(p);w=ease((t-.35)/1.2)
    for leg,a,b in PAWS:q=place['Chest']+D['Chest']@a.lerp(b,w);p=put(p,**{leg+'x':q.x,leg+'y':q.y,leg+'z':max(q.z,1.1)})
    return add(p,frk=-30*bell(t,.35,1.1))
clip('curl_up',2.4,[(0,L0),(.45,add(L0,z=1.3,hr_=14,ny=14,Hy=34,Hp=-10)),(.85,add(mix(L0,C0,.35),z=3.4,Hp=-6,lid=-.2)),(1.25,add(mix(L0,C0,.65),z=2.2,Hp=-6,lid=-.45)),(1.8,put(add(C0,z=.2,Hp=6),lid=.35)),(2.4,C0)],steps=[('hl',.6,1.4,C0,1.1),('hr',.2,.8,C0,1.6)],over=over)
BOW=put(STAND,belly=-2.5,y=-2.3,z=.6,hp=-20,ap=-10,bp=-4,cp=10,np=22,Hp=8,sl=26,sr=26,fly=17.6,fry=18.6,flx=-3.7,frx=3.7,flk=6,frk=6,el=20,er=20,lid=1,**tail([50,62,66,58,40,20],[0]*6))
OUT=put(STAND,belly=-2.5,y=3.4,z=-2.0,hp=4,ap=3,bp=3,cp=3,np=6,Hp=10,fly=11,fry=11.6,hry=-17.8,hrx=3.8,hrz=2.0,hrp=-66,hrm=-62,hly=-4.8,lid=.8,el=8,er=8,**tail([4,-12,-20,-12,4,18],[0]*6))
def over(t,p):
    j=hold(t,.85,1.15,1.45,1.75);p=add(p,jaw=.7*j,lift=.8*j);s=hold(t,.7,1.0,1.6,1.9);p=add(p,Hp=.6*s*wave(t,.1),y=.08*s*wave(t,.1));p[N['t6w']]+=20*s*wave(t,.8);return p
clip('stretch',3.6,[(0,S0),(.75,BOW),(1.7,add(BOW,y=-.6,cp=2)),(2.2,add(STAND,y=1.9,Hp=2,lid=.3)),(2.6,OUT),(3.0,add(OUT,y=.5)),(3.35,add(S0,z=.2)),(3.6,S0)],steps=[('fl',.2,.52,BOW,1.6),('fr',.42,.76,BOW,1.6),('fl',1.8,2.05,OUT,1.2),('fr',1.98,2.22,OUT,1.2),('hr',2.2,2.6,OUT,1.1),('hr',2.98,3.32,S0,1.1),('fl',3.0,3.25,S0,1.0),('fr',3.18,3.42,S0,1.0),('hl',1.95,2.18,OUT,.8),('hl',3.28,3.5,S0,.8)],over=over)
W0=put(add(I0,x=-.9,hr_=-3,cp=-6,Hp=-26,Hy=-10,Hr=-8,np=-14),lid=.45,sr=-6)
def wash(t,p):
    # Four quick licks, once over the ear, a few licks more. The paw is bent over the head: straight up, its wrist would fold flat.
    t=t*5.8/4.2;a=hold(t,.35,.95,4.9,5.5)
    D,place=solve(p);on=lambda b,v:place['Head']+D['Head']@(b-AT['Head']+V(v));mouth=on(TIP['Tongue'],(0,1.0,-.9));ear=on(AT['EarR'],(.9,1.3,-.3));cheek=on(TIP['Tongue'],(3.6,-1.3,-.3))
    lick=.5+.5*wave(t,.36,-.25);l=hold(t,.9,1.1,2.25,2.4)+hold(t,3.45,3.6,4.5,4.7)
    rub=hold(t,2.4,2.75,3.2,3.5);round_=max(0,min(1,(t-2.55)/.42)) if t<2.97 else 1-max(0,min(1,(t-2.97)/.40))
    to=mouth.lerp(cheek.lerp(ear,.7*ease(round_)),rub)+V((0,.3,-.8*lick*l))
    base=V([p[N['fr'+k]] for k in 'xyz']);c=base.lerp(to,a);c.y+=3.4*4*a*(1-a)*.6
    q=put(p,frx=c.x,fry=c.y,frz=c.z,frp=(136+30*rub)*a,frw=14*a-22*rub*a,frr=-10*a+2*rub*a,frk=(14+10*rub)*a)
    q=add(q,tongue=.62*lick*l,jaw=.26*l,Hp=5*(lick-.5)*l-10*rub,Hr=-16*rub,Hy=10*rub,np=-6*rub,er=24*rub*ease(round_),sr=20*rub*a);return blink(q,t,2.5)
clip('wash',4.2,[(0,I0),(.65,W0),(3.5,W0),(4.2,I0)],over=wash)
def over(t,p):
    j=hold(t,.4,.9,1.3,1.7);p=add(p,Hp=20*hold(t,.2,.9,1.25,1.9),np=6*hold(t,.2,.9,1.25,1.9),jaw=1.05*j,lift=1.0*j,tongue=.18*j,el=26*j,er=26*j);p[N['lid']]=max(p[N['lid']],hold(t,.35,.75,1.4,1.9));return add(p,jaw=.14*bell(t,1.85,2.15))
clip('yawn',2.4,[(0,I0),(2.4,I0)],over=over)
def over(t,p):
    j=hold(t,.28,.4,.6,.8);p=add(p,Hp=14*hold(t,.05,.35,.75,1.1),np=6*hold(t,.05,.35,.75,1.1),jaw=.5*j,lift=.3*j,el=-4*j,er=-4*j,z=.3*j);p[N['lid']]=max(p[N['lid']],.3*j)
    for k,q in enumerate(tail([20,40,56,62,56,36],[0]*6).values()):
        if k%2==0:i=N['t%dp'%(k//2+1)];p[i]+=(q-p[i])*hold(t,.02*k,.4,.75,1.18)
    return p
clip('meow',1.2,[(0,S0),(1.2,S0)],over=over,lag=False)
# The whole cat goes up under the hand: on the tips of the hind paws, the tail a trembling candle.
def over(t,p):
    u=hold(t,.1,.55,1.7,2.2);s=hold(t,.5,.9,1.0,1.45);v=hold(t,1.15,1.45,1.6,1.95)
    p=add(p,Hp=17*u-6*s,np=9*u,cp=5*u,bp=3*u,sl=-11*u,sr=-11*u,z=.7*u,y=1.0*u,Hr=-24*s+18*v,Hy=18*s-14*v,ny=6*s-5*v,x=.5*s-.4*v,el=12*u,er=12*u);p[N['lid']]=max(p[N['lid']],hold(t,.2,.5,1.8,2.2))
    for k in range(1,7):i=N['t%dp'%k];p[i]+=((46,72,86,90,84,56)[k-1]-p[i])*hold(t,.05+.03*k,.55+.03*k,1.65,2.3);p[N['t%dw'%k]]+=1.2*k*wave(t,.12,.1*k)*hold(t,.7,.9,1.5,1.7)
    return p
clip('nuzzle',2.4,[(0,S0),(2.4,S0)],over=over,lag=False)
# Jumps keep to their place: between LEAVE and LAND the game carries the cat along the arc.
LEAVE,LAND={'jump_up':.70,'jump_down':.60},{'jump_up':1.05,'jump_down':.90}
CROUCH=put(STAND,belly=-4,y=-1.6,z=-6.6,hp=6,ap=2,np=-4,Hp=16,fly=9.2,fry=9.7,hlm=26,hrm=26,hlk=14,hrk=14,sl=10,sr=10,el=4,er=4,**tail([-22,-22,-10,0,10,16],[0]*6))
PUSH=put(STAND,y=5,z=2.4,hp=34,ap=2,np=-12,Hp=14,fly=12.5,fry=13,flz=15,frz=14.6,flp=-34,frp=-34,flk=10,frk=10,hlp=-34,hrp=-34,hlz=1.6,hrz=1.6,hlm=-30,hrm=-30,**tail([-28,-34,-26,-10,0,8],[0]*6))
FLY=put(STAND,belly=-4,y=.6,z=2.2,hp=16,ap=-6,bp=-4,np=-6,Hp=2,fly=15.6,fry=16.4,flz=7,frz=7.8,flp=-10,frp=-10,hly=-13.6,hry=-12.6,hlz=4.8,hrz=5.5,hlp=-62,hrp=-62,hlm=-46,hrm=-44,**tail([18,14,8,6,8,14],[0]*6))
TOUCH=put(STAND,belly=-4,y=-.6,z=2.2,hp=-7,ap=-5,bp=-3,np=2,Hp=-2,fly=11,fry=12,sl=-6,sr=-6,hly=-8.2,hry=-7,hlz=4.8,hrz=5.5,hlp=-36,hrp=-34,hlm=-14,hrm=-12,**tail([34,30,20,8,0,0],[0]*6))
SINK=put(STAND,belly=-4,y=.4,z=-3.4,hp=2,ap=-3,np=-2,Hp=-4,sl=7,sr=7,fly=10,fry=10.7,hlm=18,hrm=18,hly=-5.6,hry=-4.9,**tail([14,4,-6,-6,2,10],[0]*6))
clip('jump_up',1.7,[(0,S0),(.25,add(S0,Hp=16,np=4,y=-.3)),(.55,CROUCH),(.70,PUSH),(.88,FLY),(1.05,TOUCH),(1.2,SINK),(1.5,add(S0,z=.3)),(1.7,S0)],lag=False,over=lambda t,p:swish(p,t,.2,5*hold(t,.3,.4,.55,.65)))
PEER=put(STAND,belly=-3,y=1,z=-2.2,hp=-6,ap=-4,bp=-5,cp=-4,np=-26,Hp=-34,fly=11,fry=12,sl=4,sr=4,hlm=12,hrm=12,**tail([10,4,0,0,8,18],[0]*6))
LEAN=put(STAND,y=4.4,z=1.8,hp=-20,ap=-3,bp=-2,np=-4,Hp=-22,fly=17.4,fry=18.4,flz=-4.6,frz=-4,flp=-30,frp=-30,hlp=-26,hrp=-26,hlz=1.3,hrz=1.3,hlm=-22,hrm=-22,**tail([20,14,8,4,6,12],[0]*6))
DROP=put(STAND,belly=-4,y=.6,z=6.4,hp=-19,ap=-3,np=2,Hp=-10,fly=14.2,fry=15.2,flz=2,frz=2.7,flp=-14,frp=-14,hly=-14,hry=-13.1,hlz=11.2,hrz=12,hlp=-66,hrp=-66,hlm=-52,hrm=-50,**tail([44,42,36,28,20,18],[0]*6))
HIT=put(STAND,belly=-4,y=-.3,z=4.6,hp=-15,ap=-5,bp=-3,np=6,Hp=-4,sl=-2,sr=-2,fly=11.2,fry=12.2,hly=-10.6,hry=-9.4,hlz=9,hrz=9.7,hlp=-46,hrp=-44,hlm=-26,hrm=-24,**tail([40,36,24,12,4,2],[0]*6))
clip('jump_down',1.6,[(0,S0),(.32,PEER),(.46,add(PEER,y=.6,z=-.6)),(.60,LEAN),(.75,DROP),(.90,HIT),(1.06,add(SINK,z=-.7)),(1.4,add(S0,z=.3)),(1.6,S0)],lag=False)

# ---- Play ----
# She steals up on something: the belly near the grass, the shoulder blades above the back, the head level and still.
def over(t,p,f):
    a=wave(f,1,.10)
    p=add(p,z=-4.8+.25*wave(f,.5,.12),y=-.4,x=.35*wave(f,1,.60),hr_=1.6*a,hy=3.4*wave(f,1,.32),ay=-2.2*wave(f,1,.32),by=-1.6*wave(f,1,.32),cy=-.8*wave(f,1,.32),hp=1,cp=-4,np=-44,Hp=1,sl=8,sr=8,slz=.8,srz=.8,el=-6,er=-6,belly=-3.5)
    p=put(p,**tail([-14,-20,-14,-4,2,6],[0]*6));return swish(p,t,1,9,3)
gait('stalk',1,25,(.68,.66),{'hl':0,'fl':.75,'hr':.5,'fr':.25},(3.0,2.8),(3.4,3.2),over)
# She lies in wait: pressed to the ground, only the rump sways from paw to paw before the leap.
WAIT=put(STAND,belly=-4,y=-1.6,z=-8.2,hp=-7,ap=5,bp=2,cp=-3,np=-46,Hp=2,fly=11.4,fry=12.8,flx=-3.6,frx=3.6,flk=16,frk=16,hlm=44,hrm=44,hlk=18,hrk=18,hly=-8.6,hry=-7.8,sl=12,sr=12,slz=.8,srz=.8,el=-6,er=-6,**tail([-20,-22,-14,-2,2,4],[0]*6))
def over(t,p):
    w=hold(t,.6,.9,2.0,2.3);s=wave(t,.4)*w;p=add(breathe(p,t,1.5,1.2),x=.9*s,hr_=5*s,hy=-5*s,ay=3*s,by=2*s,z=.5*w,Hp=-3*w)
    for l,k in (('hl',s),('hr',-s)):p=add(p,**{l+'z':1.0*max(0,k),l+'p':-14*max(0,k),l+'m':-6*max(0,k)})
    p[N['t6w']]+=26*wave(t,.75);p[N['t5w']]+=10*wave(t,.75,-.1);p[N['t6p']]+=12*bell(t,2.3,2.8);return blink(p,t,.15)
clip('ambush',3,[(0,WAIT)],True,over=over)
A0=FIRST('ambush')
# The leap from the ambush, both fore paws on the prey, and a look at what is under them.
LEAP=put(PUSH,y=6,z=.6,hp=20,Hp=8,flz=10,frz=9.6,fly=15,fry=15.6)
SOAR=add(FLY,hp=-6,z=1.0,Hp=-14,np=-6,flz=1.5,frz=1.5)
PIN=put(STAND,belly=-4,y=1.6,z=-1.6,hp=-20,ap=-4,bp=-3,cp=2,np=-30,Hp=-46,fly=15.2,fry=15.8,flx=-2.0,frx=2.0,flp=-6,frp=-6,sl=16,sr=16,flk=8,frk=8,hly=-8.4,hry=-7.4,hlm=-4,hrm=-4,el=-6,er=-6,**tail([40,56,60,50,30,16],[0]*6))
LEAVE['pounce'],LAND['pounce']=.36,.70
def over(t,p):
    for l,at in (('fl',1.42),('fr',1.56)):p[N[l+'z']]+=1.3*bell(t,at,at+.24)
    for l,at in (('hl',1.34),('hr',1.48)):p[N[l+'z']]+=.8*bell(t,at,at+.24)
    p=add(p,Hr=16*hold(t,.95,1.05,1.15,1.25)-12*hold(t,1.15,1.25,1.35,1.45));return swish(p,t,.4,9*hold(t,.75,.9,1.4,1.7))
clip('pounce',1.9,[(0,A0),(.20,add(A0,z=-.5,y=-1.0,Hp=4)),(.36,LEAP),(.53,SOAR),(.70,add(PIN,z=1.4,hp=6,Hp=16)),(.84,add(PIN,z=-.7)),(1.0,PIN),(1.35,PIN),(1.65,add(S0,Hp=-8,np=-4)),(1.9,S0)],lag=False,over=over)
# A butterfly over her head: she rises on the hind legs, strikes twice with one paw and claps with both.
REAR=put(STAND,belly=-3,y=-2.6,z=-2.6,hp=34,ap=4,bp=2,cp=2,np=-10,Hp=30,hly=-9.6,hry=-8.4,hlm=30,hrm=30,hlk=12,hrk=12,flx=-2.6,fly=13.5,flz=17,flp=-64,frx=3.4,fry=14.5,frz=21,frp=-40,el=-6,er=-6,**tail([-24,-30,-16,0,6,12],[0]*6))
def over(t,p):
    up=hold(t,.42,.6,1.55,1.75)
    for at,much in ((.70,1),(1.00,1),(1.34,.8)):
        b=bell(t,at-.14,at+.02);s=bell(t,at-.02,at+.20) # draws back, then strikes down and inwards
        p=add(p,fry=-1.5*b+4.5*s,frz=5*b-1.5*s,frx=1.0*b-2.6*s,frp=26*b-20*s,z=.5*s,hp=2*s,Hr=6*s*much,Hy=3*b-5*s)
        if much<1:p=add(p,fly=6*s-.5*b,flz=7*b+3*s,flx=.8*s-.6*b,flp=30*b+4*s,hp=2*s)
    return add(p,Hp=4*up*wave(t,.6),Hy=5*up*wave(t,.75))
clip('swat',2.2,[(0,S0),(.30,add(S0,y=-1.6,z=-1.8,Hp=22,np=4,Hy=6)),(.58,REAR),(1.50,REAR),(1.76,add(S0,y=.4,z=-1.2,hp=-3,Hp=-10,np=-4,fly=1.2,fry=1.6)),(1.95,add(S0,z=.2,Hp=10)),(2.2,S0)],lag=False,over=over)
# A hop sideways with the back in an arch and the tail in a hook, all four paws at once.
ARCH=put(STAND,belly=-9,y=.2,z=2.6,hp=30,ap=-24,bp=-26,cp=-10,np=4,Hp=-6,Hy=-34,ny=-10,Hr=6,fly=4.6,fry=5.6,flp=-10,frp=-10,hly=-7.4,hry=-6.4,hlp=-22,hrp=-22,hlm=-16,hrm=-16,el=16,er=16,**tail([56,82,74,48,16,-12],[0]*6))
LEAVE['hop'],LAND['hop']=.34,.62
def over(t,p):
    air=bell(t,.32,.64);p=add(p,hr_=-7*bell(t,.28,.66))
    for l,k in (('fl',1),('fr',.8),('hl',.8),('hr',1)):p=add(p,**{l+'z':2.6*k*air,l+'p':-16*air})
    for k in range(1,7):p[N['t%dw'%k]]+=1.4*k*wave(t,.13,.1*k)*hold(t,.3,.5,.9,1.1)
    return p
clip('hop',1.4,[(0,S0),(.24,add(ARCH,z=-4.2)),(.36,ARCH),(.60,ARCH),(.72,add(ARCH,z=-2.6)),(.86,add(ARCH,z=-.6)),(1.02,add(ARCH,z=-.6,Hr=-8)),(1.4,S0)],lag=False,over=over)
# On her back. A paw is given as if she stood and is carried along: a fore one with the breast, a hind one with the hips; w 0..1 leaves the paw where the pose has it.
def carry(p,leg,at,pitch=0,w=1,k=None):
    b='Chest' if leg[0]=='f' else 'Hips';D,place=solve(p);g=[p[N[leg+a]] for a in 'xyzpwr']
    c=V(g[:3]).lerp(place[b]+D[b]@(V(at)-AT[b]),w);e=turn(*g[3:]).to_quaternion().slerp((D[b]@turn(pitch)).to_quaternion(),w).to_matrix().to_euler('YXZ')
    q=put(p,**{leg+'x':c.x,leg+'y':c.y,leg+'z':c.z,leg+'p':degrees(e.x),leg+'w':degrees(e.z),leg+'r':degrees(e.y)})
    if leg[0]=='h':q=put(q,**{leg+'m':p[N[leg+'m']]*(1-w)+degrees(e.x)*w})
    if k is not None:q=put(q,**{leg+'k':p[N[leg+'k']]*(1-w)+k*w})
    return q
def floor(p,w=1):
    # Lifts her out of the ground, or with w=1 lays her on it.
    for _ in range(3):d=-.4-skin(p)[TRUNK,2].min();p=add(p,z=max(d,d*w))
    return p
def nod(p,pitch,yaw,roll):e=(solve(p)[0]['Chest']@turn(pitch,yaw,roll)).to_euler('YXZ');return put(p,Hp=degrees(e.x),Hy=degrees(e.z),Hr=degrees(e.y)) # the head turned against the breast
BACK=put(STAND,x=13,z=-10,hr_=168,hp=0,ap=-6,bp=-8,cp=-10,ay=8,by=10,cy=8,np=-40,ny=8,Hp=40,Hy=-26,Hr=146,belly=-2,**tail([-10,-6,0,0,0,0],[-6,-20,-38,-56,-74,-90]))
# She catches something over herself: the fore paws one after the other, now and then a kick.
def paws(p,t,w=dict.fromkeys(LEGS,1)):
    a,b=(max(0,wave(t,.8,q))**1.5 for q in (0,.5));u=wave(t,1.6);v=wave(t,1.6,.3)
    p=carry(p,'fl',(-3.0+1.2*a,14.5+3.5*a,9.5-4.5*a),-62+46*a,w['fl'],14);p=carry(p,'fr',(3.0-1.2*b,14.5+3.5*b,9.5-4.5*b),-62+46*b,w['fr'],14)
    p=carry(p,'hl',(-5.2,-8.5+1.0*u,6.4-1.4*max(0,u)),-24+10*u,w['hl'],34);return carry(p,'hr',(5.4,-9.5+1.0*v,6.8-1.4*max(0,v)),-28+10*v,w['hr'],34)
def over(t,p):
    a=wave(t,1.6,.1);p=add(breathe(p,t,1.6,1.2),hr_=6*a,ay=2*a,by=3*a,cy=2*wave(t,1.6,.2),Hy=9*wave(t,.8,.1),Hr=5*a,Hp=4*wave(t,1.6,.4));p[N['t6w']]+=24*wave(t,1.6);p[N['t5w']]+=14*wave(t,1.6,-.08);p[N['t4w']]+=6*wave(t,1.6,-.16)
    return paws(floor(p),t)
clip('play_back',3.2,[(0,BACK)],True,over=over)
B0=FIRST('play_back')
# She drops on her right shoulder and rolls over it onto her back; she gets up the same way. A paw is on the ground, then it goes round with the body.
LIMBS=W[:,[names.index(a+b) for a in ('Arm','Forearm','HalfArm','Shin','Hock') for b in 'LR']].sum(1)>.6
def rolling(t,p,lies,gone):
    # lies: from when to when she comes to lie on the ground. gone: the same for the paws to be with the body; the later moment first, when they come back.
    u=lambda k:ease((t-k[0])/(k[1]-k[0])) if k[1]>k[0] else 1-ease((t-k[1])/(k[0]-k[1]))
    p=floor(p,u(lies));w={l:u(k) for l,k in gone.items()};q=paws(p,0,w)
    for _ in range(2):p=add(p,z=max(0,-1.6-skin(q)[LIMBS,2].min()));q=paws(p,0,w)
    for l in LEGS:q[N[l+'z']]=max(.9,q[N[l+'z']]) # a paw goes over the ground, not through it
    return q
NOD=put(STAND,x=1.4,y=.6,z=-4.5,hp=-16,ap=-6,bp=-4,cp=-4,np=-30,Hp=-34,Hy=-14,Hr=26,hr_=8,flx=-2.4,fly=8,frx=1.0,fry=6.5,flk=20,frk=24,hlm=18,hrm=18,belly=-3,**tail([10,16,14,6,0,0],[0]*6))
SIDEWAYS=put(BACK,x=6,z=-13.5,hr_=92,np=-30,ay=2,by=2,cy=0,**tail([-10,-6,0,0,0,0],[-2,-8,-16,-24,-32,-40]))
SIDEWAYS=nod(SIDEWAYS,-38,8,-24)
clip('roll_over',1.8,[(0,S0),(.40,NOD),(.75,add(mix(NOD,SIDEWAYS,.62),z=-1.0)),(1.0,SIDEWAYS),(1.4,add(B0,hr_=8,Hr=8)),(1.8,B0)],lag=False,over=lambda t,p:rolling(t,p,(.45,.85),{'fr':(.3,.65),'fl':(.5,1.0),'hl':(.5,1.05),'hr':(.5,.9)}))
RISE=put(STAND,x=1.2,z=-8,hr_=14,Hr=6,hp=4,ap=-3,np=-10,Hp=6,belly=-4,hlm=30,hrm=30,flk=14,frk=14,hlk=16,hrk=16,**tail([0,0,4,8,10,12],[0]*6))
clip('roll_up',1.6,[(0,B0),(.22,add(B0,hr_=9,Hr=8)),(.55,SIDEWAYS),(.85,RISE),(1.08,add(S0,z=.9,hp=5,Hp=8)),(1.3,add(S0,z=-.6)),(1.6,S0)],lag=False,over=lambda t,p:rolling(t,p,(.8,.6),{'fl':(.72,.42),'fr':(.92,.66),'hl':(.76,.46),'hr':(.86,.56)}))
# Stretched out on her side she lifts her head and washes the upper paw, looks up, washes on.
LICK=put(SIDE,ay=9,by=10,cy=11,cp=-6,ny=7,np=-34,lid=.4,el=0,er=0,frx=-13.5,fry=12.5,frz=1.6,frp=-4,frw=70,frr=30,frk=10,belly=-2)
LICK=nod(LICK,-46,12,-22)
AGAINST=turn(-26,10,8).transposed()@turn(136,-14,10) # the paw before the mouth, as in the other washing
def over(t,p):
    look=hold(t,2.9,3.25,4.5,4.9);l=1-look;p=breathe(p,t,3,1.8);lick=.5+.5*wave(t,.4,-.25);p=add(p,Hp=(5*(lick-.5)-6)*l+10*look,Hy=-10*look,Hr=-14*look,ny=5*look,tongue=.62*lick*l,jaw=.26*l,lid=-.3*look,el=-4*look)
    D,place=solve(p);H=D['Head'];c=place['Head']+H@(TIP['Tongue']-AT['Head']+V((0,1.3+1.4*look,-.9-.8*lick*l-3.4*look)));e=(H@AGAINST).to_euler('YXZ')
    p=put(p,flx=c.x,fly=c.y,flz=c.z,flp=degrees(e.x),flw=degrees(e.z),flr=degrees(e.y),flk=14);p[N['t6w']]+=22*bell(t,3.0,3.9)-16*bell(t,4.2,5.0);return blink(p,t,3.6)
clip('wash_side',6,[(0,LICK)],True,over=over)
