# A playthrough of the upgrade tree: when each purchase is made, how long the player waits for it and how the income grows.
#   python3 pace.py          the tree and the day of 31.12.2026: every side shoot has to be bought, two milkings a day with a noon between them,
#                            in which the player feeds the herd always, never or every other day
# G was measured in the game (scripts/herd.gd run headless, tests/moves.gd, tests/noon.gd), P is a guess about the player.
# A milking comes out within 14 % of the real herd, the machines a little too fast.
import copy,math
STROKE=.25                                   # G litres per stroke of one hand
FLOW={1:28.,1.5:21.,2:17.5}                  # G mean seconds between cows that nobody holds up
CLOSE={10:1.,15:.77,20:.56}                  # G how much closer a bigger herd walks
GAP={1:6.2,1.5:4.2,2:3.3}                    # G from letting a cow go until the next one stands
FIRST={1:52.,1.5:35.,2:28.}                  # G from the start of a round to the first cow
BARN={1:33.,1.5:23.,2:19.}                   # G from the last cow let go until she is in the barn and the evening comes
EVENING=37.                                  # G the scene of the evening
NOON=60.                                     # P one deed at noon, sketch or feed, and the way to the bell
WALK,RUN=2.65,4.5
WATER=(35.8,9.46,6)                          # G metres, seconds of the actions, number of them: stool, bed, trough, stool
MILK=(29.6,7.41,5)                           #   stool, tank, stool
RINSE,TRAY,PAT=3.32,1.4,2.88                 # G
AUTO=22.;OWN=1.75                            # G a machine that milks, washer with its own water, seconds a cow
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
("y1","Молоко","Клевер",240,[]),("y2","Молоко","Яблоки с отрубями",850,["y1"]),("c1","Молоко","Тёплые руки",210,[]),("c2","Молоко","Классика",320,["c1"]),
("c3","Молоко","Фильтр",550,["c2"]),("c4","Молоко","Охлаждение",1200,["c3"]),("c5","Молоко","Своя этикетка",2200,["c4"]),
("fd","Молоко","Кормораздатчик",1000,["c2"])]
NAME={x[0]:x[2] for x in T};BRANCH={x[0]:x[1] for x in T};NEED={x[0]:x[4] for x in T};PRICE={x[0]:x[3] for x in T}
# The side shoots, TRIM of scripts/upgrades.gd. A skill on a stem needs all of them from the skill before it, as in the game since 31.12.2026.
TRIM="q1 q2 np hold r1 r2 a2 a3 b1 b2 d2 d1 w2 w3 own run p1 p2 s1 s2 sen y1 y2 c1 c4 c5".split()
def stem(k):return k if k not in TRIM else stem(NEED[k][0]) if NEED[k] else BRANCH[k]
def past(k):return [stem(n) for n in NEED[k]] or [BRANCH[k]]
GATED={k:NEED[k]+[t for t in TRIM if k not in TRIM and stem(t) in past(k) and t not in NEED[k]] for k in NEED}
class Farm:
    # feed: at which noons the player feeds the herd by hand. fed: whether it has got its feed at the last one.
    def __init__(s,player="mean",feed="always"):s.o=set();s.p=PLAYER[player];s.water=0;s.pail=0.;s.feed=feed;s.fed=False
    def n(s):return 20 if "n2" in s.o else 15 if "n1" in s.o else 10
    def noon(s,day):s.fed="fd" in s.o or s.feed=="always" or s.feed=="half" and day%2==0
    def litres(s):return ((6.5,9,12) if s.fed else (5,7,9))[2 if "y2" in s.o else 1 if "y1" in s.o else 0]
    def coin(s):return 5.*(1+.1*sum(c in s.o for c in("c1","c2","c3","c4","c5")))
    def pace(s):return 2 if "s2" in s.o else 1.5 if "s1" in s.o else 1
    def cap(s):return 24. if "p2" in s.o else 16. if "p1" in s.o else 10.
    def cows(s):return 6 if "b2" in s.o else 4 if "b1" in s.o else 2
    def k(s):return sum(c in s.o for c in("k1","k2","k3"))
    def trip(s,way):return way[0]/(RUN if "run" in s.o else WALK)+way[1]+way[2]*s.p["act"]
    def wash(s):
        o,p=s.o,s.p
        if "own" in o:return .4+OWN*.8
        if "w1" in o:return .4+.8*[3.,2.,1.][("w2" in o)+("w3" in o)]
        dips=1 if "d1" in o else 2 if "d2" in o else 3
        return dips*(RINSE+(0 if "cl" in o else p["act"]))+p["wipe"]/[3.64,1.58,1.][dips-1]+p["act"]
    def milk(s,l):
        o,p=s.o,s.p
        if "a1" in o:return 2.5+p["act"]+[6.,4.5,3.][("a2" in o)+("a3" in o)]*(l/s.litres())
        strokes=l/STROKE;q=("q1" in o)+("q2" in o)
        if "two" in o:
            beat=[1.,.85,.7][("r1" in o)+("r2" in o)]*(1.4-.2*q)
            return strokes/2*(beat+(0 if "hold" in o else max(0.,p["click"]-.2)))
        slow=[1.5,1.,.67][q]
        return strokes*((.67*slow if "np" in o else max(p["pull"],.3*slow)+.34*slow)+p["click"])+.6
    def send(s):return .3 if "sen" in s.o else PAT+s.p["act"]
def milking(f,t,sell):
    """One milking from t on, sell(at) whenever milk is paid. Returns when the last cow is let go."""
    me=t                                     # when the player is free
    if f.water==0 and "own" not in f.o:me+=f.trip(WATER)
    f.water=f.cows();come=t+FIRST[f.pace()];left=[-1e9]*4
    for i in range(f.n()):
        # Every machine takes one cow of three in a row, the far slots first. Nobody passes anybody: she comes when the slots up to
        # hers are free and leaves when those ahead of her are.
        k=f.k();slot=max(0,k-i%3);at=max([come]+[x+GAP[f.pace()] for x in left[:slot+1]]);litres=f.litres()
        if slot:                             # Own water comes before the first machine, see GATED.
            at+=f.wash()+.8
            if "pipe" not in f.o and f.pail+litres>f.cap()+.01:
                trip=f.trip(MILK);me=max(me,at)+trip;sell(me-trip/2);at=me
            at+=AUTO;f.pail+=litres
            if "sen" not in f.o:at=me=max(me,at)+f.send()
            if "pipe" in f.o:sell(at)
        else:
            stand=at;at=max(at,me)
            if f.water<=0 and "own" not in f.o:at+=f.trip(WATER);f.water=f.cows()
            at=max(stand+f.wash(),at) if "w1" in f.o else at+f.wash()
            at+=TRAY;f.water-=1
            while litres>1e-6:
                room=f.cap()-f.pail
                if "pipe" not in f.o and room<1e-6:
                    trip=f.trip(MILK);sell(at+trip/2);at+=trip;continue
                part=litres if "pipe" in f.o else min(room,litres)
                at+=f.milk(part);f.pail+=part;litres-=part
                if "pipe" in f.o:sell(at)
            at=me=at+f.send()
        left[slot]=max([at]+left[slot+1:]);come+=FLOW[f.pace()]*CLOSE[f.n()]
    # The milk and the water are seen to while the cows walk home.
    if f.pail>0:sell(max(left)+f.trip(MILK)/2)
    f.water=f.cows()
    return max(left)
def play(f,day,buy,limit=60*60*15,first=1):
    """One day after another. buy(t,coins) is called whenever milk is sold, day(t) after every evening."""
    t=0.;n=first;f.sold=0.
    def sell(at):
        c=f.pail*f.coin();f.pail=0.;f.sold+=c;buy(at,c)
    while t<limit:
        if n>1:                              # The first day has only one milking and no noon.
            t=milking(f,t,sell)+NOON;f.noon(n)
        t=milking(f,t,sell)+BARN[f.pace()]+EVENING;n+=1
        if day(t):break
    return t
def income(f):
    """Coins a minute with what is bought now."""
    g=copy.copy(f);g.o=set(f.o);g.water=g.cows();g.pail=0.;g.noon(1);ends=[]
    # Two days, fed every other noon they differ.
    end=play(g,lambda t:ends.append(t) or len(ends)==2,lambda t,c:None,first=2)
    return g.sold/end*60
def open_(f):return [k for k in PRICE if k not in f.o and all(n in f.o for n in GATED[k])]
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
def through(player="mean",how="cheap",price=PRICE,feed="always"):
    f=Farm(player,feed);log=[];purse=[0.];aim=[None];last=[0.];days=[]
    def buy(t,c):
        purse[0]+=c
        while len(f.o)<len(PRICE):
            if aim[0] is None:aim[0]=choose(f,price,how)
            k=aim[0]
            if purse[0]<price[k]-1e-6:return
            t=max(t,last[0]);was=income(f);purse[0]-=price[k];f.o.add(k);now=income(f);aim[0]=None
            log.append(dict(k=k,t=t/60,gap=(t-last[0])/60,price=price[k],was=was,now=now,back=price[k]/(now-was) if now-was>.05 else math.inf));last[0]=t
    def day(t):
        days.append(t/60)
        return len(f.o)==len(PRICE)
    play(f,day,buy)
    return dict(log=log,days=days,end=log[-1]["t"],f=f)
if __name__=="__main__":
    r=through("mean","cheap")
    for x in r["log"]:print("%4.0f min +%4.1f  %-7s %-20s %5d   %5.1f -> %5.1f a min   %s"%(x["t"],x["gap"],BRANCH[x["k"]],NAME[x["k"]],x["price"],x["was"],x["now"],"brings nothing" if x["back"]==math.inf else "back in %.0f min"%x["back"]))
    print("%d purchases, %d coins"%(len(PRICE),sum(PRICE.values())))
    for how in("cheap","smart"):
        for who,feed in[(p,"always") for p in PLAYER]+[("mean","half"),("mean","never")]:
            r=through(who,how,feed=feed);e=r["end"];fd=next(x["t"] for x in r["log"] if x["k"]=="fd")
            print("%-5s first, %s player, feeds %s: last purchase %d:%02d, day %d, longest wait %.0f min, the feeder at %d:%02d"%(how,who,feed,e//60,e%60,len(r["days"]),max(x["gap"] for x in r["log"]),fd//60,fd%60))
