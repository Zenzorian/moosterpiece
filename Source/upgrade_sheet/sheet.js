// 6. One climbing plant in watercolour on a thick A4 sheet, round cells, no fence.
// grey: a pencil drawing, the paint turns into light shading.
const flat=grey=>{B.save();B.setTransform(1,0,0,1,0,0);B.globalCompositeOperation='multiply';for(const g of[C,G]){if(grey){B.filter='grayscale(1)';B.globalAlpha=g==C?.5:1}B.drawImage(g.canvas,0,0);g.save();g.setTransform(1,0,0,1,0,0);g.clearRect(0,0,W*D,H*D);g.restore()}B.restore()};
const fade=(a,g2=a)=>{for(const[g,k]of[[C,a],[G,g2]]){g.save();g.globalCompositeOperation='destination-out';g.globalAlpha=k;g.fillStyle='#000';g.fillRect(0,0,W,H);g.restore()}};
const SX=34,SY=24,SW=1204,SH=851; // A4, landscape
function sheet(){
  const edge=(d,s)=>{const q=[],n=(x,y,i)=>q.push([x+(N(i*.35+s)-.5)*7+(N(i*1.3+s)-.5)*3,y+(N(i*.35+s+50)-.5)*7+(N(i*1.3+s+9)-.5)*3]);let i=0;for(let x=0;x<SW;x+=7)n(SX+x,SY+d,i++);for(let y=0;y<SH;y+=7)n(SX+SW,SY+y+d,i++);for(let x=SW;x>0;x-=7)n(SX+x,SY+SH+d,i++);for(let y=SH;y>0;y-=7)n(SX,SY+y+d,i++);return q};
  const g=B;g.save();g.shadowColor='rgba(38,24,48,.62)';g.shadowBlur=30*D;g.shadowOffsetX=9*D;g.shadowOffsetY=14*D;g.fillStyle='#b9a988';trace(g,edge(7,3));g.closePath();g.fill();g.shadowColor='transparent';
  for(const[d,c]of[[5,'#d9ccae'],[3,'#c6b793'],[1.5,'#ece2ca']]){g.fillStyle=c;trace(g,edge(d,3+d));g.closePath();g.fill()}
  g.fillStyle='#fbf5ea';trace(g,edge(0,3));g.closePath();g.fill();g.clip();
  // cold-pressed grain: a lit height map
  const w=Math.round(SW*D),h=Math.round(SH*D),t=document.createElement('canvas');t.width=w;t.height=h;const k=t.getContext('2d'),im=k.createImageData(w,h),lat=(s)=>{const m=new Float32Array(65536);for(let i=0;i<65536;i++)m[i]=R();return(x,y)=>{x/=s;y/=s;const a=Math.floor(x),b=Math.floor(y),u=x-a,v=y-b,U=u*u*(3-2*u),V=v*v*(3-2*v),A=(b&255)*256,Z=((b+1)&255)*256,p=a&255,q=(a+1)&255;return(m[A+p]*(1-U)+m[A+q]*U)*(1-V)+(m[Z+p]*(1-U)+m[Z+q]*U)*V}},f1=lat(4*D),f2=lat(1.75*D),ht=new Float32Array(w*h);
  for(let y=0;y<h;y++)for(let x=0;x<w;x++)ht[y*w+x]=f1(x+y*.2,y)*1.1+f2(x,y)*.55;
  for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){const d=(ht[(y-1)*w+x-1]-ht[(y+1)*w+x+1])*34,i=(y*w+x)*4;im.data[i]=d>0?90:255;im.data[i+1]=d>0?66:255;im.data[i+2]=d>0?36:250;im.data[i+3]=Math.min(46,Math.abs(d))}
  k.putImageData(im,0,0);g.drawImage(t,SX,SY,SW,SH);g.restore()}
// Two-colour wash running from base to tip.
function wc(q,c1,c2,o={}){const {k=1,amp=2.5,a=q[0],b=q[Math.floor(q.length/2)]}=o;C.save();C.fillStyle=c1;const dx=rr(-1.5,1.5),dy=rr(-1,2);
  for(let i=0;i<6;i++){const s=R()*999;C.globalAlpha=.12*k*rr(.7,1.3);trace(C,q.map((p,j)=>[p[0]+dx+(N(j*.13+s)-.5)*amp*2,p[1]+dy+(N(j*.13+s+40)-.5)*amp*2]));C.closePath();C.fill()}
  trace(C,q);C.closePath();C.clip();const g=C.createLinearGradient(a[0],a[1],b[0],b[1]);g.addColorStop(0,c1);g.addColorStop(.45,c1+'99');g.addColorStop(1,c2);C.fillStyle=g;C.globalAlpha=.68*k;const[x0,y0,x1,y1]=box(q),m=Math.max(x1-x0,y1-y0);C.fillRect(x0,y0,x1-x0,y1-y0);
  for(let i=0;i<3;i++){const x=rr(x0,x1),y=rr(y0,y1),r=m*rr(.15,.4),z=C.createRadialGradient(x,y,0,x,y,r),c=i%2?c2:c1;z.addColorStop(0,c);z.addColorStop(1,c+'00');C.fillStyle=z;C.globalAlpha=.4*k;C.fillRect(x-r,y-r,2*r,2*r)}
  C.globalAlpha=.45*k;C.strokeStyle=c1;C.lineWidth=2.4;trace(C,q);C.closePath();C.stroke();
  C.globalCompositeOperation='destination-out';const x=x0+(x1-x0)*rr(.3,.6),y=y0+(y1-y0)*rr(.25,.5),r=m*.24,z=C.createRadialGradient(x,y,0,x,y,r);z.addColorStop(0,'rgba(0,0,0,.6)');z.addColorStop(1,'rgba(0,0,0,0)');C.globalAlpha=1;C.fillStyle=z;C.fillRect(x-r,y-r,2*r,2*r);C.restore()}
const GREEN=[['#4f9430','#b7c62e'],['#7fae28','#2f8a5c'],['#2f8458','#8fb82f'],['#93b52a','#e0b93a'],['#2b7a62','#6fae36']];
const pick=a=>a[Math.floor(R()*a.length)];
// Leaf with a bent midrib.
function blade(x,y,ang,l,o={}){const b=o.bend??rr(-.5,.5),wd=l*(o.wd||rr(.17,.23)),sp=[],L=[],Q=[];for(let i=0;i<=14;i++){const u=i/14,t=ang+b*(u-.3)*1.3;const p=i?sp[i-1]:null;sp.push(p?[p[0]+Math.cos(t)*l/14,p[1]+Math.sin(t)*l/14,t]:[x,y,t])}
  sp.forEach(([a,c,t],i)=>{const u=i/14,w=wd*Math.pow(Math.sin(Math.PI*Math.pow(u,.78)),1.15)*(1+.1*Math.sin(u*19));L.push([a+Math.sin(t)*w,c-Math.cos(t)*w]);Q.push([a-Math.sin(t)*w*.9,c+Math.cos(t)*w*.9])});
  const q=L.concat(Q.reverse());cut(q);const c=o.c||pick(GREEN);wc(q,c[0],c[1],{a:sp[0],b:sp[14]});line(L,{w:1.5,a:.75,wob:.5});line(Q,{w:1.8,a:.8,wob:.5});line(sp,{w:1.2,a:.6,wob:.3});
  if(l>26)for(const i of[3,5,7,9])for(const s of[-1,1]){const[a,d,t]=sp[i],w=wd*.72*Math.sin(Math.PI*Math.pow((i+1.5)/14,.78));line([[a,d],[a+Math.cos(t)*w*.7+s*-Math.sin(t)*w,d+Math.sin(t)*w*.7+s*Math.cos(t)*w]],{w:.9,a:.35,wob:.3})}}
function flower(x,y,r,c,n,o={}){const t0=R()*6.28,sq=o.sq||.86;
  for(let i=0;i<n;i++){const t=t0+i/n*6.2832,w=o.w||.62,P=[[0,.0],[.35,-w*.55],[.78,-w*.72],[1,-w*.3],[.93,0],[1,w*.3],[.78,w*.72],[.35,w*.55]].map(([u,v])=>{u*=r*rr(.94,1.06);v*=r;return[x+u*Math.cos(t)-v*Math.sin(t),y+(u*Math.sin(t)+v*Math.cos(t))*sq]}),q=sample(P,1);cut(q);wc(q,c[0],c[1],{a:[x,y],b:P[4],k:o.k||1});line(q,{raw:1,w:1.3,a:.65,wob:.5});for(const v of[-.16,.05,.2])line([[x+Math.cos(t+v)*r*.3,y+Math.sin(t+v)*r*.3*sq],[x+Math.cos(t+v)*r*.72,y+Math.sin(t+v)*r*.72*sq]],{w:.8,a:.3,wob:.3})}
  const z=sample(ell(x,y,r*.22,r*.2,10),1);cut(z);wc(z,c[2]||'#e0a52c','#a8641c',{amp:1,k:1.3});line(z,{raw:1,w:1.1,a:.7,wob:.3});for(let i=0;i<9;i++){const t=i/9*6.28;line([[x+Math.cos(t)*r*.24,y+Math.sin(t)*r*.22],[x+Math.cos(t)*r*.36,y+Math.sin(t)*r*.32]],{w:1,a:.55,wob:.2})}}
function bud(x,y,ang,l,c){const T=p=>p.map(([u,v])=>[x+(u*Math.cos(ang)-v*Math.sin(ang))*l,y+(u*Math.sin(ang)+v*Math.cos(ang))*l]);
  const q=sample(T([[.1,0],[.3,-.3],[.7,-.3],[1.05,-.1],[.92,.02],[1.02,.16],[.68,.3],[.3,.28]]),1);cut(q);wc(q,c[0],c[1],{amp:1});line(q,{raw:1,w:1.2,a:.7,wob:.4});const s=sample(T([[0,0],[.16,-.26],[.52,-.3],[.34,-.04],[.5,.28],[.14,.24]]),1);cut(s);wc(s,'#6c9447','#9bb052',{amp:1});line(s,{raw:1,w:1.1,a:.65,wob:.3})}
function bell(x,y,ang,l,c){const T=p=>p.map(([u,v])=>[x+(u*Math.cos(ang)-v*Math.sin(ang))*l,y+(u*Math.sin(ang)+v*Math.cos(ang))*l]),q=sample(T([[0,0],[.12,-.28],[.6,-.32],[1,-.55],[.9,-.2],[1.1,0],[.9,.2],[1,.55],[.6,.32],[.12,.28]]),1);cut(q);wc(q,c[0],c[1],{amp:1});line(q,{raw:1,w:1.2,a:.7,wob:.4});line(T([[.2,0],[.8,0]]),{w:.9,a:.4})}
function tendril(x,y,ang,r,dir){const q=[[x,y],[x+Math.cos(ang)*r*1.1,y+Math.sin(ang)*r*1.1]],cx=x+Math.cos(ang)*r*2.2+Math.cos(ang+dir*1.57)*r*.4,cy=y+Math.sin(ang)*r*2.2+Math.sin(ang+dir*1.57)*r*.4;for(let i=0;i<=24;i++){const t=ang-dir*1.9+dir*i/24*9,k=r*(1-i/27);q.push([cx+Math.cos(t)*k,cy+Math.sin(t)*k])}C.fillStyle='#7d9a4c';ribbon(C,sample(q),3,.5,.5);line(q,{w:1.6,a:.7,wob:.4})}
// Without its flowers a twig keeps every leaf in its place: they are drawn from the same numbers.
function sprig(x,y,ang,l,B0,bare){const b=rr(-.55,.55),q=[[x,y]],n=6;for(let i=1;i<=n;i++){const t=ang+b*i/n*1.4,p=q[i-1];q.push([p[0]+Math.cos(t)*l/n,p[1]+Math.sin(t)*l/n,t])}q[0][2]=ang;
  C.fillStyle='#86974a';ribbon(C,sample(q),3.4,.5,.5);line(q.map(p=>p.slice(0,2)),{w:1.8,a:.8,wob:.4});
  let s=R()<.5?1:-1;const own=_s;for(const i of[2,3,4,5]){_s=own+i*7919;const p=q[i],t=p[2]+s*rr(.6,1),k=l*rr(.17,.26),e=[p[0]+Math.cos(t)*k*.9,p[1]+Math.sin(t)*k*.9];s=-s;if(i%2==0&&bare)continue;line([[p[0],p[1]],[p[0]+Math.cos(t)*k,p[1]+Math.sin(t)*k]],{w:1.2,a:.65,wob:.3});if(i%2)blade(e[0],e[1],t,l*.24,{wd:.24});else B0.kind=='bell'?bell(e[0],e[1],t+.5*s,rr(10,13),B0.c):bud(e[0],e[1],t,rr(10,13),B0.c)}
  const e=q[n];if(!bare)B0.kind=='bell'?bell(e[0],e[1],e[2]+.4,18,B0.c):flower(e[0],e[1],B0.r,B0.c,B0.n,{w:B0.w})}
function tuft(n){const[x,y,a]=n.tuft,B0=F[n.k],m=n.r>30?1.25:1;if(B0.kind=='bell'){for(const d of[-1,1])blade(x,y,a+d*1.25,19*m,{wd:.25});for(const d of[-.72,.68])bell(x,y,a+d,16*m,B0.c)}else{for(const d of[-.95,.8])blade(x,y,a+d,25*m,{wd:.25});flower(x,y,12.5*m,B0.c,B0.n,{w:B0.w})}}
function stems(list){const L=list.map(q=>{const s=R()*99,l=[],r=[];q.forEach((v,i)=>{const A=q[Math.max(0,i-2)],Z=q[Math.min(q.length-1,i+2)],dx=Z[0]-A[0],dy=Z[1]-A[1],k=Math.hypot(dx,dy)||1,e=v[2]*(.85+.3*N(i*.08+s));l.push([v[0]+dy/k*e,v[1]-dx/k*e]);r.push([v[0]-dy/k*e,v[1]+dx/k*e])});return{q,l,r}});
  for(const o of L){line(o.l,{raw:1,w:1.6,a:.8,wob:.4});line(o.r,{raw:1,w:2.1,a:.9,wob:.4})}
  for(const o of L){G.save();G.globalCompositeOperation='destination-out';G.lineCap='butt';for(let i=1;i<o.q.length;i++){G.lineWidth=Math.max(.1,o.q[i][2]*2-1.6);G.beginPath();G.moveTo(o.q[i-1][0],o.q[i-1][1]);G.lineTo(o.q[i][0],o.q[i][1]);G.stroke()}G.restore()}
  for(const o of L){const n=o.q.length;for(const[c,a,w]of[['#8a4a2a',.62,1],['#a8683a',.5,.85],['#a39a3c',.38,.55]]){C.save();C.strokeStyle=c;C.globalAlpha=a;C.lineCap='butt';const t=mk();t.strokeStyle=c;t.lineCap='round';for(let i=1;i<n;i++){t.lineWidth=o.q[i][2]*2*w;t.beginPath();t.moveTo(o.q[i-1][0],o.q[i-1][1]);t.lineTo(o.q[i][0],o.q[i][1]);t.stroke()}C.setTransform(1,0,0,1,0,0);C.drawImage(t.canvas,0,0);C.restore()}
    G.fillStyle=INK;for(let k=0;k<n*.55;k++){const i=Math.floor(R()*n),m=Math.floor(rr(6,20)),u=Math.pow(R(),.6)*1.7-.8;if(o.q[i][2]<2.6)continue;const run=[];for(let j=i;j<Math.min(n,i+m);j++){const e=u<0?o.l:o.r,c=o.q[j],z=Math.min(.9,Math.abs(u));run.push([c[0]+(e[j][0]-c[0])*z,c[1]+(e[j][1]-c[1])*z])}ribbon(G,run,rr(.8,1.6),rr(.25,.55)*(u>.1?1:.55),.4)}}}
function blot(x,y,r,c,a){const q=[],n=26,s=R()*99;for(let i=0;i<n;i++){const t=i/n*6.283,k=r*(.55+.75*N(i*.36+s));q.push([x+Math.cos(t)*k*1.25,y+Math.sin(t)*k])}const p=sample(q,1);C.save();C.fillStyle=c;for(let i=0;i<7;i++){const z=R()*99;C.globalAlpha=a*.16;trace(C,p.map((v,j)=>[v[0]+(N(j*.05+z)-.5)*r*.35,v[1]+(N(j*.05+z+9)-.5)*r*.35]));C.closePath();C.fill()}
  trace(C,p);C.closePath();C.strokeStyle=c;C.lineWidth=2.5;C.globalAlpha=a*.55;C.stroke();C.clip();for(let i=0;i<4;i++){const u=x+rr(-r,r),v=y+rr(-r,r)*.7,k=r*rr(.3,.7),g=C.createRadialGradient(u,v,0,u,v,k);g.addColorStop(0,c);g.addColorStop(1,c+'00');C.globalAlpha=a*.7;C.fillStyle=g;C.fillRect(u-k,v-k,2*k,2*k)}C.restore();
  C.fillStyle=c;for(let i=0;i<9;i++){const t=R()*6.28,k=r*rr(1.1,1.7);C.globalAlpha=a*rr(.5,1);C.beginPath();C.arc(x+Math.cos(t)*k*1.2,y+Math.sin(t)*k,rr(1,4.5),0,7);C.fill()}C.globalAlpha=1}
// Planks painted with the deck wood texture of the game (art/MooWood.png).
function deck(){const g=B;g.fillStyle='#3a2018';g.fillRect(0,0,W,H);let y=-14,i=0;while(y<H){const h=[118,104,126,110][i%4];g.save();g.beginPath();g.rect(0,y,W,h-5);g.clip();const p=g.createPattern(WOODIMG,'repeat');p.setTransform(new DOMMatrix().translate(-i*317,y-i*151).scale(.86,.86));g.fillStyle=p;g.fillRect(0,y,W,h);g.globalCompositeOperation='multiply';g.fillStyle=['#f0c08c','#dcaa74','#f6cf9a','#d29f6a'][i%4];g.fillRect(0,y,W,h);g.globalCompositeOperation='source-over';g.fillStyle='rgba(255,226,160,.5)';g.fillRect(0,y,W,2.5);g.fillStyle='rgba(50,22,40,.35)';g.fillRect(0,y+h-11,W,6);g.restore();
    for(const x of[1256+i%2*8,1586]){g.fillStyle='rgba(40,22,30,.7)';g.beginPath();g.arc(x,y+h*.5,3.6,0,7);g.fill()}y+=h;i++}
  const v=g.createRadialGradient(W*.7,H*.1,60,W*.6,H*.4,1100);v.addColorStop(0,'rgba(255,224,140,.38)');v.addColorStop(.5,'rgba(255,200,110,.06)');v.addColorStop(1,'rgba(44,26,62,.42)');g.fillStyle=v;g.fillRect(0,0,W,H)}
// A cut or torn piece of thick paper with a slightly crumpled face.
function card(x,y,w,h,rot,col){const g=B,s=R()*99,e=(d,k)=>{const q=[],n=(a,b,i)=>q.push([a+(N(i*.5+s+k)-.5)*5,b+(N(i*.5+s+k+40)-.5)*5+d]);let i=0;for(let a=0;a<w;a+=8)n(x+a,y,i++);for(let b=0;b<h;b+=8)n(x+w,y+b,i++);for(let a=w;a>0;a-=8)n(x+a,y+h,i++);for(let b=h;b>0;b-=8)n(x,y+b,i++);return q};
  g.save();g.translate(x+w/2,y+h/2);g.rotate(rot);g.translate(-x-w/2,-y-h/2);g.shadowColor='rgba(38,24,48,.6)';g.shadowBlur=14*D;g.shadowOffsetX=4*D;g.shadowOffsetY=7*D;g.fillStyle=mix(col,'#3a2030',.38);trace(g,e(4,2));g.closePath();g.fill();g.shadowColor='transparent';g.fillStyle=mix(col,'#ffffff',.35);trace(g,e(1.4,1));g.closePath();g.fill();g.fillStyle=col;trace(g,e(0,0));g.closePath();g.fill();g.clip();
  for(let k=0;k<w*h/260;k++){g.globalAlpha=rr(.03,.1);g.fillStyle=R()<.5?mix(col,'#4a2a30',.5):'#fff';g.fillRect(x+R()*w,y+R()*h,rr(1,6),rr(.6,1.6))}
  for(let k=0;k<3;k++){const a=x+rr(0,w),b=y+rr(0,h),t=rr(0,3.1),l=rr(30,90);for(const[o,c]of[[0,'rgba(60,34,50,.09)'],[1.6,'rgba(255,255,255,.2)']]){g.globalAlpha=1;g.strokeStyle=c;g.lineWidth=1.5;g.beginPath();g.moveTo(a-Math.cos(t)*l,b-Math.sin(t)*l+o);g.quadraticCurveTo(a+rr(-8,8),b+rr(-8,8)+o,a+Math.cos(t)*l,b+Math.sin(t)*l+o);g.stroke()}}g.restore()}
// The plant of the game: key of the skill, x, y, icon, side of the price (d under, u over, l, r). The order of the keys is the number
// of the cell in art/SkillCells.png and the order of SKILLS in scripts/upgrades.gd, the places are repeated in scripts/sheet.gd.
const KEYS=['hand','pull','quick1','quick2','both','steady','rhythm1','rhythm2','rig','pump1','pump2','bay2','bay3','bay4','cloth','water4','water6','basin','dip2','dip1','washer','brush1','brush2','spring','pail','sprint','pail16','pail24','pipes','herd10','step15','step2','sensor','herd15','herd20','milk5','milk8','milk12','warm','music','filter','cool','label','feeder'];
const F={milk:{c:['#d64f63','#f7a59c','#efae2c'],n:5,r:19},wash:{c:['#2f6fc4','#7fb4f0'],kind:'bell'},pail:{c:['#eda01c','#f9d13c','#7a3f1e'],n:9,r:18,w:.4},herd:{c:['#c93a20','#f5803c','#4a2a20'],n:4,r:19,w:.8},cash:{c:['#6a4cb8','#b094ec','#f0b62e'],n:9,r:18,w:.34}};
const nd=(key,i,at,o)=>({key,i,at,r:36,...o}),td=(key,i,at,o)=>nd(key,i,at,{r:28,...o});
// path points: x, y, half-width, cell? The five stems carry the main skills, a side shoot starts in the cell of the skill that it makes better.
const BR=[
  ['milk',[[637,790,12],[606,715,11],[545,605,9.6,nd('hand','one','u')],[492,520,8.4],[425,445,7.4,nd('both','hands','u')],[372,392,6.6],[310,360,6,nd('rig','machine','u')],[245,338,5.2],[190,300,4.8,nd('bay2','stall','l',{n:2})],[142,262,4.3],[106,214,3.9,nd('bay3','stall','d',{n:3})],[142,166,3.4],[206,164,3.2],[268,190,2.9,nd('bay4','stall','d',{n:4})],[322,204,2.2],[352,176,1]]],
  ['milk',[[545,605,4.4],[494,636,3.6],[440,650,2.8,td('pull','hold','l')]]],
  ['milk',[[545,605,4.4],[496,580,3.8],[440,572,3.2,td('quick1','speed','u')],[392,574,2.8],[345,556,2.4,td('quick2','speed','u',{n:2})]]],
  ['milk',[[425,445,4.2],[452,392,3.4],[442,338,2.6,td('steady','hold2','u')]]],
  ['milk',[[425,445,4.2],[474,432,3.7],[514,394,3.2,td('rhythm1','rhythm','d')],[548,356,2.8],[548,306,2.4,td('rhythm2','rhythm','u',{n:2})]]],
  ['milk',[[310,360,4],[270,396,3.5],[225,408,3,td('pump1','boost','d')],[180,414,2.7],[135,440,2.3,td('pump2','boost','d',{n:2})]]],
  ['wash',[[637,792,11],[578,754,9.4],[505,712,8,nd('cloth','rag','u')],[452,722,7],[410,738,6.6],[356,734,6.2],[300,718,5.8,nd('basin','selfwash','u')],[262,694,5],[228,686,4.6],[195,690,4.2,nd('washer','washer','d')]]],
  ['wash',[[505,712,4.4],[516,756,3.8],[505,800,3.2,td('water4','water','d')],[462,814,2.8],[418,800,2.4,td('water6','water','d',{n:2})]]],
  ['wash',[[300,718,4.4],[326,756,3.8],[330,800,3.2,td('dip2','dip2','d')],[286,814,2.8],[240,800,2.4,td('dip1','dip1','d')]]],
  ['wash',[[195,690,3.8],[154,722,3.4],[110,738,3,td('brush1','brush','d')],[78,690,2.7],[84,632,2.4,td('brush2','brush','r',{n:2})],[112,586,2.2],[172,562,2,td('spring','pump','r')]]],
  ['pail',[[637,790,11],[645,722,9.6],[660,640,8.2,nd('pail','pail10','r')],[656,560,7],[642,480,6],[648,390,5.2],[632,300,4.6,nd('pipes','pipes','r')],[608,242,3.4],[622,192,2.3],[656,164,1]]],
  ['pail',[[660,640,4.2],[628,586,3.4],[592,525,2.6,td('sprint','sprint','u')]]],
  ['pail',[[660,640,4.4],[702,596,3.6],[728,535,3,td('pail16','pail16','d')],[748,484,2.7],[725,435,2.3,td('pail24','pail24','u')]]],
  ['cash',[[638,790,11],[700,728,9.4],[775,640,8,nd('milk5','bottle5','r')],[838,614,6.8],[906,574,6.2],[960,500,5.6,nd('music','music','r')],[1010,446,4.8],[1085,400,4.4,nd('filter','filter','r')],[1140,410,3],[1186,376,2],[1196,340,1]]],
  ['cash',[[775,640,4.4],[790,582,3.6],[830,530,3,td('milk8','clover','d')],[846,476,2.7],[815,425,2.3,td('milk12','apples','u')]]],
  ['cash',[[775,640,4.4],[820,672,3.4],[868,656,2.6,td('warm','mitten','r')]]],
  ['cash',[[1085,400,4],[1136,356,3.3],[1150,298,2.9,td('cool','cool','d')],[1118,250,2.6],[1060,245,2.2,td('label','label','d')]]],
  ['herd',[[637,792,11],[706,772,9.4],[775,770,8,nd('herd10','herd','r')],[832,812,7],[896,816,6.3],[965,785,5.6,nd('herd15','herd','d',{t:15})],[1026,756,4.8],[1080,780,4.4],[1130,765,4,nd('herd20','herd','d',{t:20})],[1174,752,2.2],[1198,728,1]]],
  ['herd',[[775,770,4.4],[826,762,3.7],[880,745,3.2,td('step15','step','d')],[940,732,2.9],[1000,704,2.6,td('step2','step','r')],[1032,660,2.3],[1075,630,2,td('sensor','sensor','u')]]],
  // A main skill that nothing grows from, beside the music and not after it: the fork is at the cell of the first yield.
  ['cash',[[775,640,4.6],[820,633,4],[850,624.5,3.6],[870,616.5,3.6],[910,605,3.7],[1000,583,3.6],[1090,552,3.5],[1160,505,3.4,nd('feeder','feeder','d')]]]];
// Titles, written by the game: [x, y, width]
const ROOM=[[400,222,110],[76,852,110],[690,240,80],[880,330,125],[1112,690,95]];
// Every stem, leaf and flower has its place and its own seed, so the four pictures of the plant match line by line.
// Where a sprig with this seed really goes: the same bend as in sprig().
function way(x,y,ang,l,s){const was=_s;_s=s*7919+13;const b=rr(-.55,.55),q=[];_s=was;for(let i=1;i<=6;i++){const t=ang+b*i/6*1.4;x+=Math.cos(t)*l/6;y+=Math.sin(t)*l/6;q.push([x,y])}return q.slice(2)}
function layout(){seed(11);const nodes=[],segs=[],occ=[],grown=[],roots=[];
  for(const[k,p]of BR){const q=sample(p.map(v=>v.slice(0,3)));let a=0,id=0;
    for(const v of p)if(v[3]){const e=q.reduce((m,u,i)=>Math.hypot(u[0]-v[0],u[1]-v[1])<Math.hypot(q[m][0]-v[0],q[m][1]-v[1])?i:m,0);id=KEYS.indexOf(v[3].key)+1;segs.push({q:q.slice(a,e+1),k,id,trim:v[3].r<30});a=e;nodes.push({x:v[0],y:v[1],k,id,...v[3]})}
    if(a<q.length-3)segs.push({q:q.slice(a),k,id});q.forEach((u,i)=>i%3||occ.push([u[0],u[1],u[2]+2,1]))}
  for(const n of nodes){occ.push([n.x,n.y,n.r+19]);if(n.t)occ.push([n.x+n.r+14,n.y+n.r*.7,13]);if(['one','rag','pail10','bottle5'].includes(n.i)||n.key=='herd10')continue;const w=76,x=n.at=='l'?n.x-n.r-17-w:n.at=='r'?n.x+n.r+17:n.x-w/2,y=n.at=='u'?n.y-n.r-28:n.at=='d'?n.y+n.r+23+(n.dy||0):n.y;for(let d=8;d<w;d+=16)occ.push([x+d,y,14])}
  for(const[x,y,w]of ROOM)for(let d=8;d<w;d+=16)occ.push([x+d,y-12,19]);
  for(let d=0;d<360;d+=20)occ.push([80+d,90,34]);for(let d=0;d<170;d+=20)occ.push([1040+d,84,30],[1040+d,128,16]);occ.push([637,790,56]);
  for(const[a,l]of[[2.3,60],[1.95,62],[1.6,54],[1.2,62],[.85,72],[.5,84]]){const p=[[637+Math.cos(a)*20,800+Math.sin(a)*12,5]];for(let i=1;i<=5;i++)p.push([637+Math.cos(a)*l*i/5+rr(-5,5),803+Math.sin(a)*Math.min(l,62)*i/5+rr(-5,5),5*(1-i/5)+.5]);roots.push(sample(p))}
  for(const q of roots)q.forEach((u,i)=>i%4||occ.push([u[0],u[1],6]));
  // Every cell has a flower of its own on the ring, where there is most room for it.
  for(const n of nodes){let best=-1e9;for(let i=0;i<24;i++){const a=i/24*6.283;const x=n.x+Math.cos(a)*(n.r+7),y=n.y+Math.sin(a)*(n.r+7),s=Math.min(30,...occ.filter(o=>o[0]!=n.x||o[1]!=n.y).map(o=>Math.hypot(o[0]-x,o[1]-y)-o[2]))-5*Math.sin(a);if(s>best){best=s;n.tuft=[x,y,a]}}}
  for(const n of nodes)occ.push([n.tuft[0],n.tuft[1],29]);
  const free=(x,y,r,bx,by)=>x-r>SX+14&&x+r<SX+SW-14&&y-r>SY+12&&y+r<SY+SH-12&&!occ.some(o=>(!o[3]||Math.hypot(o[0]-bx,o[1]-by)>20)&&Math.hypot(o[0]-x,o[1]-y)<o[2]+r);
  for(const{q,k,id,trim}of segs){let sd=1,c=0;for(let i=6;i<q.length-3;i+=Math.round(rr(4,6))){const u=q[i-3],v=q[i+2],t=Math.atan2(v[1]-u[1],v[0]-u[0]),[x,y,w]=q[i];c++;sd=-sd;const big=c%3!=0;let ok=0;
    for(let tr=0;tr<60&&!ok;tr++){const l=big?rr(52,74)*(trim?.86:1)*(1-tr*.009):rr(30,46)*(1-tr*.013),s=tr%2?-sd:sd,a=t+s*rr(.5,1.6),X=x+Math.cos(t+s*1.57)*w*.8,Y=y+Math.sin(t+s*1.57)*w*.8,rad=big?18:l*.2,e=Math.floor(R()*1e6),pts=big?way(X,Y,a,l,e):[.4,.6,.8,1].map(f=>[X+Math.cos(a)*l*f,Y+Math.sin(a)*l*f]);
      if(!pts.every((p,j)=>free(p[0],p[1],big?j==3?rad:11:rad,x,y)))continue;ok=1;grown.push({f:i/q.length,w:big?'sprig':R()<.14?'tendril':'blade',a:[X,Y,a],l,s,k,id,seed:e,pts:pts.map((p,j)=>[...p,big?j==3?21:15:l*.24])});for(const p of pts)occ.push([p[0],p[1],big?17:l*.2])}}}
  return{nodes,segs,grown,roots}}
// The whole sheet with every skill in one state: 0 bought, painted and in bloom, the others a pencil drawing without flowers: 1 can be
// bought, 2 not enough coins, 3 closed. The game writes the texts and picks the state for each cell and its stem, see shaders/sheet.gdshader.
// The root, the title line and the legend are always taken from picture 0.
function scene6(st){const{nodes,segs,grown,roots}=layout();
  INK='#452e24';seed(6);deck();sheet();
  B.save();B.beginPath();B.rect(SX,SY,SW,SH);B.clip();
  for(const[x,y,r,c]of[[270,330,150,'#e79aa6'],[250,700,140,'#7fb2d6'],[620,330,130,'#f0cf6a'],[990,350,170,'#b9a3d6'],[1000,720,130,'#ee9a72'],[640,690,120,'#a5c27a'],[440,520,110,'#a5c27a'],[820,540,90,'#8fc4bb'],[800,150,80,'#f0cf6a'],[1150,560,70,'#a5c27a'],[430,200,80,'#8fc4bb']])blot(x,y,r,c,.085);flat();B.restore();
  seed(21);stems(segs.map(s=>s.q));
  for(const e of grown){seed(e.seed);const[x,y,a]=e.a;e.w=='sprig'?sprig(x,y,a,e.l,F[e.k],st):e.w=='tendril'?tendril(x,y,a,9,e.s):blade(x,y,a,e.l,{})}
  seed(31);stems(roots);
  for(const n of nodes)cut(sample(ell(n.x,n.y,n.r,n.r,16),1),-2.5);cut(sample(ell(637,790,46,46,18),1),-3);if(st==3)fade(.5);flat(st);
  // icons live on their own layer so that only they get the waxy pencil grain
  for(const n of nodes){const{x,y,r}=n;seed(500+n.id);if(st==0)pfill(sample(ell(x,y,r-3,r-3,16),1),F[n.k].c[1],-.95,3,2.6,.42);seed(600+n.id);
    pic(n.i,x,y,r*(n.i=='step'?.66:.72),n)}
  seed(700);{const q=sample(ell(637,790,42,42,18),1);pfill(q,'#f6d58a',-.95,3,2.8,.55);pic('herd',637,790,33)}
  seed(701);wax(.5);if(st==3)fade(.4);flat(st);
  const ring=(x,y,r,s,c)=>{C.save();C.beginPath();C.arc(x,y,r-1,0,7);if(s==0){C.strokeStyle=c;C.globalAlpha=.85;C.lineWidth=5.5*r/35;C.stroke()}if(s==1){C.strokeStyle='#f0a818';for(const[w,a]of[[10,.28],[6,.95]]){C.globalAlpha=a;C.lineWidth=w*r/35;C.stroke()}}C.restore();line(sample(ell(x,y,r,r,16),1),{raw:1,c:1,w:[2.4,2.4,1.6,1.9][s],a:[.85,.85,.8,.8][s],dash:s==3,wob:.6})};
  for(const n of nodes){seed(800+n.id);ring(n.x,n.y,n.r,st,F[n.k].c[0])}
  if(!st)for(const n of nodes){seed(900+n.id);tuft(n)}
  seed(702);{const q=sample(ell(637,790,45,45,18),1);C.save();C.strokeStyle='#8a4a2a';C.globalAlpha=.8;C.lineWidth=6;C.beginPath();C.arc(637,790,44,0,7);C.stroke();C.restore();line(q,{raw:1,c:1,w:2.6,a:.9})}
  line([[76,126],[230,115],[410,119]],{w:2,a:.55});flat(st>1);
  // things on the table: cards of the same thick paper
  card(1262,52,314,330,.012,'#fbf5e8');tape(1419,52,-.05);
  card(1262,424,314,236,-.01,'#fbf5e8');for(let s=0;s<4;s++){const x=1302,y=468+s*50;if(s==0)pfill(sample(ell(x,y,15,15,14),1),'#f7a59c',-.95,3,2.6,.7);ring(x,y,15,s,'#d64f63')}
  [['#c4412a',716,.04,196],['#efae2c',756,-.035,176],['#1f7f83',800,.02,206],['#6fae3a',842,-.015,160]].forEach(([c,y,a,l],i)=>crayon(1300+i*7,y,a,l,c));
  seed(703);window.POST=grading}
// Red: which cell a pixel belongs to, the number of the nearest one, 0 for the root and the table. Green: when a bought skill gets there,
// the paint runs up the stem, fills the cell and the twigs, last the flowers open from the middle. A point: x, y, radius, cell, when at its middle, when at its edge.
function cells(){const{nodes,segs,grown,roots}=layout(),P=[[637,790,48,0,0,0]];for(const q of roots)q.forEach((u,i)=>i%3||P.push([u[0],u[1],7,0,0,0]));for(const s of segs)s.q.forEach((u,i)=>i%2||P.push([u[0],u[1],u[2],s.id,.4*i/s.q.length,.4*i/s.q.length]));for(const e of grown)e.pts.forEach((p,j)=>{const t=.1+.35*e.f+.08*j;P.push([...p,e.id,...e.w=='sprig'&&j==3?[t+.05,1]:[t,t+.05]])});for(const n of nodes)P.push([n.x,n.y,n.r+5,n.id,.35,.6],[n.tuft[0],n.tuft[1],n.r>30?26:21,n.id,.5,.9]);
  const c=document.createElement('canvas');c.width=W;c.height=H;const g=c.getContext('2d'),im=g.createImageData(W,H),Z=20;
  for(let by=0;by<H;by+=Z)for(let bx=0;bx<W;bx+=Z){const d=P.map(p=>Math.hypot(p[0]-bx-Z/2,p[1]-by-Z/2)-p[2]),m=Math.min(...d)+Z*1.5,near=P.filter((p,i)=>d[i]<m);
    for(let y=by;y<by+Z;y++)for(let x=bx;x<bx+Z;x++){let b=1e9,o;for(const p of near){const k=Math.hypot(p[0]-x-.5,p[1]-y-.5)-p[2];if(k<b){b=k;o=p}}const i=(y*W+x)*4;im.data[i]=x<SX+SW+20?o[3]:0;im.data[i+1]=255*(o[4]+(o[5]-o[4])*Math.min(1,b/o[2]+1));im.data[i+3]=255}}
  g.putImageData(im,0,0);return c}
// A coin on nothing, 60 units wide.
function money(){INK='#452e24';seed(5);coin(30,30,25);const c=document.createElement('canvas');c.width=c.height=60*D;const g=c.getContext('2d');g.drawImage(C.canvas,0,0);g.drawImage(G.canvas,0,0);return c}

// Icon sheet, large.
function scene7(){INK='#452e24';deck();const sw=1530,X0=35;B.save();card(X0,22,sw,856,0,'#fbf5ea');B.restore();
  ICONS.forEach(([n,t],i)=>{const c=i<18?i%6:i-18,row=i<18?Math.floor(i/6):3,x=X0+132+c*253+(i<18?0:126),y=112+row*212;pic(n,x,y,72,{n:2});text(t,x,y+108,28,{al:'center',halo:0})});wax(.42);flat();window.POST=grading}

