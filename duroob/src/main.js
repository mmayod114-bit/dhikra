import * as THREE from 'three';
const $=s=>document.querySelector(s),clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),rnd=(a,b)=>a+Math.random()*(b-a);
const L={ar:{title:'دروب العلم',coins:'عملات',know:'علم',gas:'انطلاق',brk:'فرامل',nit:'نيترو',menu:'القائمة',lang:'اللغة',garage:'المرآب',settings:'الإعدادات',limit:'تنبيه الاستراحة (دقيقة)',off:'بدون',notif:'تفعيل الإشعارات',close:'إغلاق',buy:'شراء',use:'استخدم',used:'مستخدمة',noc:'العملات لا تكفي',
 car_sedan:'سيدان',car_pickup:'بيك أب',car_sport:'رياضية',colors:'الألوان',models:'المركبات',q:'سؤال المحطة',ok:'أحسنت!',bad:'الإجابة الصحيحة موجودة بالأخضر',next:'المهمة التالية',
 s_market:'السوق',s_school:'المدرسة',s_library:'المكتبة',s_harbor:'الميناء',s_oasis:'الواحة',s_mountain:'سفح الجبل',s_mosque:'المسجد',s_tower:'البرج',
 breakT:'حان وقت الاستراحة',breakB:'لعبت مدة جيدة. قم وتحرّك واشرب ماء، وإن حان وقت الصلاة فبادر إليها. ثم عُد بنشاط.',cont:'بعد قليل',stop:'سأتوقف',
 welcome:'مرحبًا بعودتك',streak:'أيام متتالية',tips:['العلم نور، وكل محطة تزيدك علمًا.','النيترو يُشحن بجمع الجواهر.','اضغط انطلاق وحرّك العصا يسارًا ويمينًا.','لا موسيقى ولا قمار ولا كائنات حية: لعب نظيف.'],
 mission:'المهمة',bonus:'مكافأة السرعة',reset:'إعادة التقدّم',nowarn:'خارج الخريطة'},
en:{title:'Roads of Knowledge',coins:'Coins',know:'Knowledge',gas:'GO',brk:'BRAKE',nit:'NITRO',menu:'Menu',lang:'Language',garage:'Garage',settings:'Settings',limit:'Break reminder (min)',off:'Off',notif:'Enable notifications',close:'Close',buy:'Buy',use:'Use',used:'In use',noc:'Not enough coins',
 car_sedan:'Sedan',car_pickup:'Pickup',car_sport:'Sport',colors:'Colors',models:'Vehicles',q:'Station question',ok:'Well done!',bad:'The right answer is in green',next:'Next mission',
 s_market:'Market',s_school:'School',s_library:'Library',s_harbor:'Harbor',s_oasis:'Oasis',s_mountain:'Mountain foot',s_mosque:'Mosque',s_tower:'Tower',
 breakT:'Time for a break',breakB:'You have played for a good while. Stand up, stretch, drink water, and if it is prayer time, go pray. Come back refreshed.',cont:'Later',stop:'I will stop',
 welcome:'Welcome back',streak:'day streak',tips:['Knowledge is light: every station adds to yours.','Collect gems to charge the nitro.','Hold GO and slide the stick left or right.','No music, no gambling, no living beings: clean play.'],
 mission:'Mission',bonus:'Speed bonus',reset:'Reset progress',nowarn:'Out of bounds'}};
const Q=[['كم عدد أركان الإسلام؟','How many pillars does Islam have?',['3','4','5','6'],['3','4','5','6'],2],['كم عدد الصلوات المفروضة يوميًا؟','How many daily prayers are obligatory?',['3','4','5','6'],['3','4','5','6'],2],['أطول سورة في القرآن؟','Longest chapter of the Quran?',['البقرة','النساء','الكهف','يس'],['Al-Baqarah','An-Nisa','Al-Kahf','Ya-Sin'],0],['شهر الصيام هو؟','The month of fasting is?',['شعبان','رمضان','رجب','شوال'],['Shaban','Ramadan','Rajab','Shawwal'],1],['قبلة المسلمين؟','The Muslim qibla is?',['القدس','المدينة','الكعبة','عرفات'],['Jerusalem','Medina','The Kaaba','Arafat'],2],['عدد سور القرآن؟','Number of chapters in the Quran?',['100','110','114','120'],['100','110','114','120'],2],['خاتم الأنبياء؟','The final Prophet?',['موسى','عيسى','محمد ﷺ','إبراهيم'],['Moses','Jesus','Muhammad ﷺ','Abraham'],2],['الملَك الموكّل بالوحي؟','The angel of revelation?',['ميكائيل','جبريل','إسرافيل','رضوان'],['Michael','Gabriel','Israfil','Ridwan'],1],['إلى أي مدينة هاجر النبي ﷺ؟','To which city did the Prophet ﷺ migrate?',['الطائف','دمشق','المدينة','أريحا'],['Taif','Damascus','Medina','Jericho'],2],['نسبة زكاة النقود؟','Zakat rate on savings?',['1%','2.5%','5%','10%'],['1%','2.5%','5%','10%'],1],['ركعات صلاة الفجر؟','Rakahs of Fajr?',['2','3','4','5'],['2','3','4','5'],0],['الحج يكون في شهر؟','Hajj takes place in the month of?',['رمضان','محرم','ذو الحجة','صفر'],['Ramadan','Muharram','Dhul-Hijjah','Safar'],2],
['أول مسجد بُني في الإسلام؟','First mosque built in Islam?',['قباء','الأقصى','النبوي','الحرام'],['Quba','Al-Aqsa','Nabawi','Haram'],0],['عدد أجزاء القرآن؟','Number of Juz in the Quran?',['20','30','40','60'],['20','30','40','60'],1],['السورة التي تُسمّى قلب القرآن؟','Which chapter is called the heart of the Quran?',['يس','الملك','الكهف','الرحمن'],['Ya-Sin','Al-Mulk','Al-Kahf','Ar-Rahman'],0],['أول الخلفاء الراشدين؟','First of the rightly-guided caliphs?',['عمر','عثمان','أبو بكر','علي'],['Umar','Uthman','Abu Bakr','Ali'],2],['ليلة القدر في؟','The Night of Decree is in?',['العشر الأواخر من رمضان','شعبان','محرم','ذي الحجة'],['Last ten of Ramadan','Shaban','Muharram','Dhul-Hijjah'],0],['كم نبيًا ذُكر اسمه في القرآن؟','Prophets named in the Quran?',['15','25','35','45'],['15','25','35','45'],1],['ما أول ما نزل من القرآن؟','First revelation of the Quran?',['اقرأ','المدثر','الفاتحة','الإخلاص'],['Iqra','Al-Muddaththir','Al-Fatiha','Al-Ikhlas'],0],['الركن الخامس من أركان الإسلام؟','The fifth pillar of Islam?',['الصوم','الزكاة','الحج','الصلاة'],['Fasting','Zakat','Hajj','Prayer'],2]];
const CARS={sedan:{l:4.4,w:1.9,h:.8,cab:.7,p:0},pickup:{l:4.9,w:2.1,h:1.1,cab:.8,p:150},sport:{l:4.3,w:2.0,h:.6,cab:.5,p:400}};
const COLS=[[0xe0b84a,0],[0x2f9e6b,30],[0x3b82c4,30],[0xe8e8e8,30],[0xb23a48,60],[0x7a4bb0,60]];
const STN=[{k:'market',x:0,z:0,c:0xe0b84a},{k:'school',x:200,z:200,c:0x7fc8ff},{k:'library',x:-200,z:100,c:0xb98dff},{k:'harbor',x:100,z:-200,c:0x4fd1c5},{k:'oasis',x:450,z:0,c:0x6be28e},{k:'mountain',x:-450,z:0,c:0xff9d5c},{k:'mosque',x:0,z:200,c:0xffffff},{k:'tower',x:-100,z:-100,c:0xff6b6b}];
let S={lang:(navigator.language||'ar').startsWith('en')?'en':'ar',coins:0,know:0,car:'sedan',col:0,own:['sedan','c0'],limit:20,day:'',streak:0,done:0};
try{Object.assign(S,JSON.parse(localStorage.getItem('dd3')||'{}'))}catch(e){}
const save=()=>{try{localStorage.setItem('dd3',JSON.stringify(S))}catch(e){}};
const t=k=>L[S.lang][k]??k;
function toast(m){const e=$('#toast');e.textContent=m;e.style.display='block';clearTimeout(toast.h);toast.h=setTimeout(()=>e.style.display='none',1700)}
function lang(){document.documentElement.lang=S.lang;document.documentElement.dir=S.lang==='ar'?'rtl':'ltr';document.title=t('title');$('#gas').textContent=t('gas');$('#brk').textContent=t('brk');$('#nit').textContent=t('nit');$('#lt').textContent=t('title');$('#lf').textContent=t('tips')[Math.floor(Math.random()*4)];hud()}
function hud(){$('#coins').textContent='◆ '+S.coins;$('#know').textContent='✦ '+S.know}
/* ===== المشهد ===== */
const cv=$('#c'),R=new THREE.WebGLRenderer({canvas:cv,antialias:true,powerPreference:'high-performance'});
R.setPixelRatio(Math.min(devicePixelRatio,2));R.shadowMap.enabled=true;R.shadowMap.type=THREE.PCFSoftShadowMap;
const scene=new THREE.Scene(),cam=new THREE.PerspectiveCamera(62,1,.5,1600);
scene.fog=new THREE.Fog(0x8fc7ff,120,700);
const hemi=new THREE.HemisphereLight(0xcfe6ff,0x405030,.8),sun=new THREE.DirectionalLight(0xfff1d0,1.6);
sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);const sc=sun.shadow.camera;sc.left=-90;sc.right=90;sc.top=90;sc.bottom=-90;sc.near=1;sc.far=500;scene.add(hemi,sun,sun.target);
const M=(c,o={})=>new THREE.MeshStandardMaterial(Object.assign({color:c,roughness:.85,metalness:.05},o));
const add=(m,x,y,z,p=scene)=>{m.position.set(x,y,z);p.add(m);return m};
const plane=(w,d,c,y,x=0,z=0)=>{const m=new THREE.Mesh(new THREE.PlaneGeometry(w,d),M(c));m.rotation.x=-Math.PI/2;m.receiveShadow=true;return add(m,x,y,z)};
plane(2400,2400,0x4a7a3a,0);plane(1000,1800,0xd9b872,.02,760,0);
const sea=plane(1800,700,0x1f6fb5,.03,0,-620);sea.material.roughness=.25;sea.material.metalness=.3;
const road=(w,d,x,z)=>plane(w,d,0x2a2f3d,.06,x,z),line=(w,d,x,z)=>plane(w,d,0xf7dc8a,.08,x,z);
for(const k of[-200,-100,0,100,200]){road(14,520,k,0);road(520,14,0,k);line(.5,520,k,0);line(520,.5,0,k)}
road(460,14,490,0);road(460,14,-490,0);line(460,.5,490,0);line(460,.5,-490,0);
/* مبانٍ بنافذ مضيئة */
const wc=document.createElement('canvas');wc.width=64;wc.height=128;{const g=wc.getContext('2d');g.fillStyle='#2d3552';g.fillRect(0,0,64,128);for(let y=0;y<16;y++)for(let x=0;x<8;x++){g.fillStyle=Math.random()<.45?'#ffd77a':'#171d33';g.fillRect(x*8+1,y*8+2,5,4)}}
const wt=new THREE.CanvasTexture(wc);wt.wrapS=wt.wrapT=THREE.RepeatWrapping;wt.colorSpace=THREE.SRGBColorSpace;
const bm=[0xb9c4e0,0xe0cfa8,0xa8c0b0].map(c=>M(c,{map:wt,emissive:0xffffff,emissiveMap:wt,emissiveIntensity:0,roughness:.7}));
const solids=[],circ=[];
function building(x,z,w,d,h,mi){const g=new THREE.BoxGeometry(w,h,d),uv=g.attributes.uv,sx=Math.max(w,d)/10,sy=h/10;for(let i=0;i<uv.count;i++)uv.setXY(i,uv.getX(i)*sx,uv.getY(i)*sy);const m=new THREE.Mesh(g,bm[mi]);m.castShadow=m.receiveShadow=true;add(m,x,h/2,z);solids.push({x,z,hw:w/2,hd:d/2})}
for(const bx of[-150,-50,50,150])for(const bz of[-150,-50,50,150]){
 if(bx===50&&bz===150)continue;
 for(const[ox,oz]of[[-18,-18],[18,-18],[-18,18],[18,18]]){if(Math.random()<.12)continue;const w=rnd(14,26),d=rnd(14,26),h=rnd(10,Math.random()<.2?90:42);building(bx+ox,bz+oz,Math.min(w,30),Math.min(d,30),h,Math.floor(Math.random()*3))}}
{ // مسجد ذهبي
 const gold=M(0xe0b84a,{metalness:.5,roughness:.35}),wall=M(0xf2ead2);add(new THREE.Mesh(new THREE.BoxGeometry(34,12,34),wall),50,6,150).castShadow=true;solids.push({x:50,z:150,hw:17,hd:17});
 const dome=new THREE.Mesh(new THREE.SphereGeometry(13,24,16,0,Math.PI*2,0,Math.PI/2),gold);dome.castShadow=true;add(dome,50,12,150);
 for(const[mx,mz]of[[30,130],[70,170]]){const mn=new THREE.Mesh(new THREE.CylinderGeometry(1.6,2,38,12),wall);mn.castShadow=true;add(mn,mx,19,mz);add(new THREE.Mesh(new THREE.ConeGeometry(2.4,7,12),gold),mx,41.5,mz);solids.push({x:mx,z:mz,hw:2,hd:2})}}
{ // برج
 const tw=new THREE.Mesh(new THREE.CylinderGeometry(5,8,150,20),M(0x9fb0d8,{metalness:.4,roughness:.3}));tw.castShadow=true;add(tw,-100,75,-130);add(new THREE.Mesh(new THREE.SphereGeometry(11,20,14),M(0xff6b6b,{emissive:0x551111})),-100,150,-130);circ.push({x:-100,z:-130,r:8})}
/* جبال وأشجار وكثبان */
for(let i=0;i<14;i++){const r=rnd(40,70),h=rnd(60,130),x=rnd(-690,-300),z=rnd(-200,650)*(Math.random()<.6?1:-.4);if(Math.abs(z)<45)continue;const m=new THREE.Mesh(new THREE.ConeGeometry(r,h,7),M(i%3?0x7a7f8a:0x8a7a6a,{flatShading:true}));m.castShadow=true;add(m,x,h/2,z);circ.push({x,z,r:r*.7})}
{const tr=new THREE.InstancedMesh(new THREE.CylinderGeometry(.6,.9,5,6),M(0x6b4a14),160),lv=new THREE.InstancedMesh(new THREE.ConeGeometry(4,11,7),M(0x2d7d3a,{flatShading:true}),160),d=new THREE.Object3D();
 for(let i=0;i<160;i++){const x=rnd(-690,-260),z=rnd(-250,690);if(Math.abs(z)<14||circ.some(c=>Math.hypot(c.x-x,c.z-z)<c.r+6)){d.position.set(0,-50,0)}else d.position.set(x,2.5,z);d.updateMatrix();tr.setMatrixAt(i,d.matrix);d.position.y+=6.5;d.updateMatrix();lv.setMatrixAt(i,d.matrix)}
 tr.castShadow=lv.castShadow=true;scene.add(tr,lv);
 const dn=new THREE.InstancedMesh(new THREE.SphereGeometry(1,14,10),M(0xe6c885),30);for(let i=0;i<30;i++){const s=rnd(25,60);d.position.set(rnd(290,700),-.2,rnd(-250,690));if(Math.abs(d.position.z)<30)d.position.z+=60;d.scale.set(s,rnd(2,4.5),s*rnd(.6,1.2));d.rotation.y=Math.random()*3;d.updateMatrix();dn.setMatrixAt(i,d.matrix)}d.scale.set(1,1,1);d.rotation.set(0,0,0);scene.add(dn)}
{const p=new THREE.Mesh(new THREE.CircleGeometry(24,28),M(0x2aa3d0,{roughness:.2}));p.rotation.x=-Math.PI/2;add(p,450,.1,0);for(let i=0;i<9;i++){const a=i/9*6.28,tt=new THREE.Mesh(new THREE.SphereGeometry(5,10,8),M(0x2f9e3a));add(tt,450+Math.cos(a)*32,6,Math.sin(a)*32)}}
const sk=new Float32Array(900);for(let i=0;i<300;i++){const a=Math.random()*6.28,b=Math.random()*1.4+.1,r=1100;sk.set([Math.cos(a)*Math.cos(b)*r,Math.sin(b)*r,Math.sin(a)*Math.cos(b)*r],i*3)}
const sg=new THREE.BufferGeometry();sg.setAttribute('position',new THREE.BufferAttribute(sk,3));const stars=new THREE.Points(sg,new THREE.PointsMaterial({color:0xffffff,size:3,transparent:true,opacity:0,fog:false}));scene.add(stars);
const sunBall=new THREE.Mesh(new THREE.SphereGeometry(40,16,12),new THREE.MeshBasicMaterial({color:0xfff1b0,fog:false}));scene.add(sunBall);
/* ===== المركبة ===== */
function makeCar(type,color){const c=CARS[type],g=new THREE.Group(),body=M(color,{metalness:.55,roughness:.3}),dk=M(0x15192b,{roughness:.4}),glass=M(0x9fd4ff,{metalness:.8,roughness:.1});
 const b=add(new THREE.Mesh(new THREE.BoxGeometry(c.w,c.h,c.l),body),0,.45+c.h/2,0,g);b.castShadow=true;
 const cb=add(new THREE.Mesh(new THREE.BoxGeometry(c.w*.86,c.cab,c.l*(type==='pickup'?.34:.5)),glass),0,.45+c.h+c.cab/2,type==='pickup'?c.l*.12:-c.l*.04,g);cb.castShadow=true;
 if(type==='pickup')add(new THREE.Mesh(new THREE.BoxGeometry(c.w*.9,.5,c.l*.36),dk),0,.45+c.h+.1,-c.l*.3,g);
 const hl=M(0xffffee,{emissive:0xffffaa,emissiveIntensity:1});for(const sx of[-1,1]){add(new THREE.Mesh(new THREE.BoxGeometry(.4,.25,.1),hl),sx*c.w*.34,.45+c.h*.6,c.l/2,g);add(new THREE.Mesh(new THREE.BoxGeometry(.4,.2,.1),M(0xff2222,{emissive:0xaa0000})),sx*c.w*.34,.45+c.h*.6,-c.l/2,g)}
 g.userData.w=[];for(const[sx,sz,f]of[[-1,1,1],[1,1,1],[-1,-1,0],[1,-1,0]]){const pv=new THREE.Group();pv.position.set(sx*c.w/2,.45,sz*c.l*.32);const w=new THREE.Mesh(new THREE.CylinderGeometry(.45,.45,.35,16).rotateZ(Math.PI/2),dk);w.castShadow=true;pv.add(w);g.add(pv);g.userData.w.push({pv,w,f})}
 return g}
let car=makeCar(S.car,COLS[S.col][0]);scene.add(car);
function setCar(){const p=car.position.clone(),r=car.rotation.y;scene.remove(car);car=makeCar(S.car,COLS[S.col][0]);car.position.copy(p);car.rotation.y=r;scene.add(car)}
/* ===== المحطات والجواهر ===== */
const stn=STN.map(s=>{const g=new THREE.Group(),m=new THREE.MeshBasicMaterial({color:s.c,transparent:true,opacity:.28,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide});
 add(new THREE.Mesh(new THREE.CylinderGeometry(4,4,90,18,1,true),m),0,45,0,g);const r=add(new THREE.Mesh(new THREE.TorusGeometry(7,.5,8,36),new THREE.MeshBasicMaterial({color:s.c})),0,.6,0,g);r.rotation.x=Math.PI/2;g.position.set(s.x,0,s.z);g.visible=false;scene.add(g);return{...s,g,r}});
const gemG=new THREE.OctahedronGeometry(1.1),gemM=new THREE.MeshStandardMaterial({color:0xf7dc8a,emissive:0xe0b84a,emissiveIntensity:.8,metalness:.6,roughness:.2}),gems=[];
for(let i=0;i<70;i++){const a=Math.random()<.5,k=[-200,-100,0,100,200][Math.floor(Math.random()*5)],v=rnd(-240,240);const m=new THREE.Mesh(gemG,gemM);m.position.set(a?k+rnd(-3,3):v,1.8,a?v:k+rnd(-3,3));m.castShadow=true;m.userData.t=0;scene.add(m);gems.push(m)}
/* ===== الحالة واللعب ===== */
const P={x:-12,z:-12,h:0,v:0,steer:0,nit:40,shake:0};let cur=null,tl=0,paused=false,playSec=0,dayT=.2,out=false;const K={};
car.position.set(P.x,0,P.z);
function nextMission(){let i;do{i=Math.floor(Math.random()*stn.length)}while(cur&&stn[i]===cur);if(cur)cur.g.visible=false;cur=stn[i];cur.g.visible=true;tl=Math.round(Math.hypot(cur.x-P.x,cur.z-P.z)/11+25);$('#tn').textContent=t('s_'+cur.k)}
function sheet(h){const m=$('#modal');$('#sheet').replaceChildren(...h);m.classList.add('show');paused=true}
function closeSheet(){$('#modal').classList.remove('show');paused=false}
const el=(tag,a={},...k)=>{const e=document.createElement(tag);for(const[x,v]of Object.entries(a)){if(x.startsWith('on'))e[x]=v;else if(x==='class')e.className=v;else e.setAttribute(x,v)}k.flat().forEach(c=>e.append(c?.nodeType?c:document.createTextNode(c??'')));return e};
function ask(){const lg=S.lang==='ar'?0:1,q=Q[Math.floor(Math.random()*Q.length)],opts=q[2+lg],bx=el('div'),bonus=Math.max(0,Math.floor(tl/2));
 const bs=opts.map((x,i)=>el('button',{class:'o',onclick:()=>{bs.forEach((b,j)=>{b.disabled=true;if(j===q[4])b.classList.add('ok')});const good=i===q[4];if(!good)bs[i].classList.add('no');
  if(good){S.coins+=20+bonus;S.know+=5;S.done++;toast(t('ok')+' +'+(20+bonus)+' ◆')}else{S.coins+=3;toast(t('bad'))}save();hud();setTimeout(()=>{closeSheet();nextMission()},1100)}},x));
 bx.append(el('h3',{},t('q')+' · '+t('s_'+cur.k)),el('p',{},q[lg]),...bs);if(bonus)bx.append(el('p',{class:'h'},t('bonus')+': +'+bonus));sheet([bx])}
function menu(){const lg=el('div',{class:'row'},...['ar','en'].map(l=>el('button',{class:'b'+(S.lang===l?'':' s'),onclick:()=>{S.lang=l;save();lang();menu()}},l==='ar'?'العربية':'English')));
 const sel=el('select',{style:'background:#ffffff14;color:inherit;border:1px solid #2b3868;border-radius:10px;padding:6px'},...[[0,t('off')],[10,'10'],[15,'15'],[20,'20'],[30,'30'],[45,'45']].map(([v,n])=>el('option',{value:v},n)));sel.value=S.limit;sel.onchange=()=>{S.limit=+sel.value;playSec=0;save()};
 const cars=el('div',{class:'row'},...Object.keys(CARS).map(k=>{const own=S.own.includes(k),on=S.car===k;return el('button',{class:'b'+(on?'':' s'),onclick:()=>{if(!own){if(S.coins<CARS[k].p)return toast(t('noc'));S.coins-=CARS[k].p;S.own.push(k)}S.car=k;save();hud();setCar();menu()}},t('car_'+k)+(own?(on?' ✓':''):' · ◆'+CARS[k].p))}));
 const cols=el('div',{class:'row'},...COLS.map(([c,p],i)=>{const own=S.own.includes('c'+i),sw=el('button',{class:'sw'+(S.col===i?' on':''),style:'background:#'+c.toString(16).padStart(6,'0'),title:own?'':'◆'+p,onclick:()=>{if(!own){if(S.coins<p)return toast(t('noc'));S.coins-=p;S.own.push('c'+i)}S.col=i;save();hud();setCar();menu()}});if(!own)sw.style.opacity='.45';return sw}));
 sheet([el('h2',{},t('menu')),el('h3',{},t('lang')),lg,el('h3',{},t('models')),cars,el('h3',{},t('colors')),cols,el('h3',{},t('limit')),sel,el('div',{},el('button',{class:'b s',onclick:()=>{try{Notification.requestPermission().then(r=>toast(r))}catch(e){}}},t('notif'))),el('p',{class:'h'},t('tips')[3]),el('button',{class:'b',onclick:closeSheet},t('close'))])}
$('#menu').onclick=menu;
/* ===== التحكم ===== */
const bind=(id,f)=>{const e=$(id);e.addEventListener('pointerdown',ev=>{ev.preventDefault();K[f]=1;e.classList.add('on')});for(const n of['pointerup','pointercancel','pointerleave'])e.addEventListener(n,()=>{K[f]=0;e.classList.remove('on')})};
bind('#gas','gas');bind('#brk','brk');bind('#nit','nit');
let sx0=null;const st=$('#stick');st.addEventListener('pointerdown',e=>{sx0=e.clientX;st.setPointerCapture(e.pointerId)});
st.addEventListener('pointermove',e=>{if(sx0===null)return;K.s=clamp((e.clientX-sx0)/55,-1,1);$('#knob i').style.transform='translateX('+K.s*24+'px)'});
for(const n of['pointerup','pointercancel'])st.addEventListener(n,()=>{sx0=null;K.s=0;$('#knob i').style.transform=''});
addEventListener('keydown',e=>{const k=e.key;if(k==='ArrowUp'||k==='w')K.kg=1;if(k==='ArrowDown'||k==='s')K.kb=1;if(k==='ArrowLeft'||k==='a')K.kl=1;if(k==='ArrowRight'||k==='d')K.kr=1;if(k===' ')K.nit=1});
addEventListener('keyup',e=>{const k=e.key;if(k==='ArrowUp'||k==='w')K.kg=0;if(k==='ArrowDown'||k==='s')K.kb=0;if(k==='ArrowLeft'||k==='a')K.kl=0;if(k==='ArrowRight'||k==='d')K.kr=0;if(k===' ')K.nit=0});
/* ===== الخريطة المصغّرة ===== */
const mm=$('#mm'),mx=mm.getContext('2d'),mb=document.createElement('canvas');mb.width=mb.height=224;{const g=mb.getContext('2d'),f=224/1500,X=v=>(v+750)*f;g.fillStyle='#2f5a2a';g.fillRect(0,0,224,224);g.fillStyle='#b8995a';g.fillRect(X(260),0,224,224);g.fillStyle='#1f6fb5';g.fillRect(0,0,224,X(-260));g.fillStyle='#8a93ab';for(const k of[-200,-100,0,100,200]){g.fillRect(X(k)-1,X(-250),2,X(250)-X(-250));g.fillRect(X(-250),X(k)-1,X(250)-X(-250),2)}g.fillRect(X(-700),X(0)-1,X(700)-X(-700),2)}
function drawMap(){mx.clearRect(0,0,224,224);mx.drawImage(mb,0,0);const f=224/1500,X=v=>(v+750)*f;if(cur){mx.fillStyle='#'+cur.c.toString(16).padStart(6,'0');mx.beginPath();mx.arc(X(cur.x),X(cur.z),6,0,7);mx.fill();mx.strokeStyle='#fff';mx.stroke()}
 mx.save();mx.translate(X(P.x),X(P.z));mx.rotate(-P.h+Math.PI);mx.fillStyle='#fff';mx.beginPath();mx.moveTo(0,-8);mx.lineTo(6,7);mx.lineTo(-6,7);mx.closePath();mx.fill();mx.restore()}
/* ===== الحلقة ===== */
function resize(){const w=innerWidth,h=innerHeight;R.setSize(w,h,false);cam.aspect=w/h;cam.fov=w/h<1?75:62;cam.updateProjectionMatrix()}addEventListener('resize',resize);resize();
const clock=new THREE.Clock(),tmp=new THREE.Color(),dayC=new THREE.Color(0x8fc7ff),nightC=new THREE.Color(0x060b1e);let last10=0;
function step(dt){
 const g=K.gas||K.kg,b=K.brk||K.kb,steer=clamp((K.s||0)+(K.kr?1:0)-(K.kl?1:0),-1,1),nit=(K.nit)&&P.nit>0;
 let acc=g?30:0;if(nit){acc+=34;P.nit=Math.max(0,P.nit-dt*28)}else P.nit=Math.min(100,P.nit+dt*2);
 if(b)acc-=v_sign(P.v)*46*(Math.abs(P.v)>.5?1:0)+(P.v<=.5?-18:0);
 P.v+=acc*dt;P.v-=P.v*(g?.25:.7)*dt;if(P.x>260)P.v-=P.v*.25*dt;
 const vmax=nit?62:42;P.v=clamp(P.v,-12,vmax);
 const gripK=P.v/(Math.abs(P.v)+7);P.steer+=(steer-P.steer)*Math.min(1,dt*9);P.h-=P.steer*1.7*dt*gripK;
 P.x+=Math.sin(P.h)*P.v*dt;P.z+=Math.cos(P.h)*P.v*dt;
 // حدود وتصادم
 if(P.z<-255){P.z=-255;P.v*=.5}const B=690;P.x=clamp(P.x,-B,B);P.z=clamp(P.z,-255,B);out=false;
 for(const s of solids){const cx=clamp(P.x,s.x-s.hw,s.x+s.hw),cz=clamp(P.z,s.z-s.hd,s.z+s.hd),dx=P.x-cx,dz=P.z-cz,d=Math.hypot(dx,dz);if(d<2.6){const n=d||1;P.x+=dx/n*(2.6-d);P.z+=dz/n*(2.6-d);if(Math.abs(P.v)>6)P.shake=.5;P.v*=.55}}
 for(const c of circ){const dx=P.x-c.x,dz=P.z-c.z,d=Math.hypot(dx,dz),rr=c.r+2.4;if(d<rr){P.x=c.x+dx/d*rr;P.z=c.z+dz/d*rr;if(Math.abs(P.v)>6)P.shake=.5;P.v*=.6}}
 // جواهر
 const now=performance.now();for(const m of gems){m.rotation.y+=dt*2;if(!m.visible){if(now-m.userData.t>40000)m.visible=true;continue}if(Math.hypot(m.position.x-P.x,m.position.z-P.z)<3.6){m.visible=false;m.userData.t=now;S.coins+=2;P.nit=Math.min(100,P.nit+12);hud();toast('+2 ◆')}}
 // المهمة
 if(cur){const dx=cur.x-P.x,dz=cur.z-P.z,d=Math.hypot(dx,dz);$('#dist').textContent=Math.round(d)+' m';
  const ang=Math.atan2(dx,dz)-P.h;$('#arrow').style.transform='rotate('+(-ang+Math.PI)*0+(ang*-1)+'rad)';
  cur.r.scale.setScalar(1+Math.sin(now/250)*.08);if(d<9){save();ask()}}
 tl=Math.max(0,tl-dt);$('#time').textContent='⏱ '+Math.ceil(tl)+'s';
 $('#sv').textContent=Math.round(Math.abs(P.v)*3.6);$('#nbar i').style.width=P.nit+'%';
}
const v_sign=v=>v>=0?1:-1;
function frame(){requestAnimationFrame(frame);const dt=Math.min(.05,clock.getDelta());
 if(!paused){step(dt);playSec+=dt;if(S.limit&&playSec>S.limit*60){playSec=0;const bt=t('breakT'),bb=t('breakB');try{if(Notification.permission==='granted'&&document.hidden)new Notification(bt,{body:bb})}catch(e){}
   sheet([el('h2',{},'⏳ '+bt),el('p',{},bb),el('button',{class:'b s',onclick:closeSheet},t('cont')),el('button',{class:'b',onclick:()=>{closeSheet();menu()}},t('stop'))])}}
 dayT=(dayT+dt/260)%1;const sy=Math.sin(dayT*6.2832),dayF=clamp(sy*3+.4,0,1);
 sun.position.set(P.x+Math.cos(dayT*6.2832)*300,Math.max(30,sy*300),P.z+120);sun.target.position.set(P.x,0,P.z);sun.intensity=.1+1.6*dayF;hemi.intensity=.18+.65*dayF;
 sunBall.position.set(P.x+Math.cos(dayT*6.2832)*900,sy*900,P.z-400);sunBall.visible=sy>-.05;
 tmp.copy(nightC).lerp(dayC,dayF);scene.background=tmp;scene.fog.color.copy(tmp);stars.position.set(P.x,0,P.z);stars.material.opacity=1-dayF;
 for(const m of bm)m.emissiveIntensity=(1-dayF)*.9;
 car.position.set(P.x,0,P.z);car.rotation.y=P.h;car.rotation.z=-P.steer*P.v*.0018;
 for(const w of car.userData.w){w.w.rotation.x+=P.v*dt/.45;if(w.f)w.pv.rotation.y=-P.steer*.5}
 const cx=P.x-Math.sin(P.h)*(11+P.v*.06),cz=P.z-Math.cos(P.h)*(11+P.v*.06);cam.position.x+=(cx-cam.position.x)*Math.min(1,dt*5);cam.position.z+=(cz-cam.position.z)*Math.min(1,dt*5);cam.position.y+=(5.6+P.v*.02-cam.position.y)*Math.min(1,dt*4);
 P.shake=Math.max(0,P.shake-dt*2);if(P.shake){cam.position.x+=rnd(-1,1)*P.shake*.5;cam.position.y+=rnd(-1,1)*P.shake*.4}
 cam.lookAt(P.x+Math.sin(P.h)*8,2.2,P.z+Math.cos(P.h)*8);
 R.render(scene,cam);if(performance.now()-last10>66){last10=performance.now();drawMap()}}
lang();
{const d=new Date().toISOString().slice(0,10);if(S.day!==d){const y=new Date(Date.now()-864e5).toISOString().slice(0,10);S.streak=S.day===y?S.streak+1:1;S.day=d;S.coins+=5;save();hud();setTimeout(()=>toast(t('welcome')+' · '+S.streak+' '+t('streak')+' (+5 ◆)'),1800)}}
nextMission();frame();
setTimeout(()=>{const l=$('#load');l.style.opacity=0;setTimeout(()=>l.remove(),700)},1400);
window.__dbg={tpTarget(){P.x=cur.x-3;P.z=cur.z-3},get P(){return P}};
