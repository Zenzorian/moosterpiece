// Paper buttons drawn on canvas. Edge noise runs in pixels along the contour, so width never stretches it.
const h1=n=>{n=Math.sin(n*127.1+11.7)*43758.5453;return n-Math.floor(n)};
const N=t=>{const i=Math.floor(t),f=t-i,u=f*f*(3-2*f);return h1(i)*(1-u)+h1(i+1)*u};
const mix=(a,b,t)=>'#'+[1,3,5].map(i=>Math.round(parseInt(a.slice(i,i+2),16)*(1-t)+parseInt(b.slice(i,i+2),16)*t).toString(16).padStart(2,'0')).join('');
const M=26,CREAM='#fff3d6',BROWN='#452e24';
const grain=(()=>{const c=document.createElement('canvas');c.width=c.height=256;const g=c.getContext('2d'),d=g.createImageData(256,256);let s=5;const r=()=>(s=(s*16807)%2147483647)/2147483647;
  for(let i=0;i<65536;i++){const v=r();d.data[i*4]=d.data[i*4+1]=d.data[i*4+2]=v>.5?255:0;d.data[i*4+3]=r()*30}g.putImageData(d,0,0);
  for(let i=0;i<170;i++){const x=r()*256,y=r()*256,a=r()*6.3,l=4+r()*10;g.strokeStyle=r()>.5?'#ffffff50':'#3a1d0c30';g.lineWidth=.7;g.beginPath();g.moveTo(x,y);g.quadraticCurveTo(x+Math.cos(a)*l*.5+r()*3,y+Math.sin(a)*l*.5,x+Math.cos(a)*l,y+Math.sin(a)*l);g.stroke()}return c})();
// Contour of a rectangle. o: s seed, big/small amplitudes, lb/ls their wavelengths, inset, dent for soft corners.
function torn(x,y,w,h,o){const {s=1,big=2,small=1,lb=34,ls=5,inset=0,dent=0}=o,p=[];x+=inset;y+=inset;w-=inset*2;h-=inset*2;
  [[x,y,1,0,w],[x+w,y,0,1,h],[x+w,y+h,-1,0,w],[x,y+h,0,-1,h]].forEach(([a,b,c,d,L],k)=>{const n=Math.round(L/2.5);
    for(let i=0;i<n;i++){const t=i/n*L,q=k*70+s*31,e=Math.min(t,L-t),u=(N(t/lb+q)-.5)*2*big+(N(t/ls+q+400)-.5)*2*small+(e<9?dent*Math.pow(1-e/9,2):0);p.push([a+c*t-d*u,b+d*t+c*u])}});return p}
// Scissor cut: long straight snips with slightly wrong angles.
function snips(x,y,w,h,s,amp=2.4,step=74){const p=[];[[x,y,1,0,w],[x+w,y,0,1,h],[x+w,y+h,-1,0,w],[x,y+h,0,-1,h]].forEach(([a,b,c,d,L],k)=>{
    for(let t=0,i=0;t<L-22;t+=step*(.6+.8*h1(s+k*9+i)),i++){const u=(h1(s*3+k*17+i*5)-.5)*2*amp;p.push([a+c*t-d*u,b+d*t+c*u])}});return p}
const path=(g,p,dx=0,dy=0)=>{g.beginPath();p.forEach(([x,y],i)=>i?g.lineTo(x+dx,y+dy):g.moveTo(x+dx,y+dy));g.closePath()};
const fill=(g,p,c,dx,dy)=>{path(g,p,dx,dy);g.fillStyle=c;g.fill()};
// Crumpled facets: a jittered grid of triangles lit from the upper left.
function crumple(g,x,y,w,h,s,k,cell=30){const nx=Math.ceil(w/cell)+1,ny=Math.ceil(h/(cell*.62))+1,P=(i,j)=>{const q=i*13.7+j*57.3+s;return[x+(i-.3+h1(q)*.8)*cell,y+(j-.3+h1(q+3)*.8)*cell*.62,h1(q+7)]};
  for(let i=-1;i<nx;i++)for(let j=-1;j<ny;j++){const a=P(i,j),b=P(i+1,j),c=P(i+1,j+1),d=P(i,j+1);for(const T of h1(i*3+j*7+s)>.5?[[a,b,c],[a,c,d]]:[[a,b,d],[b,c,d]]){
    const[A,B,C]=T,ux=B[0]-A[0],uy=B[1]-A[1],uz=B[2]-A[2],vx=C[0]-A[0],vy=C[1]-A[1],vz=C[2]-A[2],nxx=uy*vz-uz*vy,nyy=uz*vx-ux*vz,nz=Math.abs(ux*vy-uy*vx),l=(nxx+nyy)/nz*9*(ux*vy-uy*vx>0?1:-1),v=Math.max(-1,Math.min(1,l));
    path(g,T);g.fillStyle=v>0?`rgba(255,250,225,${v*k})`:`rgba(60,28,10,${-v*k})`;g.fill()}}
  }
// One pencil stroke along a contour.
function pencil(g,p,c,w,a,s=1,dash){g.fillStyle=c;let d=0;for(let i=1;i<p.length;i++){const[x0,y0]=p[i-1],[x1,y1]=p[i],L=Math.hypot(x1-x0,y1-y0),n=Math.ceil(L/.7);for(let j=0;j<n;j++){d+=L/n;if(dash&&d%13>8)continue;const t=j/n,r=w*(.35+.4*N(d*.05+s));g.globalAlpha=a*(.45+.55*h1(d*7.7+s));g.beginPath();g.arc(x0+(x1-x0)*t+(N(d*.04+s)-.5)*1.6,y0+(y1-y0)*t+(N(d*.04+s+30)-.5)*1.6,r,0,7);g.fill()}}g.globalAlpha=1}
const shade=(g,p,w,h,s,k)=>{g.save();path(g,p);g.clip();if(k)crumple(g,M,M,w,h,s,k);g.fillStyle=g.createPattern(grain,'repeat');g.fillRect(0,0,w+2*M,h+2*M);
  const l=g.createLinearGradient(0,M,0,M+h);l.addColorStop(0,'rgba(255,250,225,.16)');l.addColorStop(.35,'rgba(255,250,225,0)');l.addColorStop(1,'rgba(50,20,8,.13)');g.fillStyle=l;g.fillRect(0,0,w+2*M,h+2*M);g.restore()};
// The upgrade sheet's paper: cold-pressed grain is a lit height map, same recipe as Source/upgrade_sheet/sheet.js.
const tooth=(()=>{const w=1400,h=260,c=document.createElement('canvas');c.width=w;c.height=h;const g=c.getContext('2d'),im=g.createImageData(w,h),ht=new Float32Array(w*h);let s=11;const r=()=>(s=(s*16807)%2147483647)/2147483647;
  const lat=z=>{const m=Float32Array.from({length:65536},r);return(x,y)=>{x/=z;y/=z;const a=Math.floor(x),b=Math.floor(y),u=x-a,v=y-b,U=u*u*(3-2*u),V=v*v*(3-2*v),A=(b&255)*256,Z=((b+1)&255)*256,p=a&255,q=(a+1)&255;return(m[A+p]*(1-U)+m[A+q]*U)*(1-V)+(m[Z+p]*(1-U)+m[Z+q]*U)*V}},f1=lat(8),f2=lat(3.5);
  for(let y=0;y<h;y++)for(let x=0;x<w;x++)ht[y*w+x]=f1(x+y*.2,y)*1.1+f2(x,y)*.55;
  for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){const d=(ht[(y-1)*w+x-1]-ht[(y+1)*w+x+1])*34,i=(y*w+x)*4;im.data[i]=d>0?90:255;im.data[i+1]=d>0?66:255;im.data[i+2]=d>0?36:250;im.data[i+3]=Math.min(46,Math.abs(d))}g.putImageData(im,0,0);return c})();
// Slightly torn piece of that sheet: the same underlayers show at the lower edge.
function leaf(g,w,h,st){const e=(d,s)=>{const p=[];[[M,M,1,0,w],[M+w,M,0,1,h],[M+w,M+h,-1,0,w],[M,M+h,0,-1,h]].forEach(([a,b,c,f,L],k)=>{const n=Math.round(L/5);for(let i=0;i<n;i++){const t=i/n*L,q=k*70+s*31,u=(N(t/19+q)-.5)*4.6+(N(t/5.5+q+400)-.5)*2.2;p.push([a+c*t-f*u,b+f*t+c*u+d])}});return p},k=st==2?.35:st==3?.25:1;
  for(const[d,c]of[[4.4,'#b9a988'],[3.2,'#d9ccae'],[2.1,'#c6b793'],[1.1,'#ece2ca']])fill(g,e(d*k,3+(d>3?.13:.05)*d),c);const p=e(0,3);fill(g,p,['#fbf5ea','#fffaf0','#f3ead8','#efe7d6'][st]);return p}
const press=(g,p,a=1)=>{g.save();path(g,p);g.clip();g.globalAlpha=a;g.drawImage(tooth,0,0,700,130);g.restore()};
// st: 0 normal, 1 hover, 2 pressed, 3 unavailable. Each skin paints the sheet and returns the label colour.
const SKINS=[
 (g,w,h,st)=>{const c=['#b5432f','#c9553a','#983524','#b99c88'][st],p=snips(M,M,w,h,4,3,58);if(st<3)fill(g,p,mix(c,'#3a120a',.5),0,st==2?1:3.5);fill(g,p,c);shade(g,p,w,h,9,.08);
   g.save();path(g,p);g.clip();path(g,p,1,1.2);g.strokeStyle='rgba(255,232,200,.45)';g.lineWidth=1.4;g.stroke();g.restore();
   if(st==1)pencil(g,torn(M,M,w,h,{s:3,inset:6,big:.8,small:.2}),CREAM,1.7,.95);return st==3?'#5f4638':CREAM},
 (g,w,h,st)=>{const c=['#1f6d72','#2a8285','#17565b','#a9b5a4'][st],o=torn(M,M,w,h,{s:2,big:3,small:1.7,lb:31,ls:5.5,dent:4}),i=torn(M,M,w,h,{s:7,big:2.6,small:1.2,lb:27,ls:5,inset:st==1?7:5.5,dent:3});
   if(st<3)fill(g,o,'#c9b283',.5,st==2?.8:2.6);fill(g,o,'#f7ecd0');shade(g,o,w,h,5,.05);
   g.strokeStyle='#f7ecd0';g.lineWidth=.8;for(let k=0;k<o.length;k+=2)if(h1(k*3.1)>.6){const[x,y]=o[k],[a,b]=o[(k+2)%o.length],q=Math.hypot(a-x,b-y)||1,l=.6+1.3*h1(k);g.beginPath();g.moveTo(x,y);g.lineTo(x+(b-y)/q*l+(h1(k+5)-.5)*4,y-(a-x)/q*l);g.stroke()}
   fill(g,i,'rgba(80,50,20,.3)',.6,.9);fill(g,i,c);shade(g,i,w,h,5,st==2?.17:.085);
   g.save();path(g,i);g.clip();g.lineCap='round';for(let k=0;k<h/5;k++){g.strokeStyle=k%2?'rgba(255,255,235,.05)':'rgba(0,25,30,.06)';g.lineWidth=5;g.beginPath();g.moveTo(M+3,M+k*5+4);for(let x=0;x<=w;x+=16)g.lineTo(M+x,M+k*5+4+(N(x*.02+k*9)-.5)*7);g.stroke()}g.restore();
   return st==3?'#3f4b45':CREAM},
 (g,w,h,st)=>{const c=['#d2a35c','#dfb46c','#b98947','#cdbd9f'][st],p=snips(M,M,w,h,11,st==1?1.8:3.6,19);
   if(st<3)fill(g,p,'#7d5526',.5,st==2?.8:2.8);fill(g,p,c);shade(g,p,w,h,21,[.3,.17,.46,.14][st]);
   g.save();path(g,p);g.clip();path(g,p,.8,1);g.strokeStyle='rgba(255,244,205,.6)';g.lineWidth=1.5;g.stroke();g.restore();return st==3?'#65543f':'#3d2417'},
 (g,w,h,st)=>{const d=[6,9,1.5,0][st],b=torn(M,M,w,h,{s:5,big:2,small:1.3,lb:30,ls:5}),p=snips(M,M,w,h,15,2);
   if(st<3){g.save();g.translate(d*.55,d);fill(g,b,'#4a6422',.4,2);fill(g,b,'#86a93f');shade(g,b,w,h,31,.08);g.restore();g.save();g.translate(0,-(st==1?2:0));fill(g,p,'rgba(45,45,10,.4)',1.5,2.5)}else g.save();
   fill(g,p,['#fbefd0','#fff6df','#efdfb8','#e4dac0'][st]);shade(g,p,w,h,3,.05);pencil(g,(q=>[...q,q[0],q[1]])(torn(M,M,w,h,{s:9,inset:6.5,big:1,small:.2})),st==3?'#8b7a66':'#6b3f28',1.7,st==3?.6:.85,4,st==3);g.restore();return st==3?'#685843':'#3d2417'},
 (g,w,h,st)=>{const c=document.createElement('canvas');c.width=g.canvas.width;c.height=g.canvas.height;const q=c.getContext('2d');q.setTransform(g.getTransform());
   const p=torn(M,M,w,h,{s:13,big:1.1,small:.35,lb:42,ls:6,dent:1.5});fill(q,p,['#f8f0dc','#fffaf0','#e9dfc6','#ddd5c1'][st]);
   q.save();path(q,p);q.clip();q.strokeStyle=st==3?'#8fa3a244':'#3f8f9a55';q.lineWidth=1;for(let y=M+25;y<M+h;y+=11){q.beginPath();q.moveTo(M,y+.5);q.lineTo(M+w,y+.5);q.stroke()}
   if(st==1){q.globalAlpha=.85;q.strokeStyle='#efb93a';q.lineCap='round';for(let k=0;k<4;k++){q.lineWidth=8.5;q.beginPath();for(let x=12;x<=w-14;x+=8){const y=M+27+k*6.6+(N(x*.03+k*7)-.5)*4;x==12?q.moveTo(M+x+h1(k)*7,y):q.lineTo(M+x-h1(k+4)*5,y)}q.stroke()}q.globalAlpha=1}q.restore();
   shade(q,p,w,h,41,st==2?.16:.06);if(st==2)for(let x=10;x<w-10;x+=6){q.strokeStyle='#5b38241f';q.lineWidth=1.5;q.beginPath();q.moveTo(M+x+6,M+22);q.lineTo(M+x-4,M+h-7);q.stroke()}
   q.globalCompositeOperation='destination-out';const n=Math.round((w-14)/19),z=(w-14)/n;for(let k=0;k<n;k++){const x=M+7+z*(k+.5),t=(h1(k*5+2)-.5)*5;q.beginPath();q.ellipse(x,M+9.5,3.7,4.1,0,0,7);q.fill();if(h1(k*3+1)>.22){q.beginPath();q.moveTo(x-1.6,M+8);q.lineTo(x+t-2.6,M-5);q.lineTo(x+t+2.4,M-5);q.lineTo(x+1.7,M+8);q.fill()}}
   if(st<3){g.save();g.setTransform(1,0,0,1,0,0);const f=document.createElement('canvas');f.width=c.width;f.height=c.height;const r=f.getContext('2d');r.drawImage(c,0,0);r.globalCompositeOperation='source-in';r.fillStyle='#b39a6a';r.fillRect(0,0,f.width,f.height);g.drawImage(f,1,st==2?2:5);g.restore()}
   g.save();g.setTransform(1,0,0,1,0,0);g.drawImage(c,0,0);g.restore();return st==3?'#5f584c':'#33302c'},
 (g,w,h,st)=>{const p=leaf(g,w,h,st),q=torn(M,M,w,h,{s:7,big:1.5,small:.7,lb:29,ls:6,inset:st==1?6.5:6,dent:2}),c=['#2b8285','#35979a','#1f6a6e','#b9cbc2'][st];
   press(g,p);g.save();path(g,q);g.clip();fill(g,q,c);g.lineCap='round';for(let k=0;k<h/4;k++){g.strokeStyle=k%2?'rgba(225,255,240,.075)':'rgba(0,35,45,.085)';g.lineWidth=4+3*h1(k);g.beginPath();const y=M+4+k*4;g.moveTo(M,y);for(let x=0;x<=w;x+=14)g.lineTo(M+x,y+(N(x*.017+k*9)-.5)*7);g.stroke()}
   path(g,q);g.strokeStyle=st==3?'rgba(70,100,95,.25)':'rgba(10,60,68,.5)';g.lineWidth=2.4;g.stroke();g.restore();press(g,q,1.25);return st==3?'#4a5f5a':'#fdf0d0'},
 (g,w,h,st)=>{const p=leaf(g,w,h,st);press(g,p);const f=(q=>[...q,q[0],q[1]])(torn(M,M,w,h,{s:9,inset:7,big:1,small:.2}));
   if(st==1||st==2){const c=document.createElement('canvas');c.width=g.canvas.width;c.height=g.canvas.height;const o=c.getContext('2d');o.setTransform(g.getTransform());path(o,f);o.clip();for(let x=-h,k=0;x<w+h;x+=st==2?3.4:4.4,k++)pencil(o,[[M+x+(h1(k)-.5)*3,M+h-4+h1(k+9)*3],[M+x+h*.72,M+5+h1(k+4)*4]],'#4a4a4a',2.3,.8,k*7);g.save();g.setTransform(1,0,0,1,0,0);g.globalAlpha=.3;g.drawImage(c,0,0);g.restore()}
   pencil(g,f,st==3?'#8b7a66':'#452e24',1.8,st==3?.6:.9,4,st==3);return st==3?'#6b5a49':'#452e24'}];
// Draws one button. Returns nothing; the canvas takes the size of the label.
function paperButton(cv,v,st,label,font){const D=2,z=font.z||26,g=cv.getContext('2d'),F=`${font.w||400} ${z}px "${font.f}"`;g.font=F;g.wordSpacing=font.ws||'0px';const w=Math.max(font.min||0,Math.ceil(g.measureText(label).width)+54),h=font.h||(v==4?64:56);
  cv.width=(w+2*M)*D;cv.height=(h+2*M)*D;cv.style.width=w+2*M+'px';cv.style.aspectRatio=(w+2*M)/(h+2*M);
  const cx=w/2+M,cy=h/2+M,t=document.createElement('canvas');t.width=cv.width;t.height=cv.height;const q=t.getContext('2d');q.scale(D,D);q.lineJoin='round';
  if(st==1){q.translate(cx,cy-2);q.rotate(-.35/w*Math.min(w,18)*.6);q.translate(-cx,-cy)}if(st==2)q.translate(0,2.5);
  const col=SKINS[v](q,w,h,st);q.font=F;q.wordSpacing=font.ws||'0px';q.textAlign='center';q.textBaseline='alphabetic';const m=q.measureText('Кх'),y=cy+(v==4?7:0)-(v==3&&st==1?2:0)+(m.actualBoundingBoxAscent-m.actualBoundingBoxDescent)/2;q.fillStyle=col;q.fillText(label,cx,y);
  g.shadowColor=st==3?'rgba(30,14,4,.25)':'rgba(30,14,4,.5)';g.shadowBlur=[10,17,3,3][st]*D/1.6;g.shadowOffsetY=[4,8,1,1][st]*D/1.3;g.drawImage(t,0,0)}
