# A playthrough of the upgrade tree: when each purchase is made, how long the player waits for it and how the income grows.
#   python3 pace.py          the tree of 31.12.2026: a slow first hand, every side shoot has to be bought, and prices for that
#   python3 pace.py old      the prices of 22.12.2026 and the herd as it walked then
# G was measured in the game on 23.12.2026 (scripts/herd.gd run headless, tests/moves.gd), D is a target of the design,
# in the game since 23.12.2026, P is a guess about the player. A day of seven cows comes out within 1.5 % of the real herd.
import copy,math,sys
STROKE=.25                                   # G litres per stroke of one hand
FLOW={1:28.,1.5:21.,2:17.5}                  # G mean seconds between cows that nobody holds up
GAP={1:6.2,1.5:4.2,2:3.3}                    # G from letting a cow go until the next one stands
FIRST={1:52.,1.5:35.,2:28.}                  # G from the start of a round to the first cow
TAIL,PAUSE,NIGHT=140.,60.,60.                # G last cow gone until all are back, grazing between rounds; the evening is a guess
WALK,RUN=2.65,4.5
WATER=(35.8,9.46,6)                          # G metres, seconds of the actions, number of them: stool, bed, trough, stool
MILK=(29.6,7.41,5)                           #   stool, tank, stool
RINSE,TRAY,PAT=3.32,1.4,2.88                 # G
AUTO=5.5;OWN=1.75           # G a machine that milks, washer with its own water, seconds a cow
PLAYER=dict(fast=dict(act=.25,pull=.35,click=.12,wipe=5.),mean=dict(act=.5,pull=.55,click=.2,wipe=8.),slow=dict(act=1.,pull=.8,click=.35,wipe=13.))  # P
# key, branch, name, price, needs
T=[("q1","Дойка","Быстрая рука I",40,[]),("q2","Дойка","Быстрая рука II",110,["q1"]),("np","Дойка","Тянуть не нужно",80,[]),("two","Дойка","Две руки",120,["np"]),
("r1","Дойка","Ритм I",150,["two"]),("r2","Дойка","Ритм II",200,["r1"]),("hold","Дойка","Достаточно держать",150,["two"]),
("a1","Дойка","Аппарат 1",260,["hold"]),("a2","Дойка","Аппарат 2",450,["a1"]),("a3","Дойка","Аппарат 3",600,["a2"]),
("k1","Дойка","Станок, слот 2",1200,["a3","w1"]),("k2","Дойка","Станок, слот 3",2600,["k1"]),("k3","Дойка","Станок, слот 4",4200,["k2"]),
("cl","Мытьё","Тряпка моется сама",60,[]),("d2","Мытьё","2 смачивания",80,["cl"]),("d1","Мытьё","1 смачивание",130,["d2"]),
("w1","Мытьё","Автомойка 1",200,["d1"]),("w2","Мытьё","Автомойка 2",400,["w1"]),("w3","Мытьё","Автомойка 3",600,["w2"]),("own","Мытьё","Своя вода",900,["w3"]),
("b1","Мытьё","Ведро для воды, 4",50,[]),("b2","Мытьё","Ведро для воды, 6",100,["b1"]),
("run","Сбор","Спринт",50,[]),("p1","Сбор","Ведро 16 л",110,[]),("p2","Сбор","Ведро 24 л",180,["p1"]),("pipe","Сбор","Трубы",1200,["p2"]),
("n1","Стадо","15 коров",600,[]),("n2","Стадо","20 коров",2600,["n1"]),("s1","Стадо","Шаг ×1,5",160,[]),("s2","Стадо","Шаг ×2",260,["s1"]),("sen","Стадо","Датчик",450,["s2"]),
("y1","Молоко","Надой 8 л",240,[]),("y2","Молоко","Надой 12 л",850,["y1"]),("c1","Молоко","Тёплые руки",210,[]),("c2","Молоко","Классика",320,["c1"]),
("c3","Молоко","Фильтр",550,["c2"]),("c4","Молоко","Охлаждение",1200,["c3"]),("c5","Молоко","Своя этикетка",2200,["c4"])]
NAME={x[0]:x[2] for x in T};BRANCH={x[0]:x[1] for x in T};NEED={x[0]:x[4] for x in T};PRICE={x[0]:x[3] for x in T}
# The side shoots, TRIM of scripts/upgrades.gd. A skill on a stem needs all of them from the skill before it, as in the game since 31.12.2026.
TRIM="q1 q2 np hold r1 r2 a2 a3 b1 b2 d2 d1 w2 w3 own run p1 p2 s1 s2 sen y1 y2 c1 c4 c5".split()
def stem(k):return k if k not in TRIM else stem(NEED[k][0]) if NEED[k] else BRANCH[k]
def past(k):return [stem(n) for n in NEED[k]] or [BRANCH[k]]
GATED={k:NEED[k]+[t for t in TRIM if k not in TRIM and stem(t) in past(k) and t not in NEED[k]] for k in NEED}
class Farm:
    # slots: how much closer the cows come with every machine; 1. is the game of today.
    def __init__(s,player="mean",slots=(1.,1.,1.,1.),tail=TAIL,pause=PAUSE,yields=(5,8,12),extra=None,needs=NEED):
        s.o=set();s.p=PLAYER[player];s.slots=slots;s.tail=tail;s.pause=pause;s.yields=yields;s.x=extra or {};s.needs=needs
        s.water=0;s.pail=0.
    def n(s):return 20 if "n2" in s.o else 15 if "n1" in s.o else 10
    def litres(s):return s.yields[2 if "y2" in s.o else 1 if "y1" in s.o else 0]
    def coin(s):return 5.*(1+.1*sum(c in s.o for c in("c1","c2","c3","c4","c5")))
    def pace(s):return 2 if "s2" in s.o else 1.5 if "s1" in s.o else 1
    def cap(s):return 24. if "p2" in s.o else 16. if "p1" in s.o else 10.
    def cows(s):return 6 if "b2" in s.o else 4 if "b1" in s.o else 2
    def k(s):return sum(c in s.o for c in("k1","k2","k3"))
    def trip(s,way):return way[0]/(RUN if "run" in s.o else WALK)+way[1]+way[2]*s.p["act"]
    def wash(s):
        o,p=s.o,s.p
        if "own" in o:return .4+OWN*.8
        if "w1" in o:return .4+.8*s.x.get("wash",[6.,4.5,3.])[("w2" in o)+("w3" in o)]
        dips=1 if "d1" in o else 2 if "d2" in o else 3
        return dips*(RINSE+(0 if "cl" in o else p["act"]))+p["wipe"]/[3.64,1.58,1.][dips-1]+p["act"]
    def milk(s,l):
        o,p=s.o,s.p
        if "a1" in o:return s.x.get("cups",4*1.1+1.5)+p["act"]+s.x.get("pump",[6.,5.,4.])[("a2" in o)+("a3" in o)]*(l/s.litres())
        strokes=l/STROKE;q=("q1" in o)+("q2" in o)
        if "two" in o:
            beat=[1.,.85,.7][("r1" in o)+("r2" in o)]*(1.4-.2*q)
            return strokes/2*(beat+(0 if "hold" in o else max(0.,p["click"]-.2)))
        slow=[1.5,1.,.67][q]
        return strokes*((.67*slow if "np" in o else max(p["pull"],.3*slow)+.34*slow)+p["click"])+.6
    def send(s):return .3 if "sen" in s.o else PAT+s.p["act"]
def play(f,day,buy,limit=60*60*15):
    """One round after another. buy(t) is called whenever milk is sold."""
    t=0.;laps=0;f.rate=[]
    f.sold=0.
    def sell(at):
        c=f.pail*f.coin();f.pail=0.;f.sold+=c;f.rate.append((at,c));buy(at,c)
    while t<limit:
        start=t;clock=t+(f.trip(WATER) if f.water==0 and "own" not in f.o else 0.)
        f.water=f.cows()
        gone=-1e9;i=0;come=t+FIRST[f.pace()]
        while i<f.n():
            k=f.k();flow=FLOW[f.pace()]*f.slots[k]
            stand=max(come,gone+GAP[f.pace()]);at=max(stand,clock)
            litres=f.litres()
            if k:
                # Machines wash and milk by themselves, side by side. The player brings water, carries the pail and sends the cows.
                done=at+(f.wash()+.8+AUTO)/k+(0 if "sen" in f.o else 1.+f.p["act"]);hand=0.
                if "own" not in f.o:
                    f.water-=1
                    if f.water<=0:f.water=f.cows();hand+=f.trip(WATER)
                f.pail+=litres
                if "pipe" in f.o:sell(done)
                elif f.pail>=f.cap()-.01:
                    trip=f.trip(MILK);hand+=trip;sell(done+trip/2)
                gone=done-GAP[f.pace()]*(1-1/k);clock=max(clock,done-GAP[f.pace()])+hand
            else:
                if f.water<=0:at+=f.trip(WATER);f.water=f.cows()
                at=max(stand+f.wash(),at) if "w1" in f.o else at+f.wash()
                at+=TRAY;f.water-=1
                while litres>1e-6:
                    room=f.cap()-f.pail
                    if "pipe" not in f.o and room<1e-6:
                        trip=f.trip(MILK);sell(at+trip/2);at+=trip;continue
                    part=litres if "pipe" in f.o else min(room,litres)
                    at+=f.milk(part);f.pail+=part;litres-=part
                    if "pipe" in f.o:sell(at)
                gone=at+f.send();clock=gone
            come+=flow;i+=1
        # The milk and the water are seen to while the cows walk home.
        if f.pail>0:sell(gone+f.trip(MILK)/2)
        f.water=f.cows()
        laps+=1;t=gone+f.tail+f.pause+(NIGHT if laps%3==0 else 0.)
        if day(t,laps,start):break
    return t
def income(f,rounds=1):
    """Coins a minute with what is bought now."""
    g=copy.copy(f);g.o=set(f.o);g.water=g.cows();g.pail=0.
    end=play(g,lambda t,l,s:l>=3,lambda t,c:None)
    return g.sold/end*60
def open_(f):return [k for k in PRICE if k not in f.o and all(n in f.o for n in f.needs[k])]
def choose(f,price,how):
    """cheap: the lowest price. smart: what pays back soonest, but cheap things at once."""
    c=open_(f)
    if how=="cheap":return min(c,key=lambda k:price[k])
    now=income(f);best=None
    for k in c:
        f.o.add(k);gain=income(f)-now;f.o.discard(k)
        w=price[k]/max(gain,.01*now)
        if best is None or w<best[0]:best=(w,k)
    return best[1]
def through(player="mean",how="cheap",price=PRICE,after=0.,**kw):
    f=Farm(player,**kw);log=[];purse=[0.];aim=[None];last=[0.];days=[]
    def buy(t,c):
        purse[0]+=c
        while len(f.o)<len(PRICE):
            if aim[0] is None:aim[0]=choose(f,price,how)
            k=aim[0]
            if purse[0]<price[k]-1e-6:return
            was=income(f);purse[0]-=price[k];f.o.add(k);now=income(f);aim[0]=None
            log.append(dict(k=k,t=t/60,gap=(t-last[0])/60,price=price[k],was=was,now=now,back=price[k]/(now-was) if now-was>.05 else math.inf));last[0]=t
    def day(t,l,s):
        if l%3==0:days.append(t/60)
        return len(f.o)==len(PRICE)
    end=play(f,day,buy)
    return dict(log=log,days=days,end=log[-1]["t"],rate=f.rate,f=f)
# The prices of 22.12.2026.
OLD=dict(q1=20,q2=70,np=50,two=130,r1=180,r2=280,hold=400,a1=600,a2=600,a3=800,k1=2200,k2=3000,k3=4000,
    d2=40,d1=120,cl=220,w1=600,w2=600,w3=800,own=1800,b1=60,b2=220,run=30,p1=60,p2=220,pipe=1500,
    n1=800,n2=2200,s1=100,s2=350,sen=900,y1=300,y2=1100,c1=150,c2=300,c3=500,c4=1300,c5=2000)
# D: with one, two and three machines the time between cows is 23, 39 and 48 % shorter, the machines beat the hands, the next round begins a minute after
# the last cow is let go instead of 200 s.
CHANGES=dict(needs=GATED,slots=(1.,.77,.61,.52),tail=45.,pause=15.,extra=dict(cups=2.5,pump=[6.,4.5,3.],wash=[3.,2.,1.]))
if __name__=="__main__":
    old="old" in sys.argv[1:];price=OLD if old else PRICE;kw={} if old else CHANGES
    r=through("mean","cheap",price,**kw)
    for x in r["log"]:print("%4.0f min +%4.1f  %-7s %-20s %5d   %5.1f -> %5.1f a min   %s"%(x["t"],x["gap"],BRANCH[x["k"]],NAME[x["k"]],x["price"],x["was"],x["now"],"brings nothing" if x["back"]==math.inf else "back in %.0f min"%x["back"]))
    print("%d purchases, %d coins"%(len(price),sum(price.values())))
    for how in("cheap","smart"):
        for who in PLAYER:
            r=through(who,how,price,**kw);e=r["end"]
            print("%-5s first, %s player: last purchase %d:%02d, day %d, longest wait %.0f min"%(how,who,e//60,e%60,len(r["days"])+1,max(x["gap"] for x in r["log"])))
