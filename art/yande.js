// The three Yandes: redhead, neighbor and goth. Drawn with canvas 2D, as shapes that follow a head that turns.
// TAKES has one drawing for each girl and scene. o = { t: seconds in the loop, blink: 1 is open, talk: 0 to 1 }
const mix=(a,b,t)=>a+(b-a)*t,cl=t=>Math.max(0,Math.min(1,t))
function curve(p,n=14){if(p.length<3)return p;const o=[];for(let i=0;i<p.length-1;i++){const a=p[i-1]||p[i],b=p[i],c=p[i+1],d=p[i+2]||c;for(let k=0;k<n;k++){const t=k/n,u=t*t,v=u*t;o.push([0,1].map(j=>.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*u+(3*b[j]-a[j]-3*c[j]+d[j])*v)))}}o.push(p[p.length-1]);return o}
class Pic{
  constructor(S){this.S=S;const c=document.createElement('canvas');c.width=c.height=S;this.g=c.getContext('2d',{willReadFrequently:true});this.k=S/1040;this.warp=q=>q}
  at(q){const w=this.warp(q);return[(w[0]+130)*this.k,(w[1]+135)*this.k]}
  path(...cs){const g=this.g;g.beginPath();let f=1;for(const c of cs)for(const q of curve(c)){const a=this.at(q);f?g.moveTo(...a):g.lineTo(...a);f=0}g.closePath()}
  grad(c,a,b){const p=this.at(a),q=this.at(b),r=this.g.createLinearGradient(...p,...q);c.forEach((x,i)=>Array.isArray(x)?r.addColorStop(x[0],x[1]):r.addColorStop(i/(c.length-1),x));return r}
  // Fill a shape, then paint inside it only
  fill(cs,color,inside){const g=this.g;g.save();this.path(...cs);g.fillStyle=color;g.fill();if(inside){g.clip();inside()}g.restore()}
  soft(cs,color,blur=0){const g=this.g;g.save();if(blur)g.filter=`blur(${blur*this.k}px)`;this.path(...cs);g.fillStyle=color;g.fill();g.restore()}
  // A pen stroke: thick where pressed, thin at the ends. a and b are the pressure at each end
  line(p,w,color='#3b1c33',a=0,b=0,peak=.4,blur=0){const s=curve(p).map(q=>this.at(q)),n=s.length-1,L=[],R=[],g=this.g;for(let i=0;i<=n;i++){const t=i/n,h=w*this.k/2*(t<peak?mix(a,1,Math.sin(t/peak*1.571)):mix(b,1,Math.sin((1-t)/(1-peak)*1.571))),A=s[Math.max(0,i-1)],B=s[Math.min(n,i+1)],dx=B[0]-A[0],dy=B[1]-A[1],l=Math.hypot(dx,dy)||1;L.push([s[i][0]+dy/l*h,s[i][1]-dx/l*h]);R.push([s[i][0]-dy/l*h,s[i][1]+dx/l*h])}
    g.save();if(blur)g.filter=`blur(${blur*this.k}px)`;g.fillStyle=color;g.beginPath();L.concat(R.reverse()).forEach((q,i)=>i?g.lineTo(...q):g.moveTo(...q));g.fill();g.restore()}
}
const TAKES=[]

const {sin,cos,PI,abs,max,min,sqrt,hypot}=Math
const HAIR={b:'#f8f3fc',s:'#cbbfe2',d:'#9384b8',x:'#584a78',l:'#4c3a62',hi:'#ffffff'},SKIN={b:'#ffeae0',s:'#f2b5ab',l:'#83394a',blush:'#ff9a96'}
const CL={b:'#312b4c',s:'#1e1a33',l:'#0f0c1c',w:'#f5f1fb',r:'#cf2142',rs:'#8d0f2c'}
const lp=(a,b,t)=>[mix(a[0],b[0],t),mix(a[1],b[1],t)],arc=(cx,cy,rx,ry,a,b,n=16)=>Array.from({length:n+1},(_,i)=>{const t=mix(a,b,i/n);return[cx+cos(t)*rx,cy+sin(t)*ry]}),oval=(x,y,a,b)=>arc(x,y,a,b,0,PI*2,18)
const rnd=n=>{const x=sin(n*127.1+311.7)*43758.5453;return x-Math.floor(x)}
const pool={};function layer(s,id){const k=s.S+id,p=pool[k]??=new Pic(s.S);p.g.setTransform(1,0,0,1,0,0);p.g.clearRect(0,0,s.S,s.S);p.warp=q=>q;return p}
const bg=(s,c,a=[0,-135],b=[0,905])=>{s.warp=q=>q;s.soft([[[-200,-200],[1000,-200],[1000,1000],[-200,1000]].map(q=>q)],'#000');s.g.fillStyle=s.grad(c,a,b);s.g.fillRect(0,0,s.S,s.S)}
function tint(L,color,mode='multiply',alpha=1){const t=layer(L,'t');t.g.fillStyle=color;t.g.fillRect(0,0,L.S,L.S);t.g.globalCompositeOperation='destination-in';t.g.drawImage(L.g.canvas,0,0);t.g.globalCompositeOperation='source-over';L.g.save();L.g.globalAlpha=alpha;L.g.globalCompositeOperation=mode;L.g.drawImage(t.g.canvas,0,0);L.g.restore()}
function rim(L,color,dx,dy,blur=0,alpha=1){const t=layer(L,'r'),k=L.k;t.g.drawImage(L.g.canvas,0,0);t.g.globalCompositeOperation='source-in';t.g.fillStyle=color;t.g.fillRect(0,0,L.S,L.S);t.g.globalCompositeOperation='destination-out';if(blur)t.g.filter=`blur(${blur*k}px)`;t.g.drawImage(L.g.canvas,-dx*k,-dy*k);t.g.filter='none';{const g=t.g,a=abs(dx)*k+1,b=abs(dy)*k+1,S=L.S;if(dy>0)g.fillRect(0,S-b,S,b);if(dy<0)g.fillRect(0,0,S,b);if(dx>0)g.fillRect(S-a,0,a,S);if(dx<0)g.fillRect(0,0,a,S)}t.g.globalCompositeOperation='source-over';L.g.save();L.g.globalCompositeOperation='source-atop';L.g.globalAlpha=alpha;L.g.drawImage(t.g.canvas,0,0);L.g.restore()}
const put=(s,L)=>s.g.drawImage(L.g.canvas,0,0)

const FACE={
  front:[[154,-90],[160,-30],[161,20],[158,60],[148,96],[129,126],[104,151],[72,173],[40,189],[15,199],[0,202]],
  far:[[-148,-90],[-155,-34],[-150,2],[-158,42],[-153,78],[-139,110],[-117,139],[-92,164],[-68,185],[-54,197],[-46,201]],
  near:[[150,-90],[153,-30],[151,24],[145,64],[133,98],[113,127],[86,150],[50,171],[12,187],[-24,198],[-46,201]],
}
class Head{
  constructor(s,h){Object.assign(this,{x:390,y:330,z:1,tilt:0,yaw:0,pitch:0,sway:.012,wind:1,T:0,phase:0},h);this.s=s;this.dir=Math.sign(this.yaw)||1;this.k=min(1,abs(this.yaw)/.4);this.pose()}
  pose(){const T=this.T,a=this.tilt+sin(T*.8+this.phase)*this.sway,br=sin(T*1.6)*3,Z=this.z,rot=(q,a)=>{const x=q[0]*Z,y=(q[1]-150)*Z;return[this.x+x*cos(a)-y*sin(a),this.y+150*Z+br+x*sin(a)+y*cos(a)]}
    this.head=q=>rot(q,a);this.hair=q=>{const k=cl((q[1]+120)/800),w=(sin(T*.8+.4)*20+sin(T*1.6+q[1]*.009+q[0]*.004)*10)*this.wind;return rot([q[0]+w*k*k,q[1]],a*(1-cl((q[1]-140)/420)*.8))}}
  P(x,y,out=0){const R=205+out,z=sqrt(max(0,R*R-x*x))-62,s=sin(this.yaw),c=cos(this.yaw),far=x*this.dir<0;return[x*(far?c*.97:c*1.08)-z*s,y*(1-abs(this.pitch)*.25)+z*sin(this.pitch)]}
  on(l,o){return l.map(q=>this.P(q[0],q[1],o))}
  // shape: soft rounds the jaw, square marks it; w and h stretch the whole face
  outline(j=0){const d=this.dir,k=this.k,{soft=0,square=0,w=1,h=1}=this.shape||{},E=[[1,0],[1,0],[1,0],[1,0],[1,0],[1,1],[1,1.2],[1,1],[1,.5],[1,.2],[1,0]],mk=(side)=>FACE.front.map((f,i)=>{const t=FACE[side][i],e=side==='far'?-1:1;let X=mix(e*f[0],t[0],k),Y=mix(f[1],t[1],k);X+=e*E[i][1]*(square*9+soft*-0);Y+=E[i][1]*(soft*7+square*5);X*=w;return[d*X,Y*(Y>0?h*(1-max(0,this.pitch)*.28-min(0,this.pitch)*.1):1)+j*cl((Y-70)/130)]});const F=mk('far'),N=mk('near');return d>0?[F,N.reverse()]:[N,F.reverse()]}
  skull(){return{x:this.dir*4*this.k,y:-92+this.pitch*40,rx:212,ry:212}}
  line(p,w,...r){this.s.line(p,w*this.z,...r)}
  face(o,st){const s=this.s;s.warp=this.head;const[L,G]=this.outline((o.talk||0)*7),S=this.c?.skin||SKIN;this.S=S
    s.fill([L,G,[[110,-190],[-110,-190]]],S.b,()=>{
      if(st.fringe)s.soft([...this.edge(st.fringe,st.cast||[4,16]),[[300,-400],[-300,-400]]],S.s)
      st.shade?.(s,S);const by=st.blushY??64;if(st.blush)for(const e of[-1,1]){const c=this.on([[e*112,by]])[0];s.soft([oval(c[0],c[1],e*this.dir<0?mix(40,26,this.k):42,17)],S.blush+st.blush,8);if(st.hatch)for(let i=-1;i<2;i++)s.line(this.on([[e*112+i*15+5,by-9],[e*112+i*15,by],[e*112+i*15-5,by+9]]),3*this.z,'#d8606c')}})
    s.line(L,5*this.z,S.l,.2,.6,.6);s.line(G,5.4*this.z,S.l,.6,.2,.4)}
  // u goes from the nose outwards
  eye(e,st,o){const s=this.s,{w=92,h=84,x=90,y=0,slant=8,lid=0,low=0,th=11,rx=.36,ry=.52,kind='grad',lash='#38152c',flick=1,I=['#52081f','#a8122f','#ef3c5c','#ffa6a6'],happy}=st,S=this.S,q=(u,v)=>this.P(e*(x+u),y+v),b=cl((o.blink??1)*1),shut=st.shut?.[e<0?0:1]?0:b
    const U=[[-.5,.2],[-.4,-.2],[-.14,-.47],[.18,-.5],[.42,-.28],[.52,-slant/h]],D=[[-.5,.2],[-.36,.42],[-.08,.52],[.2,.5],[.42,.3],[.52,-slant/h]],sm=v=>{const m=-(.5-lid);return v>m?v:m+(v-m)*.12}
    const cu=happy?[.3,.02,-.14,-.14,.02,.26]:[.2,.32,.4,.38,.26,.06];const up=U.map((p,i)=>[p[0]*w,mix(cu[i],sm(p[1]),shut)*h]),dn=D.map((p,i)=>[p[0]*w,mix(cu[i],p[1]-low*(i&&i<5?1:0),shut)*h]),Q=l=>l.map(p=>q(...p))
    if(shut>.15)s.fill([Q(up),Q(dn).reverse()],st.white||'#fffbfd',()=>{
      const gx=(o.gx||0)*w*.13,gy=(o.gy||0)*h*.1,cx=e*gx+(st.cross??-.01)*w,cy=gy+h*(st.cy??.02),rX=w*rx,rY=h*ry,O=(a,b,ox=0,oy=0)=>[Q(arc(cx+e*ox*rX,cy+oy*rY,a*rX,b*rY,0,PI*2,18))]
      s.soft([Q(up.map(p=>[p[0]*1.1,p[1]+h*.17])),[q(w,-h),q(-w,-h)]],'#c5a6cc')
      s.fill(O(1,1),I[0],()=>{const a=q(cx,cy-rY),z=q(cx,cy+rY)
        if(kind==='grad'){s.soft(O(.88,.9),s.grad([[0,I[0]],[.38,I[1]],[.72,I[2]],[1,I[3]]],a,z));s.soft(O(.36,.42,0,-.04),'#26030f');s.soft(O(.6,.2,0,.62),I[3],3)}
        if(kind==='cel'){s.soft(O(.88,.9),I[2]);s.soft(O(1.1,.8,0,-.52),I[1]);s.soft(O(.34,.42,0,-.05),'#2a0412');s.soft(O(.42,.13,0,.6),I[3])}
        if(kind==='ring'){s.soft(O(.9,.9),I[1]);s.soft(O(.72,.72),I[2]);s.soft(O(.5,.5),I[1]);s.soft(O(.28,.3),'#1c020b')}
        if(kind==='gem'){s.soft(O(.88,.9),I[1]);for(let i=0;i<7;i++){const t=.35+i*.41;s.line([q(cx+cos(t)*rX*.35,cy+sin(t)*rY*.35),q(cx+cos(t)*rX*.6,cy+sin(t)*rY*.6),q(cx+cos(t)*rX*.86,cy+sin(t)*rY*.86)],7*this.z,I[3],.3,.7)}s.soft(O(.4,.46,0,-.06),'#26030f')}
        s.soft([Q(up.map(p=>[p[0]*1.1,p[1]+h*.2])),[q(w,-h),q(-w,-h)]],'#30041599')})
      const hl=st.hl??1;if(hl){s.soft(O(.3*hl,.27*hl,-.38,max(-.42,(-(.5-lid)*h-cy)/rY+.42)),'#fff');s.soft(O(.13*hl,.13*hl,.42,.4),'#ffffffee')}})
    const T=[.25,.7,1,1,1.1,.7],top=up.map((p,i)=>[p[0]+(i===5?2:0),p[1]-T[i]*th]),en=up[5]
    s.fill([Q(up.map(p=>[p[0],p[1]+2])),[q(en[0]+13*flick,en[1]-9*flick),q(en[0]+3,en[1]-th*.9)],Q(top).reverse()],lash)
    if(flick)for(const[i,a,b2,ww]of[[4,17,-15,6],[4,7,-19,4.5]])this.line([q(top[i][0],top[i][1]+4),q(top[i][0]+a*.5*flick,top[i][1]+b2*.4*flick),q(top[i][0]+a*flick,top[i][1]+b2*flick)],ww,lash,1,0,.1)
    if(shut>.4)this.line(Q(dn.slice(st.lowFull?1:2,6)),st.lowW||3.4,S.l,0,.4,.6)
    if(st.fold!==0)this.line(Q(top.slice(1,5).map((p,i)=>[p[0]*1.02,p[1]-(st.fold||9)-(i%3?2:0)])),2.8,S.l,0,0)}
  brows(st,color){const{y=-78,a=0,w=74,x=90,W=5.4,arch=8}=st;for(const e of[-1,1])this.line(this.on([[e*(x-w*.5),y+a+4],[e*(x-w*.05),y-arch],[e*(x+w*.52),y-a+4]],4),W,color,.5,0,.3)}
  nose(st={}){const S=this.S,d=this.dir,y=st.y??66;if(st.line){const q=(x,v)=>this.P(x,v,14);this.line([q(1*d,y-14),q(-5*d,y),q(3*d,y+4)],3.4,S.l,0,.2,.6);return}const q=(x,v)=>this.P(x,v,14);if(this.k<.3){this.s.soft([[q(-4,y),q(4,y-1),q(1,y+6)]],S.l);return}this.line([q(-1*d,y-12),q(-5*d,y),q(2*d,y+4)],3.4,S.l,0,.2,.6)}
  mouth(kind,o,st={}){const S=this.S,x=st.x||0,y=st.y??118,q=(a,b)=>this.P(x+a,y+b,2),t=o.talk||0,w=st.w||22
    if(t>.25||kind==='open'){const h=kind==='open'?max(.55,t)*30:t*24;const U=[q(-w*.9,-2),q(0,-5),q(w*.9,-3)];this.s.fill([U,[q(w*.8,h*.5),q(0,h),q(-w*.75,h*.5)]],'#8a1c36',()=>{this.s.soft([[q(-w,h*.62),q(0,h*.42),q(w,h*.62),q(w,h*1.4),q(-w,h*1.4)]],'#f0808a');if(kind==='open')this.s.soft([[q(-w,-9),q(w,-9),q(w*.7,3),q(0,2),q(-w*.7,3)]],'#fff')});this.line(U,3.8,S.l,.5,.5);this.line([q(-w*.9,-2),q(-w*.75,h*.5),q(0,h),q(w*.8,h*.5),q(w*.9,-3)],3.2,S.l,.5,.5);return}
    const M={flat:[[-w*.6,1],[0,-1],[w*.6,1]],smile:[[-w,-6],[-w*.4,3],[w*.4,3],[w,-6]],smirk:[[-w*.7,2],[w*.2,3],[w*.9,-9]],pout:[[-w*.5,4],[0,-3],[w*.5,4]],small:[[-w*.4,-2],[0,2],[w*.4,-2]]}[kind];this.line(M.map(p=>q(...p)),4.2,S.l,.3,.3)
    if(kind!=='smile')this.line([q(-7,13),q(0,14),q(7,13)],2.4,S.s)}
  // ── hair ──
  // l alternates notch, tip, notch, tip ... notch, in face coordinates
  edge(f,off=[0,0]){const o=[],pt=q=>{const p=this.P(q[0],q[1],24);return[p[0]+off[0],p[1]+off[1]]};for(let i=0;i<f.p.length-1;i++){const a=pt(f.p[i]),b=pt(f.p[i+1]),dn=i%2===0,L=hypot(b[0]-a[0],b[1]-a[1]),sw=(f.sweep??.1)*L,bu=(dn?-1:1)*.045*L;o.push([a,[mix(a[0],b[0],.32)+sw*.8+bu,mix(a[1],b[1],.34)],[mix(a[0],b[0],.7)+sw*.85+bu*.7,mix(a[1],b[1],.7)],b])}return o}
  fringe(f){const s=this.s,c=this.c?.hair||HAIR,K=this.skull();s.warp=this.head;const E=this.edge(f),A=E[0][0],Z=E[E.length-1][3],a0=Math.atan2((A[1]-K.y)/K.ry,(A[0]-K.x)/K.rx),a1=Math.atan2((Z[1]-K.y)/K.ry,(Z[0]-K.x)/K.rx),fix=a=>a>PI/2?a-2*PI:a,top=arc(K.x,K.y,K.rx,K.ry,fix(a1),fix(a0),22),cr=f.crown||[K.x,K.y-K.ry+26]
    s.fill([...E,top],c.b,()=>{const side=f.light??-1;s.soft([arc(K.x,K.y,K.rx+30,K.ry+40,side<0?-1.15:-2,side<0?.7:-3.9,12),arc(K.x-side*-40,K.y+20,K.rx-(38),K.ry-10,side<0?.7:-3.9,side<0?-1.15:-2,12)],c.s)
      for(let i=0;i<E.length;i+=2){const e=E[side<0?i+1:i],t=E[i][3],n=side<0?e[3]:e[0];const u=lp(n,cr,.42);s.soft([[t,...(side<0?[e[1],e[2]]:[e[2],e[1]]),n,u],[u,lp(lp(n,t,.45),[E[i][0][0],n[1]],.35),t]],c.s)}
      const n=f.shine??30;for(let i=0;i<n;i++){const t=i/(n-1)*2-1,g=sin(i*.7+(f.seed||0));if(g<-.35)continue;const X=K.x+t*K.rx*.8,Y=K.y-K.ry*.5+t*t*K.ry*.42+rnd(i)*12,h=(20+30*rnd(i+3))*(.55+.45*g);s.line([[X-t*8,Y-h*.6],[X,Y],[X+t*10,Y+h*.6]],13*this.z,c.hi,.2,0,.4)}
      for(let i=2;i<E.length;i+=2){const p=E[i][0],r=.55+.35*rnd(i+(f.seed||0));s.line([p,[mix(p[0],cr[0],r*.35)+(p[0]-cr[0])*.13,mix(p[1],cr[1],r*.45)],lp(p,cr,r)],4*this.z,c.l,.9,0,.1)}
      for(let i=0;i<(f.fine??7);i++){const a=mix(-2.25,-.9,(i+.5*rnd(i+9))/(f.fine??7)),q=[K.x+cos(a)*K.rx*.8,K.y+sin(a)*K.ry*.72];s.line([lp(cr,q,.12),[mix(cr[0],q[0],.6),mix(cr[1],q[1],.42)],q],2.8*this.z,c.l,.1,0,.3)}})
    for(const e of E)s.line(e,4*this.z,c.l,.6,.25);s.line(top,5.4*this.z,c.l,.5,.5)}
  lock(p,w,o={}){const s=this.s,c=this.c?.hair||HAIR;s.warp=o.warp||this.hair;const m=curve(p,8),n=m.length-1,R=o.root??.7,W=t=>w/2*(t<.35?mix(R,1,sin(t/.35*1.571)):1)*(t<.4?1:Math.pow(1-(t-.4)/.6,o.pow||.75)),off=(i,u)=>{const a=m[max(0,i-1)],b=m[min(n,i+1)],dx=b[0]-a[0],dy=b[1]-a[1],l=hypot(dx,dy)||1;return[m[i][0]-dy/l*u,m[i][1]+dx/l*u]},pick=(f,a=0,b=1,z=10)=>Array.from({length:z+1},(_,i)=>{const t=mix(a,b,i/z),j=Math.round(t*n);return off(j,f*W(j/n))}),A=pick(1),B=pick(-1),sd=o.shade??-1
    s.fill([A,[...B].reverse()],o.color||c.b,()=>{s.soft([pick(sd*1.3),pick(sd*.25).reverse()],o.shadeColor||c.s);if(o.deep)s.soft([pick(sd*1.3),pick(sd*.65).reverse()],c.d)
      if(o.top)s.soft([pick(1.4,0,o.top,3),pick(-1.4,0,o.top,3).reverse()],c.s)})
    for(const[u,a,b]of o.in||[[.15,.3,.85]])s.line(pick(u,a,b),2.8*this.z,c.l,.1,0,.4)
    s.line(A,4*this.z,c.l,o.end??.1,.1,.5);s.line(B,4.4*this.z,c.l,o.end??.1,.1,.6)}
  wisp(p,w=6,warp){const s=this.s,c=this.c?.hair||HAIR;s.warp=warp||this.hair;s.line(p,(w+5)*this.z,c.l,.1,0,.35);s.line(p,w*this.z,c.b,.1,0,.35)}
  back(ps,o={}){const s=this.s,c=this.c?.hair||HAIR;s.warp=this.hair;s.fill(ps,o.color||c.s,()=>{for(const p of o.dark||[])s.soft([p],c.d);for(const p of o.deep||[])s.soft([p],c.x);for(const p of o.lines||[])s.line(p,3*this.z,c.l,0,.2)});for(const p of ps)s.line(p,5*this.z,c.l,.4,.4)}
  bow(x,y,z=1,a=0,o={}){const s=this.s,f=sin(this.T*2.4)*5,K=o.c||CL.r,D=o.s||CL.rs,L=o.l||'#3b0615',P=q=>{const u=q[0]*z,v=q[1]*z;return[x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a)]};s.warp=this.head
    for(const[A,B]of[[[[0,4],[-26,60],[-34+f,130]],[[14,2],[16,70],[0+f,150]]],[[[2,4],[34,54],[56+f,116]],[[16,0],[62,44],[92+f,96]]]]){s.fill([A.map(P),[...B].reverse().map(P)],K,()=>s.soft([A.map(P),A.map(q=>P([q[0]+14,q[1]])).reverse()],D));s.line(A.map(P),3.8*this.z,L,.4,.4);s.line(B.map(P),3.8*this.z,L,.4,.4);s.line([P(A[2]),P([(A[2][0]+B[2][0])/2,(A[2][1]+B[2][1])/2-8]),P(B[2])],3.6*this.z,L,.6,.6)}
    for(const l of[[[0,0],[-40,-44],[-92,-56],[-108,-14],[-88,28],[-40,20],[0,8]],[[4,0],[40,-48],[92,-64],[110,-20],[92,24],[44,18],[4,8]]]){s.fill([l.map(P)],K,()=>s.soft([[l[0],[l[3][0]*.7,l[3][1]*.2+6],l[4],[l[5][0],l[5][1]+24]].map(P)],D));s.line(l.map(P),4.2*this.z,L,.5,.5);s.line([[0,2],[l[2][0]*.35,-14],[l[2][0]*.62,-20]].map(P),3*this.z,L,.4,0)}
    const n=[[-13,-14],[2,-19],[16,-12],[17,12],[2,18],[-13,12],[-13,-14]].map(P);s.fill([n],K);s.line(n,3.8*this.z,L,.7,.7)}
}
// What is left on the blade: the end of it red, with three drops that run down and fall behind the hand
const stain=(s,T)=>{const run=i=>{const t=(T*.8/6.28319*2+i/3)%1;return t*t*(3-2*t)*70},R='#c4122f',D='#8d0a22'
  s.soft([[[-90,-300],[-90,-500],[60,-500],[60,-208],[34,-196],[22,-150+run(0)*.5],[12,-146+run(0)*.5],[4,-214],[-8,-236],[-14,-176+run(1)*.6],[-25,-172+run(1)*.6],[-32,-244],[-44,-262],[-50,-226+run(2)*.4],[-59,-224+run(2)*.4],[-66,-290]]],R)
  s.soft([[[8,-500],[8,-230],[18,-176],[40,-200],[40,-500]]],D);s.soft([[[-44,-330],[-28,-392],[-22,-388],[-34,-318]]],'#f0627a')
  for(const[X,Y,r]of[[-34,-120,7],[8,-92,5],[-12,-60,4]])s.soft([[[X-r,Y],[X,Y-r*1.6],[X+r,Y],[X,Y+r]]],R)}
function knife(s,x,y,z,a,T,o={}){const at=q=>{const u=q[0]*z*(o.flip?-1:1),v=q[1]*z;return[x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a)]},L='#1d1a30',ln=(p,w,...r)=>s.line(p,w*z,...r);s.warp=at
  if(o.rod){const R=o.rod,A=[[-11,172],[-10,-60],[-7,-R]],B=[[7,-R],[10,-60],[11,172]];s.fill([A,B],'#f0bd78',()=>s.soft([[[1,190],[1,-R-9],[30,-R-9],[30,190]]],'#a06c38'));ln(A,4,L,.7,.8);ln(B,4,L,.8,.7);const t=[[-11,-R+38],[-13,-R],[0,-R-15],[13,-R],[11,-R+38],[-11,-R+38]];s.fill([t],'#17121f');ln(t,4,L,.8,.8);const g=[[-15,-30],[-15,172],[15,172],[15,-30],[-15,-30]];s.fill([[g[0],g[1]],[g[2],g[3]]],'#3a2530');ln([g[0],g[1]],4,L,.8,.8);ln([g[2],g[3]],4,L,.8,.8);ln([g[3],g[0]],4,L,.8,.8)}else{
  const H=[[-20,-16],[-23,70],[-18,170],[18,172],[22,70],[20,-16]];s.fill([H],'#2b2029',()=>s.line([[-10,4],[-12,80],[-8,166]],7*z,'#58434f'));ln(H,4,L,.6,.6)
  const E=[[-62,-14],[-66,-160],[-58,-300],[-26,-400],[26,-470]],S=[[26,-470],[27,-240],[26,-14]];s.fill([E,S,[[26,-14],[0,-14],[-62,-14]]],'#c3cde4',()=>{s.soft([[[-90,-10],[-90,-300],[-60,-420],[26,-470]],[[26,-470],[-12,-388],[-40,-292],[-47,-160],[-44,-10]]],'#fbfdff');s.soft([[[6,-500],[4,-200],[8,0],[40,0],[40,-500]]],'#8c9abd');const y=120-((T*.8/6.28319)%1)*760;s.soft([[[-90,y+20],[60,y-24],[60,y+20],[-90,y+64]]],'#ffffffee');s.soft([[[-90,y+78],[60,y+34],[60,y+44],[-90,y+88]]],'#ffffffdd');if(o.blood)stain(s,T);ln([[-44,-14],[-47,-160],[-40,-292],[-12,-388],[24,-462]],2.6,'#7f8cb0',.6,.1)});ln(E,4.6,L,.5,.3);ln(S,4.8,L,.3,.5);ln([[-62,-14],[-20,-13],[26,-14]],4.4,L,.8,.8)}
  if(o.hand){const S2=o.skin||SKIN;for(let i=0;i<4;i++){const Y=18+i*33,w=i===3?36:42;const p=[[34,Y],[0,Y-5],[-w+4,Y],[-w-4,Y+15],[-w+6,Y+30],[0,Y+31],[34,Y+30]];s.fill([p],S2.b,()=>s.soft([[[34,Y+22],[-w,Y+22],[-w,Y+36],[34,Y+36]]],S2.s));ln(p,3.6,S2.l,.6,.6)}
    const t=[[42,140],[52,70],[38,18],[14,-6],[-4,2],[2,22],[20,48],[24,100]];s.fill([t],S2.b);ln(t,3.8,S2.l,.4,.3)
    const A=[[-46,146],[-74,220],[-110,420]],B=[[110,420],[76,220],[62,136]];s.fill([A,B,[[62,136],[10,156],[-46,146]]],(o.cl||CL).b,()=>{s.soft([[[26,130],[40,240],[50,420],[140,420],[90,130]]],(o.cl||CL).s);for(const d of[14,25])s.line([[66,136+d],[10,156+d],[-52,146+d]],4*z,(o.cl||CL).w,1,1)});ln(A,4.6,(o.cl||CL).l,.6,.4);ln(B,4.6,(o.cl||CL).l,.4,.6);ln([[62,136],[10,156],[-46,146]],4.4,(o.cl||CL).l,.7,.7)}}
const G=(o,m={})=>({...o,gx:(m.gx||0)+sin(o.t*.8)*.1,gy:m.gy||0})
const sides=(H,o={})=>{const d=H.dir,K=o.w||62,l=o.len||420,x=o.x||0,dn=o.down||0;for(const e of o.only||[-1,1]){const n=e===d||!H.k?1:.8,X=e*(e===d?158-x:H.k?148-x:160-x);H.lock([[X*.72,-170+dn],[X*1.02,-70+dn],[X*1.08,60],[X*1.02,180],[X*1.16,l*.72],[X*1.02,l]],K*n,{shade:e*(o.sh||1)*-1,root:.25,end:0,in:[[.25*e,.3,.8],[-.35*e,.45,.92]]});if(o.thin!==0)H.lock([[X*.8,-120+dn],[X*.98,-10],[X*.94,90],[X*.78,190]],24*n,{shade:-e,root:.3,end:0,in:[]})}}
const BK={long:[[[-60,-230],[-150,-190],[-214,-60],[-216,140],[-244,330],[-270,700]],[[300,700],[262,330],[222,140],[214,-60],[150,-190],[60,-230]]],dark:[[[-150,60],[-190,300],[-180,700],[200,700],[200,60]]],lines:[[[-190,40],[-206,260],[-226,560]],[[194,40],[214,260],[250,560]],[[-172,120],[-186,330],[-190,600]],[[176,120],[196,330],[214,600]]]}
const mane=(H,o={})=>H.back(BK.long,{dark:BK.dark,lines:BK.lines,...o})
const CUT={
  veil:{p:[[-172,0],[-152,70],[-128,-34],[-102,2],[-80,-66],[-28,68],[4,-96],[34,84],[56,-64],[94,4],[116,-40],[146,66],[172,0]],sweep:.09},
  airy:{p:[[-172,-10],[-152,48],[-130,-54],[-108,-20],[-86,-74],[-62,-24],[-44,-84],[-10,36],[20,-104],[34,20],[58,-80],[84,-22],[104,-72],[126,-26],[142,-50],[156,48],[172,-10]],sweep:.1},
}
function hairFront(H,cut,o={}){const s=H.s,c=H.c.hair,K=H.skull(),Z=H.z,f=CUT[cut],top=K.y-K.ry,cr=[K.x+6,top+30];H.fringe({...f,crown:cr,shine:0,fine:8});s.warp=H.head
  // over the flat tones: a soft fall of light, a veil of shadow at the tips and the band of shine
  const E=H.edge(f),cap=arc(K.x,K.y,K.rx-3,K.ry-3,0,-PI,24);s.g.save();s.path(...E,arc(K.x,K.y,K.rx-3,K.ry-3,.1,-PI-.1,24));s.g.clip()
  s.soft([[[-400,-90],[400,-90],[400,200],[-400,200]]],s.grad([c.s+'00',c.s+'77'],[0,-90],[0,70]))
  for(let i=0;i<34;i++){const t=i/33*2-1,g=sin(i*.62+1.1);if(g<-.3)continue;const X=K.x+t*K.rx*.8,Y=K.y-K.ry*.42+t*t*K.ry*.4+rnd(i)*12,h=(18+30*rnd(i+3))*(.5+.5*g);s.line([[X-t*8,Y-h*.6],[X,Y],[X+t*10,Y+h*.6]],13*Z,c.hi,.2,0,.4,.8)}
  // a second, finer layer: hairs inside each lock
  for(let i=1;i<f.p.length;i+=2){const a=H.P(f.p[i][0],f.p[i][1],24);for(const[u,v]of[[-.1,.5],[.12,.66]]){const q=k=>[mix(a[0],cr[0],k)+(a[0]-cr[0])*.16*sin(k*3),mix(a[1],cr[1],k)];s.line([q(.14+.2*rnd(i+u*50)),q(.3+.2*rnd(i+3)),q(.44+.24*rnd(i+7+u*9))],2.2*Z,c.l+'bb',0,0,.4)}}
  s.g.restore()
  for(const[i,dx,dy]of[[4,16,86],[8,-14,82]]){const n=H.P(f.p[i][0],f.p[i][1],24);H.wisp([[mix(n[0],cr[0],.3),mix(n[1],cr[1],.3)],[n[0]-dx*.2,n[1]+10],[n[0]+dx,n[1]+dy]],4,H.head)}
  if(o.tuft!==0){const w=sin(H.T*1.6)*6,x=cr[0];H.wisp([[x,top+4],[x+20+w*.4,top-26],[x+58+w,top-28],[x+80+w,top-2]],7,H.head)}}
const EYE={w:94,h:80,lid:.16,slant:5,kind:'grad',fold:9}
const HR={
  red:{b:'#e2445f',s:'#bb2c4b',d:'#8f1f3d',x:'#661531',l:'#4c0e26',hi:'#ff9fb0'},
  brown:{b:'#91604a',s:'#734637',d:'#57332b',x:'#40241f',l:'#331a18',hi:'#cf9f80'},
  auburn:{b:'#b5623f',s:'#934830',d:'#703425',x:'#52251c',l:'#3e1a15',hi:'#eda67c'},
  dark:{b:'#54424f',s:'#40303d',d:'#30232f',x:'#241a24',l:'#170f18',hi:'#927a8a'},
  black:{b:'#38324a',s:'#282338',d:'#1d1929',x:'#15121f',l:'#0c0a13',hi:'#8078a4'},
  white:{b:'#faf6fd',s:'#d8cdea',d:'#a294c6',x:'#5f5082',l:'#5a4672',hi:'#ffffff'},
  violet:{b:'#5a3f74',s:'#442d5b',d:'#322043',x:'#251732',l:'#170d21',hi:'#a583c4'},
}
const cloth=(b,s,l='#140d18')=>({b,s,l})
const SHIRT=[[-104,6],[-62,-22],[0,30],[62,-22],[104,6]]
const poly=p=>p.map((q,i)=>[q,p[(i+1)%p.length]])
function wear(L,H,o,g){const Z=H.z*.98,T=H.T,br=sin(T*1.6)*3,X=H.x+4,Y=H.y+262*H.z,at=q=>[X+q[0]*Z,Y+q[1]*Z+br],S=g.skin||SKIN,ln=(p,w,...r)=>L.line(p,w*Z,...r)
  L.warp=q=>{const p=at(q);if(q[1]>-20)return p;return lp(p,H.head([q[0]+H.yaw*70,q[1]+290]),cl((-20-q[1])/90))}
  const N=[[-50,-170],[-48,-90],[-54,-30],[-100,4],[-150,20]],M=[[150,20],[104,4],[58,-30],[50,-90],[52,-170]]
  L.fill([N,[[-150,20],[0,150],[150,20]],M],S.b,()=>{L.soft([[[-70,-180],[-56,-86],[-10,-52],[38,-64],[70,-100],[70,-180]]],S.s);ln([[-16,14],[-40,2],[-78,2]],3,S.s);ln([[16,14],[42,2],[82,0]],3,S.s)});ln(N,4.4,S.l,.6,.1);ln(M,4.4,S.l,.1,.6)
  const k={L,S,ln,T,
    shape(p,c,inside,w=4.4){const e=Array.isArray(p[0][0])?p:poly(p);L.fill(e,c.b,()=>{inside&&inside()});for(const x of e)ln(x,w,c.l,.6,.6)},
    // The shoulders. neck: the line of the neckline from left to right
    base(c,neck=[[-110,8],[-60,60],[0,84],[60,60],[110,8]],pattern){const l=[neck[0],[-180,36],[-262,62],[-300,130],[-322,430]],r=[[322,430],[300,130],[262,62],[180,36],neck[neck.length-1]];L.fill([l,r,[...neck].reverse()],c.b,()=>{pattern&&pattern();L.soft([[[190,30],[206,140],[176,430],[420,430],[420,30]]],c.s);L.soft([[[-254,120],[-236,200],[-228,430],[-262,430]]],c.s);L.soft([[[-130,60],[-100,200],[-120,430],[-150,430],[-140,200]]],c.s+'88');ln([[-236,100],[-220,190],[-226,430]],4,c.l);ln([[236,100],[220,190],[226,430]],4,c.l)});ln(l,5,c.l,.4,.4);ln(r,5,c.l,.4,.4);ln(neck,4.4,c.l,.6,.6)},
    flaps(c,len=80){for(const e of[-1,1])k.shape([[[e*52,-50],[e*86,-22],[e*108,12]],[[e*108,12],[e*78,len]],[[e*78,len],[e*2,32]],[[e*2,32],[e*34,-4],[e*52,-50]]],c,()=>L.soft([[[e*108,12],[e*78,len],[e*2,32],[e*70,54]]],c.s))},
    buttons(c,ys,x=0){for(const y of ys){L.soft([oval(x,y,6,6)],c.b);ln(oval(x,y,6,6),2.4,c.l,1,1)}},
    turtle(c){k.shape([[[-54,-84],[0,-62],[54,-84]],[[54,-84],[62,-30],[84,10]],[[84,10],[0,46],[-84,10]],[[-84,10],[-62,-30],[-54,-84]]],c,()=>{L.soft([[[20,-80],[30,60],[100,60],[100,-90]]],c.s);for(let i=-4;i<5;i++)ln([[i*12,-70],[i*14,-20],[i*18,40]],2.2,c.s,.5,.5)})},
    choker(c='#17111f'){L.fill([[[-51,-66],[-24,-52],[14,-51],[52,-66]],[[53,-44],[16,-28],[-26,-29],[-53,-44]]],c)},
    lapels(c,deep=230){for(const e of[-1,1])k.shape([[[e*92,-8],[e*122,24]],[[e*122,24],[e*150,96]],[[e*150,96],[e*104,100]],[[e*104,100],[e*116,122]],[[e*116,122],[e*6,deep]],[[e*6,deep],[e*52,90],[e*92,-8]]],c,()=>L.soft([[[e*116,122],[e*6,deep],[e*40,120],[e*96,80]]],c.s))},
    tie(c,len=250){k.shape([[-17,34],[17,34],[12,66],[-12,66]],c);k.shape([[-12,66],[12,66],[30,len-24],[0,len+10],[-30,len-24]],c,()=>L.soft([[[4,60],[8,200],[0,len+10],[60,len],[60,60]]],c.s))},
    ribbon(c,y=70,z=1,tails=1){const q=l=>l.map(p=>[p[0]*z,y+p[1]*z]);if(tails)for(const e of[-1,1])k.shape([q([[e*4,8],[e*26,60],[e*34,124]]),q([[e*34,124],[e*58,104]]),q([[e*58,104],[e*46,50],[e*12,2]]),q([[e*12,2],[e*4,8]])],c,()=>L.soft([q([[e*4,8],[e*30,60],[e*34,124],[e*44,120],[e*34,50]])],c.s));for(const e of[-1,1])k.shape([q([[0,-2],[e*40,-32],[e*84,-34],[e*92,2],[e*80,32],[e*36,24],[0,6]])],c,()=>L.soft([q([[0,2],[e*60,8],[e*90,4],[e*80,40],[e*30,30]])],c.s));k.shape([q([[-14,-12],[0,-16],[14,-12],[16,10],[0,15],[-15,10],[-14,-12]])],c)},
    // Frills along a line
    frill(p,h,c,n=9,dir=1){const m=curve(p,20),e=m.length-1,o1=[],a=[];for(let i=0;i<=n*2;i++){const j=Math.round(i/(n*2)*e),u=m[max(0,j-1)],v=m[min(e,j+1)],l=hypot(v[0]-u[0],v[1]-u[1])||1,r=(i%2?1.12:.8)*h*dir;o1.push([m[j][0]-(v[1]-u[1])/l*r,m[j][1]+(v[0]-u[0])/l*r]);if(i%2===0)a.push([m[j],o1[i]])}L.fill([p,[...o1].reverse()],c.b,()=>{for(const l of a)ln([l[0],l[1]],h*.34,c.s,1,.2)});ln(o1,3.8,c.l,.6,.6);ln(p,3.6,c.l,.6,.6)},
    apron(c,{y=96,frill,pocket,stain,w=104}={}){const st=e=>[[e*(w-26),y+6],[e*132,60],[e*150,20],[e*184,34],[e*170,80],[e*(w+4),y+10]];for(const e of[-1,1]){if(frill)k.frill(e<0?[[-w-2,y+16],[-172,84],[-196,38]]:[[196,38],[172,84],[w+2,y+16]],34,frill,5);k.shape([st(e)],c)}
      k.shape([[[-w,y],[0,y+12],[w,y]],[[w,y],[w+14,200],[w+92,300],[w+120,430]],[[w+120,430],[-w-120,430]],[[-w-120,430],[-w-92,300],[-w-14,200],[-w,y]]],c,()=>{L.soft([[[w-36,y-10],[w-20,220],[w+20,430],[w+160,430],[w+160,y-10]]],c.s);ln([[-w+12,y+15],[0,y+27],[w-12,y+15]],3,c.s,.8,.8)
        if(pocket){k.shape([[-40,y+70],[40,y+70],[34,y+138],[0,y+150],[-34,y+138]],{...c,b:c.s},0,3.4);heart(L,0,y+106,17,pocket)}
        for(const[x,v,r]of stain||[]){L.soft([oval(x,v,r,r*.8)],'#b3122e');L.soft([oval(x+r*1.3,v+r,r*.4,r*.4)],'#b3122e')}});if(frill)k.frill([[w,y],[0,y+12],[-w,y]],26,frill,7)},
  };g.draw(k);if(g.noChoker!==1&&g.choker)k.choker(g.choker[0],g.choker[1])}
const heart=(L,x,y,r,c)=>L.fill([[[x,y+r],[x-r*.8,y+r*.1],[x-r,y-r*.5],[x-r*.5,y-r*.85],[x,y-r*.35]],[[x,y-r*.35],[x+r*.5,y-r*.85],[x+r,y-r*.5],[x+r*.8,y+r*.1],[x,y+r]]],c)
const BACK={
  long:H=>mane(H,{color:H.c.hair.s}),
  straight:H=>H.back([[[-60,-230],[-150,-190],[-214,-60],[-226,140],[-232,330],[-236,720]],[[236,720],[232,330],[226,140],[214,-60],[150,-190],[60,-230]]],{color:H.c.hair.s,dark:BK.dark,lines:BK.lines}),
  bob:H=>H.back([[[-60,-230],[-150,-190],[-214,-60],[-222,90],[-206,196],[-150,236]],[[-150,236],[-60,200],[60,200],[150,236]],[[150,236],[206,196],[222,90],[214,-60],[150,-190],[60,-230]]],{color:H.c.hair.s,dark:[[[-150,40],[-170,190],[0,230],[170,190],[150,40]]],lines:[[[-190,20],[-196,120],[-176,206]],[[190,20],[196,120],[176,206]]]}),
  up:H=>H.back([[[-60,-230],[-150,-190],[-212,-60],[-196,60],[-150,130],[-70,160]],[[-70,160],[70,160]],[[70,160],[150,130],[196,60],[212,-60],[150,-190],[60,-230]]],{color:H.c.hair.s,dark:[[[-150,40],[-120,170],[120,170],[150,40]]]}),
}
const tail=(H,p,w,o={})=>H.lock(p,w,{root:.45,end:0,shade:1,in:[[-.5,.12,.8],[0,.08,.9],[.45,.15,.75]],...o})
const band=(H,x,y,w,a,c)=>{H.s.warp=H.hair;const q=(u,v)=>[x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a)],p=[q(-w,-11),q(0,-15),q(w,-11),q(w,11),q(0,15),q(-w,11),q(-w,-11)];H.s.fill([p],c.b);H.line(p,3.8,c.l,.8,.8)}
const mixc=(a,b,t)=>'#'+[1,3,5].map(i=>Math.round(mix(parseInt(a.slice(i,i+2),16),parseInt(b.slice(i,i+2),16),t)).toString(16).padStart(2,'0')).join('')
const over=(H,y0,y1,c,inside)=>{const s=H.s,K=H.skull();s.warp=H.head;const A=arc(K.x,K.y+6,K.rx+6,K.ry+10,PI*1.0+y0,PI*2-y0,20),B=arc(K.x,K.y+34,K.rx-8,K.ry-y1,PI*2-y0*.9,PI*1.0+y0*.9,20);s.fill([A,B],c.b,()=>inside?.(A,B,K));H.line(A,4.6,c.l,.7,.7);H.line(B,4.2,c.l,.7,.7);return[A,B]}
const cross=(L,x,y,z,c='#d5d9e8',l='#17111f')=>{const p=[[-4,-16],[4,-16],[4,-5],[13,-5],[13,3],[4,3],[4,24],[-4,24],[-4,3],[-13,3],[-13,-5],[-4,-5]].map(q=>[x+q[0]*z,y+q[1]*z]);L.fill(poly(p),c);for(const e of poly(p))L.line(e,2.6,l,1,1)}
const WB={c:'#fff3f5',s:'#e6b3c0'},RB={c:CL.r,s:CL.rs},KB={c:'#2a2235',s:'#15101d'}
const cream=cloth('#fbf1e4','#e2cdbd','#4b2f33'),white=cloth('#fdf9fc','#d9cfe3','#40304a'),crimson=cloth('#cf2142','#8d0f2c','#3b0615'),ink=cloth('#2b2435','#1a1522','#0c0912'),lace=cloth('#f4eef8','#c9bcdb','#40304a')
const D={eye:{lid:.26,slant:9},blush:'33'}
const gold=cloth('#d9b45c','#a8813a','#4a3210'),night=cloth('#2d2739','#1c1726','#0b0811'),wine=cloth('#5d1a31','#3f0f21','#1d050e'),soot=cloth('#453b56','#2f283c','#0f0b16'),blackLace=cloth('#3a3247','#231d2d','#0b0811')
const BH={...HR.black,b:'#3a344d',s:'#292439',hi:'#8f87b5'}
const cheeks=(H,y=150,o={})=>{const s=H.s,c=H.c.hair;for(const e of[-1,1]){s.warp=H.hair;const X=e*(e>0?150:158),f=[[[X*.74,-168],[X*1.08,-70],[X*1.17,20],[X*1.15,y]],[[X*1.15,y],[X*1,y+5],[X*.83,y+2]],[[X*.83,y+2],[X*.89,60],[X*.88,-30],[X*.74,-168]]];s.fill(f,c.b,()=>{s.soft([[[X*1.2,-100],[X*1.22,y+8],[X*1.06,y+8],[X*1.08,0]]],c.s);for(const u of[.95,1.04])H.line([[X*u,-90],[X*(u+.02),30],[X*u,y]],2.8,c.l,0,.9);if(o.tie){}});s.line(f[0],4*H.z,c.l,.1,.8);s.line(f[1],4*H.z,c.l,.9,.9);s.line(f[2],4*H.z,c.l,.8,.1);if(o.tie)band(H,X*1.01,y-34,26,0,o.tie)}}
const maroon=cloth('#6a3a49','#4c2633','#220d16')
const navy=cloth('#35416a','#252e4f','#10142a')
const W={turn:1,eye:{lid:.18,slant:2},blush:'66'},pink=cloth('#f6b7c1','#df8f9f','#5a2735')
const beige=cloth('#efe0c8','#d3bd9e','#5a4030'),SCOOP=[[-128,14],[-84,34],[-44,64],[0,76],[44,64],[84,34],[128,14]]
const pulse=(u,a,b,k=.05)=>cl((u-a)/k)*cl((b-u)/k)
const WHO={
  redhead:{hair:HR.red,wear:{draw:k=>{k.base(maroon);sailor(k)}},top:(L,H)=>H.bow(164,-216,.86,.5,WB),cl:{b:maroon.b,s:maroon.s,l:maroon.l,w:'#fbe6ea'},light:['#f6dfe0','#f3c6cb'],say:'ciw'},
  neighbor:{hair:HR.brown,back:'up',sides:{l:280},eye:{lid:.18,slant:2},blush:'66',wear:{draw:k=>{k.base(beige,SHIRT);k.turtle(beige);k.apron(pink,{pocket:'#d9304e'})}},front:(L,H)=>{tail(H,[[112,206],[170,262],[182,360],[140,480],[158,570]],112,{root:.4});band(H,134,228,29,.75,crimson)},cl:{b:beige.b,s:beige.s,l:beige.l,w:beige.s},light:['#fff1da','#ffd8bf'],say:'dd'},
  goth:{hair:BH,back:'straight',cut:'blunt',tuft:0,sides:0,mouth:'flat',eye:{lid:.26,slant:9},blush:'33',wear:{choker:['#0f0b16'],draw:k=>k.base(night,SCOOP)},top:(L,H)=>{cheeks(H);H.bow(0,-292,.78,0,{c:'#7d45b0',s:'#562c80',l:'#1b0d2b'})},cl:{b:night.b,s:night.s,l:night.l,w:night.s},light:['#a9a0c4','#e6c3c8'],say:':wq'},
}
function sailor(k){for(const e of[-1,1])k.shape([[[e*102,-2],[e*150,18],[e*200,44]],[[e*200,44],[e*196,110],[e*150,150]],[[e*150,150],[e*70,150],[e*8,176]],[[e*8,176],[e*44,86],[e*102,-2]]],cloth('#fbe6ea','#e3bcc6','#4c1b2a'),()=>{for(const d of[14,25])k.L.line([[e*(200-d),44],[e*(196-d),110-d*.4],[e*(150-d*.3),150-d],[e*70,150-d],[e*6,176-d]],4.2,'#b3304c',1,1)});k.ribbon(crimson,176,.9)}
function act(who,name,back,sc){const w=WHO[who],d={...w,...sc,eye:{...w.eye,...sc.eye}};TAKES.push({who,name:who+' · '+name,scene:name,draw:(s,o)=>{const T=o.t,u=T/7.85398,m=sc.dark??(sc.turn?pulse(u,.66,.95):0),y=sc.shy?pulse(u,.66,.95):0,v=sc.stare?pulse(u,.6,.95,.07):0,f=x=>typeof x==='function'?x(T,u):x,hd=f(sc.head)||{}
  if(!s.bare){bg(s,sc.turn&&m?back.map((c,i)=>mixc(c,['#2a0a14','#6d1428'][i],m)):back);sc.board&&board(s,w.say)}
  const L=layer(s,'c'),H=new Head(L,{T,wind:.7,yaw:.09,pitch:.05,x:390,y:302,z:1.04,...hd,tilt:(hd.tilt||0)+v*.15});H.shape={soft:.4,w:.96,h:1.03};const c=d.hair;H.c={hair:c,skin:SKIN}
  BACK[d.back||'long'](H);wear(L,H,o,d.wear)
  const e={...G(o,{gx:0,gy:.05}),blink:mix(o.blink,1,v>.5?1:0)},lk=f(sc.look);if(lk){e.gx=(lk.gx??0)+sin(T*.8)*.08;e.gy=lk.gy??.05}
  const st={...EYE,...d.eye};if(sc.shut){st.shut=[1,1];st.happy=1}
  st.lid=mix(mix(st.lid,.36,m),.1,v);st.slant=mix(st.slant,15,m);st.hl=(1-.45*m)*(1-v);if(v>.5)st.I=['#3a0616','#7d0d24','#a81a35','#c23a50']
  CUT.blunt??={p:[[-172,-10],[-150,40],[-130,-54],[-104,-22],[-84,-66],[-54,-26],[-32,-70],[0,-22],[26,-72],[54,-26],[80,-66],[104,-22],[130,-54],[150,40],[172,-10]],sweep:.03}
  const cut=d.cut||'airy';H.face(o,{fringe:CUT[cut],cast:[2,20],hatch:sc.hatch,blush:y?Math.round(51+y*85).toString(16):d.blush??'55',shade:(q,S)=>{const n=[...H.outline((o.talk||0)*7)[1]].reverse().slice(2);q.soft([[...n,...[...n].reverse().map((p,i)=>{const t=i/(n.length-1);return[p[0]-15*sin(t*PI),p[1]-13*sin(t*PI)]})]],S.s+'cc',4)}})
  H.eye(-1,st,e);H.eye(1,st,e);H.nose({y:64});const mouth=y>.5?'smile':m>.5?'smirk':d.mouth||'smile';H.mouth(mouth,sc.open?{...o,talk:max(f(sc.open),o.talk||0)}:o,{w:16,y:112,...sc.lips})
  hairFront(H,cut,{tuft:d.tuft});if(d.sides!==0)sides(H,{w:62,l:430,...d.sides});const b=sc.brow||{};H.brows({W:5,arch:8,...b,y:mix(b.y??-72,-60,m),a:mix(b.a??0,7,m)},c.l)
  if(sc.board)glasses(L,H);d.top?.(L,H,o);d.front?.(L,H,o);sc.prop?.(L,H,o,w)
  if(sc.warm)tint(L,s.grad(sc.warm,[390,0],[390,800]))
  if(m){tint(L,s.grad([mixc('#ffffff','#a783a4',m),mixc('#ffffff','#f0c4c4',m)],[390,0],[390,800]));rim(L,'#ff5a6e',-7,5,0,m)}sc.after?.(L,H,s);put(s,L)}})}
function glasses(L,H){L.warp=H.head;for(const e of[-1,1]){const p=H.on(arc(e*88,6,58,49,0,PI*2,24),12);L.fill([p],'#ffffff18');H.line(p,7,'#17111f',1,1);H.line(H.on([[e*58,-20],[e*72,-30]],12),5,'#ffffffaa',.5,.2)}H.line(H.on([[-29,0],[0,-8],[29,0]],12),6.5,'#17111f',1,1)}
function board(s,word){s.warp=q=>q;for(const[x,y,w]of[[-90,236,170],[-90,292,120],[640,30,200],[680,86,150]])s.line([[x,y],[x+w/2,y-5],[x+w,y+3]],6,'#dfeee655',.8,.6);const g=s.g,p=s.at([-92,86]);g.save();g.fillStyle='#f2fbf5';g.font=`700 ${132*s.k}px "FiraCode Nerd Font Mono", Menlo, monospace`;g.fillText(word,...p);g.restore()}
const POINT=(L,H,o,w,cl)=>{const T=o.t,u=T/7.85398,tap=Math.pow(max(0,sin(u*PI*12)),6)*(pulse(u,.06,.3,.04)+pulse(u,.56,.8,.04));knife(L,150,652+sin(T*1.6)*3,.98,-.2+sin(T*.8)*.1-tap*.035,T,{hand:1,rod:555-tap*16,cl})}
const HOLD=(L,H,o,w)=>knife(L,150,640+sin(o.t*1.6)*3,.98,-.1+sin(o.t*.8)*.02,o.t,{hand:1,cl:w.cl})
const blazer=(c,cl)=>({cl:{b:c.b,s:c.s,l:c.l,w:c.s},over:k=>{k.base(c,[[-124,16],[-70,130],[-4,270],[0,274],[4,270],[70,130],[124,16]]);k.lapels(cl,270)}})
const nv=blazer(navy,cloth('#465589','#333f6b','#10142a')),gr=blazer(cloth('#4d4263','#372e49','#140e1e'),cloth('#63557d','#473b5c','#140e1e')),gn=cloth('#7f9a80','#5f7a63','#26362b')
const LESSON={
  redhead:{wear:{draw:k=>{k.base(white,SHIRT);k.tie(crimson);k.flaps(white,84);nv.over(k)}},cl:nv.cl},
  neighbor:{wear:{draw:k=>{k.base(beige,SHIRT);k.turtle(beige);k.base(gn,[[-140,20],[-104,140],[-84,430],[0,440],[84,430],[104,140],[140,20]]);k.buttons(cream,[170,235,300],-96)}},cl:{b:gn.b,s:gn.s,l:gn.l,w:gn.s}},
  goth:{wear:{choker:['#0f0b16'],draw:k=>{k.base(night,SCOOP);gr.over(k)}},cl:gr.cl},
}
const TURN={redhead:{stare:1},neighbor:{turn:1},goth:{shy:1}},ODD=(a,b)=>({gx:a,gy:b})
const SCENES={
  calm:w=>[WHO[w].light,TURN[w]],
  impatient:w=>[['#5b0f22','#c22a44'],{head:T=>({pitch:.14,tilt:-.05+sin(T*1.6)*.012}),eye:{lid:.36,slant:9,h:78},look:(T,u)=>ODD(mix(.55,0,pulse(u,.35,.9)),mix(-.2,.05,pulse(u,.35,.9))),mouth:'pout',brow:{y:-60,a:7,arch:3},blush:'33'}],
  knife:w=>[w==='neighbor'?['#2a0a14','#6d1428']:w==='goth'?['#6d6284','#c58f9f']:['#e9d3dc','#f4e2dc'],{head:T=>({x:432,tilt:.05+sin(T*.8)*.02}),look:()=>ODD(-.1,.05),eye:{lid:.26,slant:w==='neighbor'?6:8},mouth:w==='goth'?'smirk':'smile',dark:w==='neighbor'?.85:0,prop:HOLD}],
  close:w=>[WHO[w].light,{head:T=>({x:392,y:374,z:1.6,tilt:.04,wind:.5}),look:(T,u)=>ODD(0,-.05)}],
  teacher:w=>[['#1f4a3c','#173a30'],{board:1,...LESSON[w],head:T=>({x:452,tilt:.03}),look:(T,u)=>{const k=pulse(u,.04,.3)+pulse(u,.54,.8);return ODD(-.75*k,.05-.3*k)},eye:{lid:.14,slant:5},mouth:'smile',brow:{y:-78,a:2},prop:(L,H,o)=>POINT(L,H,o,0,LESSON[w].cl)}],
  laughing:w=>[['#ffe3c6','#ffc6c2'],{head:T=>({tilt:.1+sin(T*1.6)*.02,pitch:-.03,y:318-abs(sin(T*3.2))*34}),shut:1,eye:{slant:2,h:76},hatch:1,blush:w==='goth'?'88':'aa',brow:{y:-78,a:-5,arch:12},...(w==='goth'?{mouth:'smile',lips:{w:19}}:{mouth:'open',open:T=>.45+.25*sin(T*3.2),lips:{w:25,y:108}})}],
}
act('goth','moon',['#000','#000'],{head:()=>({x:432,tilt:.07,pitch:.16}),look:()=>({gx:0,gy:-.25}),eye:{lid:.33,slant:13},mouth:'smirk',lips:{w:21},brow:{y:-60,a:7,arch:4},blush:'00',prop:HOLD,after:(L,H,s)=>{
  tint(L,s.grad(['#6a5a8c','#5d4c80','#3d3158'],[390,0],[390,900]));rim(L,'#d9c8f2',-6,5);rim(L,'#d9c8f2',6,5)
  const g=L.g;L.warp=H.head;g.save();g.globalCompositeOperation='lighter'
  for(const e of[-1,1]){const at=(y,a,b)=>H.on(arc(e*90,y,a,b,0,PI*2,20));L.soft([at(8,30,32)],'#ff1f4a66',5);L.soft([at(12,60,48)],'#ff1f4a2e',22)}g.restore()}})

// ── The arrow keys ──
// Somebody used an arrow: she already has the knife, and shakes with anger. The mark on her hair is the one of manga.
const vein=(L,H,s)=>{const T=H.T??0,k=1+.12*sin(T*6.4),X=262,Y=92;L.warp=q=>q;for(const[W,c]of[[22,'#2b0713'],[11,'#ff4a5e']])for(const[a,b]of[[-1,-1],[1,-1],[1,1],[-1,1]])L.line([[X+a*32*k,Y+b*10*k],[X+a*13*k,Y+b*13*k],[X+a*10*k,Y+b*32*k]],W,c,.7,.7)}
const down=T=>cl((T-6.05)/.75)**1.6 // how far the knife has gone, in the scene where she puts it away
const ANGRY={head:T=>({x:426+sin(T*16)*1.6,y:306,tilt:.05+sin(T*.8)*.015,pitch:.1}),look:()=>ODD(-.05,.05),eye:{lid:.27,slant:17,h:80},mouth:'pout',lips:{w:19},brow:{y:-55,a:15,arch:1},blush:'00',after:vein,
  prop:(L,H,o,w)=>knife(L,150,640+sin(o.t*6.4)*7,.98,-.1+sin(o.t*3.2)*.05,o.t,{hand:1,cl:w.cl})}
// She used it on the arrows. Now she is calm, and that is worse
const DONE={...ANGRY,after:undefined,head:T=>({x:426,y:306+sin(T*.8)*3,tilt:.09+sin(T*.8)*.02,pitch:.12}),eye:{lid:.2,slant:4,h:80},mouth:'smile',lips:{w:26},brow:{y:-66,a:2,arch:6},dark:.5,
  prop:(L,H,o,w)=>knife(L,150,640+sin(o.t*1.6)*5,.98,-.1+sin(o.t*.8)*.04,o.t,{hand:1,cl:w.cl,blood:1})}
const LOWER={...ANGRY,after:undefined,head:T=>({x:mix(426,408,down(T)),y:306,tilt:.05,pitch:mix(.1,.05,down(T))}),prop:(L,H,o,w)=>knife(L,150-60*down(o.t),640+620*down(o.t),.98,-.1-.35*down(o.t),o.t,{hand:1,cl:w.cl,blood:o.blood})}
const RELIEF={head:T=>({x:mix(390,408,cl((7.6-T)/.8)),tilt:.05*cl((7.6-T)/.8)}),mouth:'smile'}
for(const w of Object.keys(WHO)){const[back]=SCENES.calm(w);act(w,'arrows',back,ANGRY)
  act(w,'blood',back,DONE)
  // Back to a smile, behind a blink. It ends where the calm scene starts
  for(const[name,from]of[['putaway',LOWER],['putaway_blood',{...DONE,head:LOWER.head,prop:(L,H,o,w)=>LOWER.prop(L,H,{...o,blood:1},w)}]]){
    act(w,'lower',back,from);act(w,'relief',back,RELIEF);const[lower,relief]=TAKES.splice(-2)
    TAKES.push({who:w,name:w+' '+name,scene:name,frames:24,draw:(s,o)=>{const t=7.85398-2+o.t,shut=cl(abs(t-6.8)/.2);(t<6.8?lower:relief).draw(s,{...o,t,blink:shut})}})}}

// ── What the editor shows ──
// In class she wears other clothes. The glasses and the pointer go away with the laugh and with the knife.
const SHOWN={calm:['calm'],impatient:['impatient'],knife:['knife'],close:['close'],laughing:['laughing'],teacher:['teacher'],teacher_impatient:['impatient',1],teacher_knife:['knife',1],teacher_laughing:['laughing',1]}
for(const w of Object.keys(WHO))for(const n in SHOWN){const[scene,school]=SHOWN[n],[back,sc]=SCENES[scene](w);act(w,n,back,school?{...sc,...LESSON[w]}:sc)}
