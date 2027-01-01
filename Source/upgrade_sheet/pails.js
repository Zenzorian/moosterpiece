// The empty pails of scripts/gauge.gd, cut in half: 'milk' of steel, 'water' turquoise, 'feed' red. shaders/pail.gdshader fills them and has the
// same measures: 145 by 182 units, the middle of the pail at (72.5,115), 1.55 units for one of the drawing.
function bucket(kind){
  const X=72.5,Y=115,s=1.55,PI=Math.PI,INKY='#3a2a22';
  const [WALL,BACK,DEEP,BAIL]={milk:['#eef2f5','#9fb1c4','#74889d','#c3ced8'],water:['#62c4ba','#2f8c85','#1c625d','#3f9f97'],feed:['#dc6f58','#a5402f','#6f241b','#bb4f3c']}[kind];
  const M=p=>p.map(([x,y])=>[X+x*s,Y+y*s]),at=(a,b,t)=>a+(b-a)*t;
  const arc=(x,y,a,b,t0,t1,n=18)=>Array.from({length:n+1},(_,i)=>{const t=at(t0,t1,i/n);return[x+Math.cos(t)*a,y+Math.sin(t)*b]});
  const line=(p,col,w,o={})=>{C.fillStyle=col;const q=sample(p,o.c,o.l);if(o.c)q.push(...q.slice(1,5));ribbon(C,q,w,.95,.35);ribbon(C,q,w*.6,.55,.8)};
  const solid=(q,col)=>{C.globalAlpha=1;C.fillStyle=col;trace(C,q);C.closePath();C.fill()};
  // Height, half the width and half the depth at a share of the height, the thickness of the wall and the floor.
  const y=t=>at(38,-26,t),a=t=>at(27,37.5,t),b=t=>at(3.5,6.5,t),w=5,FL=.085,inn=t=>a(t)-w;
  const bail=[[-35,-25],[-31,-47],[-17,-60],[0,-64],[17,-60],[31,-47],[35,-25]];
  seed(3);line(M(bail),INKY,5*s);seed(3);line(M(bail),BAIL,2.2*s);
  const grip=sample(M([[-11,-68.5],[11,-68.5],[12,-59.5],[-12,-59.5]]),1,1);cut(grip);solid(grip,'#a9623a');line(M([[-9,-66],[9,-66]]),'#c98a5c',1.6*s);line(grip,INKY,1.9*s,{c:1,l:1});
  // The far wall: darker at the side away from the light, with two hoops.
  const room=M([...arc(0,y(1),inn(1),b(1),-PI,0),[inn(FL),y(FL)],[-inn(FL),y(FL)]]);
  cut(room);solid(room,BACK);
  C.save();trace(C,room);C.closePath();C.clip();
  const side=C.createLinearGradient(X-32*s,0,X+32*s,0);side.addColorStop(0,mix(BACK,'#ffffff',.18));side.addColorStop(.45,BACK);side.addColorStop(1,mix(BACK,DEEP,.8));C.fillStyle=side;C.fillRect(X-45*s,Y-45*s,90*s,90*s);
  seed(7);for(const t of[.36,.7])line(M(arc(0,y(t),inn(t),b(t),-PI,0)),DEEP,1.8*s);
  C.restore();
  // The far edge of the rim, then the cut wall with the bottom and the rolled edge on both sides.
  const rim=M(arc(0,y(1),a(1)-2,b(1)+.5,-PI,0));seed(11);line(rim,INKY,5*s);seed(11);line(rim,'#f1dfae',2.6*s);
  const U=sample(M([[-a(1),y(1)],[-a(1)+w,y(1)],[-inn(FL),y(FL)],[inn(FL),y(FL)],[a(1)-w,y(1)],[a(1),y(1)],[a(0),y(0)],[-a(0),y(0)]]),1,1);
  cut(U);solid(U,WALL);seed(5);line(U,INKY,2.1*s,{c:1,l:1});
  for(const m of[-1,1]){const e=sample(M(ell(m*(a(1)-2.3),y(1)-1,4,3.8)),1);cut(e);solid(e,'#f1dfae');line(e,INKY,1.7*s,{c:1,l:1})}
  const c=document.createElement('canvas');c.width=145*D;c.height=182*D;c.getContext('2d').drawImage(C.canvas,0,0);return c}
