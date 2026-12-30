// Makes the wallpapers in wallpapers/, one for each Yandevim.
// Usage: PLAYWRIGHT=/path/to/node_modules/playwright-core node art/wallpaper.mjs [WIDTHxHEIGHT ...]
import { createRequire } from 'node:module'
import { readFile } from 'node:fs/promises'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core')
const ROOT = new URL('../', import.meta.url), engine = await readFile(new URL('yande.js', import.meta.url), 'utf8')
const sizes=(process.argv.length>2?process.argv.slice(2):['3840x2160','3840x2400','5120x2160']).map(s=>s.split('x').map(Number))
const TITLE=[...(await readFile(new URL('lua/yandevim/init.lua',ROOT),'utf8')).matchAll(/^ {2}'([ █╗╔╝╚║═]+)',$/gm)].map(m=>m[1])
const b=await chromium.launch({channel:'chrome'})
await Promise.all(sizes.map(async([W,H])=>{const p=await b.newPage({viewport:{width:W,height:H}});p.on('pageerror',e=>console.log(e.message));await p.setContent(`<body style="margin:0;background:#000"><script>${engine}</script>`)
for(const name of['redhead','neighbor','goth']){await p.evaluate(async([name,W,H,TITLE])=>{await document.fonts.load('700 40px "FiraCode Nerd Font Mono"');document.querySelector('canvas')?.remove();const c=document.createElement('canvas');c.width=W;c.height=H;c.style.display='block';document.body.append(c);const g=c.getContext('2d')
  // One Yandevim with nothing behind her. shadow: only her outline, in one colour
  const her=(who,scene,S,cx,o={})=>{S=Math.round(S);const s=new Pic(S);s.bare=1;TAKES.find(t=>t.who===who&&t.scene===scene).draw(s,{t:o.t??1,blink:1,talk:0});if(o.shadow){s.g.globalCompositeOperation='source-in';s.g.fillStyle=o.shadow;s.g.fillRect(0,0,S,S);s.g.globalCompositeOperation='source-over';s.g.beginPath();s.g.ellipse(S*.52,S*.63,S*.12,S*.12,0,0,7);s.g.fill()}g.save();if(o.flip){g.translate(2*cx,0);g.scale(-1,1)};if(o.blur)g.filter='blur('+o.blur+'px)';g.drawImage(s.g.canvas,Math.round(cx-S*(o.mid??.5)),H-S+Math.round(o.dy||0));g.restore();for(const k in pool)delete pool[k]}
  const fill=(a,b2)=>{const q=g.createLinearGradient(0,0,0,H);q.addColorStop(0,a);q.addColorStop(1,b2);g.fillStyle=q;g.fillRect(0,0,W,H)},disc=(x,y,r,a,b2)=>{const q=g.createLinearGradient(0,y-r,0,y+r);q.addColorStop(0,a);q.addColorStop(1,b2);g.fillStyle=q;g.beginPath();g.arc(x,y,r,0,7);g.fill()}
  const text=(cmd,msg,C,k=215)=>{const t=Math.round(W/k),f=Math.round(H/40),row=Math.round(f*1.6),x=Math.round(W*.085),y=Math.round(H*.36);g.font=f+'px "FiraCode Nerd Font Mono", Menlo, monospace';g.fillStyle=C.tilde;for(let i=1;i*row<H;i++)g.fillText('~',Math.round(W*.045),i*row);g.fillStyle=C.title;TITLE.forEach((l,j)=>[...l].forEach((q,i)=>{if(q==='█')g.fillRect(x+i*t,y+j*2*t,t,2*t)}));const y1=y+12*t+2*row;g.fillStyle=C.text;g.fillText(cmd,x,y1);const w=g.measureText(msg).width,ce=f*.6;g.fillStyle=C.box;g.fillRect(x-ce/2,y1+row*1.35-f*1.05,w+ce,f*1.4);g.fillStyle=C.on;g.font='700 '+g.font;g.fillText(msg,x,y1+row*1.35)}
  const X=W>H*2?W*.7:W*.7,R=H*.43
  if(name==='redhead'){fill('#190609','#2a0a12');disc(X,H*.5,R,'#a3142f','#5b0f22');her('redhead','knife',H*1.02,X,{mid:.52});text(':q','E37: Ainda não.',{tilde:'#5c2f38',title:'#ff7a85',text:'#ffeeee',box:'#a3001e',on:'#fff'})}
  if(name==='neighbor'){const K=Math.min(H,W*.53),X=Math.min(W*.7,W-K*.56);fill('#ffeed6','#f8cfb2');g.fillStyle='#e9b795';g.fillRect(0,H*.9,W,H*.1);her('neighbor','knife',K*1.12,X+K*.17,{shadow:'#a4505a',mid:.52,flip:1});her('neighbor','calm',K*.95,X-K*.16);text(':q','E37: Fica para o café.',{tilde:'#dcae94',title:'#c9364f',text:'#4b2230',box:'#c9364f',on:'#fff'})}
  if(name==='goth'){const K=Math.min(H,W*.6);fill('#0b0813','#1d142e');disc(X,H*.46,K*.43,'#efe6f8','#9a80bd');her('goth','moon',K*1.02,X,{mid:.52,dy:K*.012});text(':wq','Salvo. Já vai?',{tilde:'#4a3a66',title:'#b48ae0',text:'#efe6fa',box:'#5b3a8c',on:'#fff'})}
 },[name,W,H,TITLE]);await p.screenshot({path:new URL(`wallpapers/yande-${name}-${W}x${H}.png`,ROOT).pathname})}}));await b.close()
