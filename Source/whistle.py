# The whistle of the father, sound/farm/whistle_1..4.wav: a sailor's tune in three pieces and the call for the cow. A whistle is nearly
# a pure tone: it slides from note to note, trembles a little and carries some breath. python3 Source/whistle.py, then --import.
import math,random,struct,wave
RATE=32000
# Notes as half tones over D6 and beats. The tune is made up.
TUNES=[
    [(0,1),(5,1),(5,.5),(7,.5),(9,1),(5,1),(2,1),(0,2),(None,.5),(0,1),(5,1),(9,1),(7,.5),(5,.5),(7,3)],
    [(9,1.5),(7,.5),(5,1),(2,1),(0,1.5),(2,.5),(5,2),(None,.5),(7,1),(9,.5),(7,.5),(5,1),(2,1),(5,3)],
    [(5,.5),(7,.5),(9,1),(9,1),(12,1),(9,1),(7,2),(None,.4),(5,.5),(7,.5),(9,1),(7,1),(5,3)],
    [(0,.55),(12,1.3),(None,.3),(12,.5),(7,.5),(0,1.6)]]
for n,tune in enumerate(TUNES):
    random.seed(n)
    beat=.36 if n<3 else .42
    out=[];phase=0.;at=None;loud=0.;air=0.;low=0.;t=0.
    for i,(note,beats) in enumerate(tune):
        for k in range(int(beats*beat*RATE)):
            t+=1/RATE
            u=k/(beats*beat*RATE)
            if note is not None:at=note if at is None else at+(note-at)*(1-math.exp(-1/(.028*RATE)))
            # Each note begins with a small push of the breath and fades towards its end.
            goal=0. if note is None or u>.93 else .75+.25*math.exp(-u*4)
            loud+=(goal-loud)*(1-math.exp(-1/(.018*RATE)))
            shake=.14*math.sin(6.283*5.4*t)*min(1.,k/RATE/.25)
            f=1174.7*2**(((at or 0)+shake)/12.)
            phase+=6.283*f/RATE
            low+=(random.uniform(-1,1)-low)*.45
            out.append(loud*(math.sin(phase)+.05*math.sin(2*phase)+.02*math.sin(3*phase)+.045*low))
    out+=[0.]*int(.3*RATE)
    # The walls of the farm answer softly.
    for d,g in [(.083,.16),(.137,.10),(.211,.06)]:
        s=int(d*RATE)
        out=[v+(g*out[i-s] if i>=s else 0.) for i,v in enumerate(out)]
    top=max(abs(v) for v in out)
    with wave.open('sound/farm/whistle_%d.wav'%(n+1),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h',int(v/top*.5*32767)) for v in out))
