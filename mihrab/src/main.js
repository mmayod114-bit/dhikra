import * as THREE from 'three';
import {Sky} from 'three/examples/jsm/objects/Sky.js';
import {TASKS,REG,CITIES,METHODS} from './data.js';
import {G,saveG,now,local,todayTimes,check,tick,usedMin,PN,fmt} from './gov.js';
import * as W from './world.js';
import {RGBELoader} from 'three/examples/jsm/loaders/RGBELoader.js';
import A from './assets.js';
const {M,box,cyl,flat,arch,dome,minaret,fountain,palms,trees,house,stall,rocks,sundial,astrolabe,scales,shelves,lamp,mesh,solids,circs}=W;
const $=s=>document.querySelector(s),clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),rnd=(a,b)=>a+Math.random()*(b-a);
const R=new THREE.WebGLRenderer({canvas:$('#c'),antialias:true,powerPreference:'high-performance'});R.setPixelRatio(Math.min(devicePixelRatio,2));R.shadowMap.enabled=true;R.shadowMap.type=THREE.PCFSoftShadowMap;R.toneMapping=THREE.ACESFilmicToneMapping;R.toneMappingExposure=.5;
const scene=new THREE.Scene(),cam=new THREE.PerspectiveCamera(68,1,.1,1500);cam.rotation.order='YXZ';scene.fog=new THREE.Fog(0xe9d6b0,35,420);W.init(scene);
const SK=new Sky();SK.scale.setScalar(1200);scene.add(SK);const U=SK.material.uniforms;U.turbidity.value=7;U.rayleigh.value=1.2;U.mieCoefficient.value=.006;U.mieDirectionalG.value=.85;
const hemi=new THREE.HemisphereLight(0xdfe9ff,0x6b5a3a,.7),sun=new THREE.DirectionalLight(0xfff0d0,2.4);sun.castShadow=true;sun.shadow.mapSize.set(2048,2048);const sc=sun.shadow.camera;sc.left=-70;sc.right=70;sc.top=70;sc.bottom=-70;sc.far=500;sun.shadow.bias=-.0004;sun.shadow.normalBias=.04;scene.add(hemi,sun,sun.target);
new RGBELoader().load(A.sky,t=>{const pm=new THREE.PMREMGenerator(R);t.mapping=THREE.EquirectangularReflectionMapping;scene.environment=pm.fromEquirectangular(t).texture;t.dispose();pm.dispose()});
const stars=(()=>{const a=new Float32Array(900);for(let i=0;i<300;i++){const t=Math.random()*6.28,b=Math.random()*1.3+.1;a.set([Math.cos(t)*Math.cos(b)*1100,Math.sin(b)*1100,Math.sin(t)*Math.cos(b)*1100],i*3)}const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(a,3));const p=new THREE.Points(g,new THREE.PointsMaterial({color:0xffffff,size:2.5,transparent:true,opacity:0,fog:false}));scene.add(p);return p})();

/* ===== الأرض والطرق ===== */
const clear=[];const road=(x,z,w,d)=>{flat(x,z,w,d,M.cobble,.04,.25);clear.push([x-w/2-1,z-d/2-1,x+w/2+1,z+d/2+1])};
flat(0,0,700,700,M.earth,0,.12);
road(0,34,380,9);road(0,67,9,66);road(46,-33,8,134);road(-46,-33,8,134);road(70,-100,48,8);road(-23,-100,92,6);road(0,-100,92,6);
flat(0,-4,52,36,M.zel,.06,.25);flat(0,34,70,16,M.marble,.05,.25);clear.push([-30,-46,36,26]);
/* ===== المسجد الجامع ===== */
{const ops=[-21,-14,-7,0,7,14,21].map(c=>[c,4.4,8.8]);
 arch(0,-14,52,12,1.6,ops,M.sand);arch(0,-24,52,12,1.2,ops,M.sand);box(0,-44,52,1.6,12,M.sand);box(-26,-29,1.6,30,12,M.sand);box(26,-29,1.6,30,12,M.sand);box(0,-29,52,30,.8,M.sand,12,false);
 flat(0,-29,48,28,M.carpet,.07,.2);arch(0,-43.1,7,9.5,.5,[[0,3.6,7]],M.gold);box(0,-43.7,3.6,.3,6,M.dark,0,false);box(5,-41,2.2,3.4,1.8,M.wood);box(5,-39,2.2,.8,.9,M.wood,0,false);
 dome(0,-29,13,12.8);minaret(31,-22,40);
 for(let z=-10;z<=18;z+=4)for(const x of[-23,23])cyl(x,z,.35,5,M.marble,0,12,true);box(-23.5,4,2,30,.4,M.sand,5,false);box(23.5,4,2,30,.4,M.sand,5,false);
 arch(0,22,52,9,1.6,[[0,6.4,7.6]],M.sand);arch(-26,4,36,9,1.6,[[4,4.4,6.6]],M.sand,'z');arch(26,4,36,9,1.6,[[4,4.4,6.6]],M.sand,'z');
 fountain(0,0,3.6);W.sundial(51,9);
 for(const x of[-9,9])W.shelves(x,-42.4,8,3,'x');
 const pl=new THREE.PointLight(0xffc880,220,70);pl.position.set(0,7,-29);scene.add(pl);const pl2=pl.clone();pl2.position.set(0,6,0);pl2.intensity=90;scene.add(pl2)}
/* ===== السوق ===== */
for(let x=72;x<=150;x+=10){if(Math.abs(x-90)<4||Math.abs(x-140)<4)continue;stall(x,29,'s');stall(x+5,39,'n')}
for(let x=72;x<=152;x+=9){const c=new THREE.Mesh(new THREE.PlaneGeometry(9,6),M.stripes);c.rotation.x=Math.PI/2;c.position.set(x,5.2,34);c.castShadow=true;scene.add(c)}
scales(90,41.4);for(let i=0;i<4;i++)box(115+i*1.3,31,1.1,1.1,.8,M.wood);box(140,41.4,3,1.3,1,M.wood);
/* ===== المكتبة ===== */
{const ops=[[0,6,8]];arch(0,101,40,10,1.4,ops,M.sand);box(-20,115,1.4,28,10,M.sand);box(20,115,1.4,28,10,M.sand);box(0,129,40,1.4,10,M.sand);box(0,115,40,28,.8,M.sand,10,false);dome(0,115,9,10.8);flat(0,115,38,26,M.carpet,.07,.2);
 W.shelves(-18.4,115,22,4,'z');W.shelves(18.4,115,22,4,'z');box(-8,107,3.4,1.4,1,M.wood);box(8,107,3.4,1.4,1,M.wood);flat(0,152,40,34,M.zel,.06,.25);astrolabe(0,150);
 const pl=new THREE.PointLight(0xffc880,140,60);pl.position.set(0,7,115);scene.add(pl)}
/* ===== الأسبلة والطرقات ===== */
{const ops=[[0,3,4.2]];arch(-100,21,7,6,.9,ops,M.sand);box(-100,23,5,3,.6,M.sand,5.6,false);fountain(-100,24,1.6);rocks(-70,36,4);const br=cyl(-67,35,.2,3,M.wood,0.2,6);br.rotation.z=1.5;
 for(let i=0;i<5;i++)box(-72+i*.6,33,.3,.3,.1,M.dark,.1,false);const pit=cyl(-74,36.5,1,.05,M.dark,.04,18);
 for(const[x,z]of[[-165,27],[-155,27],[-165,33],[-155,33]])cyl(x,z,.2,3.2,M.wood);box(-160,30,12,8,.3,M.wood,3.2,false);box(-160,26,6,.6,.5,M.wood,0,false);box(-160,34,6,.6,.5,M.wood,0,false)}
/* ===== البساتين ===== */
{for(let i=0;i<6;i++){const x=-34+(i%3)*30-(i%3?0:0),z=-130-Math.floor(i/3)*28;flat(x+(i%3?0:0),z,22,18,M.field,.05);box(x,z,20,16,.9,M.field,0,false)}
 for(const z of[-118,-150,-175])flat(0,z,92,1.2,M.water,.1);box(0,-110,10,6,.9,M.stone);flat(0,-110,8.4,4.4,M.water,.95);flat(-50,-140,22,18,M.earth,.05);rocks(-50,-140,9);
 box(50,-153,14,9,6,M.plaster);box(50,-153,15,10,.5,M.sand,6,false);for(let i=0;i<5;i++)cyl(46+i*2,-146,.5,1,M.sack,0,8,false,.6);
 const pl=[];for(let i=0;i<48;i++)pl.push([-70+(i%12)*12.7,-122-Math.floor(i/12)*18+rnd(-2,2),rnd(.9,1.2)]);palms(pl);const tr=[];for(let i=0;i<30;i++)tr.push([rnd(-80,80),rnd(-195,-112)]);trees(tr);clear.push([-100,-210,100,-104])}
/* ===== دار القضاء ===== */
{arch(112,-101,36,9,1.4,[[-9,4.2,6.8],[0,4.2,6.8],[9,4.2,6.8]],M.sand);box(94,-112,1.4,22,9,M.sand);box(130,-112,1.4,22,9,M.sand);box(112,-123,36,1.4,9,M.sand);box(112,-112,36,22,.8,M.sand,9,false);flat(112,-112,34,20,M.carpet,.07,.2);
 box(112,-120,16,4,.8,M.wood);for(let i=0;i<6;i++)cyl(100+i*5,-97,.35,5.5,M.marble,0,12,true);box(112,-97,34,2,.4,M.sand,5.5,false);for(const x of[-10,10])W.shelves(112+x,-122,6,3,'x');dome(112,-112,8,9.8);box(100,-105,3,1.2,1,M.wood);box(110,-105,3,1.2,1,M.wood);box(90,-105,3,1.2,1,M.wood);
 const pl=new THREE.PointLight(0xffc880,130,60);pl.position.set(112,6,-112);scene.add(pl)}
/* ===== بيوت وإنارة ===== */
const overlap=(x,z,w,d)=>solids.some(s=>x+w/2>s[0]-2&&x-w/2<s[2]+2&&z+d/2>s[1]-2&&z-d/2<s[3]+2)||clear.some(s=>x+w/2>s[0]&&x-w/2<s[2]&&z+d/2>s[1]&&z-d/2<s[3]);
const tryH=(x,z,w,d,h,f)=>{if(!overlap(x,z,w,d))house(x,z,w,d,h,f)};
for(let x=-180;x<=180;x+=13){const w=rnd(8,12),d=rnd(8,12);if(Math.abs(x)<34||(x>66&&x<156))continue;tryH(x,34-4.5-1.6-d/2,w,d,rnd(6,9),'s');tryH(x+2,34+4.5+1.6+d/2,w,d,rnd(6,9),'n')}
for(let z=70;z<=96;z+=13){tryH(-8,z,8,9,rnd(6,8),'e');tryH(8,z,8,9,rnd(6,8),'w')}
for(let z=-96;z<=28;z+=13)for(const[cx,f1,f2]of[[46,'e','w'],[-46,'e','w']]){tryH(cx-4.5-1.6-5,z,10,10,rnd(6,9),'e');tryH(cx+4.5+1.6+5,z,10,10,rnd(6,9),'w')}
const sp=[];for(let x=-180;x<=180;x+=22)if(Math.abs(x)>60||x%44===0)sp.push([x,28.6,rnd(.8,1.1)],[x+8,40,rnd(.8,1.1)]);palms(sp.filter(p=>!overlap(p[0],p[1],1,1)));
for(let x=-170;x<=170;x+=17){lamp(x,29.2);lamp(x+8,38.8)}for(let z=-90;z<=30;z+=20){lamp(41.5,z);lamp(-41.5,z)}
W.bake();
/* ===== مواضع المهام ===== */
const marks=TASKS.map(t=>{const g=new THREE.Group();const m=new THREE.MeshBasicMaterial({color:0xf3dc95,transparent:true,opacity:.22,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide});const b=new THREE.Mesh(new THREE.CylinderGeometry(.6,.6,16,12,1,true),m);b.position.y=8;g.add(b);const r=new THREE.Mesh(new THREE.TorusGeometry(1.2,.07,8,32).rotateX(Math.PI/2),new THREE.MeshBasicMaterial({color:0xf3dc95}));r.position.y=.08;g.add(r);g.position.set(t.at[0],0,t.at[1]);scene.add(g);return{t,g,m,r}});
const paint=()=>marks.forEach(k=>{const d=G.done[k.t.id];k.m.color.set(d?0x6be28e:0xf3dc95);k.r.material.color.set(d?0x6be28e:0xf3dc95)});
/* ===== اللاعب ===== */
const P={x:0,z:46,th:0,pit:0,bob:0},K={},J={x:0,y:0};let paused=true,tasking=false,near=null,started=false;
function collide(){for(let it=0;it<2;it++){for(const s of solids){const cx=clamp(P.x,s[0],s[2]),cz=clamp(P.z,s[1],s[3]),dx=P.x-cx,dz=P.z-cz,d=Math.hypot(dx,dz);if(d<.5){if(d>.0001){P.x+=dx/d*(.5-d);P.z+=dz/d*(.5-d)}else{P.x+=.5}}}for(const c of circs){const dx=P.x-c[0],dz=P.z-c[1],d=Math.hypot(dx,dz),rr=c[2]+.45;if(d<rr&&d>.0001){P.x=c[0]+dx/d*rr;P.z=c[1]+dz/d*rr}}}P.x=clamp(P.x,-185,185);P.z=clamp(P.z,-205,170)}
/* تحكم باللمس */
let jp=null,lp=null;const zl=$('#zl'),zr=document.body;
zl.addEventListener('pointerdown',e=>{jp={id:e.pointerId,x:e.clientX,y:e.clientY};zl.setPointerCapture(e.pointerId)});
zl.addEventListener('pointermove',e=>{if(!jp||e.pointerId!==jp.id)return;J.x=clamp((e.clientX-jp.x)/45,-1,1);J.y=clamp((jp.y-e.clientY)/45,-1,1);$('#knob i').style.transform=`translate(${J.x*22}px,${-J.y*22}px)`});
for(const n of['pointerup','pointercancel'])zl.addEventListener(n,()=>{jp=null;J.x=J.y=0;$('#knob i').style.transform=''});
const lz=$('#zr');lz.style.zIndex=0;lz.addEventListener('pointerdown',e=>{lp={id:e.pointerId,x:e.clientX,y:e.clientY};lz.setPointerCapture(e.pointerId)});
lz.addEventListener('pointermove',e=>{if(!lp||e.pointerId!==lp.id)return;P.th-=(e.clientX-lp.x)*.006;P.pit=clamp(P.pit-(e.clientY-lp.y)*.004,-1.1,1.1);lp.x=e.clientX;lp.y=e.clientY});
for(const n of['pointerup','pointercancel'])lz.addEventListener(n,()=>{lp=null});
$('#run').addEventListener('pointerdown',e=>{K.run=!K.run;$('#run').classList.toggle('on',K.run)});
const km={w:'f',ArrowUp:'f',s:'b',ArrowDown:'b',a:'l',d:'r'};addEventListener('keydown',e=>{if(km[e.key])K[km[e.key]]=1;if(e.key==='ArrowLeft')K.tl=1;if(e.key==='ArrowRight')K.tr=1;if(e.key==='Shift')K.run=1;if(e.key==='e')useAct()});addEventListener('keyup',e=>{if(km[e.key])K[km[e.key]]=0;if(e.key==='ArrowLeft')K.tl=0;if(e.key==='ArrowRight')K.tr=0;if(e.key==='Shift')K.run=0});
/* ===== المهام (محادثة صغيرة أسفل الشاشة) ===== */
const el=(t,c,x)=>{const e=document.createElement(t);if(c)e.className=c;if(x!=null)e.textContent=x;return e};
const shuf=a=>a.map(v=>[Math.random(),v]).sort((p,q)=>p[0]-q[0]).map(p=>p[1]);
let cur=null;
function openTask(t){if(tasking)return;tasking=true;cur={t,pi:0,mist:0};part()}
function closeTask(){$('#task').style.display='none';tasking=false;cur=null}
function part(){const t=cur.t,p=t.p[cur.pi],bx=$('#task');bx.replaceChildren();bx.style.display='block';bx.append(el('h3',0,t.id+' · '+t.t),el('div','h',REG[t.r]+(t.p.length>1?' · الخطوة '+(cur.pi+1)+'/'+t.p.length:'')),el('div',0,p.q));const next=()=>setTimeout(()=>{cur.pi++;cur.pi<t.p.length?part():fin()},450);
 if(p.k==='choose'){const o=shuf(p.o.map((x,i)=>[x,i]));const bs=o.map(([x,i])=>{const b=el('button','o',x);b.onclick=()=>{if(i===p.a){b.classList.add('ok');bs.forEach(z=>z.disabled=true);next()}else{b.classList.add('no');b.disabled=true;cur.mist++}};bx.append(b);return b})}
 else if(p.k==='order'){let k=0;const box=el('div','row');const log=el('div','h','');bx.append(box,log);shuf(p.steps.map((x,i)=>[x,i])).forEach(([x,i])=>{const b=el('button','o',x);b.onclick=()=>{if(b.disabled)return;if(i===k){b.classList.add('ok');b.disabled=true;k++;log.textContent=k+'/'+p.steps.length;if(k===p.steps.length)next()}else{b.classList.add('no');cur.mist++;setTimeout(()=>b.classList.remove('no'),400)}};box.append(b)})}
 else{let i=0;const items=shuf(p.items),it=el('div','ev',''),row=el('div','row'),cnt=el('div','h','');bx.append(it,row,cnt);const show=()=>{it.textContent=items[i][0];cnt.textContent=(i+1)+'/'+items.length};show();p.bins.forEach((x,bi)=>{const b=el('button','o',x);b.onclick=()=>{if(items[i][1]===bi){i++;if(i===items.length){next();it.textContent='✓'}else show()}else{b.classList.add('no');cur.mist++;setTimeout(()=>b.classList.remove('no'),400)}};row.append(b)})}}
function fin(){const t=cur.t,st=cur.mist===0?3:cur.mist<=2?2:1,bx=$('#task');G.done[t.id]=Math.max(G.done[t.id]||0,st);saveG();paint();hud();bx.replaceChildren(el('h3',0,'✓ أحسنت: '+t.t+'  '+'★'.repeat(st)+'☆'.repeat(3-st)),el('div','h','الدليل الشرعي:'),el('div','ev',t.ev[0]),el('div','h',t.ev[1]));const b=el('button','b','متابعة');b.onclick=closeTask;bx.append(b);
 if(TASKS.filter(x=>x.r===t.r).every(x=>G.done[x.id]))toast('أتممتَ منطقة: '+REG[t.r])}
function useAct(){if(near&&!tasking&&!paused)openTask(near.t)}$('#act').addEventListener('pointerdown',useAct);
/* ===== واجهة ===== */
function toast(m){const e=$('#ban');e.textContent=m;e.style.display='block';clearTimeout(toast.h);toast.h=setTimeout(()=>e.style.display='none',5000)}
function hud(){const n=Object.keys(G.done).length;$('#prog').textContent='◈ المهام '+n+'/18'}
const REGC=[[0,-4,60],[110,34,60],[0,115,45],[-100,34,70],[0,-150,70],[112,-112,40]];let lastR=-1;
function region(){let b=-1,bd=1e9;REGC.forEach((c,i)=>{const d=Math.hypot(P.x-c[0],P.z-c[1]);if(d<c[2]&&d<bd){bd=d;b=i}});if(b!==lastR&&b>=0){const e=$('#reg');e.textContent=REG[b];e.style.opacity=1;setTimeout(()=>e.style.opacity=0,2600)}lastR=b}
/* الخريطة */
const mm=$('#mm').getContext('2d'),X=x=>(x+190)*192/380,Z=z=>(z+210)*192/390;
function drawMap(){mm.fillStyle='#3a3020';mm.fillRect(0,0,192,192);mm.fillStyle='#8d8268';for(const c of[[0,34,380,9],[0,67,9,66],[46,-33,8,134],[-46,-33,8,134],[0,-100,92,6]])mm.fillRect(X(c[0]-c[2]/2),Z(c[1]-c[3]/2),c[2]*192/380,c[3]*192/390);mm.fillStyle='#d9b455';mm.fillRect(X(-26),Z(-44),52*192/380,66*192/390);
 for(const k of marks){mm.fillStyle=G.done[k.t.id]?'#6be28e':'#f3dc95';mm.beginPath();mm.arc(X(k.t.at[0]),Z(k.t.at[1]),3,0,7);mm.fill()}mm.save();mm.translate(X(P.x),Z(P.z));mm.rotate(-P.th);mm.fillStyle='#fff';mm.beginPath();mm.moveTo(0,-6);mm.lineTo(4,5);mm.lineTo(-4,5);mm.closePath();mm.fill();mm.restore()}
/* ===== السماء بحسب الوقت الحقيقي ===== */
let ovH=null,tcache=null,tc=0;const sv=new THREE.Vector3(),fogD=new THREE.Color(0xe9d6b0),fogN=new THREE.Color(0x0a0e1c),fogS=new THREE.Color(0xe9a070),fc=new THREE.Color();
function sky(){if(!tcache||now()-tc>30000){tcache=todayTimes();tc=now()}const h=ovH??local().h,t=tcache.t,sr=t.sunrise,ss=t.maghrib;let ang;if(h>=sr&&h<=ss)ang=Math.PI*(h-sr)/(ss-sr);else{const nl=24-(ss-sr),hh=h>ss?h-ss:h+24-ss;ang=Math.PI+Math.PI*hh/nl}
 const el_=Math.sin(ang);sv.set(Math.cos(ang),Math.max(el_,-.3),.3).normalize();U.sunPosition.value.copy(sv);const day=clamp(el_*3+.3,0,1),dusk=clamp(1-Math.abs(el_)*4,0,1)*(el_>-.2?1:0);
 sun.position.set(P.x+sv.x*250,Math.max(20,sv.y*250),P.z+sv.z*250);sun.target.position.set(P.x,0,P.z);sun.intensity=.05+2.6*day;sun.color.setHSL(.1,.5+.4*dusk,.8-.2*dusk);hemi.intensity=.3+.8*day;R.toneMappingExposure=.12+.42*day;
 fc.copy(fogN).lerp(fogD,day).lerp(fogS,dusk*.6);scene.fog.color.copy(fc);stars.material.opacity=1-day;stars.position.set(P.x,0,P.z);const nl=1-day;W.lamps.forEach(l=>l.material.emissiveIntensity=nl*3);for(const k in W.M){const q=W.M[k];if(q.envMapIntensity!==undefined)q.envMapIntensity=.15+.85*day}}
/* ===== صوت: طبيعة فقط (رياح وماء وخطوات) ===== */
let AC,wg,wt,ng;function audio(){if(AC)return;try{AC=new(window.AudioContext||window.webkitAudioContext)();const b=AC.createBuffer(1,AC.sampleRate*2,AC.sampleRate),d=b.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;ng=b;const mk=(f,t,q)=>{const s=AC.createBufferSource();s.buffer=b;s.loop=true;const fl=AC.createBiquadFilter();fl.type=t;fl.frequency.value=f;fl.Q.value=q||1;const g=AC.createGain();g.gain.value=0;s.connect(fl);fl.connect(g);g.connect(AC.destination);s.start();return g};wg=mk(420,'lowpass');wt=mk(2200,'bandpass',.8)}catch(e){}}
function step(){if(!AC||G.mute)return;const s=AC.createBufferSource();s.buffer=ng;const f=AC.createBiquadFilter();f.type='lowpass';f.frequency.value=700;const g=AC.createGain();g.gain.setValueAtTime(.07,AC.currentTime);g.gain.exponentialRampToValueAtTime(.001,AC.currentTime+.09);s.connect(f);f.connect(g);g.connect(AC.destination);s.start(0,Math.random(),.1)}
/* ===== الحوكمة: قفل الصلاة والحد اليومي ===== */
const LK=$('#lock');let lockT=null;
function showLock(s){if(!s){if(lockT){LK.style.display='none';lockT=null;paused=false;toast('تقبل الله طاعتكم، يمكنك الآن متابعة التعلم.')}return}
 paused=true;closeTask();$('#modal').classList.remove('show');LK.style.display='flex';const m=Math.floor(s.remain/60e3),sc=Math.floor(s.remain/1e3)%60,tm=String(m).padStart(2,'0')+':'+String(sc).padStart(2,'0');
 if(lockT!==s.type){lockT=s.type;LK.replaceChildren();LK.append(el('h1',0,s.type==='prayer'?'حان وقت صلاة '+s.name:s.type==='night'?'اللعبة مغلقة في وقت الليل':'انتهى وقتك اليومي'));if(s.type==='prayer')LK.append(el('div','t',tm));
  LK.append(el('p',0,s.type==='prayer'?'اترك اللعبة واذهب للوضوء والمسجد، وأدِّ الصلاة والسنن بخشوع. يُحفظ تقدمك تلقائيًا، وتُفتح اللعبة بعد 25 دقيقة.':s.type==='night'?'اللعب مغلق من الحادية عشرة ليلًا حتى أذان الفجر؛ للنوم المبكر والاستيقاظ لصلاة الفجر.':'أتممتَ حصتك التعليمية لهذا اليوم. قال النبي ﷺ: «نِعْمَتَانِ مَغْبُونٌ فِيهِمَا كَثِيرٌ مِنَ النَّاسِ: الصِّحَّةُ وَالْفَرَاغُ» (رواه البخاري). نلقاك غدًا بإذن الله.'));
  if(s.type==='prayer')LK.append(el('p','h','دعاء بعد الأذان: «اللهم رب هذه الدعوة التامة والصلاة القائمة، آتِ محمدًا الوسيلة والفضيلة، وابعثه مقامًا محمودًا الذي وعدته»'));LK.tm=LK.querySelector('.t')}
 if(LK.tm)LK.tm.textContent=tm}
setInterval(()=>{if(!started)return;const s=check(toast);showLock(s);const t=todayTimes(),n=local().h;const nx=['fajr','dhuhr','asr','maghrib','isha'].map(k=>[k,t.t[k]]).find(([k,v])=>v>n)||['fajr',t.t.fajr+24];$('#pr').textContent='🕌 '+PN[nx[0]]+' '+fmt(nx[1]);$('#tm').textContent='⏱ '+usedMin()+'/'+G.limit+' د'},1000);
/* ===== القائمة ===== */
function menu(){const sh=$('#sheet');sh.replaceChildren(el('h3',0,'الإعدادات'));paused=true;const sel=(opts,v,f)=>{const s=el('select');opts.forEach(([x,y])=>{const o=el('option',0,y);o.value=x;s.append(o)});s.value=v;s.onchange=()=>f(s.value);return s};
 sh.append(el('div','h','المدينة (لحساب أوقات الصلاة بلا إنترنت)'),sel(CITIES.map((c,i)=>[i,c[0]]),G.city,v=>{G.city=+v;saveG();tcache=null}));
 const gp=el('button','b s','استخدام موقعي (GPS)');gp.onclick=()=>navigator.geolocation&&navigator.geolocation.getCurrentPosition(p=>{let b=0,bd=1e9;CITIES.forEach((c,i)=>{const d=Math.hypot(c[1]-p.coords.latitude,c[2]-p.coords.longitude);if(d<bd){bd=d;b=i}});G.city=b;saveG();tcache=null;menu()});sh.append(gp,el('div','h','طريقة الحساب'),sel(METHODS.map((m,i)=>[i,m[0]]),G.method,v=>{G.method=+v;saveG();tcache=null}));
 sh.append(el('div','h','الحد اليومي بالدقائق (لا يزيد عن 60)'),sel([[30,'30'],[45,'45'],[60,'60']],G.limit,v=>{if(+v>G.limit&&G.pin&&prompt('رمز ولي الأمر')!==G.pin){menu();return}G.limit=+v;saveG()}));
 const pn=el('button','b s',G.pin?'تغيير رمز ولي الأمر':'تعيين رمز ولي الأمر');pn.onclick=()=>{if(G.pin&&prompt('الرمز الحالي')!==G.pin)return;const v=prompt('رمز جديد من 4 أرقام');if(v&&/^\d{4}$/.test(v)){G.pin=v;saveG();toast('تم الحفظ')}};sh.append(pn);
 const mu=el('button','b s',G.mute?'تشغيل أصوات الطبيعة':'كتم أصوات الطبيعة');mu.onclick=()=>{G.mute=!G.mute;saveG();menu()};sh.append(mu);
 const t=todayTimes().t;sh.append(el('div','ev',['fajr','dhuhr','asr','maghrib','isha'].map(k=>PN[k]+': '+fmt(t[k])).join('   ')),el('div','h','قفل الصلاة (25 دقيقة)، والحد اليومي، وإغلاق الليل: أنظمة ثابتة لا تُعطَّل. لا موسيقى ولا ذوات أرواح.'));const c=el('button','b','إغلاق');c.onclick=()=>{$('#modal').classList.remove('show');paused=false};sh.append(c);$('#modal').classList.add('show')}
$('#menu').addEventListener('pointerdown',menu);
/* ===== الحلقة ===== */
const clk=new THREE.Clock();let tt=0,stepT=0;
function resize(){const w=innerWidth,h=innerHeight;R.setSize(w,h,false);cam.aspect=w/h;cam.fov=w/h<1?78:66;cam.updateProjectionMatrix()}addEventListener('resize',resize);resize();
function frame(){requestAnimationFrame(frame);const dt=Math.min(.05,clk.getDelta());tt+=dt;
 if(started&&!paused&&!tasking){const sp=K.run?5.2:2.6,fx=(K.f?1:0)-(K.b?1:0)+J.y,sx=(K.r?1:0)-(K.l?1:0)+J.x;P.th+=((K.tl?1:0)-(K.tr?1:0))*1.6*dt;const mag=Math.min(1,Math.hypot(fx,sx));
  if(mag>.05){const f=[-Math.sin(P.th),-Math.cos(P.th)],r=[Math.cos(P.th),-Math.sin(P.th)];P.x+=(f[0]*fx+r[0]*sx)/Math.max(1,Math.hypot(fx,sx))*sp*mag*dt;P.z+=(f[1]*fx+r[1]*sx)/Math.max(1,Math.hypot(fx,sx))*sp*mag*dt;P.bob+=dt*(K.run?11:7);stepT+=dt;if(stepT>(K.run?.3:.5)){stepT=0;step()}}collide();tick(dt,toast);region()}
 near=null;let nd=1e9,tg=null;for(const k of marks){const d=Math.hypot(P.x-k.t.at[0],P.z-k.t.at[1]);k.g.children[0].material.opacity=.16+.08*Math.sin(tt*2+k.t.at[0]);if(!G.done[k.t.id]&&d<nd){nd=d;tg=k}if(d<3.2&&!tasking)near=k}
 $('#act').style.display=near&&!paused?'flex':'none';if(tg){const a=Math.atan2(tg.t.at[0]-P.x,tg.t.at[1]-P.z)-(P.th+Math.PI);$('#ar').style.transform=`rotate(${a}rad)`;$('#cn').textContent=Math.round(nd)+' م · '+tg.t.id}else $('#cn').textContent='أتممت جميع المهام';
 W.stepFountains(dt);sky();
 let fv=1e9;for(const f of W.fountains)fv=Math.min(fv,Math.hypot(P.x-f.x,P.z-f.z));if(AC){const mu=G.mute?0:1;wg.gain.value=mu*(.025+.015*Math.sin(tt*.4));wt.gain.value=mu*clamp(1-fv/18,0,1)*.05}
 cam.position.set(P.x,1.65+Math.sin(P.bob)*.045,P.z);cam.rotation.set(P.pit,P.th,0);
 R.render(scene,cam);if(Math.floor(tt*10)!==frame.l){frame.l=Math.floor(tt*10);drawMap()}}
paint();hud();
if(navigator.hardwareConcurrency&&navigator.hardwareConcurrency<=4){R.setPixelRatio(1.25);sun.shadow.mapSize.set(1024,1024)}
frame();$('#lh').textContent='جاهزة';const go=$('#go');go.style.display='inline-block';go.onclick=()=>{audio();started=true;paused=false;$('#load').remove();$('#menu').style.display='flex';region();const s=check(toast);showLock(s)};
window.__dbg={tp(x,z,t){P.x=x;P.z=z;P.th=t||0},hour(h){ovH=h},open(id){openTask(TASKS.find(t=>t.id===id))},solveAll(){TASKS.forEach(t=>G.done[t.id]=3);paint();hud()},G,P,lock(s){showLock(s)},start(){go.onclick()}};
