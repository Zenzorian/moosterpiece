"""The poses and the twenty clips of the grey cat, calm and slow. Read by Source/cat_moves.py, which says what a pose is."""
# ---- The poses everything goes between ----
# The knees point forward at the height of the hips, the shins lie folded under the thighs: so the haunches stay round.
SIT=down(put(STAND,y=1.0,z=-13,hp=54,ap=-4,bp=-7,cp=-2,np=-4,Hp=0,sl=-13,sr=-13,fly=5.8,fry=5.8,flx=-3.3,frx=3.3,hlm=74,hrm=74,belly=1,hlx=-6.2,hrx=6.2,hlw=11,hrw=-11,hly=-8.0,hry=-8.0,hlk=9,hrk=9,
    **tail([-30,-8,0,0,0,4],[18,48,82,112,138,158])))
LIE=down(put(STAND,z=-14,hp=4,ap=4,bp=3,cp=2,np=-12,Hp=2,sl=-4,sr=-4,flx=-3.6,fly=25.0,flz=1.3,frx=2.6,fry=27.0,frz=1.3,flw=-4,frw=14,flp=0,frp=0,flk=22,frk=22,hly=-9.5,hry=-9.5,hlx=-8,hrx=8,hlm=72,hrm=72,hlk=30,hrk=30,hlw=10,hrw=-10,
    **tail([-30,-10,0,0,0,0],[12,30,50,72,92,108])))
SIDE=down(put(STAND,z=-16,hr_=82,ay=4,by=-2,cy=-2,ny=-8,nr=0,Hp=-8,Hy=18,Hr=70,lid=1,el=8,er=8,tag=0,**tail([-10,-6,0,0,0,0],[-8,-24,-44,-62,-80,-96])))
for _ in range(2):
    for l,at,k in (('fl',(1.5,19,5.5),10),('fr',(3.2,15,4.0),-25)):SIDE=inside(SIDE,l,at,-40,k=k)
    for l,at,k in (('hl',(1,-8,2.0),8),('hr',(3.2,-13,1.0),-30)):SIDE=inside(SIDE,l,at,-10,m=0,k=k)
    SIDE=down(SIDE)
# Nose to tail, the belly to the left: the back bends along the ground and the head lies on the fore paws.
CURL=put(STAND,z=-16,hr_=58,Hp=-14,Hy=200,Hr=22,lid=1,el=10,er=10,sl=6,sr=6,flk=10,frk=-20,hlk=10,hrk=-30,**tail([-30,-14,0,0,0,0],[-38,-62,-84,-104,-124,-144]))
CURL=down(put(coil(CURL,((46,0),(38,4),(40,8),(44,14))),flx=-18,fly=-14,flz=2.5,flw=150,flk=35,frx=-20,fry=-17,frz=1.4,frw=170,hlx=-10,hly=-16,hlz=3.8,hlw=80,hlm=76,hlk=60,hrx=-11,hry=-20,hrz=1.4,hrw=86,hrm=60),-1.4)
LOUNGE=down(put(STAND,y=-2,z=-16,hp=96,ap=-14,bp=-12,cp=-8,np=-40,Hp=-12,Hr=5,Hy=4,sl=-10,sr=-10,flx=-11,frx=10.5,fly=-3.5,fry=-2.5,flz=11,frz=10.6,flp=-22,frp=-22,flw=24,frw=-24,flk=26,frk=26,belly=2.6,hlx=-12,hrx=10,hly=11,hry=13,hlz=6,hrz=6,hlp=62,hrp=66,hlm=84,hrm=86,
    hlk=40,hrk=40,hlw=24,hrw=-12,lid=.34,jaw=.12,tongue=.72,**tail([-30,-6,0,0,0,0],[34,62,76,84,88,90])))

# ---- The clips ----
# Standing: the weight goes slowly from side to side, the head looks round and stays.
def over(t,p):
    a=wave(t,8);p=add(p,x=.55*a,hr_=1.0*a,ay=1.2*a,z=-.25-.15*wave(t,4),Hy=16*(hold(t,1.2,2.2,3.8,4.8)-.8*hold(t,5.2,6.0,7.0,7.9)),Hp=-3*hold(t,1.2,2.2,3.8,4.8),ny=5*(hold(t,1.0,2.1,3.7,4.7)-.8*hold(t,5.0,5.9,6.9,7.8)))
    return blink(twitch(swish(breathe(p,t,8/3),t,4,9,4),t,'er',4.4),t,.9,4.9,6.4)
clip('stand',8,[(0,STAND)],True,over=over)
# He walks upright and unhurried: the head is carried level over the back, the shoulder blades slide, the hips sway.
def over(t,p,f):
    a=wave(f,1,.10);b=wave(f,.5,.12)
    p=add(p,z=-.9+.4*b,x=.8*wave(f,1,.60),hr_=3.4*a,hy=4.4*wave(f,1,.32),hp=.7*b,ay=-3*wave(f,1,.32),by=-2.2*wave(f,1,.32),cy=-1.2*wave(f,1,.32),ar=-2.2*a,br=-1.4*a,cr=-1.2*a,np=-1+1.0*wave(f,.5,.4),Hp=-2+1.1*wave(f,.5,.35),tag=7*wave(f,.5,.2))
    p=put(p,**tail([-20,-38,-45,-36,-12,12],[0]*6));return swish(p,t,14/15,11,4)
WALK={'hl':0,'fl':.75,'hr':.5,'fr':.25}
gait('walk',14/15,47,(.62,.58),WALK,(3.8,4.6),(3.5,2.6),over)
def over(t,p,f):
    b=wave(f,.5,.02)
    p=add(p,z=-.9+.9*b,hr_=1.6*wave(f,1,.1),hy=2.2*wave(f,1,.3),ay=-2*wave(f,1,.3),by=-1.6*wave(f,1,.3),hp=1.2*wave(f,.5,.3),np=-3+1.6*wave(f,.5,.25),Hp=-2+1.6*wave(f,.5,.2),tag=12*wave(f,.5,.9),el=6,er=6)
    p=put(p,**tail([-6,-16,-22,-18,-2,14],[0]*6));return swish(p,t,.6,8,9)
gait('trot',.60,48,(.5,.48),{'hl':0,'fr':0,'hr':.5,'fl':.5},(4.4,3.4),(3.5,2.6),over)
# Sitting: long slow blinks, one look aside, only the end of the tail moves.
def over(t,p):
    p=add(p,Hy=-24*hold(t,2.6,3.6,5.6,6.8),ny=-9*hold(t,2.4,3.5,5.5,6.7),Hp=-2*hold(t,2.6,3.6,5.6,6.8),Hr=3*hold(t,2.6,3.6,5.6,6.8));p[N['t6p']]+=14*bell(t,1,2.2)+20*bell(t,5,6.4);p[N['t5p']]+=5*bell(t,5,6.4)
    p[N['lid']]=max(p[N['lid']],hold(t,7.2,7.8,8.3,9.0),.5*hold(t,.6,1.2,1.8,2.4));return twitch(breathe(p,t,10/3),t,'el',4.3)
clip('sit',10,[(0,SIT)],True,over=over)
def over(t,p):
    p=add(p,Hp=-3-3*wave(t,8,-.1),Hy=12*hold(t,3.6,4.6,6,7.2),ny=5*hold(t,3.4,4.5,5.9,7.1));p[N['lid']]=max(.18,.95*hold(t,.6,1.6,2.6,3.4));p[N['t6p']]+=22*bell(t,2.4,3.6)+16*bell(t,6,7);return twitch(breathe(p,t,8/3,2.0),t,'er',5.2)
clip('lie',8,[(0,LIE)],True,over=over)
def over(t,p):
    p=breathe(p,t,4,3.2);d=bell(t,5.0,5.25)+bell(t,5.32,5.56);p[N['flp']]-=16*d;p[N['fly']]-=.6*d;p=twitch(p,t,'el',2.4);p[N['t6w']]-=10*bell(t,1.2,2.6);return p
clip('sleep_side',8,[(0,SIDE)],True,over=over)
def over(t,p):
    p=breathe(p,t,4,3.4);p=add(p,Hp=.8*wave(t,4,-.2));return twitch(p,t,'el',5.4)
clip('sleep_curl',8,[(0,CURL)],True,over=over)
# Eating: crouched over the bowl, small bites, now and then he looks up chewing.
EAT=put(STAND,z=-3.5,hp=-6,ap=-5,bp=-3,cp=-2,np=-70,Hp=-52,sl=14,sr=14,flx=-4.4,frx=4.4,fly=12.4,fry=11.0,flk=12,frk=12,el=8,er=8,lid=.25,tag=0,**tail([-30,-34,-24,-10,0,4],[4,8,16,26,36,46]))
def over(t,p):
    up=hold(t,3.9,4.6,5.4,6.0);b=wave(t,.5);p=add(p,np=1.4*b*(1-up)+22*up,Hp=2.2*wave(t,.5,.1)*(1-up)+30*up,Hr=4*wave(t,2),jaw=(.16+.16*wave(t,.5,.25))*(1-.35*up),tongue=.16*max(0,wave(t,.5,.4))*(1-up),lid=.2*up)
    return swish(breathe(p,t,3),t,3,5,3)
clip('eat',6,[(0,EAT)],True,over=over)
# Sitting like a man on a sofa.
def over(t,p):
    p=add(p,Hy=-14*hold(t,3.2,4.2,5.8,6.8),Hr=-3*wave(t,8),Hp=3*hold(t,3.2,4.2,5.8,6.8),hlp=9*bell(t,1.4,2.2),hrp=8*bell(t,6.0,6.8),tongue=.10*wave(t,4));p[N['lid']]=max(p[N['lid']],hold(t,.4,1.0,1.8,2.6),hold(t,7.0,7.3,7.4,7.8));return twitch(breathe(p,t,8/3,2.2),t,'er',5)
clip('lounge',8,[(0,LOUNGE)],True,over=over)

S0,I0,L0,C0=FIRST('stand'),FIRST('sit'),FIRST('lie'),FIRST('sleep_curl')
# Sitting down: the hind paws walk in one after the other, the back sinks slowly and heavily.
half=add(mix(S0,I0,.5),z=.8,hp=-8,Hp=-8,np=-5)
clip('sit_down',2.2,[(0,S0),(.55,add(S0,hp=6,z=-1.5,y=1.0,Hp=-5,np=-4)),(1.15,half),(1.8,add(I0,z=-.35,Hp=-4)),(2.2,I0)],steps=[('hl',.15,.65,add(I0,hlm=-26,hly=-3.5),2.4),('hr',.55,1.05,add(I0,hrm=-18,hry=-1.5),2.4),('hl',1.0,1.5,I0,1.4),('hr',1.2,1.75,I0,1.0),('fl',.75,1.15,I0,1.2),('fr',1.15,1.5,I0,1.2)],over=lambda t,p:blink(p,t,1.35))
clip('stand_up',1.9,[(0,I0),(.45,add(I0,y=2.2,hp=-4,np=-10,Hp=-6)),(1.05,add(mix(I0,S0,.6),y=2.0,Hp=-6,np=-6)),(1.55,add(S0,y=.6,z=.35,Hp=2)),(1.9,S0)],steps=[('hl',.55,1.05,add(S0,hly=3),1.8),('hr',.85,1.4,S0,2.2),('hl',1.3,1.7,S0,1.4),('fl',.35,.75,S0,1.6),('fr',.75,1.1,S0,1.6)])
# Lying down from sitting: the fore paws walk out, the breast follows, the last paw lies over the first.
low=add(mix(I0,L0,.55),Hp=-6,np=-4)
clip('lie_down',2.8,[(0,I0),(.5,add(I0,y=.8,Hp=-7,np=-5)),(1.35,low),(2.1,add(L0,z=-.2,Hp=-6)),(2.8,L0)],steps=[('fl',.25,.75,add(I0,fly=7,flz=.2),2.6),('fr',.65,1.15,add(I0,fry=12),2.6),('fl',1.05,1.6,L0,2.4),('fr',1.7,2.5,L0,3.4),('hl',.9,1.7,L0,.8),('hr',1.1,1.9,L0,.8)],over=lambda t,p:blink(p,t,1.9))
# Curling up: he tips over, brings the nose round to the tail and shuts his eyes last. The fore paws go round with the breast: over the ground
# straight from place to place they would pass under the shoulders and push the elbows out through the back.
PAWS=[(leg,held(L0,leg),held(C0,leg)) for leg in ('fl','fr')]
def over(t,p):
    D,place=solve(p);w=ease((t-.5)/1.8)
    for leg,a,b in PAWS:q=place['Chest']+D['Chest']@a.lerp(b,w);p=put(p,**{leg+'x':q.x,leg+'y':q.y,leg+'z':max(q.z,1.3)})
    return add(p,frk=-30*bell(t,.5,1.6)) # the lower elbow goes aside, not into the ground
clip('curl_up',3.6,[(0,L0),(.7,add(L0,z=1.8,hr_=14,ny=14,Hy=34,Hp=-10)),(1.3,add(mix(L0,C0,.35),z=4.2,Hp=-6,lid=-.2)),(1.9,add(mix(L0,C0,.65),z=2.0,Hp=-6,lid=-.45)),(2.7,put(add(C0,z=.3,Hp=6),lid=.35)),(3.6,C0)],steps=[('hl',.9,2.1,C0,1.4),('hr',.3,1.2,C0,2.2)],over=over)
# A long stretch: fore paws far out and the breast down, then up and forward with one hind leg out behind.
BOW=put(STAND,y=-3.6,z=.8,hp=-20.5,ap=-10,bp=-4,cp=10,np=22,Hp=8,sl=26,sr=26,fly=24.5,fry=26,flx=-4.6,frx=4.6,flk=6,frk=6,el=20,er=20,lid=1,jaw=.0,**tail([40,46,40,26,10,-6],[0]*6))
OUT=put(STAND,y=5.5,z=-3.0,hp=4,ap=3,bp=3,cp=3,np=6,Hp=10,fly=12.5,fry=13.5,hry=-35,hrx=4.6,hrz=2.4,hrp=-66,hrm=-62,hly=-13.5,lid=.8,el=8,er=8,**tail([-6,-22,-28,-18,2,16],[0]*6))
def over(t,p):
    j=hold(t,1.25,1.7,2.1,2.5);p=add(p,jaw=.75*j,lift=.8*j);s=hold(t,1.0,1.4,2.2,2.6);p=add(p,Hp=.6*s*wave(t,.12),y=.12*s*wave(t,.11));return p
clip('stretch',5.2,[(0,S0),(1.1,BOW),(2.4,add(BOW,y=-1.0,cp=2)),(3.2,add(STAND,y=3,Hp=2,lid=.3)),(3.75,OUT),(4.3,add(OUT,y=.8)),(4.85,add(S0,z=.2)),(5.2,S0)],steps=[('fl',.3,.8,BOW,2.0),('fr',.65,1.15,BOW,2.0),('fl',2.6,2.95,OUT,1.6),('fr',2.85,3.2,OUT,1.6),('hr',3.2,3.75,OUT,1.4),('hr',4.3,4.8,S0,1.4),('fl',4.35,4.7,S0,1.3),('fr',4.6,4.95,S0,1.3),('hl',2.8,3.1,OUT,1.0),('hl',4.75,5.05,S0,1.0)],over=over)
# Washing: licks the paw three times and draws it over the ear twice.
# The elbow stays low before the breast and the head comes down to the paw: a cat's arm does not swing further forward than its back line.
W0=add(I0,x=-1.2,hr_=-3,cp=-8,Hp=-30,Hy=-10,Hr=-8,np=-26);W0=put(W0,lid=.45,sr=-6)
def wash(t,p):
    a=hold(t,.35,.95,4.9,5.5)
    D,place=solve(p);on=lambda b,v:place['Head']+D['Head']@(b-AT['Head']+V(v));mouth=on(TIP['Tongue'],(0,1.3,-1.1));ear=on(AT['EarR'],(1.2,1.6,-.4));cheek=on(TIP['Tongue'],(4.6,-1.6,-.4))
    lick=.5+.5*wave(t,.46,-.25);l=hold(t,.9,1.1,2.25,2.4)+hold(t,3.45,3.6,4.5,4.7)
    # The paw goes from the mouth over the ear and down the cheek, the head leans into it.
    rub=hold(t,2.4,2.75,3.2,3.5);round_=max(0,min(1,(t-2.55)/.42)) if t<2.97 else 1-max(0,min(1,(t-2.97)/.40))
    to=mouth.lerp(cheek.lerp(ear,ease(round_)),rub)+V((0,.3,-1.0*lick*l))
    q=p.copy();base=V([p[N['fr'+k]] for k in 'xyz']);c=base.lerp(to,a);c.y+=5*a*(1-a)*4*.6
    q=put(q,frx=c.x,fry=c.y,frz=c.z,frp=(136-22*rub)*a,frw=14*a+16*rub*a,frr=-10*a-14*rub*a,frk=(14+10*rub)*a)
    q=add(q,tongue=.62*lick*l,jaw=.26*l,Hp=5*(lick-.5)*l-10*rub,Hr=-16*rub,Hy=10*rub,np=-6*rub,er=24*rub*ease(round_),sr=20*rub*a);return blink(q,t,2.5)
clip('wash',5.8,[(0,I0),(.9,W0),(4.8,W0),(5.8,I0)],over=wash)
def over(t,p):
    j=hold(t,.55,1.25,1.75,2.25);p=add(p,Hp=20*hold(t,.3,1.25,1.7,2.5),np=8*hold(t,.3,1.25,1.7,2.5),jaw=1.05*j,lift=1.0*j,tongue=.18*j,el=26*j,er=26*j);p[N['lid']]=max(p[N['lid']],hold(t,.5,1.05,1.9,2.5));p=add(p,jaw=.14*bell(t,2.4,2.8));return p
clip('yawn',3.2,[(0,I0),(3.2,I0)],over=over)
def over(t,p):
    j=hold(t,.42,.58,.85,1.12);p=add(p,Hp=13*hold(t,.1,.5,1.1,1.6),np=6*hold(t,.1,.5,1.1,1.6),jaw=.5*j,lift=.3*j,el=5*j,er=5*j,z=.3*j);p[N['lid']]=max(p[N['lid']],.45*j);return swish(p,t,1.8,6*between(t,1.8),0)
clip('meow',1.8,[(0,S0),(1.8,S0)],over=over)
# The head goes up under the hand, leans and draws the cheek along it.
def over(t,p):
    u=hold(t,.15,.8,2.4,3.1);s=hold(t,.8,1.35,1.5,2.15);v=hold(t,1.7,2.1,2.3,2.8)
    p=add(p,Hp=17*u-6*s,np=9*u,cp=5*u,bp=3*u,sl=-11*u,sr=-11*u,z=.5*u,y=1.4*u,Hr=-22*s+16*v,Hy=16*s-12*v,ny=6*s-5*v,x=.6*s-.5*v,el=14*u,er=14*u);p[N['lid']]=max(p[N['lid']],hold(t,.3,.75,2.5,3.1))
    for k,(a,b) in enumerate(zip([36,66,82,88,82,52],[-8,-24,-30,-24,-12,0])):p[N['t%dp'%(k+1)]]+=(a-b)*hold(t,.1+.05*k,.8+.05*k,2.3,3.25)
    return p
clip('nuzzle',3.4,[(0,S0),(3.4,S0)],over=over,lag=False)
# Jumps keep to their place: between LEAVE and LAND the game carries the cat along the arc.
LEAVE,LAND={'jump_up':.95,'jump_down':.80},{'jump_up':1.33,'jump_down':1.13}
CROUCH=put(STAND,y=-2.5,z=-9.5,hp=6,ap=2,np=-6,Hp=16,fly=9.5,fry=10.2,hlm=26,hrm=26,hlk=14,hrk=14,sl=10,sr=10,el=4,er=4,**tail([-22,-22,-10,0,6,10],[0]*6))
PUSH=put(STAND,y=8,z=3.6,hp=34,ap=2,bp=0,np=-14,Hp=14,fly=15.5,fry=16,flz=21,frz=20.5,flp=-34,frp=-34,flk=10,frk=10,hlp=-34,hrp=-34,hlz=2,hrz=2,hlm=-30,hrm=-30,**tail([-28,-34,-26,-10,0,8],[0]*6))
FLY=put(STAND,y=1,z=3,hp=16,ap=-6,bp=-4,np=-8,Hp=2,fly=21,fry=22,flz=9.5,frz=10.5,flp=-10,frp=-10,hly=-28,hry=-26.5,hlz=6.5,hrz=7.5,hlp=-62,hrp=-62,hlm=-46,hrm=-44,**tail([14,8,2,0,4,10],[0]*6))
TOUCH=put(STAND,y=-1,z=3.0,hp=-7,ap=-5,bp=-3,np=2,Hp=-2,fly=12.5,fry=14,sl=-6,sr=-6,hly=-19,hry=-17,hlz=6.5,hrz=7.5,hlp=-36,hrp=-34,hlm=-14,hrm=-12,**tail([26,18,8,0,-4,-4],[0]*6))
SINK=put(STAND,y=.6,z=-5.0,hp=2,ap=-3,np=-2,Hp=-6,sl=7,sr=7,fly=11,fry=12,hlm=18,hrm=18,hly=-14.5,hry=-13.5,**tail([4,-10,-18,-14,-4,6],[0]*6))
clip('jump_up',2.2,[(0,S0),(.35,add(S0,Hp=16,np=4,y=-.5)),(.75,CROUCH),(.95,PUSH),(1.14,FLY),(1.33,TOUCH),(1.52,SINK),(1.95,add(S0,z=.3)),(2.2,S0)],lag=False,over=lambda t,p:p)
PEER=put(STAND,y=1.5,z=-3.0,hp=-6,ap=-4,bp=-5,cp=-4,np=-34,Hp=-34,fly=13,fry=14.5,sl=4,sr=4,hlm=12,hrm=12,**tail([4,-4,-8,-4,4,12],[0]*6))
LEAN=put(STAND,y=7,z=2.5,hp=-20,ap=-3,bp=-2,np=-4,Hp=-22,fly=24,fry=25.5,flz=-7,frz=-6,flp=-30,frp=-30,hlp=-26,hrp=-26,hlz=1.6,hrz=1.6,hlm=-22,hrm=-22,**tail([20,14,8,4,6,12],[0]*6))
DROP=put(STAND,y=1,z=9,hp=-19,ap=-3,np=2,Hp=-10,fly=19,fry=20.5,flz=2.5,frz=3.5,flp=-14,frp=-14,hly=-29,hry=-27.5,hlz=15.5,hrz=16.5,hlp=-66,hrp=-66,hlm=-52,hrm=-50,**tail([40,34,26,18,14,14],[0]*6))
HIT=put(STAND,y=-.5,z=6.5,hp=-15,ap=-5,bp=-3,np=6,Hp=-4,sl=-2,sr=-2,fly=13,fry=14.5,hly=-23,hry=-21,hlz=12.5,hrz=13.5,hlp=-46,hrp=-44,hlm=-26,hrm=-24,**tail([34,26,14,4,0,0],[0]*6))
clip('jump_down',2.1,[(0,S0),(.45,PEER),(.62,add(PEER,y=1,z=-.8)),(.80,LEAN),(.97,DROP),(1.13,HIT),(1.34,add(SINK,z=-1.0)),(1.80,add(S0,z=.3)),(2.1,S0)],lag=False)
