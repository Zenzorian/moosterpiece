# The sound of the warm rain, sound/farm/rain.wav: a hiss of drops too many to tell apart and single ones on leaves and boards over it.
# It goes round without a seam. No libraries.   python3 Source/rain.py
import array,math,random,wave
from pathlib import Path
RATE=32000
LONG=9
N=RATE*LONG
R=random.Random(10)

def low(x,hz):
    # Twice round the loop, so that its end fits its beginning.
    k=1-math.exp(-2*math.pi*hz/RATE);s=0.;out=[0.]*N
    for turn in range(2):
        for i in range(N):s+=k*(x[i]-s);out[i]=s
    return out

noise=[R.uniform(-1,1) for _ in range(N)]
top=low(low(noise,6800),6800);cut=low(top,700)
body=low(low([R.uniform(-1,1) for _ in range(N)],520),520)
# The hiss swells a little, a whole number of times in the loop.
s=[(top[i]-cut[i])*(.8+.12*math.sin(2*math.pi*2*i/N)+.08*math.sin(2*math.pi*5*i/N+1))+body[i]*.55 for i in range(N)]
for _ in range(LONG*150):
    at=R.randrange(N);loud=.5*R.random()**3+.03;hz=R.choice([900,1500,2300,3400,4600])*R.uniform(.8,1.25);fall=R.uniform(180,520);bend=R.uniform(-.3,.5)
    for i in range(int(RATE*4/fall)):
        t=i/RATE;s[(at+i)%N]+=loud*math.exp(-t*fall)*math.sin(2*math.pi*hz*t*(1+bend*t*fall*.2))*min(1,i/6)
mean=sum(s)/N;rms=math.sqrt(sum((v-mean)**2 for v in s)/N)
# As loud as the other sounds of the farm.
out=array.array("h",(max(-32767,min(32767,int((v-mean)/rms*.075*32767))) for v in s))
with wave.open(str(Path(__file__).resolve().parent.parent/"sound/farm/rain.wav"),"wb") as f:
    f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes(out.tobytes())
print("peak %.2f"%(max(map(abs,out))/32767))
