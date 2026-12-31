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

const VIEWS={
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

