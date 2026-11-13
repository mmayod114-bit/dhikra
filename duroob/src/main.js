import * as THREE from 'three';
import {Sky} from 'three/examples/jsm/objects/Sky.js';
import {RoundedBoxGeometry} from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import {Q} from './q.js';
const $=s=>document.querySelector(s),clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),rnd=(a,b)=>a+Math.random()*(b-a);
const L={ar:{title:'دروب العلم',gas:'انطلاق',brk:'فرامل',nit:'نيترو',menu:'القائمة',lang:'اللغة',settings:'الإعدادات',limit:'تنبيه الاستراحة (دقيقة)',off:'بدون',notif:'تفعيل الإشعارات',close:'إغلاق',noc:'العملات لا تكفي',
 car_sedan:'سيدان',car_pickup:'بيك أب',car_sport:'رياضية',colors:'الألوان',models:'المركبات',hub:'مركز العلم',view:'الكاميرا',
 s_market:'السوق',s_school:'المدرسة',s_library:'المكتبة',s_harbor:'الميناء',s_oasis:'الواحة',s_mountain:'سفح الجبل',s_mosque:'ساحة المسجد',s_tower:'البرج',
 breakT:'حان وقت الاستراحة',breakB:'لعبت مدة جيدة. قم وتحرّك واشرب ماء، وإن حان وقت الصلاة فبادر إليها. ثم عُد بنشاط.',cont:'بعد قليل',stop:'سأتوقف',
 welcome:'مرحبًا بعودتك',streak:'أيام متتالية',cargo:'الحمولة',bonus:'مكافأة',quiet:'منطقة هادئة، احترم حرمة المسجد',
 tips:['العلم نور، وكل محطة تزيدك علمًا.','النيترو يُشحن بجمع الجواهر.','قد تتحطم الحمولة إن اصطدمت بقوة، فسِر بحكمة.','لعبة نظيفة: بلا موسيقى ولا قمار ولا كائنات حية.'],
 good:['أحسنت، بارك الله فيك!','إجابة صحيحة، زادك الله علمًا.','ممتاز! تقدّمت خطوة.'],bad:['ليس تمامًا، الصواب بالأخضر. لا بأس، العلم يُكتسب.','قريب، تعلّم الصواب وامضِ.'],
 free:['مهمة جديدة: ','المركز يطلب: '],wait:'أجب عن السؤال لتتابع الرحلة',finale:'أضأتَ مدينة المعرفة كلها، جزاك الله خيرًا! من الآن مهام حرة مفتوحة.',
 st:[['صندوق التمر','أهلًا بك في «دروب العلم». أضواء المدينة انطفأت، وسنُعيدها محطةً محطة. ابدأ بتوصيل صندوق التمر إلى السوق.'],['صندوق الكتب','أحسنت! الكتب تنتظر في المدرسة، فاحملها بحذر ولا تتعجل.'],['مصابيح جديدة','المكتبة تحتاج إلى مصابيح، وهي هشّة، فانتبه للمطبّات.'],['إمدادات السفن','سفن الميناء بانتظار المؤن، والطريق شمالًا.'],['ماء السقيا','هذا الماء لساحة المسجد. اخفض سرعتك قرب المسجد؛ فالمكان هادئ ومحترم.'],['قطع الإرسال','البرج يحتاج هذه القطع ليرسل الضوء إلى المدينة.'],['صندوق الدواء','الواحة بعيدة شرقًا، خذ الطريق السريع.'],['شعلة الأمل','آخر محطة عند سفح الجبل غربًا. بعدها تُضاء المدينة كلها.']]},
en:{title:'Roads of Knowledge',gas:'GO',brk:'BRAKE',nit:'NITRO',menu:'Menu',lang:'Language',settings:'Settings',limit:'Break reminder (min)',off:'Off',notif:'Enable notifications',close:'Close',noc:'Not enough coins',
 car_sedan:'Sedan',car_pickup:'Pickup',car_sport:'Sport',colors:'Colors',models:'Vehicles',hub:'Knowledge Hub',view:'Camera',
 s_market:'Market',s_school:'School',s_library:'Library',s_harbor:'Harbor',s_oasis:'Oasis',s_mountain:'Mountain foot',s_mosque:'Mosque plaza',s_tower:'Tower',
 breakT:'Time for a break',breakB:'You have played for a good while. Stand up, stretch, drink water, and if it is prayer time, go pray. Come back refreshed.',cont:'Later',stop:'I will stop',
 welcome:'Welcome back',streak:'day streak',cargo:'Cargo',bonus:'Bonus',quiet:'Quiet zone: respect the mosque',
 tips:['Knowledge is light: every station adds to yours.','Collect gems to charge the nitro.','Your cargo can break if you crash hard: drive wisely.','Clean play: no music, no gambling, no living beings.'],
 good:['Well done, may God bless you!','Correct, may God increase your knowledge.','Excellent! One step further.'],bad:['Not quite, the right one is in green. No worry, knowledge is earned.','Close, learn it and move on.'],
 free:['New job: ','The Hub asks: '],wait:'Answer the question to continue',finale:'You lit the whole City of Knowledge, may God reward you! Free jobs are open from now on.',
 st:[['Dates crate','Welcome to Roads of Knowledge. The city lights went out, and we will bring them back station by station. Start by delivering this crate of dates to the market.'],['Books crate','Well done! Books are waiting at the school. Carry them gently, no rush.'],['New lamps','The library needs new lamps. They are fragile, so mind the bumps.'],['Ship supplies','The harbor ships await supplies. The road goes north.'],['Sabeel water','This water is for the mosque plaza. Slow down near the mosque; the place is calm and respected.'],['Signal parts','The tower needs these parts to send light to the city.'],['Medicine box','The oasis is far to the east, take the highway.'],['Torch of hope','The last station is at the foot of the mountain in the west. Then the whole city lights up.']]}};
const CARGO=[[0xb98d22,'b'],[0x8a5a2b,'b'],[0xf7dc8a,'b'],[0x3b82c4,'b'],[0x3b82c4,'t'],[0x9fb0d8,'b'],[0xe8e8e8,'b'],[0xff9d5c,'b']];
const CARS={sedan:{l:4.4,w:1.9,h:.8,cab:.7,p:0,top:34},pickup:{l:4.9,w:2.1,h:1.1,cab:.8,p:150,top:32},sport:{l:4.3,w:2.0,h:.6,cab:.5,p:400,top:42}};
const COLS=[[0xe0b84a,0],[0x2f9e6b,30],[0x3b82c4,30],[0xe8e8e8,30],[0xb23a48,60],[0x7a4bb0,60]];
const STN=[{k:'market',x:0,z:0,c:0xe0b84a},{k:'school',x:200,z:200,c:0x7fc8ff},{k:'library',x:-200,z:100,c:0xb98dff},{k:'harbor',x:100,z:-200,c:0x4fd1c5},{k:'mosque',x:0,z:200,c:0xffffff},{k:'tower',x:-100,z:-100,c:0xff6b6b},{k:'oasis',x:450,z:0,c:0x6be28e},{k:'mountain',x:-450,z:0,c:0xff9d5c}];
const MOS={x:50,z:150,r:46};
let S={lang:(navigator.language||'ar').startsWith('en')?'en':'ar',coins:0,know:0,car:'sedan',col:0,own:['sedan','c0'],limit:20,day:'',streak:0,done:0,chap:0,view:'fp'};
try{Object.assign(S,JSON.parse(localStorage.getItem('dd3')||'{}'))}catch(e){}
const save=()=>{try{localStorage.setItem('dd3',JSON.stringify(S))}catch(e){}};
const t=k=>L[S.lang][k]??k,pick=a=>a[Math.floor(Math.random()*a.length)];
function toast(m){const e=$('#toast');e.textContent=m;e.style.display='block';clearTimeout(toast.h);toast.h=setTimeout(()=>e.style.display='none',1700)}
function lang(){document.documentElement.lang=S.lang;document.documentElement.dir=S.lang==='ar'?'rtl':'ltr';document.title=t('title');$('#gas').textContent=t('gas');$('#brk').textContent=t('brk');$('#nit').textContent=t('nit');$('#lt').textContent=t('title');$('#lf').textContent=pick(t('tips'));hud()}
function hud(){$('#coins').textContent='◆ '+S.coins;$('#know').textContent='✦ '+S.know}
/* ===== المشهد ===== */
const cv=$('#c'),R=new THREE.WebGLRenderer({canvas:cv,antialias:true,powerPreference:'high-performance'});
R.setPixelRatio(Math.min(devicePixelRatio,2));R.shadowMap.enabled=true;R.shadowMap.type=THREE.PCFSoftShadowMap;R.toneMapping=THREE.ACESFilmicToneMapping;R.toneMappingExposure=.55;
const scene=new THREE.Scene(),cam=new THREE.PerspectiveCamera(70,1,.3,2200);scene.add(cam);
scene.fog=new THREE.Fog(0xbcd6f0,140,900);
const SK=new Sky();SK.scale.setScalar(1800);scene.add(SK);const U=SK.material.uniforms;U.turbidity.value=5;U.rayleigh.value=1.6;U.mieCoefficient.value=.004;U.mieDirectionalG.value=.82;
const hemi=new THREE.HemisphereLight(0xcfe6ff,0x405030,.8),sun=new THREE.DirectionalLight(0xfff1d0,2.2);
sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);const sc=sun.shadow.camera;sc.left=-90;sc.right=90;sc.top=90;sc.bottom=-90;sc.near=1;sc.far=600;scene.add(hemi,sun,sun.target);
const head=new THREE.SpotLight(0xfff2c8,0,90,.5,.6);scene.add(head,head.target);
const M=(c,o={})=>new THREE.MeshStandardMaterial(Object.assign({color:c,roughness:.8,metalness:.05},o));
const add=(m,x,y,z,p=scene)=>{m.position.set(x,y,z);p.add(m);return m};
const plane=(w,d,c,y,x=0,z=0)=>{const m=new THREE.Mesh(new THREE.PlaneGeometry(w,d),M(c));m.rotation.x=-Math.PI/2;m.receiveShadow=true;return add(m,x,y,z)};
plane(2600,2600,0x4f8a3e,0);plane(1000,1800,0xdcbd78,.02,760,0);
const sea=plane(1800,700,0x1f78c0,.03,0,-620);sea.material.roughness=.2;sea.material.metalness=.35;
const road=(w,d,x,z)=>plane(w,d,0x2b303e,.06,x,z),line=(w,d,x,z)=>plane(w,d,0xf7dc8a,.08,x,z),walk=(w,d,x,z)=>plane(w,d,0xb8b2a2,.05,x,z);
for(const k of[-200,-100,0,100,200]){walk(20,520,k,0);walk(520,20,0,k);road(14,520,k,0);road(520,14,0,k);line(.5,520,k,0);line(520,.5,0,k)}
road(460,14,490,0);road(460,14,-490,0);line(460,.5,490,0);line(460,.5,-490,0);
/* ===== مبانٍ ناعمة بنافذ مضيئة ===== */
const wc=document.createElement('canvas');wc.width=64;wc.height=128;{const g=wc.getContext('2d');g.fillStyle='#c7cfe6';g.fillRect(0,0,64,128);for(let y=0;y<16;y++)for(let x=0;x<8;x++){g.fillStyle=Math.random()<.45?'#ffd77a':'#4a557c';g.fillRect(x*8+1,y*8+2,5,4)}}
const wt=new THREE.CanvasTexture(wc);wt.wrapS=wt.wrapT=THREE.RepeatWrapping;wt.colorSpace=THREE.SRGBColorSpace;
const bm=[0xf0c9a0,0xe8dcb8,0xb8d4c8,0xd9b8a8].map(c=>M(c,{map:wt,emissive:0xffffff,emissiveMap:wt,emissiveIntensity:0,roughness:.7}));
const solids=[],circ=[{x:MOS.x,z:MOS.z,r:MOS.r,m:1}];
function building(x,z,w,d,h,mi){const g=new RoundedBoxGeometry(w,h,d,3,1.2),uv=g.attributes.uv,sx=Math.max(w,d)/10,sy=h/10;for(let i=0;i<uv.count;i++)uv.setXY(i,uv.getX(i)*sx,uv.getY(i)*sy);const m=new THREE.Mesh(g,bm[mi]);m.castShadow=m.receiveShadow=true;add(m,x,h/2,z);solids.push({x,z,hw:w/2,hd:d/2})}
for(const bx of[-150,-50,50,150])for(const bz of[-150,-50,50,150]){
 if(bx===50&&bz===150)continue;
 for(const[ox,oz]of[[-18,-18],[18,-18],[-18,18],[18,18]]){if(Math.random()<.12)continue;building(bx+ox,bz+oz,rnd(14,26),rnd(14,26),rnd(10,Math.random()<.2?90:42),Math.floor(Math.random()*4))}}
{ // مسجد: محاط بسياج رمزي وساحة نجمية، لا يمكن الاقتراب منه
 const gold=M(0xe0b84a,{metalness:.5,roughness:.35}),wall=M(0xf6efdc);const b=add(new THREE.Mesh(new RoundedBoxGeometry(34,12,34,4,1.5),wall),MOS.x,6,MOS.z);b.castShadow=true;
 const dome=new THREE.Mesh(new THREE.SphereGeometry(13,32,18,0,Math.PI*2,0,Math.PI/2),gold);dome.castShadow=true;add(dome,MOS.x,12,MOS.z);add(new THREE.Mesh(new THREE.ConeGeometry(1.2,6,10),gold),MOS.x,27,MOS.z);
 for(const[mx,mz]of[[-20,-20],[20,20]]){const mn=new THREE.Mesh(new THREE.CylinderGeometry(1.6,2,38,14),wall);mn.castShadow=true;add(mn,MOS.x+mx,19,MOS.z+mz);add(new THREE.Mesh(new THREE.ConeGeometry(2.4,7,14),gold),MOS.x+mx,41.5,MOS.z+mz)}
 const tc=document.createElement('canvas');tc.width=tc.height=256;{const g=tc.getContext('2d');g.fillStyle='#e9dfc2';g.fillRect(0,0,256,256);g.strokeStyle='#b98d22';g.lineWidth=3;for(let r=0;r<2;r++){g.save();g.translate(128,128);g.rotate(r*Math.PI/8);g.beginPath();for(let i=0;i<16;i++){const a=i*Math.PI/8,rr=i%2?50:115;g.lineTo(Math.cos(a)*rr,Math.sin(a)*rr)}g.closePath();g.stroke();g.restore()}}
 const pm=new THREE.Mesh(new THREE.CircleGeometry(MOS.r-2,40),new THREE.MeshStandardMaterial({map:new THREE.CanvasTexture(tc),roughness:.9}));pm.rotation.x=-Math.PI/2;add(pm,MOS.x,.09,MOS.z);pm.receiveShadow=true;
 const bol=new THREE.InstancedMesh(new THREE.CylinderGeometry(.5,.6,1.6,8),gold,48),d=new THREE.Object3D();for(let i=0;i<48;i++){const a=i/48*6.2832;d.position.set(MOS.x+Math.cos(a)*(MOS.r+.5),.8,MOS.z+Math.sin(a)*(MOS.r+.5));d.updateMatrix();bol.setMatrixAt(i,d.matrix)}scene.add(bol)}
{const tw=new THREE.Mesh(new THREE.CylinderGeometry(5,8,150,20),M(0x9fb0d8,{metalness:.4,roughness:.3}));tw.castShadow=true;add(tw,-100,75,-130);add(new THREE.Mesh(new THREE.SphereGeometry(11,20,14),M(0xff6b6b,{emissive:0x551111})),-100,150,-130);circ.push({x:-100,z:-130,r:8})}
for(let i=0;i<14;i++){const r=rnd(40,70),h=rnd(60,130),x=rnd(-690,-300),z=rnd(-200,650)*(Math.random()<.6?1:-.4);if(Math.abs(z)<45)continue;const m=new THREE.Mesh(new THREE.ConeGeometry(r,h,7),M(i%3?0x7a7f8a:0x8a7a6a,{flatShading:true}));m.castShadow=true;add(m,x,h/2,z);circ.push({x,z,r:r*.7})}
{const tr=new THREE.InstancedMesh(new THREE.CylinderGeometry(.6,.9,5,6),M(0x6b4a14),160),lv=new THREE.InstancedMesh(new THREE.SphereGeometry(4.2,10,8),M(0x2d8a3a,{flatShading:true}),160),d=new THREE.Object3D();
 for(let i=0;i<160;i++){const x=rnd(-690,-260),z=rnd(-250,690);if(Math.abs(z)<14||circ.some(c=>Math.hypot(c.x-x,c.z-z)<c.r+6))d.position.set(0,-50,0);else d.position.set(x,2.5,z);d.updateMatrix();tr.setMatrixAt(i,d.matrix);d.position.y+=5;d.updateMatrix();lv.setMatrixAt(i,d.matrix)}
 tr.castShadow=lv.castShadow=true;scene.add(tr,lv);
 const dn=new THREE.InstancedMesh(new THREE.SphereGeometry(1,14,10),M(0xe6c885),30);for(let i=0;i<30;i++){const s=rnd(25,60);d.position.set(rnd(290,700),-.2,rnd(-250,690));if(Math.abs(d.position.z)<30)d.position.z+=60;d.scale.set(s,rnd(2,4.5),s*rnd(.6,1.2));d.rotation.y=Math.random()*3;d.updateMatrix();dn.setMatrixAt(i,d.matrix)}scene.add(dn)}
{const p=new THREE.Mesh(new THREE.CircleGeometry(24,28),M(0x2aa3d0,{roughness:.2}));p.rotation.x=-Math.PI/2;add(p,450,.1,0);for(let i=0;i<9;i++){const a=i/9*6.28,tt=new THREE.Mesh(new THREE.SphereGeometry(5,10,8),M(0x2f9e3a));add(tt,450+Math.cos(a)*32,6,Math.sin(a)*32)}}
/* غيوم ناعمة */
const clouds=[];{const cm=new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:.85,fog:false,depthWrite:false});for(let i=0;i<22;i++){const g=new THREE.Group();for(let j=0;j<5;j++){const s=new THREE.Mesh(new THREE.SphereGeometry(rnd(18,34),10,8),cm);s.scale.y=.45;s.position.set(j*24-48+rnd(-6,6),rnd(-4,6),rnd(-10,10));g.add(s)}g.position.set(rnd(-900,900),rnd(220,330),rnd(-900,900));scene.add(g);clouds.push(g)}}
/* أعمدة إنارة: تُضاء مع تقدّم القصة */
const lamps=[],halo=(()=>{const c=document.createElement('canvas');c.width=c.height=64;const g=c.getContext('2d'),r=g.createRadialGradient(32,32,2,32,32,32);r.addColorStop(0,'#fff6c8');r.addColorStop(1,'#fff6c800');g.fillStyle=r;g.fillRect(0,0,64,64);return new THREE.CanvasTexture(c)})();
{let n=0;for(const k of[-200,-100,0,100,200])for(const v of[-225,-125,-25,75,175])for(const sd of[0,1]){if(n>=48)break;const x=sd?k+9.5:v,z=sd?v:k+9.5,g=new THREE.Group();add(new THREE.Mesh(new THREE.CylinderGeometry(.18,.25,7,6),M(0x333a4d)),0,3.5,0,g);const hd=add(new THREE.Mesh(new THREE.SphereGeometry(.6,10,8),new THREE.MeshBasicMaterial({color:0x444a5c})),0,7.2,0,g),sp=add(new THREE.Sprite(new THREE.SpriteMaterial({map:halo,transparent:true,depthWrite:false,opacity:0,blending:THREE.AdditiveBlending,fog:false})),0,7.2,0,g);sp.scale.setScalar(9);g.position.set(x,0,z);scene.add(g);lamps.push({hd,sp});n++}}
function relight(){const on=Math.min(lamps.length,S.chap*6);lamps.forEach((l,i)=>{l.on=i<on;l.hd.material.color.set(l.on?0xfff2b0:0x444a5c)})}
const sk=new Float32Array(900);for(let i=0;i<300;i++){const a=Math.random()*6.28,b=Math.random()*1.4+.1,r=1500;sk.set([Math.cos(a)*Math.cos(b)*r,Math.sin(b)*r,Math.sin(a)*Math.cos(b)*r],i*3)}
const sg=new THREE.BufferGeometry();sg.setAttribute('position',new THREE.BufferAttribute(sk,3));const stars=new THREE.Points(sg,new THREE.PointsMaterial({color:0xffffff,size:3,transparent:true,opacity:0,fog:false}));scene.add(stars);
/* ===== المركبة (ناعمة) ===== */
const RB=(w,h,d,r=.25)=>new RoundedBoxGeometry(w,h,d,3,r);
function makeCar(type,color){const c=CARS[type],g=new THREE.Group(),body=M(color,{metalness:.5,roughness:.3}),dk=M(0x15192b,{roughness:.4}),glass=M(0x9fd4ff,{metalness:.8,roughness:.1});
 const b=add(new THREE.Mesh(RB(c.w,c.h,c.l,.3),body),0,.45+c.h/2,0,g);b.castShadow=true;
 const cb=add(new THREE.Mesh(RB(c.w*.86,c.cab,c.l*(type==='pickup'?.34:.5),.2),glass),0,.45+c.h+c.cab/2,type==='pickup'?c.l*.12:-c.l*.04,g);cb.castShadow=true;
 if(type==='pickup')add(new THREE.Mesh(RB(c.w*.9,.5,c.l*.36,.1),dk),0,.45+c.h+.1,-c.l*.3,g);
 const hl=M(0xffffee,{emissive:0xffffaa,emissiveIntensity:1});for(const sx of[-1,1]){add(new THREE.Mesh(RB(.4,.25,.1,.05),hl),sx*c.w*.34,.45+c.h*.6,c.l/2,g);add(new THREE.Mesh(RB(.4,.2,.1,.05),M(0xff2222,{emissive:0xaa0000})),sx*c.w*.34,.45+c.h*.6,-c.l/2,g)}
 g.userData.w=[];for(const[sx,sz,f]of[[-1,1,1],[1,1,1],[-1,-1,0],[1,-1,0]]){const pv=new THREE.Group();pv.position.set(sx*c.w/2,.45,sz*c.l*.32);const w=new THREE.Mesh(new THREE.CylinderGeometry(.45,.45,.35,16).rotateZ(Math.PI/2),dk);w.castShadow=true;pv.add(w);g.add(pv);g.userData.w.push({pv,w,f})}
 g.userData.top=.45+c.h+(type==='pickup'?.4:c.cab);g.userData.cz=type==='pickup'?-c.l*.3:-c.l*.05;return g}
let car,cargo=null;
function setCar(){const p=car?car.position.clone():new THREE.Vector3(-12,0,-12),r=car?car.rotation.y:0;if(car)scene.remove(car);car=makeCar(S.car,COLS[S.col][0]);car.position.copy(p);car.rotation.y=r;scene.add(car);cargo=null;if(cur)loadCargo()}
/* حمولة تتمايل */
function loadCargo(){if(cargo)car.remove(cargo);const[c,sh]=CARGO[cur.i%CARGO.length];cargo=new THREE.Mesh(sh==='t'?new THREE.CylinderGeometry(.7,.7,1.2,16):RB(1.2,1,1.2,.15),M(c,{roughness:.5}));cargo.castShadow=true;cargo.position.set(0,car.userData.top+.55,car.userData.cz);car.add(cargo);cargo.userData.l=new THREE.Vector2()}
/* ===== مراكز المحطات ===== */
const stn=STN.map((s,i)=>{const g=new THREE.Group(),m=new THREE.MeshBasicMaterial({color:s.c,transparent:true,opacity:.28,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide});
 add(new THREE.Mesh(new THREE.CylinderGeometry(4,4,90,18,1,true),m),0,45,0,g);const r=add(new THREE.Mesh(new THREE.TorusGeometry(7,.5,8,36),new THREE.MeshBasicMaterial({color:s.c})),0,.6,0,g);r.rotation.x=Math.PI/2;g.position.set(s.x,0,s.z);g.visible=false;scene.add(g);return{...s,g,r,i}});
const gemG=new THREE.OctahedronGeometry(1.1),gemM=new THREE.MeshStandardMaterial({color:0xf7dc8a,emissive:0xe0b84a,emissiveIntensity:.8,metalness:.6,roughness:.2}),gems=[];
for(let i=0;i<70;i++){const a=Math.random()<.5,k=[-200,-100,0,100,200][Math.floor(Math.random()*5)],v=rnd(-240,240);const m=new THREE.Mesh(gemG,gemM);m.position.set(a?k+rnd(-3,3):v,1.8,a?v:k+rnd(-3,3));m.castShadow=true;m.userData.t=0;scene.add(m);gems.push(m)}
/* ===== أجسام مرنة (مخاريط وبراميل وصناديق وكرات) ===== */
const props=[];{const cols=[0xff9d5c,0x3b82c4,0xe0b84a,0x2f9e6b,0xb23a48];
 for(let i=0;i<90;i++){const ty=i%4,a=Math.random()<.5,k=[-200,-100,0,100,200][Math.floor(Math.random()*5)],v=rnd(-240,240),x=a?k+rnd(-6,6):v,z=a?v:k+rnd(-6,6);if(Math.hypot(x-MOS.x,z-MOS.z)<MOS.r+8||Math.hypot(x+12,z+12)<12)continue;
  const col=pick(cols),m=ty===0?new THREE.Mesh(new THREE.ConeGeometry(.6,1.4,12),M(0xff7a2b)):ty===1?new THREE.Mesh(new THREE.CylinderGeometry(.6,.6,1.3,14),M(col)):ty===2?new THREE.Mesh(RB(1.2,1.2,1.2,.2),M(0xb98d22)):new THREE.Mesh(new THREE.SphereGeometry(.9,16,12),M(col,{roughness:.35}));
  const r=ty===3?.9:.8;m.castShadow=true;scene.add(m);props.push({m,x,z,vx:0,vz:0,r,y0:ty===0?.7:ty===1?.65:ty===2?.6:.9,sq:0,w:0})}}
/* ===== الحالة واللعب ===== */
const P={x:-12,z:-12,h:0,v:0,steer:0,nit:40,shake:0,pa:0,roll:0,pitch:0,jel:0,jv:0,hp:100};let cur=null,tl=0,paused=false,locked=false,playSec=0,dayT=.3,quiet=0;const K={};
setCar();car.position.set(P.x,0,P.z);
/* ===== المحادثة ===== */
const chat=$('#chat'),msgs=$('#msgs'),opts=$('#opts');let chatT;
function bubble(txt,who){const m=document.createElement('div');m.className='m '+who;if(who==='c'){const s=document.createElement('small');s.textContent='◈ '+t('hub');m.append(s)}m.append(document.createTextNode(txt));msgs.append(m);while(msgs.children.length>5)msgs.firstChild.remove();chat.classList.add('show');clearTimeout(chatT)}
function say(txt,ms=550){return new Promise(r=>{const d=document.createElement('div');d.className='m c';d.textContent='• • •';msgs.append(d);chat.classList.add('show');setTimeout(()=>{d.remove();bubble(txt,'c');r()},ms)})}
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
function hideChat(d=5000){clearTimeout(chatT);chatT=setTimeout(()=>{if(!locked){chat.classList.remove('show');msgs.replaceChildren()}},d)}
async function newMission(first){const free=S.chap>=STN.length;let i=free?Math.floor(Math.random()*STN.length):S.chap;if(free&&cur&&STN[i].k===cur.k)i=(i+1)%STN.length;if(cur)cur.g.visible=false;cur=stn[i];cur.g.visible=true;cur.i=free?Math.floor(Math.random()*8):i;P.hp=100;
 tl=Math.round(Math.hypot(cur.x-P.x,cur.z-P.z)/10+30);$('#tn').textContent=t('s_'+cur.k);loadCargo();$('#cargo').style.display='block';
 const[nm,txt]=t('st')[cur.i%8];$('#cn').textContent=t('cargo')+': '+nm;
 await say(free?pick(t('free'))+nm+' → '+t('s_'+cur.k):txt,first?900:500);hideChat(6000)}
async function arrive(){locked=true;await say(t('wait'),350);const lg=S.lang==='ar'?0:1,q=pick(Q),op=q[2+lg];await say(q[lg],700);opts.replaceChildren();
 const bs=op.map((x,i)=>{const b=document.createElement('button');b.textContent=x;b.onclick=async()=>{bs.forEach((z,j)=>{z.disabled=true;if(j===q[4])z.classList.add('ok')});if(i!==q[4])b.classList.add('no');bubble(x,'u');const good=i===q[4],bonus=Math.round((20+Math.max(0,Math.floor(tl/2)))*P.hp/100);
   if(good){S.coins+=20+bonus;S.know+=5;S.done++}else S.coins+=3;
   if(cur&&S.chap<STN.length&&cur.i===S.chap&&good){S.chap++;relight()}else if(S.chap<STN.length&&cur.i===S.chap){S.chap++;relight()}
   save();hud();await say((good?pick(t('good')):pick(t('bad')))+(good?'  +'+(20+bonus)+' ◆':''),600);opts.replaceChildren();
   if(S.chap===STN.length&&!S.fin){S.fin=1;save();await say(t('finale'),700)}
   await sleep(900);locked=false;await newMission();};opts.append(b);return b})}
const el=(tag,a={},...k)=>{const e=document.createElement(tag);for(const[x,v]of Object.entries(a)){if(x.startsWith('on'))e[x]=v;else if(x==='class')e.className=v;else e.setAttribute(x,v)}k.flat().forEach(c=>e.append(c?.nodeType?c:document.createTextNode(c??'')));return e};
function sheet(h){$('#sheet').replaceChildren(...h);$('#modal').classList.add('show');paused=true}
function closeSheet(){$('#modal').classList.remove('show');paused=false}
function menu(){const lg=el('div',{class:'row'},...['ar','en'].map(l=>el('button',{class:'b'+(S.lang===l?'':' s'),onclick:()=>{S.lang=l;save();lang();menu()}},l==='ar'?'العربية':'English')));
 const sel=el('select',{style:'background:#ffffff14;color:inherit;border:1px solid #2b3868;border-radius:10px;padding:6px'},...[[0,t('off')],[10,'10'],[15,'15'],[20,'20'],[30,'30'],[45,'45']].map(([v,n])=>el('option',{value:v},n)));sel.value=S.limit;sel.onchange=()=>{S.limit=+sel.value;playSec=0;save()};
 const cars=el('div',{class:'row'},...Object.keys(CARS).map(k=>{const own=S.own.includes(k),on=S.car===k;return el('button',{class:'b'+(on?'':' s'),onclick:()=>{if(!own){if(S.coins<CARS[k].p)return toast(t('noc'));S.coins-=CARS[k].p;S.own.push(k)}S.car=k;save();hud();setCar();menu()}},t('car_'+k)+(own?(on?' ✓':''):' · ◆'+CARS[k].p))}));
 const cols=el('div',{class:'row'},...COLS.map(([c,p],i)=>{const own=S.own.includes('c'+i),sw=el('button',{class:'sw'+(S.col===i?' on':''),style:'background:#'+c.toString(16).padStart(6,'0'),onclick:()=>{if(!own){if(S.coins<p)return toast(t('noc'));S.coins-=p;S.own.push('c'+i)}S.col=i;save();hud();setCar();menu()}});if(!own)sw.style.opacity='.45';return sw}));
 sheet([el('h2',{},t('menu')),el('h3',{},t('lang')),lg,el('h3',{},t('models')),cars,el('h3',{},t('colors')),cols,el('h3',{},t('limit')),sel,el('div',{},el('button',{class:'b s',onclick:()=>{try{Notification.requestPermission().then(r=>toast(r))}catch(e){}}},t('notif'))),el('p',{class:'h'},t('tips')[3]),el('button',{class:'b',onclick:closeSheet},t('close'))])}
$('#menu').onclick=menu;$('#view').onclick=()=>{S.view=S.view==='fp'?'tp':'fp';save()};
/* ===== التحكم ===== */
const bind=(id,f)=>{const e=$(id);e.addEventListener('pointerdown',ev=>{ev.preventDefault();K[f]=1;e.classList.add('on')});for(const n of['pointerup','pointercancel','pointerleave'])e.addEventListener(n,()=>{K[f]=0;e.classList.remove('on')})};
bind('#gas','gas');bind('#brk','brk');bind('#nit','nit');
let sx0=null;const st=$('#stick');st.addEventListener('pointerdown',e=>{sx0=e.clientX;st.setPointerCapture(e.pointerId)});
st.addEventListener('pointermove',e=>{if(sx0===null)return;K.s=clamp((e.clientX-sx0)/55,-1,1);$('#knob i').style.transform='translateX('+K.s*24+'px)'});
for(const n of['pointerup','pointercancel'])st.addEventListener(n,()=>{sx0=null;K.s=0;$('#knob i').style.transform=''});
const kmap={ArrowUp:'kg',w:'kg',ArrowDown:'kb',s:'kb',ArrowLeft:'kl',a:'kl',ArrowRight:'kr',d:'kr',' ':'nit'};
addEventListener('keydown',e=>{if(kmap[e.key])K[kmap[e.key]]=1;if(e.key==='v'){S.view=S.view==='fp'?'tp':'fp'}});addEventListener('keyup',e=>{if(kmap[e.key])K[kmap[e.key]]=0});
/* لوحة القيادة داخل السيارة */
const dash=new THREE.Group(),wheel=new THREE.Mesh(new THREE.TorusGeometry(.3,.04,8,24),M(0x111522));wheel.position.set(0,-.42,-.9);wheel.rotation.x=-.5;dash.add(wheel,add(new THREE.Mesh(RB(2.2,.3,.6,.1),M(0x1b2036)),0,-.62,-1.2,dash));cam.add(dash);
/* ===== الخريطة المصغّرة ===== */
const mm=$('#mm'),mx=mm.getContext('2d'),mb=document.createElement('canvas');mb.width=mb.height=224;{const g=mb.getContext('2d'),f=224/1500,X=v=>(v+750)*f;g.fillStyle='#2f5a2a';g.fillRect(0,0,224,224);g.fillStyle='#b8995a';g.fillRect(X(260),0,224,224);g.fillStyle='#1f6fb5';g.fillRect(0,0,224,X(-260));g.fillStyle='#8a93ab';for(const k of[-200,-100,0,100,200]){g.fillRect(X(k)-1,X(-250),2,X(250)-X(-250));g.fillRect(X(-250),X(k)-1,X(250)-X(-250),2)}g.fillRect(X(-700),X(0)-1,X(700)-X(-700),2);g.fillStyle='#e0b84a';g.beginPath();g.arc(X(MOS.x),X(MOS.z),4,0,7);g.fill()}
function drawMap(){mx.clearRect(0,0,224,224);mx.drawImage(mb,0,0);const f=224/1500,X=v=>(v+750)*f;if(cur){mx.fillStyle='#'+cur.c.toString(16).padStart(6,'0');mx.beginPath();mx.arc(X(cur.x),X(cur.z),6,0,7);mx.fill();mx.strokeStyle='#fff';mx.stroke()}
 mx.save();mx.translate(X(P.x),X(P.z));mx.rotate(-P.h+Math.PI);mx.fillStyle='#fff';mx.beginPath();mx.moveTo(0,-8);mx.lineTo(6,7);mx.lineTo(-6,7);mx.closePath();mx.fill();mx.restore()}
/* ===== الحلقة ===== */
function resize(){const w=innerWidth,h=innerHeight;R.setSize(w,h,false);cam.aspect=w/h;cam.fov=w/h<1?82:70;cam.updateProjectionMatrix()}addEventListener('resize',resize);resize();
const clock=new THREE.Clock(),fogD=new THREE.Color(0xbcd6f0),fogN=new THREE.Color(0x060b1e),tmp=new THREE.Color(),sv=new THREE.Vector3();let last10=0,lastV=0;
function hit(f){P.shake=Math.max(P.shake,f);P.hp=Math.max(0,P.hp-f*14);$('#cargo i').style.width=(P.hp*.7)+'px';$('#cargo i').style.background=P.hp>50?'#3ddc84':P.hp>25?'#e8b73a':'#d9534f'}
function step(dt){
 const g=!locked&&(K.gas||K.kg),b=K.brk||K.kb||locked,steer=clamp((K.s||0)+(K.kr?1:0)-(K.kl?1:0),-1,1),nit=!locked&&K.nit&&P.nit>0,c=CARS[S.car];
 let acc=g?30:0;if(nit){acc+=34;P.nit=Math.max(0,P.nit-dt*28)}else P.nit=Math.min(100,P.nit+dt*2);
 if(b){acc-=(P.v>.5?46:P.v<-.5?-46:0);if(P.v<=.5&&!locked)acc-=18}
 P.pa=acc;P.v+=acc*dt;P.v-=P.v*(g?.25:.7)*dt;if(P.x>260)P.v-=P.v*.25*dt;
 const dm=Math.hypot(P.x-MOS.x,P.z-MOS.z);let vmax=nit?c.top+16:c.top;if(dm<MOS.r+40){vmax=Math.min(vmax,9);if(quiet<=0){toast(t('quiet'));quiet=8}}quiet-=dt;
 P.v=clamp(P.v,-12,vmax);
 const gripK=P.v/(Math.abs(P.v)+7);P.steer+=(steer-P.steer)*Math.min(1,dt*9);P.h-=P.steer*1.7*dt*gripK;
 P.x+=Math.sin(P.h)*P.v*dt;P.z+=Math.cos(P.h)*P.v*dt;
 if(P.z<-255){P.z=-255;P.v*=.5}const B=690;P.x=clamp(P.x,-B,B);P.z=clamp(P.z,-255,B);
 const bump=f=>{if(Math.abs(P.v)>6){hit(f);P.jv+=P.v*.02}};
 for(const s of solids){const cx=clamp(P.x,s.x-s.hw,s.x+s.hw),cz=clamp(P.z,s.z-s.hd,s.z+s.hd),dx=P.x-cx,dz=P.z-cz,d=Math.hypot(dx,dz);if(d<2.6){const n=d||1;P.x+=dx/n*(2.6-d);P.z+=dz/n*(2.6-d);bump(Math.min(1,Math.abs(P.v)/20));P.v*=.55}}
 for(const o of circ){const dx=P.x-o.x,dz=P.z-o.z,d=Math.hypot(dx,dz),rr=o.r+2.4;if(d<rr){P.x=o.x+dx/d*rr;P.z=o.z+dz/d*rr;if(o.m)P.v*=.8;else{bump(Math.min(1,Math.abs(P.v)/20));P.v*=.6}}}
 // أجسام مرنة
 const fx=Math.sin(P.h),fz=Math.cos(P.h);
 for(const p of props){const dx=p.x-P.x,dz=p.z-P.z,d=Math.hypot(dx,dz);if(d<p.r+2.3&&d>.01){const nx=dx/d,nz=dz/d,sp=Math.max(5,Math.abs(P.v)*1.2);p.vx=nx*sp+fx*P.v*.3;p.vz=nz*sp+fz*P.v*.3;p.sq=.5;p.w=rnd(-6,6);P.v*=.985;p.x=P.x+nx*(p.r+2.35);p.z=P.z+nz*(p.r+2.35)}
  p.x+=p.vx*dt;p.z+=p.vz*dt;const dec=Math.exp(-1.6*dt);p.vx*=dec;p.vz*=dec;p.sq=Math.max(0,p.sq-dt*1.2);p.m.rotation.y+=p.w*dt*Math.min(1,Math.hypot(p.vx,p.vz)*.2);
  for(const s of solids){const cx=clamp(p.x,s.x-s.hw,s.x+s.hw),cz=clamp(p.z,s.z-s.hd,s.z+s.hd),ddx=p.x-cx,ddz=p.z-cz,dd=Math.hypot(ddx,ddz);if(dd<p.r){const n=dd||1;p.x+=ddx/n*(p.r-dd);p.z+=ddz/n*(p.r-dd);p.vx*=-.5;p.vz*=-.5}}
  const mdx=p.x-MOS.x,mdz=p.z-MOS.z,md=Math.hypot(mdx,mdz);if(md<MOS.r+1){p.x=MOS.x+mdx/md*(MOS.r+1);p.z=MOS.z+mdz/md*(MOS.r+1);p.vx*=-.4;p.vz*=-.4}
  const s=p.sq;p.m.position.set(p.x,p.y0*(1-s*.3)+Math.abs(Math.sin(s*9))*s*1.2,p.z);p.m.scale.set(1+s*.35,1-s*.45,1+s*.35)}
 // جواهر
 const now=performance.now();for(const m of gems){m.rotation.y+=dt*2;if(!m.visible){if(now-m.userData.t>40000)m.visible=true;continue}if(Math.hypot(m.position.x-P.x,m.position.z-P.z)<3.6){m.visible=false;m.userData.t=now;S.coins+=2;P.nit=Math.min(100,P.nit+12);hud();toast('+2 ◆')}}
 // المهمة
 if(cur){const dx=cur.x-P.x,dz=cur.z-P.z,d=Math.hypot(dx,dz);$('#dist').textContent=Math.round(d)+' m';
  $('#arrow').style.transform='rotate('+(-(Math.atan2(dx,dz)-P.h))+'rad)';cur.r.scale.setScalar(1+Math.sin(now/250)*.08);if(d<9&&!locked){save();arrive()}}
 tl=Math.max(0,tl-dt);$('#time').textContent='⏱ '+Math.ceil(tl)+'s';$('#sv').textContent=Math.round(Math.abs(P.v)*3.6);$('#nbar i').style.width=P.nit+'%';
 // هلام الجسم
 P.jv+=(-P.jel*60-P.jv*6-P.pa*.05)*dt;P.jel+=P.jv*dt;P.jel=clamp(P.jel,-.5,.5);
}
function frame(){requestAnimationFrame(frame);const dt=Math.min(.05,clock.getDelta());
 if(!paused){step(dt);playSec+=dt;if(S.limit&&playSec>S.limit*60){playSec=0;const bt=t('breakT'),bb=t('breakB');try{if(Notification.permission==='granted'&&document.hidden)new Notification(bt,{body:bb})}catch(e){}
   sheet([el('h2',{},'⏳ '+bt),el('p',{},bb),el('button',{class:'b s',onclick:closeSheet},t('cont')),el('button',{class:'b',onclick:()=>{closeSheet();menu()}},t('stop'))])}}
 dayT=(dayT+dt/300)%1;const ang=dayT*6.2832,sy=Math.sin(ang),dayF=clamp(sy*3+.4,0,1);
 sv.set(Math.cos(ang),sy,.35).normalize();U.sunPosition.value.copy(sv);SK.position.set(P.x,0,P.z);
 sun.position.set(P.x+sv.x*300,Math.max(30,sv.y*300),P.z+sv.z*300);sun.target.position.set(P.x,0,P.z);sun.intensity=.1+2.2*dayF;hemi.intensity=.15+.7*dayF;R.toneMappingExposure=.18+.4*dayF;
 tmp.copy(fogN).lerp(fogD,dayF);scene.fog.color.copy(tmp);stars.position.set(P.x,0,P.z);stars.material.opacity=1-dayF;
 for(const m of bm)m.emissiveIntensity=(1-dayF)*.9;for(const l of lamps)l.sp.material.opacity=l.on?(1-dayF)*.95:0;
 for(const c of clouds){c.position.x+=dt*3;if(c.position.x>1000)c.position.x=-1000;c.position.y=c.position.y}
 car.position.set(P.x,0,P.z);car.rotation.y=P.h;car.rotation.z=-P.steer*P.v*.0025;car.rotation.x=-P.jel*.5;
 const sq=P.jel;car.scale.set(1-sq*.12,1+Math.abs(sq)*.1,1+sq*.25);
 for(const w of car.userData.w){w.w.rotation.x+=P.v*dt/.45;if(w.f)w.pv.rotation.y=-P.steer*.5}
 if(cargo){const tx=-P.steer*P.v*.012,tz=-P.pa*.012;cargo.userData.l.x+=(tx-cargo.userData.l.x)*Math.min(1,dt*6);cargo.userData.l.y+=(tz-cargo.userData.l.y)*Math.min(1,dt*6);cargo.position.x=cargo.userData.l.x*30;cargo.rotation.z=cargo.userData.l.x*2;cargo.rotation.x=cargo.userData.l.y*2;cargo.position.z=car.userData.cz+cargo.userData.l.y*20}
 const fp=S.view==='fp';dash.visible=fp;wheel.rotation.z=-P.steer*1.3;car.children.forEach(ch=>{});
 const sinh=Math.sin(P.h),cosh=Math.cos(P.h);
 if(fp){cam.position.set(P.x+sinh*.15-cosh*.35*0,1.62+P.jel*.5,P.z+cosh*.15);cam.up.set(0,1,0);cam.lookAt(P.x+sinh*30,1.5-P.jel*3,P.z+cosh*30);cam.rotateZ(-P.steer*P.v*.0035)}
 else{const cx=P.x-sinh*(11+P.v*.06),cz=P.z-cosh*(11+P.v*.06);cam.position.x+=(cx-cam.position.x)*Math.min(1,dt*5);cam.position.z+=(cz-cam.position.z)*Math.min(1,dt*5);cam.position.y+=(5.6+P.v*.02-cam.position.y)*Math.min(1,dt*4);cam.lookAt(P.x+sinh*8,2.2,P.z+cosh*8)}
 P.shake=Math.max(0,P.shake-dt*2);if(P.shake){cam.position.x+=rnd(-1,1)*P.shake*.3;cam.position.y+=rnd(-1,1)*P.shake*.25}
 head.intensity=(1-dayF)*3;head.position.set(P.x+sinh*2,1.2,P.z+cosh*2);head.target.position.set(P.x+sinh*30,0,P.z+cosh*30);
 R.render(scene,cam);if(performance.now()-last10>66){last10=performance.now();drawMap()}}
lang();relight();
{const d=new Date().toISOString().slice(0,10);if(S.day!==d){const y=new Date(Date.now()-864e5).toISOString().slice(0,10);S.streak=S.day===y?S.streak+1:1;S.day=d;S.coins+=5;save();hud();setTimeout(()=>toast(t('welcome')+' · '+S.streak+' '+t('streak')+' (+5 ◆)'),1800)}}
setTimeout(()=>{const l=$('#load');l.style.opacity=0;setTimeout(()=>l.remove(),700)},1400);
newMission(true);frame();
window.__dbg={tpTarget(){P.x=cur.x-3;P.z=cur.z-3},tp(x,z,h){P.x=x;P.z=z;P.h=h||0},get P(){return P}};
