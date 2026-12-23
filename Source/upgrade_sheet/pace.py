# Rough model of an active player. All seconds are per cow; prices in coins, a litre costs 5.
import sys
B=[ # branch, name, price, effect
("Дойка","Быстрая рука I",20,dict(press=20)),("Мытьё","2 смачивания",40,dict(dips=2,percow=3)),("Дойка","Тянуть не нужно",50,{}),
("Сбор","Ведро 16 л",60,dict(pail=16)),("Дойка","Быстрая рука II",70,dict(press=16)),("Стадо","Шаг x1,5",100,dict(gap=9)),
("Дойка","Две руки",130,dict(press=10)),("Мытьё","1 смачивание",120,dict(dips=1,percow=4)),("Молоко","Тёплые руки +10%",150,dict(b=.1)),
("Молоко","Надой 8 л",300,{'yield':8}),("Дойка","Ритм I",180,dict(press=8.5)),("Мытьё","Тряпка моется сама",220,dict(cloth=1)),
("Сбор","Ведро 24 л",220,dict(pail=24)),("Дойка","Ритм II",280,dict(press=7)),("Молоко","Классика +10%",300,dict(b=.1)),
("Стадо","Шаг x2",350,dict(gap=6)),("Дойка","Достаточно держать",400,{}),
("Дойка","Аппарат 1",600,dict(press=6)),("Стадо","15 коров",800,dict(n=15)),("Мытьё","Автомойка 1",600,dict(auto=1)),
("Молоко","Фильтр +10%",500,dict(b=.1)),("Дойка","Аппарат 2",600,dict(press=5)),("Молоко","Надой 12 л",1100,{'yield':12}),
("Мытьё","Автомойка 2",600,dict(percow=6)),("Дойка","Аппарат 3",800,dict(press=4)),("Мытьё","Автомойка 3",800,dict(percow=8)),
("Сбор","Трубы",1500,dict(pipes=1)),("Стадо","Датчик",900,dict(gap=3)),("Дойка","Станок, слот 2",2200,dict(k=1)),
("Молоко","Охлаждение +10%",1300,dict(b=.1)),("Стадо","20 коров",2200,dict(n=20)),("Дойка","Станок, слот 3",3000,dict(k=2)),
("Мытьё","Своя вода",1800,dict(own=1)),("Молоко","Своя этикетка +10%",2000,dict(b=.1)),("Дойка","Станок, слот 4",4000,dict(k=3))]
def run(spacing,show):
    s=dict(dips=3,cloth=0,auto=0,own=0,percow=2,press=24,pail=10,pipes=0,gap=12,k=0,n=10,b=1.);s['yield']=5
    def cyc():
        wash=0 if s['auto'] else (0 if s['cloth'] else .8*s['dips'])+(6,8,11)[s['dips']-1]
        water=0 if s['own'] else 35/s['percow']
        haul=0 if s['pipes'] else 20/max(1,int(s['pail']/s['yield']))
        return max(spacing[s['k']],s['gap']+(wash+s['press']*s['yield']/5)/(1+s['k'])+water+haul)
    t=m=last=0;i=c=0;day=1;rows=[];dl=[];t0=0
    while i<len(B):
        t+=cyc();c+=1;m+=5*s['yield']*s['b']
        if c%s['n']==0:
            t+=60
            if c//s['n']==3:
                dl.append((t-t0)/60);t0=t;day+=1;c=0
            else:t+=60
        while i<len(B) and m>=B[i][2]:
            m-=B[i][2]
            for a,v in B[i][3].items():s[a]=s[a]+v if a=="b" else v
            rows.append((t/60,(t-last)/60,day,*B[i][:3]));last=t;i+=1
    if show:
        for r in rows:print("%4.0f +%4.1f д%2d %-7s %-20s %5d"%r)
        g=[r[1] for r in rows];print("days",[round(x) for x in dl])
        print("max gap %.0f, first hour purchases %d"%(max(g),sum(r[0]<60 for r in rows)))
    e=5*s['yield']*s['b']*60/(cyc()+180/s['n']/3*1.33)
    print("last purchase %d:%02d, total %d, end income %.0f/min"%(t//3600,t%3600//60,sum(b[2] for b in B),e))
run([31,24,19,16],True)
print("если коровы идут так же редко, как сейчас:");run([31]*4,False)
