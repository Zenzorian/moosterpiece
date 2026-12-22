// Pencil, watercolour and paper on three canvas layers.
const W=1600,H=900,D=2;
let _s=7;const seed=n=>_s=n*7919+13;
const R=()=>{_s=_s+0x6D2B79F5|0;let t=Math.imul(_s^_s>>>15,1|_s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
const rr=(a,b)=>a+(b-a)*R();
const h1=n=>{n=Math.sin(n*127.1+11.7)*43758.5453;return n-Math.floor(n)};
const N=t=>{const i=Math.floor(t),f=t-i,u=f*f*(3-2*f);return h1(i)*(1-u)+h1(i+1)*u};
const mk=()=>{const c=document.createElement('canvas');c.width=W*D;c.height=H*D;const g=c.getContext('2d');g.scale(D,D);g.lineJoin='round';g.lineCap='round';return g};
const B=mk(),C=mk(),G=mk();
let INK='#2c2926';const LEAF='#7fa548',RED='#c5452f',BARK='#a9713f',MILK='#e8dcc0',BLUE='#4f8cc4',GOLD='#e3a72c',TIN='#8fa9b8',SKIN='#e3a377',WOOD='#c08a4a',LINEN='#d9c79c';
function sample(p,closed,straight){
  const o=[],n=p.length,m=closed?n:n-1,at=i=>closed?p[(i+n)%n]:p[Math.max(0,Math.min(n-1,i))];
  for(let i=0;i<m;i++){const a=at(i-1),b=at(i),c=at(i+1),d=at(i+2),k=Math.max(2,Math.ceil(Math.hypot(c[0]-b[0],c[1]-b[1])/4));
    for(let j=0;j<k;j++){const t=j/k,r=[];for(let q=0;q<b.length;q++)r[q]=straight?b[q]+(c[q]-b[q])*t:.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t*t*t);o.push(r)}}
  o.push(at(m).slice());return o}
function trace(g,q){g.beginPath();q.forEach((p,i)=>i?g.lineTo(p[0],p[1]):g.moveTo(p[0],p[1]))}
function ribbon(g,q,w,a,wob=1){
  const n=q.length;if(n<2)return;const s=R()*999,l=[],r=[];let d=0;
  for(let i=0;i<n;i++){const A=q[Math.max(0,i-1)],Z=q[Math.min(n-1,i+1)],dx=Z[0]-A[0],dy=Z[1]-A[1],k=Math.hypot(dx,dy)||1,x=-dy/k,y=dx/k;
    if(i)d+=Math.hypot(q[i][0]-q[i-1][0],q[i][1]-q[i-1][1]);const t=i/(n-1);
    const ww=w*.5*Math.min(1,.3+6*Math.min(t,1-t))*(.55+.9*N(d*.03+s)),o=((N(d*.014+s+50)-.5)*2.6+(N(d*.06+s+90)-.5)*.9)*wob;
    l.push([q[i][0]+x*(o+ww),q[i][1]+y*(o+ww)]);r.push([q[i][0]+x*(o-ww),q[i][1]+y*(o-ww)])}
  g.globalAlpha=a;trace(g,l.concat(r.reverse()));g.closePath();g.fill();g.globalAlpha=1}
function line(p,o={}){ // o: w a c(losed) l(straight) dash raw
  const {w=2,a=.8,wob=1}=o;let q=o.raw?p:sample(p,o.c,o.l);G.fillStyle=o.ink||INK;
  if(o.dash){let run=[q[0]],on=1,d=0,m=rr(9,15);for(let i=1;i<q.length;i++){let[ax,ay]=q[i-1];const[bx,by]=q[i];let L=Math.hypot(bx-ax,by-ay);while(d+L>=m){const t=(m-d)/L;ax+=(bx-ax)*t;ay+=(by-ay)*t;L=Math.hypot(bx-ax,by-ay);if(on){run.push([ax,ay]);if(run.length<3)run.splice(1,0,[(run[0][0]+ax)/2,(run[0][1]+ay)/2]);ribbon(G,run,w,a,.4)}on=!on;run=[[ax,ay]];d=0;m=on?rr(9,15):rr(5,7)}d+=L;if(on)run.push([bx,by])}if(on&&run.length>2)ribbon(G,run,w,a,.4);return q}
  if(o.c)q=q.concat(q.slice(1,Math.min(6,q.length)));
  ribbon(G,q,w,a*.8,wob);const i=Math.floor(q.length*rr(0,.25)),j=Math.ceil(q.length*rr(.7,1));ribbon(G,q.slice(i,j),w*.6,a*.5,wob*1.5);return q}
const inside=(q,x,y)=>{let c=false;for(let i=0,j=q.length-1;i<q.length;j=i++){const a=q[i],b=q[j];if(a[1]>y!==b[1]>y&&x<(b[0]-a[0])*(y-a[1])/(b[1]-a[1])+a[0])c=!c}return c};
const box=q=>{let a=1e9,b=1e9,c=-1e9,d=-1e9;for(const p of q){a=Math.min(a,p[0]);b=Math.min(b,p[1]);c=Math.max(c,p[0]);d=Math.max(d,p[1])}return[a,b,c,d]};
// Parallel strokes inside q. side: only the crescent not covered by q shifted by [-side,-side].
function hatch(q,o={}){const {ang=-.9,gap=6,w=1.4,a=.45,side}=o,[x0,y0,x1,y1]=box(q),cx=(x0+x1)/2,cy=(y0+y1)/2,r=Math.hypot(x1-x0,y1-y0)/2+4,c=Math.cos(ang),s=Math.sin(ang);G.fillStyle=INK;
  for(let v=-r;v<r;v+=gap*rr(.7,1.3)){let run=[];const end=()=>{if(run.length>2)ribbon(G,run,w,a*rr(.7,1.1),.7);run=[]};
    for(let u=-r;u<r;u+=3){const x=cx+c*u-s*v,y=cy+s*u+c*v;if(inside(q,x,y)&&!(side&&inside(q,x+side,y+side)))run.push([x,y]);else end()}end()}}
function cut(q,inset=0){for(const g of[G,C]){g.globalCompositeOperation='destination-out';trace(g,q);g.closePath();g.fillStyle='#000';g.fill();if(inset<0){g.lineWidth=-inset*2;g.strokeStyle='#000';g.stroke()}g.globalCompositeOperation='source-over'}}
function wash(q,col,o={}){const {a=.085,n=12,amp=5}=o;C.save();
  const dx=rr(-2,2),dy=rr(0,3);C.fillStyle=col;
  for(let k=0;k<n;k++){const s=R()*999;C.globalAlpha=a*rr(.7,1.3);trace(C,q.map((p,i)=>[p[0]+dx+(N(i*.13+s)-.5)*amp*2,p[1]+dy+(N(i*.13+s+40)-.5)*amp*2]));C.closePath();C.fill()}
  trace(C,q);C.closePath();C.clip();const[x0,y0,x1,y1]=box(q),m=Math.max(x1-x0,y1-y0);
  for(let k=0;k<5;k++){const x=rr(x0,x1),y=rr(y0,y1),r=m*rr(.15,.4),g=C.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,col);g.addColorStop(.8,col+'66');g.addColorStop(1,col+'00');C.fillStyle=g;C.globalAlpha=.22;C.fillRect(x-r,y-r,2*r,2*r)}
  C.globalAlpha=.4;C.strokeStyle=col;C.lineWidth=3.5;trace(C,q);C.closePath();C.stroke();
  C.globalCompositeOperation='destination-out';{const x=x0+(x1-x0)*.32,y=y0+(y1-y0)*.28,r=m*.28,g=C.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,'rgba(0,0,0,.55)');g.addColorStop(1,'rgba(0,0,0,0)');C.fillStyle=g;C.globalAlpha=1;C.fillRect(x-r,y-r,2*r,2*r)}
  C.restore();C.globalAlpha=1}
// One shape in a state: 0 bought (watercolour), 1 can buy (bold, hatched), 2 too dear (thin contour), 3 locked (dashes).
function shape(p,st,o={}){const q=sample(p,!o.open,o.l);
  if(o.open){line(q,{raw:1,w:[1.8,2.4,1.4,1.5][st]*(o.k||1),a:[.8,.95,.66,.62][st],dash:st==3});return q}
  if(!o.keep)cut(q);if(st==0&&o.f)wash(q,o.f,o);if(st==1&&o.f!==null)hatch(q,{gap:o.gap||5.5,side:o.side??Math.max(5,(box(q)[2]-box(q)[0])*.28),a:.5});
  line(q,{raw:1,w:[1.9,2.7,1.5,1.6][st]*(o.k||1),a:[.85,.98,.7,.66][st],dash:st==3});return q}
function text(s,x,y,z,o={}){const {al='left',f='Neucha',a=.92,halo=7,rot=0,wt=400,lh=1.02,ink=INK}=o;
  for(const g of[C,G]){g.save();g.translate(x,y);g.rotate(rot);g.font=`${wt} ${z}px ${f}, cursive`;g.textAlign=al;g.textBaseline='alphabetic'}
  s.split('\n').forEach((t,i)=>{const v=i*z*lh;if(halo)for(const g of[C,G]){g.globalCompositeOperation='destination-out';g.lineWidth=halo;g.globalAlpha=.9;g.strokeText(t,0,v)}
    G.globalCompositeOperation='source-over';G.fillStyle=ink;G.globalAlpha=a;G.fillText(t,0,v)});
  C.restore();G.restore()}
const tw=(s,z,f='Neucha',wt=400)=>{G.font=`${wt} ${z}px ${f}, cursive`;return G.measureText(s).width};
const ell=(x,y,a,b=a,n=14,r=0)=>Array.from({length:n},(_,i)=>{const t=i/n*6.2832,u=Math.cos(t)*a,v=Math.sin(t)*b;return[x+u*Math.cos(r)-v*Math.sin(r),y+u*Math.sin(r)+v*Math.cos(r)]});
function washAll(ps,col){if(!ps.length)return;const t=mk(),fill=(g,j)=>{g.beginPath();for(const q of ps){const s=R()*99;q.forEach((p,i)=>{const x=p[0]+(N(i*.1+s)-.5)*j,y=p[1]+(N(i*.1+s+9)-.5)*j;i?g.lineTo(x,y):g.moveTo(x,y)});g.closePath()}g.fill()};
  t.fillStyle=col;for(let k=0;k<9;k++){t.globalAlpha=.075;fill(t,6)}t.globalCompositeOperation='source-atop';for(let k=0;k<70;k++){const q=ps[Math.floor(R()*ps.length)],p=q[Math.floor(R()*q.length)],r=rr(20,80),g=t.createRadialGradient(p[0],p[1],0,p[0],p[1],r),c=['#7a4a24','#d9a860','#a9713f','#8a6a3c'][k%4];g.addColorStop(0,c);g.addColorStop(1,c+'00');t.globalAlpha=.16;t.fillStyle=g;t.fillRect(p[0]-r,p[1]-r,2*r,2*r)}
  C.save();C.setTransform(1,0,0,1,0,0);C.drawImage(t.canvas,0,0);C.restore()}
// Tapered limb from [x,y,r] points; tree() joins several without inner lines.
function limbPoly(p){const q=sample(p),s=R()*99,l=[],r=[];q.forEach((v,i)=>{const A=q[Math.max(0,i-1)],Z=q[Math.min(q.length-1,i+1)],dx=Z[0]-A[0],dy=Z[1]-A[1],k=Math.hypot(dx,dy)||1,e=v[2]*(.86+.28*N(i*.09+s));l.push([v[0]+dy/k*e,v[1]-dx/k*e]);r.push([v[0]-dy/k*e,v[1]+dx/k*e])});return{q,l,r,poly:l.concat(r.slice().reverse())}}
function tree(list){ // each: {p:[[x,y,r]..], st}
  const L=list.map(o=>({...limbPoly(o.p),st:o.st??1}));
  const wt=[2.6,2.4,1.5,1.5],al=[.9,.85,.55,.6];
  for(const o of L)for(const e of[o.l,o.r])line(e,{raw:1,w:wt[o.st],a:al[o.st],dash:o.st==3});
  for(const o of L){for(const g of[G]){g.globalCompositeOperation='destination-out';const m=o.q.map((v,i)=>i);const sh=(e)=>e.map((p,i)=>{const c=o.q[i],k=Math.max(0,1-1.9/Math.max(2,c[2]));return[c[0]+(p[0]-c[0])*k,c[1]+(p[1]-c[1])*k]});trace(g,sh(o.l).concat(sh(o.r).reverse()));g.closePath();g.fillStyle='#000';g.fill();g.globalCompositeOperation='source-over'}}
  washAll(L.filter(o=>o.st==0).map(o=>o.poly),BARK);
  for(const o of L){if(o.st>1)continue;const n=o.q.length;G.fillStyle=INK;
    const at=(i,u)=>{const e=u<0?o.l:o.r,c=o.q[i],k=Math.abs(u);return[c[0]+(e[i][0]-c[0])*k,c[1]+(e[i][1]-c[1])*k]};
    const cnt=Math.round(n*Math.min(34,Math.max(...o.q.map(v=>v[2])))/26);
    for(let k=0;k<cnt;k++){const u=Math.pow(R(),.6)*1.75-.85,i=Math.floor(R()*n),m=Math.floor(rr(4,18));if(o.q[i][2]<3.5)continue;const run=[];for(let j=i;j<Math.min(n,i+m);j++)run.push(at(j,Math.min(.95,u+(N(j*.3+k*9)-.5)*.16)));ribbon(G,run,rr(.9,2.1),rr(.25,.6)*(u>.2?1:.6),.8)}
    for(let i=2;i<n;i+=1){if(o.q[i][2]<6||R()<.35)continue;ribbon(G,[at(i,.98),at(i,rr(.35,.7)),at(i,rr(.1,.45))],1.2,.34,.4)}}
  return L}
// Loose scribbled foliage: broken bumpy edge, little bumps inside, slanted tone.
function crown(x,y,a,b,o={}){const {al=.34,st=1}=o,s=R()*99,q=[],n=Math.round((a+b)/11);
  for(let i=0;i<n;i++){const t=i/n*6.2832,k=.88+.24*N(i*.7+s);q.push([x+Math.cos(t)*a*k,y+Math.sin(t)*b*k])}
  const big=sample(q,1);if(st==0)wash(big,o.f||LEAF,{a:.034,amp:12});
  for(let i=0;i<n;i++){if(R()<.2)continue;const p=q[i],e=q[(i+1)%n],mx=(p[0]+e[0])/2,my=(p[1]+e[1])/2,d=Math.hypot(mx-x,my-y)||1,k=rr(10,17),ux=(mx-x)/d*k,uy=(my-y)/d*k,f=t=>[p[0]+(e[0]-p[0])*t,p[1]+(e[1]-p[1])*t],u=f(.12),v=f(.88);line([p,[u[0]+ux*.7,u[1]+uy*.7],[mx+ux,my+uy],[v[0]+ux*.7,v[1]+uy*.7],e],{w:1.8,a:al*rr(.8,1.5)})}
  for(let i=0;i<n*1.2;i++){const t=R()*6.28,k=Math.sqrt(R())*.85,u=x+Math.cos(t)*a*k,v=y+Math.sin(t)*b*k,z=rr(4,8);line([[u-z*1.3,v],[u-z*1.1,v-z*.8],[u-z*.4,v-z],[u,v-z*.1],[u+z*.2,v-z*.9],[u+z*.9,v-z],[u+z*1.2,v]],{w:1.3,a:al*.8})}
  hatch(big,{gap:9,w:1.2,a:al*.55,side:Math.min(a,b)*.5})}
const leafPts=(x,y,ang,l,wd=.36)=>[[0,0],[.18,-.7],[.5,-1],[.8,-.62],[1,0],[.8,.55],[.5,.95],[.18,.7]].map(([u,v])=>{u*=l;v*=l*wd;return[x+u*Math.cos(ang)-v*Math.sin(ang),y+u*Math.sin(ang)+v*Math.cos(ang)]});
function leaf(x,y,ang,l,st,o={}){const c=Math.cos(ang),s=Math.sin(ang);if(st==3&&!o.full){l*=.5}
  shape(leafPts(x,y,ang,l,o.wd),st,{f:o.f||LEAF,side:l*.13,k:.9});const P=(u,v)=>[x+(u*c-v*s)*l,y+(u*s+v*c)*l];
  if(st<3){line([P(-.05,0),P(.4,.03),P(.93,0)],{w:1.4,a:.6});if(l>40&&!o.plain)for(const u of[.25,.45,.65])for(const v of[-1,1])line([P(u,0),P(u+.12,v*.2*(1-u*.5))],{w:1,a:.4})}
  return P(.5,0)}
function apple(x,y,r,st){if(st==3)r*=.62;
  const q=[[0,-.72],[.38,-.92],[.86,-.62],[.98,-.05],[.76,.6],[.34,.95],[0,.84],[-.34,.95],[-.76,.6],[-.98,-.05],[-.86,-.62],[-.38,-.92]].map(([u,v])=>[x+u*r,y+v*r]);
  shape(q,st,{f:RED,side:r*.42,gap:5});line([[x,y-r*.72],[x+r*.05,y-r*1.05],[x+r*.16,y-r*1.32]],{w:st==3?1.3:2.6,a:st>1?.5:.9});
  if(st<3){line([[x-r*.3,y-r*.66],[x,y-r*.5],[x+r*.3,y-r*.66]],{w:1.4,a:.6});leaf(x+r*.12,y-r*1.1,-.5,r*.62,st,{plain:1})}}
function circled(x,y,a,b=a){for(let k=0;k<2;k++){const s=rr(-.6,.2),q=[];for(let i=0;i<=30;i++){const t=s-1.6+i/30*6.9;q.push([x+Math.cos(t)*(a+k*4+i*.12),y+Math.sin(t)*(b+k*3-i*.1)])}line(q,{raw:1,w:3,a:.8,ink:'#a83323'})}}
function ticks(x,y,r,n=9,a0=0,a1=6.28,l=11){for(let i=0;i<n;i++){const t=a0+(a1-a0)*i/n,c=Math.cos(t),s=Math.sin(t);line([[x+c*r,y+s*r],[x+c*(r+l),y+s*(r+l)]],{w:2.2,a:.8,wob:.3})}}
function arrow(p,o={}){const q=line(p,{w:2.2,a:.75,...o}),e=q[q.length-1],b=q[Math.max(0,q.length-5)],t=Math.atan2(e[1]-b[1],e[0]-b[0]);for(const d of[2.6,-2.6])line([e,[e[0]+Math.cos(t+d)*14,e[1]+Math.sin(t+d)*14]],{w:2.2,a:.75,wob:.3,ink:o.ink})}
function coin(x,y,r=13){const q=sample(ell(x,y,r,r),1);cut(q);wash(q,GOLD,{a:.1,amp:2});line(q,{raw:1,w:2,a:.9});line(ell(x,y,r*.62),{c:1,w:1.1,a:.6})}
function price(n,x,y,z=26,o={}){const s=String(n).replace(/(\d)(?=(\d{3})$)/,'$1 '),w=tw(s,z),k=z*.36,tot=w+k*2+6;let X=x;if(o.al=='center')X=x-tot/2;if(o.al=='right')X=x-tot;text(s,X+k*2+6,y,z,o.t||{});coin(X+k,y-z*.32,k);return tot}

// --- Little drawings, unit box about -50..50.
function icon(name,x,y,s,st,o={}){const k=s/50,rot=o.rot||0,fl=o.flip?-1:1,c=Math.cos(rot),n=Math.sin(rot),T=p=>p.map(([u,v])=>{u*=k*fl;v*=k;return[x+u*c-v*n,y+u*n+v*c]});
  const P=(p,f,q={})=>shape(T(p),st,{f,k:Math.max(.62,Math.min(1.1,k*1.15)),amp:3*k+1,side:9*k,...q}),L=(p,q={})=>P(p,null,{open:1,...q}),E=(a,b,r1,r2,f,q)=>P(ell(a,b,r1,r2),f,q);
  const cap=(x1,y1,x2,y2,r)=>{const t=Math.atan2(y2-y1,x2-x1),q=[];for(let i=0;i<=5;i++){const e=t+1.57+i/5*3.14;q.push([x1+Math.cos(e)*r,y1+Math.sin(e)*r])}for(let i=0;i<=5;i++){const e=t-1.57+i/5*3.14;q.push([x2+Math.cos(e)*r,y2+Math.sin(e)*r])}return q};
  const hand=(dx,dy,z,m=1)=>{const M=p=>p.map(([a,b])=>[dx+a*z*m,dy+b*z]);P(M(cap(-15,-8,-35,13,6)),SKIN);for(const[a,b]of[[14,30],[-14,33],[5,40],[-5,41]])P(M(cap(a,2,a*1.12,b,5.6)),SKIN,{side:3*k});P(M([[-17,-26],[17,-26],[21,-6],[19,9],[6,13],[-8,12],[-20,8],[-21,-6]]),SKIN);P(M([[-20,-52],[20,-52],[19,-22],[-19,-22]]),BLUE,{l:1});L(M([[-19,-29],[0,-27],[19,-29]]))};
  const pail=(dx,dy,z,f=TIN,inn=MILK)=>{const M=p=>p.map(([a,b])=>[dx+a*z,dy+b*z]);L(M([[-30,-18],[-24,-44],[0,-56],[24,-44],[30,-18]]));P(M([[-31,-18],[31,-18],[24,38],[12,43],[-12,43],[-24,38]]),f,{l:1});P(M(ell(0,-18,31,9)),inn);L(M([[-28,4],[0,12],[28,4]]));L(M([[-25,26],[0,33],[25,26]]))};
  const drop=(a,b,r)=>P([[a,b-r*1.7],[a+r*.8,b],[a,b+r*.9],[a-r*.8,b]],BLUE);
  const cloth=(dx,dy,z)=>{const M=p=>p.map(([a,b])=>[dx+a*z,dy+b*z]),B1=[[-36,-26],[-12,-30],[12,-25],[36,-29],[37,0],[35,27],[22,33],[8,27],[-8,34],[-22,28],[-36,32],[-38,4]],st0=(b,h)=>{const q=[[-37,b],[-18,b+3],[0,b-1],[18,b+3],[36,b]];if(st==0)wash(sample(T(M(q.concat(q.slice().reverse().map(([u,v])=>[u,v+h])))),1,1),RED,{amp:.6});else{L(M(q));L(M(q.map(([u,v])=>[u,v+h])))}};
    P(M(B1),LINEN,{l:1});st0(-19,5);st0(13,6);L(M([[-14,-28],[-11,-4],[-15,18]]));L(M([[14,-24],[11,0],[16,24]]));for(let a=-34;a<36;a+=7)L(M([[a,31],[a-1,39]]),{l:1})};
  const cups=(dx,dy,z)=>{const M=p=>p.map(([a,b])=>[dx+a*z,dy+b*z]);for(const a of[-24,-9,9,24]){L(M([[a*.5,30],[a*.9,20],[a,8]]));P(M([[a-6,-26],[a+6,-26],[a+5,10],[a-5,10]]),TIN,{l:1,side:4*k})}P(M(ell(0,33,17,10)),'#5d6f7a')};
  ({
  hand(){hand(0,4,1)},
  hands(){hand(-23,-4,.74);hand(23,8,.74,-1)},
  hold(){hand(-6,2,.86);L([[24,-10],[36,-2],[36,14],[24,22]]);L([[24,22],[31,14]]);L([[24,22],[34,25]])},
  speed(){hand(6,4,.84);for(const b of[-20,-2,16])L([[-50,b],[-32,b-1]])},
  cloth(){cloth(0,0,1.15)},
  dip(){pail(0,8,.9,TIN,BLUE);drop(-12,-42,6);drop(8,-50,5)},
  selfwash(){cloth(-4,-14,.8);P([[-40,16],[40,16],[32,44],[-32,44]],TIN,{l:1});L([[-40,16],[-20,11],[0,16],[20,11],[40,16]]);for(const[a,b,r]of[[-30,4,5],[34,-2,6],[42,-16,4],[22,6,4]])E(a,b,r,r,BLUE);},
  washer(){P([[-44,46],[-44,-44],[-34,-44],[-34,46]],WOOD,{l:1});P([[-36,-40],[14,-40],[14,-31],[-36,-31]],TIN,{l:1});E(12,-6,24,24,GOLD,{side:14*k});for(let i=0;i<14;i++){const t=i/14*6.28;L([[12+Math.cos(t)*24,-6+Math.sin(t)*24],[12+Math.cos(t+.15)*32,-6+Math.sin(t+.15)*32]])}E(12,-6,7,7,TIN);drop(-10,38,5);drop(12,44,5);drop(34,38,5)},
  pump(){P([[-9,-34],[9,-34],[11,44],[-11,44]],'#4d7f6a',{l:1});P([[-14,-44],[14,-44],[10,-32],[-10,-32]],'#4d7f6a',{l:1});L([[8,-40],[30,-44],[42,-22]]);L([[-9,-16],[-28,-16],[-32,-4]]);L([[-9,-8],[-22,-8],[-24,-2]]);drop(-28,14,6);P([[-46,28],[-14,28],[-18,46],[-42,46]],TIN,{l:1})},
  machine(){P([[-4,-4],[36,-4],[40,40],[34,46],[-2,46],[-8,40]],TIN);P([[4,-18],[28,-18],[34,-4],[-2,-4]],TIN,{l:1});E(16,-20,14,5,TIN);L([[16,-24],[10,-46],[-16,-46],[-28,-30]]);for(const a of[-42,-30,-18])P([[a-4,-22],[a+4,-22],[a+3.4,8],[a-3.4,8]],TIN,{l:1,side:3*k});L([[-42,-22],[-30,-32],[-18,-22]]);L([[-6,14],[16,19],[38,14]])},
  cups(){cups(0,0,1.2);L([[0,-40+90],[4,56]])},
  stall(){P([[-46,-40],[46,-40],[46,-30],[-46,-30]],WOOD,{l:1});for(const a of[-42,32])P([[a,-31],[a+10,-31],[a+10,46],[a,46]],WOOD,{l:1});for(const b of[10,28])P([[-32,b],[32,b],[32,b+8],[-32,b+8]],WOOD,{l:1});cups(0,-10,.62);E(0,-46,6,6,GOLD)},
  pail(){pail(0,4,1)},
  pipes(){P([[-48,-34],[4,-34],[18,-28],[24,-14],[24,30],[8,30],[8,-12],[2,-18],[-48,-18]],TIN);for(const q of[[[-26,-39],[-18,-39],[-18,-13],[-26,-13]],[[3,4],[29,4],[29,12],[3,12]]])P(q,'#5d6f7a',{l:1});E(-22,-50,11,4,RED);L([[-22,-47],[-22,-39]]);drop(16,42,5)},
  bottle(){P([[-8,-48],[8,-48],[9,-28],[20,-12],[20,40],[14,46],[-14,46],[-20,40],[-20,-12],[-9,-28]],'#dfe8ea',{side:9*k});P([[-20,o.lv??4],[0,(o.lv??4)+3],[20,o.lv??4],[20,40],[14,46],[-14,46],[-20,40]],MILK);P([[-10,-54],[10,-54],[10,-46],[-10,-46]],RED,{l:1})},
  cow(){for(const a of[-26,-15,17,28])P([[a-4,8],[a+4,8],[a+3.4,40],[a-3.4,40]],'#ede2cf',{l:1});L([[36,-14],[46,-2],[44,18]]);P([[-32,-16],[-10,-22],[20,-20],[36,-15],[38,6],[24,16],[0,15],[-24,15],[-36,4]],'#ede2cf');P([[-6,-21],[16,-20],[18,-6],[4,2],[-8,-8]],'#9c4127');P([[28,-17],[37,-14],[38,2],[28,4]],'#9c4127');P([[-32,-26],[-46,-24],[-56,-8],[-52,2],[-42,0],[-30,-8]],'#9c4127');P([[-34,-25],[-24,-32],[-22,-24]],'#9c4127');E(-52,-3,6,6,SKIN);E(-41,-15,1.6,1.8,INK);E(14,18,8,5,SKIN)},
  bell(){P([[-14,-26],[14,-26],[24,26],[-24,26]],GOLD,{l:1});P([[-8,-40],[8,-40],[8,-26],[-8,-26]],'#9c4127',{l:1});E(0,30,7,7,'#5d6f7a');for(const m of[-1,1])L([[m*32,-14],[m*39,2],[m*36,18]])},
  mitten(){P([[-18,-14],[-14,-44],[6,-48],[18,-34],[19,-6],[17,16],[-17,16]],RED);P([[17,-4],[30,-22],[38,-16],[32,4],[17,14]],RED);P([[-21,15],[21,15],[22,32],[-22,32]],LINEN,{l:1});for(const a of[-12,-4,4,12])L([[a,18],[a,29]]);for(const a of[-34,-26])L([[a,-10],[a-5,-20],[a+3,-30],[a-2,-40]])},
  step(){this.cow();for(const b of[-22,-8,6])L([[50,b],[66,b-1]])},
  filter(){P([[-34,-28],[34,-28],[8,8],[8,30],[-8,30],[-8,8]],TIN,{l:1});E(0,-28,34,9,LINEN);L([[-20,-30],[-8,-26]]);L([[4,-33],[18,-26]]);drop(0,44,5)},
  cool(){P([[-22,-14],[22,-14],[27,40],[20,46],[-20,46],[-27,40]],TIN);P([[-13,-32],[13,-32],[22,-14],[-22,-14]],TIN,{l:1});E(0,-34,15,5,TIN);for(let i=0;i<3;i++){const t=i*1.047+.52;L([[-Math.cos(t)*15,17-Math.sin(t)*15],[Math.cos(t)*15,17+Math.sin(t)*15]])}},
  label(){this.bottle();P([[-24,6],[24,6],[24,34],[-24,34]],GOLD,{l:1});P([[-8,14],[4,12],[10,20],[2,28],[-9,24]],'#9c4127')},
  music(){P([[-30,18],[26,18],[30,42],[-34,42]],WOOD,{l:1});L([[-2,18],[-4,4],[6,-4]]);P([[2,2],[8,-10],[4,-34],[18,-46],[40,-38],[46,-16],[34,-2],[16,2]],GOLD);L([[8,-4],[22,-20],[36,-32]]);for(const[a,b]of[[-34,-20],[-18,-36]]){E(a,b,5,4,INK);L([[a+5,b],[a+5,b-18],[a+13,b-14]])}},
  }[name])()}

// --- Table, sheets, props on the base layer.
function table(sd){seed(sd);const g=B;g.save();g.fillStyle='#8d5c2e';g.fillRect(0,0,W,H);g.translate(W/2,H/2);g.rotate(-.035);g.translate(-W/2,-H/2);
  const pal=['#b98142','#8f5d2d','#d3a059','#6f4521','#e2b874','#a36c36','#c79150'],ph=150;
  for(let y=-80,i=0;y<H+80;y+=ph,i++){g.save();g.beginPath();g.rect(-60,y,W+120,ph-4);g.clip();g.fillStyle=pal[i%3];g.fillRect(-60,y,W+120,ph);
    for(let k=0;k<330;k++){const x=rr(-160,W),v=y+rr(0,ph),l=rr(90,420);g.globalAlpha=rr(.1,.34);g.strokeStyle=pal[Math.floor(R()*7)];g.lineWidth=rr(2,11);g.beginPath();g.moveTo(x,v);g.bezierCurveTo(x+l*.3,v+rr(-6,6),x+l*.7,v+rr(-6,6),x+l,v+rr(-5,5));g.stroke()}
    g.globalAlpha=.5;g.fillStyle='#e9c78a';g.fillRect(-60,y,W+120,2.5);g.restore();g.globalAlpha=1;g.fillStyle='#3a2312';g.fillRect(-60,y+ph-5,W+120,6)}
  g.restore();const v=g.createRadialGradient(W*.42,H*.35,200,W/2,H/2,1050);v.addColorStop(0,'rgba(255,225,160,.22)');v.addColorStop(.55,'rgba(80,40,10,0)');v.addColorStop(1,'rgba(45,20,5,.5)');g.fillStyle=v;g.fillRect(0,0,W,H)}
function paper(x,y,w,h,o={}){const g=B;g.save();if(o.rot){g.translate(x+w/2,y+h/2);g.rotate(o.rot);g.translate(-x-w/2,-y-h/2)}
  if(!o.flat){g.shadowColor='rgba(40,18,4,.55)';g.shadowBlur=(o.sh||26)*D;g.shadowOffsetX=8*D;g.shadowOffsetY=12*D}
  g.fillStyle=o.c||'#f7f1e3';g.fillRect(x,y,w,h);g.shadowColor='transparent';
  g.beginPath();g.rect(x,y,w,h);g.clip();for(let k=0;k<w*h/900;k++){g.globalAlpha=rr(.03,.1);g.fillStyle=R()<.5?'#c9b68c':'#fff';g.fillRect(x+R()*w,y+R()*h,rr(1,4),rr(.6,1.6))}g.globalAlpha=1;
  if(o.fold){const[a,b,c,d]=o.fold=='l'?[x,y,x+110,y]:o.fold=='r'?[x+w,y,x+w-110,y]:o.fold=='t'?[x,y,x,y+70]:[x,y+h,x,y+h-70],q=g.createLinearGradient(a,b,c,d);q.addColorStop(0,'rgba(95,65,30,.42)');q.addColorStop(.25,'rgba(120,85,40,.16)');q.addColorStop(1,'rgba(120,85,40,0)');g.fillStyle=q;g.fillRect(x,y,w,h)}
  g.restore()}
function stack(x,y,w,h){paper(x-14,y-12,w+28,h+26,{c:'#3f6f9e'});for(let i=4;i>0;i--)paper(x-i*2.2,y+i*2,w+i*4.4,h,{c:i%2?'#e6dcc4':'#f3ebd8',flat:1})}
function spread(x,y,w,h){stack(x,y,w,h);paper(x,y,w/2,h,{fold:'r',flat:1});paper(x+w/2,y,w/2,h,{fold:'l',flat:1});B.fillStyle='rgba(60,35,12,.5)';B.fillRect(x+w/2-1,y,2,h)}
function rings(x1,y1,x2,y2,n){const g=B,v=Math.abs(x2-x1)>Math.abs(y2-y1);for(let i=0;i<n;i++){const x=x1+(x2-x1)*(i+.5)/n,y=y1+(y2-y1)*(i+.5)/n;
  for(const d of[-15,15]){g.fillStyle='#4a3420';g.beginPath();g.arc(v?x:x+d,v?y+d:y,4.6,0,7);g.fill()}
  for(const[c,l,o]of[['rgba(50,30,10,.35)',6,3],['#4b4f55',5.5,0],['#b9c2c9',2.2,-1]]){g.strokeStyle=c;g.lineWidth=l;g.beginPath();v?g.ellipse(x+o,y+o,6,17,0,1.7,7.7):g.ellipse(x+o,y+o,17,6,0,.2,6.1);g.stroke()}}}
function crayon(x,y,ang,l,col='#d9a521'){const g=B;g.save();g.translate(x,y);g.rotate(ang);g.shadowColor='rgba(30,12,2,.6)';g.shadowBlur=10*D;g.shadowOffsetY=8*D;g.fillStyle=col;g.fillRect(0,-9,l,18);g.shadowColor='transparent';g.fillStyle='rgba(255,255,255,.35)';g.fillRect(0,-6,l,4);g.fillStyle='rgba(60,20,0,.3)';g.fillRect(0,3,l,6);
  g.fillStyle='#e7c594';g.beginPath();g.moveTo(l,-9);g.lineTo(l+30,-1.5);g.lineTo(l+30,1.5);g.lineTo(l,9);g.fill();g.fillStyle='#2f2b28';g.beginPath();g.moveTo(l+22,-3.6);g.lineTo(l+36,0);g.lineTo(l+22,3.6);g.fill();g.fillStyle='#b9c2c9';g.fillRect(-14,-9,16,18);g.fillStyle='#d3786d';g.fillRect(-30,-8.5,17,17);g.restore()}
function brush(x,y,ang,l){const g=B;g.save();g.translate(x,y);g.rotate(ang);g.shadowColor='rgba(30,12,2,.6)';g.shadowBlur=9*D;g.shadowOffsetY=8*D;g.fillStyle='#7b2f1d';g.beginPath();g.moveTo(0,-2.5);g.quadraticCurveTo(l*.7,-9,l,-6);g.lineTo(l,6);g.quadraticCurveTo(l*.7,9,0,2.5);g.fill();g.shadowColor='transparent';g.fillStyle='#c9ced2';g.fillRect(l,-7,30,14);g.fillStyle='#4c3322';g.beginPath();g.moveTo(l+30,-7);g.quadraticCurveTo(l+52,-9,l+74,0);g.quadraticCurveTo(l+52,9,l+30,7);g.fill();g.fillStyle=LEAF;g.beginPath();g.moveTo(l+55,-5);g.lineTo(l+74,0);g.lineTo(l+55,5);g.fill();g.restore()}
function tape(x,y,ang,l=84){const g=B;g.save();g.translate(x,y);g.rotate(ang);g.fillStyle='rgba(222,196,120,.82)';g.fillRect(-l/2,-14,l,28);g.fillStyle='rgba(255,255,255,.25)';g.fillRect(-l/2,-10,l,7);g.restore()}
function button(s,x,y,w,on=1){const q=sample([[x,y],[x+w,y],[x+w,y+48],[x,y+48]],1,1);cut(q);if(on)wash(q,GOLD,{a:.07,amp:3});line(q,{raw:1,w:on?2.8:1.5,a:on?.95:.55,dash:0});text(s,x+w/2,y+34,29,{al:'center',halo:0})}
function finish(){ // paper tooth eats into graphite and paint
  const t=document.createElement('canvas');t.width=t.height=512;const g=t.getContext('2d'),d=g.createImageData(512,512);for(let i=0;i<d.data.length;i+=4){const v=R();d.data[i+3]=v>.55?(v-.55)*330:0}g.putImageData(d,0,0);
  for(const[c,a]of[[G,.62],[C,.4]]){c.save();c.setTransform(1,0,0,1,0,0);c.globalCompositeOperation='destination-out';c.globalAlpha=a;c.fillStyle=c.createPattern(t,'repeat');c.fillRect(0,0,W*D,H*D);c.restore()}
  B.save();B.setTransform(1,0,0,1,0,0);B.globalCompositeOperation='multiply';B.drawImage(C.canvas,0,0);B.drawImage(G.canvas,0,0);B.restore();document.body.append(B.canvas)}

function ground(y,x0,x1,o={}){for(let x=x0;x<x1;x+=rr(9,26)){const k=Math.floor(rr(2,5));for(let i=0;i<k;i++)line([[x+i*4,y+rr(-2,4)],[x+i*5+rr(-4,4),y-rr(8,20)]],{w:1.5,a:o.a||.45,wob:.4})}for(let k=0;k<4;k++){const a=rr(x0,x0+(x1-x0)*.4),b=rr(x0+(x1-x0)*.6,x1);line([[a,y+rr(0,6)],[(a+b)/2,y+rr(0,8)],[b,y+rr(0,6)]],{w:1.4,a:.35})}}
function note(x,y,w,h,o={}){cut([[x-4,y-4],[x+w+4,y-4],[x+w+4,y+h+4],[x-4,y+h+4]]);paper(x,y,w,h,{c:'#fff8dc',rot:o.rot??.01,sh:12});if(o.tape!==0)tape(x+w/2,y,-.05)}

// Levels of one node: a row of small dots, each in its own state.
function pips(x,y,sts,al='left'){const g=17,X=al=='center'?x-(sts.length-1)*g/2:x;sts.forEach((st,i)=>shape(ell(X+i*g,y,5.5,5.5,10),st,{f:RED,side:3,gap:3,k:.75,amp:1}))}
