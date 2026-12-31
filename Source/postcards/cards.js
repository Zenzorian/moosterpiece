// The postcards of the father: old views in gouache with a thin pencil line, a white edge and the name of the town. 1200 by 848 units.
const CW=1200,CH=848,EDGE=36,LOW=772;
const P=(...n)=>{const o=[];for(let i=0;i<n.length;i+=2)o.push([n[i],n[i+1]]);return o};
const rect=(x,y,w,h)=>P(x,y,x+w,y,x+w,y+h,x,y+h);
// A flat colour with strokes of its neighbours over it, all inside the shape. dir is the way of the brush.
function gouache(q,col,o={}){const {to=[mix(col,'#fff3d8',.22),mix(col,'#3c3a58',.16)],n=26,w=12,l=90,dir=0,a=.5}=o,[x0,y0,x1,y1]=box(q),c=Math.cos(dir),s=Math.sin(dir);
  C.save();trace(C,q);C.closePath();C.clip();C.globalAlpha=1;C.fillStyle=col;C.fillRect(x0-2,y0-2,x1-x0+4,y1-y0+4);
  for(let k=0;k<n;k++){const x=rr(x0,x1),y=rr(y0,y1),m=l*rr(.4,1.2);C.fillStyle=to[Math.floor(R()*to.length)];ribbon(C,sample([[x-c*m/2,y-s*m/2],[x+rr(-3,3),y+rr(-3,3)],[x+c*m/2,y+s*m/2]]),w*rr(.5,1.3),a*rr(.5,1.1),1)}
  C.restore();return q}
const mix=(a,b,t)=>{const h=c=>c.length==4?[1,2,3].map(i=>parseInt(c[i]+c[i],16)):[1,3,5].map(i=>parseInt(c.slice(i,i+2),16)),A=h(a),Z=h(b);return'#'+A.map((v,i)=>Math.round(v+(Z[i]-v)*t).toString(16).padStart(2,'0')).join('')};
const stroke=(p,col,w,a=.95,wob=.4)=>{C.fillStyle=col;ribbon(C,sample(p,0,p.length<3),w,a,wob)};
const pen=(p,o={})=>line(p,{l:1,w:1.5,a:.55,wob:.5,ink:'#3b2f3a',...o});

function sky(top,mid,low,floor){for(let y=0;y<floor;y+=9)for(let x=-40;x<CW+40;x+=rr(60,130)){const t=y/floor+rr(-.07,.07),c=t<.55?mix(top,mid,Math.max(0,t/.55)):mix(mid,low,Math.min(1,(t-.55)/.45));stroke([[x,y+rr(-5,5)],[x+rr(60,90),y+rr(-6,6)],[x+rr(130,190),y+rr(-5,5)]],c,rr(16,26),.85)}}
// Heaps of round strokes, light on the upper left.
function cloud(x,y,a,b,light='#fff4dc',dark='#c9b9bd'){for(let k=0;k<70;k++){const t=R()*6.28,r=Math.sqrt(R()),u=x+Math.cos(t)*a*r,v=y+Math.sin(t)*b*r*(Math.sin(t)>0?.55:1),s=(v-y)/b+(u-x)/a*.4;stroke([[u-rr(16,34),v+rr(2,6)],[u,v-rr(3,9)],[u+rr(16,34),v+rr(2,6)]],mix(light,dark,Math.min(1,Math.max(0,.35+s*.7+rr(-.15,.15)))),rr(9,18),.75)}}
const gull=(x,y,s)=>{stroke([[x-s,y-s*.35],[x-s*.45,y-s*.5],[x,y]],'#fffaf0',s*.2);stroke([[x,y],[x+s*.45,y-s*.5],[x+s,y-s*.3]],'#fffaf0',s*.2);pen([[x-s,y-s*.3],[x-s*.45,y-s*.42],[x,y+1],[x+s*.45,y-s*.42],[x+s,y-s*.25]],{l:0,w:1.2,a:.5})};
// Water in lying strokes; spots is what stands over it: [x0,x1,colour,how far down].
function water(y0,y1,near,far,spots){for(let y=y0;y<y1+8;y+=5)for(let x=-30;x<CW;x+=rr(34,80)){const t=(y-y0)/(y1-y0),l=rr(26,60)*(1+t);let c=mix(far,near,Math.min(1,t+rr(-.12,.12)));for(const[a,b,col,d]of spots)if(x+l/2>a+rr(-14,14)&&x+l/2<b+rr(-14,14)&&y-y0<d*rr(.6,1.1)&&R()<.8)c=mix(col,near,.28+t*.3);stroke([[x,y+rr(-2,2)],[x+l/2,y+rr(-2,2)],[x+l,y+rr(-2,2)]],c,rr(5,10)*(1+t*.5),.9)}
  for(let k=0;k<60;k++){const y=y0+(y1-y0)*Math.pow(R(),.7),x=rr(0,CW),l=rr(12,40);stroke([[x,y],[x+l,y]],'#f6ead0',rr(1.5,3.2),.6)}}

// Old houses on the quay: x, width, foot, height, colour of the bricks and the kind of the gable.
function house(x,w,y,h,col,gable){const top=y-h,m=x+w/2,k=w*.5;
  const cap={step:[...[0,1,2,3].flatMap(i=>[[x+i*w*.12,top-i*k*.24],[x+i*w*.12,top-(i+1)*k*.24]]),...[3,2,1,0].flatMap(i=>[[x+w-i*w*.12,top-(i+1)*k*.24],[x+w-i*w*.12,top-i*k*.24]])],point:P(x,top,m,top-k*1.1,x+w,top),neck:P(x,top,x+w*.1,top-k*.3,x+w*.28,top-k*.42,x+w*.3,top-k*1.02,m,top-k*1.25,x+w*.7,top-k*1.02,x+w*.72,top-k*.42,x+w*.9,top-k*.3,x+w,top)}[gable];
  const q=[[x,y],...cap,[x+w,y]];gouache(q,col,{n:w*.5,w:7,l:44,dir:rr(-.1,.1)});stroke([...cap],'#efe2c6',3.4,.9,.3);pen([...q],{a:.5});
  const n=Math.max(2,Math.round(w/30)),rows=Math.round(h/42);
  for(let r=0;r<rows;r++)for(let c=0;c<n;c++){const u=x+w*(c+.5)/n,v=top+14+r*(h-20)/rows,a=w/n*.26,b=Math.min(24,(h-20)/rows*.62);if(r==rows-1&&c==0){gouache(rect(u-a,v,a*2.1,y-v),'#3f5a4e',{n:4,w:4,l:20});continue}
    gouache(rect(u-a,v,a*2,b),'#4e6472',{n:4,w:4,l:14});stroke([[u-a,v],[u+a,v]],'#f6ecd6',2.6);stroke([[u,v],[u,v+b]],'#f6ecd6',1.8);stroke([[u-a,v+b],[u+a,v+b]],'#f6ecd6',2.8);stroke([[u-a,v],[u-a,v+b]],'#f6ecd6',1.8);stroke([[u+a,v],[u+a,v+b]],'#f6ecd6',1.8)}
  if(gable!='step')gouache(rect(m-5,top-k*.45,10,13),'#4e6472',{n:2,w:3,l:8})}

// A sailing barge from the side with its boards, the mast and the lowered sail: x of the bow, water line, length and the colour of the stripe.
function barge(x,y,l,stripe,dir=1,sail='#b0673a'){const T=p=>p.map(([u,v])=>[x+dir*u*l,y+v*l]);
  const hull=sample(T(P(-.02,-.13,.1,-.1,.5,-.075,.86,-.1,1.01,-.15,.985,-.03,.93,.012,.07,.012,0,-.03)),1);
  // The mast with the lowered sail over the boom, and the ropes.
  stroke(T(P(.36,-.09,.36,-1.02)),'#6b452c',l*.02,1,.2);stroke(T(P(.355,-.3,.355,-1)),'#c08a55',l*.007,.9,.2);
  gouache(sample(T(P(.38,-.2,.6,-.23,.9,-.19,.92,-.16,.7,-.145,.38,-.155)),1),sail,{n:12,w:5,l:36,to:[mix(sail,'#ffdf9e',.3),mix(sail,'#3a2030',.35)]});
  stroke(T(P(.36,-.15,.95,-.17)),'#7c5434',l*.014,1,.2);stroke(T(P(.37,-.42,.66,-.8)),'#7c5434',l*.01,1,.2);
  for(const p of[P(.36,-1,.0,-.14),P(.36,-.97,.98,-.15),P(.36,-.78,.12,-.1),P(.66,-.8,.94,-.18)])pen(T(p),{w:1.1,a:.6});
  gouache(T(P(.36,-1.02,.36,-.965,.52,-.985)),'#b8402f',{n:3,w:3,l:12});
  gouache(T(P(.62,-.1,.62,-.155,.84,-.17,.84,-.11)),'#8fae8b',{n:6,w:5,l:24});for(const u of[.67,.75])gouache(T(P(u,-.12,u,-.143,u+.045,-.146,u+.045,-.123)),'#35424d',{n:2,w:3,l:8});
  gouache(hull,'#3d2c2a',{n:18,w:6,l:70,to:['#5d4336','#2a1f28']});stroke(T(P(-.02,-.125,.1,-.095,.5,-.07,.86,-.095,1.01,-.145)),stripe,l*.026,1,.3);stroke(T(P(-.02,-.142,.1,-.11,.5,-.085,.86,-.11,1.01,-.162)),'#f3e3bd',l*.01,.95,.3);
  gouache(sample(T(P(.44,-.075,.56,-.08,.585,.0,.52,.03,.45,.0)),1),'#8b5a34',{n:6,w:4,l:24});pen(hull,{a:.45})}

// The White House at the old harbour: two faces with the corner towards us, small towers at the corners and a steep slate roof.
function whitehouse(X,Y){const L=X-178,E=X+136,top=Y-366,faces=[[L,X,'#f7ecd2',5,['#fffaf0','#e9d3b4','#f3dfc0']],[X,E,'#c3b8bd',4,['#d6cbc8','#aaa1b2','#b9adb4']]];
  // Height t from the ground, at x: both sides run away from the corner a little.
  const h=(x,t)=>Y-(x<X?(X-x)*.03:(x-X)*.05)-t*(366-(x<X?(X-x)*.1:(x-X)*.14));
  const slate='#5b6c80',ridge=top-96;
  gouache(P(L+6,h(L,1),L+40,ridge+12,X-6,ridge,X,top),slate,{n:26,w:8,l:60,dir:1.2,to:['#8296a6','#495a70','#6f8292']});
  gouache(P(X,top,X-6,ridge,E-34,ridge+14,E-4,h(E,1)),mix(slate,'#2f2c48',.35),{n:22,w:8,l:60,dir:-1.2,to:['#56657c','#3c4560']});
  stroke(P(L+40,ridge+12,X-6,ridge,E-34,ridge+14),'#a9b6bd',4);
  for(const[a,b,col,n,to]of faces){gouache(P(a,h(a,0),a,h(a,1),b,h(b,1),b,h(b,0)),col,{to,n:70,w:9,l:60,dir:a<X?.03:-.05,a:.45});
    const dark=a<X?'#7f7a86':'#5f5c72',white=a<X?'#fffaf0':'#ddd3d2';
    for(let r=0;r<10;r++)for(let c=0;c<n;c++){const t0=.035+r*.094,x=a+(b-a)*(c+.5)/n,w=(b-a)/n*.27,H=r==0?.066:.056;const q=[[x-w,h(x,t0)],[x-w,h(x,t0+H)],...(r==0||r==9||r==5?[[x-w*.6,h(x,t0+H)-4],[x,h(x,t0+H)-6],[x+w*.6,h(x,t0+H)-4]]:[]),[x+w,h(x,t0+H)],[x+w,h(x,t0)]];
      gouache(q,r==0?mix(dark,'#2d3540',.4):dark,{n:4,w:4,l:16,to:['#a9b7bb','#4f5468']});stroke([[x,h(x,t0)],[x,h(x,t0+H)]],white,1.7);stroke([[x-w,h(x,t0+H*.62)],[x+w,h(x,t0+H*.62)]],white,1.5);stroke([[x-w-2,h(x,t0)+1],[x+w+2,h(x,t0)+1]],white,2.6)}
    for(const[t,w]of[[.115,6],[.49,5],[.865,6],[1,10]]){stroke([[a,h(a,t)],[(a+b)/2,h((a+b)/2,t)],[b,h(b,t)]],white,w,1,.2);stroke([[a,h(a,t)+w*.7],[(a+b)/2,h((a+b)/2,t)+w*.7],[b,h(b,t)+w*.7]],a<X?'#c5aa93':'#8d8397',2.2,.8,.2)}}
  // Dormers, then the towers at the corners.
  for(const[x,z]of[[L+62,1],[X-58,1],[X+48,.8],[E-42,.8]]){const y=h(x,1)-4,w=17*z,lit=x<X;gouache(P(x-w,y,x-w,y-38,x,y-62,x+w,y-38,x+w,y),lit?'#f3e5c8':'#bdb1b8',{n:6,w:5,l:20});gouache(P(x-w*.5,y-6,x-w*.5,y-32,x+w*.5,y-32,x+w*.5,y-6),'#5b6070',{n:3,w:4,l:12});stroke(P(x-w-2,y-37,x,y-64,x+w+2,y-37),lit?'#fffaf0':'#d5cacb',3.4,1,.2)}
  for(const[x,s,lit]of[[L+3,.86,1],[E-2,.78,0],[X,1,1]]){const y=h(x,1)+30,w=15*s;gouache(P(x-w,y,x-w,y-74*s,x+w,y-74*s,x+w,y,x,y+22*s),lit?'#f9eed6':'#c0b5ba',{n:9,w:6,l:30,dir:1.57});gouache(P(x+w*.25,y+4,x+w*.25,y-74*s,x+w,y-74*s,x+w,y),lit?'#cdbfba':'#a097aa',{n:5,w:5,l:30,dir:1.57});
    for(const u of[-.45,.4])gouache(rect(x+u*w-3*s,y-58*s,6*s,26*s),'#565b6c',{n:2,w:3,l:10});stroke(P(x-w-3,y-75*s,x+w+3,y-75*s),'#fffaf0',5*s,1,.2);stroke(P(x-w-1,y-18*s,x+w+1,y-18*s),'#fffaf0',3*s,1,.2);
    gouache(P(x-w-3,y-77*s,x,y-158*s,x+w+3,y-77*s),'#5f7186',{n:8,w:5,l:40,dir:1.4,to:['#8a9dab','#465469']});stroke(P(x,y-154*s,x,y-178*s),'#d3a24b',2.6,1,.1);pen(P(x-w,y,x-w,y-74*s,x,y-158*s,x+w,y-74*s,x+w,y),{a:.4})}
  pen(P(L,h(L,0),L,h(L,1)),{a:.4});pen(P(E,h(E,0),E,h(E,1)),{a:.45});pen(P(X,h(X,0),X,h(X,.93)),{a:.4})}

// People on a quay, a hand's breadth of paint each: x, coat, legs.
const people=(Q,l)=>{for(const[x,c,d]of l){stroke(P(x,Q-2,x,Q-14),d,5,1,.1);stroke(P(x,Q-12,x,Q-25),c,7,1,.1);stroke(P(x,Q-27,x,Q-31),'#e3b48f',5,1,.1)}};
// The dark under a boat that lies in the water.
const under=(x,y,l)=>{for(let k=0;k<26;k++){const u=x+rr(-6,l),v=y+rr(0,18);stroke([[u,v],[u+rr(20,50),v+rr(-1,1)]],R()<.7?'#2f4d57':'#7fa3a0',rr(3,6),.75)}};

// The old port crane: a house of dark boards that hangs out over the water in two steps, between two round towers of brick.
function crane(X,Q){const brick=['#c9805c','#8a4638','#b56a4c'];
  for(const s of[-1,1]){const a=X+s*50,b=X+s*142,l=Math.min(a,b),w=92,t=Q-232;gouache(rect(l,t,w,232),s<0?'#b0634a':'#94503f',{to:brick,n:90,w:5,l:26});
    gouache(rect(s<0?l:l+w-26,t,26,232),s<0?'#c98a63':'#6f3c37',{n:16,w:7,l:60,dir:1.57,a:.35});
    gouache(s<0?P(l-6,t+2,l+w,t-86,l+w,t+2):P(l,t+2,l,t-86,l+w+6,t+2),'#8c4437',{n:14,w:6,l:40,dir:s*-.7,to:['#b8644a','#5f3236']});stroke(P(l-6,t+3,l+w+6,t+3),'#e3c79c',4,.9,.2);
    for(let r=0;r<4;r++)for(const u of[.3,.68]){const x=l+w*u,y=t+26+r*50;gouache(P(x-6,y+24,x-6,y+5,x,y,x+6,y+5,x+6,y+24),'#46505c',{n:3,w:3,l:10});stroke(P(x-8,y+25,x+8,y+25),'#e8d3ae',2.4)}
    pen(P(l,Q,l,t),{a:.45});pen(P(l+w,Q,l+w,t),{a:.45})}
  gouache(rect(X-46,Q-140,92,140),'#6a4a37',{n:40,w:5,l:80,dir:1.57,to:['#8c6446','#4a332c']});gouache(P(X-28,Q,X-28,Q-78,X,Q-100,X+28,Q-78,X+28,Q),'#2f2a30',{n:8,w:6,l:40});
  for(const[w,y,h]of[[56,Q-268,130],[66,Q-404,138]]){gouache(rect(X-w,y,2*w,h),'#76523b',{n:90,w:5,l:90,dir:1.57,to:['#96704e','#54392f','#87604a']});gouache(rect(X+w*.45,y,w*.55,h),'#54392f',{n:20,w:5,l:80,dir:1.57,a:.4});
    for(let x=X-w+6;x<X+w;x+=11)stroke(P(x,y+3,x+rr(-1,1),y+h-3),'#43302b',1.4,.55);stroke(P(X-w-7,y+h,X+w+7,y+h),'#a37b55',8,1,.2);stroke(P(X-w-7,y+h+6,X+w+7,y+h+6),'#3c2b2a',4,.8,.2);for(const u of[-.75,-.3,.3,.75])stroke(P(X+w*u,y+h+5,X+w*u*.85,y+h+24),'#54392f',6,1,.2);pen(P(X-w,y+h,X-w,y,X+w,y,X+w,y+h),{a:.5})}
  gouache(P(X-74,Q-402,X-30,Q-500,X+30,Q-500,X+74,Q-402),'#96503c',{n:40,w:7,l:40,dir:1.4,to:['#bb6c4d','#6d3a38']});stroke(P(X-78,Q-402,X+78,Q-402),'#54302f',5,1,.2);stroke(P(X-32,Q-501,X+32,Q-501),'#d59a6a',4,1,.2);pen(P(X-74,Q-402,X-30,Q-500,X+30,Q-500,X+74,Q-402),{a:.5});
  gouache(rect(X-26,Q-372,52,46),'#2e2930',{n:6,w:6,l:30});for(const u of[-38,34])gouache(rect(X+u,Q-236,16,20),'#39404b',{n:2,w:3,l:10});
  // The beam with its rope and a barrel on the hook.
  stroke(P(X-10,Q-366,X-10,Q-150),'#d9c29a',2.2,.95,.1);gouache(sample(P(X-24,Q-146,X+4,Q-146,X+8,Q-128,X+4,Q-108,X-24,Q-108,X-28,Q-128),1),'#a4713f',{n:8,w:4,l:22});for(const v of[-138,-116])stroke(P(X-27,Q+v,X+7,Q+v),'#4a3a35',2.6,.9,.1)}

// A house of the south: plaster, shutters and a flat roof of tiles.
function plaster(x,w,y,h,col,shut){const t=y-h;gouache(rect(x,t,w,h),col,{n:w*.6,w:8,l:44,dir:rr(-.1,.1)});gouache(P(x-5,t+3,x+7,t-13,x+w-7,t-13,x+w+5,t+3),'#c0704c',{n:14,w:4,l:22,dir:1.4,to:['#de9468','#974c3b']});stroke(P(x-5,t+4,x+w+5,t+4),'#fff1d2',3,.9,.2);
  const n=Math.max(2,Math.round(w/32)),rows=Math.round(h/40);for(let r=0;r<rows;r++)for(let c=0;c<n;c++){const u=x+w*(c+.5)/n,v=t+13+r*(h-14)/rows,b=r==rows-1?y-v:Math.min(24,(h-14)/rows*.64);gouache(rect(u-5,v,10,b),'#56616e',{n:3,w:3,l:12});for(const s of[-1,1])gouache(rect(u+(s<0?-11:5),v-1,6,b+(r==rows-1?0:2)),shut,{n:2,w:2,l:12,dir:1.57})}
  pen(P(x,y,x,t,x+w,t,x+w,y),{a:.42})}

// A small fishing boat with a mast and the yard along it.
function pointu(x,y,l,col,trim){const T=p=>p.map(([u,v])=>[x+u*l,y+v*l]);stroke(T(P(.46,-.1,.44,-.92)),'#7c5434',l*.026,1,.2);stroke(T(P(.2,-.42,.82,-1.02)),'#a87647',l*.02,1,.2);gouache(sample(T(P(.24,-.42,.52,-.62,.8,-.96,.6,-.6,.4,-.42)),1),'#ecd9b2',{n:6,w:4,l:24});for(const p of[P(.44,-.9,.0,-.2),P(.44,-.9,1,-.24)])pen(T(p),{w:1,a:.5});
  const hull=sample(T(P(-.03,-.24,.16,-.15,.5,-.12,.84,-.15,1.03,-.25,.94,-.02,.82,.03,.18,.03,.06,-.02)),1);gouache(hull,col,{n:14,w:5,l:40});stroke(T(P(-.03,-.23,.16,-.14,.5,-.11,.84,-.14,1.03,-.24)),trim,l*.04,1,.3);stroke(T(P(.06,-.04,.5,-.02,.94,-.04)),'#fff3d8',l*.016,.8,.3);pen(hull,{a:.45})}

// The church over Marseille: bands of light and dark stone, a dome and the bell tower with the gold on its top.
function basilica(X,Y){const light='#f3e6c9',dark='#a9998f';const banded=(x,y,w,h,k=9)=>{gouache(rect(x,y,w,h),light,{n:12,w:5,l:30});for(let v=y+k*.6;v<y+h-2;v+=k)stroke(P(x+1,v,x+w-1,v),dark,k*.32,.75,.2);gouache(rect(x+w*.68,y,w*.32,h),'#8f8390',{n:5,w:5,l:30,dir:1.57,a:.3,to:['#8f8390','#a79aa0']});C.globalAlpha=1;for(let v=y+k*.6;v<y+h-2;v+=k)stroke(P(x+w*.68,v,x+w-1,v),'#6f6675',k*.32,.6,.2);pen(P(x,y+h,x,y,x+w,y,x+w,y+h),{a:.45})};
  gouache(P(X-150,Y+44,X-140,Y-6,X+128,Y-6,X+146,Y+44),'#cdbb9b',{n:40,w:8,l:50});stroke(P(X-142,Y-6,X+130,Y-6),'#fff1d2',5,1,.2);
  banded(X-26,Y-70,130,66);gouache(P(X-30,Y-70,X-14,Y-86,X+92,Y-86,X+108,Y-70),'#8c9aa0',{n:8,w:5,l:30});for(let i=0;i<4;i++){const x=X+8+i*25;gouache(P(x-6,Y-22,x-6,Y-44,x,Y-51,x+6,Y-44,x+6,Y-22),'#565f6e',{n:2,w:3,l:10})}
  banded(X+54,Y-116,46,34,8);gouache(sample(P(X+50,Y-114,X+54,Y-142,X+77,Y-158,X+100,Y-142,X+104,Y-114),1),'#93a5a6',{n:14,w:5,l:30,dir:1.3,to:['#b8c5bd','#6d7f8a']});stroke(P(X+77,Y-156,X+77,Y-174),'#d3a24b',3,1,.1);
  banded(X-74,Y-176,48,170);for(const y of[-160,-108]){gouache(P(X-61,Y+y+34,X-61,Y+y+10,X-50,Y+y,X-39,Y+y+10,X-39,Y+y+34),'#4f5866',{n:4,w:4,l:14})}stroke(P(X-79,Y-177,X-21,Y-177),'#fff6e0',6,1,.2);stroke(P(X-78,Y-120,X-22,Y-120),'#fff6e0',4,1,.2);
  banded(X-66,Y-206,32,28,8);stroke(P(X-70,Y-207,X-30,Y-207),'#fff6e0',4,1,.2);gouache(P(X-58,Y-208,X-56,Y-232,X-44,Y-232,X-42,Y-208),'#e9dcc0',{n:3,w:4,l:14});
  gouache(sample(P(X-58,Y-232,X-55,Y-246,X-57,Y-254,X-50,Y-259,X-43,Y-254,X-45,Y-246,X-42,Y-232),1),'#dca437',{n:6,w:4,l:18,dir:1.57,to:['#f7d774','#a87327']});stroke(P(X-50,Y-262,X-50,Y-269),"#e8bd5a",7,1,.1)}

// The tower of Belem: a square keep with a loggia and little domed turrets, before it the low bastion in the river.
function belem(X,Y){const stone='#f1e3c3',to=['#fff6df','#d9c4a0','#e8d2a8'],shade='#b9a99b',st=['#cfbfa9','#9c8d8c'];
  const teeth=(x0,x1,y,s=15)=>{for(let x=x0+s*.5;x<x1;x+=s){gouache(P(x-s*.36,y,x-s*.36,y-s*.8,x,y-s*1.15,x+s*.36,y-s*.8,x+s*.36,y),'#fbf0d6',{n:2,w:3,l:8});stroke(P(x,y-s*.75,x,y-s*.2),'#b98d62',1.6,.8,.1);stroke(P(x-s*.2,y-s*.5,x+s*.2,y-s*.5),'#b98d62',1.6,.8,.1)}stroke(P(x0-4,y+2,x1+4,y+2),'#fffaf0',4,1,.2)};
  const turret=(x,y,s)=>{gouache(P(x-13*s,y,x-13*s,y-34*s,x+13*s,y-34*s,x+13*s,y,x,y+22*s),stone,{n:6,w:5,l:24,dir:1.57,to});gouache(rect(x+4*s,y-34*s,9*s,34*s),shade,{n:3,w:4,l:20,dir:1.57,to:st});gouache(rect(x-5*s,y-26*s,6*s,15*s),'#575b69',{n:2,w:3,l:8});stroke(P(x-16*s,y-35*s,x+16*s,y-35*s),'#fffaf0',4*s,1,.2);gouache(sample(P(x-14*s,y-36*s,x-12*s,y-52*s,x,y-64*s,x+12*s,y-52*s,x+14*s,y-36*s),1),'#e6d3ae',{n:6,w:4,l:22,dir:1.4,to:['#fff3d8','#b5a08c']});for(const u of[-6,0,6])stroke(P(x+u*s*1.2,y-38*s,x+u*s*.5,y-61*s),'#a8947f',1.5,.7,.1);stroke(P(x,y-63*s,x,y-73*s),'#cbb68f',3*s,1,.1)};
  const face=(x,y,w,h,lit=.7,foot=h)=>{gouache(rect(x,y,w*lit,h),stone,{n:44,w:8,l:44,to});gouache(rect(x+w*lit,y,w*(1-lit),h),shade,{n:24,w:7,l:40,to:st});for(let v=y+14;v<y+h-4;v+=15)for(let u=x+rr(4,22);u<x+w-14;u+=rr(34,64))stroke(P(u,v,u+rr(9,18),v),'#b59f83',1.4,.45,.2);pen(P(x,y+h,x,y,x+w,y,x+w,y+foot),{a:.45})};
  const arch=(x,y,w,h)=>{gouache(P(x-w,y,x-w,y-h*.62,x-w*.5,y-h*.93,x,y-h,x+w*.5,y-h*.93,x+w,y-h*.62,x+w,y),'#545968',{n:4,w:4,l:16});stroke(P(x-w-1,y-h*.6,x-w*.5,y-h*.94,x,y-h-2,x+w*.5,y-h*.94,x+w+1,y-h*.6),'#fffaf0',2.6,1,.1)};
  face(X-92,Y-388,146,388,.7,246);face(X-74,Y-462,110,76);teeth(X-74,X+36,Y-462,14);teeth(X-94,X+56,Y-386);for(const x of[X-94,X+56])turret(x,Y-392,.95);
  for(const x of[-62,-20,22])arch(X+x,Y-300,11,42);for(const x of[-52,14])arch(X+x,Y-402,9,34);
  // The loggia with its balcony over the bastion.
  gouache(rect(X-84,Y-262,130,16),'#fbf0d6',{n:8,w:4,l:30});for(let i=0;i<6;i++)arch(X-73+i*21.5,Y-214,8,32);stroke(P(X-90,Y-212,X+52,Y-212),'#fffaf0',6,1,.2);stroke(P(X-88,Y-205,X+50,Y-205),'#a8947f',3,.8,.2);for(let i=0;i<9;i++)stroke(P(X-80+i*16,Y-203,X-80+i*16,Y-194),'#cbb68f',4,1,.1);
  for(const x of[-50,8]){gouache(sample(P(X+x-13,Y-172,X+x+13,Y-172,X+x+12,Y-152,X+x,Y-138,X+x-12,Y-152),1),'#d9c4a0',{n:4,w:4,l:16});stroke(P(X+x,Y-168,X+x,Y-144),'#a86c4c',3.4,.9,.1);stroke(P(X+x-9,Y-159,X+x+9,Y-159),'#a86c4c',3.4,.9,.1)}
  face(X-46,Y-128,330,128,.74);teeth(X-46,X+284,Y-128,18);for(let i=0;i<6;i++)arch(X-8+i*46,Y-52,8,24);for(const[x,s]of[[X-46,1],[X+198,1.05],[X+284,.9]])turret(x,Y-134,s);
  stroke(P(X-50,Y-88,X+288,Y-88),'#cbb68f',5,.9,.3);stroke(P(X-50,Y-83,X+288,Y-83),'#947f72',2.4,.7,.3)}

// A boat of the river under two leaning sails.
function sails(x,y,l,sail,dir=1){const T=p=>p.map(([u,v])=>[x+dir*u*l,y+v*l]);for(const[m,p,k]of[[P(.38,-.1,.34,-1.15),P(.02,-.3,.7,-1.42,.74,-.24),1],[P(.8,-.12,.78,-.86),P(.62,-.24,1.04,-1,1.08,-.2),.9]]){stroke(T(m),'#6b452c',l*.022,1,.2);const q=sample(T(p),0,1);gouache(q,mix(sail,'#3a2030',1-k),{n:22,w:9,l:60,dir:-1,to:[mix(sail,'#fff3d8',.4),mix(sail,'#7a4a50',.25)]});stroke(T([p[0],p[1]]),'#8b5f3c',l*.018,1,.2);pen([...T(p),...T([p[0]])],{a:.4})}
  const hull=sample(T(P(-.04,-.15,.1,-.1,.5,-.07,.9,-.1,1.06,-.2,.97,.0,.88,.03,.1,.03,.02,-.02)),1);gouache(hull,'#3f3334',{n:14,w:6,l:60,to:['#6a4b3c','#2c2430']});stroke(T(P(-.04,-.14,.1,-.09,.5,-.06,.9,-.09,1.06,-.19)),'#c9853c',l*.03,1,.3);pen(hull,{a:.45})}

const VIEWS={
gdansk(){const Q=560;
  sky('#8bb0c0','#cbd6c8','#f7dcae',Q);cloud(210,150,170,60);cloud(1010,130,150,56);cloud(420,250,110,36);cloud(900,280,90,30);
  for(let x=20;x<CW;x+=rr(46,80)){const h=rr(50,90);gouache(P(x,Q,x,Q-h,x+26,Q-h-24,x+56,Q-h,x+64,Q),mix('#b7aea8','#d8bfa0',R()),{n:5,w:8,l:40})}
  // The great church and the spire of the town hall in the haze.
  gouache(P(300,Q,300,Q-330,310,Q-344,348,Q-362,386,Q-344,396,Q-330,396,Q),'#c0988a',{n:44,w:9,l:44,to:['#d3b09a','#a8837e']});for(const x of[303,393])gouache(P(x-6,Q-336,x,Q-376,x+6,Q-336),'#9fa39f',{n:3,w:4,l:16});for(const v of[-296,-226])for(const x of[326,348,370])stroke(P(x,Q+v,x,Q+v+44),'#94726f',7,.75,.1);gouache(P(150,Q,150,Q-196,176,Q-236,300,Q-236,300,Q),'#c6a392',{n:26,w:8,l:44});
  gouache(P(938,Q,938,Q-262,944,Q-270,952,Q-330,958,Q-336,962,Q-396,966,Q-336,972,Q-330,980,Q-270,986,Q-262,986,Q),'#b9a59c',{n:18,w:7,l:44,dir:1.57});stroke(P(962,Q-392,962,Q-412),'#d3a24b',3.4,1,.1);
  house(38,72,Q,166,'#7f9a8a','neck');house(110,88,Q,186,'#d3a868','step');house(198,70,Q,152,'#b06a55','point');house(268,84,Q,190,'#e3cfa6','neck');house(352,72,Q,160,'#8d5a4a','step');house(424,82,Q,176,'#a9b3a0','neck');
  house(812,78,Q,178,'#e0c493','neck');house(890,84,Q,154,'#a9553c','step');house(974,70,Q,186,'#9aa9a4','neck');house(1044,84,Q,162,'#c98d5a','point');house(1128,70,Q,180,'#b8735a','step');
  crane(656,Q);
  gouache(rect(-10,Q-3,CW+20,12),'#dcc7a2',{n:30,w:5,l:80});gouache(rect(-10,Q+8,CW+20,34),'#7d6452',{n:80,w:7,l:54,to:['#9b7c60','#5f4b45','#8f7058']});for(let x=20;x<CW;x+=46){stroke(P(x,Q+6,x+1,Q+52),'#54403a',7,1,.2)}
  water(Q+42,LOW,'#43717a','#8fa89c',[[38,500,'#a87b5c',74],[514,606,'#a9583f',150],[606,706,'#5d4438',200],[706,798,'#8d4a3b',150],[812,1186,'#b98a63',74]]);
  people(Q,[[470,'#33475e','#5a3a34'],[488,'#a8483a','#3b2f3a'],[832,'#4c5b46','#33475e'],[1000,'#c9853c','#4a3a44'],[1018,'#7a4a3a','#3b2f3a'],[232,'#8c3b3a','#33475e']]);
  barge(60,676,290,'#d9a63c');barge(1130,690,300,'#4f8c7c',-1,'#a4553a');under(60,682,290);under(830,696,300);pointu(470,742,170,'#8a4638','#e3c79c');under(470,744,170);
  gull(560,96,18);gull(500,140,13);gull(820,110,16);gull(96,96,15);return'Gdańsk'},
marseille(){const Q=566;
  sky('#5f9fbe','#a8cccb','#fae3b4',Q);cloud(200,150,150,46);cloud(1040,170,130,44);cloud(420,110,90,26);
  // The hill of pale rock with its houses and pines.
  const hill=sample(P(-20,Q-60,120,Q-96,300,Q-140,470,Q-190,560,Q-226,800,Q-222,900,Q-184,1040,Q-140,1220,Q-90));gouache([...hill,[1220,Q],[-20,Q]],'#d6c49c',{n:240,w:12,l:60,dir:-.3,to:['#efdfb8','#b3a183','#a3a577','#c9b48c']});
  for(let k=0;k<150;k++){const x=rr(40,1160),h=94+132*Math.exp(-Math.pow((x-680)/260,2)),y=Q-rr(20,h);if(R()<.42){for(let i=0;i<5;i++)stroke([[x+rr(-12,4),y+rr(-5,5)],[x+rr(4,14),y+rr(-6,4)]],mix('#8b9a5e','#4c6b50',R()),rr(5,9),.8)}else{const w=rr(18,30),b=rr(12,20);gouache(rect(x,y-b,w,b),mix('#f1dfb9','#dba982',R()),{n:3,w:4,l:14});gouache(P(x-2,y-b,x+3,y-b-6,x+w-3,y-b-6,x+w+2,y-b),'#bf7452',{n:2,w:3,l:12});for(let u=x+5;u<x+w-3;u+=8)stroke(P(u,y-b+5,u,y-b+9),'#65687a',2.6,.8,.1)}}
  basilica(676,Q-224);
  let x=38;const cols=['#eccf97','#e5b48a','#f3e2bd','#d99c78','#e9d6b4','#dcb77c'],shut=['#6f97a0','#7f9a72','#8fa9b8','#a86a50'];for(let i=0;x<1166;i++){const w=rr(62,92);plaster(x,w,Q,rr(98,142),cols[i*5%6],shut[i*3%4]);x+=w}
  gouache(rect(-10,Q-3,CW+20,12),'#efdcb6',{n:30,w:5,l:80});gouache(rect(-10,Q+8,CW+20,30),'#b39a7a',{n:80,w:7,l:54,to:['#cdb591','#8f7a68']});
  water(Q+38,LOW,'#2f7688','#7fb4b0',[[38,300,'#e3bd8c',90],[300,620,'#e9cfa0',90],[620,900,'#dba37c',90],[900,1186,'#e6c99c',90]]);
  people(Q,[[150,'#33475e','#b8402f'],[360,'#fff0d2','#33475e'],[376,'#a8483a','#4a3a44'],[610,'#4c5b46','#3b2f3a'],[800,'#33475e','#fff0d2'],[1050,'#c9853c','#3b2f3a']]);
  const boats=[[70,640,120,'#4f8fa3','#f3e3bd'],[214,650,128,'#f0e3c6','#b8402f'],[372,638,116,'#c4573f','#f3e3bd'],[700,642,122,'#e0b04c','#3f6b86'],[850,650,130,'#5f8c6d','#f3e3bd'],[1010,640,118,'#f0e3c6','#3f6b86'],[150,716,190,'#c4573f','#f7e7c2'],[498,734,214,'#3f7f98','#e8c15e'],[868,722,200,'#f0e3c6','#c4573f']];
  for(const b of boats){pointu(...b);under(b[0],b[1]+3,b[2])}
  gull(300,220,16);gull(352,248,12);gull(930,130,18);gull(980,250,12);return'Marseille'},
lisboa(){const Q=520;
  sky('#7fb2cb','#c9dccd','#fde2ab',Q);cloud(180,170,150,50);cloud(1000,120,150,50);cloud(960,300,120,30);cloud(300,330,120,28);
  // The far bank of the river.
  gouache([...sample(P(-20,Q-22,150,Q-44,330,Q-30,520,Q-46,760,Q-28,980,Q-52,1220,Q-34)),[1220,Q+6],[-20,Q+6]],'#a9b8a6',{n:70,w:7,l:60,to:['#c4cbb0','#8fa39c']});for(let k=0;k<44;k++){const x=rr(40,1160);stroke(P(x,Q-6,x+rr(8,16),Q-6),R()<.6?'#f7ead0':'#cf9a78',rr(6,11),.8,.1)}
  water(Q,LOW,'#3b7f8f','#a9c7b8',[[500,660,'#ecdcb8',190],[660,850,'#cbb79f',170]]);
  for(const[x,y,l,c,d]of[[150,566,64,'#e8d6ac',1],[934,556,46,'#d98e5c',-1],[424,548,40,'#f3e6c8',1]]){sails(x,y,l,c,d);under(d>0?x:x-l,y+2,l)}
  belem(590,612);
  // The rocks at its foot with the foam.
  for(let k=0;k<90;k++){const x=rr(470,900),y=618+rr(-8,16);stroke([[x-14,y+3],[x,y-5],[x+14,y+3]],mix('#a3937c','#6b6258',R()),rr(7,13),.9)}for(let k=0;k<50;k++){const x=rr(456,910),y=634+rr(-4,12);stroke([[x,y],[x+rr(16,40),y+rr(-2,2)]],'#fff6e0',rr(2,5),.8)}
  sails(170,722,220,'#d8784c');under(170,726,230);sails(1120,706,170,'#f0dcae',-1);under(945,709,176);
  gull(400,130,20);gull(446,190,14);gull(850,190,16);gull(900,226,12);return'Lisboa'},
lighthouse(){const Q=500;
  sky('#6d93ae','#dcbfa4','#fbd08c',Q);cloud(250,150,190,58,'#ffe9c4','#c39aa0');cloud(1010,110,140,44,'#ffe9c4','#c39aa0');cloud(470,290,150,34,'#ffdca4','#cf9f94');cloud(90,330,110,26,'#ffdca4','#cf9f94');
  // The low sun and its road over the water.
  C.fillStyle='#fff0bf';C.beginPath();C.arc(300,Q-34,30,0,7);C.fill();for(let k=0;k<40;k++){const t=R()*6.28,r=rr(34,64);stroke([[300+Math.cos(t)*r-16,Q-34+Math.sin(t)*r*.8],[300+Math.cos(t)*r+16,Q-34+Math.sin(t)*r*.8]],'#ffe2a0',rr(3,6),.35)}
  water(Q,LOW,'#2f6478','#c9b49a',[[240,360,'#ffd2a0',300]]);
  // Somebody's ship on the way home.
  gouache(P(118,Q-4,126,Q+9,206,Q+9,216,Q-6),'#3b3a48',{n:5,w:4,l:24});gouache(rect(146,Q-18,40,14),'#f3e3c4',{n:3,w:4,l:14});gouache(rect(160,Q-36,11,19),'#b8402f',{n:2,w:4,l:12});for(let k=0;k<22;k++){const u=k/22;stroke([[166-u*96,Q-40-u*34+rr(-4,4)],[150-u*96,Q-44-u*38+rr(-5,5)]],mix('#8f8590','#e3c4a8',u),6+u*12,.5-.3*u)}stroke(P(134,Q-6,134,Q-32),'#4a3a35',2,1,.1);stroke(P(202,Q-6,202,Q-30),'#4a3a35',2,1,.1);
  // The cape.
  const cape=sample(P(520,LOW-46,560,Q+120,600,Q+66,640,Q+18,700,Q-34,800,Q-52,930,Q-58,1060,Q-40,1220,Q-66));gouache([...cape,[1220,LOW+20],[500,LOW+20]],'#8d7f74',{n:260,w:12,l:56,dir:1.2,to:['#b7a48c','#655a5e','#a0907c','#77696a']});
  gouache([...sample(P(632,Q+30,700,Q-34,800,Q-52,930,Q-58,1060,Q-40,1220,Q-66)),...sample(P(1220,Q+30,1060,Q+24,900,Q+4,780,Q+14,690,Q+20))],'#8c9a5c',{n:120,w:8,l:40,to:['#b3b36c','#5f7a52','#c9b068']});
  stroke(P(1180,Q+16,1040,Q-4,930,Q-22,860,Q-42),'#e6cf9f',11,.9,.5);
  // The house of the keeper and the tower with its light.
  gouache(rect(916,Q-116,124,64),'#f6ead0',{n:20,w:7,l:40});gouache(rect(1008,Q-116,32,64),'#c3b2ad',{n:6,w:6,l:30});gouache(P(904,Q-112,926,Q-154,1030,Q-154,1052,Q-112),'#b4553d',{n:22,w:5,l:30,dir:1.3,to:['#d9805a','#8a4038']});gouache(rect(1000,Q-174,16,28),'#a86a50',{n:3,w:4,l:12});for(const x of[934,984])gouache(rect(x,Q-98,16,20),'#e8b45c',{n:2,w:4,l:12});gouache(rect(960,Q-94,15,40),'#3f6b86',{n:3,w:4,l:20,dir:1.57});pen(P(916,Q-52,916,Q-112,904,Q-112,926,Q-154,1030,Q-154,1052,Q-112,1040,Q-112,1040,Q-52),{a:.45});
  const X=800,t=Q-352,w=v=>46-18*v,at=v=>Q-46-v*306;gouache(P(X-w(0),at(0),X-w(1),at(1),X+w(1),at(1),X+w(0),at(0)),'#fbf1da',{n:70,w:8,l:50,dir:1.5,to:['#fffaf0','#e6d3b8','#f3dfc0']});for(const[a,b]of[[.12,.3],[.48,.66],[.84,1]])gouache(P(X-w(a),at(a),X-w(b),at(b),X+w(b),at(b),X+w(a),at(a)),'#bf4a37',{n:20,w:7,l:44,to:['#db7050','#94382f']});
  for(const[a,b,c]of[[0,.12,'#c9b7b0'],[.12,.3,'#8f3b34'],[.3,.48,'#cdbbb3'],[.48,.66,'#8f3b34'],[.66,.84,'#cfbdb4'],[.84,1,'#8f3b34']])gouache(P(X+w(a)*.4,at(a),X+w(b)*.4,at(b),X+w(b),at(b),X+w(a),at(a)),c,{n:10,w:6,l:30,dir:1.5});
  for(const v of[.2,.42,.72])gouache(P(X-9,at(v),X-9,at(v)-18,X-3,at(v)-23,X+3,at(v)-18,X+3,at(v)),'#4f5866',{n:2,w:3,l:10});gouache(P(X-13,at(0),X-13,at(0)-34,X-2,at(0)-42,X+9,at(0)-34,X+9,at(0)),'#6b452c',{n:4,w:4,l:20});pen(P(X-w(0),at(0),X-w(1),at(1)),{a:.45});pen(P(X+w(0),at(0),X+w(1),at(1)),{a:.45});
  // The lamp: two soft beams, the gallery and the cap.
  C.save();C.globalAlpha=.3;for(const q of[P(X-10,t-24,36,t-110,36,t+6),P(X+10,t-24,1170,t-100,1170,t-6)]){const g=C.createLinearGradient(X,0,q[1][0],0);g.addColorStop(0,'#fff3bf');g.addColorStop(1,'rgba(255,243,191,0)');C.fillStyle=g;trace(C,q);C.closePath();C.fill()}C.restore();C.globalAlpha=1;
  gouache(rect(X-18,t-44,36,44),'#ffe28c',{n:8,w:6,l:26,to:['#fff6cf','#f2b84e']});for(const u of[-18,-6,6,18])stroke(P(X+u,t,X+u,t-44),'#4a4452',2.6,1,.1);gouache(sample(P(X-25,t-43,X-14,t-62,X,t-72,X+14,t-62,X+25,t-43),1),'#8f3b34',{n:6,w:5,l:24});stroke(P(X,t-70,X,t-88),'#4a4452',3,1,.1);stroke(P(X-38,t+2,X+38,t+2),'#4a4452',7,1,.2);stroke(P(X-38,t-15,X+38,t-15),'#4a4452',2.4,1,.1);for(let u=-38;u<=38;u+=9.5)stroke(P(X+u,t,X+u,t-15),'#4a4452',1.8,1,.1);
  // Surf at the foot of the rocks.
  for(let k=0;k<150;k++){const side=k<40,y=side?rr(Q+112,LOW):LOW-rr(4,20+22*R()),x=side?566-(y-Q-112)*.36+rr(-34,2):rr(500,1170);stroke([[x,y],[x+rr(8,22),y-rr(2,8)],[x+rr(26,52),y+rr(-2,3)]],R()<.75?'#fff3dc':'#a9bdb8',rr(4,10),.85)}
  pointu(330,726,150,'#3f7f98','#f3e3bd');under(330,729,150);
  gull(560,190,22);gull(620,230,15);gull(660,160,17);gull(1080,250,16);gull(470,430,12);return''},
rotterdam(){const Q=566;
  sky('#7fb0c4','#bcd4cd','#f7dfb4',Q);cloud(250,190,190,74);cloud(470,300,130,40);cloud(1090,250,130,60);cloud(930,96,90,28);
  // Far roofs behind the houses.
  for(let x=20;x<CW;x+=rr(46,80)){const h=rr(40,74);gouache(P(x,Q,x,Q-h,x+24,Q-h-18,x+60,Q-h,x+64,Q),mix('#b7b2b0','#d8c3a4',R()),{n:5,w:8,l:40})}
  gouache(P(476,Q,476,Q-176,482,Q-182,488,Q-226,494,Q-182,500,Q-176,500,Q),'#c4b9b2',{n:8,w:6,l:30,dir:1.57});
  house(38,86,Q,134,'#a9553c','step');house(124,74,Q,158,'#c78d4d','neck');house(198,92,Q,122,'#8d4638','point');house(290,72,Q,150,'#ddc79b','neck');house(362,88,Q,128,'#a65f41','step');
  house(944,82,Q,132,'#b8703f','neck');house(1026,76,Q,156,'#97503f','step');house(1102,84,Q,118,'#cfa566','point');
  whitehouse(720,Q);
  // Trees along the quay, the wall with its rings and the water.
  for(const[x,s]of[[466,1],[516,.8],[900,.95]]){stroke(P(x,Q,x+2,Q-46*s),'#5b4030',6*s);for(let k=0;k<46;k++){const t=R()*6.28,r=Math.sqrt(R())*34*s,u=x+Math.cos(t)*r,v=Q-66*s+Math.sin(t)*r*.86;stroke([[u-7,v+3],[u,v-3],[u+7,v+2]],mix('#8fa45a','#3f6148',Math.min(1,Math.max(0,.5+(v-Q+66*s)/60+rr(-.25,.25)))),rr(6,11),.9)}}
  gouache(rect(-10,Q-3,CW+20,12),'#e3d2b0',{n:30,w:5,l:80});gouache(rect(-10,Q+8,CW+20,34),'#94755c',{n:80,w:7,l:54,to:['#b08d6c','#775b4e','#a58068']});
  for(let x=30;x<CW;x+=rr(24,34))stroke(P(x,Q+12,x+1,Q+38),'#6d5347',1.6,.5);
  water(Q+42,LOW,'#3f7680','#86a9a2',[[38,460,'#a8634a',70],[544,722,'#fbeed2',190],[722,856,'#a9a2b2',170],[944,1186,'#a86c4c',70]]);
  // People on the quay, a hand's breadth of paint each.
  for(const[x,c,d]of[[575,'#33475e','#b8402f'],[592,'#7a4a3a','#3b2f3a'],[838,'#c9853c','#4a3a44'],[418,'#4c5b46','#33475e'],[1010,'#8c3b3a','#3b2f3a']]){stroke(P(x,Q-2,x,Q-14),d,5,1,.1);stroke(P(x,Q-12,x,Q-25),c,7,1,.1);stroke(P(x,Q-27,x,Q-31),'#e3b48f',5,1,.1)}
  barge(96,684,300,'#4f8c7c');barge(1108,664,236,'#b8402f',-1,'#c08a44');barge(400,744,330,'#d9a63c',1,'#a4553a');
  for(const[x,y,l]of[[96,690,300],[872,668,236],[400,750,330]])for(let k=0;k<26;k++){const u=x+rr(-6,l),v=y+rr(0,18);stroke([[u,v],[u+rr(20,50),v+rr(-1,1)]],R()<.7?'#2f4d57':'#7fa3a0',rr(3,6),.75)}
  gull(330,96,20);gull(388,132,14);gull(1010,170,16);return'Rotterdam'}};

function card(what){if(what=='envelope')return envelope();seed(41);C.fillStyle='#f3ead6';C.fillRect(0,0,CW,CH);const view=rect(EDGE,EDGE,CW-2*EDGE,LOW-EDGE);C.save();trace(C,view);C.closePath();C.clip();G.save();trace(G,view);G.closePath();G.clip();const name=VIEWS[what]();
  // The print has yellowed.
  C.globalCompositeOperation='multiply';C.fillStyle='#fff0d2';C.globalAlpha=.75;C.fillRect(0,0,CW,CH);C.restore();G.restore();C.globalAlpha=1;C.globalCompositeOperation='source-over';
  const c=document.createElement('canvas');c.width=CW;c.height=CH;const g=c.getContext('2d');for(const l of[C,G])g.drawImage(l.canvas,0,0,CW*D,CH*D,0,0,CW,CH);
  if(name){g.fillStyle='#5a4638';g.font='italic 34px Georgia, serif';g.textAlign='center';g.letterSpacing='3px';g.fillText(name,CW/2,LOW+48)}
  // Worn corners and edges.
  for(let k=0;k<900;k++){const t=Math.floor(R()*4),u=R(),d=Math.pow(R(),3)*16,x=t<2?u*CW:t==2?d:CW-d,y=t<2?(t?d:CH-d):u*CH;g.globalAlpha=rr(.05,.2);g.fillStyle=R()<.6?'#b79a6c':'#fffaf0';g.fillRect(x,y,rr(1,7),rr(1,3))}g.globalAlpha=1;return c}

// The envelope of the art school, seen from the address: a stamp with its postmark, a palette in the corner and handwriting nobody has to read.
function envelope(){seed(12);const Q=rect(0,0,CW,CH);gouache(Q,'#f1ead2',{n:260,w:26,l:220,dir:.04,a:.35,to:['#f8f2df','#e6dcbc','#ece2c6']});
  // The flaps show through the paper.
  for(const p of[P(0,0,520,430,CW/2,470,680,430,CW,0),P(0,CH,470,420),P(CW,CH,730,420)])stroke(p,'#cbb591',5,.35,.6);
  const X=958,Y=64,W=170,H=206;gouache(rect(X,Y,W,H),'#fbf4e2',{n:8,w:8,l:40});for(const[a,b,n,x,y]of[[1,0,11,X,Y],[1,0,11,X,Y+H],[0,1,13,X,Y],[0,1,13,X+W,Y]])for(let i=0;i<=n;i++){C.fillStyle='#f1ead2';C.beginPath();C.arc(x+a*i*W/n,y+b*i*H/n,5.4,0,7);C.fill()}
  gouache(rect(X+15,Y+15,W-30,H-30),'#8fb7bd',{n:20,w:10,l:60});gouache([...sample(P(X+15,Y+136,X+60,Y+112,X+110,Y+128,X+W-15,Y+104)),[X+W-15,Y+H-15],[X+15,Y+H-15]],'#6f9160',{n:14,w:9,l:50});
  gouache(P(X+58,Y+140,X+58,Y+104,X+80,Y+86,X+102,Y+104,X+102,Y+140),'#b0503a',{n:6,w:5,l:20});stroke(P(X+52,Y+106,X+80,Y+82,X+108,Y+106),'#4a4452',5,1,.2);
  const ink='#4d5b78';for(const r of[74,60])pen(sample(Array.from({length:25},(_,i)=>[868+Math.cos(i/24*6.283)*r,176+Math.sin(i/24*6.283)*r]),1),{l:0,w:4,a:.6,ink});for(let i=0;i<4;i++)pen(sample(Array.from({length:12},(_,k)=>[940+k*19,128+i*28+Math.sin(k*1.1)*6])),{l:0,w:4,a:.55,ink});for(let i=0;i<3;i++)stroke(P(832,160+i*18,832+rr(48,72),160+i*18),ink,5,.6,.5);
  // The palette of the school with two brushes.
  const z=sample(P(74,120,96,74,160,58,214,86,212,132,176,136,164,164,118,172,82,154),1);gouache(z,'#3f6b86',{n:10,w:7,l:40});for(const[x,y,c]of[[112,96,'#d9a63c'],[146,82,'#b8402f'],[180,94,'#f3e6c8'],[104,132,'#7fa08a']]){C.fillStyle=c;C.beginPath();C.arc(x,y,10,0,7);C.fill()}
  stroke(P(150,190,238,62),'#8b5a34',6,1,.2);stroke(P(180,190,254,82),'#8b5a34',6,1,.2);for(let i=0;i<2;i++)stroke(P(74,216+i*24,250-i*50,216+i*24),'#3f6b86',7,.8,.6);
  // The address.
  const pen_='#2c3f63';for(let r=0;r<4;r++){let x=470+r*14;const y=440+r*92;while(x<[1010,1080,900,1040][r]){const l=rr(60,150),p=[];for(let u=0;u<l;u+=9)p.push([x+u,y+rr(-15,11)*(u%27?.7:1.5)]);line(sample(p),{l:0,w:3.4,a:.9,wob:.3,ink:pen_});x+=l+rr(22,34)}}
  const c=document.createElement('canvas');c.width=CW;c.height=CH;const g=c.getContext('2d');for(const l of[C,G])g.drawImage(l.canvas,0,0,CW*D,CH*D,0,0,CW,CH);return c}

