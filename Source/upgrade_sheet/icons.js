// Coloured-pencil icons, unit box about -50..50, drawn on C only: layered hatching, coloured contour, no black.
const hex=c=>[1,3,5].map(i=>parseInt(c.slice(i,i+2),16)),mix=(a,b,t)=>{const A=hex(a),Z=hex(b);return'#'+A.map((v,i)=>Math.round(v+(Z[i]-v)*t).toString(16).padStart(2,'0')).join('')};
const PC={red:'#c4412a',cow:'#a04a2a',tan:'#d98c4a',skin:'#eba47c',denim:'#4f8cc6',teal:'#1f7f83',tin:'#9db4c4',wood:'#b9753a',gold:'#efae2c',pink:'#ea9790',milk:'#f2d99a',green:'#6fae3a',water:'#4fa3dc',dark:'#5a3a30',white:'white'};
function pfill(q,col,ang,gap,w,a,test){const[x0,y0,x1,y1]=box(q),cx=(x0+x1)/2,cy=(y0+y1)/2,r=Math.hypot(x1-x0,y1-y0)/2+3,c=Math.cos(ang),s=Math.sin(ang);C.fillStyle=col;
  for(let v=-r;v<r;v+=gap*rr(.75,1.25)){let run=[];const j=rr(-.05,.05),end=()=>{if(run.length>2)ribbon(C,run,w*rr(.8,1.2),a*rr(.75,1.1),.35);run=[]};for(let u=-r;u<r;u+=1.6){const x=cx+c*u-(s+j)*v,y=cy+s*u+c*v+j*u;if(inside(q,x,y)&&(!test||test(x,y)))run.push([x,y]);else end()}end()}}
function pencil(q,col,z,o={}){const [x0,y0,x1,y1]=box(q),m=Math.min(x1-x0,y1-y0),g=Math.max(1.35,Math.min(3,z*.05)),an=o.ang??-.95,sd=Math.max(2,m*.24);
  const white=col=='white',c=white?'#fdf6e4':col,sh=white?'#8fa3bb':mix(c,'#3a2038',.42),ed=white?'#7d5a48':mix(c,'#3b1c14',.52);
  C.save();C.globalAlpha=white?.25:.34;C.fillStyle=white?'#fff3d2':mix(c,'#ffffff',.25);trace(C,q);C.closePath();C.fill();C.restore();C.globalAlpha=1;
  if(!white){pfill(q,mix(c,'#ffffff',.18),an,g*1.15,g*1.5,.6);pfill(q,c,an+.22,g*1.35,g*1.05,.78,(x,y)=>Math.hypot(x-(x0+(x1-x0)*.3),y-(y0+(y1-y0)*.25))>m*.2)}
  pfill(q,sh,an-.55,g*(white?1.9:1.35),g*.9,white?.5:.72,(x,y)=>!inside(q,x+sd,y+sd*.8));
  C.fillStyle=ed;const e=q.concat(q.slice(1,6)),w=Math.max(1.3,Math.min(3.4,z*.058));ribbon(C,e,w,.92,.5);ribbon(C,e,w*.6,.6,1)}
function pic(name,x,y,s,o={}){const k=s/50,T=p=>p.map(([u,v])=>[x+u*k,y+v*k]);
  const P=(p,c,q={})=>{const Q=sample(T(p),1,q.l);cut(Q);pencil(Q,PC[c]||c,s,q)},E=(a,b,r1,r2,c)=>P(ell(a,b,r1,r2),c);
  const L=(p,c,w=3,q={})=>{C.fillStyle=PC[c]||c;const Q=sample(T(p),0,q.l);ribbon(C,Q,w*k,.92,.4);ribbon(C,Q,w*k*.6,.6,.9)};
  const W=(p,w)=>{C.save();C.globalCompositeOperation='destination-out';C.lineWidth=w*k;C.globalAlpha=.92;C.strokeStyle='#000';C.lineCap='butt';trace(C,sample(T(p),0,1));C.stroke();C.restore()};
  const M=(dx,dy,z,m=1)=>p=>p.map(([a,b])=>[dx+a*z*m,dy+b*z]);
  const cap=(x1,y1,x2,y2,r)=>{const t=Math.atan2(y2-y1,x2-x1),q=[];for(let i=0;i<=5;i++){const e=t+1.57+i/5*3.14;q.push([x1+Math.cos(e)*r,y1+Math.sin(e)*r])}for(let i=0;i<=5;i++){const e=t-1.57+i/5*3.14;q.push([x2+Math.cos(e)*r,y2+Math.sin(e)*r])}return q};
  const drop=(a,b,r,c='water')=>P([[a,b-r*1.8],[a+r*.75,b-r*.3],[a+r*.7,b+r*.6],[a,b+r],[a-r*.7,b+r*.6],[a-r*.75,b-r*.3]],c);
  const bolt=(dx,dy,z)=>P(M(dx,dy,z)([[4,-26],[-14,3],[-2,3],[-8,26],[15,-6],[3,-6],[12,-26]]),'gold',{l:1});
  // The second stage of an improvement has two.
  const bolts=(x,y,z)=>{if(o.n!=2)return bolt(x,y,z);bolt(x-7,y-7,z*.82);bolt(x+10,y+9,z*.82)};
  const hand=(dx,dy,z,m=1)=>{const H=M(dx,dy,z,m);P(H(cap(-14,-6,-34,14,6.4)),'skin');for(const[a,b]of[[14,31],[-13,34],[5,41],[-4.5,42]])P(H(cap(a,2,a*1.14,b,5.9)),'skin');P(H([[-15,-24],[15,-24],[20,-6],[19,10],[6,15],[-8,14],[-19,9],[-20,-6]]),'skin');L(H([[-15,9],[0,13],[16,8]]),'#a8583a',1.8);P(H([[-19,-54],[19,-54],[20,-26],[-20,-26]]),'denim',{l:1});P(H([[-23,-32],[23,-32],[23,-21],[-23,-21]]),'denim',{l:1})};
  const pail=(dx,dy,z,c,inn)=>{const H=M(dx,dy,z);L(H([[-31,-16],[-25,-42],[0,-54],[25,-42],[31,-16]]),c=='teal'?'dark':'#5f7484',3);P(H([[-7,-57],[7,-57],[7,-49],[-7,-49]]),'wood',{l:1});P(H([[-32,-16],[32,-16],[25,40],[12,45],[-12,45],[-25,40]]),c,{l:1});P(H(ell(0,-16,32,9)),c);P(H(ell(0,-15,26,6)),inn);const b=mix(PC[c],'#2a1712',.45);L(H([[-29,5],[0,13],[29,5]]),b,2.4);L(H([[-26,28],[0,35],[26,28]]),b,2.4)};
  const towel=(dx,dy,z)=>{const H=M(dx,dy,z);P(H([[-24,-24],[0,-28],[24,-23],[25,6],[23,24],[8,20],[-8,26],[-24,21],[-26,0]]),'white');for(const b of[-12,-6,8])L(H([[-25,b],[-8,b+3],[8,b-1],[25,b+2]]),'red',2.6);for(let a=-21;a<24;a+=7)L(H([[a,24],[a-1,31]]),'#8a6a55',1.6,{l:1})};
  const cups=(dx,dy,z)=>{const H=M(dx,dy,z);for(const a of[-24,-8,8,24]){L(H([[a,8],[a*.8,22],[a*.4,30]]),'dark',2.6);P(H([[a-6.5,-26],[a+6.5,-26],[a+5,10],[a-5,10]]),'tin',{l:1})}P(H(ell(0,33,17,10)),'teal')};
  const bottle=(lv,z=1,dy=0)=>{const H=M(0,dy,z);P(H([[-8,-46],[8,-46],[9,-28],[20,-12],[20,40],[14,46],[-14,46],[-20,40],[-20,-12],[-9,-28]]),'white');P(H([[-18.5,lv],[0,lv+2],[18.5,lv],[18.5,39],[13,44],[-13,44],[-18.5,39]]),'milk');P(H([[-11,-55],[11,-55],[11,-45],[-11,-45]]),'red',{l:1});L(H([[13,-8],[14,10]]),'#8fb6d0',2)};
  const can=(dx,dy,z)=>{const H=M(dx,dy,z);L(H([[-24,-4],[-34,2],[-32,14]]),'#5f7484',3.4);L(H([[24,-4],[34,2],[32,14]]),'#5f7484',3.4);P(H([[-23,-14],[23,-14],[28,38],[21,46],[-21,46],[-28,38]]),'tin');P(H([[-13,-34],[13,-34],[23,-14],[-23,-14]]),'tin',{l:1});P(H(ell(0,-37,17,7)),'tin')};
  const head=(dx,dy,z)=>{const H=M(dx,dy,z),mir=p=>p.map(([a,b])=>[-a,b]);for(const f of[p=>p,mir]){P(H(f([[-15,-27],[-27,-34],[-29,-47],[-20,-41],[-9,-33]])),'milk');P(H(f([[-21,-18],[-38,-26],[-49,-17],[-42,-6],[-24,-6]])),'cow')}
    P(H([[-20,-29],[0,-34],[20,-29],[25,-8],[18,16],[-18,16],[-25,-8]]),'cow');P(H([[-7,-32],[7,-32],[8,-6],[14,14],[-14,14],[-8,-6]]),'white');P(H([[-20,12],[0,7],[20,12],[24,25],[12,37],[-12,37],[-24,25]]),'pink');for(const a of[-9,9])P(H(ell(a,22,3.4,2.6)),'dark');for(const a of[-15,15])P(H(ell(a,-7,3.4,4.4)),'dark');P(H([[-8,-34],[0,-41],[9,-33],[4,-22],[-3,-24]]),'cow')};
  const cow=(dx,dy,z)=>{const H=M(dx,dy,z),leg=(p,h)=>{P(H(p),'white');P(H(h),'dark',{l:1})};L(H([[38,-10],[49,-2],[47,16]]),'cow',3.4);
    leg([[14,12],[23,12],[20,28],[17,38],[10,38],[13,26]],[[10,38],[17,38],[17,45],[8,45]]);leg([[-15,12],[-6,12],[-6,27],[-2,38],[-9,38],[-13,27]],[[-9,38],[-2,38],[0,45],[-9,45]]);
    leg([[24,12],[36,10],[36,26],[43,37],[37,40],[27,28]],[[37,40],[43,36],[49,42],[41,46]]);leg([[-27,10],[-17,11],[-24,27],[-29,38],[-36,38],[-32,25]],[[-36,38],[-29,38],[-30,45],[-40,45]]);E(12,18,9,6,'pink');
    P(H([[-32,-14],[-8,-20],[22,-18],[37,-13],[41,4],[34,15],[8,14],[-10,17],[-27,13],[-35,0]]),'white');P(H([[-4,-20],[20,-18],[22,-4],[8,4],[-6,-4]]),'cow');P(H([[30,-16],[38,-12],[40,3],[31,5],[27,-5]]),'cow');
    P(H([[-22,-18],[-38,-30],[-46,-16],[-36,4],[-26,8]]),'cow');P(H([[-40,-31],[-43,-44],[-35,-39],[-33,-31]]),'milk');P(H([[-36,-32],[-48,-31],[-60,-16],[-58,-6],[-47,-6],[-36,-15]]),'cow');P(H([[-52,-19],[-62,-15],[-64,-6],[-55,-3],[-49,-9]]),'pink');P(H([[-34,-29],[-24,-34],[-24,-26],[-32,-22]]),'cow');P(H(ell(-46,-21,2,2.4)),'dark');P(H([[-30,-22],[-23,-18],[-28,7],[-36,2]]),'denim',{l:1});P(H(ell(-34,8,4.5,5)),'gold')};
  ({
  one(){hand(0,4,1)},
  boost(){L([[-20,-30],[-20,-44],[6,-44]],'dark',4);cups(-14,2,1.05);bolts(32,-6,.95)},
  brush(){for(let i=0;i<18;i++){const t=i/18*6.28;L([[-10+Math.cos(t)*21,6+Math.sin(t)*21],[-10+Math.cos(t+.14)*38,6+Math.sin(t+.14)*38]],i%2?'red':'gold',4.6)}E(-10,6,22,22,'gold');E(-10,6,8,8,'dark');bolts(34,-14,.95)},
  rag(){pail(0,8,.88,'teal','water');towel(-16,2,.62);drop(14,-44,6);drop(28,-36,6);drop(41,-26,6)},
  pail10(){pail(0,9,.66,'tin','milk')},bottle5(){bottle(20,.84,3)},
  hold(){hand(-10,4,.9);L([[32,-26],[32,18]],'red',4,{l:1});L([[22,8],[32,20],[42,8]],'red',4,{l:1});L([[18,14],[46,-22]],'dark',4.6,{l:1})},
  hands(){hand(-23,-5,.76);hand(23,9,.76,-1)},
  hold2(){hand(-23,-9,.74);hand(23,-5,.74,-1);drop(-24,42,7,'milk');drop(1,47,7,'milk');drop(25,44,7,'milk')},
  speed(){hand(-10,4,.9);bolts(32,-6,.95)},
  rhythm(){hand(-24,-1,.68);hand(24,9,.68,-1);bolts(0,-26,.8)},
  dip2(){pail(0,8,.88,'teal','water');towel(-16,2,.62);drop(24,-38,7);drop(39,-26,7)},
  dip1(){pail(0,8,.88,'teal','water');towel(-16,2,.62);drop(32,-32,8.5)},
  selfwash(){towel(0,-14,1.05);P([[-42,14],[42,14],[34,44],[-34,44]],'teal',{l:1});P([[-46,9],[46,9],[46,18],[-46,18]],'teal',{l:1});for(const[a,b,r]of[[-30,4,7],[-16,-1,5],[30,3,8],[16,2,5],[40,-12,5],[-41,-11,4]])E(a,b,r,r,'#a9d8ee')},
  washer(){P([[-46,46],[-46,-46],[-35,-46],[-35,46]],'teal',{l:1});P([[-37,-42],[16,-42],[16,-32],[-37,-32]],'teal',{l:1});L([[10,-32],[11,-10]],'dark',4,{l:1});for(let i=0;i<18;i++){const t=i/18*6.28;L([[11+Math.cos(t)*18,-2+Math.sin(t)*18],[11+Math.cos(t+.14)*33,-2+Math.sin(t+.14)*33]],i%2?'red':'gold',4.2)}E(11,-2,19,19,'gold');E(11,-2,7,7,'dark');drop(-14,41,6);drop(10,47,6);drop(34,42,6)},
  pump(){L([[6,-38],[30,-46],[43,-24]],'dark',5);P([[-10,-34],[10,-34],[12,40],[-12,40]],'teal',{l:1});P([[-15,-46],[15,-46],[11,-33],[-11,-33]],'teal',{l:1});P([[-9,-20],[-30,-20],[-37,-6],[-28,-4],[-24,-11],[-9,-10]],'teal');drop(-32,14,7);P([[-48,26],[-12,26],[-16,45],[-44,45]],'tin',{l:1});P([[-18,40],[20,40],[22,47],[-20,47]],'wood',{l:1})},
  machine(){can(16,4,.86);L([[16,-30],[10,-47],[-14,-47],[-28,-30]],'dark',4);for(const a of[-42,-29,-16]){L([[-28,-31],[a,-18]],'dark',3);P([[a-5.5,-20],[a+5.5,-20],[a+4,14],[a-4,14]],'tin',{l:1})}},
  stall(){const n=o.n||2;P([[-42,-46],[42,-46],[42,6],[-42,6]],'teal',{l:1});W([[-36,-40],[36,-40],[36,0],[-36,0],[-36,-40]],3);for(let i=0;i<n;i++){const a=(i-(n-1)/2)*13;W([[a,-33],[a,-7]],6.5)}W([[-(n*6.5+3),-33],[n*6.5+3,-33]],3.6);W([[-(n*6.5+3),-7],[n*6.5+3,-7]],3.6);cups(0,25,.68)},
  water(){if(o.n==2)pail(0,5,1.02,'teal','water');else pail(0,8,.8,'teal','water');drop(-38,-34,6);drop(38,-36,8)},
  sprint(){P([[-13,-34],[14,-34],[14,-10],[34,0],[45,12],[44,24],[-17,24],[-18,0]],'cow');P([[-19,21],[46,21],[45,31],[-18,31]],'dark',{l:1});P([[-17,-44],[18,-44],[18,-32],[-17,-32]],'tan',{l:1});for(const a of[-20,-11,-2])L([[15,a+6],[26,a+2]],'milk',2.6,{l:1});for(const[a,b,c]of[[-52,-29,-22],[-58,-30,-4],[-52,-29,14]])L([[a,c],[b,c]],'gold',4,{l:1})},
  pail16(){pail(0,8,.82,'tin','milk')},pail24(){pail(0,5,1.02,'tin','milk')},
  pipes(){P([[-50,-30],[4,-30],[20,-24],[27,-10],[27,18],[8,18],[8,-6],[1,-12],[-50,-12]],'tin');P([[-32,-35],[-23,-35],[-23,-7],[-32,-7]],'teal',{l:1});P([[2,12],[33,12],[33,21],[2,21]],'teal',{l:1});L([[-4,-30],[-4,-43]],'dark',5,{l:1});P([[-23,-51],[15,-51],[15,-41],[-23,-41]],'red');drop(17,42,8,'milk')},
  bottle8(){bottle(8,.92,2)},bottle12(){bottle(-14,1.02)},
  herd(){head(0,4,1)},
  step(){cow(4,0,.92);for(const b of[-16,-4])L([[45,b],[56,b-1]],'gold',4)},
  sensor(){P([[-5,2],[5,2],[6,46],[-6,46]],'dark',{l:1});P([[-15,-30],[15,-30],[12,2],[-12,2]],'green');P([[-20,-40],[20,-40],[16,-29],[-16,-29]],'dark',{l:1});P([[-16,42],[16,42],[18,49],[-18,49]],'wood',{l:1});for(const m of[-1,1]){L([[m*23,-25],[m*28,-13],[m*23,-1]],'gold',4);L([[m*34,-32],[m*41,-13],[m*34,6]],'gold',4)}},
  mitten(){P([[16,-4],[29,-24],[39,-18],[33,6],[17,17]],'red');P([[-19,-14],[-15,-42],[4,-48],[18,-34],[20,-6],[18,18],[-18,18]],'red');for(const b of[-22,-12])L([[-16,b],[-8,b-4],[0,b],[8,b-4],[17,b]],'#f8d9a0',2.6,{l:1});P([[-22,16],[22,16],[23,36],[-23,36]],'white',{l:1});for(const a of[-13,-4,5,14])L([[a,19],[a,33]],'#b99a80',2,{l:1});for(const a of[-40,-31])L([[a,-4],[a-6,-15],[a+3,-26],[a-3,-37]],'tan',3)},
  music(){P([[-34,18],[26,18],[30,42],[-38,42]],'wood',{l:1});P([[-40,40],[32,40],[34,47],[-42,47]],'cow',{l:1});L([[-8,18],[-10,6],[4,-2]],'dark',5);P([[0,2],[8,-8],[6,-30],[20,-48],[44,-38],[48,-14],[34,2],[14,6]],'gold');P(ell(30,-24,13,17,14,.5),'tan');for(const[a,b]of[[-36,-14],[-16,-32]]){E(a,b,6,4.6,'denim');L([[a+5,b],[a+5,b-19],[a+15,b-15]],'denim',3.4)}},
  filter(){P([[-9,8],[9,8],[7,32],[-7,32]],'tin',{l:1});P([[-38,-26],[38,-26],[10,10],[-10,10]],'tin',{l:1});E(0,-28,38,10,'white');L([[-24,-29],[-8,-25],[10,-31],[25,-27]],'red',2.6);drop(0,47,7,'milk')},
  cool(){can(0,2,1.04);for(let i=0;i<3;i++){const t=i*1.047+.52,c=Math.cos(t),n=Math.sin(t);W([[-c*21,17-n*21],[c*21,17+n*21]],9);}for(let i=0;i<3;i++){const t=i*1.047+.52,c=Math.cos(t),n=Math.sin(t);L([[-c*20,17-n*20],[c*20,17+n*20]],'water',4.4,{l:1})}},
  label(){bottle(-8);P([[-25,0],[25,0],[25,32],[-25,32]],'gold',{l:1});P([[0,27],[-12,15],[-9,7],[0,11],[9,7],[12,15]],'red')},
  }[name])()}
// Waxy grain: paper tooth eats the pencil layer.
function wax(a=.55){const t=document.createElement('canvas');t.width=t.height=512;const g=t.getContext('2d'),d=g.createImageData(512,512);for(let i=0;i<d.data.length;i+=4){const v=R();d.data[i+3]=v>.5?(v-.5)*400:0}g.putImageData(d,0,0);C.save();C.setTransform(1,0,0,1,0,0);C.globalCompositeOperation='destination-out';C.globalAlpha=a;C.fillStyle=C.createPattern(t,'repeat');C.fillRect(0,0,W*D,H*D);C.restore()}
// The game's own colour grading, ported from shaders/canvas.gdshader (palette, toning .86).
function grading(){const g=B,w=W*D,h=H*D,im=g.getImageData(0,0,w,h),d=im.data,ss=(a,b,x)=>{x=Math.max(0,Math.min(1,(x-a)/(b-a)));return x*x*(3-2*x)};
  for(let i=0;i<d.length;i+=4){const c=[d[i]/255,d[i+1]/255,d[i+2]/255],y=c[0]*.24+c[1]*.66+c[2]*.1,warm=ss(.44,.94,y),shade=1-ss(.1,.63,y),ch=Math.max(...c)-Math.min(...c);let m=c.map(v=>v+(v-.45)*v*(1-v)*.43);const l=m[0]*.24+m[1]*.66+m[2]*.1,s=1.028-.104*ss(.23,.68,ch);m=m.map(v=>l+(v-l)*s);const li=[m[0]*.943+.036,m[1]*1.012+.045,m[2]*1.09+.077];m=m.map((v,j)=>v+(li[j]-v)*shade*.82);
    const f=ss(.01,.17,c[1]-c[2])*ss(-.09,.105,c[1]-c[0]),A=[-.026,-.013,.031],Z=[.043,.014,-.033],U=[.014,.006,-.004],q=ss(.22,.56,y);m=m.map((v,j)=>v+f*A[j]+Z[j]*warm*(1-.52*warm)+U[j]*q);m=m.map(v=>{const e=Math.max(0,v-.827);return Math.min(v,.827)+.187*(1-Math.exp(-e*8))});for(let j=0;j<3;j++)d[i+j]=(c[j]+(m[j]-c[j])*.86)*255}
  g.putImageData(im,0,0)}
const ICONS=[['hold','Тянуть не нужно'],['speed','Быстрая рука'],['hands','Две руки'],['rhythm','Ритм'],['hold2','Достаточно держать'],['machine','Аппарат'],['stall','Станок'],['dip2','2 смачивания'],['dip1','1 смачивание'],['selfwash','Тряпка моется сама'],['washer','Автомойка'],['pump','Своя вода'],['pail24','Ведро'],['pipes','Трубы'],['herd','Новые коровы'],['step','Шаг коров'],['sensor','Датчик'],['bottle8','Надой'],['mitten','Тёплые руки'],['music','Классика'],['filter','Фильтр'],['cool','Охлаждение'],['label','Этикетка']];
