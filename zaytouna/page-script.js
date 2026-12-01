
/* ===== الإعدادات (عدّلها هنا إن اختلفت أسماء الواجهة الخلفية) ===== */
const SUBJECTS=[
 {id:'e1',name:'اللغة الإنجليزية (E1)'},
 {id:'arabic1',name:'اللغة العربية 1'},
 {id:'computing',name:'مقدمة في الحاسب'},
 {id:'math1',name:'الرياضيات 1'},
 {id:'physics1',name:'الفيزياء 1'},
 {id:'stats',name:'الإحصاء'}
];
const TYPES={lecture:'محاضرة',video:'فيديو',file:'ملف',summary:'ملخص',assignment:'مهمة',exam:'امتحان',link:'رابط'};
const API={materials:'/api/materials',announcements:'/api/announcements'};
const NEW_DAYS=7;
/* ================================================================== */

const $=id=>document.getElementById(id);
const store={
 get(k,d){try{const v=localStorage.getItem(k);return v?JSON.parse(v):d}catch{return d}},
 set(k,v){try{localStorage.setItem(k,JSON.stringify(v))}catch{}}
};
const state={subject:SUBJECTS[0].id,view:'subject',items:[],anns:[],user:null,loading:true,error:'',
 done:new Set(store.get('zy_done',[])),favs:new Set(store.get('zy_fav',[])),editing:null};
let pending=null,viewing=null,draftDone=false;const seenV=new Set(store.get('zy_seen',[])),liked=new Set(store.get('zy_likes',[]));const caps={};

function el(tag,props,...kids){
 const e=document.createElement(tag);
 for(const k in(props||{})){
  if(props[k]==null||props[k]===false)continue;
  if(k==='class')e.className=props[k];
  else if(k.startsWith('on'))e.addEventListener(k.slice(2),props[k]);
  else e.setAttribute(k,props[k]);
 }
 kids.flat().forEach(c=>{if(c!=null&&c!==false)e.append(c.nodeType?c:document.createTextNode(c))});
 return e;
}
function toast(msg){const t=$('toast');t.textContent=msg;t.classList.add('show');clearTimeout(toast.t);toast.t=setTimeout(()=>t.classList.remove('show'),3000)}
const UP=/^\/f\/[0-9a-f]{24}\.([a-z0-9]{2,5})$/;
function safeUrl(u){if(UP.test(u))return u;try{const x=new URL(u);return(x.protocol==='https:'||x.protocol==='http:')?x.href:''}catch{return''}}
const subName=id=>id==='library'?'المصحف والمكتبة':(SUBJECTS.find(s=>s.id===id)||{name:id}).name;
const keyOf=m=>String(m.id!=null?m.id:m.subject+'|'+m.title);
const ts=m=>Date.parse(m.created_at||m.createdAt||'')||0;
const isNew=m=>ts(m)&&(Date.now()-ts(m))<NEW_DAYS*864e5;
function ask(msg){return new Promise(res=>{const d=$('dlg');$('dMsg').textContent=msg;d.returnValue='';d.addEventListener('close',()=>res(d.returnValue==='ok'),{once:true});d.showModal()})}

/* ---- الوضع الليلي ---- */
function setTheme(t){document.documentElement.dataset.theme=t;store.set('zy_theme',t);$('themeBtn').textContent=t==='dark'?'الوضع النهاري':'الوضع الليلي'}
setTheme(store.get('zy_theme',matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light'));
$('themeBtn').addEventListener('click',()=>setTheme(document.documentElement.dataset.theme==='dark'?'light':'dark'));

/* ---- الروابط: يوتيوب وجوجل درايف تُعرض داخل الصفحة ---- */
function embedInfo(u,m){
 m=m||{};const cq=(m.clip_start!=null?'start='+m.clip_start:'')+(m.clip_end!=null?(m.clip_start!=null?'&':'')+'end='+m.clip_end:'');
 if(!u)return null;
 const up=u.match(UP);
 if(up){const e=up[1];
  if(e==='pdf')return{kind:'file',src:u};
  if(['png','jpg','jpeg','webp'].includes(e))return{kind:'img',src:u};
  if(e==='mp3')return{kind:'audio',src:u};
  if(e==='mp4')return{kind:'vfile',src:u+(m.clip_start!=null||m.clip_end!=null?'#t='+(m.clip_start||0)+(m.clip_end!=null?','+m.clip_end:''):'')};
  return{kind:'dl',src:u};
 }
 let x;try{x=new URL(u)}catch{return null}
 const h=x.hostname.replace(/^www\./,'');
 let id=null;
 if(h==='youtu.be')id=x.pathname.slice(1);
 else if(h==='youtube.com'||h==='m.youtube.com'){
  if(x.pathname==='/watch')id=x.searchParams.get('v');
  else{const m=x.pathname.match(/^\/(shorts|embed|live)\/([\w-]+)/);if(m)id=m[2]}
 }
 if(id&&/^[\w-]{6,20}$/.test(id))return{kind:'video',src:'https://www.youtube-nocookie.com/embed/'+id+(cq?'?'+cq:'')};
 if(/\.(mp4|webm|m4v|mov|ogv)$/i.test(x.pathname)&&x.protocol==='https:')return{kind:'vfile',src:u+(m.clip_start!=null||m.clip_end!=null?'#t='+(m.clip_start||0)+(m.clip_end!=null?','+m.clip_end:''):'')};
 if(h==='vimeo.com'){const vm=x.pathname.match(/^\/(\d{5,12})/);if(vm)return{kind:'video',src:'https://player.vimeo.com/video/'+vm[1]}}
 if(h==='facebook.com'||h==='m.facebook.com'||h==='fb.watch'){return{kind:'video',src:'https://www.facebook.com/plugins/video.php?show_text=false&href='+encodeURIComponent(u)}}
 if(h==='t.me'||h==='telegram.me'){const tm=x.pathname.match(/^\/(?:s\/)?([A-Za-z][\w]{3,31})\/(\d{1,10})/);if(tm)return{kind:'video',src:'https://t.me/'+tm[1]+'/'+tm[2]+'?embed=1&mode=tme'}}
 if(h==='drive.google.com'){
  const m=x.pathname.match(/\/file\/d\/([\w-]+)/)||(x.searchParams.get('id')?[0,x.searchParams.get('id')]:null);
  if(m&&/^[\w-]+$/.test(m[1]))return{kind:'file',src:'https://drive.google.com/file/d/'+m[1]+'/preview'};
 }
 return null;
}

/* ---- الهوية والصلاحيات ---- */
function isAdmin(){return !!state.user&&state.user.role==='admin'}
function manageable(){return isAdmin()?SUBJECTS:SUBJECTS.filter(s=>state.user&&state.user.subjects.includes(s.id))}

const _gc=new Map(),_gw=/^\/api\/(materials|portal\/places|events|announcements)(\?|$)/;
async function api(url,opts={}){
 const get=!opts.method||opts.method==='GET';if(get&&_gw.test(url)){const c=_gc.get(url);if(c&&Date.now()-c.t<20000)return c.d}else if(!get)_gc.clear();
 const h=Object.assign({'Content-Type':'application/json'},opts.headers||{});
 const ac=new AbortController(),tm=setTimeout(()=>ac.abort(),25000);let r;try{r=await fetch(url,Object.assign({signal:ac.signal},opts,{headers:h}))}catch(e){throw new Error(e&&e.name==='AbortError'?'انتهت المهلة، تحقّق من الإنترنت وأعد المحاولة.':'لا يوجد اتصال بالإنترنت.')}finally{clearTimeout(tm)}
 if(!r.ok){let m='تعذّر تنفيذ الطلب ('+r.status+')';try{const j=await r.json();if(j&&(j.error||j.message))m=j.error||j.message}catch{}throw new Error(m)}
 if(r.status===204)return null;
 try{const d=await r.json();if(get&&_gw.test(url))_gc.set(url,{t:Date.now(),d});return d}catch{return null}
}
const asList=d=>Array.isArray(d)?d:(d&&(d.items||d.materials||d.announcements||d.data))||[];

async function load(){
 state.loading=true;state.error='';render();
 try{state.items=asList(await api(API.materials+(manageable().length?'?all=1':'')))}
 catch(e){state.items=[];state.error=e.message}
 if(state.tab==='hub'&&typeof hubStack!=='undefined'){const t=hubStack[hubStack.length-1]||[];renderHub(t[0],t[1])}
 try{state.anns=asList(await api(API.announcements))}catch{state.anns=[]}
 state.loading=false;render();
 if(manageable().length)loadInbox();
 if(pending){
  const m=state.items.find(x=>keyOf(x)===pending);pending=null;
  if(m&&m.published!==false)openViewer(m);
 }
}

/* ---- التوجيه عبر الرابط ---- */
function route(){
 const h=location.hash.slice(1);if(!h){state.tab='home';return}
 const parts=h.split('/'),s=parts[0];
 const gm=h.match(/^g=(\d+)(?:&c=([\w]+))?/);
 if(gm){state.tab='board';state.bk='groups';state.deepG={id:Number(gm[1]),code:gm[2]||''};return}
 if(TABS.some(x=>x.id===s)&&s!=='home'){state.tab=s;return}
 state.tab='home';
 if(s==='favs'){state.view='favs'}
 else if(SUBJECTS.some(x=>x.id===s)){state.subject=s;state.view='subject'}
 if(parts[1])try{pending=decodeURIComponent(parts[1])}catch{}
}
window.addEventListener('hashchange',()=>{route();applyTab();render();if(pending&&!state.loading){const m=state.items.find(x=>keyOf(x)===pending);pending=null;if(m&&m.published!==false)openViewer(m)}});
function go(view,sub){if(state.tab!=='home')setTab('home',{noHash:true});state.view=view;if(sub)state.subject=sub;history.replaceState(null,'','#'+(view==='favs'?'favs':state.subject));render()}

function toggle(set,name,k){set.has(k)?set.delete(k):set.add(k);store.set(name,[...set])}
function visible(){return state.items.filter(m=>m.published!==false)}

/* ---- العرض ---- */
function render(){
 const pub=visible();
 $('stSub').textContent=SUBJECTS.length;
 $('stItems').textContent=pub.filter(m=>m.subject!=='library').length;$('stStreak').textContent=streak();
 $('stDone').textContent=pub.filter(m=>state.done.has(keyOf(m))).length;
 renderNav(pub);renderTiles(pub);renderAnns();renderList(pub);{document.querySelectorAll('.pinfo').forEach(x=>x.remove());const cs=SUBJECTS.find(x=>x.id===state.subject);if(state.view==='subject'&&cs&&cs.d&&$('list'))$('list').before(el('div',{class:'card pinfo'},el('b',{},cs.name),el('p',{class:'hint'},cs.d)))}renderAdmin();renderTabs();renderSoon();renderResume();
}
function renderNav(pub){
 const nav=$('subjects');nav.replaceChildren();
 nav.append(el('button',{type:'button',onclick:()=>setTab('hub')},el('span',{},'→ الأقسام')));
 SUBJECTS.forEach(s=>{
  if(state.sec&&s.sec!==state.sec)return;
  const n=pub.filter(m=>m.subject===s.id).length;
  nav.append(el('button',{type:'button','aria-current':String(state.view==='subject'&&s.id===state.subject),onclick:()=>go('subject',s.id)},el('span',{},s.name),el('span',{class:'cnt'},n)));
 });
 nav.append(el('hr'));
 const fc=pub.filter(m=>state.favs.has(keyOf(m))).length;
 nav.append(el('button',{type:'button','aria-current':String(state.view==='favs'),onclick:()=>go('favs')},el('span',{},'المفضلة'),el('span',{class:'cnt'},fc)));
}
function renderAnns(){
 const an=$('anns');an.replaceChildren();
 state.anns.slice(0,3).forEach(a=>an.append(el('div',{class:'ann'},el('h4',{},a.title||''),a.body?el('p',{},a.body):null)));
}
function card(m,i){
 const k=keyOf(m),u=safeUrl(m.url||''),fav=state.favs.has(k),dn=state.done.has(k),emb=embedInfo(u);
 return el('article',{class:'card'+(m.pinned?' pin':'')+(dn?' dn':''),style:'--i:'+Math.min(i||0,12)+';--ac:'+((SUBJ[m.subject]||{}).c||'#4a5d23')},
  el('div',{class:'tags'},
   el('span',{class:'tag'},TYPES[m.type]||m.type||''),
   m.week?el('span',{class:'tag gray'},'الأسبوع '+m.week):null,
   state.view==='favs'?el('span',{class:'tag gray'},subName(m.subject)):null,
   m.pinned?el('span',{class:'tag gold'},'مثبّت'):null,m.likes?el('span',{class:'tag gray'},'♥ '+m.likes):null,
   isNew(m)?el('span',{class:'tag new'},'جديد'):null),
  el('div',{class:'ctop'},el('div',{class:'cic'},m.icon||(SUBJ[m.subject]||{}).ic||'📘'),el('h3',{},m.title||'')),
  el('p',{},m.description||''),
  el('div',{class:'row'},
   u?el('button',{class:'btn',type:'button',onclick:()=>openViewer(m)},emb&&emb.kind==='video'?'مشاهدة':'عرض المحتوى'):el('span',{class:'soon'},'يُتاح قريباً'),
   el('button',{class:'ic',type:'button','aria-pressed':String(fav),onclick:()=>{toggle(state.favs,'zy_fav',k);render()}},fav?'محفوظ':'حفظ'),
   el('button',{class:'ic',type:'button','aria-pressed':String(dn),onclick:()=>{toggle(state.done,'zy_done',k);syncXp();render()}},dn?'منجز':'إنجاز'),
   el('button',{class:'ic',type:'button','aria-label':'المزيد',onclick:()=>matMenu(m,k,u,emb)},'⋮'))
 );
}
function renderList(pub){
 pub=pub||visible();
 const list=$('list'),prog=$('prog');
 list.replaceChildren();
 if(state.loading){list.className='grid';for(let i=0;i<3;i++)list.append(el('div',{class:'card sk','aria-hidden':'true'}));prog.hidden=true;return}
 if(state.error){list.className='';prog.hidden=true;list.append(el('div',{class:'empty'},el('p',{},state.user?'تعذّر تحميل المحتوى: '+state.error:'المحتوى قيد التجهيز حالياً. يرجى العودة لاحقاً.'),el('button',{class:'btn',type:'button',onclick:load},'إعادة المحاولة')));return}
 const scope=state.view==='favs'?pub.filter(m=>state.favs.has(keyOf(m))):pub.filter(m=>m.subject===state.subject);
 // فلتر الأسابيع
 const wf=$('weekF'),wcur=wf.value;
 const weeks=[...new Set(scope.map(m=>m.week).filter(Boolean))].sort((a,b)=>a-b);
 wf.replaceChildren(el('option',{value:''},'كل الأسابيع'),...weeks.map(w=>el('option',{value:String(w)},'الأسبوع '+w)));
 wf.value=weeks.map(String).includes(wcur)?wcur:'';
 // التقدم
 if(state.view==='subject'&&scope.length){
  const d=scope.filter(m=>state.done.has(keyOf(m))).length,p=Math.round(d/scope.length*100);
  prog.hidden=false;prog.replaceChildren(el('div',{},'تقدّمك في المادة: '+d+' من '+scope.length+' ('+p+'%)'),el('div',{class:'tr'},el('span',{style:'width:'+p+'%'})));
 }else prog.hidden=true;
 // التصفية والترتيب
 const term=$('q').value.trim().toLowerCase(),tf=$('typeF').value,wk=$('weekF').value,so=$('sortF').value;
 const rows=scope.filter(m=>(!tf||m.type===tf)&&(!wk||String(m.week)===wk)&&(!term||((m.title||'')+' '+(m.description||'')).toLowerCase().includes(term)));
 rows.sort((a,b)=>{
  if(so==='new')return ts(b)-ts(a);
  if(so==='title')return(a.title||'').localeCompare(b.title||'','ar');
  return(b.pinned?1:0)-(a.pinned?1:0)||(a.week||99)-(b.week||99)||ts(b)-ts(a);
 });
 if(!rows.length){
  list.className='';
  list.append(el('div',{class:'empty'},term||tf||wk?'لا توجد نتائج مطابقة.':state.view==='favs'?'لم تحفظ أي محتوى في المفضلة بعد.':'لا يوجد محتوى في هذه المادة بعد. سيضيفه الدكتور قريباً.'));
 }else{const k=state.view+state.subject+tf+wk+so+term,an=k!==renderList.k;renderList.k=k;list.className='grid'+(an?' anim':'');rows.forEach((m,i)=>list.append(card(m,i)))}
}

/* ---- عارض المحتوى ---- */
function brandAnim(kind,done){
 const host=$('vBody');host.style.position='relative';
 const ov=el('div',{class:'bi'},el('div',{class:'bl'},el('img',{src:'/icon.svg',alt:''}),el('b',{},'منصة تعلّم'),el('small',{},kind==='in'?'القسم العام':'شكراً لمتابعتكم')));
 host.append(ov);let ac=null;
 try{ac=new(window.AudioContext||window.webkitAudioContext)();const t=ac.currentTime,tone=(f,s,d,v,ty='sine')=>{const o=ac.createOscillator(),g=ac.createGain();o.type=ty;o.frequency.setValueAtTime(f,t+s);g.gain.setValueAtTime(0,t+s);g.gain.linearRampToValueAtTime(v,t+s+.01);g.gain.exponentialRampToValueAtTime(.0001,t+s+d);o.connect(g).connect(ac.destination);o.start(t+s);o.stop(t+s+d+.05);return o};
  const sw=ac.createBufferSource(),bf=ac.createBuffer(1,ac.sampleRate*.4,ac.sampleRate),dd=bf.getChannelData(0);for(let i=0;i<dd.length;i++)dd[i]=(Math.random()*2-1)*Math.sin(Math.PI*i/dd.length);sw.buffer=bf;const bp=ac.createBiquadFilter();bp.type='bandpass';bp.frequency.setValueAtTime(400,t);bp.frequency.exponentialRampToValueAtTime(3500,t+.4);const sg=ac.createGain();sg.gain.value=.25;sw.connect(bp).connect(sg).connect(ac.destination);sw.start(t);
  if(kind==='in'){const th=tone(120,.32,.45,.5);th.frequency.exponentialRampToValueAtTime(45,t+.7);[1318,1568,2093,2637].forEach((f,i)=>tone(f,.55+i*.06,.8,.12));tone(900,1.05,.1,.12);tone(1200,1.3,.1,.12)}
  else{[2093,1568,1318].forEach((f,i)=>tone(f,.2+i*.06,.8,.12));tone(900,.7,.1,.12);tone(1200,.95,.1,.12)}
 }catch{}
 let fin=false;const end=()=>{if(fin)return;fin=true;ov.classList.add('out');setTimeout(()=>{ov.remove();try{ac&&ac.close()}catch{}done&&done()},350)};
 ov.addEventListener('click',end);setTimeout(end,kind==='in'?2600:2200);
}
/* ===== مشغّل الوسائط الاحترافي ===== */
let ytReady=null,zpCur=null;
function loadYT(){return ytReady||(ytReady=new Promise((ok,no)=>{if(window.YT&&YT.Player)return ok();const p=window.onYouTubeIframeAPIReady;window.onYouTubeIframeAPIReady=()=>{p&&p();ok()};const s=document.createElement('script');s.src='https://www.youtube.com/iframe_api';s.onerror=()=>{ytReady=null;no(new Error('yt'))};document.head.append(s);setTimeout(()=>{if(!(window.YT&&YT.Player)){ytReady=null;no(new Error('timeout'))}},9000)}))}
const zfmt=s=>{s=Math.max(0,Math.floor(s||0));const h=Math.floor(s/3600),m=Math.floor(s%3600/60),c=s%60;return(h?h+':'+String(m).padStart(2,'0'):m)+':'+String(c).padStart(2,'0')};
const ZI={play:'<svg viewBox="0 0 24 24"><path d="M8 5v14l11-7z"/></svg>',pause:'<svg viewBox="0 0 24 24"><path d="M7 5h4v14H7zM13 5h4v14h-4z"/></svg>',back:'<svg viewBox="0 0 24 24"><path d="M12 5V2L7 6l5 4V7a5 5 0 1 1-5 5H5a7 7 0 1 0 7-7z"/><text x="12" y="16" font-size="6.5" text-anchor="middle" fill="#fff" font-weight="700">10</text></svg>',fwd:'<svg viewBox="0 0 24 24"><path d="M12 5V2l5 4-5 4V7a5 5 0 1 0 5 5h2a7 7 0 1 1-7-7z"/><text x="12" y="16" font-size="6.5" text-anchor="middle" fill="#fff" font-weight="700">10</text></svg>',vol:'<svg viewBox="0 0 24 24"><path d="M3 9v6h4l5 5V4L7 9zm13.5 3A4.5 4.5 0 0 0 14 8v8a4.5 4.5 0 0 0 2.5-4z"/></svg>',mute:'<svg viewBox="0 0 24 24"><path d="M3 9v6h4l5 5V4L7 9zm12.6 3 2.4-2.4-1.4-1.4-2.4 2.4-2.4-2.4-1.4 1.4 2.4 2.4-2.4 2.4 1.4 1.4 2.4-2.4 2.4 2.4 1.4-1.4z"/></svg>',fs:'<svg viewBox="0 0 24 24"><path d="M5 5h5v2H7v3H5zm9 0h5v5h-2V7h-3zM5 14h2v3h3v2H5zm12 0h2v5h-5v-2h3z"/></svg>',redo:'<svg viewBox="0 0 24 24"><path d="M12 5V2L7 6l5 4V7a5 5 0 1 1-5 5H5a7 7 0 1 0 7-7z"/></svg>'};
function zPlayer(o){
 const R=el('div',{class:'zp'+(o.audio?' zp-a':''),tabindex:'0',dir:'ltr'});
 const stage=el('div',{class:'zp-stage'}),shield=el('div',{class:'zp-shield'}),top=el('div',{class:'zp-top'},el('span',{},o.title||'')),
  big=el('button',{class:'zp-big',type:'button','aria-label':'تشغيل'}),rip=el('div',{class:'zp-rip'}),spin=el('div',{class:'zp-spin'}),
  endv=el('div',{class:'zp-end',hidden:''},el('img',{src:'/icon.svg',alt:''}),el('button',{class:'btn',type:'button'},'إعادة المشاهدة'));
 big.innerHTML=ZI.play;
 const bar=el('div',{class:'zp-pg'},el('i',{class:'b'}),el('i',{class:'f'}),el('i',{class:'k'})),tm=el('span',{class:'zp-t'},'0:00 / 0:00');
 const mk=(h,l,f)=>{const b=el('button',{class:'zp-b',type:'button','aria-label':l,onclick:e=>{e.stopPropagation();f()}});b.innerHTML=h;return b};
 const rng=()=>{const lo=o.start||0,hi=o.end!=null?(dur?Math.min(o.end,dur):o.end):dur;return[lo,Math.max(lo+1,hi)]};
 let ccOn=false,land=true;let A=null,dur=0,playing=false,ended=false,vis=true,hideT=null,dead=false,lastSave=0,rates=[1,1.25,1.5,1.75,2,.75],ri=0,muted=false,scrub=false;
 const pb=mk(ZI.play,'تشغيل',()=>toggle()),spd=el('button',{class:'zp-b zp-sp',type:'button',onclick:e=>{e.stopPropagation();ri=(ri+1)%rates.length;A.rate(rates[ri]);spd.textContent=rates[ri]+'×';poke()}},'1×'),
  mb=mk(ZI.vol,'كتم',()=>{muted=!muted;A.mute(muted);mb.innerHTML=muted?ZI.mute:ZI.vol;poke()}),fb=mk(ZI.fs,'ملء الشاشة',()=>fsT()),ob=mk('⟳','تدوير الشاشة',()=>orT()),ccb=o.cc&&o.ytId?mk('ترجمة','ترجمة عربية',()=>{ccOn=!ccOn;A&&A.cc&&A.cc(ccOn);ccb.style.opacity=ccOn?1:.6;poke()}):null;
 const ctl=el('div',{class:'zp-ctl'},bar,el('div',{class:'zp-row'},pb,mk(ZI.back,'رجوع 10 ثوانٍ',()=>sk(-10)),mk(ZI.fwd,'تقديم 10 ثوانٍ',()=>sk(10)),tm,el('span',{class:'grow'}),spd,ccb,mb,ob,fb));
 R.append(stage,shield,top,spin,rip,big,ctl,endv);
 const show=()=>{vis=true;R.classList.add('zp-v');clearTimeout(hideT);if(playing&&!scrub)hideT=setTimeout(()=>{vis=false;R.classList.remove('zp-v')},2800)};
 const poke=show;
 const setP=p=>{playing=p;R.classList.toggle('zp-play',p);pb.innerHTML=p?ZI.pause:ZI.play;big.innerHTML=p?ZI.pause:ZI.play;if(!p){clearTimeout(hideT);R.classList.add('zp-v')}else show()};
 const toggle=()=>{if(!A)return;ended&&(ended=false,endv.hidden=true);playing?A.pause():A.play();};
 const sk=d=>{if(!A)return;const[lo,hi]=rng(),t=Math.max(lo,Math.min(hi-.3,A.time()+d));A.seek(t);ended=false;endv.hidden=true;rip.textContent=(d>0?'+':'−')+Math.abs(d);rip.className='zp-rip go '+(d>0?'r':'l');setTimeout(()=>rip.className='zp-rip',500);show();ui()};
 const fsT=()=>{const f=document.fullscreenElement||document.webkitFullscreenElement;if(f||R.classList.contains('zp-fs')){document.exitFullscreen?document.exitFullscreen():document.webkitExitFullscreen&&document.webkitExitFullscreen();R.classList.remove('zp-fs');return}
  const r=R.requestFullscreen||R.webkitRequestFullscreen;if(r){try{const p=r.call(R);p&&p.catch&&p.catch(()=>R.classList.add('zp-fs'))}catch{R.classList.add('zp-fs')}}else if(A&&A.v&&A.v.webkitEnterFullscreen)A.v.webkitEnterFullscreen();else R.classList.add('zp-fs')};
 const orT=async()=>{const isF=document.fullscreenElement||document.webkitFullscreenElement;if(!isF&&!R.classList.contains('zp-fs'))fsT();await new Promise(r=>setTimeout(r,250));try{await screen.orientation.lock(land?'landscape':'portrait');land=!land}catch{toast('جهازك لا يسمح بتدوير الشاشة من هنا. استخدم قفل التدوير في الهاتف.')}};
 const ui=()=>{if(!A||dead)return;const t=A.time();dur=A.dur()||dur;const[lo,hi]=rng(),sp=hi-lo,p=Math.max(0,Math.min(1,(t-lo)/sp));if(playing&&dur&&t<lo-1)A.seek(lo);if(!scrub){bar.querySelector('.f').style.width=p*100+'%';bar.querySelector('.k').style.left=p*100+'%'}bar.querySelector('.b').style.width=(A.buf()*100)+'%';tm.textContent=zfmt(Math.max(0,t-lo))+' / '+zfmt(sp);
  if(o.end!=null&&t>=o.end-.3&&playing){A.pause();done()}
  const n=Date.now();if(o.key&&playing&&n-lastSave>5000&&dur>60){lastSave=n;store.set('zy_pos_'+o.key,Math.floor(t))}};
 const done=()=>{ended=true;setP(false);endv.hidden=false;if(o.key)store.set('zy_pos_'+o.key,0);o.onEnd&&o.onEnd()};
 endv.querySelector('button').onclick=e=>{e.stopPropagation();endv.hidden=true;ended=false;A.seek(o.start||0);A.play()};
 // لمس: مرة = تشغيل/إيقاف، مرتان = قفز
 let lt=0,tmr=null;shield.addEventListener('click',e=>{const r=R.getBoundingClientRect(),x=(e.clientX-r.left)/r.width,n=Date.now();
  if(n-lt<300){clearTimeout(tmr);lt=0;if(x<.35)sk(-10);else if(x>.65)sk(10);else fsT();return}lt=n;tmr=setTimeout(()=>{if(vis&&playing){toggle()}else if(!vis){show()}else toggle()},300)});
 big.onclick=e=>{e.stopPropagation();toggle()};
 // شريط التقدم
 const pos=e=>{const r=bar.getBoundingClientRect();return Math.max(0,Math.min(1,(e.clientX-r.left)/r.width))};
 bar.addEventListener('pointerdown',e=>{e.stopPropagation();scrub=true;bar.setPointerCapture(e.pointerId);const p=pos(e);bar.querySelector('.f').style.width=p*100+'%';bar.querySelector('.k').style.left=p*100+'%';{const q=rng();tm.textContent=zfmt(p*(q[1]-q[0]))+' / '+zfmt(q[1]-q[0])}});
 bar.addEventListener('pointermove',e=>{if(!scrub)return;const p=pos(e);bar.querySelector('.f').style.width=p*100+'%';bar.querySelector('.k').style.left=p*100+'%';{const q=rng();tm.textContent=zfmt(p*(q[1]-q[0]))+' / '+zfmt(q[1]-q[0])}});
 const up=e=>{if(!scrub)return;scrub=false;{const q=rng();A.seek(q[0]+pos(e)*(q[1]-q[0]))}ended=false;endv.hidden=true;show();ui()};bar.addEventListener('pointerup',up);bar.addEventListener('pointercancel',()=>{scrub=false});
 ctl.addEventListener('click',e=>e.stopPropagation());
 R.addEventListener('mousemove',()=>{if(playing)show()});
 const key=e=>{if(!R.isConnected||!document.getElementById('viewer').open)return;const tg=e.target.tagName;if(/INPUT|TEXTAREA|SELECT/.test(tg))return;
  if(e.key===' '||e.key==='k'){e.preventDefault();toggle()}else if(e.key==='ArrowRight'){e.preventDefault();sk(5)}else if(e.key==='ArrowLeft'){e.preventDefault();sk(-5)}else if(e.key==='f'){fsT()}else if(e.key==='m'){mb.click()}};
 document.addEventListener('keydown',key);
 const tick=setInterval(ui,250);
 const fail=()=>{if(dead)return;api_destroy();o.onFail&&o.onFail()};
 const ready=()=>{spin.hidden=true;R.classList.add('zp-ok');const sv=o.key?store.get('zy_pos_'+o.key,0):0;if(o.start!=null)A.seek(o.start);else if(sv>10&&dur&&sv<dur-15){A.seek(sv);toast('استُؤنف من '+zfmt(sv))}ui();show()};
 if(o.ytId){
  const host=el('div');stage.append(host);spin.hidden=false;
  loadYT().then(()=>{if(dead)return;const pl=new YT.Player(host,{host:'https://www.youtube-nocookie.com',videoId:o.ytId,playerVars:{controls:0,disablekb:1,fs:0,modestbranding:1,rel:0,iv_load_policy:3,playsinline:1,cc_load_policy:0,origin:location.origin},
   events:{onReady:()=>{A={time:()=>pl.getCurrentTime()||0,dur:()=>pl.getDuration()||0,buf:()=>pl.getVideoLoadedFraction()||0,play:()=>pl.playVideo(),pause:()=>pl.pauseVideo(),seek:t=>pl.seekTo(t,true),rate:r=>pl.setPlaybackRate(r),mute:m=>m?pl.mute():pl.unMute(),cc:on=>{try{if(on){pl.loadModule('captions');pl.setOption('captions','track',{translationLanguage:'ar'})}else pl.unloadModule('captions')}catch{}},kill:()=>{try{pl.destroy()}catch{}}};dur=A.dur();ready()},
    onStateChange:e=>{const s=e.data;if(s===1){spin.hidden=true;setP(true)}else if(s===2)setP(false);else if(s===3)spin.hidden=false;else if(s===0){spin.hidden=true;try{pl.pauseVideo()}catch{}done()}if(s!==3&&s!==-1)spin.hidden=true},
    onError:()=>fail()}})}).catch(fail);
 }else{
  const v=el(o.audio?'audio':'video',{src:o.src,playsinline:'',preload:'metadata'});if(!o.audio)v.setAttribute('controlslist','nodownload');stage.append(v);spin.hidden=false;
  if(o.audio){stage.append(el('div',{class:'zp-art'},el('img',{src:'/icon.svg',alt:''}),el('div',{class:'zp-eq'},el('i'),el('i'),el('i'),el('i'),el('i'))))}
  A={v,time:()=>v.currentTime||0,dur:()=>isFinite(v.duration)?v.duration:0,buf:()=>{try{return v.buffered.length&&v.duration?v.buffered.end(v.buffered.length-1)/v.duration:0}catch{return 0}},play:()=>v.play().catch(()=>{}),pause:()=>v.pause(),seek:t=>{v.currentTime=t},rate:r=>{v.playbackRate=r},mute:m=>{v.muted=m},kill:()=>{try{v.pause();v.removeAttribute('src');v.load()}catch{}}};
  v.addEventListener('loadedmetadata',()=>{dur=A.dur();ready()});v.addEventListener('play',()=>setP(true));v.addEventListener('pause',()=>{if(!v.ended)setP(false)});v.addEventListener('ended',done);
  setTimeout(()=>{if(!dead&&!R.classList.contains('zp-ok'))fail()},9000);
  v.addEventListener('waiting',()=>spin.hidden=false);v.addEventListener('playing',()=>spin.hidden=true);v.addEventListener('canplay',()=>spin.hidden=true);v.addEventListener('error',()=>fail());
 }
 const api_destroy=()=>{if(dead)return;dead=true;clearInterval(tick);clearTimeout(hideT);document.removeEventListener('keydown',key);try{A&&A.kill()}catch{}};
 R.classList.add('zp-v');
 return{root:R,fs:fsT,play:()=>{if(A&&!dead)A.play()},destroy:()=>{api_destroy();R.remove()}};
}
function zpKill(){if(zpCur){zpCur.destroy();zpCur=null}}

function openViewer(m){
 const u=safeUrl(m.url||''),emb0=embedInfo(u,m);let emb=emb0,drvFb=null;
 if(emb0&&emb0.src.includes('drive.google.com')&&m.type==='video'){const dm=emb0.src.match(/\/d\/([\w-]+)/);if(dm){drvFb=emb0;emb={kind:'vfile',src:'/api/drive/'+dm[1]}}}
 viewing=m;
 $('vTitle').textContent=m.title||'';
 $('vDesc').textContent=m.description||'';
 const body=$('vBody');body.replaceChildren();
 if(emb)body.append(el('iframe',{src:emb.src,title:m.title||'',class:emb.kind==='file'?(emb.src.includes('drive.google.com')&&m.type==='video'?'vid':'tall'):'',allow:'fullscreen; picture-in-picture',allowfullscreen:'',referrerpolicy:'strict-origin-when-cross-origin',...(emb.kind==='video'?{sandbox:'allow-scripts allow-same-origin allow-presentation'}:{})}));
 else body.append(el('p',{class:'soon'},'هذا الرابط يُفتح في صفحة خارجية. اضغط «فتح في صفحة جديدة».'));
 if(emb&&emb.kind==='img'){body.replaceChildren(el('img',{src:emb.src,alt:m.title||'',class:'up'}))}
 if(emb&&emb.kind==='audio'){body.replaceChildren(el('audio',{src:emb.src,controls:''}))}
 if(emb&&emb.kind==='vfile'){const vd=el('video',{src:emb.src,controls:'',class:'up',playsinline:'',preload:'metadata',controlsList:'nodownload'});vd.addEventListener('ended',()=>brandAnim('out'));if(drvFb)vd.addEventListener('error',()=>{body.replaceChildren(el('iframe',{src:drvFb.src,title:m.title||'',class:'vid',allow:'fullscreen; picture-in-picture',allowfullscreen:'',referrerpolicy:'strict-origin-when-cross-origin'}),el('p',{class:'hint'},'تعذّر المشغّل المدمج لهذا الملف، فُتح مشغّل درايف. تأكد أن الملف مشارك «لأي شخص لديه الرابط».'))},{once:true});body.replaceChildren(vd,el('div',{class:'spd'},el('span',{},'السرعة:'),...[0.75,1,1.25,1.5,2].map(x=>el('button',{type:'button',class:'chip','aria-pressed':String(x===1),onclick:ev=>{vd.playbackRate=x;ev.target.parentNode.querySelectorAll('button').forEach(b=>b.setAttribute('aria-pressed',String(b===ev.target)))}},x+'×'))))}
 if(emb&&emb.kind==='dl'){body.replaceChildren(el('p',{class:'soon'},'هذا ملف للتنزيل. اضغط «تنزيل الملف».'),el('a',{class:'btn',href:emb.src+'?dl=1'},'تنزيل الملف'))}
 zpKill();
 const mountZ=(opts,fbn)=>{const z=zPlayer({...opts,title:m.title||'',key:keyOf(m),onEnd:()=>brandAnim('out'),onFail:()=>{zpCur=null;if(fbn)body.replaceChildren(fbn);else body.replaceChildren(el('p',{class:'soon'},'تعذّر تشغيل الملف. جرّب «ملء الشاشة».'))}});zpCur=z;body.replaceChildren(z.root)};
 if(emb&&emb.kind==='video'&&/youtube-nocookie\.com\/embed\//.test(emb.src)){const yid=emb.src.match(/embed\/([\w-]+)/)[1],fbn=body.firstChild;mountZ({ytId:yid,start:m.clip_start,end:m.clip_end,cc:/#cc\b/.test(m.url||'')},fbn)}
 else if(emb&&emb.kind==='vfile'){const fbn=drvFb?el('iframe',{src:drvFb.src,title:m.title||'',class:'vid',allow:'fullscreen; picture-in-picture',allowfullscreen:'',referrerpolicy:'strict-origin-when-cross-origin'}):null;mountZ({src:emb.src.split('#')[0],start:m.clip_start,end:m.clip_end},fbn)}
 else if(emb&&emb.kind==='audio'){mountZ({src:emb.src,audio:true},null)}
 if(emb&&emb.src.includes('drive.google.com')&&!drvFb)body.append(el('p',{class:'hint'},'اضغط ▶ داخل المشغل للتشغيل. إن ظهر خطأ أو طلب تسجيل دخول: (1) تأكد أن الملف على درايف مشارك «لأي شخص لديه الرابط» بصلاحية مشاهد، (2) إن كنت تستخدم Brave عطّل الدروع 🛡 لهذا الموقع، (3) أو اضغط «فتح في صفحة جديدة».'));
  loadQ(m);
 {const od=document.getElementById('vDl');if(od)od.remove();const fu=emb&&emb.src&&emb.src.split('#')[0];if(fu&&(fu.startsWith('/f/')||fu.startsWith(location.origin+'/f/'))&&emb.kind!=='img'){$('vOpen').after(el('a',{id:'vDl',class:'btn sm sec',href:fu,download:(m.title||'ملف'),style:'margin-inline-start:6px'},'⬇ تنزيل'))}}$('vOpen').href=u||'#';$('vOpen').onclick=e=>{const t=zpCur?zpCur.root:$('vBody');const rq=t.requestFullscreen||t.webkitRequestFullscreen;if(rq){e.preventDefault();try{const p=rq.call(t);p&&p.catch&&p.catch(()=>{})}catch{}}};
 $('vDone').textContent=state.done.has(keyOf(m))?'منجز (إلغاء)':'تعليم كمنجز';
 markDay();store.set('zy_last',{id:keyOf(m)});
 if(m.id!=null&&!seenV.has(m.id)){seenV.add(m.id);store.set('zy_seen',[...seenV]);api('/api/view',{method:'POST',body:JSON.stringify({material:m.id})}).catch(()=>{})}
 $('vNote').value=store.get('zy_note_'+keyOf(m),'');
 $('vLike').textContent=(liked.has('m'+m.id)?'♥ ':'♡ ')+(m.likes||0);$('vLike').hidden=m.id==null;
 $('viewer').showModal();
 if(m.type==='video'&&emb&&!['img','audio','dl'].includes(emb.kind)){const z0=zpCur;setTimeout(()=>brandAnim('in',()=>{if(zpCur&&zpCur===z0)z0.play()}),60)}
}
$('viewer').addEventListener('close',zpKill);
$('viewer').addEventListener('close',()=>{$('vBody').replaceChildren()});
$('viewer').addEventListener('click',e=>{if(e.target===$('viewer'))$('viewer').close()});
$('vClose').addEventListener('click',()=>$('viewer').close());
$('vDone').addEventListener('click',()=>{if(!viewing)return;const was=state.done.has(keyOf(viewing)),lv0=gam().lv;toggle(state.done,'zy_done',keyOf(viewing));syncXp();if(!was){confetti();const g=gam();if(g.lv>lv0)setTimeout(()=>{toast('🎖️ ترقّيت إلى المستوى '+g.lv+': '+g.name);confetti()},900)}$('vDone').textContent=state.done.has(keyOf(viewing))?'منجز (إلغاء)':'تعليم كمنجز';render()});
$('vCopy').addEventListener('click',()=>viewing&&copyLink(viewing));
const getCid=()=>{let c=store.get('zy_cid',null);if(!c){c=[...crypto.getRandomValues(new Uint8Array(12))].map(x=>x.toString(16).padStart(2,'0')).join('');store.set('zy_cid',c)}return c};
async function likeIt(kind,id,btn){
 try{const r=await api('/api/like',{method:'POST',body:JSON.stringify({kind,id,cid:getCid()})});const k=kind+id;r.liked?liked.add(k):liked.delete(k);store.set('zy_likes',[...liked]);btn.textContent=(r.liked?'♥ ':'♡ ')+r.count;btn.setAttribute('aria-pressed',String(r.liked));if(kind==='m'&&viewing)viewing.likes=r.count}
 catch(e){toast(e.message)}
}
$('vLike').addEventListener('click',()=>viewing&&likeIt('m',viewing.id,$('vLike')));
$('vShare').addEventListener('click',async()=>{if(!viewing)return;const link=location.origin+'/#'+viewing.subject+'/'+encodeURIComponent(keyOf(viewing));try{if(navigator.share)await navigator.share({title:viewing.title,url:link});else copyLink(viewing)}catch{}});
let noteT=null;$('vNote').addEventListener('input',()=>{clearTimeout(noteT);noteT=setTimeout(()=>viewing&&store.set('zy_note_'+keyOf(viewing),$('vNote').value),400)});
async function copyLink(m){
 const link=location.origin+location.pathname+'#'+m.subject+'/'+encodeURIComponent(keyOf(m));
 try{await navigator.clipboard.writeText(link);toast('تم نسخ الرابط')}catch{prompt('انسخ الرابط:',link)}
}

/* ---- أدوات الطالب ---- */
['q'].forEach(id=>$(id).addEventListener('input',()=>renderList()));
['typeF','weekF','sortF'].forEach(id=>$(id).addEventListener('change',()=>renderList()));
document.addEventListener('keydown',e=>{
 if(e.key==='/'&&!/INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName)){e.preventDefault();$('q').focus()}
});
const tm={mode:'focus',left:1500,run:null};
function tdraw(){
 $('tClock').textContent=String(Math.floor(tm.left/60)).padStart(2,'0')+':'+String(tm.left%60).padStart(2,'0');
 $('tMode').textContent=tm.mode==='focus'?'تركيز':'استراحة';
 $('tGo').textContent=tm.run?'إيقاف مؤقت':'ابدأ';
}
$('tGo').addEventListener('click',()=>{
 if(tm.run){clearInterval(tm.run);tm.run=null;tdraw();return}
 tm.run=setInterval(()=>{
  tm.left--;
  if(tm.left<=0){
   clearInterval(tm.run);tm.run=null;
   tm.mode=tm.mode==='focus'?'break':'focus';tm.left=(tm.mode==='focus'?25:5)*60;
   toast(tm.mode==='break'?'انتهى وقت التركيز. خذ استراحة 5 دقائق':'انتهت الاستراحة. لنكمل المذاكرة');
  }
  tdraw();
 },1000);
 tdraw();
});
$('tReset').addEventListener('click',()=>{clearInterval(tm.run);tm.run=null;tm.mode='focus';tm.left=1500;tdraw()});
tdraw();

/* ---- لوحة الإدارة ---- */
function fillForm(o){
 $('fSub').value=o.subject||$('fSub').value;$('fType').value=o.type||'lecture';
 $('fTitle').value=o.title||'';$('fDesc').value=o.description||'';$('fUrl').value=o.url||'';
 $('fWeek').value=o.week||'';$('fFrom').value=o.show_from||'';$('fUntil').value=o.show_until||'';$('fDl').value=o.dl||'';$('fCs').value=fmtClip(o.clip_start);$('fCe').value=fmtClip(o.clip_end);$('fIcon').value=o.icon||'';$('fPin').checked=!!o.pinned;$('fPub').checked=o.published!==false;
 urlHint();gapsDraw();
}
function fmtClip(n){if(n==null||n==='')return'';const h=Math.floor(n/3600),m=Math.floor(n%3600/60),s=n%60;return(h?h+':'+String(m).padStart(2,'0'):m)+':'+String(s).padStart(2,'0')}
function parseClip(v){v=String(v||'').trim();if(!v)return null;if(/^\d+$/.test(v))return Number(v);const p=v.split(':');if(p.length>3||p.some(x=>!/^\d+$/.test(x)))return NaN;return p.reduce((a,x)=>a*60+Number(x),0)}
function urlHint(){
 const u=safeUrl($('fUrl').value.trim()),e=embedInfo(u),h=$('urlHint');
 h.textContent=!$('fUrl').value.trim()?'':!u?'الرابط غير صالح.':UP.test(u)?'ملف مرفوع: سيُعرض للطلاب.':e?(e.kind==='video'?'فيديو YouTube: سيُعرض للطلاب داخل الصفحة.':'ملف Google Drive: سيُعرض داخل الصفحة (تأكد أن المشاركة «أي شخص لديه الرابط»).'):'رابط خارجي: سيفتح في صفحة جديدة.';
}
function gapsDraw(){
 const sid=$('fSub').value,ws=state.items.filter(m=>m.subject===sid&&m.week).map(m=>Number(m.week)),h=$('gaps');
 if(!ws.length){h.textContent='لم تُحدَّد أسابيع لهذه المادة بعد.';return}
 const mx=Math.max(...ws),miss=[];for(let i=1;i<=mx;i++)if(!ws.includes(i))miss.push(i);
 h.textContent=miss.length?'أسابيع بلا محتوى حتى الأسبوع '+mx+': '+miss.join('، '):'كل الأسابيع حتى الأسبوع '+mx+' مغطّاة.';
}
function formBody(){
 const url=$('fUrl').value.trim();
 return{dl:$('fDl').value.trim(),subject:$('fSub').value,type:$('fType').value,title:$('fTitle').value.trim(),description:$('fDesc').value.trim(),url:url||null,week:$('fWeek').value?Number($('fWeek').value):null,pinned:$('fPin').checked,published:$('fPub').checked,show_from:$('fFrom').value||null,show_until:$('fUntil').value||null,clip_start:parseClip($('fCs').value),clip_end:parseClip($('fCe').value),icon:$('fIcon').value};
}
function startEdit(m){
 state.editing=m;fillForm(m);
 $('formTitle').textContent='تعديل: '+(m.title||'');$('mSubmit').textContent='حفظ التعديلات';$('mCancel').hidden=false;
 $('mform').scrollIntoView({behavior:'smooth',block:'center'});
}
function endEdit(){
 state.editing=null;$('mform').reset();$('fPub').checked=true;
 $('formTitle').textContent='إضافة محتوى';$('mSubmit').textContent='حفظ المحتوى';$('mCancel').hidden=true;urlHint();gapsDraw();
}
$('mCancel').addEventListener('click',endEdit);
$('fUrl').addEventListener('input',urlHint);
$('fSub').addEventListener('change',gapsDraw);
$('mform').addEventListener('input',()=>{if(!state.editing)store.set('zy_draft',formBody())});
function restoreDraft(){
 if(draftDone)return;draftDone=true;
 const d=store.get('zy_draft',null);
 if(d&&d.title&&manageable().some(s=>s.id===d.subject)){fillForm(d);toast('تمت استعادة مسودتك الأخيرة')}
}

function renderAdmin(){
 const subs=manageable(),box=$('admin');
 if(!state.user||!subs.length){box.hidden=true;return}
 box.hidden=false;
 $('adminTitle').textContent=isAdmin()?'لوحة المشرف العام':'لوحة الدكتور';
 $('adminNote').textContent=isAdmin()?'صلاحية كاملة على جميع المواد والإعلانات.':'يمكنك إدارة: '+subs.map(s=>s.name).join('، ');
 const ids=[...subs.map(s=>s.id),...(isAdmin()?['library']:[])],mine=state.items.filter(m=>ids.includes(m.subject));
 {const cards=subs.map(s=>{
  const a=mine.filter(m=>m.subject===s.id),h=a.filter(m=>m.published===false).length;
  const c=el('div',{class:'ov'+(a.length?'':' warn')},el('b',{},s.name),el('span',{},(a.length-h)+' منشور'+(h?' · '+h+' مخفي':'')),!a.length?el('em',{},'فارغة'):null);c._e=!a.length;return c}),emp=cards.filter(c=>c._e);
  emp.forEach(c=>c.hidden=true);
  const tg=emp.length?el('button',{class:'btn sec sm',type:'button',style:'grid-column:1/-1',onclick:()=>{const o=emp[0].hidden;emp.forEach(c=>c.hidden=!o);tg.textContent=(o?'إخفاء':'إظهار')+' المواد الفارغة ('+emp.length+')'}},'إظهار المواد الفارغة ('+emp.length+')'):null;
  $('ovg').replaceChildren(...cards.filter(c=>!c._e),...(tg?[tg]:[]),...emp)}
 const fs=$('fSub'),cur=fs.value;
 fs.replaceChildren(...subs.map(s=>el('option',{value:s.id},s.name)),...(isAdmin()?[el('option',{value:'library'},'📖 المصحف والمكتبة (PDF)')]:[]));
 fs.value=(subs.some(s=>s.id===cur)||(isAdmin()&&cur==='library'))?cur:(subs.some(s=>s.id===state.subject)?state.subject:subs[0].id);
 const ms=$('mSub'),mcur=ms.value;
 ms.replaceChildren(el('option',{value:''},'كل المواد'),...subs.map(s=>el('option',{value:s.id},s.name)));
 ms.value=subs.some(s=>s.id===mcur)?mcur:'';ms.hidden=subs.length<2;
 const term=$('mq').value.trim().toLowerCase();
 const rows=mine.filter(m=>(!ms.value||m.subject===ms.value)&&(!term||(m.title||'').toLowerCase().includes(term)));
 const ml=$('mlist');ml.replaceChildren();
 if(!rows.length)ml.append(el('div',{class:'empty'},'لا يوجد محتوى مطابق.'));
 const mkRow=m=>(el('div',{class:'mrow'},
  el('div',{},el('b',{},m.title||''),' ',el('span',{class:'tag'},TYPES[m.type]||m.type||''),' ',el('span',{class:'tag gray'},subName(m.subject)),m.week?el('span',{class:'tag gray'},' أ'+m.week):null,m.published===false?el('span',{class:'tag gold'},' مخفي'):null,(m.show_from||m.show_until)?el('span',{class:'tag gold'},' مجدول'):null,m.views!=null?el('span',{class:'tag gray'},' 📊 '+m.views):null,m.likes?el('span',{class:'tag gray'},' ♥ '+m.likes):null),
  el('div',{class:'acts'},
   el('button',{class:'btn sm sec',type:'button',onclick:()=>startEdit(m)},'تعديل'),
   el('button',{class:'btn sm sec',type:'button',onclick:()=>patch(m,{pinned:!m.pinned})},m.pinned?'إلغاء التثبيت':'تثبيت'),
   el('button',{class:'btn sm sec',type:'button',onclick:()=>patch(m,{published:m.published===false})},m.published===false?'نشر':'إخفاء'),
   el('button',{class:'btn sm danger',type:'button',onclick:()=>del(m)},'حذف'))
 ));
 const lim=state.mlim||40;rows.slice(0,lim).forEach(m=>ml.append(mkRow(m)));if(rows.length>lim)ml.append(el('button',{class:'btn sec',type:'button',onclick:()=>{state.mlim=lim+60;renderAdmin()}},'عرض المزيد ('+(rows.length-lim)+')'));
 gapsDraw();
 $('annAdmin').hidden=!isAdmin();
 const al=$('aList');al.replaceChildren();
 if(isAdmin())state.anns.forEach(a=>al.append(el('div',{class:'mrow'},el('div',{},el('b',{},a.title||'')),el('div',{class:'acts'},el('button',{class:'btn sm danger',type:'button',onclick:()=>delAnn(a)},'حذف')))));
 renderUsers();
 restoreDraft();
}
$('mq').addEventListener('input',renderAdmin);
$('mSub').addEventListener('change',renderAdmin);

async function patch(m,changes){
 try{await api(API.materials+'/'+encodeURIComponent(m.id),{method:'PATCH',body:JSON.stringify(changes)});toast('تم الحفظ');load()}catch(e){toast(e.message)}
}
async function del(m){
 if(!await ask('حذف «'+(m.title||'')+'» نهائياً؟ لا يمكن التراجع.'))return;
 try{await api(API.materials+'/'+encodeURIComponent(m.id),{method:'DELETE'});toast('تم الحذف');load()}catch(e){toast(e.message)}
}
async function delAnn(a){
 if(!await ask('حذف الإعلان «'+(a.title||'')+'»؟'))return;
 try{await api(API.announcements+'/'+encodeURIComponent(a.id),{method:'DELETE'});toast('تم حذف الإعلان');load()}catch(e){toast(e.message)}
}
$('mform').addEventListener('submit',async e=>{
 e.preventDefault();$('ferr').textContent='';
 const body=formBody();
 if(!body.title){$('ferr').textContent='العنوان مطلوب.';return}
 if(body.url&&!safeUrl(body.url)){$('ferr').textContent='الرابط غير صالح.';return}
 if(Number.isNaN(body.clip_start)||Number.isNaN(body.clip_end)){$('ferr').textContent='صيغة وقت المقطع: دقائق:ثواني مثل 2:30';return}
 try{
  if(state.editing){await api(API.materials+'/'+encodeURIComponent(state.editing.id),{method:'PATCH',body:JSON.stringify(body)});toast('تم تعديل المحتوى');endEdit()}
  else{await api(API.materials,{method:'POST',body:JSON.stringify(body)});toast('تمت الإضافة');e.target.reset();$('fPub').checked=true;store.set('zy_draft',null);urlHint()}
  load();
 }catch(err){$('ferr').textContent=err.message}
});
$('aform').addEventListener('submit',async e=>{
 e.preventDefault();
 try{await api(API.announcements,{method:'POST',body:JSON.stringify({title:$('aTitle').value.trim(),body:$('aBody').value.trim()})});toast('تم نشر الإعلان');e.target.reset();load()}
 catch(err){toast(err.message)}
});

/* ---- نسخة احتياطية CSV ---- */
function csvCell(v){let s=v==null?'':String(v);if(/^[=+\-@\t\r]/.test(s))s="'"+s;return'"'+s.replace(/"/g,'""')+'"'}
$('csvBtn').addEventListener('click',()=>{
 const ids=manageable().map(s=>s.id),rows=state.items.filter(m=>ids.includes(m.subject));
 const head=['subject','type','title','description','url','week','pinned','published'];
 const lines=[head.join(',')].concat(rows.map(m=>head.map(h=>csvCell(h==='published'?m.published!==false:m[h])).join(',')));
 const blob=new Blob(['\uFEFF'+lines.join('\r\n')],{type:'text/csv;charset=utf-8'});
 const a=el('a',{href:URL.createObjectURL(blob),download:'zaytouna-backup-'+new Date().toISOString().slice(0,10)+'.csv'});
 document.body.append(a);a.click();a.remove();toast('تم تنزيل النسخة الاحتياطية');
});

/* ---- التهيئة ---- */
$('fType').replaceChildren(...Object.entries(TYPES).map(([v,t])=>el('option',{value:v},t)));
$('typeF').replaceChildren(el('option',{value:''},'كل الأنواع'),...Object.entries(TYPES).map(([v,t])=>el('option',{value:v},t)));

/* ---- الدخول (حسابات الموقع نفسه) ---- */
function applyUser(){
 const u=state.user;
 state.users=null;
 $('who').textContent=u?(u.name||u.email):'';
 $('authBtn').textContent=u?'تسجيل خروج':'دخول الدكتور / المشرف';
 $('pwBtn').hidden=!u;
}
const AUTH={
 login:{title:'تسجيل الدخول',fields:['aEmail','aPass'],path:'/api/login',btn:'دخول'},
 setup:{title:'إنشاء حساب المشرف العام (مرة واحدة)',fields:['aKey','aName','aEmail','aPass','aPass2'],path:'/api/setup',btn:'إنشاء الحساب'},
 invite:{title:'تفعيل حسابك: اختر كلمة مرور',fields:['aPass','aPass2'],path:'/api/accept-invite',btn:'تفعيل'},
 password:{title:'تغيير كلمة المرور',fields:['aOld','aPass','aPass2'],path:'/api/password',btn:'حفظ'}
};
let authMode='login',inviteToken='';
function openAuth(mode,info){
 if($('authDlg').open){return}
 authMode=mode;const c=AUTH[mode];
 $('authTitle').textContent=c.title;$('authInfo').textContent=info||'';$('authErr').textContent='';
 ['aKey','aName','aEmail','aOld','aPass','aPass2'].forEach(id=>{$(id+'W').hidden=!c.fields.includes(id);$(id).value=''});
 $('aPass').autocomplete=mode==='login'?'current-password':'new-password';
 $('authGo').textContent=c.btn;
 $('authDlg').showModal();
}
$('authForm').addEventListener('submit',async e=>{
 e.preventDefault();$('authErr').textContent='';
 const c=AUTH[authMode],v=id=>$(id).value,body={};
 if(c.fields.includes('aPass2')){
  if(v('aPass')!==v('aPass2')){$('authErr').textContent='كلمتا المرور غير متطابقتين.';return}
  if(v('aPass').length<10){$('authErr').textContent='كلمة المرور يجب ألا تقل عن 10 أحرف.';return}
 }
 if(authMode==='login'){body.email=v('aEmail').trim();body.password=v('aPass')}
 if(authMode==='setup'){body.key=v('aKey');body.name=v('aName').trim();body.email=v('aEmail').trim();body.password=v('aPass')}
 if(authMode==='invite'){body.token=inviteToken;body.password=v('aPass')}
 if(authMode==='password'){body.old=v('aOld');body.password=v('aPass')}
 const gb=$('authGo'),gt=gb.textContent;gb.disabled=true;gb.textContent='جارٍ الدخول...';
 try{
  const r=await api(c.path,{method:'POST',body:JSON.stringify(body)});
  $('authDlg').close();
  if(authMode==='password'){toast('تم تغيير كلمة المرور');return}
  state.user=r.user;applyUser();
  if(authMode==='invite')history.replaceState(null,'','#'+state.subject);
  toast('أهلاً '+(r.user.name||r.user.email));if(window.__gate){const G=window.__gate;window.__gate=null;G.g.remove();G.res(r.user.name||'x');setTab('hub')}load();
 }catch(err){$('authErr').textContent=err.message}finally{gb.disabled=false;gb.textContent=gt}
});
$('authCancel').addEventListener('click',()=>$('authDlg').close());
$('authBtn').addEventListener('click',async()=>{
 if(state.user){try{await api('/api/logout',{method:'POST'})}catch{}state.user=null;applyUser();load();return}
 openAuth('login');
});
$('pwBtn').addEventListener('click',()=>openAuth('password'));

/* ---- حسابات الدكاترة (للمشرف العام) ---- */
let uEditing=null;
function renderUsers(){
 const ok=isAdmin();
 $('usersBox').hidden=!ok;$('auditBox').hidden=!ok;
 {const adm=!!state.user&&state.user.role==='admin';$('maintBox').hidden=!adm;$('maintSecBtn').onclick=xMaintSec;$('portalBox').hidden=!adm;$('ciBtn').onclick=async()=>{if(!confirm('إنشاء مفتاح جديد يلغي القديم. يظهر مرة واحدة فقط، انسخه وضعه في GitHub باسم PLATFORM_TOKEN. متابعة؟'))return;try{const r=await api('/api/ci/token',{method:'POST'});$('portalList').replaceChildren(el('div',{class:'card'},el('b',{},'المفتاح (انسخه الآن):'),el('input',{value:r.token,readonly:'',dir:'ltr',onclick:e=>e.target.select()})))}catch(e){toast(e.message)}};$('verBtn').onclick=async()=>{const n=prompt('اكتب الاسم بالضبط كما يظهر (للتوثيق). لإلغاء توثيقه اكتب - قبل الاسم.');if(!n)return;const off=n.trim().startsWith('-'),nm=n.trim().replace(/^-\s*/,'');try{await api('/api/portal/verify',{method:'POST',body:JSON.stringify({name:nm,on:!off})});off?VER.delete(nm):VER.add(nm);toast(off?'أُلغي التوثيق':'وُثّق: '+nm)}catch(e){toast(e.message)}};$('joinBtn').onclick=async()=>{try{const js=await api('/api/join');$('portalList').replaceChildren(...(js.length?js.map(j=>el('div',{class:'card'},el('b',{},j.name+' — '+(j.role==='assistant'?'مساعد':'دكتور')),el('p',{dir:'auto'},j.contact),el('p',{},j.message),el('button',{class:'ic',type:'button',onclick:async()=>{await api('/api/join/'+j.id,{method:'DELETE'});$('joinBtn').click()}},'حذف الطلب'))):[el('p',{class:'soon'},'لا طلبات.')]))}catch(e){toast(e.message)}};$('portalBtn').onclick=async()=>{try{const us=await api('/api/portal/users');$('portalList').replaceChildren(...(us.length?us.map(u=>el('div',{class:'mrow'},el('b',{},u.name+(u.verified?' ✔':'')),el('span',{dir:'ltr'},u.code),el('button',{class:'ic',type:'button',onclick:async()=>{await api('/api/portal/verify',{method:'POST',body:JSON.stringify({name:u.name,on:!u.verified})});VER[u.verified?'delete':'add'](u.name);$('portalBtn').click()}},u.verified?'إلغاء التوثيق':'توثيق'),el('span',{class:'hint'},(u.last_at||'').slice(0,10)))):[el('p',{class:'soon'},'لا حسابات بعد.')]))}catch(e){toast(e.message)}};if(adm){document.querySelectorAll('.maint').forEach(x=>x.remove());const b=$('maintBtn');b.textContent=caps.maint?'إيقاف الصيانة':'تفعيل الصيانة';b.onclick=async()=>{try{const r=await api('/api/maint',{method:'POST',body:JSON.stringify({on:!caps.maint})});caps.maint=r.on;b.textContent=r.on?'إيقاف الصيانة':'تفعيل الصيانة';toast(r.on?'الصيانة مفعّلة: لا يدخل إلا أنت':'عادت المنصة للجميع')}catch(e){toast(e.message)}}}}
 if(!ok)return;
 const sb=$('uSubs');
 if(!sb.childElementCount)SUBJECTS.forEach(s=>sb.append(el('label',{},el('input',{type:'checkbox',value:s.id}),' '+s.name)));
 if(state.users==null)loadUsers();else drawUsers();
}
async function loadUsers(){
 if(state.usersLoading)return;state.usersLoading=true;
 try{state.users=(await api('/api/users')).users}catch(e){state.users=[];toast(e.message)}
 state.usersLoading=false;drawUsers();
}
function drawUsers(){
 const l=$('uList');l.replaceChildren();
 (state.users||[]).filter(u=>u.role!=='admin').forEach(u=>l.append(el('div',{class:'mrow'},
  el('div',{},el('b',{},u.name||u.email),' ',u.role==='assistant'?el('span',{class:'tag gold'},'مساعد'):null,' ',el('span',{class:'soon'},u.email),' ',u.subjects.map(s=>el('span',{class:'tag'},subName(s))),!u.hasPassword?el('span',{class:'tag gold'},'لم يفعّل بعد'):null,!u.active?el('span',{class:'tag gray'},'معلّق'):null),
  el('div',{class:'acts'},
   el('button',{class:'btn sm sec',type:'button',onclick:()=>editUser(u)},'تعديل المواد'),
   el('button',{class:'btn sm sec',type:'button',onclick:()=>reinvite(u)},'رابط دعوة جديد'),
   el('button',{class:'btn sm sec',type:'button',onclick:()=>userPatch(u,{active:!u.active})},u.active?'تعليق':'تفعيل'),
   el('button',{class:'btn sm danger',type:'button',onclick:()=>userDel(u)},'حذف')))));
 if(!l.childElementCount)l.append(el('div',{class:'empty'},'لا يوجد دكاترة بعد.'));
}
function showInvite(token,email){
 const link=location.origin+'/#invite='+token;
 const inp=el('input',{readonly:'',value:link,'aria-label':'رابط الدعوة'});
 inp.addEventListener('click',()=>inp.select());
 $('inviteOut').replaceChildren(
  el('div',{},'رابط دعوة '+email+' (صالح 7 أيام، ويُستخدم مرة واحدة). أرسله للدكتور مباشرة ولا تنشره:'),
  inp,
  el('button',{class:'btn sm',type:'button',onclick:async()=>{try{await navigator.clipboard.writeText(link);toast('تم نسخ الرابط')}catch{inp.select()}}},'نسخ الرابط'));
}
function editUser(u){
 uEditing=u;$('uName').value=u.name||'';$('uEmail').value=u.email;$('uEmail').disabled=true;
 $('uSubs').querySelectorAll('input').forEach(i=>{i.checked=u.subjects.includes(i.value)});
 $('uSubmit').textContent='حفظ التعديلات';$('uCancel').hidden=false;
 $('uform').scrollIntoView({behavior:'smooth',block:'center'});
}
function endUserEdit(){
 uEditing=null;$('uform').reset();$('uEmail').disabled=false;$('uSubmit').textContent='إنشاء الحساب ورابط الدعوة';$('uCancel').hidden=true;
}
$('uCancel').addEventListener('click',endUserEdit);
$('uform').addEventListener('submit',async e=>{
 e.preventDefault();
 const subjects=[...$('uSubs').querySelectorAll('input:checked')].map(i=>i.value);
 if(!subjects.length){toast('اختر مادة واحدة على الأقل');return}
 try{
  if(uEditing){
   await api('/api/users/'+uEditing.id,{method:'PATCH',body:JSON.stringify({name:$('uName').value.trim(),subjects})});
   toast('تم التعديل');endUserEdit();
  }else{
   const email=$('uEmail').value.trim(),r=await api('/api/users',{method:'POST',body:JSON.stringify({name:$('uName').value.trim(),email,subjects,role:$('uRole').value})});
   showInvite(r.token,email);e.target.reset();toast('تم إنشاء الحساب');
  }
  state.users=null;renderUsers();
 }catch(err){toast(err.message)}
});
async function reinvite(u){
 try{const r=await api('/api/users/'+u.id+'/invite',{method:'POST'});showInvite(r.token,u.email);toast('تم إنشاء رابط جديد')}catch(e){toast(e.message)}
}
async function userPatch(u,ch){
 try{await api('/api/users/'+u.id,{method:'PATCH',body:JSON.stringify(ch)});toast('تم الحفظ');state.users=null;renderUsers()}catch(e){toast(e.message)}
}
async function userDel(u){
 if(!await ask('حذف حساب «'+(u.name||u.email)+'» نهائياً؟ لن يتمكن من الدخول بعد ذلك.'))return;
 try{await api('/api/users/'+u.id,{method:'DELETE'});toast('تم الحذف');state.users=null;renderUsers()}catch(e){toast(e.message)}
}

/* ---- سجل النشاط ---- */
const ACT={login:'محاولة دخول',setup:'إعداد المشرف',create_material:'إضافة محتوى',update_material:'تعديل محتوى',delete_material:'حذف محتوى',create_announcement:'نشر إعلان',delete_announcement:'حذف إعلان',create_user:'إنشاء حساب',update_user:'تعديل حساب',delete_user:'حذف حساب',invite:'رابط دعوة',accept_invite:'تفعيل حساب',password:'تغيير كلمة المرور'};
function actLabel(a){return a.startsWith('denied_')?'مرفوض: '+(ACT[a.slice(7)]||a.slice(7)):(ACT[a]||a)}
$('auditBtn').addEventListener('click',async()=>{
 try{
  const r=await api('/api/audit'),l=$('auditList');l.replaceChildren();
  r.items.forEach(a=>l.append(el('div',{class:'mrow'+(a.ok?'':' warn')},
   el('div',{},el('b',{},actLabel(a.action)),' ',a.subject?el('span',{class:'tag gray'},a.subject.split(',').map(subName).join('، ')):null,' ',el('span',{class:'soon'},a.actor+(a.detail?' - '+a.detail:''))),
   el('span',{class:'soon'},new Date(a.at).toLocaleString('ar')))));
  if(!r.items.length)l.append(el('div',{class:'empty'},'لا توجد عمليات بعد.'));
 }catch(e){toast(e.message)}
});

/* ---- رفع الملفات ---- */
$('fFile').addEventListener('change',async()=>{
 const f=$('fFile').files[0];if(!f)return;
 if(f.size>25*1048576){$('upHint').textContent='الملف أكبر من 25 ميغابايت.';$('fFile').value='';return}
 $('upHint').textContent='جارٍ الرفع... لا تغلق الصفحة';
 try{
  const r=await fetch('/api/upload?subject='+encodeURIComponent($('fSub').value)+'&name='+encodeURIComponent(f.name),{method:'POST',headers:{'Content-Type':'application/octet-stream'},body:f});
  const j=await r.json().catch(()=>({}));
  if(!r.ok)throw new Error(j.error||'فشل الرفع ('+r.status+')');
  $('fUrl').value=j.url;urlHint();$('mform').dispatchEvent(new Event('input'));
  $('upHint').textContent='تم رفع «'+f.name+'». اضغط «حفظ المحتوى» لإتمام الإضافة.';
 }catch(e){$('upHint').textContent=e.message}
 $('fFile').value='';
});

/* ---- أسئلة الطلاب ---- */
function canMgr(sid){return !!state.user&&(isAdmin()||state.user.subjects.includes(sid))}
async function loadQ(m){
 const box=$('qList');box.replaceChildren();
 if(m.id==null||m.subject==='library'){$('qa').hidden=true;return}
 $('qa').hidden=false;
 $('qName').value=store.get('zy_qname','');
 try{
  const mg=canMgr(m.subject),rows=await api('/api/questions?material='+encodeURIComponent(m.id));
  if(viewing!==m)return;
  if(!rows.length)box.append(el('div',{class:'hint'},'لا توجد أسئلة بعد. كن أول من يسأل.'));
  rows.forEach(q=>box.append(qItem(m,q,mg)));
 }catch(e){box.append(el('div',{class:'hint'},'تعذّر تحميل الأسئلة.'))}
}
function likeBtn(kind,id,n){
 const k=kind+id,b=el('button',{class:'ic',type:'button','aria-pressed':String(liked.has(k))},(liked.has(k)?'♥ ':'♡ ')+n);
 b.addEventListener('click',()=>likeIt(kind,id,b));return b;
}
function qItem(m,q,mg){
 const ans=q.answer?el('div',{class:'ans'},el('b',{},(q.answered_by||'الدكتور')+': '),q.answer):null;
 const item=el('div',{class:'qa'+(q.hidden?' hid':'')},el('div',{class:'qn'},(q.name||'طالب')+(q.hidden?' · مخفي':'')),el('div',{class:'qb'},q.body),ans);
 const rl=el('div',{style:'margin-top:6px;display:grid;gap:4px'});
 (q.replies||[]).forEach(r=>rl.append(el('div',{class:'rp'+(r.hidden?' hid':'')},el('b',{},(r.name||'طالب')+(r.doctor?' (الدكتور)':'')+': '),r.body,
  mg?el('span',{},' ',el('button',{class:'ic',type:'button',onclick:async()=>{try{await api('/api/replies/'+r.id,{method:'PATCH',body:JSON.stringify({hidden:!r.hidden})});loadQ(m)}catch(e){toast(e.message)}}},r.hidden?'إظهار':'إخفاء'),' ',el('button',{class:'ic',type:'button',onclick:async()=>{if(!await ask('حذف هذا الرد؟'))return;try{await api('/api/replies/'+r.id,{method:'DELETE'});loadQ(m)}catch(e){toast(e.message)}}},'حذف')):null)));
 item.append(rl);
 const ri=el('input',{maxlength:'500',placeholder:'اكتب ردك...','aria-label':'ردك',required:'',style:'flex:1;min-width:160px'});
 const rf=el('form',{class:'row',style:'margin-top:6px',hidden:''},ri,el('button',{class:'btn sm',type:'submit'},'إرسال'));
 rf.addEventListener('submit',async e=>{e.preventDefault();try{await api('/api/replies',{method:'POST',body:JSON.stringify({question:q.id,name:store.get('zy_qname',''),body:ri.value.trim()})});loadQ(m)}catch(x){toast(x.message)}});
 const acts=el('div',{class:'row',style:'margin-top:6px'},likeBtn('q',q.id,q.likes||0),el('button',{class:'ic',type:'button',onclick:()=>{rf.hidden=!rf.hidden;if(!rf.hidden)ri.focus()}},'رد'));
 item.append(acts,rf);
 if(mg){
  const ta=el('textarea',{rows:'2',maxlength:'1500',placeholder:'اكتب الإجابة الرسمية...',hidden:'','aria-label':'الإجابة'});ta.value=q.answer||'';
  const save=el('button',{class:'btn sm',type:'button',hidden:'',onclick:async()=>{try{await api('/api/questions/'+q.id,{method:'PATCH',body:JSON.stringify({answer:ta.value})});toast('تم الحفظ');loadQ(m);loadInbox()}catch(e){toast(e.message)}}},'حفظ الإجابة');
  acts.append(el('button',{class:'btn sm sec',type:'button',onclick:()=>{ta.hidden=false;save.hidden=false;ta.focus()}},q.answer?'تعديل الإجابة':'إجابة رسمية'),save,
   el('button',{class:'btn sm sec',type:'button',onclick:async()=>{try{await api('/api/questions/'+q.id,{method:'PATCH',body:JSON.stringify({hidden:!q.hidden})});loadQ(m)}catch(e){toast(e.message)}}},q.hidden?'إظهار':'إخفاء'),
   el('button',{class:'btn sm danger',type:'button',onclick:async()=>{if(!await ask('حذف هذا السؤال نهائياً؟'))return;try{await api('/api/questions/'+q.id,{method:'DELETE'});loadQ(m);loadInbox()}catch(e){toast(e.message)}}},'حذف'));
  item.append(ta);
 }
 return item;
}
$('qForm').addEventListener('submit',async e=>{
 e.preventDefault();if(!viewing)return;
 const name=$('qName').value.trim();store.set('zy_qname',name);
 try{await api('/api/questions',{method:'POST',body:JSON.stringify({material:viewing.id,name,body:$('qBody').value.trim()})});$('qBody').value='';toast('وصل سؤالك. سيجيب عليه الدكتور');loadQ(viewing)}
 catch(err){$('qMsg').textContent=err.message}
});
async function loadInbox(){
 const box=$('inbox');
 if(!manageable().length){box.hidden=true;return}
 try{
  const rows=await api('/api/questions?pending=1');
  state.inbox=rows.length;renderTabs();box.hidden=false;const l=$('inboxList');l.replaceChildren();
  if(!rows.length){l.append(el('div',{class:'hint'},'لا توجد أسئلة بلا إجابة. ممتاز!'));return}
  rows.forEach(q=>{const m=state.items.find(x=>x.id===q.material);l.append(el('div',{class:'mrow'},
   el('div',{},el('b',{},q.title||''),' ',el('span',{class:'tag gray'},subName(q.subject)),el('div',{class:'hint'},(q.name||'طالب')+': '+q.body)),
   el('div',{class:'acts'},m?el('button',{class:'btn sm',type:'button',onclick:()=>openViewer(m)},'فتح والإجابة'):null)))});
 }catch{box.hidden=true}
}

/* ---- المساعد الذكي ---- */
const ai={hist:[],sub:null,mat:null};
function openAi(sid,m){
 if(ai.sub!==sid||ai.mat!==(m?m.id:null)){ai.hist=[];$('aiLog').replaceChildren()}
 ai.sub=sid;ai.mat=m?m.id:null;
 $('aiCtx').textContent='المادة: '+subName(sid)+(m?' · الدرس: '+m.title:'');
 if(!$('aiLog').children.length)$('aiLog').append(el('div',{class:'bub a'},'أهلاً! اسألني عن أي فكرة أو مسألة في هذه المادة وسأشرحها لك.'));
 $('aiDlg').showModal();$('aiQ').focus();
}
$('aiBtn').addEventListener('click',()=>openAi(state.view==='subject'?state.subject:(viewing?viewing.subject:state.subject),null));
$('vAi').addEventListener('click',()=>viewing&&openAi(viewing.subject,viewing));
$('aiClose').addEventListener('click',()=>$('aiDlg').close());
const AIM={img:[],aud:'',rec:null};
function aiPrev(){$('aiPrev').textContent=(AIM.img.length?'📷 '+AIM.img.length+' ':'')+(AIM.aud?'🎙 مسجّل ':'')}
function aiShrink(f){return new Promise((ok,no)=>{const im=new Image(),u=URL.createObjectURL(f);im.onload=()=>{const s=Math.min(1,1024/Math.max(im.width,im.height)),c=document.createElement('canvas');c.width=Math.round(im.width*s);c.height=Math.round(im.height*s);c.getContext('2d').drawImage(im,0,0,c.width,c.height);URL.revokeObjectURL(u);ok(c.toDataURL('image/jpeg',.78))};im.onerror=()=>no(new Error('صورة غير صالحة'));im.src=u})}
$('aiImgB').addEventListener('click',()=>$('aiImgF').click());
$('aiImgF').addEventListener('change',async()=>{const f=$('aiImgF').files[0];$('aiImgF').value='';if(!f)return;try{const d=await aiShrink(f);if(d.length>650000)throw new Error('الصورة كبيرة، جرّب صورة أصغر.');AIM.img=[...AIM.img,d].slice(-2);aiPrev()}catch(e){toast(e.message)}});
$('aiMicB').addEventListener('click',async()=>{const b=$('aiMicB');if(AIM.rec){AIM.rec.stop();return}try{const st=await navigator.mediaDevices.getUserMedia({audio:true}),mr=new MediaRecorder(st),ch=[];AIM.rec=mr;b.textContent='⏹ إيقاف';mr.ondataavailable=e=>e.data.size&&ch.push(e.data);mr.onstop=()=>{st.getTracks().forEach(t=>t.stop());AIM.rec=null;b.textContent='🎙 صوت';const bl=new Blob(ch,{type:mr.mimeType||'audio/webm'});if(bl.size>900000){toast('التسجيل طويل، اجعله أقصر من دقيقة.');return}const fr=new FileReader();fr.onload=()=>{AIM.aud=fr.result;aiPrev()};fr.readAsDataURL(bl)};mr.start();setTimeout(()=>{if(AIM.rec)AIM.rec.stop()},60000)}catch{toast('تعذّر الوصول للميكروفون.')}});
$('aiForm').addEventListener('submit',async e=>{
 e.preventDefault();
 const q=$('aiQ').value.trim();if(!q&&!AIM.img.length&&!AIM.aud)return;
 const log=$('aiLog'),send=$('aiSend'),imgs=AIM.img,aud=AIM.aud;AIM.img=[];AIM.aud='';aiPrev();
 log.append(el('div',{class:'bub u'},...imgs.map(s=>el('img',{src:s,style:'max-width:120px;border-radius:8px;display:block;margin-bottom:6px'})),aud?'🎙 رسالة صوتية ':'',q));
 const wait=el('div',{class:'bub a'},'يكتب...');log.append(wait);log.scrollTop=log.scrollHeight;
 $('aiQ').value='';send.disabled=true;
 try{
  const r=await api('/api/ai',{method:'POST',body:JSON.stringify({subject:ai.sub,material:ai.mat,question:q,history:ai.hist,images:imgs,audio:aud})});
  wait.textContent=r.answer;ai.hist.push({role:'user',content:q||'(مرفق)'},{role:'assistant',content:r.answer});ai.hist=ai.hist.slice(-6);
 }catch(err){wait.textContent=err.message}
 send.disabled=false;log.scrollTop=log.scrollHeight;
});

/* ================= v2: التنقل الداخلي ================= */
/* ================= v3: أيقونات المواد، المنشورات، الأخبار، الجداول ================= */
/* مولّد QR مدمج (وضع البايتات، تصحيح M، إصدارات 1-10) */
const QR=(()=>{
const ECC=[0,10,16,26,18,24,16,18,22,22,26],BLK=[0,1,1,2,2,4,4,4,5,5,5];
const EXP=new Array(512),LOG=new Array(256);
(()=>{let x=1;for(let i=0;i<255;i++){EXP[i]=x;LOG[x]=i;x<<=1;if(x&256)x^=0x11d}for(let i=255;i<512;i++)EXP[i]=EXP[i-255]})();
const gm=(a,b)=>a&&b?EXP[LOG[a]+LOG[b]]:0;
function rsGen(n){let r=[1];for(let i=0;i<n;i++){const nr=new Array(r.length+1).fill(0);for(let j=0;j<r.length;j++){nr[j]^=r[j];nr[j+1]^=gm(r[j],EXP[i])}r=nr}return r}
function rsEnc(data,n){const g=rsGen(n),res=new Array(n).fill(0);for(const d of data){const f=d^res.shift();res.push(0);for(let i=0;i<n;i++)res[i]^=gm(g[i+1],f)}return res}
const rawMods=v=>{let r=(16*v+128)*v+64;if(v>=2){const a=Math.floor(v/7)+2;r-=(25*a-10)*a-55;if(v>=7)r-=36}return r};
const dataCW=v=>Math.floor(rawMods(v)/8)-ECC[v]*BLK[v];
function make(text){
 const bytes=[...new TextEncoder().encode(text)];
 let ver=1;for(;ver<=10;ver++){if(bytes.length<=dataCW(ver)-2)break}
 if(ver>10)return null;
 const bits=[];const put=(v,n)=>{for(let i=n-1;i>=0;i--)bits.push((v>>>i)&1)};
 put(4,4);put(bytes.length,8);bytes.forEach(b=>put(b,8));
 const cap=dataCW(ver)*8;put(0,Math.min(4,cap-bits.length));while(bits.length%8)bits.push(0);
 for(let p=0xEC;bits.length<cap;p^=0xEC^0x11)put(p,8);
 const cw=[];for(let i=0;i<bits.length;i+=8){let b=0;for(let j=0;j<8;j++)b=b<<1|bits[i+j];cw.push(b)}
 const nb=BLK[ver],ne=ECC[ver],raw=Math.floor(rawMods(ver)/8),short=nb-raw%nb,sl=Math.floor(raw/nb)-ne;
 const blocks=[];let k=0;
 for(let i=0;i<nb;i++){const len=sl+(i<short?0:1);const d=cw.slice(k,k+len);k+=len;blocks.push({d,e:rsEnc(d,ne)})}
 const fin=[];for(let i=0;i<sl+1;i++)blocks.forEach((b,j)=>{if(i<b.d.length)fin.push(b.d[i])});
 for(let i=0;i<ne;i++)blocks.forEach(b=>fin.push(b.e[i]));
 const size=ver*4+17,M=[],F=[];for(let i=0;i<size;i++){M.push(new Array(size).fill(0));F.push(new Array(size).fill(false))}
 const set=(x,y,v)=>{if(x>=0&&y>=0&&x<size&&y<size){M[y][x]=v?1:0;F[y][x]=true}};
 for(let i=0;i<size;i++){set(6,i,i%2==0);set(i,6,i%2==0)}
 const finder=(cx,cy)=>{for(let dy=-4;dy<=4;dy++)for(let dx=-4;dx<=4;dx++){const d=Math.max(Math.abs(dx),Math.abs(dy));set(cx+dx,cy+dy,d!=2&&d!=4)}};
 finder(3,3);finder(size-4,3);finder(3,size-4);
 if(ver>=2){const na=Math.floor(ver/7)+2,step=Math.ceil((ver*4+4)/(na*2-2))*2,pos=[6];for(let p=size-7;pos.length<na;p-=step)pos.splice(1,0,p);
  for(let a=0;a<na;a++)for(let b=0;b<na;b++){if((a==0&&b==0)||(a==0&&b==na-1)||(a==na-1&&b==0))continue;for(let dy=-2;dy<=2;dy++)for(let dx=-2;dx<=2;dx++)set(pos[a]+dx,pos[b]+dy,Math.max(Math.abs(dx),Math.abs(dy))!=1)}}
 const fmt=mask=>{const d=(0<<3)|mask;let r=d;for(let i=0;i<10;i++)r=(r<<1)^((r>>>9)*0x537);const b=((d<<10)|r)^0x5412;const g=i=>((b>>>i)&1)!=0;
  for(let i=0;i<=5;i++)set(8,i,g(i));set(8,7,g(6));set(8,8,g(7));set(7,8,g(8));for(let i=9;i<15;i++)set(14-i,8,g(i));
  for(let i=0;i<8;i++)set(size-1-i,8,g(i));for(let i=8;i<15;i++)set(8,size-15+i,g(i));set(8,size-8,true)};
 fmt(0);
 if(ver>=7){let r=ver;for(let i=0;i<12;i++)r=(r<<1)^((r>>>11)*0x1F25);const b=(ver<<12)|r;for(let i=0;i<18;i++){const bit=((b>>>i)&1)!=0,a=size-11+i%3,c=Math.floor(i/3);set(a,c,bit);set(c,a,bit)}}
 const dbits=[];fin.forEach(c=>{for(let i=7;i>=0;i--)dbits.push((c>>>i)&1)});
 let idx=0;
 for(let right=size-1;right>=1;right-=2){if(right==6)right=5;for(let v=0;v<size;v++)for(let j=0;j<2;j++){const x=right-j,up=((right+1)&2)==0,y=up?size-1-v:v;if(!F[y][x]&&idx<dbits.length){M[y][x]=dbits[idx++]}}}
 const maskFn=[(x,y)=>(x+y)%2==0,(x,y)=>y%2==0,(x,y)=>x%3==0,(x,y)=>(x+y)%3==0,(x,y)=>(Math.floor(x/3)+Math.floor(y/2))%2==0,(x,y)=>x*y%2+x*y%3==0,(x,y)=>(x*y%2+x*y%3)%2==0,(x,y)=>((x+y)%2+x*y%3)%2==0];
 const pen=m=>{let p=0;for(let y=0;y<size;y++){let run=1;for(let x=1;x<size;x++){if(m[y][x]==m[y][x-1]){run++;if(run==5)p+=3;else if(run>5)p++}else run=1}}
  for(let x=0;x<size;x++){let run=1;for(let y=1;y<size;y++){if(m[y][x]==m[y-1][x]){run++;if(run==5)p+=3;else if(run>5)p++}else run=1}}
  for(let y=0;y<size-1;y++)for(let x=0;x<size-1;x++)if(m[y][x]==m[y][x+1]&&m[y][x]==m[y+1][x]&&m[y][x]==m[y+1][x+1])p+=3;
  let d=0;m.forEach(r=>r.forEach(v=>d+=v));p+=Math.floor(Math.abs(d*20-size*size*10)/(size*size))*10;return p};
 let best=null,bp=1e9,bm=0;
 for(let mk=0;mk<8;mk++){const t=M.map(r=>r.slice());for(let y=0;y<size;y++)for(let x=0;x<size;x++)if(!F[y][x]&&maskFn[mk](x,y))t[y][x]^=1;const pp=pen(t);if(pp<bp){bp=pp;best=t;bm=mk}}
 const saveF=F.map(r=>r.slice());
 // اكتب بتات التنسيق للقناع الأفضل
 const M2=best,S=(x,y,v)=>{if(x>=0&&y>=0&&x<size&&y<size)M2[y][x]=v?1:0};
 {const d=(0<<3)|bm;let r=d;for(let i=0;i<10;i++)r=(r<<1)^((r>>>9)*0x537);const b=((d<<10)|r)^0x5412;const g=i=>((b>>>i)&1)!=0;
  for(let i=0;i<=5;i++)S(8,i,g(i));S(8,7,g(6));S(8,8,g(7));S(7,8,g(8));for(let i=9;i<15;i++)S(14-i,8,g(i));
  for(let i=0;i<8;i++)S(size-1-i,8,g(i));for(let i=8;i<15;i++)S(8,size-15+i,g(i));S(8,size-8,true)}
 return M2;
}
function draw(canvas,text,px){
 const m=make(text);if(!m)return false;const n=m.length,q=4,sc=Math.max(2,Math.floor((px||240)/(n+q*2)));
 canvas.width=canvas.height=(n+q*2)*sc;const c=canvas.getContext('2d');c.fillStyle='#fff';c.fillRect(0,0,canvas.width,canvas.height);c.fillStyle='#000';
 for(let y=0;y<n;y++)for(let x=0;x<n;x++)if(m[y][x])c.fillRect((x+q)*sc,(y+q)*sc,sc,sc);return true;
}
return{make,draw};
})();

const SUBJIMG={"e1": "data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCADAAMADASIAAhEBAxEB/8QAHAAAAAcBAQAAAAAAAAAAAAAAAQIDBAUGBwgA/8QARxAAAQMDAgMEBgcGBQIFBQAAAQIDBAAFERIhBjFBE1FhcQcUIoGRoSMyQlJiscEIFTNykqIkQ4Lh8LLRFhclU8JERWNz8f/EABkBAAMBAQEAAAAAAAAAAAAAAAECAwAEBf/EACIRAAICAwACAwEBAQAAAAAAAAABAhEDEiEEMRMiQVEyYf/aAAwDAQACEQMRAD8A6B6UAz2p26frXva7k/H/AGoDntiMDdOeZ765a4OKivE4NEyodB8a9qVjkPjQMKZHeK9SWT1Sn40YFQHIfH/asEMTtSaM4P8AMaPqV3D4/wC1ESVb7DmetagBt+414UHtdw+NASofZ+dYIYk7bGvZPa7/AHf1ohKj0Hxr2VdryH1e+sgBtz0PwoBivb9w+NCEL7gPAmsGjw50ZX1U/wAwoNJAyceWa85qSAMD6w6/7VqM+BtJydjTK73WFaIwfuMhDDajpTqyVLPclI3J8BSd9uhtkVCkMh+VIWGYzAVguuHkOWwAySegFesfD6YbyrlcnfXbur68lSfqZ+w0PsJ8tz1NFKwr0NGbpdJqdVssLyWzyduDwjAjvCN1fEClW2eJ85cVY0D7qUvr+e1WVCgeW5NA8vHf8KdRBZW5Eu/w1fS2mJPaOMmFJKHB/pcAz7jStvv0OZIEUl6LNIz6rKb7JfuzsoeRNTmsFODz8uVRl7t0O6RixNYDrY3TnYpPekjdJ8RQaMOHPrI86Ag55Gq7Z50qHc/3LcXjIcCC9Ekr+s+0NiFfjT17xvVhOruB8j/tStGPJJxRT/Gz+HHzoyaKCO2Pl+tAwpQGivuNx2FvyHW2WUDK3HFBKUjvJOwqpf8AmXwWXn208SW9S2RlWlSlA74wkgYUd+QyawVFst29DvVEkelGyoOIkC+zSdkluAptJPm5pFEkcf3NaCYPDSEDH1p1yab+SNRpXJIosUmX7FChBIO4zk1jc/0g38nQubYrcT0aaXIUn3qKQajZXEd6njDHEV9fJ5iDFShJ8tKVEfGl+RDLA2bypBSnJG3fyqLm36zQdXrt1t7BTzC5KAR86wxbUh1o/vGHMlqJ+vdJ+n5KWPypNDbDOewasMb/APWgvq+SD+dL8qHXjmtSPSNwq3kMXT1xXLTCjuPfkMVEv+lGEHVCJYr2+UjGXW0MJ/uVn5VnT0gKb0SbrPUPuR2ktJ92pX/xqLefioV9HGecH3pElSsnySE0PlHXjo0qR6T7juWLRb44xzkTlOke5CP1qCnekq/Pkhm5W6N3JiW7tCfIuL/SqrDuEJKVCREQg7kLQnUB56gT8KmovbvqAShLZVs2tt3KCnIwMDTlSgdhz23pXmob4UvwGBxdxd672zfEs1x1A1iPMhspjujuISAoDxB2rbbNdUXmw265so7NEttDoRnOgkbpz1wcj3VhKZSf3lKjoKuziyUBKXFlWA4jSSCSdtbafDKjWieiO4dpw7LtqiAu3T1tgdza/pE+7dQ91WxZNkQzY0laJiTIK+P2C4kFMK2qdbBPJbjoQVDx0px76guMr05C9JHCswtTn2Uw5bao8RKnFKJwM6Ad8c89KV4tm/ufie23V/2YSkKgyln/AC0LIUhZ8AsDPnUm7bvWOJ7Rdi/oVb2nmuzKc9p2nI6s8vjmqxdEqtcK63xoqPxhebktu6NW+DZUuepSEllRc1pAIQdhnUPa7s0u1x9JmOm3zRbS7NtsiQw5bphdLKktFWhwHkrxHWpq6cMRbrdLvKmvqLVxtybetoJwU6VBWsKzucgYGKTtXDsxhBZl3iM5GENcNpDFvQ0SSjSHHFZyVAd2M1XaNE3FlM4TursWZwPInzJAjN8Pyn5BU6pWvSpR1KGdztgZq1ROP3pDVomTbN6pars6WYj4la3UnfSXEYwArHQ7UkxwTFirsiXpipLEK3PW1aA1p7ZLmcqzk6efLflzqMicGuxDbGpt6kTLVanO0hxVMpRpO+NSgfaxnwpbTCotFh4idwm03FHsvw7kwEkdzhKFp+GPhV2SpJUUtg4HLIrMHZarpxLAs0ca24byZ8052QQPom/M51Y8q0yPr7PLgAUTkgUjY8g6RTDiG7Q+H7XMutycKIkZguLI5nfAA8ScAedP08qxr9o+c6LXaLenUGHpCnXR39mgqSD/AKiD7qCQIq3RmPFnF9w4zuZkXpRTECssW0K+hYT01D7a+8nl0FJ3lQVao7sYBtSQUFKMJGpJCkkDpyqqMOkKKgcknnnnVliJD1ok63kEoKHUg5OMbb922eeKnJ9PQhFJUWK1PJuTRflqfcT6v2qUpd0alakg5ODsAo8t9qmJ0eFDfDYjpfQg/Sdo6olJA5aVKwT7qp3CSsMJhrPtJeci8+iwUj5qTVti3iGzAjuuR5KmQpCUsN6TkJAKs6vrJBOADyIO5FQyLox64SxCiMrt5VGccGdKWmkHHcSlIII8zzqFk3GVLP0zzyx/+R1S/wAzQPviU864BpC1FSU/dGdhTQrKDy276WiiQozlBJHslW5wMUo2txZODvyouCU7bHvoyXdJxjB5UTUHXgEE/W76QdOo/rSuoZ3BJ76buOa3C2wh5537jLK3D8Eg1kZuhJ0DGM1M2K6Kt0SUwUrUxLWS+QdyAjSnSehBzv12ppG4f4gmbxuHrqsH7S2Q0P7yKc3Dh++WePHfu9uTGjPL7NJL6FkKwTghPLkaDSfAbIeOyo67K2zGcy/l4KSoe0rTh1Hu9jl0yasHoqlIa4yuMcEhM6E3JSO9TasH5LNZ+w6GbnFcV/DbdSVn8GcK/tJqc4VkLtfGnDrzmQGZjltfJ6BwFI/uAqmJauiWZWjbeILY3PiLbcQhaFp0rChkKB5iqPwyudY+IIticd9atT6HTF7U5di9mkK0Z+03vgZ5ZFaotoLjkEb1lK276xxddJzlrZWogRYK3JiUtNMbFSiEgrK1K3IGNgBmupHn30u8iSljBUpATnTlSgkZ7snrRfWnNtLLhB3yNxVRVwubo6mRf1G6yAMJS6jSwyDzDbYOB5kknvo6eALGjf8Ac7G/TK8fDVigNskTdzvkeA2VzZMeMgc+1eSnHzz8KgXOIJd5+i4eYVoV/wDcJLZS0jxQg4Lh8TgedOYHBttjyg4xaojRB2UGgSPjmrZFtwATqb5dayA5EXwZYGbQwEMha3HXC6++4crecPNSj3n5VeEJ0pAppFZDYRhPWnnuNBiXYQIGnO/xNY1+0MwFWKNNSCoQpCFr/kVlCv8AqB91bISQjY1l/pwR2vAt414UlTKEE/dBdTv7qdBi+2YBZrdHOJNzd7OCnJA1adYBwVFX2U9M8zyHfV6Xxa3KsT1p4bgEQC0UufVZDu3MJwVHzUc1lt4cckTezJKWGAlIR4gbe4DGPM1YOBy4ucGmkOOrVvobQVqI8gCf0qE4p9PQxSfoGzPqE2UEgpUpCXh36h/uBVnvknU8GmjpbbKtKMDGFKKwfgpPwquSoq7fxQth1Cm1aXE6FDBTyUBj31Lvtam4b5VntI6R/qQSg/8ASKnJeii9gsqC9kcutTXD1lfvt2Zt0dxpla0rcLjqSpKQkZ5DzAqAYH0uB7JrQfRGypV5uUlWdTbKGUn+dWT8kCpy4NJ0iN404Sl8NNxJD0lmXGkKLanGmigNr5hJBJ5jOD4eNVdRSojcFQ+danwpem+M49/4evKshTryozg5lkLIBH4myAfIjxrJ7lFfs1znQ7gkCVDKgvBwFgDIUnPRQwR5+FCLvgIy/oZ5ZSnf6vdVk4U4ymcNW6VFiQEyS+923aqkdmE+yBjABPSlhwNJWyhyVfLewlSErw3HccwCM8yUjqN6rsiO3Cmzo3rCZCIjym+3SkJCwACTgEjrjYmmYG1Iu3D3GXEl+4nhwuzt7EROX5RQhTiktDn7SjsSSBy6029LfESptzj2aKodjC+mkY5dqoYSn3JP9w7qneFI0bhLhOZdbiB6wtsSXUnY4/ymh4nIJHerwrJXu2fdekyVBUiQtTzpHVStzj8h3AUi67NGIOsPIKAPaO1O768otSZLRIccZZuDeP8A3EaVK/uSqmDKwtZSNlDpUipCVWuEtas6H3Iq/FKwFp/6lj3VVcZprh0xbZTU+3sSm8luS2l5OD0UAofnTd+3NuPagnJ8zVa9Cc0zfR7a23SS9C7SCsHvaUUj5aav+kAcq6TzJqmRrMBKRyPxNLmMgJxj5mnPKgPhRTEGXqzeo5B5957qVDbaEknYDckqOAO8mo/iC7xbJEdlTnChvKUoSlJUtxZGyEJG6lHGwH5VlHFt4nXiN/6qpUaG7u1a217EfefWP4h/CPZH4udTnNRLY8bZbb36S7RDnMMWxp25Mh5Db0ppelpAKgk6Cf4hBP2due9aFoA2yfjXMbSFP3KOzqBLj7Le2wx2idh3CunEHJJ8Sa0J7I2SCiEz7Iqr8XWtq8Wubb5Kcsy2VMr8M9fccH3VasDFR01A3OM4H61VMkvZxxGsrwdeiErBilSX3FbkEHAHiSdgPfyFWSy8TJsUcxbayC4D7elWlGfxKG6z8h4UHHc9cO4XqM0dDy7i9qUNic4Oo/6SAPOqrbVJI0gDTyxUpqzuxskuI5Mg3pqdK7MrUUOZaSQNJyk8ye+p9kldlQhQIVHkrbx+FaQofNtfxqFvCO3tcFQGTpWyfzFTcGSmRBlEgZXGRIT5oIJ+RUKm1wsuMSjqShSjkmrvwHd27axrWFlMmQTqTuQEgJG3XcE++qKjQQVA5UP+Ypd+6RG+HTGbkIVIERTIbSlROtZ9rpj7RqclaGf/AEttmj2jhuZDkr4iUuTGXqGVsoCs5yFJBUrBB3prx+4L9Ij3eIhDobawot79sxvv46d9ueNVU31cNoy0lKU+AH6VKWq7SoEcsxuyI1laC4kq7MnngZwQTvv3nvoaV1C10j3YLDgGSXDj2dR1be+n3DsZH75gw3ABH1lRQPtaQVaQPHHLrvTQ4SkBA3TuO4f9h4UnICJKR2gBKT05g01WhtUXzih03WOhi4SXojIe7VwBSWysgHAJXjYEnlUTGb4PYH+JksuqxvrkOPH4Iqnpix2jrDSNXMEjnSxwlOUHzGaX4qCLLVF/fdzcgJUmCp//AAxKVJ9jSOitwM550dx8m23BpPNJbkgeKFFJ/tWaYazr6AU5iup9dYZOAmRqYVnqFpKR8yn4VRAl6o1r0ET9EniG3/ZU61ObT3BxGlX9yPnWyZ2rm/0MzvVeNrdqVtOhvQ1D8aCHE+/Y/Oujm/aQCOdXXVZ52ZVI9sKiOJuIIPDdpeuFxWrs2wcNtjLjhAJ0oT1OAT3AAk7UrxDeINgs0q63V4MQoydbiyMnwAHVR5AdTWcyoz/Elkn3G5Ds5lxiBuOzqyIkdzB0D8ak7rI55CRsKdRdWSQnEkv8QtRr9d09lJlNdo0yDlMKMeSE/jWMZXzOcbAYqjcQTFXG+raayG2kdovT9lPJKfDPPy86tfFtzRbraphhvV9RCm0nBcUrIbYT3asHPchKj3VAMwRbrbpkuByY8ovSF43cWeZx3dAOgAFcU/ds7U+UiN4ZIl8Y2eOk/VlJcWO5KElf6Cuk4itSARvWC+ieGJfGMyZp+jiNBAz993f5JR/dW/R0hKQBXRCNI5skm2KDl/tTKU2V6wMj2TToIRgeyPhSLiUh1Wwxp/Wqol+nMnpwsYh39i5NKUEzllt1PRLiUjB94HyrO4OG17nB/Ot7/aAgJVwn6yhA1xZLbpI+6SUn86wFon1ojAxmlmdmF2i0so7WySQDlbSkvJx4bGnHDGVrjNLIA1riK8l+ynPh7QPupK3KIIRgfTNKScHOc5+dMYMosrltoBC8IcHgQMfnipJWjqfCSLZZZSpJOcbg/wDPCk23dZwoY8TXrhIP70kpAAQpfapA7l+3/wDLFEi6Xr5b2FPtNIeK0ntX+xSrAyAV9PkK0Yt8QG/0cuSAhGnpjbO2abGVGKgPWWx4BWo/AVpkvh7hB2I0xcYMzhK5FIDcyQgSoz/iXDlJB78pNQs7gPjKElLlqaj3qArdEm1ykFKh/KSP1rqxeLGT+zo5p+Q4/wCSsoblvMOLg265SWW91uNxFlKR3kkACiItV6fiy5ca0uIYihJedfeQ2EBRwCRknGfCrr6M75Kaut94buTUiNJmWx4iO+goWHEAqHsnfkTvRuFXvX5My19LrbJEZIz/AJiUhxHzSR76aXjRxzS9lcUpZcUpfqM3V6zry9KjNjuabW6fmUip+wcPolxP3hcJU1q2hRQktBCXJTn/ALbScEk96s4T57U1sVn+niOXSK7JlSMKiWlGUuyO5bnVDWeuxVjbA3rVVwpfCsFq93S3SL5xCtPZQbfAjqUzGx9lOkYbSOp28Mk5q+THiSqJCDn7kUjirgmNwxwg3drlNeaukmW0hmEt8rCWlKwpJHVQBBJ6YqlSmVJ9tKj2iN0Y7xy+eKsnEXC3pB4lZuF2vlpeZV2JWFSXm2Q2lPtBKEZ2Axy6+dVtMkOsNvc0rSF79QRmuTPjjFfUrjk5eyejzjZ7wzcWR7ESaxcE46NqI1D+lZHurqdh5tKHHFuIS2nKitRwlKQM5J6DFcnHTItkLV/mR3Ia/wDTkD+1STWiQeJDxvZ7ZYYbi1wmITMi/OoPMDCURc97ixlX4RjvpMK2VCeRHlkt6RGXONeDrrdtK02xLWLQysYLvtgLlqHeoEhsHkkk8yMLXaebciNFismRJdLbEeOjYuLwAlI7hsST0AJ6VP364NrhyQ8EBrRoKRskADGB3DFZteJz4aTKYJTd7o0WIWSMxYh+u74KcHXonT9411yhyjhUunrXE/fvELspyR2luthW2063smVJP8Z5P4dghP4U024kkNNLW0hQCE5KtJyduZJP/BSL3E1vsFuZs9miTLhIQAhSo7Suxb8CvByf5QfOk+HltT73BhXWBKkLlu6AwnSy0MAqKlgqK1gAb5wOW1cE8EnK2dUcq1NB9DNrWxwlGmvoKX7k8qasY3CVbIH9IT8a1JkYHI1E25hKWGU6UhIIAAGwGNsVKpbQkfVFUoi+gik3ACvYdP1pQ7cyKJkKc9nBwOhrIUpfpLtf7z4WusUJyXIy8D8QGofMCuUArZpaftIBJrtG7pCmF7cq43v8RVuucyHg/wCFlOMjyCiR8iKNcOjAyTtUgMuMuI5agVZ+fupKaBH4iAIw2oqR5A+0Kj4kjCQBnvqR4oOmREkhOQUIcz0ONjUv07W7RJzkpcjwXkYOtotE/ibUU/kUn31DXeKotR3EgqebfRp36KOkjy3FSrJItTqTuY8sLGPuuIIPzQj40ynZkwJDQA1LbVg9xG4x78VsctZCuOyNHsHBPpCtLSi3KjWiCrZbNwloUyofiaOpNSaIFrtoXIc4st1kuowVO8PurU0536mVApB8j7qp9rsV/wCIIrE1q2TpaXm0udu8CUkEZzrWak7bwFc5UwR1XKyxnyCQz62l1zA5nSjJrtnOUu0Ux+NjgvtIuUj0h2RLMMym5d+nxCSzOfiNtOIJBB04AwCCRt31m9uu37sv8a4xk49VkF5ptxWNsEBJIz31OTuF7Rabu3a7hxI49clJKlx4MEr7IDclaiSEgDffG2+1QnGFmZtE9hEGUZUSRGRJjyOi0qB3GOlQls+s7sHwRuK/SxTfSPeHnXHoqYUFxwYW4zGTrV5qVkmoSZxfe5YPbXycrOwSh8pz7k4q5rXwJw2uztXGB2YucMSmZ8hJkIBzghQycEHBzgjfenMpHFMSEZHDK7fdLOs5TKsSGY8lI8glSVY8j7qZYpvrOafkYovWETPoHDt/vT2tu3XOZq+2tCyP6l1UJEGRbn3oE1pbMmI6phxtfNJHIfAirTeLjf5Uhxv/AMUXCY7neFcJKoUgeATkNr9yh5VRHDJi3iaxMYkx3VlL2h9BSrfYnfnyG+/nVJ+OlHazkl5DlKqLLFJdtpjMjVI9ca7FPVSnAUY+KUVpPADLPDVgvFmbA9YRenEvOAYU4AlKkk+GDVD9FkcXHid24O7xrOhpR7i84sJTnyTqNW+9umHxFd5qifV3nUPYSMnWEBJ27zgbUcOPVWcnkZNnRLXiW3J1x5RPqSE9vM30/RD7GemtQ0/y6z0phwOyu/3GZxHN+q8SI6CANLY5HHTPPHQYHSq5xW1Nf9U4faA9emq7a4qCshCRt2fknHZjvIdPWr0y63Z7S3GQ8j2U47NprPzJwKq+nL6GvFMwpWGUKUcnSAV4zQ+iu2ev3OTe1gFoaosTxSD9I4P5lDA8E+NVO6yXrvdY1rglSbhPJaSvI+ga/wAxzbbZOQPOty4XtrNtt8eLFa0MMIDTSQPqpA2qWV8oeBPtHsW21AavaxS4KiopU3pA65pNxJ0pSEE752NKoTjCt9RG4JqA1A4CgCQKABKXSEgDbkBXhmvf5gPXT+tBAGdxb1NL5Vyf6Xohh8b3IYwmShqSPeNJ+aa6zlZIxnbrXO37QcDRdbPMSNnW3YpI7xhY/NVMmUxOmZPCcwrflU/ex6xYI68klAKPLqKrkcJChsMZqyBCV2eW0pZ1N4WkAbGpP2dy9CtlfLsR8DJL0TVt95shWP7TTdbuheQds0lwsoesRm1HCA/2Sj3JX7J+SjSjjOhRbd2Ug6SPEbH55pUqkFeiO4diXziO7G0QTNmdmrQhC3VlphGdsnOlKR//ACtXitxuCWX7Jwq5He4icaK7neHAEtQmxzJPQDPLnnvJAqp8McVXThqyXu221TSUT3w8h3UQto6AFY25nA3ztUDcpcmXCRBYUzFiZDjqcKcXId++4TpzjJwnkPPeu9ZU0kyGrVsLxPxGwiI/bLIpz1J0gy5bo+nuC+eV/dbzuEdeasnlbY8k3X0U8LXDdTkBx61u+QOtvPuPzrPFWhlz+LIeWeuhCUf96cxYTTEcsNmR6uV6y2X16CrGMlIIGceFbNlg1rE2FZIT2Zb+NrnGlej7hsOSmhNtsp6MW1KAUWljUk454yAKptnv861yvWbJLlx3s7qiat/PAwr308Zjxm1am47KVdCEAn4nJpw86tZ9pal+ZzihDytY60bJg3nuWdr0oy7pE9V4s4Zj3ps7dqoJYWB37/piqZxDKiuu9vb4siHCYQ4pMd2X24TkD6u3s8t/dSpRk8tqjrsgm3SUnfLSsZ8N6l8mzC4OMTQuBYq7DDvEZeUmZBhTgTsSVBRV8FAiptM5gy5VymLCIlu9vUer5GoEd+hJ146qU0OtM7wXpM2HHtzXayHmm4zCAcagpKSAT0AO5PQA1HXRDMi5wOH4MpJiRP8AEyJCkjDqtRIUQfvKyvH3UtjpXS3SpHA3bJLhpCgHbpOGJks6g2lKllCBslAx3J28efWjXS4oLh7dwspH2F7OK/lQMqPwpvxMxIlx+zHFd1DRGOyiBLaMdw0IH50b0WWu5T7qhNsnyGrHCX9M8lCEKkuD/LCgkFWPtEnwoOWqAo2Xn0b8MFudJvU2OtqVIQlllp0AKaZG+46KUd8dABnrWsw2whAwKYQI5SrJG+2c+VS7YGOVc0pWx1wMrbR19qhznwoFn+H/ADfpRepqbCeFAf4vuowopSSrUCO6iuAQnIHsGsa/aAhKd4TblhOTDltuf6VZQf8AqrZlqJSobHHfVK9JML96cIXeKEDU5Fc0/wAyRqHzAooaPGckvZbfUlI5E1P2h3VlCtw4gp8qg5vtFDgGMpyatvCPDF4msNTkIYiQuYkTXuySryH1iPzpJuundjuRWbfrQ9IbSDke2D4g4/Wpu9OFVzkKHJ0h4f60hf5k0hKaTF4pks9o2shakFTRJSdScjGd+Yp+8hMiPCU2CXywpGSQEkNE7HuOlSTmkb/SiRGoV7IpMAZJPKvLcB2RkEc8igSsH2e+i2axTnsDy5Ci4JOSNxQjagOTueX/AD/njQCHQeooArqaLq7q97PQUGZAhQ1HeiGK7Olx4MdCVPy19ggLWEJJIPNRIA/57yqebZSp51YQ0kZKzyFad6MvRe5dUNcR8ZsGPaEfSRIDwwqT1C3B0T1CevPlTxVdZKc16GC3ZPBUeUjimK4ma1ETEYlRj2rKkBOF4UPabcWAlPtAAAq33qpW69M21Lkt90PXCSS64GAFHPcPwgYHuqX43u6W7hKXALiLQ24lptouFakoJICU6slSdidB2AG1VSxRYjl6ElbfYxnFdmU4IASsFK1afs7KzjpirrPy2cyw9LpwUlfHtzdjXCa/GhtI7YxmshyQgHBy59kZI2Tv410Dw/a48CKzGisNsMNJCUNtpwlI7gK5+9FoNk4usjcjKC487bnc8tRBx/cj510/Ca0JAxy23oSm5CZI6CjCMKV5j8qcDPdRED21+Y/Kj70jEAdB+jyPtfpXhzoTlRQO45oVDCse+gYIM4pFUYKd+usAjOAaWCxgbK+BooWO15K+r3HvomCrYBG61VG3OMgsnOSORFS2sY5K+BpjOwWySFY/lNYBx4YLcC73AXFIEa2yFt6VcnFJVtn8IGD45xRJvFNyurmY7pjtE4StQy5jwzsj3b+NG9KbT8bjC529zOFTXHxkHCkH2gfmPhUBGO3j1NaS/Trxt0P5UdEKQiU2446tzS8pxxWokg75J99SkgqXa5Ogn6J0HCeehxJQr5hFR809pb2idwkqR8RS8CbHDCjJdDbb7ASFKBKQoaVJzgZ5pxt30slyyyJiE1GTHlIXDRMUhhTLT72UrQrAIJSCEkpGxJ8BUEIshlSlupHsHCgD9Xz8PHlUq5e4ynNaJSyoDSkRYqlY/qUkfLc02XPafdyqDcHzo0HW8llJHPBCU5xt96kCN8lXIHHlXipIOFKSFdAVUsucEbN223M+Lzi3T81GvIvbzCT/AOqNxs8xGQlr5gA1uh2QVEGc/wC01ElLH3ktK0/EjHzoy4MxIIdENnweloSfgkk0xk3mG6o9pKkzHT+MqNA0Zr4zBscpwfeU2Uj4mmUGycpJGxeg3hTh+VZZHGPE7zMlVvfcbQw8oJixtGPpFE/XJyCM8u7NK8Y8aXbiW8WmdbluM8KvuPpaePsKnKaR7RCeaWgVADO6iMnoKJ6EVxmuAB++o3bxBcnpzkXQF9u8FJaYaAOxJcCiBy9nPIVC8Xqju8RSZsRluKSFF+PEOIodUAFuJT0JAAKhjVpz1ppSStM54XKVoo3Ga0tRbYz2PaB59x0pKin2W0hCdxvzU58aaQZbDSR2jUJnH3wFn+4mrI3YofGD0JLcslmBGWh5bLiUpDinlK06iMH2cHbOMin194K4f4d4bl3J6IiatCQ2lCpK1EqX7KSCAE7Eg+6ljVKLOi9bZFWGYviPjOyw7Y4qTNXcW5TriE7JCValKOw6DoK67Y3KlZyCSQR1rLPQgYjnAVofiRmG3uzLLzjTQSpakqIOojcnlzrUmFYAyFfCqv8AiOXNLYU3C1Y7x+VGUCUkcvEUXtBrVsrp08KNqA6K/pNKyQkGTqBLi+dHSnGCVE+dCpwBKdlc/umgK09yvgaBgR9UUI/in+X9aBOyRmiFzS4M45dfOsjC+NqbSUZSfKlm1LUDrSB3YNJyCQk0yMc4/tCW/s7pZpukAOJdiqP9yfzPwrGWB9LjYd+eldHftDQlSODXJLScrhvtSQB3Z0q+Sq5tnJcQ6mPG/iOnYkchzz7hT1Z0wnSJGTcYqWfVG23HXSQrIBUr3AfrSdtZuugIjWt1w7hKnEAADO2M1eOArKxFtpeaU0p536ytPaOEeOyseWKJxJxJOtFxENu2ukKSFJeeeU2gjIBOlKUq2JpV10gTy6q2RUbh/iiUj2hGiIVsStX/AGGKescCSH1Zl35RPVMdrP60Cr7eVIwn1Fg96IxcV/UtR/KrBwZMuEmW8xc5rklWEutkrLQ0KGMBLad8EEU0scoqyUPKjOWo2Y9GtrABlO3B/vLrobB91S0DgSwNLHZW+OtQ5ZCnT/2qyyX7fbhqkOxo/isJR83FZ+VRsnjfhyO3h69xVkfYbW48f6W0gfOue5PiOm0SMTh2FHSAhkMJHcEMj9TT2RbYEW3yZchLTrUdpby9QcdGlKST1A6VUP8AzTsUc6Yse5SD0UxEbYH9Syo/Kozir0gP8Q8NXC2wLNMYVLb7L1l2cp0pBIz7IQBuBj31lGV9Fk+cJyw3KPA4QssVIWn1eMlSgyjU6/KdBUoNp+8ErKcnZIKlHpSCOFpvEC2zf1MQ7eDlu1MPext1cUPbdV47DuArMEzrzGmNSnZMFC2WOxbS4gKS2NskBR5nAyevKkJd+uk5ZQ9f5LgPNqOotp/pQAKs4iRtHREWyx7dGQEBiIygZSG4yWUj3rqmelu+2iRwc9bYd3akTlyGFBhuWHSQlWTsgaRjzrMo1imTwFtWi5zVH7TiF4+KhUtB4C4hkOIKLVCiJz/9Q9n+0Zqax9so5KjWf2d5IQzebYD9EhxuW0O5LicK/uSa25oYNZT6JeFZFgdkzLjKbkTn20skNI0obQCVYHU7nn4CtXb3xTo58jTfDydlL8x+VGQTmgH11+Y/KvDIpWICv7H836UQ8zRZC9CEnIznagjKcUCVkYNYwqopSgknYUkAhxw59oY/WjLZS4TrJ26Z50ITh04+7+tEwpnbbAFJuDKTRzQLzp2NZGKL6Q7Uq6cP3GGjGuQwttPnjb5gVyQp31ObGkymlKDRLbyMYIIGCPPwrtm6Ml1CknqKxXjb0bM3We/MhvCHIez2qVI1tOH7xGcg+VPFjwdIzyFx9FixW4sYyZI+ygJWAPDGoCoa83tdwnw1v29cdsr7MuKCRsoaeQ8cdelXW0eid5txRmTI7Y5D1VoknzKiKRvfovt9rtcyciVPkSI7anmw4pITlPtbgDfl308EthMzTjQRiVG9TaUptOsJGrPeNj86hOJLiFsxFRnpDBClsKLClZUDhYSQk5O+unN3YQ3LK3FraivLBa0oKisqGoAAbnnTjhlbcG9W2a0+hbQlNKC09xJQR54XXVNJo83DcZ2VmLYZUw649nukpSt9RjKGfeqpSPwHxE8oabW3GB3zKfSMe4V0gzb3FDK1LV0504bs6decHl+tcLpHrrIzAonovujoBmXWJHGdxFYUsj3nAqwRPRXbdvW5tzlr/G6Ej5DPzrZUWlIPKnDNuSn7O9LsByZlsH0d8PRwMWhl1Q+08VOH5mrBBszEIaYUViMnYYZaSjPwFXtu3gZwkCj+ogAZA+sKa7FcmVVm3LUBrBIp/FtozukfCrAIg1YwKWajJG+KFmbEIEYMpTgVKtjAFEQ3gDalACKAoAzqX5j8qEnABJA780UE9ooeIry2krVqVnV4GsYTKQskkhQB2HupYJCeVF7PSE4PNW4z4Upjas2Y/9k=", "arabic1": "data:image/jpeg;base64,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", "stats": "data:image/jpeg;base64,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", "physics1": "data:image/jpeg;base64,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", "computing": "data:image/jpeg;base64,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", "math1": "data:image/jpeg;base64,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"};
const SUBJ={e1:{ic:'🔤',c:'#2563eb'},arabic1:{ic:'📜',c:'#0f8a5f'},computing:{ic:'💻',c:'#7c3aed'},math1:{ic:'➗',c:'#d97706'},physics1:{ic:'⚛️',c:'#0891b2'},stats:{ic:'📊',c:'#db2777'}};
function renderTiles(pub){
 const box=$('tiles');if(!box)return;box.replaceChildren();
 SUBJECTS.forEach(s=>{
  if(state.sec&&s.sec!==state.sec)return;
  const n=pub.filter(m=>m.subject===s.id).length,x=SUBJ[s.id]||{ic:'📘',c:'#4a5d23'};
  box.append(el('button',{type:'button',class:'tile','aria-current':String(state.view==='subject'&&s.id===state.subject),style:'--ac:'+x.c,onclick:()=>{go('subject',s.id);const l=$('list');if(l)l.scrollIntoView({behavior:'smooth',block:'start'})}},el('span',{class:'ti'},SUBJIMG[s.id]?el('img',{src:SUBJIMG[s.id],alt:'',width:'96',height:'96'}):x.ic),el('span',{class:'tn'},s.name),el('span',{class:'tc'},n+' محتوى')));
 });
}
state.bk='community';state.grp=null;state.bs='';
const BKINDS=[{id:'community',name:'💬 المجتمع'},{id:'groups',name:'▣ المجموعات'},{id:'post',name:'📰 منشورات الدكاترة'},{id:'news',name:'📢 الأخبار'},{id:'schedule',name:'🗓️ الجداول'}];
function fmtD(t){try{return new Date(t).toLocaleDateString('ar',{day:'numeric',month:'short'})}catch{return ''}}
async function renderBoardBase(){
 chipRow($('bKinds'),BKINDS,state.bk,id=>{state.bk=id;renderBoard()});
 const sel=$('bSub');if(!sel.options.length){sel.append(el('option',{value:''},'كل المواد'),...SUBJECTS.map(s=>el('option',{value:s.id},s.name)));sel.onchange=()=>{state.bs=sel.value;renderBoard()}}
 const box=$('bList');box.replaceChildren(el('div',{class:'card sk'}));
 try{
  const rs=await api('/api/board?kind='+state.bk+(state.bs?'&subject='+state.bs:''));
  box.replaceChildren();
  if(!rs.length){box.append(el('p',{class:'soon'},state.bk==='post'?'لا توجد منشورات بعد.':state.bk==='news'?'لا توجد أخبار بعد. تظهر هنا تلقائياً عند إضافة محتوى أو موعد جديد.':'لا توجد جداول بعد.'));return}
  rs.forEach(p=>box.append(boardCard(p)));
 }catch(e){box.replaceChildren(el('p',{class:'err'},e.message))}
}
/* ===== التنزيل داخل التطبيق (للمحتوى المستضاف أو المصرّح به) ===== */
const OFFK='zy_offidx';
function offIdx(){try{return JSON.parse(localStorage.getItem(OFFK)||'[]')}catch{return[]}}
function offSet(a){try{localStorage.setItem(OFFK,JSON.stringify(a))}catch{}}
const offAbs=u=>{try{return new URL(u,location.href).href}catch{return u}};
async function offSave(m,u,onp){
 u=offAbs(u);const r=await fetch(u,{mode:'cors'});if(!r.ok)throw new Error('تعذّر التنزيل');
 const len=+r.headers.get('content-length')||0,rd=r.body&&r.body.getReader?r.body.getReader():null,ch=[];let got=0;
 if(rd){for(;;){const{done,value}=await rd.read();if(done)break;ch.push(value);got+=value.length;onp&&onp(len?Math.round(got*100/len):-1)}}else{ch.push(new Uint8Array(await r.arrayBuffer()));got=ch[0].length}
 const type=r.headers.get('content-type')||'application/octet-stream',blob=new Blob(ch,{type});
 const c=await caches.open('zy-off');await c.put(u,new Response(blob,{headers:{'Content-Type':type,'Content-Length':String(got)}}));
 const a=offIdx().filter(x=>x.url!==u);a.unshift({url:u,title:m.title||'ملف',size:got,type,at:Date.now()});offSet(a);
 try{navigator.storage&&navigator.storage.persist&&navigator.storage.persist()}catch{}
}
async function offPlay(it){
 try{const c=await caches.open('zy-off'),r=await c.match(it.url);if(!r){toast('النسخة غير موجودة');return}const b=await r.blob(),src=URL.createObjectURL(b),t=it.type||b.type||'';
  const med=/^audio\//.test(t)?el('audio',{src,controls:'',autoplay:'',style:'width:100%'}):/^video\//.test(t)?el('video',{src,controls:'',autoplay:'',playsinline:'',style:'width:100%;max-height:70vh;background:#000'}):null;
  if(med)xOv(it.title,el('div',{class:'xbody'},med),()=>URL.revokeObjectURL(src));
  else{const a=el('a',{href:src,download:it.title,target:'_blank'});document.body.append(a);a.click();a.remove()}}catch(e){toast('تعذّر التشغيل')}
}
async function offDel(url){try{await(await caches.open('zy-off')).delete(url)}catch{}offSet(offIdx().filter(x=>x.url!==url))}
const mb=n=>(n/1048576).toFixed(1)+' م.ب';
function xDownloads(){
 const body=el('div',{class:'xbody'}),draw=()=>{const a=offIdx();body.replaceChildren(el('p',{class:'hint'},a.length?'المحفوظ في جهازك: '+a.length+' ملف · '+mb(a.reduce((s,x)=>s+x.size,0))+' · يعمل بدون إنترنت':'لا توجد تنزيلات بعد. من قائمة ⋮ في أي مادة اختر «حفظ داخل التطبيق».'),...a.map(x=>el('div',{class:'xn'},el('span',{style:'flex:1'},x.title,el('small',{class:'hint'},' · '+mb(x.size))),el('button',{class:'btn sm',type:'button',onclick:()=>offPlay(x)},'▶ تشغيل'),el('button',{class:'ic',type:'button','aria-label':'حذف',onclick:async()=>{await offDel(x.url);draw()}},'🗑'))))};
 draw();xOv('تنزيلاتي (بدون إنترنت)',body);
}
function matMenu(m,k,u,emb){
 const own=u&&(u.startsWith('/f/')||u.startsWith(location.origin+'/f/')),src=u&&/^https?:/.test(u)?u:'';
 const sh=el('div',{class:'xsheet',onclick:e=>{if(e.target===sh)sh.remove()}}),L=[];
 const A=(t,f)=>L.push(el('button',{type:'button',class:'xsi',onclick:()=>{sh.remove();f()}},t));
 A('🔗 نسخ الرابط',()=>copyLink(m));
 if(navigator.share)A('📤 مشاركة',()=>navigator.share({title:m.title||'',url:src||location.href}).catch(()=>{}));
 {const tg=own?u:m.dl?m.dl:'',ab=tg&&offAbs(tg),sv=ab&&offIdx().find(x=>x.url===ab);
  if(tg&&!sv)A('📥 حفظ داخل التطبيق (بدون إنترنت)',async()=>{const t=el('div',{class:'xtoast'},'جارٍ الحفظ 0%');document.body.append(t);try{await offSave(m,tg,p=>{t.textContent=p<0?'جارٍ الحفظ...':'جارٍ الحفظ '+p+'%'});toast('حُفظ. تجده في «تنزيلاتي» ويعمل بدون إنترنت.')}catch(e){toast('المصدر لا يسمح بالحفظ داخل التطبيق. استخدم «تنزيل» لحفظه كملف.')}t.remove()});
  if(sv){A('▶ تشغيل بدون إنترنت',()=>offPlay(sv));A('🗑 حذف النسخة المحفوظة',async()=>{await offDel(ab);toast('حُذفت النسخة')})}}
 if(m.dl)A('⬇ تنزيل (مصرّح به من صاحب المحتوى)',()=>{const a=el('a',{href:m.dl,download:m.title||'ملف',target:'_blank',rel:'noopener'});document.body.append(a);a.click();a.remove()});
 else if(own)A('⬇ تنزيل الملف',()=>{const a=el('a',{href:u,download:m.title||'ملف'});document.body.append(a);a.click();a.remove()});
 else if(src)A('⬇ تنزيل (عبر تطبيق المصدر)',()=>{toast('يُفتح المصدر لتنزيله بميزة التنزيل الرسمية فيه');window.open(src,'_blank','noopener')});
 if(src&&!own)A('↗ فتح في المصدر',()=>window.open(src,'_blank','noopener'));
 A('✅ '+(state.done.has(k)?'إلغاء الإنجاز':'تمييز كمنجز'),()=>{toggle(state.done,'zy_done',k);syncXp();render()});
 A((state.favs.has(k)?'💔 إزالة من المحفوظ':'⭐ حفظ في المحفوظ'),()=>{toggle(state.favs,'zy_fav',k);render()});
 sh.append(el('div',{class:'xsc'},el('b',{},m.title||'مادة'),...L,el('button',{type:'button',class:'xsi',onclick:()=>sh.remove()},'إغلاق')));document.body.append(sh);
}
function ago(t){try{const s=(Date.now()-new Date(t).getTime())/1e3;if(s<60)return 'الآن';if(s<3600)return 'منذ '+Math.floor(s/60)+' دقيقة';if(s<86400)return 'منذ '+Math.floor(s/3600)+' ساعة';if(s<604800)return 'منذ '+Math.floor(s/86400)+' يوم';return fmtD(t)}catch{return ''}}
/* ===== القصص ===== */
const SBG=['linear-gradient(135deg,#4f46e5,#7c3aed)','linear-gradient(135deg,#0f766e,#14b8a6)','linear-gradient(135deg,#b45309,#e6c36a)','linear-gradient(135deg,#1e3a8a,#3b82f6)','linear-gradient(135deg,#065f46,#10b981)','linear-gradient(135deg,#7f1d1d,#e11d48)','linear-gradient(135deg,#111827,#374151)','linear-gradient(135deg,#9a3412,#fb923c)'];
function storiesStrip(){
 const box=el('div',{class:'stbar'});
 const load=async()=>{let L=[];try{L=await api('/api/stories?cid='+getCid())}catch{}
  const by=new Map();L.forEach(s=>{if(!by.has(s.author))by.set(s.author,[]);by.get(s.author).push(s)});
  box.replaceChildren(el('button',{class:'stc add',type:'button',onclick:()=>storyNew(load)},el('span',{class:'stav'},'+'),el('small',{},'قصتك')),...[...by].map(([a,ss])=>{const un=ss.some(s=>!s.seen);return el('button',{class:'stc'+(un?' un':''),type:'button',onclick:()=>storyView(ss,0,load)},el('span',{class:'stav',style:'background:hsl('+hue(a)+' 55% 45%)'},a.trim().charAt(0)),el('small',{},a.slice(0,10),vb(a)))}))};
 load();return box;
}
function storyNew(done){
 let bg=0,img='';const ta=el('textarea',{rows:'5',maxlength:'280',placeholder:'اكتب فائدة أو دعاء أو خاطرة نافعة (٢٨٠ حرفاً)'}),prev=el('div',{class:'stpv',style:'background:'+SBG[0]}),fi=el('input',{type:'file',accept:'image/jpeg,image/png,image/webp',hidden:''}),ib=el('button',{class:'btn sm sec',type:'button',onclick:()=>fi.click()},'+ صورة (حتى 2 ميغابايت)'),nm=!isStaffU()&&!myName()?el('input',{placeholder:'اسمك',maxlength:'30'}):null;
 const draw=()=>{prev.style.background=img?'#000 url('+img+') center/cover':SBG[bg];prev.textContent=ta.value||'معاينة القصة'};ta.oninput=draw;draw();
 fi.onchange=async()=>{const f=fi.files[0];if(!f)return;if(f.size>2097152){toast('الصورة أكبر من 2 ميغابايت.');return}ib.textContent='جارٍ الرفع...';try{const ext=f.type==='image/png'?'png':f.type==='image/webp'?'webp':'jpg',q=await fetch('/api/chat-upload?story=1&cid='+encodeURIComponent(getCid())+'&ext='+ext,{method:'POST',headers:{'Content-Type':'application/octet-stream'},body:f}),d=await q.json();if(!q.ok)throw new Error(d.error||'فشل الرفع');img=d.url;ib.textContent='تم رفع الصورة ✔';draw()}catch(e){toast(e.message);ib.textContent='+ صورة (حتى 2 ميغابايت)'}};
 const pub=el('button',{class:'btn',type:'button',onclick:async()=>{try{const r=await api('/api/stories',{method:'POST',body:JSON.stringify({body:ta.value,bg,img,cid:getCid(),name:nm?nm.value:myName()})});ov.remove();toast(r.status==='ok'?'نُشرت قصتك لمدة 24 ساعة':'وصلت قصتك وتظهر بعد مراجعة المشرف');done&&done()}catch(e){toast(e.message)}}},'نشر');
 const ov=xOv('قصة جديدة',el('div',{class:'xbody'},prev,nm,ta,el('div',{class:'row'},...SBG.map((g,i)=>el('button',{class:'xsw',type:'button','aria-label':'خلفية',style:'background:'+g,onclick:()=>{bg=i;img='';draw()}}))),ib,fi,pub));
}
function storyView(ss,i0,done){
 let i=i0,tm=null;const ov=el('div',{class:'stv'}),bars=el('div',{class:'stbars'}),main=el('div',{class:'stmain'}),foot=el('div',{class:'stft'});
 const end=()=>{clearTimeout(tm);ov.remove();done&&done()};
 const show=()=>{clearTimeout(tm);if(i<0)i=0;if(i>=ss.length)return end();const s=ss[i];
  bars.replaceChildren(...ss.map((_,k)=>el('i',{class:k<i?'d':k===i?'a':''})));
  main.style.background=s.img?'#000 url('+s.img+') center/contain no-repeat':SBG[s.bg]||SBG[0];main.textContent=s.body;
  foot.replaceChildren(el('span',{},s.author,vb(s.author),' · ',ago(s.at)),s.views!=null?el('span',{},' · '+s.views+' مشاهدة'):null,s.status==='pending'?el('span',{class:'tag gold'},'بانتظار المراجعة'):null,s.manage&&s.status==='pending'?el('button',{class:'ic',type:'button',onclick:async e=>{e.stopPropagation();await api('/api/stories/'+s.id,{method:'PATCH',body:'{}'});s.status='ok';show()}},'✓ موافقة'):null,(s.manage||s.mine)?el('button',{class:'ic',type:'button',onclick:async e=>{e.stopPropagation();if(!confirm('حذف القصة؟'))return;await api('/api/stories/'+s.id,{method:'DELETE',body:JSON.stringify({cid:getCid()})});ss.splice(i,1);show()}},'🗑'):null);
  api('/api/stories/'+s.id+'/view',{method:'POST',body:JSON.stringify({cid:getCid()})}).catch(()=>{});s.seen=true;
  tm=setTimeout(()=>{i++;show()},6000)};
 main.onclick=e=>{const r=main.getBoundingClientRect();(e.clientX<r.left+r.width/2)?(i++,show()):(i--,show())};
 ov.append(bars,el('button',{class:'ic stx',type:'button','aria-label':'إغلاق',onclick:end},'✕'),main,foot);document.body.append(ov);show();
}
function xSearch(){
 const inp=el('input',{type:'search',placeholder:'ابحث في كل المواد والدروس...',autofocus:'','aria-label':'بحث'}),res=el('div',{class:'xnl'});
 const run=()=>{const q=inp.value.trim().toLowerCase();if(q.length<2){res.replaceChildren(el('p',{class:'hint'},'اكتب حرفين على الأقل.'));return}const r=(state.items||[]).filter(m=>m.published!==false&&((m.title||'')+' '+(m.description||'')).toLowerCase().includes(q)).slice(0,40);res.replaceChildren(...(r.length?r.map(m=>el('button',{class:'xn',type:'button',style:'text-align:start;width:100%',onclick:()=>{ov.remove();try{openViewer(m)}catch(e){toast('تعذّر الفتح')}}},el('span',{},m.title||'مادة'),el('small',{class:'hint'},subName(m.subject)))):[el('p',{class:'soon'},'لا نتائج.')]))};
 inp.oninput=run;const ov=xOv('بحث شامل',el('div',{class:'xbody'},inp,res));setTimeout(()=>inp.focus(),80);
}
function boardCard(p){
 const u=safeUrl(p.url||''),x=SUBJ[p.subject]||{ic:p.kind==='community'?'✦‍🎓':'📌',c:p.kind==='community'?'#6d5dfc':'#4a5d23'},cm=el('div',{class:'cms',hidden:''});
 const c=el('article',{class:'card bcard'+(p.pinned?' pin':''),style:'--ac:'+x.c},
  (p.kind==='post'||p.kind==='community')&&p.author?el('div',{class:'sochead'},el('span',{class:'soav',style:'background:hsl('+hue(p.author)+' 55% 45%)'},p.author.trim().charAt(0)),el('div',{class:'sonm'},el('b',{},p.author,vb(p.author)),el('small',{},ago(p.created_at)+(p.subject?' · '+subName(p.subject):'')))):null,
  el('div',{class:'ctop'+((p.kind==='post'||p.kind==='community')&&p.author?' soc':'')},el('div',{class:'cic'},p.icon||x.ic),el('div',{},el('h3',{},p.title),el('div',{class:'tags'},p.kind==='community'?null:(p.subject?el('span',{class:'tag'},subName(p.subject)):el('span',{class:'tag'},'عام')),p.author?el('span',{class:'tag gray'},p.author,vb(p.author)):null,el('span',{class:'tag gray'},fmtD(p.created_at)),p.pinned?el('span',{class:'tag gold'},'مثبّت'):null,p.scheduled?el('span',{class:'tag gold'},'مجدول'):null))),
  p.body?el('p',{class:'bbody'},p.body):null,
  el('div',{class:'row'},
   u&&/\.(mp4|webm)(\?|#|$)/i.test(u)?el('video',{class:'pvid',src:u,controls:'',playsinline:'',preload:'metadata'}):null,
   u?el('a',{class:'btn',href:u,target:'_blank',rel:'noopener noreferrer'},p.kind==='schedule'?'فتح الجدول':(/\.(mp4|webm)(\?|#|$)/i.test(u)?'فتح الفيديو':'فتح المرفق')):null,
   (p.kind==='post'||p.kind==='community')?reactBar(p):null,
   (p.kind==='post'||p.kind==='community')?el('button',{class:'ic',type:'button',onclick:()=>{cm.hidden=!cm.hidden;if(!cm.hidden)loadCms(p,cm)}},'💬 تعليقات ('+p.comments+')'):null,
   (p.kind==='post'||p.kind==='community')?el('button',{class:'ic',type:'button',onclick:async()=>{const t=prompt('اكتب ملاحظتك (تصل للمشرف أو الدكتور فقط ولا يراها غيرهم):');if(!t)return;try{await api('/api/board/'+p.id+'/notes',{method:'POST',body:JSON.stringify({body:t,name:myName()})});toast('وصلت ملاحظتك ✓')}catch(e){toast(e.message)}}},'📩 ملاحظة'):null,
   (p.manage||(p.mine&&p.kind==='community'))?el('button',{class:'ic',type:'button',onclick:async()=>{if(!confirm('حذف هذا العنصر؟'))return;try{p.kind==='community'?await api('/api/community/'+p.id,{method:'DELETE',body:JSON.stringify({cid:getCid()})}):await api('/api/board/'+p.id,{method:'DELETE'});toast('تم الحذف');renderBoard()}catch(e){toast(e.message)}}},'حذف'):null),
  cm);
 return c;
}
async function loadCms(p,box){
 box.replaceChildren(el('p',{class:'soon'},'جارٍ التحميل...'));
 let rs=[];try{rs=await api('/api/board/'+p.id+'/comments?cid='+getCid())}catch(e){box.replaceChildren(el('p',{class:'err'},e.message));return}
 box.replaceChildren();
 const draw=(c,lvl)=>{
  box.append(el('div',{class:'rp'+(c.doctor?' dr':''),style:'margin-inline-start:'+(lvl*16)+'px'},el('b',{},c.name+(c.doctor?' (هيئة التدريس)':''),vb(c.name)),': ',c.body,' ',
   el('button',{class:'ic',type:'button',onclick:()=>{const t=prompt('اكتب ردّك:');if(t)postCm(p,box,t,c.id)}},'رد'),
   c.manage?el('button',{class:'ic',type:'button',onclick:async()=>{try{await api('/api/board-comments/'+c.id,{method:'DELETE'});loadCms(p,box)}catch(e){toast(e.message)}}},'حذف'):null));
  rs.filter(r=>r.parent===c.id).forEach(r=>draw(r,Math.min(lvl+1,3)));
 };
 rs.filter(r=>!r.parent).forEach(r=>draw(r,0));
 const inp=el('input',{placeholder:'اكتب تعليقاً (بدون روابط)',maxlength:'500','aria-label':'تعليق'});
 const nm=el('input',{placeholder:'اسمك (اختياري)',maxlength:'40',value:store.get('zy_name',''),'aria-label':'الاسم'});
 box.append(el('div',{class:'cmf'},nm,inp,el('button',{class:'btn sm',type:'button',onclick:()=>{store.set('zy_name',nm.value);postCm(p,box,inp.value,null,nm.value)}},'إرسال')));
}
async function postCm(p,box,body,parent,name){
 try{await api('/api/board/'+p.id+'/comments',{method:'POST',body:JSON.stringify({body,parent,name:name||store.get('zy_name',''),cid:getCid()})});loadCms(p,box)}catch(e){toast(e.message)}
}

function myName(){return store.get('zy_name','')}
function updName(){const b=$('nameBtn');if(b)b.textContent='🔖 '+(myName()||'سجّل اسمك')}
function askName(force){let n=myName();if(n&&!force)return n;n=(prompt('اكتب اسمك (يظهر مع منشوراتك، ولا حاجة لكلمة مرور):',n)||'').trim().slice(0,30);if(n.length>=2){store.set('zy_name',n);updName();return n}return ''}
$('nameBtn').addEventListener('click',()=>askName(true));updName();
const isStaffU=()=>!!state.user&&(state.user.role==='admin'||state.user.role==='doctor');
const PRIV={public:'عامة',private:'خاصة',invite:'بدعوة فقط',password:'🔒 بكلمة سر'};
/* ---- باركود ---- */
let qrCur={url:'',title:''};
function shareQR(url,title){
 qrCur={url,title};$('qrTitle').textContent='باركود: '+(title||'');$('qrUrl').textContent=url;
 if(!QR.draw($('qrCv'),url,260)){toast('الرابط طويل جداً للباركود');return}
 $('qrDlg').showModal();
}
/* ---- تفاعلات ---- */
const REACTS=['✓','❤️','🤍','⭐','🔥','💡'];
function reactBar(p,compact){
 const box=el('div',{class:'reacts'});let more=false;
 const draw=()=>{
  box.replaceChildren();
  const main=compact?['✓','❤️']:['✓','❤️','🤍'];
  REACTS.filter(e=>main.includes(e)||(p.reacts[e]||0)>0||p.my===e||more).forEach(e=>box.append(el('button',{type:'button',class:'rx','aria-pressed':String(p.my===e),onclick:async()=>{
   try{const r=await api('/api/react',{method:'POST',body:JSON.stringify({id:p.id,emoji:e,cid:getCid()})});p.reacts=r.reacts;p.my=r.mine;draw()}catch(er){toast(er.message)}}},e+((p.reacts[e]||0)?' '+p.reacts[e]:''))));
  if(!more)box.append(el('button',{type:'button',class:'rx plus','aria-label':'المزيد',onclick:()=>{more=true;draw()}},'＋'));
 };
 draw();return box;
}
/* ---- اللوحة ---- */
function renderBoard(){
 chipRow($('bKinds'),BKINDS,state.bk,id=>{state.bk=id;state.grp=null;stopChat();renderBoard()});
 $('bSub').hidden=state.bk==='community'||state.bk==='groups';
 stopChat();
 if(state.bk==='community')return renderCommunity();
 if(state.bk==='groups')return renderGroups();
 return renderBoardBase();
}
async function renderCommunity(){
 const box=$('bList');box.replaceChildren();
 const nm=el('input',{placeholder:'اسمك',maxlength:'30',value:myName(),'aria-label':'اسمك'}),tx=el('textarea',{rows:'3',maxlength:'1000',placeholder:'اكتب شيئاً للجميع... (بدون روابط)','aria-label':'منشور'});
 box.append(el('form',{class:'card composer',onsubmit:async e=>{e.preventDefault();const n=nm.value.trim();if(n.length<2){toast('اكتب اسمك أولاً');return}store.set('zy_name',n);updName();try{await api('/api/community',{method:'POST',body:JSON.stringify({name:n,body:tx.value,cid:getCid()})});toast('تم النشر');renderCommunity()}catch(er){toast(er.message)}}},nm,tx,el('button',{class:'btn',type:'submit'},'نشر')));
 const list=el('div',{},el('div',{class:'card sk'}));box.append(list);
 try{const rs=await api('/api/board?kind=community&cid='+getCid());list.replaceChildren();if(!rs.length)list.append(el('p',{class:'soon'},'لا توجد منشورات بعد، كن أول من يكتب!'));rs.forEach(p=>list.append(boardCard(p)))}
 catch(e){list.replaceChildren(el('p',{class:'err'},e.message))}
}
/* ---- المجموعات ---- */
function grpLink(g){return location.origin+'/#g='+g.id+((g.privacy==='invite'&&g.code)?'&c='+g.code:'')}
async function joinGroup(g,code){
 const n=askName(false);if(!n)return false;
 let pw='';if(g.privacy==='password'){pw=prompt('أدخل كلمة سر المجموعة «'+g.name+'»:')||'';if(!pw)return false}
 const r=await api('/api/groups/'+g.id+'/join',{method:'POST',body:JSON.stringify({cid:getCid(),name:n,code:code||'',password:pw})});
 toast(r.status==='pending'?'أُرسل طلبك، بانتظار قبول المشرف':'تم الانضمام ✓');return true;
}
async function renderGroups(){
 const box=$('bList');box.replaceChildren(el('div',{class:'card sk'}));
 const dg=state.deepG;
 let gs=[];try{gs=await api('/api/groups?cid='+getCid()+(dg&&dg.code?'&code='+dg.code:'')+(dg?'&show='+dg.id:''))}catch(e){box.replaceChildren(el('p',{class:'err'},e.message));return}
 box.replaceChildren();
 if(dg){state.deepG=null;const g=gs.find(x=>x.id===dg.id);if(g){history.replaceState(null,'','#board');
  if(!g.my&&!isStaffU()){try{if(await joinGroup(g,dg.code))return renderGroups()}catch(er){toast(er.message)}}
  else return openGroup(g)}else toast('المجموعة غير موجودة أو تحتاج رمز دعوة.')}
 if(isStaffU()){
  const gn=el('input',{placeholder:'اسم المجموعة',maxlength:'60','aria-label':'اسم المجموعة'}),gd=el('input',{placeholder:'وصف قصير (اختياري)',maxlength:'300','aria-label':'وصف'}),gi=el('select',{'aria-label':'أيقونة'},...['▣','🎓','📚','🧪','💻','📐','⚛️','📜','🔤','📊'].map(x=>el('option',{},x))),gp=el('select',{'aria-label':'الخصوصية'},el('option',{value:'public'},'عامة (يدخل من يشاء)'),el('option',{value:'private'},'خاصة (تحتاج قبولك)'),el('option',{value:'invite'},'بدعوة فقط (مخفية، برابط أو باركود)'),el('option',{value:'password'},'🔒 بكلمة سر (يدخل من يعرفها)')),gpw0=el('input',{placeholder:'كلمة سر المجموعة (للنوع بكلمة سر)',maxlength:'40',autocomplete:'off','aria-label':'كلمة السر'}),ga=el('input',{type:'checkbox'});
  box.append(el('form',{class:'card composer',onsubmit:async e=>{e.preventDefault();try{await api('/api/groups',{method:'POST',body:JSON.stringify({name:gn.value,descr:gd.value,icon:gi.value,privacy:gp.value,password:gpw0.value,announce:ga.checked})});toast('تم إنشاء المجموعة');renderGroups()}catch(er){toast(er.message)}}},el('b',{},'إنشاء مجموعة جديدة'),gn,gd,gi,gp,gpw0,el('label',{class:'chk'},ga,' للإعلانات فقط (النشر لك أنت والدكاترة)'),el('button',{class:'btn',type:'submit'},'إنشاء')));
 }
 if(!gs.length)box.append(el('p',{class:'soon'},'لا توجد مجموعات بعد.'));
 gs.forEach(g=>{
  const st=g.my;
  box.append(el('article',{class:'card bcard',style:'--ac:#6d5dfc'},
   el('div',{class:'ctop'},el('div',{class:'cic'},g.icon),el('div',{},el('h3',{},g.name),el('div',{class:'tags'},el('span',{class:'tag'},PRIV[g.privacy]),el('span',{class:'tag gray'},g.members+' عضو'),g.announce?el('span',{class:'tag gold'},'إعلانات'):null,st==='pending'?el('span',{class:'tag gold'},'بانتظار القبول'):null))),
   g.descr?el('p',{},g.descr):null,
   el('div',{class:'row'},
    (st==='ok'||isStaffU()||g.privacy==='public')?el('button',{class:'btn',type:'button',onclick:()=>openGroup(g)},'فتح'):null,
    !st?el('button',{class:'ic',type:'button',onclick:async()=>{try{if(await joinGroup(g,''))renderGroups()}catch(er){toast(er.message)}}},g.privacy==='password'?'🔒 دخول بكلمة السر':g.privacy==='private'?'طلب انضمام':'انضمام'):null,
    st?el('button',{class:'ic',type:'button',onclick:async()=>{try{await api('/api/groups/'+g.id+'/leave',{method:'POST',body:JSON.stringify({cid:getCid()})});renderGroups()}catch(er){toast(er.message)}}},'مغادرة'):null,
    el('button',{class:'ic',type:'button',onclick:()=>shareQR(grpLink(g),g.name)},'📱 باركود'),
    g.admin?el('button',{class:'ic',type:'button',onclick:()=>editGroup(g)},'⚙️ إعدادات'):null)));
 });
}
function editGroup(g){
 const d=el('dialog',{class:'small'}),nm=el('input',{value:g.name,maxlength:'60'}),ds=el('input',{value:g.descr,maxlength:'300'}),pv=el('select',{},...Object.entries(PRIV).map(([k,v])=>el('option',{value:k,selected:k===g.privacy?'':null},v))),an=el('input',{type:'checkbox'}),gpw=el('input',{type:'text',placeholder:'كلمة سر جديدة (للمجموعات بكلمة سر)',maxlength:'40',autocomplete:'off'});an.checked=g.announce;
 d.append(el('div',{class:'dh'},el('h3',{},'إعدادات المجموعة'),el('button',{class:'btn sec sm',type:'button',onclick:()=>{d.close();d.remove()}},'إغلاق')),
  el('div',{class:'db'},el('div',{class:'form'},el('div',{class:'full'},el('label',{},'الاسم'),nm),el('div',{class:'full'},el('label',{},'الوصف'),ds),el('div',{class:'full'},el('label',{},'الخصوصية'),pv),el('div',{class:'full'},el('label',{},'كلمة سر المجموعة'),gpw),el('label',{class:'chk full'},an,' للإعلانات فقط'),
   el('div',{class:'full row'},
    el('button',{class:'btn',type:'button',onclick:async()=>{try{await api('/api/groups/'+g.id,{method:'PATCH',body:JSON.stringify({name:nm.value,descr:ds.value,privacy:pv.value,password:gpw.value,announce:an.checked})});toast('تم الحفظ');d.close();d.remove();renderGroups()}catch(e){toast(e.message)}}},'حفظ'),
    el('button',{class:'btn sec',type:'button',onclick:async()=>{try{await api('/api/groups/'+g.id,{method:'PATCH',body:JSON.stringify({newCode:true})});toast('تم تجديد رمز الدعوة، الرابط القديم لم يعد يعمل');d.close();d.remove();renderGroups()}catch(e){toast(e.message)}}},'تجديد رمز الدعوة'),
    el('button',{class:'btn danger',type:'button',onclick:async()=>{if(!confirm('حذف المجموعة وكل رسائلها؟'))return;try{await api('/api/groups/'+g.id,{method:'DELETE'});d.close();d.remove();renderGroups()}catch(e){toast(e.message)}}},'حذف المجموعة')))));
 document.body.append(d);d.showModal();
}
async function showMembers(g){
 const d=el('dialog',{class:'small'}),list=el('div',{class:'mlist'});
 d.append(el('div',{class:'dh'},el('h3',{},'الأعضاء'),el('button',{class:'btn sec sm',type:'button',onclick:()=>{d.close();d.remove()}},'إغلاق')),el('div',{class:'db'},list));
 document.body.append(d);d.showModal();
 const draw=async()=>{try{const ns=await api('/api/groups/'+g.id+'/members');list.replaceChildren(...(ns.length?ns.map(n=>el('div',{class:'mrow'},el('span',{},n.name),n.status==='pending'?el('span',{class:'tag gold'},'طلب انضمام'):null,n.mid&&isStaffU()?el('span',{class:'acts'},n.status==='pending'?el('button',{class:'btn sm',type:'button',onclick:async()=>{await api('/api/groups/'+g.id+'/members/'+n.mid,{method:'POST',body:JSON.stringify({action:'approve'})});draw()}},'قبول'):null,el('button',{class:'btn danger sm',type:'button',onclick:async()=>{await api('/api/groups/'+g.id+'/members/'+n.mid,{method:'POST',body:JSON.stringify({action:'remove'})});draw()}},n.status==='pending'?'رفض':'إزالة')):null)):[el('p',{class:'soon'},'لا أعضاء بعد')]))}catch(e){list.textContent=e.message}};
 draw();
}
/* ---- دردشة المجموعة (مثل واتساب) ---- */
let chatTimer=null;
function stopChat(){if(chatTimer){clearInterval(chatTimer);chatTimer=null}const b=$('bList');if(b&&b.classList.contains('chat-full')){b.classList.remove('chat-full');document.body.style.overflow=''}}
const hue=n=>{let h=0;for(const c of n)h=(h*31+c.charCodeAt(0))%360;return h};
async function openGroup(g){
 state.grp=g;state.bk='groups';
 const box=$('bList');box.replaceChildren();stopChat();box.classList.add('chat-full');document.body.style.overflow='hidden';
 const staff=isStaffU(),canRead=staff||g.privacy==='public'||g.my==='ok';
 box.append(el('div',{class:'chat-h'},
  el('button',{class:'ic',type:'button','aria-label':'رجوع',onclick:()=>{state.grp=null;stopChat();renderGroups()}},'→'),
  el('div',{class:'cic sm'},g.icon),el('div',{class:'grow'},el('b',{},g.name),el('div',{class:'hint'},g.members+' عضو · '+PRIV[g.privacy]+(g.announce?' · إعلانات فقط':''))),
  el('button',{class:'ic',type:'button',onclick:()=>shareQR(grpLink(g),g.name),'aria-label':'باركود'},'📱'),
  el('button',{class:'ic',type:'button',onclick:()=>showMembers(g),'aria-label':'الأعضاء'},'▣')));
 if(!canRead){box.append(el('p',{class:'soon'},g.my==='pending'?'طلبك بانتظار قبول المشرف.':'هذه مجموعة خاصة. أرسل طلب انضمام.'));return}
 const pin=el('div',{class:'chat-pin',hidden:''}),feed=el('div',{class:'chat'});
 let replyTo=null;const rbar=el('div',{class:'reply-bar',hidden:''});
 const inp=el('textarea',{rows:'1',maxlength:'1000',placeholder:'اكتب رسالة...','aria-label':'رسالة'});
 const sendBtn=el('button',{class:'btn',type:'button','aria-label':'إرسال'},'➤');
 let pend=null;const pv=el('div',{class:'att-prev',hidden:''});const fin=el('input',{type:'file',accept:'image/*,video/mp4,video/webm,application/pdf',hidden:''});
 const attBtn=el('button',{class:'ic att',type:'button','aria-label':'إرفاق ملف',onclick:()=>fin.click()},'📎');
 let rec=null,rtm=null,rsec=0,rch=[];const micBtn=el('button',{class:'ic att mic',type:'button','aria-label':'تسجيل صوتي'},'🎤');
 const micStop=async(send)=>{if(!rec)return;const r=rec;rec=null;clearInterval(rtm);micBtn.classList.remove('rec');micBtn.textContent='🎤';r.onstop=async()=>{r.stream.getTracks().forEach(t=>t.stop());if(!send||rsec<1)return;const mt=r.mimeType||'audio/webm',ext=/mp4|aac/.test(mt)?'mp4':/ogg/.test(mt)?'ogg':'webm';try{micBtn.disabled=true;const bl=new Blob(rch,{type:mt});if(bl.size>8*1048576)throw new Error('التسجيل طويل جداً.');const n=isStaffU()?(myName()||'المشرف'):askName(false);if(!n)return;const up=await fetch('/api/chat-upload?group='+g.id+'&cid='+encodeURIComponent(getCid())+'&ext='+ext,{method:'POST',headers:{'Content-Type':'application/octet-stream'},body:bl}),d=await up.json();if(!up.ok)throw new Error(d.error||'فشل الرفع');await api('/api/community',{method:'POST',body:JSON.stringify({name:n,body:'',cid:getCid(),group:g.id,reply_to:replyTo?replyTo.id:null,img:d.url,voice:1})});setReply(null);sig='';await draw(true)}catch(e){toast(e.message)}micBtn.disabled=false};try{r.stop()}catch{}};
 micBtn.addEventListener('click',async()=>{if(rec){micStop(true);return}
  if(!navigator.mediaDevices||!window.MediaRecorder){toast('المتصفح لا يدعم التسجيل الصوتي.');return}
  try{const st=await navigator.mediaDevices.getUserMedia({audio:true});const mt=['audio/webm;codecs=opus','audio/mp4','audio/ogg'].find(t=>MediaRecorder.isTypeSupported(t))||'';rec=new MediaRecorder(st,mt?{mimeType:mt,audioBitsPerSecond:32000}:{audioBitsPerSecond:32000});rch=[];rsec=0;rec.ondataavailable=e=>e.data.size&&rch.push(e.data);rec.start(1000);micBtn.classList.add('rec');micBtn.textContent='0:00 ⏹';rtm=setInterval(()=>{rsec++;micBtn.textContent=Math.floor(rsec/60)+':'+String(rsec%60).padStart(2,'0')+' ⏹';if(rsec>=180)micStop(true)},1000)}catch{toast('اسمح للمتصفح باستخدام الميكروفون.')}});
 const setPend=u=>{pend=u;pv.hidden=!u;pv.replaceChildren(...(u?[(/\.(mp4|webm)$/.test(u)?el('video',{src:u,muted:'',playsinline:'',preload:'metadata'}):/\.pdf$/.test(u)?el('b',{},'📄 ملف PDF جاهز للإرسال'):el('img',{src:u,alt:''})),el('button',{class:'ic',type:'button',onclick:()=>setPend(null)},'✕')]:[]))};
 fin.addEventListener('change',async()=>{const f=fin.files[0];fin.value='';if(!f)return;try{attBtn.disabled=true;const isP=f.type==='application/pdf',isV=/^video\//.test(f.type);if((isV||isP)&&f.size>8*1048576)throw new Error('الملف أكبر من 8 ميغابايت. اضغطه أو قصّه، أو اطلب من المشرف نشره كرابط.');const bl=(isV||isP)?f:await shrink(f);const r=await fetch('/api/chat-upload?group='+g.id+'&cid='+encodeURIComponent(getCid())+'&ext='+(isP?'pdf':isV?(f.type==='video/webm'?'webm':'mp4'):'jpg'),{method:'POST',headers:{'Content-Type':'application/octet-stream'},body:bl});const d=await r.json();if(!r.ok)throw new Error(d.error||'فشل الرفع');setPend(d.url)}catch(e){toast(e.message)}attBtn.disabled=false});
 const canPost=staff||(g.my==='ok'&&!g.announce);
 const comp=el('div',{class:'composer-bar'},rbar,canPost?el('div',{class:'cb-row'},attBtn,micBtn,inp,sendBtn):el('p',{class:'hint'},g.announce?'هذه المجموعة للإعلانات فقط.':(g.my==='ok'?'':'انضم للمجموعة لتتمكن من الكتابة.')));
 comp.prepend(pv,fin);box.append(pin,feed,comp);
 const setReply=m=>{replyTo=m;rbar.hidden=!m;rbar.replaceChildren(...(m?[el('span',{},'↩ '+m.author+': '+m.body.slice(0,60)),el('button',{class:'ic',type:'button',onclick:()=>setReply(null)},'✕')]:[]))};
 let sig='';
 const draw=async(first)=>{
  let rs;try{rs=await api('/api/board?kind=community&group='+g.id+'&cid='+getCid())}catch(e){if(first)feed.replaceChildren(el('p',{class:'err'},e.message));return}
  const s2=JSON.stringify(rs.map(m=>[m.id,m.pinned,m.reacts,m.my]));if(s2===sig&&!first)return;sig=s2;
  const near=first||feed.scrollHeight-feed.scrollTop-feed.clientHeight<120;
  const pm=rs.find(m=>m.pinned);pin.hidden=!pm;pin.replaceChildren(...(pm?[el('b',{},'📌 '+pm.author,vb(pm.author),': '),pm.body.slice(0,90)]:[]));
  feed.replaceChildren();
  if(!rs.length)feed.append(el('p',{class:'soon'},'ابدأ المحادثة ✦'));
  rs.filter(m=>!m.pinned||true).forEach(m=>{
   const acts=el('div',{class:'macts',hidden:''},
    el('button',{class:'ic',type:'button',onclick:()=>{setReply(m);inp.focus()}},'↩ رد'),
    staff?el('button',{class:'ic',type:'button',onclick:async()=>{try{await api('/api/community/'+m.id+'/pin',{method:'POST'});sig='';draw()}catch(e){toast(e.message)}}},m.pinned?'إلغاء التثبيت':'📌 تثبيت'):null,
    (m.mine||m.manage)?el('button',{class:'ic',type:'button',onclick:async()=>{if(!confirm('حذف الرسالة؟'))return;try{await api('/api/community/'+m.id,{method:'DELETE',body:JSON.stringify({cid:getCid()})});sig='';draw()}catch(e){toast(e.message)}}},'حذف'):null);
   feed.append(el('div',{class:'msg'+(m.mine?' me':'')},
    el('div',{class:'bub',onclick:ev=>{if(ev.target.closest('button'))return;acts.hidden=!acts.hidden}},
     m.mine?null:el('div',{class:'mn',style:'color:hsl('+hue(m.author)+' 55% 40%)'},m.author,vb(m.author)),
     m.reply?el('div',{class:'quote'},el('b',{},m.reply.author,vb(m.reply.author)),' ',m.reply.body):null,
     m.url&&m.body==='🎤'&&/^\/f\/[0-9a-f]{24}\.(mp4|webm|ogg)$/.test(m.url)?el('audio',{class:'mvoice',src:m.url,controls:'',preload:'metadata'}):m.url&&m.body==='📄'&&/^\/f\/[0-9a-f]{24}\.pdf$/.test(m.url)?el('a',{class:'mfile',href:m.url,target:'_blank',rel:'noopener'},'📄 فتح ملف PDF'):m.url&&/^\/f\/[0-9a-f]{24}\.(mp4|webm)$/.test(m.url)?el('video',{class:'mimg',src:m.url,controls:'',playsinline:'',preload:'metadata'}):m.url&&/^\/f\/[0-9a-f]{24}\.(jpg|jpeg|png|webp)$/.test(m.url)?el('img',{class:'mimg',src:m.url,alt:'صورة',loading:'lazy',onclick:()=>window.open(m.url,'_blank')}):null,(m.body==='📷'||m.body==='🎬'||m.body==='🎤'||m.body==='📄')&&m.url?null:el('div',{class:'mb'},m.body),el('div',{class:'mt'},(m.pinned?'📌 ':'')+new Date(m.created_at).toLocaleTimeString('ar',{hour:'2-digit',minute:'2-digit'})),
     reactBar(m,true),acts)));
  });
  if(near)feed.scrollTop=feed.scrollHeight;
 };
 const send=async()=>{
  const t=inp.value.trim();if(!t&&!pend)return;const n=staff?(state.user.name||'المشرف'):askName(false);if(!n)return;
  sendBtn.disabled=true;
  try{await api('/api/community',{method:'POST',body:JSON.stringify({name:n,body:t,cid:getCid(),group:g.id,reply_to:replyTo?replyTo.id:null,img:pend})});inp.value='';setPend(null);setReply(null);sig='';await draw(true)}
  catch(e){toast(e.message)}
  sendBtn.disabled=false;
 };
 sendBtn.addEventListener('click',send);
 inp.addEventListener('keydown',e=>{if(e.key==='Enter'&&!e.shiftKey){e.preventDefault();send()}});
 await draw(true);
 chatTimer=setInterval(()=>{if(!document.hidden&&state.tab==='board'&&state.grp&&state.grp.id===g.id)draw(false)},8000);
}
/* ---- ضغط الصور قبل الرفع ---- */
async function shrink(f){
 const bm=await createImageBitmap(f);const k=Math.min(1,1280/Math.max(bm.width,bm.height));
 const c=document.createElement('canvas');c.width=Math.round(bm.width*k);c.height=Math.round(bm.height*k);c.getContext('2d').drawImage(bm,0,0,c.width,c.height);
 return await new Promise((ok,no)=>c.toBlob(b=>b?ok(b):no(new Error('تعذّر قراءة الصورة')),'image/jpeg',.78));
}
/* ---- نقاط ومستويات وشارات + احتفال ---- */
const LVN=['مبتدئ','مجتهد','متفوّق','نجم','بطل','أسطورة','عبقري'];
function gam(){
 const d=state.done?state.done.size:0,days=(store.get('zy_days',[])||[]).length,pm=store.get('zy_pomo',0);
 const xp=d*10+days*5+pm*15,lv=Math.floor(Math.sqrt(xp/20))+1,cur=(lv-1)**2*20,nx=lv**2*20;
 return{xp,lv,name:LVN[Math.min(lv-1,LVN.length-1)],pct:Math.round((xp-cur)/(nx-cur)*100),next:nx-xp,d,days,pm};
}
const BADGES=[['🌱','أول درس',g=>g.d>=1],['📘','10 دروس',g=>g.d>=10],['🏆','25 درساً',g=>g.d>=25],['🔥','3 أيام',g=>g.days>=3],['⚡','أسبوع',g=>g.days>=7],['⏱️','3 جلسات تركيز',g=>g.pm>=3],['🎖️','المستوى 3',g=>g.lv>=3],['👑','المستوى 5',g=>g.lv>=5]];
function confetti(){
 if(matchMedia('(prefers-reduced-motion:reduce)').matches)return;
 const c=document.createElement('canvas');c.width=innerWidth;c.height=innerHeight;c.style.cssText='position:fixed;inset:0;z-index:120;pointer-events:none';document.body.append(c);
 const x=c.getContext('2d'),cols=['#fbbf24','#4f46e5','#14b8a6','#f472b6','#60a5fa'],P=[];
 for(let i=0;i<90;i++)P.push({x:innerWidth/2,y:innerHeight*.6,vx:(Math.random()-.5)*14,vy:-Math.random()*15-4,s:4+Math.random()*6,c:cols[i%5],r:Math.random()*6,vr:Math.random()*.4-.2});
 let t=0;(function f(){x.clearRect(0,0,c.width,c.height);P.forEach(p=>{p.vy+=.45;p.x+=p.vx;p.y+=p.vy;p.r+=p.vr;x.save();x.translate(p.x,p.y);x.rotate(p.r);x.fillStyle=p.c;x.globalAlpha=Math.max(0,1-t/80);x.fillRect(-p.s/2,-p.s/3,p.s,p.s*.6);x.restore()});if(++t<80)requestAnimationFrame(f);else c.remove()})();
}
/* عدّاد متصاعد للأرقام */
function countUp(n){const to=parseInt(n.textContent,10);n._tok=(n._tok||0)+1;const tk=n._tok;if(!(to>0))return;const t0=performance.now();(function f(t){if(n._tok!==tk)return;const k=Math.min(1,(t-t0)/700),v=k<1?Math.round(to*(1-Math.pow(1-k,3))):to;n._w=String(v);n.textContent=n._w;if(k<1)requestAnimationFrame(f)})(t0)}
['stItems','stDone','stStreak'].forEach(id=>{const n=document.getElementById(id);if(n)new MutationObserver(()=>{if(n.textContent!==n._w)countUp(n)}).observe(n,{childList:true,characterData:true,subtree:true})});
/* ---- مزامنة النقاط ولوحة الشرف ---- */
let xpT=null;
function syncXp(now){
 clearTimeout(xpT);const run=async()=>{try{const nm=store.get('zy_name','');await api('/api/xp',{method:'POST',body:JSON.stringify({cid:getCid(),name:nm,done:[...state.done],days:store.get('zy_days',[]),pomo:store.get('zy_pomo',0),pub:store.get('zy_pub',1)?1:0})})}catch{}};
 now?run():xpT=setTimeout(run,3000);
}
/* ---- أدوات المذاكرة ---- */
const TIPS=['ذاكر 25 دقيقة ثم ارتح 5: هذا أفضل من ساعتين متواصلتين.','اشرح الدرس بصوت عالٍ كأنك تعلّم زميلك، فما لا تستطيع شرحه لم تفهمه بعد.','راجع الدرس في اليوم نفسه ثم بعد 3 أيام ثم بعد أسبوع.','نم جيداً قبل الامتحان؛ النوم يثبّت المعلومة.','حل أسئلة سابقة بدل إعادة القراءة فقط.','ابدأ بالأصعب وأنت نشيط.','أغلق الإشعارات وقت المذاكرة.','دوّن ما لم تفهمه واسأل عنه في قسم الأسئلة.'];
let pomo={t:null,left:1500,mode:'ركّز',run:false};
function renderTools(){
 const b=$('toolsBox');b.replaceChildren();
 const days=store.get('zy_days',[]);let st=0;const set=new Set(days);for(let d=new Date();;d.setDate(d.getDate()-1)){if(set.has(localDay(d)))st++;else if(st||localDay(d)!==localDay())break;else continue}
 const h=new Date().getHours(),gr=h<5?'🌙 سهرة موفقة':h<12?'☀️ صباح الخير':h<17?'🌤️ طاب يومك':'🌆 مساء الخير';
 b.append(el('div',{class:'card'},el('h3',{},gr+(store.get('zy_name','')?'، '+store.get('zy_name',''):'')),el('p',{},'💡 '+TIPS[new Date().getDate()%TIPS.length]),el('p',{class:'hint'},'🔥 أيام المذاكرة المتتالية: '+st)));
 const g=gam();
 b.append(el('div',{class:'card xp'},el('div',{class:'row'},el('div',{class:'lvb'},String(g.lv)),el('div',{class:'grow'},el('b',{},'المستوى '+g.lv+' · '+g.name),el('div',{class:'hint'},g.xp+' نقطة · تبقّى '+g.next+' للمستوى التالي'))),el('div',{class:'xbar'},el('i',{style:'width:'+g.pct+'%'})),el('div',{class:'bdg'},...BADGES.map(x=>el('span',{class:'b'+(x[2](g)?' on':''),title:x[1]},x[0],el('small',{},x[1]))))));
 const disp=el('div',{class:'pomo'},''),mm=el('div',{class:'hint'},'');
 const fmt=s=>String(Math.floor(s/60)).padStart(2,'0')+':'+String(s%60).padStart(2,'0');
 const draw=()=>{disp.textContent=fmt(pomo.left);mm.textContent=pomo.mode+(pomo.run?' · جارٍ':'')};
 const stop=()=>{clearInterval(pomo.t);pomo.run=false};
 const go=()=>{if(pomo.run)return;pomo.run=true;pomo.t=setInterval(()=>{pomo.left--;if(pomo.left<=0){stop();const w=pomo.mode==='ركّز';toast(w?'🎉 أحسنت! استرح 5 دقائق':'⏰ هيا نركّز');try{navigator.vibrate&&navigator.vibrate([200,100,200])}catch{}pomo.mode=w?'استراحة':'ركّز';pomo.left=w?300:1500;if(w){markDay();store.set('zy_pomo',store.get('zy_pomo',0)+1);syncXp();confetti()}}if(state.tab==='tools')draw()},1000);draw()};
 b.append(el('div',{class:'card'},el('h3',{},'⏱️ مؤقت التركيز'),disp,mm,el('div',{class:'row'},el('button',{class:'btn',type:'button',onclick:go},'ابدأ'),el('button',{class:'btn sec',type:'button',onclick:()=>{stop();draw()}},'إيقاف'),el('button',{class:'btn sec',type:'button',onclick:()=>{stop();pomo.mode='ركّز';pomo.left=1500;draw()}},'إعادة'))));draw();
 const lb=el('div',{class:'card'},el('h3',{},'🏆 لوحة الشرف'),el('p',{class:'hint'},'أعلى الطلاب نقاطاً. تظهر باسمك الذي كتبته فقط.'));const lbl=el('div',{});lb.append(lbl);
 const pubc=el('input',{type:'checkbox',onchange:()=>{store.set('zy_pub',pubc.checked?1:0);syncXp(true)}});pubc.checked=!!store.get('zy_pub',1);
 lb.append(el('label',{class:'hint'},pubc,' أظهر اسمي في اللوحة (يلزم أن تكتب اسمك)'));b.append(lb);
 Promise.all([api('/api/leaderboard'),api('/api/follows?cid='+getCid()).catch(()=>({mine:[],counts:{}}))]).then(([r,fo])=>{const my=new Set(fo.mine),me=myName();lbl.replaceChildren(...(r.length?r.map((x,i)=>el('div',{class:'lbr'},el('span',{},['🥇','🥈','🥉'][i]||String(i+1)+'.'),el('b',{},x.name,vb(x.name)),el('span',{class:'hint'},x.xp+' نقطة · '+(fo.counts[x.name]||0)+' متابع'),x.name===me?null:(()=>{const fb=el('button',{class:'ic',type:'button'},my.has(x.name)?'إلغاء المتابعة':'متابعة');fb.onclick=async()=>{if(!askName(false))return;const on=!my.has(x.name);try{await api('/api/follow',{method:'POST',body:JSON.stringify({cid:getCid(),target:x.name,on})});on?my.add(x.name):my.delete(x.name);fb.textContent=on?'إلغاء المتابعة':'متابعة'}catch(e){toast(e.message)}};return fb})())):[el('p',{class:'soon'},'كن أول من يظهر هنا! اكتب اسمك وأنجز دروسك.')]))}).catch(()=>{});
 syncXp(true);
 const code=el('input',{placeholder:'الصق رمز الاستعادة هنا',dir:'ltr','aria-label':'رمز الاستعادة'});
 b.append(el('div',{class:'card'},el('h3',{},'🔑 حفظ حسابي'),el('p',{class:'hint'},'نقاطك محفوظة على الخادم. لو غيّرت جهازك أو مسحت بيانات المتصفح، استعدها بهذا الرمز. احتفظ به ولا تشاركه.'),el('div',{class:'row'},el('code',{class:'rc'},getCid()),el('button',{class:'btn sec sm',type:'button',onclick:async()=>{try{await navigator.clipboard.writeText(getCid());toast('تم النسخ')}catch{toast('انسخه يدوياً')}}},'نسخ')),el('div',{class:'row'},code,el('button',{class:'btn sm',type:'button',onclick:async()=>{const c=code.value.trim();try{const d=await api('/api/xp?cid='+encodeURIComponent(c));store.set('zy_cid',c);if(d.name)store.set('zy_name',d.name);store.set('zy_done',d.done);store.set('zy_days',d.days);store.set('zy_pomo',d.pomo);toast('تمت الاستعادة ✓');setTimeout(()=>location.reload(),600)}catch(e){toast(e.message)}}},'استعادة'))));
 const rows=el('div',{});const add=()=>rows.append(el('div',{class:'row gr'},el('input',{placeholder:'الدرجة',inputmode:'decimal','aria-label':'الدرجة'}),el('input',{placeholder:'من',inputmode:'decimal','aria-label':'الدرجة العظمى',value:'100'}),el('input',{placeholder:'الوزن %',inputmode:'decimal','aria-label':'الوزن',value:'20'})));add();add();
 const out=el('p',{class:'hint'},'');
 b.append(el('div',{class:'card'},el('h3',{},'🧮 حاسبة الدرجات'),el('p',{class:'hint'},'أدخل درجة كل اختبار وعظماها ووزنها، لتعرف نسبتك الحالية.'),rows,el('div',{class:'row'},el('button',{class:'btn sec',type:'button',onclick:add},'＋ إضافة'),el('button',{class:'btn',type:'button',onclick:()=>{let s=0,w=0;rows.querySelectorAll('.gr').forEach(r=>{const[a,m,x]=[...r.querySelectorAll('input')].map(i=>parseFloat(i.value));if(a>=0&&m>0&&x>0){s+=a/m*x;w+=x}});out.textContent=w?'نسبتك من المحسوب ('+w+'%): '+(s/w*100).toFixed(1)+'% — مجموع الدرجات: '+s.toFixed(1)+' من '+w:'أدخل أرقاماً صحيحة'}},'احسب')),out));
}
/* ---- ريلز ---- */
state.reelPend=false;
const RPL={file:'فيديو من المنصة',youtube:'YouTube',tiktok:'TikTok',instagram:'Instagram',facebook:'Facebook',telegram:'Telegram',vimeo:'Vimeo'};
const reelSrc=r=>{if(r.platform==='tiktok'){const t=(r.embed.match(/(?:v2|v1)\/(\d+)/)||[])[1];if(t)return 'https://www.tiktok.com/player/v1/'+t+'?rel=0&description=0&music_info=0&native_context_menu=0&closed_caption=0'}if(r.platform==='youtube'){const id=(r.embed.match(/embed\/([\w-]+)/)||[])[1];return 'https://www.youtube-nocookie.com/embed/'+id+'?playsinline=1&rel=0&autoplay=1&loop=1&playlist='+id}return r.embed};
const vb=n=>n&&VER.has(n)?el('span',{class:'vb'},'✔'):null;
function xProfile(name,items){
 const mine=items.map((r,i)=>[r,i]).filter(([r])=>r.author===name),likes=mine.reduce((a,[r])=>a+(r.likes||0),0),v=document.querySelector('.rv[role=dialog]');
 const ov=el('div',{class:'xprof'});const cl=()=>ov.remove();
 const fb=name!==myName()?(()=>{const b=el('button',{class:'btn sm'+(FOL.has(name)?' sec':''),type:'button'},FOL.has(name)?'تتابعه':'متابعة');b.onclick=async()=>{if(!isStaffU()&&!askName(false))return;const on=!FOL.has(name);try{await api('/api/follow',{method:'POST',body:JSON.stringify({cid:getCid(),target:name,on})});on?FOL.add(name):FOL.delete(name);b.textContent=on?'تتابعه':'متابعة';b.classList.toggle('sec',on)}catch(e){toast(e.message)}};return b})():null;
 ov.append(el('button',{class:'ic xpc',type:'button','aria-label':'إغلاق',onclick:cl},'✕'),el('div',{class:'xph'},el('span',{class:'rav big'},name.trim().charAt(0)),el('h2',{},name+(VER.has(name)?' ':''),VER.has(name)?el('span',{class:'vb',title:'حساب موثّق'},'✔'):null),el('div',{class:'xps'},el('span',{},el('b',{},String(mine.length)),' فيديو'),el('span',{},el('b',{},String(likes)),' إعجاب')),fb),el('div',{class:'xpg'},...mine.map(([r,i])=>el('button',{class:'rtile',type:'button',onclick:()=>{cl();if(v)v.scrollTo({top:i*v.clientHeight})}},el('small',{},RPL[r.platform]||''),el('b',{},r.title||'ريل')))));
 document.body.append(ov);
}
function openReels(items,i0,onClose){
 const ov=el('div',{class:'rv',role:'dialog','aria-label':'ريلز'}),old=document.body.style.overflow;document.body.style.overflow='hidden';
 const close=()=>{document.removeEventListener('keydown',kd);ov.remove();document.body.style.overflow=old;onClose&&onClose()};
 const kd=e=>{if(e.key==='Escape')close();else if(e.key==='ArrowDown')go(1);else if(e.key==='ArrowUp')go(-1)};document.addEventListener('keydown',kd);
 const go=d=>ov.scrollBy({top:d*ov.clientHeight,behavior:'smooth'});
 const sheet=el('div',{class:'rsheet',hidden:''});
 const openC=async r=>{
  const list=el('div',{class:'rcl'},el('p',{class:'soon'},'جارٍ التحميل...')),inp=el('input',{placeholder:'اكتب تعليقاً...',maxlength:'300','aria-label':'تعليق'});
  const load=async()=>{try{const cs=await api('/api/reels/'+r.id+'/comments?cid='+getCid());r.comments=cs.length;cnt(r);list.replaceChildren(...(cs.length?cs.map(c=>el('div',{class:'rc'},el('b',{},c.name,vb(c.name)),el('span',{},c.body),c.del?el('button',{class:'ic',type:'button','aria-label':'حذف',onclick:async()=>{await api('/api/reels/'+r.id+'/comments/'+c.id,{method:'DELETE',body:JSON.stringify({cid:getCid()})});load()}},'✕'):null)):[el('p',{class:'soon'},'لا تعليقات بعد.')]))}catch(e){list.replaceChildren(el('p',{class:'err'},e.message))}};
  const send=async e=>{e.preventDefault();const n=isStaffU()?(myName()||'المشرف'):askName(false);if(!n)return;const b=inp.value.trim();if(!b)return;try{await api('/api/reels/'+r.id+'/comments',{method:'POST',body:JSON.stringify({cid:getCid(),name:n,body:b})});inp.value='';load()}catch(er){toast(er.message)}};
  sheet.replaceChildren(el('div',{class:'rsh'},el('b',{},'التعليقات'),el('button',{class:'ic',type:'button','aria-label':'إغلاق',onclick:()=>{sheet.hidden=true}},'✕')),list,el('form',{class:'rcf',onsubmit:send},inp,el('button',{class:'btn sm',type:'submit'},'إرسال')));
  sheet.hidden=false;load()};
 const cnt=r=>{const s=ov.querySelector('[data-c="'+r.id+'"]');if(s)s.textContent=r.comments;const l=ov.querySelector('[data-l="'+r.id+'"]');if(l)l.textContent=r.likes};
 const slides=items.map((r,i)=>{
  const lk=el('button',{class:'ra'+(r.liked?' on':''),type:'button','aria-label':'إعجاب',onclick:async()=>{if(!isStaffU()&&!askName(false))return;try{const x=await api('/api/reels/'+r.id+'/like',{method:'POST',body:JSON.stringify({cid:getCid()})});r.liked=x.liked;r.likes=x.likes;lk.classList.toggle('on',x.liked);cnt(r)}catch(e){toast(e.message)}}},el('i',{},'♥'),el('span',{'data-l':r.id},r.likes||0));
  return el('section',{class:'rs','data-i':String(i)},
   el('div',{class:'rfr','data-src':reelSrc(r),'data-p':r.platform,'data-t':r.title||''},el('div',{class:'rph'},RPL[r.platform]||'')),
   el('div',{class:'rrail'},lk,r.platform==='file'?el('a',{class:'ra',href:r.embed,download:(r.title||'ريل')+'.mp4','aria-label':'تنزيل'},el('i',{},'⬇'),el('span',{},'تنزيل')):null,el('button',{class:'ra',type:'button','aria-label':'تعليقات',onclick:()=>openC(r)},el('i',{},'💬'),el('span',{'data-c':r.id},r.comments||0)),el('button',{class:'ra',type:'button','aria-label':'مشاركة',onclick:()=>{if(navigator.share)navigator.share({title:r.title||'ريل',url:r.url}).catch(()=>{});else shareQR(r.url,r.title||'ريل')}},el('i',{},'↗'),el('span',{},'مشاركة')),
    r.manage&&r.status==='pending'?el('button',{class:'ra',type:'button',onclick:async()=>{await api('/api/reels/'+r.id,{method:'PATCH',body:'{}'});toast('تمت الموافقة')}},el('i',{},'✓'),el('span',{},'موافقة')):null,
    r.manage?el('button',{class:'ra',type:'button',onclick:async()=>{if(!confirm('حذف الريل؟'))return;await api('/api/reels/'+r.id,{method:'DELETE',body:JSON.stringify({cid:getCid()})});close();renderReels()}},el('i',{},'🗑'),el('span',{},'حذف')):null),
   el('div',{class:'rinfo'},el('div',{class:'rprof'},el('span',{class:'rav',onclick:()=>r.author&&xProfile(r.author,items)},(r.author||'م').trim().charAt(0)),el('b',{onclick:()=>r.author&&xProfile(r.author,items)},r.author||'منصة تعلّم',vb(r.author)),r.author&&r.author!==myName()?(()=>{const fb=el('button',{class:'rfol'+(FOL.has(r.author)?' on':''),type:'button'},FOL.has(r.author)?'تتابعه':'متابعة');fb.onclick=async()=>{if(!isStaffU()&&!askName(false))return;const on=!FOL.has(r.author);try{await api('/api/follow',{method:'POST',body:JSON.stringify({cid:getCid(),target:r.author,on})});on?FOL.add(r.author):FOL.delete(r.author);document.querySelectorAll('.rfol').forEach(x=>{});fb.classList.toggle('on',on);fb.textContent=on?'تتابعه':'متابعة'}catch(e){toast(e.message)}};return fb})():null),el('b',{class:'rtt'},r.title||'')))});
 ov.append(el('button',{class:'rx2',type:'button','aria-label':'إغلاق',onclick:close},'✕'),el('div',{class:'rnav'},el('button',{type:'button','aria-label':'السابق',onclick:()=>go(-1)},'▲'),el('button',{type:'button','aria-label':'التالي',onclick:()=>go(1)},'▼')),...slides,sheet);
 const io=new IntersectionObserver(es=>es.forEach(en=>{const f=en.target.querySelector('.rfr');if(en.isIntersecting&&en.intersectionRatio>.6){sheet.hidden=true;if(!f.querySelector('iframe,video,.zp')){const P=f.dataset.p,sr=f.dataset.src,yt=P==='youtube'?(sr.match(/embed\/([\w-]+)/)||[])[1]:null;if(yt||P==='file'){try{const z=zPlayer(yt?{ytId:yt,title:f.dataset.t}:{src:sr,title:f.dataset.t});f._z=z;f.replaceChildren(z.root);setTimeout(()=>{try{z.play()}catch{}},300)}catch(e){f._z=null}}}if(!f.querySelector('iframe,video,.zp'))f.replaceChildren(f.dataset.src.startsWith('/f/')?el('video',{src:f.dataset.src,controls:'',loop:'',autoplay:'',muted:'',playsinline:'',style:'width:100%;height:100%;background:#000'}):el('iframe',{src:f.dataset.src,sandbox:'allow-scripts allow-same-origin allow-presentation',allow:'autoplay; encrypted-media; fullscreen; picture-in-picture',allowfullscreen:'',referrerpolicy:'strict-origin-when-cross-origin',title:'ريل'}))}else if(!en.isIntersecting||en.intersectionRatio<.2){if(f._z){try{f._z.destroy()}catch{}f._z=null}f.replaceChildren(el('div',{class:'rph'},''))}}),{root:ov,threshold:[.2,.6]});
 document.body.append(ov);slides.forEach(s=>io.observe(s));ov.scrollTop=i0*ov.clientHeight;
}
async function renderReels(){
 const box=$('reelsBox');box.replaceChildren(el('div',{class:'card sk'}));
 let d;try{d=await api('/api/reels?cid='+getCid()+(state.reelPend?'&pending=1':''))}catch(e){box.replaceChildren(el('p',{class:'err'},e.message));return}
 box.replaceChildren();
 const staff=isStaffU(),so=store.get('zy_rsort','new');
 if(so==='old')d.items.reverse();else if(so==='rand'){for(let i=d.items.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[d.items[i],d.items[j]]=[d.items[j],d.items[i]]}}
 const form=el('form',{class:'card composer',hidden:'',onsubmit:async e=>{e.preventDefault();const n=staff?'':askName(false);if(!staff&&!n)return;try{const r=await api('/api/reels',{method:'POST',body:JSON.stringify({url:u.value,file:fileUrl,title:t.value,name:n,cid:getCid()})});toast(r.status==='ok'?'تم النشر':'وصل الريل للمراجعة، سيظهر بعد موافقة المشرف ✓');form.hidden=true;u.value='';t.value='';renderReels()}catch(er){toast(er.message)}}});
 let fileUrl='';const fi=el('input',{type:'file',accept:'video/mp4,video/webm',hidden:''}),fb=el('button',{class:'btn sec',type:'button',onclick:()=>fi.click()},'أو ارفع فيديو (حتى 8 ميغابايت)');fi.onchange=async()=>{const f=fi.files[0];if(!f)return;if(f.size>8*1048576){toast('الفيديو أكبر من 8 ميغابايت.');return}fb.textContent='جارٍ الرفع...';try{const q=await fetch('/api/chat-upload?reel=1&cid='+encodeURIComponent(getCid())+'&ext='+(f.type==='video/webm'?'webm':'mp4'),{method:'POST',headers:{'Content-Type':'application/octet-stream'},body:f}),d=await q.json();if(!q.ok)throw new Error(d.error||'فشل الرفع');fileUrl=d.url;u.required=false;u.value='';fb.textContent='تم رفع: '+f.name}catch(e){fb.textContent='أو ارفع فيديو (حتى 8 ميغابايت)';toast(e.message)}};
 const u=el('input',{placeholder:'رابط الريل (YouTube Shorts / TikTok / Instagram / Facebook / Telegram)',dir:'ltr',required:'','aria-label':'رابط'}),t=el('input',{placeholder:'وصف قصير',maxlength:'100','aria-label':'وصف'});
 form.append(u,fb,fi,t,el('button',{class:'btn',type:'submit'},'إرسال'));
 box.append(el('div',{class:'row'},...[['new','الأحدث'],['old','الأقدم'],['rand','🔀 عشوائي']].map(([k,n])=>el('button',{class:'chip',type:'button','aria-pressed':String(so===k),onclick:()=>{store.set('zy_rsort',k);renderReels()}},n))),el('div',{class:'row'},el('button',{class:'btn',type:'button',onclick:()=>{form.hidden=!form.hidden}},'＋ شارك ريل'),d.items.length?el('button',{class:'btn',type:'button',onclick:()=>openReels(d.items,0,renderReels)},'▶ ابدأ المشاهدة'):null,staff?el('button',{class:'ic','aria-pressed':String(state.reelPend),type:'button',onclick:()=>{state.reelPend=!state.reelPend;renderReels()}},'بانتظار المراجعة ('+d.pending+')'):null),form);
 if(!d.items.length){box.append(el('p',{class:'soon'},state.reelPend?'لا شيء بانتظار المراجعة.':'لا توجد ريلز بعد.'));return}
 box.append(el('div',{class:'rgrid'},...d.items.map((r,i)=>el('button',{class:'rtile',type:'button',onclick:()=>openReels(d.items,i,renderReels)},el('small',{},RPL[r.platform]||''),el('b',{},r.title||'ريل'),el('span',{class:'hint'},(r.author?r.author+(VER.has(r.author)?' ✔':'')+' · ':'')+'♥ '+r.likes+'  💬 '+r.comments)))));
}

/* ---- بوابة الدخول والأقسام ---- */
function portalGate(){
 return new Promise(res=>{
  const saved=store.get('zy_portal',null);if(saved&&saved.name)return res(saved.name);
  const n=el('input',{placeholder:'اسمك',maxlength:'30',autocomplete:'username','aria-label':'الاسم'}),c=el('input',{placeholder:'رمز سري (4 أحرف أو أرقام على الأقل)',maxlength:'20',type:'password',autocomplete:'new-password','aria-label':'الرمز السري'}),h=el('p',{class:'hint'},'احفظ رمزك لتدخل به من أي جهاز. لا تستخدم كلمة مرور حساباتك الحقيقية هنا.');
  const go=async e=>{e.preventDefault();try{const r=await api('/api/portal',{method:'POST',body:JSON.stringify({name:n.value,code:c.value,cid:getCid()})});store.set('zy_portal',{name:r.name});store.set('zy_name',r.name);window.__gate=null;g.remove();res(r.name)}catch(er){h.textContent=er.message;h.style.color='#ff8a8a'}};
  const g=el('div',{class:'maint gate'},el('form',{class:'card',style:'max-width:360px;width:100%;display:grid;gap:10px;text-align:center',onsubmit:go},el('img',{src:'/icon.svg',alt:'',style:'width:72px;margin:auto'}),el('h2',{},'أهلاً بك في منصة تعلّم'),n,c,el('button',{class:'btn',type:'submit'},'دخول / إنشاء حساب'),h,el('button',{class:'ic',type:'button',onclick:()=>openAuth('login')},'دخول المشرفين والدكاترة'),el('button',{class:'ic',type:'button',onclick:joinForm},'طلب انضمام كدكتور أو أستاذ')));
  document.body.append(g);window.__gate={g,res};
 });
}

/* ===== أدوات إضافية: لوح الكتابة، الحفظ بالإخفاء، ملاحظات المحاضرة، المؤقّت ===== */
function xConf(){const c=el('canvas',{style:'position:fixed;inset:0;width:100%;height:100%;pointer-events:none;z-index:500'}),W=c.width=innerWidth,Hh=c.height=innerHeight,x=c.getContext('2d'),cs=['#e6c36a','#4f46e5','#15b8a6','#e8590c','#fff'],P=Array.from({length:70},()=>({x:W/2,y:Hh*.6,vx:(Math.random()-.5)*14,vy:-Math.random()*14-4,r:Math.random()*5+3,c:cs[Math.random()*5|0],a:Math.random()*6}));document.body.append(c);let n=0;(function f(){x.clearRect(0,0,W,Hh);P.forEach(p=>{p.x+=p.vx;p.y+=p.vy;p.vy+=.45;p.a+=.2;x.fillStyle=p.c;x.save();x.translate(p.x,p.y);x.rotate(p.a);x.fillRect(-p.r,-p.r/2,p.r*2,p.r);x.restore()});if(++n<90)requestAnimationFrame(f);else c.remove()})()}
function xOv(title,body,onClose){const ov=el('div',{class:'xov'},el('div',{class:'xhd'},el('b',{},title),el('button',{class:'ic',type:'button','aria-label':'إغلاق',onclick:()=>{try{onClose&&onClose()}catch{}ov.remove()}},'✕')),body);document.body.append(ov);return ov}
function xSave(blob,name){try{const f=new File([blob],name,{type:blob.type});if(navigator.canShare&&navigator.canShare({files:[f]})){navigator.share({files:[f]}).catch(()=>{});return}}catch{}const a=el('a',{href:URL.createObjectURL(blob),download:name});document.body.append(a);a.click();a.remove()}
function xBoard(){
 const cv=el('canvas',{class:'xcv'}),guide=el('textarea',{class:'xg',placeholder:'اكتب هنا النص الذي تريد التدرّب على كتابته (من مصحفك)، ويظهر باهتاً خلف لوحك لتتبّعه.',rows:'2'});
 let col='#1b1b1b',sz=4,er=false,dr=false,px=0,py=0,hist=[];const cx=cv.getContext('2d');
 const fit=()=>{const r=cv.getBoundingClientRect(),s=window.devicePixelRatio||1,im=hist.length?hist[hist.length-1]:null;cv.width=r.width*s;cv.height=r.height*s;cx.scale(s,s);cx.lineCap='round';cx.lineJoin='round';if(im)cx.putImageData(im,0,0)};
 const snap=()=>{hist.push(cx.getImageData(0,0,cv.width,cv.height));if(hist.length>25)hist.shift()};
 const pos=e=>{const r=cv.getBoundingClientRect();return[e.clientX-r.left,e.clientY-r.top]};
 cv.onpointerdown=e=>{e.preventDefault();cv.setPointerCapture(e.pointerId);snap();dr=true;[px,py]=pos(e)};
 cv.onpointermove=e=>{if(!dr)return;const[x,y]=pos(e);cx.globalCompositeOperation=er?'destination-out':'source-over';cx.strokeStyle=col;cx.lineWidth=er?sz*4:sz;cx.beginPath();cx.moveTo(px,py);cx.lineTo(x,y);cx.stroke();px=x;py=y};
 cv.onpointerup=cv.onpointercancel=()=>{dr=false};
 const cols=['#1b1b1b','#1d4ed8','#15803d','#b91c1c','#a16207'],sw=cols.map(c=>el('button',{class:'xsw',type:'button','aria-label':'لون',style:'background:'+c,onclick:()=>{col=c;er=false}}));
 const gl=el('div',{class:'xgl'}),upd=()=>{gl.textContent=guide.value};guide.oninput=upd;
 const body=el('div',{class:'xbody'},guide,el('div',{class:'xwrap'},gl,cv),el('div',{class:'xtb'},...sw,el('input',{type:'range',min:'2',max:'14',value:'4','aria-label':'السماكة',oninput:e=>{sz=+e.target.value}}),el('button',{class:'btn sm sec',type:'button',onclick:()=>{er=!er}},'ممحاة'),el('button',{class:'btn sm sec',type:'button',onclick:()=>{const h=hist.pop();if(h)cx.putImageData(h,0,0)}},'تراجع'),el('button',{class:'btn sm sec',type:'button',onclick:()=>{snap();cx.save();cx.setTransform(1,0,0,1,0,0);cx.clearRect(0,0,cv.width,cv.height);cx.restore()}},'مسح'),el('button',{class:'btn sm',type:'button',onclick:()=>{const o=document.createElement('canvas');o.width=cv.width;o.height=cv.height;const c2=o.getContext('2d');c2.fillStyle='#fffdf5';c2.fillRect(0,0,o.width,o.height);c2.drawImage(cv,0,0);o.toBlob(b=>xSave(b,'لوحي.png'))}},'حفظ')));
 xOv('لوح الكتابة',body);setTimeout(fit,50);
}
function xHide(){
 const SK='zy_hifz_items',items=store.get(SK,[]),DAY=864e5,steps=[1,3,7,14,30,60];
 const ta=el('textarea',{rows:'4',placeholder:'ألصق هنا النص الذي تحفظه (من مصحفك أو كتابك)، ثم اضغط «ابدأ».'}),nm=el('input',{placeholder:'اسم المقطع (مثلاً: الصفحة 5)',maxlength:'40'}),out=el('div',{class:'xtxt'}),lv=el('input',{type:'range',min:'0',max:'100',step:'25',value:'50','aria-label':'نسبة الإخفاء'}),cnt=el('b',{},'0'),due=el('div',{class:'xdue'});
 let words=[],hid=[],n=0,cur=null;
 const mk=()=>{words=ta.value.trim().split(/\s+/).filter(Boolean);const p=+lv.value/100;let s=7;hid=words.map((_,i)=>{s=(s*9301+49297)%233280;return s/233280<p});draw()};
 const draw=()=>{out.replaceChildren(...words.map((w,i)=>{const b=el('button',{type:'button',class:'xw'+(hid[i]?' h':'')},hid[i]?'▁▁▁':w);b.onclick=()=>{hid[i]=!hid[i];b.className='xw'+(hid[i]?' h':'');b.textContent=hid[i]?'▁▁▁':w};return b}))};
 const lst=()=>{const t=Date.now(),d=items.filter(x=>x.next<=t);due.replaceChildren(el('h4',{},d.length?'للمراجعة اليوم':'لا مراجعات مستحقة'),...d.map(x=>el('button',{class:'btn sm sec',type:'button',onclick:()=>{ta.value=x.text;nm.value=x.name;cur=x;mk()}},x.name)),items.length?el('p',{class:'hint'},'المقاطع المحفوظة: '+items.length):null)};
 const save=()=>{if(!ta.value.trim())return;const name=nm.value.trim()||'مقطع '+(items.length+1);let x=cur&&items.includes(cur)?cur:null;if(!x){x={name,text:ta.value,lvl:0};items.push(x)}x.text=ta.value;x.lvl=Math.min(steps.length-1,(x.lvl||0)+1);x.next=Date.now()+steps[x.lvl]*DAY;store.set(SK,items);toast('حُفظ. المراجعة القادمة بعد '+steps[x.lvl]+' يوم.');xConf();lst()};
 const body=el('div',{class:'xbody'},nm,ta,el('div',{class:'row'},el('label',{},'الإخفاء '),lv,el('button',{class:'btn sm',type:'button',onclick:mk},'ابدأ')),out,el('div',{class:'row'},el('button',{class:'btn sm sec',type:'button',onclick:()=>{cnt.textContent=++n;try{navigator.vibrate&&navigator.vibrate(20)}catch{}}},'تكرار +1'),el('span',{},'التكرارات: '),cnt,el('button',{class:'btn sm',type:'button',onclick:save},'حفظتُه ✔ جدولة المراجعة')),due);
 lst();xOv('الحفظ بالإخفاء والمراجعة',body);
}
function xNotes(){
 const SK='zy_lnotes',all=store.get(SK,[]);let t0=0,tm=null,rec=null,chunks=[],stream=null,notes=[];
 const clock=el('b',{class:'xclk'},'00:00'),fmt=s=>String(Math.floor(s/60)).padStart(2,'0')+':'+String(s%60).padStart(2,'0'),list=el('div',{class:'xnl'}),ti=el('input',{placeholder:'عنوان المحاضرة',maxlength:'60'}),inp=el('input',{placeholder:'اكتب ملاحظة ثم أضف',maxlength:'300'});
 const show=()=>list.replaceChildren(...notes.map((n,i)=>el('div',{class:'xn'+(n.star?' s':'')},el('span',{class:'xt'},fmt(n.t)),el('span',{},n.x),el('button',{class:'ic',type:'button','aria-label':'نجمة',onclick:()=>{n.star=!n.star;show()}},n.star?'★':'☆'),el('button',{class:'ic',type:'button','aria-label':'حذف',onclick:()=>{notes.splice(i,1);show()}},'✕'))));
 const add=()=>{const x=inp.value.trim();if(!x)return;notes.push({t:t0?Math.floor((Date.now()-t0)/1e3):0,x,star:false});inp.value='';show()};
 const stop=()=>{clearInterval(tm);tm=null;if(rec&&rec.state!=='inactive')rec.stop();else if(stream)stream.getTracks().forEach(t=>t.stop())};
 const start=async mode=>{if(tm)return;try{if(mode==='screen'){if(!navigator.mediaDevices.getDisplayMedia)throw 0;stream=await navigator.mediaDevices.getDisplayMedia({video:true,audio:true})}else if(mode==='mic')stream=await navigator.mediaDevices.getUserMedia({audio:true});if(stream){rec=new MediaRecorder(stream);chunks=[];rec.ondataavailable=e=>e.data.size&&chunks.push(e.data);rec.onstop=()=>{stream.getTracks().forEach(t=>t.stop());stream=null;const b=new Blob(chunks,{type:rec.mimeType||'video/webm'});xSave(b,'محاضرة.'+(mode==='screen'?'webm':'ogg'))};rec.start(1000)}}catch(e){toast(mode==='screen'?'جهازك لا يدعم تسجيل الشاشة هنا. جرّب التسجيل الصوتي أو متصفح الحاسوب.':'تعذّر الوصول للميكروفون.');return}t0=Date.now();tm=setInterval(()=>clock.textContent=fmt(Math.floor((Date.now()-t0)/1e3)),500)};
 const saveN=()=>{if(!notes.length)return;all.unshift({ti:ti.value||'محاضرة',d:new Date().toLocaleDateString('ar'),notes});store.set(SK,all.slice(0,30));toast('حُفظت الملاحظات في جهازك.')};
 const txt=()=>(ti.value||'محاضرة')+'\n'+notes.map(n=>(n.star?'★ ':'')+fmt(n.t)+'  '+n.x).join('\n');
 const body=el('div',{class:'xbody'},ti,el('div',{class:'row'},clock,el('button',{class:'btn sm',type:'button',onclick:()=>start('')},'ابدأ المؤقت'),el('button',{class:'btn sm sec',type:'button',onclick:()=>start('mic')},'+ تسجيل صوتي'),el('button',{class:'btn sm sec',type:'button',onclick:()=>start('screen')},'+ تسجيل الشاشة'),el('button',{class:'btn sm sec',type:'button',onclick:stop},'إيقاف')),el('form',{class:'row',onsubmit:e=>{e.preventDefault();add()}},inp,el('button',{class:'btn sm',type:'submit'},'أضف')),list,el('div',{class:'row'},el('button',{class:'btn sm',type:'button',onclick:saveN},'حفظ'),el('button',{class:'btn sm sec',type:'button',onclick:()=>{try{navigator.share?navigator.share({text:txt()}):(navigator.clipboard.writeText(txt()),toast('نُسخت الملاحظات'))}catch{}}},'مشاركة/نسخ')),all.length?el('details',{},el('summary',{},'ملاحظات سابقة ('+all.length+')'),...all.map(a=>el('p',{class:'hint'},a.d+' · '+a.ti+' · '+a.notes.length+' ملاحظة'))):null);
 xOv('ملاحظات المحاضرة',body,stop);
}
function xPomo(){
 let sec=1500,tm=null,mode='تركيز';const d=el('b',{class:'xclk'},'25:00'),f=s=>String(Math.floor(s/60)).padStart(2,'0')+':'+String(s%60).padStart(2,'0'),lab=el('p',{},mode);
 const go=()=>{if(tm){clearInterval(tm);tm=null;return}tm=setInterval(()=>{d.textContent=f(--sec);if(sec<=0){mode=mode==='تركيز'?'استراحة':'تركيز';sec=mode==='تركيز'?1500:300;lab.textContent=mode;try{navigator.vibrate&&navigator.vibrate([200,100,200])}catch{}toast('انتهى الوقت: '+mode);xConf()}},1e3)};
 xOv('مؤقّت التركيز',el('div',{class:'xbody',style:'text-align:center'},lab,d,el('div',{class:'row'},el('button',{class:'btn',type:'button',onclick:go},'ابدأ / إيقاف'),el('button',{class:'btn sec',type:'button',onclick:()=>{sec=1500;mode='تركيز';lab.textContent=mode;d.textContent='25:00'}},'إعادة'))),()=>clearInterval(tm));
}
/* ===== أدوات المسلم: المواقيت، القبلة، المسبحة ===== */
const PCITIES={'طرابلس':[32.8872,13.1913],'بنغازي':[32.1167,20.0667],'مصراتة':[32.3754,15.0925],'سبها':[27.0377,14.4283],'الزاوية':[32.7522,12.7278],'البيضاء':[32.7627,21.7551],'طبرق':[32.0836,23.9764],'سرت':[31.2089,16.5887],'زليتن':[32.4674,14.5687],'الخمس':[32.6486,14.2619],'غريان':[32.1722,13.0203],'درنة':[32.7648,22.6367],'أجدابيا':[30.7554,20.2263]};
function xQibla(){
 const city=store.get('zy_city','طرابلس'),[la,ln]=PCITIES[city]||PCITIES['طرابلس'],R=Math.PI/180,k=[21.4225,39.8262],dl=(k[1]-ln)*R;
 const br=((Math.atan2(Math.sin(dl)*Math.cos(k[0]*R),Math.cos(la*R)*Math.sin(k[0]*R)-Math.sin(la*R)*Math.cos(k[0]*R)*Math.cos(dl))/R)+360)%360;
 const ar=el('div',{style:'width:160px;height:160px;margin:10px auto;border-radius:50%;border:3px solid #c9a94a;display:grid;place-items:center;font-size:64px;transition:transform .2s'},'⬆'),inf=el('p',{style:'text-align:center'},'اتجاه القبلة من '+city+': '+Math.round(br)+'° من الشمال (باتجاه عقارب الساعة)');
 let h=null;const on=e=>{const a=e.webkitCompassHeading!=null?e.webkitCompassHeading:(e.absolute&&e.alpha!=null?360-e.alpha:null);if(a==null)return;h=a;ar.style.transform='rotate('+(br-a)+'deg)'};
 const en=()=>{try{if(window.DeviceOrientationEvent&&DeviceOrientationEvent.requestPermission)DeviceOrientationEvent.requestPermission().catch(()=>{});addEventListener('deviceorientationabsolute',on,true);addEventListener('deviceorientation',on,true)}catch{}};en();ar.style.transform='rotate('+br+'deg)';
 xOv('اتجاه القبلة',el('div',{class:'xbody'},inf,ar,el('p',{class:'hint'},'السهم يشير للقبلة عند توفر مستشعر البوصلة في هاتفك. وإن لم يتحرك، فوجّه أعلى الهاتف نحو الشمال ثم أدر جسمك بزاوية '+Math.round(br)+'° يميناً. للتأكد من الدقة قارن بعلامة القبلة في مسجد قريب.')),()=>{removeEventListener('deviceorientationabsolute',on,true);removeEventListener('deviceorientation',on,true)});
}
function extraTools(sec){
 const B=(t,f)=>el('button',{class:'btn sm',type:'button',onclick:f},t),L=[];
 if(sec==='quran'||sec==='sunnah')L.push(B('🧭 اتجاه القبلة',xQibla));
 if(sec==='quran')L.push(B('✏ لوح الكتابة',xBoard),B('💡 الحفظ بالإخفاء',xHide));
 if(sec==='sunnah')L.push(B('💡 الحفظ بالإخفاء',xHide));
 if(sec==='study')L.push(B('📝 ملاحظات المحاضرة',xNotes),B('⏱ مؤقّت التركيز',xPomo),B('✏ لوح الكتابة',xBoard));
 return L.length?el('div',{class:'card stool xt'},el('h4',{},'أدوات مساعدة'),el('div',{class:'row',style:'flex-wrap:wrap;gap:8px'},...L)):null;
}

function secTools(sec,key){
 const ld=(k,d)=>store.get('zy_'+k,d),sv=(k,v)=>store.set('zy_'+k,v);
 if(sec==='quran'){let n=ld('hifz_'+key,0);const bar=el('i',{}),lab=el('b',{}),draw=()=>{bar.style.width=Math.min(100,n/604*100)+'%';lab.textContent='محفوظ: '+n+' من 604 صفحة'},st=d=>()=>{n=Math.max(0,Math.min(604,n+d));sv('hifz_'+key,n);draw();if(d>0)try{gam&&gam('page')}catch{}};draw();
  return el('div',{class:'card stool'},el('h4',{},'متتبّع الحفظ'),lab,el('div',{class:'pgb'},bar),el('div',{class:'row'},el('button',{class:'btn sm',type:'button',onclick:st(1)},'+ صفحة'),el('button',{class:'btn sm sec',type:'button',onclick:st(5)},'+ 5'),el('button',{class:'btn sm sec',type:'button',onclick:st(-1)},'− صفحة')),el('p',{class:'hint'},'تقدمك محفوظ في جهازك.'))}
 if(sec==='sunnah'){const k='nw_'+key,set=new Set(ld(k,[])),lab=el('b',{}),draw=()=>{lab.textContent='أنجزتَ '+set.size+' من 42'};draw();
  return el('div',{class:'card stool'},el('h4',{},'سجلّ الحفظ والمراجعة'),lab,el('p',{class:'hint'},'علّم رقم الحديث بعد حفظه.'),el('div',{class:'nums'},...Array.from({length:42},(_,i)=>{const b=el('button',{type:'button',class:'num'+(set.has(i+1)?' on':'')},String(i+1));b.onclick=()=>{set.has(i+1)?set.delete(i+1):set.add(i+1);b.classList.toggle('on');sv(k,[...set]);draw()};return b})))}
 if(sec==='montage'){const items=['القصّ واضح بلا فراغات','النص مقروء ومراجَع إملائياً','الصوت البشري واضح وبلا ضجيج','المؤثرات غير موسيقية ومتزامنة','الألوان متناسقة','الأبعاد والجودة مناسبة للمنصة'],k='mt_'+key,set=new Set(ld(k,[]));
  return el('div',{class:'card stool'},el('h4',{},'قائمة مراجعة قبل النشر'),...items.map((t,i)=>{const c=el('input',{type:'checkbox'});c.checked=set.has(i);c.onchange=()=>{c.checked?set.add(i):set.delete(i);sv(k,[...set])};return el('label',{class:'ck'},c,' '+t)}))}
 if(sec==='study'){const k='st_'+key,v=ld(k,{h:0});const lab=el('b',{});const draw=()=>lab.textContent='ساعات المذاكرة المسجلة: '+v.h;draw();
  return el('div',{class:'card stool'},el('h4',{},'سجلّ المذاكرة'),lab,el('div',{class:'row'},el('button',{class:'btn sm',type:'button',onclick:()=>{v.h+=1;sv(k,v);draw()}},'+ ساعة'),el('button',{class:'btn sm sec',type:'button',onclick:()=>{v.h=Math.max(0,v.h-1);sv(k,v);draw()}},'− ساعة')))}
 return null;
}
const FOL=new Set();api('/api/follows?cid='+getCid()).then(r=>r.mine.forEach(x=>FOL.add(x))).catch(()=>{});
const VER=new Set();api('/api/portal/verified').then(a=>a.forEach(x=>VER.add(x))).catch(()=>{});
function joinForm(){const f=el('form',{class:'card',style:'max-width:380px;width:100%;display:grid;gap:8px',onsubmit:async e=>{e.preventDefault();try{await api('/api/join',{method:'POST',body:JSON.stringify({name:n.value,role:r.value,contact:c.value,message:m.value})});ov.remove();toast('وصل طلبك، سنتواصل معك إن شاء الله.')}catch(er){h.textContent=er.message}}}),n=el('input',{placeholder:'الاسم الكامل',maxlength:'60',required:''}),r=el('select',{},el('option',{value:'doctor'},'دكتور / أستاذ'),el('option',{value:'assistant'},'مساعد')),c=el('input',{placeholder:'وسيلة تواصل (هاتف أو بريد)',maxlength:'100',required:''}),m=el('textarea',{placeholder:'رسالتك: التخصص، والمواد التي تودّ تدريسها...',rows:'5',maxlength:'800',required:''}),h=el('p',{class:'hint'},'');f.append(el('h3',{},'طلب الانضمام للمنصة'),n,r,c,m,el('button',{class:'btn',type:'submit'},'إرسال الطلب'),h,el('button',{class:'ic',type:'button',onclick:()=>ov.remove()},'إغلاق'));const ov=el('div',{class:'maint',style:'z-index:400;overflow:auto'},f);document.body.append(ov)}
const hubStack=[];
function avail(p){if(p.k&&String(p.k).startsWith('tab:'))return null;if(!state.items)return null;if(p.sub)return p.sub.some(x=>avail(x));return state.items.some(m=>m.subject===p.k&&m.url&&m.published!==false&&m.published!==0)}
function avBadge(p){const a=avail(p);if(a===null)return null;const n=p.sub?0:state.items.filter(m=>m.subject===p.k&&m.url&&m.published!==false&&m.published!==0).length;return el('span',{class:'avb '+(a?'on':'off')},a?'متاح'+(n?' · '+n:''):'قريباً')}
function xqBar(){setTimeout(dmBadge,50);const qod=el('div',{class:'card',style:'flex-basis:100%;padding:8px'});setTimeout(()=>xQod(qod),80);const ls=store.get('zy_last',null),lm=ls&&state.items&&state.items.find(x=>keyOf(x)===ls.k);return el('div',{class:'xq'},qod,lm?el('button',{class:'xqb',type:'button',style:'flex-basis:100%;background:var(--olive);color:#fff',onclick:()=>openViewer(lm)},'▶ تابع من حيث توقفت: '+String(lm.title||'').slice(0,40)):null,el('button',{class:'xqb',type:'button',onclick:mtGate('lib','المكتبة',xLib)},'📚 المكتبة'),el('button',{class:'xqb',type:'button',id:'dmB',onclick:mtGate('dm','المراسلة',xDM)},'💌 المراسلة'),el('button',{class:'xqb',type:'button',onclick:mtGate('quiz','اختبر نفسك',xQuiz)},'📝 اختبر نفسك'),el('button',{class:'xqb',type:'button',onclick:mtGate('audio','الصوتيات',xAudio)},'🎧 الصوتيات'),el('button',{class:'xqb',type:'button',onclick:mtGate('quran','معلّم القرآن',xQuranTeacher)},'🎓 معلّم القرآن'),el('button',{class:'xqb',type:'button',onclick:mtGate('posts','المنشورات',xPosts)},'📰 المنشورات'),el('button',{class:'xqb',type:'button',onclick:xSkins},'🎨 الأنماط'))}
function xMaintSec(){const FE=[['quiz','📝 اختبر نفسك'],['audio','🎧 الصوتيات'],['lib','📚 المكتبة'],['dm','💌 المراسلة'],['quran','🎓 معلّم القرآن'],['posts','📰 المنشورات']],all=[...FE,...Object.keys(HUBK).map(k=>['h:'+k,'🗂 '+HUBK[k]])],cur=new Set(caps.sec||[]);
 const box=el('div',{class:'vpad'},el('p',{class:'hint'},'فعّل «تحت الصيانة» لما يحتاج إصلاحاً فقط. يبقى التطبيق مفتوحاً لبقية الأقسام، وأنت (المشرف الأساسي) ترى كل شيء.'));
 if(!Object.keys(HUBK).length)box.append(el('p',{class:'hint'},'ملاحظة: افتح الواجهة الرئيسية مرة لتظهر أقسام المواد هنا.'));
 all.forEach(([k,n])=>{const c=el('input',{type:'checkbox'});c.checked=cur.has(k);c.onchange=async()=>{c.checked?cur.add(k):cur.delete(k);try{const r=await api('/api/maint-sec',{method:'POST',body:JSON.stringify({sec:[...cur]})});caps.sec=r.sec;toast(c.checked?'🛠 '+n+': تحت الصيانة':'✅ '+n+': عاد للعمل')}catch(e){c.checked=!c.checked;toast(e.message)}};box.append(el('label',{class:'card',style:'display:flex;gap:10px;align-items:center;margin:6px 0'},c,el('b',{},n)))});
 xOv('🛠 صيانة الأقسام',box)}
const HUBK={};const isMtS=k=>!(state.user&&state.user.role==='admin')&&Array.isArray(caps.sec)&&caps.sec.includes(k);
function mtShow(n){xOv('🛠 تحت الصيانة',el('div',{class:'vpad',style:'text-align:center;padding:40px 16px'},el('div',{style:'font-size:56px'},'🛠'),el('h3',{},n),el('p',{class:'hint'},'هذا القسم تحت الصيانة مؤقتاً، وسيعود قريباً بإذن الله.')))}
const mtGate=(k,n,f)=>(...a)=>isMtS(k)?mtShow(n):f(...a);
function hubGo(a,b){if(!b&&isMtS('h:'+a)){mtShow(HUBK[a]||'القسم');return}hubStack.push([a,b]);try{history.pushState({z:1},'')}catch{}renderHub(a,b)}
window.addEventListener('popstate',()=>{if(state.focus){leaveFocus(true);return}if(state.tab==='hub'&&hubStack.length){hubStack.pop();const t=hubStack[hubStack.length-1]||[];renderHub(t[0],t[1])}});
function hubBack(){return el('button',{class:'hback',type:'button',onclick:()=>history.back()},'→ رجوع')}
const SECI={quran:'﷽',sunnah:'❝',study:'🎓',montage:'🎞',fun:'🧩'};
function setSec(k){state.world=k||'';document.body.dataset.sec=k||'';renderTabs()}
async function renderHub(sec,sub){
 const box=$('hubBox');state.sec=null;state.focus=false;document.body.classList.remove('focus');$('v-hub').classList.add('on');
 let ps=state.ps;if(!ps){box.replaceChildren(el('div',{class:'card sk'}));try{ps=state.ps=await api('/api/portal/places')}catch(e){box.replaceChildren(el('p',{class:'err'},e.message));return}}
 box.replaceChildren();setSec(sec||'');
 if(!sec){queueMicrotask(()=>{const h=box.querySelector('.hhero');if(h&&!box.querySelector('.stbar'))h.after(storiesStrip())});box.append(el('div',{class:'hhero'},el('img',{src:'/icon.svg',alt:'',width:'64',height:'64'}),el('h2',{},'أهلاً '+(myName()||'')),el('p',{},'اختر عالمك'),el('button',{class:'ic',type:'button',onclick:joinForm},'طلب انضمام كدكتور أو أستاذ')),xqBar(),el('div',{class:'hgrid'},...ps.map(s=>{const L=s.c.filter(p=>avail(p)!==null),A=L.filter(p=>avail(p)).length;HUBK[s.k]=s.n;return el('button',{class:'hcard',type:'button','data-s':s.k,onclick:()=>hubGo(s.k)},el('span',{class:'hi'},SECI[s.k]||s.i),el('b',{},s.n),el('small',{},s.c.length+' مكاناً'+(L.length&&state.items?' · '+A+' متاح':'')))})));return}
 const s=ps.find(x=>x.k===sec);let items=s.c,title=s.n;
 if(sub){const p=s.c.find(x=>x.k===sub);items=p.sub;title=p.n}
 box.append(hubBack(),el('div',{class:'shero'},el('span',{class:'hi'},SECI[sec]||s.i),el('h2',{},title),el('p',{},items.length+' مكاناً')),el('div',{class:'plist'},...items.map((p,i)=>el('button',{class:'pitem',type:'button',onclick:()=>p.sub?hubGo(sec,p.k):openPlace(p,s)},el('span',{class:'pn'},String(i+1)),el('span',{class:'pt'},el('b',{},p.n),p.d?el('small',{},p.d.slice(0,70)):null),avBadge(p),el('span',{class:'pa'},'‹')))));
}
function leaveFocus(fromPop){state.focus=false;document.body.classList.remove('focus');document.querySelectorAll('.fbar').forEach(x=>x.remove());setTab('hub',{noHash:true});const t=hubStack[hubStack.length-1]||[];renderHub(t[0],t[1])}
function openPlace(p,s){
 if(p.k==='tab:games')return hubGames(s);
 if(p.k.startsWith('tab:'))return setTab(p.k.slice(4));
 state.sec=s.k;state.subject=p.k;state.view='subject';state.focus=true;document.body.classList.add('focus');setSec(s.k);try{history.pushState({z:2},'')}catch{}
 setTab('home',{noHash:true});render();document.querySelectorAll('.fbar').forEach(x=>x.remove());
 $('v-home').prepend(el('div',{class:'fbar'},el('button',{class:'hback',type:'button',onclick:()=>history.back()},'→ رجوع'),el('b',{},(SUBJECTS.find(x=>x.id===p.k)||{}).name||p.n)));
 {const t=secTools(s.k,p.k),x=extraTools(s.k);if(x)document.querySelector('.fbar').after(x);if(t)document.querySelector('.fbar').after(t)}
}
function hubGames(s){
 const box=$('hubBox');box.replaceChildren(hubBack(),el('div',{class:'shero'},el('span',{class:'hi'},'🧩'),el('h2',{},'ألعاب مصغرة')));
 const area=el('div',{class:'card'});box.append(el('div',{class:'row'},el('button',{class:'btn',type:'button',onclick:memGame},'لعبة الذاكرة'),el('button',{class:'btn',type:'button',onclick:mathGame},'أسرع حساب'),el('button',{class:'btn',type:'button',onclick:numGame},'رتّب الأرقام'),el('button',{class:'btn',type:'button',onclick:simonGame},'تذكّر الألوان')),area);
 function memGame(){
  const sy=['●','▲','■','★','✚','◆','⬣','◐'],cs=[...sy,...sy].sort(()=>Math.random()-.5);let a=null,lock=false,ok=0,mv=0;
  const info=el('p',{class:'hint'},'حركات: 0'),grid=el('div',{class:'mem'},...cs.map(x=>{const b=el('button',{class:'memc',type:'button'},'؟');b.onclick=()=>{if(lock||b.dataset.o)return;b.textContent=x;b.dataset.o='1';if(!a){a=b;return}mv++;info.textContent='حركات: '+mv;if(a.textContent===x){ok++;a=null;if(ok===8){info.textContent='أحسنت! أنهيتها في '+mv+' حركة';try{gam&&gam('game')}catch{}}}else{lock=true;const p=a;a=null;setTimeout(()=>{p.textContent=b.textContent='؟';delete p.dataset.o;delete b.dataset.o;lock=false},700)}};return b}));
  area.replaceChildren(info,grid)}
 function mathGame(){
  let sc=0,t=30,ans=0;const q=el('h2',{style:'text-align:center'}),inp=el('input',{type:'number',inputmode:'numeric',placeholder:'الجواب'}),inf=el('p',{class:'hint'},''),nx=()=>{const x=2+Math.floor(Math.random()*12),y=2+Math.floor(Math.random()*12),op=['+','−','×'][Math.floor(Math.random()*3)];ans=op==='+'?x+y:op==='−'?x-y:x*y;q.textContent=x+' '+op+' '+y+' = ؟';inp.value=''};
  const tm=setInterval(()=>{if(!area.isConnected){clearInterval(tm);return}t--;inf.textContent='الوقت: '+t+' | النقاط: '+sc;if(t<=0){clearInterval(tm);q.textContent='انتهى الوقت: '+sc+' نقطة';inp.disabled=true}},1000);
  inp.addEventListener('input',()=>{if(Number(inp.value)===ans&&inp.value!==''){sc++;nx()}});nx();area.replaceChildren(q,inp,inf);inp.focus()}
 function numGame(){
  const ns=[...Array(16).keys()].map(x=>x+1).sort(()=>Math.random()-.5);let nx=1,t0=Date.now();const info=el('p',{class:'hint'},'اضغط الأرقام من 1 إلى 16 بالترتيب');
  const grid=el('div',{class:'mem'},...ns.map(n=>{const b=el('button',{class:'memc',type:'button'},String(n));b.onclick=()=>{if(n!==nx)return;b.disabled=true;b.style.opacity='.3';nx++;if(nx>16)info.textContent='أحسنت! '+((Date.now()-t0)/1000).toFixed(1)+' ثانية'};return b}));area.replaceChildren(info,grid)}
 function simonGame(){
  const cols=['#e53935','#1e88e5','#43a047','#fdd835'];let seq=[],at=0,busy=true;const info=el('p',{class:'hint'},'شاهد التسلسل ثم كرّره');
  const bs=cols.map((c,i)=>{const b=el('button',{class:'memc',type:'button','aria-label':'لون '+(i+1),style:'background:'+c});b.onclick=()=>{if(busy)return;flash(i);if(seq[at]!==i){info.textContent='انتهت اللعبة. وصلت إلى المستوى '+seq.length;busy=true;return}at++;if(at===seq.length){busy=true;setTimeout(round,700)}};return b});
  const flash=i=>{bs[i].style.filter='brightness(2)';setTimeout(()=>bs[i].style.filter='',280)};
  const round=()=>{seq.push(Math.floor(Math.random()*4));at=0;busy=true;info.textContent='المستوى '+seq.length;seq.forEach((s,k)=>setTimeout(()=>{if(area.isConnected)flash(s)},600*(k+1)));setTimeout(()=>{busy=false},600*seq.length+300)};
  area.replaceChildren(info,el('div',{class:'mem',style:'grid-template-columns:repeat(2,1fr)'},...bs));round()}
 memGame();
}
/* ---- مركز الإشعارات ---- */
state.news=[];
function setBell(n){const b=$('bellN');b.hidden=!n;b.textContent=n;$('bellBtn').classList.toggle('ring',n>0);document.title=(n?'('+n+') ':'')+'منصة تعلّم 💡'}
async function pollNews(first){
 try{
  const ns=await api('/api/board?kind=news');state.news=ns;const mx=ns.reduce((a,n)=>Math.max(a,n.id),0);
  let seen=store.get('zy_news_seen',null);if(seen===null){seen=mx;store.set('zy_news_seen',mx)}
  const fresh=ns.filter(n=>n.id>seen);setBell(fresh.length);
  const notified=store.get('zy_news_notified',seen);
  if(!first&&'Notification' in window&&Notification.permission==='granted'){
   fresh.filter(n=>n.id>notified).slice(0,3).forEach(n=>{try{new Notification(n.title,{body:n.body,icon:'/icon.svg',dir:'rtl',lang:'ar'})}catch{}});
  }
  if(fresh.length)store.set('zy_news_notified',mx);
 }catch{}
}
function openBell(){
 const l=$('bellList');l.replaceChildren();const seen=store.get('zy_news_seen',0);
 (state.news||[]).slice(0,25).forEach(n=>l.append(el('div',{class:'ann'+(n.id>seen?' unread':'')},el('h4',{},(n.icon||'🆕')+' '+n.title),n.body?el('p',{},n.body):null,el('span',{class:'hint'},fmtD(n.created_at)))));
 if(!state.news||!state.news.length)l.append(el('p',{class:'soon'},'لا توجد إشعارات بعد. تظهر هنا تلقائياً عند إضافة محتوى أو موعد جديد.'));
 $('bellHint').textContent=('Notification' in window&&Notification.permission==='granted')?'تنبيهات الجهاز مفعّلة ✓ (تعمل ما دام الموقع مفتوحاً أو مثبّتاً).':'';
 $('bellPerm').hidden=('Notification' in window)&&Notification.permission==='granted'&&!!store.get('zy_push',0);
 const mx=(state.news||[]).reduce((a,n)=>Math.max(a,n.id),0);store.set('zy_news_seen',mx);setBell(0);
 $('bellDlg').showModal();
}
/* ---- تلميح الشريط السفلي ---- */
function hintTabs(){
 const box=$('tabsIn'),h=$('tabsHint');if(!box||!h)return;
 const need=box.scrollWidth>box.clientWidth+10;
 h.hidden=!need||store.get('zy_tabs_hint',0)>=2;
 if(!box._hint){box._hint=1;box.addEventListener('scroll',()=>{if(Math.abs(box.scrollLeft)>20){h.hidden=true;store.set('zy_tabs_hint',9)}},{passive:true})}
 if(need&&!hintTabs.done){hintTabs.done=1;setTimeout(()=>{box.scrollBy({left:-90,behavior:'smooth'});setTimeout(()=>box.scrollBy({left:90,behavior:'smooth'}),900)},900)}
}
/* ---- ملاحظات الطلاب (للإدارة) ---- */
async function loadNotes(){
 const b=$('notesBox');if(!b)return;b.hidden=!isStaffU();if(!isStaffU())return;
 try{const ns=await api('/api/notes');$('notesList').replaceChildren(...(ns.length?ns.map(n=>el('div',{class:'mrow'},el('div',{},el('b',{},n.name),' ',el('span',{class:'soon'},'على: '+n.title),el('div',{},n.body)),el('button',{class:'btn danger sm',type:'button',onclick:async()=>{await api('/api/notes/'+n.id,{method:'DELETE'});loadNotes()}},'حذف'))):[el('p',{class:'soon'},'لا ملاحظات.')]))}catch(e){$('notesList').textContent=e.message}
}
function setupBform(){
 const k=$('bKind'),s=$('bfSub');if(!k)return;
 k.replaceChildren(el('option',{value:'post'},'منشور'),el('option',{value:'schedule'},'جدول (دراسي / امتحانات)'));
 if(isAdmin())k.append(el('option',{value:'news'},'خبر'));
 s.replaceChildren(...(isAdmin()?[el('option',{value:''},'عام (كل الطلاب)')]:[]),...manageable().map(x=>el('option',{value:x.id},x.name)));
 $('bAdmin').hidden=!manageable().length;
 const bs=$('blkSub');if(bs)bs.replaceChildren(...manageable().map(x=>el('option',{value:x.id},x.name)));
 loadNotes();
}
$('bFile').addEventListener('change',async()=>{
 const f=$('bFile').files[0];if(!f)return;
 $('bHint').textContent='جارٍ الرفع...';
 try{const r=await fetch('/api/upload?subject='+encodeURIComponent($('bfSub').value||'library')+'&name='+encodeURIComponent(f.name),{method:'POST',headers:{'Content-Type':'application/octet-stream'},body:f});const j=await r.json();if(!r.ok)throw new Error(j.error||'فشل الرفع');$('bUrl').value=j.url;$('bHint').textContent='تم الرفع ✓'}
 catch(e){$('bHint').textContent=e.message}
 $('bFile').value='';
});
$('bform').addEventListener('submit',async e=>{
 e.preventDefault();
 try{
  await api('/api/board',{method:'POST',body:JSON.stringify({kind:$('bKind').value,subject:$('bfSub').value,title:$('bTitle').value.trim(),body:$('bBody').value.trim(),url:$('bUrl').value.trim()||null,icon:$('bIcon').value,pinned:$('bPin').checked,publish_at:$('bAt').value||null})});
  toast('تم النشر');e.target.reset();$('bHint').textContent='';
 }catch(err){toast(err.message)}
});

const TABS=[{id:'hub',em:'🧭',t:'الأقسام'},{id:'home',em:'📚',t:'المواد'},{id:'board',em:'📰',t:'المنشورات'},{id:'reels',em:'🎬',t:'ريلز'},{id:'quiz',em:'💡',t:'الاختبارات'},{id:'events',em:'📅',t:'المواعيد'},{id:'faq',em:'💬',t:'الأسئلة'},{id:'quran',em:'📖',t:'المصحف'},{id:'adhkar',em:'🕌',t:'الأذكار'},{id:'tools',em:'🧰',t:'أدوات'},{id:'admin',em:'⚙️',t:'الإدارة'}];
state.tab='home';state.inbox=0;state.events=[];state.qsurah=null;
const viewEl=t=>t==='home'?$('v-home'):t==='admin'?$('admin'):$('v-'+t);
const WB={quran:[['hub','🧭','الأقسام'],['list','📖','القراءات'],['reels','🎬','ريلز'],['board','✦','المجتمع'],['tools','🧰','أدوات']],sunnah:[['hub','🧭','الأقسام'],['list','📚','الكتب'],['reels','🎬','ريلز'],['board','✦','المجتمع'],['adhkar','🕌','الأذكار']],study:[['hub','🧭','الأقسام'],['list','🎓','الجامعات'],['events','📅','المواعيد'],['quiz','💡','اختبارات'],['tools','🧰','أدوات']],montage:[['hub','🧭','الأقسام'],['list','🎞','الدروس'],['reels','🎬','ريلز'],['board','🖼','مشاريع'],['tools','🧰','أدوات']],fun:[['hub','🧭','الأقسام'],['games','🧩','ألعاب'],['reels','🎬','ريلز'],['quiz','💡','أسئلة'],['board','✦','المجتمع']]};
function worldGo(id){const w=state.world;if(id==='hub'){setSec('');setTab('hub');renderHub();return}
 if(id==='list'){state.focus=false;document.body.classList.remove('focus');document.querySelectorAll('.fbar').forEach(x=>x.remove());setTab('hub',{noHash:true});renderHub(w);return}
 if(id==='games'){setTab('hub',{noHash:true});hubGames({k:'fun'});return}
 state.focus=false;document.body.classList.remove('focus');setTab(id)}
function renderTabs(){
 const box=$('tabsIn');box.replaceChildren();const w=state.world&&WB[state.world];box.parentElement.dataset.w=w?state.world:'';
 if(w){w.forEach(([id,em,t])=>{const cur=id==='list'||id==='games'?(state.tab==='hub'||state.tab==='home')&&id!=='hub':id==='hub'?state.tab==='hub'&&!document.querySelector('.hhero')&&false:state.tab===id;box.append(el('button',{type:'button','aria-current':String(cur),onclick:()=>worldGo(id)},el('span',{class:'em'},em),el('span',{},t)))});return}
 TABS.forEach(x=>{
  if(x.id==='admin'&&!manageable().length)return;
  box.append(el('button',{type:'button','aria-current':String(state.tab===x.id),onclick:()=>setTab(x.id)},el('span',{class:'em'},x.em),el('span',{},x.t),x.id==='admin'&&state.inbox?el('span',{class:'bd'},state.inbox):null));
 });
}
function setTab(t,o={}){
 if(!TABS.some(x=>x.id===t)||(t==='admin'&&!manageable().length))t='home';
 const changed=state.tab!==t;state.tab=t;
 TABS.forEach(x=>{const v=viewEl(x.id);if(v)v.classList.toggle('on',x.id===t)});
 renderTabs();setTimeout(hintTabs,50);
 if(!o.noHash)history.replaceState(null,'',t==='home'?(state.view==='favs'?'#favs':'#'+state.subject):'#'+t);
 if(!o.noScroll&&changed)window.scrollTo({top:0,behavior:'smooth'});
 const f=TABVIEW[t];if(f)f();
}
function applyTab(){setTab(state.tab,{noHash:true,noScroll:true})}
function chipRow(box,list,cur,pick){
 box.replaceChildren(...list.map(x=>el('button',{type:'button',class:'chip','aria-pressed':String(cur===x.id),onclick:()=>pick(x.id)},x.name)));
}
/* ---- أيام المذاكرة والاستمرارية ---- */
function localDay(d=new Date()){const x=new Date(d);x.setMinutes(x.getMinutes()-x.getTimezoneOffset());return x.toISOString().slice(0,10)}
function markDay(){const d=store.get('zy_days',[]),t=localDay();if(!d.includes(t)){d.push(t);store.set('zy_days',d.slice(-90))}}
function streak(){
 const d=new Set(store.get('zy_days',[]));let n=0,x=new Date();
 if(!d.has(localDay(x)))x.setDate(x.getDate()-1);
 while(d.has(localDay(x))){n++;x.setDate(x.getDate()-1)}
 return n;
}
function renderResume(){
 const b=$('resume');b.replaceChildren();
 const l=store.get('zy_last',null),m=l&&state.items.find(x=>keyOf(x)===String(l.id)&&x.published!==false);
 if(!m)return;
 b.append(el('div',{class:'ann',style:'background:var(--olive-l);border-color:var(--olive)'},el('h4',{style:'color:var(--link)'},'تابع من حيث توقفت'),el('p',{},m.title+' · '+subName(m.subject)),el('div',{class:'row',style:'margin-top:8px'},el('button',{class:'btn sm',type:'button',onclick:()=>openViewer(m)},'متابعة'))));
}
/* ---- المواعيد ---- */
const EVK={exam:'امتحان',assignment:'تسليم',lecture:'محاضرة',notice:'إعلان'},EVE={exam:'📝',assignment:'📌',lecture:'🎓',notice:'📣'};
const MON=['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
const evDays=e=>{const t=new Date();t.setHours(0,0,0,0);return Math.round((new Date(e.at.slice(0,10)+'T00:00:00')-t)/864e5)};
const evWhen=d=>d<0?'انتهى':d===0?'اليوم':d===1?'غداً':d===2?'بعد يومين':'بعد '+d+' أيام';
const evTime=e=>e.at.length>10?e.at.slice(11,16).replace(/^(\d\d):(\d\d)$/,(m,h,mi)=>(+h%12||12)+':'+mi+(+h<12?' ص':' م')):'';
async function loadEvents(){try{state.events=await api('/api/events')}catch{state.events=[]}}
function renderSoon(){
 const b=$('soon');b.replaceChildren();
 state.events.filter(e=>{const d=evDays(e);return d>=0&&d<=3}).slice(0,3).forEach(e=>b.append(el('div',{class:'ann'},el('h4',{},EVE[e.kind]+' '+evWhen(evDays(e))+': '+e.title),el('p',{},(e.subject?subName(e.subject):'للجميع')+(evTime(e)?' · '+evTime(e):'')),el('div',{class:'row',style:'margin-top:6px'},el('button',{class:'btn sm sec',type:'button',onclick:()=>setTab('events')},'كل المواعيد')))));
}
const ev={sub:'__all'};
function icsFor(e){
 const esc=s=>String(s||'').replace(/[\;,]/g,m=>'\\'+m).replace(/\n/g,'\\n'),ymd=e.at.slice(0,10).replace(/-/g,'');
 const dt=e.at.length>10?'DTSTART:'+ymd+'T'+e.at.slice(11,13)+e.at.slice(14,16)+'00':'DTSTART;VALUE=DATE:'+ymd;
 return['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//Taallam//AR','BEGIN:VEVENT','UID:zy'+e.id+'@taallam',dt,'SUMMARY:'+esc(EVK[e.kind]+': '+e.title),'DESCRIPTION:'+esc((e.subject?subName(e.subject)+'. ':'')+(e.note||'')),'BEGIN:VALARM','TRIGGER:-P1D','ACTION:DISPLAY','DESCRIPTION:تذكير','END:VALARM','END:VEVENT','END:VCALENDAR'].join('\r\n');
}
function dlIcs(e){const a=el('a',{href:URL.createObjectURL(new Blob([icsFor(e)],{type:'text/calendar'})),download:'event-'+e.id+'.ics'});document.body.append(a);a.click();a.remove();toast('أُضيف الموعد، افتح الملف ليُحفظ في تقويمك')}
async function renderEvents(){
 await loadEvents();renderSoon();
 chipRow($('evChips'),[{id:'__all',name:'الكل'},{id:'',name:'عام'},...SUBJECTS],ev.sub,v=>{ev.sub=v;renderEvents()});
 const body=$('evBody');body.replaceChildren();
 const rows=state.events.filter(e=>ev.sub==='__all'||e.subject===ev.sub);
 const up=rows.filter(e=>evDays(e)>=0),past=rows.filter(e=>evDays(e)<0).reverse();
 const card1=(e,i)=>{const d=evDays(e),dt=new Date(e.at.slice(0,10)+'T00:00:00');return el('div',{class:'ev'+(d>=0&&d<=3?' near':''),style:'animation-delay:'+Math.min(i,10)*50+'ms'},
  el('div',{class:'evd'},el('b',{},dt.getDate()),el('span',{},MON[dt.getMonth()])),
  el('div',{class:'go'},el('h3',{},EVE[e.kind]+' '+e.title),el('p',{},EVK[e.kind]+' · '+(e.subject?subName(e.subject):'للجميع')+(evTime(e)?' · '+evTime(e):'')+' · '+evWhen(d)),e.note?el('p',{},e.note):null),
  d>=0?el('button',{class:'btn sm sec',type:'button',onclick:()=>dlIcs(e)},'أضف لتقويمي'):null)};
 if(!up.length)body.append(el('div',{class:'empty'},'لا توجد مواعيد قادمة.'));
 up.forEach((e,i)=>body.append(card1(e,i)));
 if(past.length)body.append(el('details',{style:'margin-top:14px'},el('summary',{},'مواعيد انتهت ('+past.length+')'),...past.map(card1)));
}
/* ---- الأسئلة الشائعة ---- */
let faqT=null;
async function renderFaq(){
 const sel=$('faqSub');if(!sel.children.length)sel.replaceChildren(el('option',{value:''},'كل المواد'),...SUBJECTS.map(s=>el('option',{value:s.id},s.name)));
 const body=$('faqBody');
 try{
  const rows=await api('/api/faq?subject='+encodeURIComponent(sel.value)+'&q='+encodeURIComponent($('faqQ').value.trim()));
  body.replaceChildren();
  if(!rows.length){body.append(el('div',{class:'empty'},$('faqQ').value.trim()?'لا توجد نتائج.':'لا توجد أسئلة مُجاب عنها بعد. اسأل تحت أي درس ليجيبك الدكتور.'));return}
  rows.forEach((r,i)=>{const m=state.items.find(x=>x.id===r.material);body.append(el('div',{class:'qa',style:'margin-bottom:10px;animation:vin .4s backwards;animation-delay:'+Math.min(i,10)*40+'ms'},
   el('div',{class:'qn'},subName(r.subject)+' · '+r.title),el('div',{class:'qb'},el('b',{},'س: '),r.body),el('div',{class:'ans'},el('b',{},(r.answered_by||'الدكتور')+': '),r.answer),
   m?el('div',{class:'row',style:'margin-top:6px'},el('button',{class:'btn sm sec',type:'button',onclick:()=>openViewer(m)},'فتح الدرس')):null))});
 }catch{body.replaceChildren(el('div',{class:'empty'},'تعذّر التحميل.'))}
}
$('faqQ').addEventListener('input',()=>{clearTimeout(faqT);faqT=setTimeout(renderFaq,300)});
$('faqSub').addEventListener('change',renderFaq);
$('faqPrint').addEventListener('click',()=>window.print());
/* ---- الاختبارات القصيرة ---- */
const qz={sub:'',run:null};
async function renderQuiz(){
 if(qz.run)return;
 $('quizChips').hidden=false;
 chipRow($('quizChips'),[{id:'',name:'كل المواد'},...SUBJECTS],qz.sub,v=>{qz.sub=v;renderQuiz()});
 const body=$('quizBody');
 try{
  const list=await api('/api/quizzes'+(qz.sub?'?subject='+qz.sub:''));
  body.replaceChildren();
  if(!list.length){body.append(el('div',{class:'empty'},'لا توجد اختبارات بعد. سيضيفها الدكاترة قريباً.'));return}
  const g=el('div',{class:'grid anim'});
  list.forEach((z,i)=>{const best=store.get('zy_qz'+z.id,null);g.append(el('article',{class:'card',style:'--i:'+Math.min(i,10)},
   el('div',{class:'tags'},el('span',{class:'tag'},subName(z.subject)),best!=null?el('span',{class:'tag gold'},'أفضل نتيجة '+best+'%'):null),
   el('h3',{},z.title),el('p',{},z.count+' سؤال'+(z.plays?' · '+z.plays+' محاولة · المتوسط '+z.avg+'%':'')),
   el('div',{class:'row'},el('button',{class:'btn',type:'button',onclick:()=>startQuiz(z.id)},'ابدأ الاختبار'))))});
  body.append(g);
 }catch{body.replaceChildren(el('div',{class:'empty'},'تعذّر تحميل الاختبارات.'))}
}
async function startQuiz(id){
 try{const z=await api('/api/quizzes/'+id);qz.run={z,i:0,ans:[]};$('quizChips').hidden=true;window.scrollTo({top:0,behavior:'smooth'});drawQ()}catch(e){toast(e.message)}
}
function exitQuiz(){qz.run=null;renderQuiz()}
function drawQ(){
 const {z,i,ans}=qz.run,q=z.questions[i],n=z.questions.length,body=$('quizBody');
 body.replaceChildren(el('div',{class:'qz'},
  el('div',{class:'mhead'},el('b',{},z.title),el('button',{class:'btn sm sec',type:'button',onclick:exitQuiz},'خروج')),
  el('div',{class:'qbar'},el('span',{style:'width:'+(i/n*100)+'%'})),
  el('div',{class:'hint'},'السؤال '+(i+1)+' من '+n),
  el('div',{class:'qq'},q.q),
  ...q.options.map((o,k)=>el('button',{type:'button',class:'opt'+(ans[i]===k?' sel':''),style:'animation-delay:'+k*60+'ms',onclick:()=>{ans[i]=k;drawQ()}},o)),
  el('div',{class:'row',style:'margin-top:12px;justify-content:space-between'},
   el('button',{class:'btn sec',type:'button',disabled:i===0?'':null,onclick:()=>{qz.run.i--;drawQ()}},'السابق'),
   el('button',{class:'btn',type:'button',disabled:ans[i]==null?'':null,onclick:()=>i<n-1?(qz.run.i++,drawQ()):finishQuiz()},i<n-1?'التالي':'إنهاء وعرض النتيجة'))));
 body.querySelectorAll('button[disabled=""]').forEach(b=>{b.style.opacity='.5'});
 setTimeout(()=>{const f=body.querySelector('.qbar span');if(f)f.style.width=((i+1)/n*100)+'%'},30);
}
async function finishQuiz(){
 const {z,ans}=qz.run;
 try{
  const r=await api('/api/quizzes/'+z.id+'/submit',{method:'POST',body:JSON.stringify({answers:ans})});
  const pct=Math.round(r.score/r.total*100),best=store.get('zy_qz'+z.id,null);
  if(best==null||pct>best)store.set('zy_qz'+z.id,pct);markDay();
  const C=2*Math.PI*54,msg=pct>=90?'ممتاز! أنت متمكّن 🌟':pct>=70?'جيد جداً، استمر ✨':pct>=50?'جيد، راجع الأخطاء وأعد المحاولة':'تحتاج مراجعة، لا تيأس وأعد المحاولة ★';
  const svg=document.createElementNS('http://www.w3.org/2000/svg','svg');svg.setAttribute('viewBox','0 0 130 130');svg.setAttribute('width','150');svg.setAttribute('class','ring');
  svg.innerHTML='<circle class="bg" cx="65" cy="65" r="54"/><circle class="fg" cx="65" cy="65" r="54" transform="rotate(-90 65 65)" stroke-dasharray="'+C+'" stroke-dashoffset="'+C+'"/><text x="65" y="74" text-anchor="middle">0%</text>';
  const body=$('quizBody');
  body.replaceChildren(el('div',{class:'qz'},svg,el('h3',{style:'text-align:center;margin:4px 0'},r.score+' من '+r.total),el('p',{style:'text-align:center;color:var(--mut)'},msg),
   el('div',{class:'row',style:'justify-content:center;margin:10px 0'},el('button',{class:'btn',type:'button',onclick:()=>startQuiz(z.id)},'إعادة المحاولة'),el('button',{class:'btn sec',type:'button',onclick:exitQuiz},'كل الاختبارات')),
   el('h4',{},'مراجعة الإجابات'),
   ...z.questions.map((q,i)=>{const x=r.results[i];return el('div',{class:'rv '+(x.correct?'g':'b')},el('b',{},(i+1)+'. '+q.q),
    el('div',{class:'hint'},'إجابتك: '+(ans[i]!=null?q.options[ans[i]]:'—')+(x.correct?' ✓':'')),
    x.correct?null:el('div',{class:'hint',style:'color:#3d8b40;font-weight:700'},'الصحيحة: '+q.options[x.answer]),
    x.explain?el('div',{class:'hint'},'💡 '+x.explain):null)})));
  requestAnimationFrame(()=>setTimeout(()=>{
   svg.querySelector('.fg').setAttribute('stroke-dashoffset',String(C*(1-pct/100)));
   const t=svg.querySelector('text'),t0=performance.now();
   (function step(now){const p=Math.min(1,(now-t0)/1200);t.textContent=Math.round(pct*p)+'%';if(p<1)requestAnimationFrame(step)})(t0);
  },60));
 }catch(e){toast(e.message)}
}
/* ---- المصحف والمكتبة: ملفات PDF يرفعها المشرف ---- */
function renderQuran(){
 const b=$('quranBody');b.replaceChildren();
 const rows=state.items.filter(m=>m.subject==='library'&&m.published!==false);
 if(!rows.length){b.append(el('div',{class:'empty'},'لم يُضَف المصحف أو ملفات المكتبة بعد.'));return}
 const g=el('div',{class:'grid anim'});rows.forEach((m,i)=>g.append(card(m,i)));b.append(g);
}
const AR_NUM=n=>String(n).replace(/\d/g,d=>'٠١٢٣٤٥٦٧٨٩'[d]);
/* ---- الأذكار ---- */
const REF=(r)=>({ref:r});
const MORN=(ev)=>[
 {ref:'2:255',c:1,src:'آية الكرسي'},{ref:'112',c:3,src:'سورة الإخلاص'},{ref:'113',c:3,src:'سورة الفلق'},{ref:'114',c:3,src:'سورة الناس'},
 {t:ev?'أمسينا وأمسى الملك لله والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، رب أسألك خير ما في هذه الليلة وخير ما بعدها، وأعوذ بك من شر ما في هذه الليلة وشر ما بعدها، رب أعوذ بك من الكسل وسوء الكبر، رب أعوذ بك من عذاب في النار وعذاب في القبر':'أصبحنا وأصبح الملك لله والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، رب أسألك خير ما في هذا اليوم وخير ما بعده، وأعوذ بك من شر ما في هذا اليوم وشر ما بعده، رب أعوذ بك من الكسل وسوء الكبر، رب أعوذ بك من عذاب في النار وعذاب في القبر',c:1,src:'رواه مسلم'},
 {t:ev?'اللهم بك أمسينا وبك أصبحنا وبك نحيا وبك نموت وإليك المصير':'اللهم بك أصبحنا وبك أمسينا وبك نحيا وبك نموت وإليك النشور',c:1,src:'رواه الترمذي'},
 {t:'اللهم أنت ربي لا إله إلا أنت، خلقتني وأنا عبدك، وأنا على عهدك ووعدك ما استطعت، أعوذ بك من شر ما صنعت، أبوء لك بنعمتك علي، وأبوء بذنبي فاغفر لي فإنه لا يغفر الذنوب إلا أنت',c:1,src:'سيد الاستغفار، رواه البخاري'},
 {t:'اللهم عافني في بدني، اللهم عافني في سمعي، اللهم عافني في بصري، لا إله إلا أنت',c:3,src:'رواه أبو داود'},
 {t:'بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم',c:3,src:'رواه أبو داود والترمذي'},
 {t:'رضيت بالله رباً وبالإسلام ديناً وبمحمد صلى الله عليه وسلم نبياً',c:3,src:'رواه أبو داود'},
 {t:'يا حي يا قيوم برحمتك أستغيث، أصلح لي شأني كله، ولا تكلني إلى نفسي طرفة عين',c:1,src:'رواه الحاكم'},
 ...(ev?[{t:'أعوذ بكلمات الله التامات من شر ما خلق',c:3,src:'رواه مسلم'}]:[]),
 {t:'حسبي الله لا إله إلا هو عليه توكلت وهو رب العرش العظيم',c:7,src:'رواه أبو داود'},
 {t:'سبحان الله وبحمده',c:100,src:'متفق عليه'},
 {t:'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير',c:10,src:'متفق عليه'},
 {t:'أستغفر الله وأتوب إليه',c:100,src:'رواه مسلم'},
 {t:'اللهم صل وسلم على نبينا محمد',c:10,src:'ورد في فضل الصلاة على النبي ﷺ'}
];
const ADH=[
 {id:'m',em:'🌅',name:'أذكار الصباح',items:MORN(false)},
 {id:'e',em:'🌇',name:'أذكار المساء',items:MORN(true)},
 {id:'p',em:'🕋',name:'بعد الصلاة',items:[
  {t:'أستغفر الله',c:3},
  {t:'اللهم أنت السلام ومنك السلام، تباركت يا ذا الجلال والإكرام',c:1,src:'رواه مسلم'},
  {t:'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، اللهم لا مانع لما أعطيت ولا معطي لما منعت ولا ينفع ذا الجد منك الجد',c:1,src:'متفق عليه'},
  {t:'سبحان الله',c:33,src:'رواه مسلم'},{t:'الحمد لله',c:33,src:'رواه مسلم'},{t:'الله أكبر',c:33,src:'رواه مسلم'},
  {t:'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير',c:1,src:'تمام المئة، رواه مسلم'},
  {ref:'2:255',c:1,src:'آية الكرسي دبر كل صلاة'},{ref:'112',c:1,src:'الإخلاص'},{ref:'113',c:1,src:'الفلق'},{ref:'114',c:1,src:'الناس'}]},
 {id:'s',em:'🌙',name:'النوم والاستيقاظ',items:[
  {ref:'2:255',c:1,src:'آية الكرسي'},{ref:'2:285',c:1,src:'آخر آيتين من البقرة'},{ref:'2:286',c:1},
  {ref:'112',c:3,src:'الإخلاص'},{ref:'113',c:3,src:'الفلق'},{ref:'114',c:3,src:'الناس'},
  {t:'باسمك اللهم أموت وأحيا',c:1,src:'رواه البخاري'},
  {t:'اللهم قني عذابك يوم تبعث عبادك',c:3,src:'رواه أبو داود'},
  {t:'سبحان الله',c:33,src:'تسبيح فاطمة رضي الله عنها'},{t:'الحمد لله',c:33},{t:'الله أكبر',c:34},
  {t:'الحمد لله الذي أحيانا بعد ما أماتنا وإليه النشور',c:1,src:'عند الاستيقاظ، رواه البخاري'}]},
 {id:'st',em:'🎓',name:'للطالب',items:[
  {t:'رب زدني علماً',c:1,src:'سورة طه: 114'},
  {t:'رب اشرح لي صدري، ويسر لي أمري، واحلل عقدة من لساني، يفقهوا قولي',c:1,src:'سورة طه: 25-28'},
  {t:'اللهم انفعني بما علمتني، وعلمني ما ينفعني، وزدني علماً',c:1,src:'رواه الترمذي وابن ماجه'},
  {t:'اللهم لا سهل إلا ما جعلته سهلاً، وأنت تجعل الحزن إذا شئت سهلاً',c:1,src:'رواه ابن حبان'},
  {t:'حسبنا الله ونعم الوكيل',c:1,src:'سورة آل عمران: 173'}]},
 {id:'d',em:'🏠',name:'أذكار متفرقة',items:[
  {t:'بسم الله ولجنا، وبسم الله خرجنا، وعلى ربنا توكلنا',c:1,src:'دخول البيت، رواه أبو داود'},
  {t:'بسم الله، توكلت على الله، ولا حول ولا قوة إلا بالله',c:1,src:'الخروج من البيت، رواه أبو داود والترمذي'},
  {t:'بسم الله',c:1,src:'قبل الأكل'},
  {t:'الحمد لله الذي أطعمني هذا ورزقنيه من غير حول مني ولا قوة',c:1,src:'بعد الأكل، رواه أبو داود والترمذي'},
  {t:'اللهم افتح لي أبواب رحمتك',c:1,src:'دخول المسجد، رواه مسلم'},
  {t:'اللهم إني أسألك من فضلك',c:1,src:'الخروج من المسجد، رواه مسلم'},
  {t:'لا إله إلا الله العظيم الحليم، لا إله إلا الله رب العرش العظيم، لا إله إلا الله رب السماوات ورب الأرض ورب العرش الكريم',c:1,src:'دعاء الكرب، متفق عليه'}]}
];
const adh={cat:'m'};
const adhKey=()=>'zy_adh_'+localDay();
function renderAdhkar(){
 const all=[...ADH.map(c=>({id:c.id,name:c.em+' '+c.name})),{id:'tsb',name:'📿 المسبحة'},{id:'pt',name:'🕐 مواقيت الصلاة'}];
 chipRow($('adhChips'),all,adh.cat,v=>{adh.cat=v;renderAdhkar()});
 const b=$('adhkarBody');b.replaceChildren();
 if(adh.cat==='tsb')return drawTasbih(b);
 if(adh.cat==='pt')return drawPrayer(b);
 const cat=ADH.find(c=>c.id===adh.cat)||ADH[0];
 const st=store.get(adhKey(),{});
 const bar=el('div',{class:'prog'}),fill=el('span',{style:'width:0'});
 const upd=()=>{const tot=cat.items.length,dn=cat.items.filter((it,i)=>(st[cat.id+i]||0)>=it.c).length;bar.replaceChildren(el('div',{},'أنجزت '+dn+' من '+tot),el('div',{class:'tr'},fill));fill.style.width=Math.round(dn/tot*100)+'%'};
 b.append(bar);
 cat.items.forEach((it,i)=>{
  const key=cat.id+i,left=()=>Math.max(0,it.c-(st[key]||0));
  const txt=el('div',{class:'t'},it.t||('اقرأ '+(it.src||'')+' من مصحفك'));
  const btn=el('button',{type:'button',class:'cb'});
  const card=el('div',{class:'dk',style:'animation-delay:'+Math.min(i,10)*40+'ms'},txt,it.src?el('div',{class:'src'},it.src):null,el('div',{class:'row',style:'margin-top:8px'},btn,it.c>1?el('span',{class:'hint'},'التكرار: '+it.c):null));
  const draw=()=>{btn.textContent=left()?(it.c>1?'اضغط للعد · باقٍ '+left():'تم'):'✓ تم';card.classList.toggle('done',!left());upd()};
  btn.addEventListener('click',()=>{if(!left())return;st[key]=(st[key]||0)+1;store.set(adhKey(),st);navigator.vibrate&&navigator.vibrate(12);draw()});
  draw();b.append(card);
 });
 b.append(el('p',{class:'hint'},'النصوص مأخوذة من «حصن المسلم» حسب علمنا، ويُنصح بمراجعتها مع أحد أهل العلم. التقدّم يُحفظ على جهازك ويبدأ من جديد كل يوم.'));
}
function drawTasbih(b){
 const t=store.get('zy_tsb',{n:0,goal:33});
 const num=el('button',{type:'button',class:'tsb','aria-label':'عدّ'},String(t.n));
 const goal=el('select',{'aria-label':'الهدف',style:'width:auto'},...[33,99,100,1000,0].map(g=>el('option',{value:String(g)},g?'الهدف '+g:'بلا هدف')));goal.value=String(t.goal);
 const msg=el('div',{class:'hint',style:'text-align:center;min-height:20px'});
 num.addEventListener('click',()=>{t.n++;num.textContent=String(t.n);store.set('zy_tsb',t);navigator.vibrate&&navigator.vibrate(t.goal&&t.n%t.goal===0?[40,40,40]:10);msg.textContent=t.goal&&t.n%t.goal===0?'أتممت '+t.n+'، تقبّل الله منك':''});
 goal.addEventListener('change',()=>{t.goal=Number(goal.value);store.set('zy_tsb',t)});
 b.append(el('div',{style:'text-align:center'},num,msg,el('div',{class:'row',style:'justify-content:center'},goal,el('button',{class:'btn sec',type:'button',onclick:()=>{t.n=0;store.set('zy_tsb',t);num.textContent='0';msg.textContent=''}},'تصفير'))));
}
const CITIES=[['طرابلس','Tripoli'],['بنغازي','Benghazi'],['مصراتة','Misrata'],['سبها','Sabha'],['البيضاء','Bayda'],['طبرق','Tobruk'],['سرت','Sirte'],['الزاوية','Zawiya'],['زليتن','Zliten'],['الخمس','Khoms'],['درنة','Derna'],['أجدابيا','Ajdabiya']];
const PN={Fajr:'الفجر',Sunrise:'الشروق',Dhuhr:'الظهر',Asr:'العصر',Maghrib:'المغرب',Isha:'العشاء'};
async function drawPrayer(b){
 const city=store.get('zy_city','Tripoli');
 const sel=el('select',{'aria-label':'المدينة',style:'width:auto;margin-bottom:12px'},...CITIES.map(c=>el('option',{value:c[1]},c[0])));sel.value=city;
 sel.addEventListener('change',()=>{store.set('zy_city',sel.value);drawPrayer(b)});
 const box=el('div',{class:'empty'},'جارٍ تحميل المواقيت...');
 b.replaceChildren(sel,box);
 try{
  const r=await fetch('https://api.aladhan.com/v1/timingsByCity?city='+city+'&country=Libya&method=5');
  const T=(await r.json()).data.timings,now=new Date(),cur=now.getHours()*60+now.getMinutes();
  const keys=Object.keys(PN),mins=k=>{const [h,m]=T[k].split(' ')[0].split(':');return +h*60+ +m};
  const nx=keys.find(k=>mins(k)>cur)||'Fajr';
  const f12=s=>{const [h,m]=s.split(' ')[0].split(':');return (+h%12||12)+':'+m+(+h<12?' ص':' م')};
  const diff=(mins(nx)-cur+1440)%1440;
  box.replaceChildren(el('div',{class:'pt'},...keys.map(k=>el('div',{class:k===nx?'nx':''},el('span',{},PN[k]),el('b',{},f12(T[k]))))),el('p',{class:'hint',style:'margin-top:10px'},'الصلاة القادمة: '+PN[nx]+' بعد '+Math.floor(diff/60)+' ساعة و'+diff%60+' دقيقة. المواقيت تقريبية (طريقة الهيئة المصرية)، فتحقق من تقويم مسجدك.'));
  box.className='';
 }catch{box.textContent='تعذّر تحميل المواقيت. تأكد من الاتصال بالإنترنت.'}
}
/* ---- إدارة الاختبارات والمواعيد ---- */
function parseQuiz(text){
 const blocks=text.replace(/\r/g,'').split(/\n\s*\n/).map(x=>x.trim()).filter(Boolean);
 if(!blocks.length)throw new Error('اكتب سؤالاً واحداً على الأقل.');
 return blocks.map((bl,bi)=>{
  const lines=bl.split('\n').map(x=>x.trim()).filter(Boolean),q={q:'',options:[],answer:-1,explain:''};
  lines.forEach(l=>{
   if(/^[-*]/.test(l)){const o=l.replace(/^[-*]\s*/,'');if(l[0]==='*'){if(q.answer>=0)throw new Error('السؤال '+(bi+1)+': أكثر من إجابة صحيحة.');q.answer=q.options.length}q.options.push(o)}
   else if(/^شرح\s*[:：]/.test(l))q.explain=l.replace(/^شرح\s*[:：]\s*/,'');
   else if(!q.options.length)q.q+=(q.q?' ':'')+l;
  });
  if(!q.q)throw new Error('السؤال '+(bi+1)+': لا يوجد نص.');
  if(q.options.length<2)throw new Error('السؤال '+(bi+1)+': يلزم خياران على الأقل (كل خيار يبدأ بـ -).');
  if(q.answer<0)throw new Error('السؤال '+(bi+1)+': ضع * قبل الخيار الصحيح.');
  return q;
 });
}
$('zText').addEventListener('input',()=>{try{$('zHint').textContent='✓ '+parseQuiz($('zText').value).length+' سؤال جاهز'}catch(e){$('zHint').textContent=$('zText').value.trim()?e.message:''}});
$('zform').addEventListener('submit',async e=>{
 e.preventDefault();
 try{const qs=parseQuiz($('zText').value);await api('/api/quizzes',{method:'POST',body:JSON.stringify({subject:$('zSub').value,title:$('zTitle').value.trim(),questions:qs})});toast('تم نشر الاختبار');e.target.reset();$('zHint').textContent='';loadAdminExtras()}
 catch(err){toast(err.message)}
});
$('evform').addEventListener('submit',async e=>{
 e.preventDefault();
 const d=$('evDate').value,t=$('evTime').value;
 try{await api('/api/events',{method:'POST',body:JSON.stringify({subject:$('evSub').value,kind:$('evKind').value,title:$('evTitle').value.trim(),at:d+(t?'T'+t:''),note:$('evNote').value.trim()})});toast('تمت إضافة الموعد');e.target.reset();await loadEvents();renderSoon();loadAdminExtras()}
 catch(err){toast(err.message)}
});
async function loadAdminExtras(){
 const subs=manageable();if(!subs.length)return;
 const opts=subs.map(s=>el('option',{value:s.id},s.name));
 const zs=$('zSub'),zc=zs.value;zs.replaceChildren(...opts.map(o=>o.cloneNode(true)));if(subs.some(s=>s.id===zc))zs.value=zc;
 const es=$('evSub'),ec=es.value;es.replaceChildren(...(isAdmin()?[el('option',{value:''},'عام للجميع')]:[]),...opts);if([...es.options].some(o=>o.value===ec))es.value=ec;
 $('evKind').replaceChildren(...Object.entries(EVK).map(([v,t])=>el('option',{value:v},t)));
 await loadEvents();
 const el2=$('evList');el2.replaceChildren();
 state.events.filter(e=>e.subject===''?isAdmin():canMgr(e.subject)).forEach(e=>el2.append(el('div',{class:'mrow'},el('div',{},el('b',{},EVE[e.kind]+' '+e.title),' ',el('span',{class:'tag gray'},e.at.replace('T',' ')),' ',el('span',{class:'tag'},e.subject?subName(e.subject):'عام')),el('div',{class:'acts'},el('button',{class:'btn sm danger',type:'button',onclick:async()=>{if(!await ask('حذف هذا الموعد؟'))return;try{await api('/api/events/'+e.id,{method:'DELETE'});loadAdminExtras()}catch(x){toast(x.message)}}},'حذف')))));
 const zl=$('zList');zl.replaceChildren();
 try{(await api('/api/quizzes?all=1')).filter(z=>canMgr(z.subject)).forEach(z=>zl.append(el('div',{class:'mrow'},el('div',{},el('b',{},z.title),' ',el('span',{class:'tag gray'},subName(z.subject)),' ',el('span',{class:'tag'},z.count+' سؤال'),z.plays?el('span',{class:'tag gold'},' '+z.plays+' محاولة · '+z.avg+'%'):null,z.published?null:el('span',{class:'tag gold'},' مخفي')),
  el('div',{class:'acts'},el('button',{class:'btn sm sec',type:'button',onclick:async()=>{try{await api('/api/quizzes/'+z.id,{method:'PATCH',body:JSON.stringify({published:!z.published})});loadAdminExtras()}catch(x){toast(x.message)}}},z.published?'إخفاء':'نشر'),
  el('button',{class:'btn sm danger',type:'button',onclick:async()=>{if(!await ask('حذف هذا الاختبار نهائياً؟'))return;try{await api('/api/quizzes/'+z.id,{method:'DELETE'});loadAdminExtras()}catch(x){toast(x.message)}}},'حذف')))))}catch{}
}
const TABVIEW={hub:()=>renderHub(),tools:()=>renderTools(),board:()=>{stopChat();renderBoard()},reels:()=>renderReels(),quiz:renderQuiz,events:renderEvents,faq:renderFaq,quran:renderQuran,adhkar:renderAdhkar,admin:()=>{loadInbox();loadAdminExtras();setupBform()}};
/* ---- تثبيت التطبيق ---- */
let instEv=null;
window.addEventListener('beforeinstallprompt',e=>{e.preventDefault();instEv=e;$('instBtn').hidden=false});
$('instBtn').addEventListener('click',async()=>{if(!instEv)return;instEv.prompt();await instEv.userChoice.catch(()=>{});instEv=null;$('instBtn').hidden=true});
if('serviceWorker' in navigator)navigator.serviceWorker.register('/sw.js').catch(()=>{});
/* زر الرجوع في تطبيق الأندرويد */
(function(){const cap=window.Capacitor,App=cap&&cap.Plugins&&cap.Plugins.App;if(!App||!App.addListener)return;let last=0;
 App.addListener('backButton',()=>{
  const rv=document.querySelector('.rv .rx2');if(rv){rv.click();return}
  const dl=[...document.querySelectorAll('dialog[open]')].pop();if(dl){dl.close();return}
  const ov=document.querySelector('.maint:not(.gate)');if(ov&&ov.querySelector('form')){ov.remove();return}
  if(state.focus||hubStack.length){history.back();return}
  if(state.tab!=='hub'){setSec('');setTab('hub');renderHub();return}
  const n=Date.now();if(n-last<2000){if(confirm('هل أنت متأكد من الخروج الآن؟'))App.exitApp();last=0}else{last=n;toast('اضغط مرة أخرى للخروج')}
 })})();

const hideSplash=()=>{const s=$('splash');if(s){s.style.opacity=0;setTimeout(()=>s.remove(),500)}};setTimeout(hideSplash,1200);


/* ---- التشغيل ---- */
$('bellBtn').addEventListener('click',openBell);
$('bellClose').addEventListener('click',()=>$('bellDlg').close());
async function enablePush(){
 if(!('Notification' in window)||!('serviceWorker' in navigator)||!('PushManager' in window))throw new Error('متصفحك لا يدعم إشعارات الخلفية. على الآيفون ثبّت الموقع على الشاشة الرئيسية أولاً.');
 const r=await Notification.requestPermission();if(r!=='granted')throw new Error('لم يُسمح بالتنبيهات من إعدادات المتصفح.');
 const reg=await navigator.serviceWorker.ready,k=await api('/api/push/key');
 const raw=atob(k.key.replace(/-/g,'+').replace(/_/g,'/')),u8=Uint8Array.from(raw,c=>c.charCodeAt(0));
 const sub=(await reg.pushManager.getSubscription())||await reg.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:u8});
 await api('/api/push/sub',{method:'POST',body:JSON.stringify({endpoint:sub.endpoint})});store.set('zy_push',1);
}
$('bellBtn').addEventListener('click',()=>{if(!window.ZNative)return;setTimeout(()=>{const on=ZNative.enabled();$('bellPerm').hidden=on;$('bellPerm').textContent='تفعيل إشعارات التطبيق';$('bellHint').textContent=on?'الإشعارات مفعّلة ✓ تصلك أخبار المنصة والتطبيق مغلق (كل 15 دقيقة تقريباً).':'فعّل الإشعارات لتصلك أخبار المنصة والتطبيق مغلق.'},50)});
$('bellPerm').addEventListener('click',async()=>{if(window.ZNative){ZNative.request();$('bellHint').textContent='اسمح بالإشعارات من النافذة، أو من إعدادات التطبيق التي ستُفتح.';setTimeout(()=>{if(ZNative.enabled()){$('bellPerm').hidden=true;$('bellHint').textContent='تم التفعيل ✓'}},3000);return}try{await enablePush();$('bellHint').textContent='تم التفعيل ✓ ستصلك الإشعارات حتى والموقع مغلق (خلال دقيقة تقريباً من النشر).';$('bellPerm').hidden=true}catch(e){$('bellHint').textContent=e.message}});
if(store.get('zy_push',0)&&'serviceWorker' in navigator&&'PushManager' in window&&Notification.permission==='granted'){navigator.serviceWorker.ready.then(r=>r.pushManager.getSubscription()).then(s=>{if(s)api('/api/push/sub',{method:'POST',body:JSON.stringify({endpoint:s.endpoint})}).catch(()=>{})}).catch(()=>{})}
$('siteQr').addEventListener('click',()=>shareQR(location.origin+'/','منصة تعلّم'));
$('vQr').addEventListener('click',()=>{if(viewing)shareQR(location.origin+'/#'+viewing.subject+'/'+encodeURIComponent(keyOf(viewing)),viewing.title||'')});
$('qrClose').addEventListener('click',()=>$('qrDlg').close());
$('qrCopy').addEventListener('click',async()=>{try{await navigator.clipboard.writeText(qrCur.url);toast('تم نسخ الرابط')}catch{toast(qrCur.url)}});
$('qrShare').addEventListener('click',async()=>{try{if(navigator.share)await navigator.share({title:qrCur.title,url:qrCur.url});else{await navigator.clipboard.writeText(qrCur.url);toast('تم نسخ الرابط')}}catch{}});
$('qrSave').addEventListener('click',()=>{const a=document.createElement('a');a.href=$('qrCv').toDataURL('image/png');a.download='barcode.png';a.click()});
$('blkForm').addEventListener('submit',async e=>{e.preventDefault();const h=$('blkHint'),pv=$('blkPrev');pv.replaceChildren();h.textContent='جارٍ القراءة... قد يستغرق دقيقة';
 const body=(dry,pick)=>JSON.stringify({subject:$('blkSub').value,links:$('blkLinks').value,start:$('blkStart').value,every_hours:Number($('blkEvery').value),prefix:$('blkPre').value,reverse:$('blkRev').checked,dry,pick});
 try{const r=await api('/api/bulk',{method:'POST',body:body(true)});h.textContent='وُجد '+r.items.length+' عنصر. راجع الترتيب والمواعيد ثم أكّد:';
  pickPrev(pv,h,r.items,async pick=>{const d=await api('/api/bulk',{method:'POST',body:body(false,pick)});h.textContent='تمت جدولة '+d.count+' درس من '+d.first.replace('T',' ')+' إلى '+d.last.replace('T',' ');load()}) }
 catch(er){h.textContent=er.message}});
$('rlForm').addEventListener('submit',async e=>{e.preventDefault();const h=$('rlHint'),pv=$('rlPrev');pv.replaceChildren();h.textContent='جارٍ القراءة... قد يستغرق دقيقة';
 const body=(dry,pick)=>JSON.stringify({links:$('rlLinks').value,start:$('rlStart').value,every_hours:Number($('rlEvery').value),reverse:$('rlRev').checked,dry,pick});
 try{const r=await api('/api/reels/bulk',{method:'POST',body:body(true)});h.textContent='وُجد '+r.items.length+' ريل. راجع ثم أكّد:';
  pickPrev(pv,h,r.items,async pick=>{const d=await api('/api/reels/bulk',{method:'POST',body:body(false,pick)});h.textContent='تمت جدولة '+d.count+' ريل من '+d.first.replace('T',' ')+' إلى '+d.last.replace('T',' ')}) }
 catch(er){h.textContent=er.message}});
async function boot(){
 try{const ps=await api('/api/portal/places');ps.forEach(s=>s.c.forEach(p=>{const reg=(k,n,d)=>{const x=SUBJECTS.find(y=>y.id===k);if(x){x.sec=s.k;x.d=d}else SUBJECTS.push({id:k,name:n,sec:s.k,d:d})};if(p.sub)p.sub.forEach(q=>reg(q.k,q.n,''));else if(!p.k.startsWith('tab:'))reg(p.k,p.n,p.d)}))}catch{}
 route();
 try{Object.assign(caps,await api('/api/status'))}catch{}
 $('aiBtn').hidden=!caps.ai;$('aiMedia').hidden=!caps.aiMedia;$('aiMicB').hidden=!caps.aiAudio;$('vAi').hidden=!caps.ai;
 if(!caps.files){$('fFile').disabled=true;$('upHint').textContent='رفع الملفات غير مفعّل بعد، استخدم الرابط.'}
 try{state.user=(await api('/api/me')).user||null}catch{state.user=null}
 applyUser();
 if(!state.user&&!location.hash.startsWith('#invite=')&&!caps.maint){const pn=await portalGate();if(pn&&!location.hash)setTab('hub')}else if(!location.hash&&!location.search)setTab('hub')
 if(caps.maint&&!(state.user&&state.user.role==='admin')){document.body.append(el('div',{class:'maint'},el('div',{},el('div',{class:'mi'},'🛠'),el('h2',{},'المنصة تحت الصيانة'),el('p',{},'نعمل على تحسينها، نعود قريباً بإذن الله.'),el('button',{class:'ic',type:'button',onclick:()=>openAuth('login')},'دخول المشرف'))));return}
 const m=location.hash.match(/^#invite=([0-9a-f]{64})$/);
 if(m){
  inviteToken=m[1];
  try{const i=await api('/api/invite?token='+m[1]);openAuth('invite','الحساب: '+i.email)}catch(e){toast(e.message)}
 }else if(!state.user){
  if(caps.needsSetup)openAuth('setup','أول تشغيل: أدخل مفتاح الإعداد الذي وضعته في Cloudflare.');
 }
 load();
 pollNews(true);setInterval(()=>{if(!document.hidden)pollNews(false)},180000);document.addEventListener('visibilitychange',()=>{if(!document.hidden)pollNews(false)});setTimeout(hintTabs,600);
}
/* ===== v4: المكتبة، المراسلة، الأنماط ===== */
const SKINS={default:{n:'الافتراضي',c:'#4a5d23',t:null},royal:{n:'ملكي ذهبي',c:'#d4af37',t:'dark'},emerald:{n:'زمردي فاخر',c:'#0f6b4a',t:'light'},pearl:{n:'لؤلؤي',c:'#a67c2e',t:'light'},sepia:{n:'ورقي دافئ',c:'#f4ecd8',t:'light'},sea:{n:'بحري هادئ',c:'#0f766e',t:'light'},amoled:{n:'أسود عميق',c:'#000',t:'dark'},rose:{n:'وردي هادئ',c:'#be4b73',t:'light'},night:{n:'ليلي أزرق',c:'#1e2a5a',t:'dark'}};
function setSkin(k){if(!SKINS[k])k='default';const d=document.documentElement;if(k==='default')d.removeAttribute('data-skin');else d.dataset.skin=k;store.set('zy_skin',k);if(SKINS[k].t)setTheme(SKINS[k].t)}
function xSkins(){const g=el('div',{class:'skg'},...Object.entries(SKINS).map(([k,v])=>el('button',{type:'button',class:'sk','aria-pressed':String(store.get('zy_skin','default')===k),onclick:()=>{setSkin(k);g.querySelectorAll('.sk').forEach(b=>b.setAttribute('aria-pressed','false'));g.querySelector('[data-k="'+k+'"]').setAttribute('aria-pressed','true')},'data-k':k},el('i',{style:'background:'+v.c}),v.n)));
 const fs=el('input',{type:'range',min:'90',max:'130',step:'5',value:String(store.get('zy_fs',100)),'aria-label':'حجم الخط',oninput:()=>{store.set('zy_fs',+fs.value);document.documentElement.style.fontSize=fs.value+'%'}});
 xOv('🎨 المظهر والأنماط',el('div',{class:'vpad'},el('button',{class:'btn sec sm',type:'button',onclick:xNotif},'🔔 إعدادات الإشعارات والكتم'),el('p',{class:'vs'},'اختر نمط الألوان الذي يريح عينك.'),g,el('h3',{},'حجم الخط'),fs,el('p',{class:'hint'},'يُحفظ اختيارك على هذا الجهاز.')))}
const LIBX=[
{cat:'شيت',title:'شيت أحكام التجويد السريع',author:'مدمج في المنصة',tag:'تجويد',body:'النون الساكنة والتنوين:\n• الإظهار: عند حروف الحلق ء ه ع ح غ خ.\n• الإدغام بغنة: عند حروف «ينمو».\n• الإدغام بلا غنة: عند اللام والراء.\n• الإقلاب: عند الباء (تُقلب ميماً مخفاة مع غنة).\n• الإخفاء: عند باقي الحروف (15 حرفاً).\n\nالميم الساكنة:\n• إخفاء شفوي: عند الباء.\n• إدغام مثلين صغير: عند الميم.\n• إظهار شفوي: عند باقي الحروف.\n\nالمدود:\n• الطبيعي: حركتان.\n• المتصل: الهمزة بعد حرف المد في كلمة واحدة، وهو واجب.\n• المنفصل: الهمزة في كلمة بعد المد، وفيه خلاف بين الروايات (راجع رواية قارئك).\n• اللازم: سكون أصلي بعد المد، ست حركات.\n\nالغنة: صوت يخرج من الخيشوم مقدارها حركتان.'},
{cat:'شيت',title:'شيت أركان الإسلام والإيمان والإحسان',author:'مدمج في المنصة',tag:'عقيدة',body:'من حديث جبريل عليه السلام (رواه مسلم):\n\nأركان الإسلام خمسة: الشهادتان، إقام الصلاة، إيتاء الزكاة، صوم رمضان، حج البيت لمن استطاع.\n\nأركان الإيمان ستة: الإيمان بالله، وملائكته، وكتبه، ورسله، واليوم الآخر، والقدر خيره وشره.\n\nالإحسان: أن تعبد الله كأنك تراه، فإن لم تكن تراه فإنه يراك.'},
{cat:'شيت',title:'شيت مصطلح الحديث المختصر',author:'مدمج في المنصة',tag:'حديث',body:'شروط الحديث الصحيح خمسة: اتصال السند، عدالة الرواة، ضبطهم، عدم الشذوذ، عدم العلة القادحة.\n\nأقسام الحديث من حيث الوصول: متواتر، وآحاد (مشهور، عزيز، غريب).\n\nمن حيث القبول: صحيح، حسن، ضعيف.\n\nالمرفوع: ما أُضيف إلى النبي ﷺ. الموقوف: ما أُضيف إلى الصحابي. المقطوع: ما أُضيف إلى التابعي.\n\nتنبيه: الحكم على الأحاديث يرجع فيه إلى أهل العلم بالتخريج.'},
{cat:'شيت',title:'شيت طرق المذاكرة الفعالة',author:'مدمج في المنصة',tag:'مهارات',body:'1) الاسترجاع النشط: أغلق الكتاب واكتب ما تتذكره، ثم قارن.\n2) التكرار المتباعد: راجع بعد يوم ثم 3 أيام ثم أسبوع ثم شهر.\n3) طريقة بومودورو: 25 دقيقة تركيز و5 راحة، وبعد 4 جولات راحة أطول.\n4) طريقة فاينمان: اشرح الدرس بكلمات بسيطة كأنك تعلّم غيرك، وراجع مواضع التعثر.\n5) النوم الكافي قبل الاختبار أنفع من سهرة إضافية.\n6) ابدأ بالأصعب حين يكون ذهنك صافياً.'},
{cat:'ملخص',title:'ملخص آداب طالب العلم',author:'مدمج في المنصة',tag:'تزكية',body:'• الإخلاص وتصحيح النية.\n• تعظيم العلم وأهله وتوقير المعلم.\n• الصبر وعدم الاستعجال في التحصيل.\n• العمل بما تعلّمت، فالعلم يهتف بالعمل.\n• الحرص على الأقران الصالحين.\n• كثرة الدعاء: ﴿وقل رب زدني علماً﴾.'}];
const libFav=()=>store.get('zy_libfav',[]);
function libCover(t){let h=0;for(const c of t)h=(h*31+c.charCodeAt(0))%360;return 'linear-gradient(135deg,hsl('+h+',45%,32%),hsl('+((h+40)%360)+',50%,22%))'}
function libRead(it){const b=el('div',{class:'vpad'},el('h2',{class:'vt'},it.title),el('div',{class:'tags'},el('span',{class:'tag'},it.cat),it.tag?el('span',{class:'tag gray'},it.tag):null),el('div',{class:'libbody'},it.body),el('div',{class:'row'},el('button',{class:'btn sm',type:'button',onclick:()=>{navigator.clipboard&&navigator.clipboard.writeText(it.title+'\n\n'+it.body).then(()=>toast('نُسخ'))}},'📋 نسخ'),navigator.share?el('button',{class:'btn sec sm',type:'button',onclick:()=>navigator.share({title:it.title,text:it.body}).catch(()=>{})},'📤 مشاركة'):null));xOv('📚 '+it.cat,b)}
function pickPrev(pv,h,items,go){
 const boxes=items.map(()=>el('input',{type:'checkbox',checked:true})),cnt=el('span',{class:'hint'}),upd=()=>{cnt.textContent='المحدد: '+boxes.filter(b=>b.checked).length+' من '+boxes.length};
 boxes.forEach(b=>b.addEventListener('change',upd));upd();
 const all=v=>()=>{boxes.forEach(b=>b.checked=v);upd()};
 pv.replaceChildren(el('div',{class:'row'},el('button',{class:'btn sec sm',type:'button',onclick:all(true)},'تحديد الكل'),el('button',{class:'btn sec sm',type:'button',onclick:all(false)},'إلغاء التحديد'),cnt),
  el('ol',{class:'prev picklist'},...items.slice(0,300).map((x,i)=>el('li',{},el('label',{},boxes[i],' '+x.title+' — '+x.when.replace('T',' '))))),
  el('button',{class:'btn',type:'button',onclick:async()=>{const pick=boxes.map((b,i)=>b.checked?i:-1).filter(i=>i>=0);if(!pick.length){toast('حدد عنصراً واحداً على الأقل');return}try{h.textContent='جارٍ الجدولة...';await go(pick);pv.replaceChildren()}catch(er){h.textContent=er.message}}},'جدولة المحدد'))}
async function xSched(){
 const box=el('div',{class:'vpad'}),ov=xOv('📅 المجدولات',box);let it=[];
 const draw=()=>{const bx=it.map(()=>el('input',{type:'checkbox'})),KN={m:'درس',r:'ريل',p:'منشور'};
  const sel=v=>()=>bx.forEach(b=>b.checked=v);
  box.replaceChildren(it.length?el('div',{},el('div',{class:'row'},el('button',{class:'btn sec sm',type:'button',onclick:sel(true)},'تحديد الكل'),el('button',{class:'btn sec sm',type:'button',onclick:sel(false)},'إلغاء'),el('button',{class:'btn sm',style:'background:#dc2626',type:'button',onclick:async()=>{const ch=it.filter((x,i)=>bx[i].checked);if(!ch.length)return toast('حدد عناصر للحذف');if(!confirm('حذف '+ch.length+' من المجدولات؟'))return;try{await api('/api/sched/delete',{method:'POST',body:JSON.stringify({items:ch.map(x=>({k:x.k,id:x.id}))})});it=it.filter(x=>!ch.includes(x));draw();toast('تم الحذف')}catch(e){toast(e.message)}}},'🗑 حذف المحدد')),el('ol',{class:'prev picklist'},...it.map((x,i)=>el('li',{},el('label',{},bx[i],' ['+KN[x.k]+'] '+(x.title||'').slice(0,70)+' — '+x.at.replace('T',' ')))))):el('p',{class:'soon'},'لا توجد عناصر مجدولة.'))};
 try{it=(await api('/api/sched')).items}catch(e){}draw()}

function postEmbed(u){try{const x=new URL(u),h=x.hostname.replace(/^www\./,'');let m;
 if(h==='youtu.be')return 'https://www.youtube-nocookie.com/embed/'+x.pathname.slice(1);
 if(/youtube\.com$/.test(h)){m=x.pathname.match(/\/(?:shorts|embed|live)\/([\w-]{11})/);if(m)return 'https://www.youtube-nocookie.com/embed/'+m[1];if(x.searchParams.get('v'))return 'https://www.youtube-nocookie.com/embed/'+x.searchParams.get('v')}
 if(/facebook\.com$/.test(h))return 'https://www.facebook.com/plugins/post.php?show_text=true&width=500&href='+encodeURIComponent(u);
 if(/(^|\.)tiktok\.com$/.test(h)&&(m=x.pathname.match(/video\/(\d+)/)))return 'https://www.tiktok.com/embed/v2/'+m[1];
 if(/instagram\.com$/.test(h)&&(m=x.pathname.match(/\/(p|reel)\/([\w-]+)/)))return 'https://www.instagram.com/'+m[1]+'/'+m[2]+'/embed';
 if(/vimeo\.com$/.test(h)&&(m=x.pathname.match(/(\d+)/)))return 'https://player.vimeo.com/video/'+m[1];
 return u}catch(e){return null}}
function postRead(p){const em=p.url?postEmbed(p.url):null;
 const b=el('div',{class:'vpad'},el('h2',{class:'vt'},p.title),p.source?el('div',{class:'hint'},p.source+' · '+ago(p.created_at)):null,p.body?el('div',{class:'libbody'},p.body):null,
  em?el('iframe',{src:em,class:'pfr',loading:'lazy',allow:'encrypted-media; picture-in-picture; fullscreen',referrerpolicy:'no-referrer',sandbox:'allow-scripts allow-same-origin allow-presentation allow-popups-to-escape-sandbox'}):null,
  em?el('p',{class:'hint'},'يُعرض داخل التطبيق. إن لم يظهر المحتوى فالموقع الأصلي يمنع عرضه هنا.'):null);xOv('📰 منشور',b)}
async function xPosts(){
 const box=el('div',{class:'vpad'}),ov=xOv('📰 منشورات مفيدة',box);let d={items:[],manage:false};
 try{d=await api('/api/posts')}catch(e){}
 const list=el('div',{});
 const draw=()=>list.replaceChildren(...(d.items.length?d.items.map(p=>el('article',{class:'card pcard',onclick:()=>postRead(p)},el('b',{},p.title),p.body?el('p',{class:'hint'},p.body.slice(0,140)):null,el('div',{class:'hint'},(p.source?p.source+' · ':'')+ago(p.created_at)+(p.at?' · يظهر '+p.at.replace('T',' '):'')),p.url?el('span',{class:'tag gray'},'محتوى مرفق'):null)):[el('p',{class:'soon'},'لا منشورات بعد.')]));
 box.append(el('div',{class:'libhero'},el('h2',{},'منشورات مفيدة'),el('p',{},'منشورات ومقاطع نافعة تُنتقى وفق الضوابط الشرعية، وتُفتح داخل التطبيق.')),list);
 if(d.manage){const f={t:el('input',{placeholder:'العنوان',maxlength:'140'}),b:el('textarea',{rows:'3',placeholder:'النص (اختياري)',maxlength:'2000'}),u:el('input',{placeholder:'رابط https:// (يوتيوب، فيسبوك، تيك توك، إنستغرام...)',dir:'ltr'}),s:el('input',{placeholder:'المصدر (اختياري)',maxlength:'60'}),w:el('input',{type:'datetime-local','aria-label':'موعد الظهور'})};
  box.append(el('form',{class:'card composer',onsubmit:async e=>{e.preventDefault();try{await api('/api/posts',{method:'POST',body:JSON.stringify({title:f.t.value,body:f.b.value,url:f.u.value,source:f.s.value,start:f.w.value})});toast('أُضيف ✓');ov.remove();xPosts()}catch(er){toast(er.message)}}},el('b',{},'＋ منشور جديد'),f.t,f.b,f.u,f.s,el('label',{class:'hint'},'موعد الظهور (فارغ = الآن)'),f.w,el('button',{class:'btn',type:'submit'},'نشر / جدولة')))}
 draw()}
async function xLib(){
 const box=el('div',{class:'vpad'}),ov=xOv('📚 المكتبة',box);let data={items:[],cats:[],manage:false};
 try{const r=await api('/api/lib');data={items:r.items||[],cats:r.cats||[],manage:!!r.manage}}catch(e){}
 const all=[...LIBX.map((x,i)=>({...x,id:'x'+i,built:1})),...data.items.map(x=>({...x,id:String(x.id)}))],fav=new Set(libFav());
 let cat='الكل',q='',onlyFav=false;
 const list=el('div',{class:'libg'}),chips=el('div',{class:'chips'}),si=el('input',{type:'search',placeholder:'ابحث في المكتبة...','aria-label':'بحث',oninput:()=>{q=si.value.trim();draw()}});
 const cats=['الكل','⭐ المحفوظة',...new Set(all.map(x=>x.cat))];
 const draw=()=>{chips.replaceChildren(...cats.map(c=>el('button',{type:'button',class:'chip','aria-pressed':String((c==='⭐ المحفوظة')?onlyFav:(!onlyFav&&c===cat)),onclick:()=>{if(c==='⭐ المحفوظة'){onlyFav=!onlyFav}else{onlyFav=false;cat=c}draw()}},c)));
  const rs=all.filter(x=>(onlyFav?fav.has(x.id):(cat==='الكل'||x.cat===cat))&&(!q||(x.title+' '+(x.author||'')+' '+(x.descr||'')+' '+(x.tag||'')).includes(q)));
  list.replaceChildren(...(rs.length?rs.map(x=>el('article',{class:'libc'},el('div',{class:'libcv',style:'background:'+libCover(x.title)},el('span',{},x.cat),el('b',{},x.title)),el('div',{class:'libm'},x.author?el('div',{class:'hint'},x.author):null,x.descr?el('p',{},x.descr):null,x.tag?el('span',{class:'tag gray'},x.tag):null,
   el('div',{class:'row'},el('button',{class:'btn sm',type:'button',onclick:()=>x.built?libRead(x):window.open(x.url,'_blank','noopener')},x.built?'📖 قراءة':'فتح'),el('button',{class:'ic',type:'button','aria-label':'حفظ',onclick:()=>{fav.has(x.id)?fav.delete(x.id):fav.add(x.id);store.set('zy_libfav',[...fav]);draw()}},fav.has(x.id)?'⭐':'☆'),
   data.manage&&!x.built?el('button',{class:'ic',type:'button','aria-label':'حذف',onclick:async()=>{if(!confirm('حذف «'+x.title+'»؟'))return;try{await api('/api/lib/'+x.id,{method:'DELETE'});all.splice(all.indexOf(x),1);draw()}catch(e){toast(e.message)}}},'🗑'):null)))):[el('p',{class:'soon'},'لا نتائج.')]))};
 box.append(el('div',{class:'libhero'},el('h2',{},'مكتبة منصة تعلّم'),el('p',{},'كتب وشيتات وملخصات ومراجع مختارة، بحث سريع وحفظ للمفضلة.')),si,chips,list);
 if(data.manage){const f={cat:el('select',{},...(data.cats.length?data.cats:['كتاب']).map(c=>el('option',{},c))),title:el('input',{placeholder:'العنوان',maxlength:'120'}),author:el('input',{placeholder:'المؤلف / المصدر',maxlength:'80'}),descr:el('input',{placeholder:'وصف قصير',maxlength:'400'}),url:el('input',{placeholder:'رابط https:// أو ملف مرفوع',dir:'ltr'}),tag:el('input',{placeholder:'وسم (اختياري)',maxlength:'30'}),ft:el('input',{type:'checkbox'})};
  box.append(el('form',{class:'card composer',onsubmit:async e=>{e.preventDefault();try{await api('/api/lib',{method:'POST',body:JSON.stringify({cat:f.cat.value,title:f.title.value,author:f.author.value,descr:f.descr.value,url:f.url.value,tag:f.tag.value,featured:f.ft.checked})});toast('أُضيف ✓');ov.remove();xLib()}catch(er){toast(er.message)}}},el('b',{},'＋ إضافة إلى المكتبة'),f.cat,f.title,f.author,f.descr,f.url,f.tag,el('label',{class:'chk'},f.ft,' مميز (يظهر أولاً)'),el('button',{class:'btn',type:'submit'},'إضافة')))}
 draw()}
/* المراسلة */
let dmT=0;
function dmBubbles(box,items){box.replaceChildren(...items.map(m=>el('div',{class:'bub '+(m.mine?'u':'a')},(m.from_staff===(m.staffView?0:1)?'':'')+m.body,el('small',{class:'hint'},' '+ago(m.at)))));box.scrollTop=box.scrollHeight}
async function xDM(){
 const staff=isStaffU();clearInterval(dmT);
 const body=el('div',{class:'vpad'}),ov=xOv(staff?'💌 رسائل الطلبة':'💌 مراسلة المشرف',body,()=>clearInterval(dmT));
 const chat=async(to,tid,title)=>{const log=el('div',{class:'dmlog'}),inp=el('input',{placeholder:'اكتب رسالتك...',maxlength:'1000','aria-label':'الرسالة'});
  const load=async()=>{try{const r=staff?await api('/api/dm/thread?tid='+tid+'&to='+to):await api('/api/dm?cid='+getCid()+'&to='+to);dmBubbles(log,r.items.map(m=>({...m,mine:staff?!!m.from_staff:!m.from_staff,staffView:staff})))}catch(e){}};
  body.replaceChildren(el('button',{class:'btn sec sm',type:'button',onclick:()=>{clearInterval(dmT);home()}},'→ رجوع'),el('h3',{},title),log,el('form',{class:'row',onsubmit:async e=>{e.preventDefault();const t=inp.value.trim();if(!t)return;let n='';if(!staff){n=askName(false);if(!n)return}try{await api('/api/dm',{method:'POST',body:JSON.stringify(staff?{tid,to,body:t}:{cid:getCid(),name:n,to,body:t})});inp.value='';load()}catch(er){toast(er.message)}}},inp,el('button',{class:'btn',type:'submit'},'إرسال')),el('p',{class:'hint'},staff?'ردّك يصل للطالب في هذا الجهاز.':'المراسلة خاصة بينك وبين المشرف. التزم بالأدب.'));
  await load();clearInterval(dmT);dmT=setInterval(()=>{if(!document.hidden&&document.body.contains(ov))load();else if(!document.body.contains(ov))clearInterval(dmT)},8000)};
 const home=async()=>{
  if(staff){let r={items:[]};try{r=await api('/api/dm/threads')}catch(e){}
   body.replaceChildren(el('p',{class:'vs'},r.all?'أنت المشرف الأساسي: تظهر لك كل المحادثات.':'تظهر لك المحادثات الموجهة إليك.'),...(r.items.length?r.items.map(t=>el('button',{type:'button',class:'card dmrow',onclick:()=>chat(t.to,t.tid,t.name)},el('b',{},t.name),t.unread?el('span',{class:'tag'},t.unread+' جديد'):null,el('div',{class:'hint'},t.body+' · '+ago(t.at)))):[el('p',{class:'soon'},'لا رسائل بعد.')]));return}
  let st=[];try{st=await api('/api/dm/staff')}catch(e){}
  body.replaceChildren(el('p',{class:'vs'},'اختر المشرف الذي تريد مراسلته:'),...(st.length?st.map(s=>el('button',{type:'button',class:'card dmrow',onclick:()=>chat(s.k,'',s.name)},el('b',{},(s.main?'⭐ ':'')+s.name),el('div',{class:'hint'},s.main?'المشرف الأساسي':'مشرف'))):[el('p',{class:'soon'},'لا يوجد مشرفون حالياً.')]))};
 home()}
async function dmBadge(){try{let n=0;if(isStaffU())n=(await api('/api/dm/threads')).unread;else n=(await api('/api/dm?cid='+getCid())).unread;const b=document.getElementById('dmB');if(b){b.dataset.n=n;b.textContent='💌 المراسلة'+(n?' ('+n+')':'')}}catch(e){}}
const _ovw=openViewer;openViewer=function(m){try{store.set('zy_last',{k:keyOf(m)})}catch(e){}return _ovw.apply(this,arguments)};
function xNotif(){
 const body=el('div',{class:'vpad'}),mu=()=>store.get('zy_muted',[]).map(String);
 const sync=()=>{try{if(window.ZNative&&ZNative.setMuted)ZNative.setMuted(mu().join(','))}catch(e){}};
 try{if(window.ZNative&&ZNative.setCid)ZNative.setCid(getCid());if(ZNative.setName)ZNative.setName(myName()||'')}catch(e){}
 xOv('🔔 الإشعارات',body);
 body.append(el('p',{class:'vs'},'اكتم إشعارات قروب معيّن دون مغادرته.'));
 api('/api/groups?cid='+getCid()).then(gs=>{const mine=(gs||[]).filter(g=>g.my==='ok');body.append(...(mine.length?mine.map(g=>{const cb=el('input',{type:'checkbox',checked:mu().includes(String(g.id))});cb.addEventListener('change',()=>{let m=mu().filter(x=>x!==String(g.id));if(cb.checked)m.push(String(g.id));store.set('zy_muted',m);sync()});return el('label',{class:'card',style:'display:flex;gap:10px;align-items:center;padding:12px;margin-bottom:8px'},cb,el('b',{},g.name),el('span',{class:'hint'},' كتم'))}):[el('p',{class:'soon'},'لم تنضم لأي قروب بعد.')]))}).catch(()=>{});
}
/* ===== معلّم القرآن: يستمع لتلاوتك ويتتبعها ويصحح ===== */
const QN=[7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6];
const QSURA='الفاتحة البقرة آل_عمران النساء المائدة الأنعام الأعراف الأنفال التوبة يونس هود يوسف الرعد إبراهيم الحجر النحل الإسراء الكهف مريم طه الأنبياء الحج المؤمنون النور الفرقان الشعراء النمل القصص العنكبوت الروم لقمان السجدة الأحزاب سبأ فاطر يس الصافات ص الزمر غافر فصلت الشورى الزخرف الدخان الجاثية الأحقاف محمد الفتح الحجرات ق الذاريات الطور النجم القمر الرحمن الواقعة الحديد المجادلة الحشر الممتحنة الصف الجمعة المنافقون التغابن الطلاق التحريم الملك القلم الحاقة المعارج نوح الجن المزمل المدثر القيامة الإنسان المرسلات النبأ النازعات عبس التكوير الانفطار المطففين الانشقاق البروج الطارق الأعلى الغاشية الفجر البلد الشمس الليل الضحى الشرح التين العلق القدر البينة الزلزلة العاديات القارعة التكاثر العصر الهمزة الفيل قريش الماعون الكوثر الكافرون النصر المسد الإخلاص الفلق الناس'.split(' ').map(x=>x.replace('_',' '));
const TJN={ham_wasl:'همزة وصل',slnt:'حرف لا يُنطق',madda_normal:'مدّ طبيعي (حركتان)',madda_permissible:'مدّ جائز',madda_necessary:'مدّ لازم (6 حركات)',madda_obligatory:'مدّ واجب متصل',qlq:'قلقلة',ikhfa:'إخفاء',ikhfa_shafawi:'إخفاء شفوي',idgham_ghunnah:'إدغام بغنّة',idgham_wo_ghunnah:'إدغام بلا غنّة',idgham_mutajanisayn:'إدغام متجانسين',idgham_mutaqaribayn:'إدغام متقاربين',idgham_shafawi:'إدغام شفوي',iqlab:'إقلاب',ghunnah:'غنّة'};
const qNorm=t=>String(t||'').replace(/[ـً-ٰٟۖ-ۭ]/g,'').replace(/[أإآٱ]/g,'ا').replace(/ى/g,'ي').replace(/ة/g,'ه').replace(/ؤ/g,'و').replace(/ئ/g,'ي').replace(/[^ء-ي ]/g,' ').replace(/\s+/g,' ').trim();
function qLev(a,b){const m=a.length,n=b.length;if(!m)return n;if(!n)return m;let p=Array.from({length:n+1},(_,j)=>j);for(let i=1;i<=m;i++){const c=[i];for(let j=1;j<=n;j++)c[j]=Math.min(p[j]+1,c[j-1]+1,p[j-1]+(a[i-1]===b[j-1]?0:1));p=c}return p[n]}
const qFold=w=>w?w[0]+w.slice(1).replace(/[اويء]/g,''):w;
const qFold2=w=>qFold(w).replace(/[ثص]/g,'س').replace(/[ذظض]/g,'ز').replace(/ط/g,'ت').replace(/ق/g,'ك').replace(/ه$/,'');
const qSim=(a,b)=>{if(a===b)return true;const m=Math.min(a.length,b.length);if(m<2)return false;const x=qFold2(a),y=qFold2(b);if(x===y)return true;return m>=3&&(qLev(a,b)/Math.max(a.length,b.length)<=0.34||qLev(x,y)/Math.max(x.length,y.length,1)<=0.3)};
/* محاذاة الكلمات المتوقعة مع المسموعة (LCS مرن). يعيد حالة كل كلمة: ok / bad / wait */
function qAlign(exp,heard){const n=exp.length,m=heard.length,D=Array.from({length:n+1},()=>new Array(m+1).fill(0));
 for(let i=n-1;i>=0;i--)for(let j=m-1;j>=0;j--)D[i][j]=qSim(exp[i],heard[j])?D[i+1][j+1]+1:Math.max(D[i+1][j],D[i][j+1]);
 const st=new Array(n).fill('wait');let i=0,j=0,last=-1;
 while(i<n&&j<m){if(qSim(exp[i],heard[j])){st[i]='ok';last=i;i++;j++}else if(D[i+1][j]>=D[i][j+1])i++;else j++}
 for(let k=0;k<last;k++)if(st[k]==='wait'){let c=0;for(let q=k+1;q<n;q++)if(st[q]==='ok')c++;if(c>=2)st[k]='bad'}
 return st}
function qWords(h){let t=String(h||'').replace(/<span class=end>[^<]*<\/span>/g,'');const out=[];let cur='',open=null;const re=/<tajweed class=([\w_]+)>|<\/tajweed>|\s+|[^<\s]+/g;let m;
 while((m=re.exec(t))){const s=m[0];if(m[1]){open=m[1];cur+='<i class=tj-'+open+'>'}else if(s==='</tajweed>'){cur+='</i>';open=null}else if(/^\s+$/.test(s)){if(cur){if(open)cur+='</i>';out.push(cur);cur=open?'<i class=tj-'+open+'>':''}}else cur+=s}
 if(cur)out.push(open?cur+'</i>':cur);return out.filter(x=>qText(x).trim())}
const qText=w=>{const d=document.createElement('div');d.innerHTML=w;return d.textContent}; 
async function xQuranTeacher(){if(!document.getElementById('qfont')){const l=el('link',{id:'qfont',rel:'stylesheet',href:'https://fonts.googleapis.com/css2?family=Amiri+Quran&display=swap'});document.head.append(l)}
 const box=el('div',{class:'vpad'});xOv('🎓 معلّم القرآن',box,()=>{stop();try{lisA&&lisA.pause()}catch(e){}});
 let sura=Number(store.get('zy_qs',1)),ayat=[],idx=0,heard=[],words=[],norm=[],stream=null,on=false,segT=0,busy=0,aCtx=null,NSR=!!(window.ZNative&&ZNative.hasSpeech&&(()=>{try{return ZNative.hasSpeech()}catch(e){return false}})()),SR=window.SpeechRecognition||window.webkitSpeechRecognition||(NSR?1:0),mode=store.get('zy_qm',SR?'fast':'acc'),rec=null,prevAll=[],curW=[],liveBase=0,maxLv=0,hide=!!store.get('zy_qh',false),rep=new Set(),lisA=null,conf=new Set(),pcm=[],pcmN=0,proc=null,tmr=0,wdog=0,floor=0,allLive=()=>prevAll.concat(curW);
 if(!SR)mode='acc';
 const ss=el('select',{'aria-label':'السورة'},...QSURA.map((n,i)=>el('option',{value:i+1},(i+1)+'. '+n))),as=el('select',{'aria-label':'الآية'});ss.value=sura;
 const nz=el('div',{class:'hint',style:'color:#b45309;min-height:1.2em'}),view=el('div',{class:'qview mushaf',dir:'rtl'}),lvl=el('div',{class:'qlvl'},el('i',{})),heardEl=el('div',{class:'hint qheard'}),fixEl=el('div',{class:'qfix'}),stat=el('div',{class:'hint'},'اختر السورة ثم اضغط «ابدأ التسميع» وسمّع بصوت واضح.');
 const btn=el('button',{class:'btn',type:'button'},'🎙 ابدأ التسميع'),nx=el('button',{class:'btn sec sm',type:'button',onclick:()=>go(idx+1)},'التالية ›'),pv=el('button',{class:'btn sec sm',type:'button',onclick:()=>go(idx-1)},'‹ السابقة'),
  hb=el('button',{class:'btn sec sm',type:'button',onclick:()=>{hide=!hide;store.set('zy_qh',hide);hb.textContent=hide?'🔓 إظهار النص':'🔒 إخفاء للحفظ';draw(qAlignSt())}},hide?'🔓 إظهار النص':'🔒 إخفاء للحفظ'),
  pgb=el('button',{class:'btn sec sm',type:'button',onclick:()=>{const P=store.get('zy_qdone',{}),rows=Object.keys(P).map(Number).sort((a,b)=>a-b).map(k=>el('div',{class:'card',style:'margin:6px 0'},el('b',{},QSURA[k-1]),el('div',{class:'qlvl',style:'height:8px'},(()=>{const i=el('i',{});i.style.width=Math.min(100,P[k].length/(k===sura&&ayat.length?ayat.length:Math.max(P[k].length,QN[k-1]||P[k].length))*100)+'%';return i})()),el('span',{class:'hint'},P[k].length+(QN[k-1]?' / '+QN[k-1]:'')+' آية')));xOv('📊 تقدّمي',el('div',{class:'vpad'},rows.length?rows:el('p',{class:'hint'},'لم تُنجز آيات بعد. ابدأ التسميع وستظهر هنا.')))}},'📊 تقدّمي'),
  gl=el('button',{class:'btn sec sm',type:'button',onclick:()=>{const v=Number(prompt('هدفك اليومي (عدد الآيات):',store.get('zy_qgoal',10)));if(v>=1&&v<=500){store.set('zy_qgoal',Math.round(v));toast('تم ضبط الهدف')}}},'🎯 هدفي'),
  rv=el('button',{class:'btn sec sm',type:'button',onclick:()=>{const m=Object.entries(store.get('zy_qmist',{})).sort((a,b)=>b[1]-a[1]).slice(0,30),bx=el('div',{class:'vpad'},m.length?el('p',{class:'hint'},'الكلمات التي أخطأت فيها أكثر (للمراجعة):'):el('p',{class:'hint'},'لا أخطاء مسجّلة بعد.'),...m.map(([w,n])=>el('div',{class:'card',style:'display:flex;justify-content:space-between;font-size:1.3rem;font-family:Amiri Quran,serif'},el('span',{},w),el('span',{class:'hint'},'×'+n))),m.length?el('button',{class:'btn sec sm',type:'button',onclick:()=>{store.set('zy_qmist',{});toast('تم المسح')}},'مسح السجل'):null);xOv('📒 أخطائي',bx)}},'📒 أخطائي'),
  mb=el('button',{class:'btn sec sm',type:'button',onclick:()=>{if(!SR){toast('هذا الجهاز يدعم وضع الدقة فقط');return}stop();mode=mode==='fast'?'acc':'fast';store.set('zy_qm',mode);mb.textContent=mode==='fast'?'⚡ وضع السرعة':'🎯 وضع الدقة'}},mode==='fast'?'⚡ وضع السرعة':'🎯 وضع الدقة'),
  rs0=0,rs=el('select',{'aria-label':'القارئ',style:'width:auto'},...[...QREC].map(([v,n])=>el('option',{value:v},n))),
  lis=el('button',{class:'btn sec sm',type:'button',onclick:()=>{store.set('zy_qrc',rs.value);if(lisA&&lisA.src&&!lisA.ended){if(lisA.paused){lisA.play().catch(()=>{});lis.textContent='⏸ إيقاف مؤقت'}else{lisA.pause();lis.textContent='▶ متابعة'}return}(async()=>{try{const u=(await qUrls(rs.value,sura,ayat[idx].n))[0];if(u.n===0)toast('هذا القارئ متوفر كسورة كاملة فقط');lisA=new Audio(u.u);lisA.onended=()=>{lis.textContent='🔊 استمع للقارئ';lisA=null};lisA.play().catch(()=>toast('تعذّر تشغيل الصوت'));lis.textContent='⏸ إيقاف مؤقت'}catch(e){toast(e.message)}})()}},'🔊 استمع للقارئ');
 const legend=el('details',{class:'qleg'},el('summary',{},'دليل ألوان التجويد'),el('div',{},...Object.entries(TJN).map(([k,v])=>el('span',{class:'qk'},el('i',{class:'tj-'+k},'●'),' '+v))));
 const AR=n=>String(n).replace(/\d/g,d=>'٠١٢٣٤٥٦٧٨٩'[d]);
 const draw=(st)=>{if(!st)st=undefined;const nx0=st?st.findIndex(x=>x!=='ok'):-1,hd=el('div',{class:'qhead'},el('span',{},'سورة '+QSURA[sura-1]+' · '+AR(idx+1)+'/'+AR(ayat.length))),pg=[];
  for(let k=Math.max(0,idx-1);k<Math.min(ayat.length,idx+4);k++){if(k===idx){words.forEach((w,i)=>{const s=el('span',{class:'qw cur '+(st?st[i]:'wait')+(i===nx0?' nxt':''),onclick:()=>{s.classList.add('peek');const cl=[...new Set((w.match(/tj-([\w_]+)/g)||[]).map(c=>TJN[c.slice(3)]).filter(Boolean))];if(cl.length)toast(cl.join('، '))}});s.innerHTML=w;pg.push(s,' ')})}else{const s=el('span',{class:'qw dim'});s.innerHTML=qWords(ayat[k].h).join(' ');pg.push(s,' ')}
   pg.push(el('span',{class:'qend'},'\uFD3F'+AR(ayat[k].n)+'\uFD3E'),' ')}
  view.classList.toggle('qhide',hide);view.replaceChildren(hd,...(sura!==1&&sura!==9&&idx===0?[el('div',{class:'qbsm'},'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ')]:[]),el('div',{class:'qbody'},...pg));const c=view.querySelector('.cur');if(c&&c.scrollIntoView)c.scrollIntoView({block:'nearest'})};
 const load=async()=>{try{stat.textContent='جارٍ تحميل السورة...';ayat=await api('/api/quran/ayat?s='+sura);as.replaceChildren(...ayat.map((a,i)=>el('option',{value:i},'آية '+a.n)));idx=0;as.value=0;go(Number(store.get('zy_qp'+sura,0))||0);stat.textContent='جاهز. اضغط «ابدأ التسميع».'}catch(e){stat.textContent=e.message}};
 const go=i=>{if(!ayat.length)return;idx=Math.max(0,Math.min(ayat.length-1,i));store.set('zy_qp'+sura,idx);as.value=idx;words=qWords(ayat[idx].h);norm=words.map(w=>qNorm(qText(w)));heard=[];conf=new Set();liveBase=allLive().length;heardEl.textContent='';fixEl.replaceChildren();draw()};
 const day=()=>{const d=new Date().toISOString().slice(0,10),z=store.get('zy_qday',{d,n:0});if(z.d!==d){z.d=d;z.n=0}if(!doneA.has(sura+':'+idx)){doneA.add(sura+':'+idx);z.n++;{const P=store.get('zy_qdone',{}),a=P[sura]||[];if(!a.includes(ayat[idx].n)){a.push(ayat[idx].n);P[sura]=a;store.set('zy_qdone',P)}}store.set('zy_qday',z);const G=Number(store.get('zy_qgoal',10))||10;if(z.n===G){try{xConf()}catch(e){}toast('🎉 أتممت هدفك اليومي ('+G+' آيات)')}}return ' 🔥 '+z.n+'/'+(Number(store.get('zy_qgoal',10))||10)+' اليوم'},doneA=new Set();const qAlignSt=()=>{let l=-1;conf.forEach(i=>{if(i>l)l=i});return norm.map((_,i)=>conf.has(i)?'ok':'wait')};let shown=[];const apply=(W,whole)=>{W=W.slice();shown=W.slice(-14);let f=0;while(f<norm.length&&conf.has(f))f++;const lo=whole?0:Math.max(0,f-2),hi=whole?norm.length:Math.min(norm.length,f+16),sub=norm.slice(lo,hi);{const M=[];for(let i=0;i<W.length;i++){if(i+1<W.length&&!sub.some(e=>qSim(e,W[i]))&&sub.some(e=>qSim(e,W[i]+W[i+1]))){M.push(W[i]+W[i+1]);i++}else M.push(W[i])}W=M}const a=qAlign(sub,W);let n=0;a.forEach((x,i)=>{if(x==='ok'){conf.add(lo+i);n++}});upd();return n};
 const upd=()=>{let last=-1;conf.forEach(i=>{if(i>last)last=i});const st=norm.map((_,i)=>conf.has(i)?'ok':'wait');for(let k=0;k<last;k++)if(st[k]==='wait'){let c=0;for(let q=k+1;q<norm.length;q++)if(st[q]==='ok')c++;if(c>=2)st[k]='bad'}draw(st);const ok=st.filter(x=>x==='ok').length,bad=[];st.forEach((x,i)=>{if(x==='bad')bad.push(i)});
  heardEl.textContent='سمعتُ: '+shown.join(' ');
  bad.forEach(i=>{const k=sura+':'+ayat[idx].n+':'+i;if(!rep.has(k)){rep.add(k);const m=store.get('zy_qmist',{}),t=qText(words[i]);m[t]=(m[t]||0)+1;store.set('zy_qmist',m)}});
  fixEl.replaceChildren(...bad.map(i=>{const cl=(words[i].match(/tj-([\w_]+)/g)||[]).map(c=>TJN[c.slice(3)]).filter(Boolean);return el('div',{class:'qf'},el('b',{},'راجع: '),(()=>{const s=el('span',{class:'qw'});s.innerHTML=words[i];return s})(),cl.length?el('span',{class:'hint'},' — فيها: '+[...new Set(cl)].join('، ')):null)}));
  if(norm.length&&ok>=Math.ceil(norm.length*0.6)&&bad.length<=Math.floor(norm.length/8)){stat.textContent='✓ أحسنت! الآية صحيحة. ننتقل للتالية...'+day();if(idx<ayat.length-1)setTimeout(()=>{if(on)go(idx+1)},900)}else stat.textContent=bad.length?'يوجد '+bad.length+' كلمة تحتاج مراجعة (بالأحمر). أعد قراءتها.':'أكمل القراءة...'};
 const send=async blob=>{busy++;try{const fr=await new Promise((ok,no)=>{const f=new FileReader();f.onload=()=>ok(f.result);f.onerror=no;f.readAsDataURL(blob)});const r=await api('/api/quran/stt',{method:'POST',body:JSON.stringify({audio:fr,hint:norm.join(' ')})});const w=qNorm(r.text).split(' ').filter(Boolean),rel=w.filter(x=>norm.some(e=>qSim(e,x)));if(rel.length)apply(w);else if(w.length)heardEl.textContent='لم أتعرّف على الكلمات، اقرأ بوضوح وقرب الهاتف.'}catch(e){stat.textContent=e.message}busy--;};
 const seg=()=>{if(!on||!stream)return;let mr;try{mr=new MediaRecorder(stream,{audioBitsPerSecond:24000})}catch(e){stat.textContent='المتصفح لا يدعم التسجيل.';return stop()}const ch=[];mr.ondataavailable=e=>e.data.size&&ch.push(e.data);mr.onstop=()=>{const bl=new Blob(ch,{type:mr.mimeType||'audio/webm'});if(bl.size>1200&&maxLv>5)send(bl);maxLv=0};mr.start();segT=setTimeout(()=>{try{mr.stop()}catch(e){}seg()},3200)};
 function startNative(){on=true;btn.textContent='⏹ إيقاف';stat.textContent='⚡ أسمعك لحظيًا... اقرأ الآية.';
  window.__zsr=(t,fin)=>{if(!on)return;clearTimeout(wdog);const w=qNorm(t).split(' ').filter(Boolean);curW=w;apply(allLive().slice(liveBase),true);if(fin){prevAll=allLive();curW=[]}};
  window.__zlv=v=>{floor=floor===0?v:(v<floor?v:floor*0.99+v*0.01);nz.textContent=floor>3.5?'🔊 المكان صاخب، اقترب من الهاتف أو انتقل لمكان هادئ':'';lvl.firstChild.style.width=Math.max(0,Math.min(100,(v+2)*9))+'%'};
  window.__zsrErr=k=>{if(k==='perm'){stat.textContent='اسمح بالميكروفون ثم اضغط ابدأ من جديد.';stop()}else{stat.textContent='التعرّف اللحظي يحتاج إنترنت، تحوّلنا لوضع الدقة.';stop();mode='acc';mb.textContent='🎯 وضع الدقة';start()}};
  wdog=setTimeout(()=>{if(on&&!allLive().length){stat.textContent='لم يصل صوت، تحوّلنا لوضع الدقة.';stop();mode='acc';mb.textContent='🎯 وضع الدقة';start()}},7000);
  try{ZNative.listen()}catch(e){stop()}}
 function startFast(){if(NSR)return startNative();try{rec=new SR();rec.lang='ar-SA';rec.continuous=true;rec.interimResults=true;rec.maxAlternatives=1}catch(e){mode='acc';return start()}
  on=true;btn.textContent='⏹ إيقاف';stat.textContent='⚡ أسمعك لحظيًا... اقرأ الآية (إن لم يظهر شيء خلال ثوانٍ نتحول تلقائيًا).';
  rec.onresult=e=>{let t='';for(let i=0;i<e.results.length;i++)t+=' '+e.results[i][0].transcript;clearTimeout(wdog);curW=qNorm(t).split(' ').filter(Boolean);apply(allLive().slice(liveBase),true)};
  wdog=setTimeout(()=>{if(on&&!allLive().length){stat.textContent='التعرّف اللحظي لا يستجيب هنا، تحوّلنا لوضع الدقة.';stop();mode='acc';mb.textContent='🎯 وضع الدقة';start()}},5000);
  rec.onerror=e=>{if(e.error==='not-allowed'||e.error==='service-not-allowed'){stat.textContent='لم يُسمح بالميكروفون. فعّله من إعدادات الهاتف.';stop()}else if(e.error==='network'||e.error==='language-not-supported'){stat.textContent='التعرّف اللحظي غير متاح، تحوّلنا لوضع الدقة.';stop();mode='acc';mb.textContent='🎯 وضع الدقة';start()}};
  rec.onend=()=>{prevAll=allLive();curW=[];if(on){try{rec.start()}catch(e){}}};
  try{rec.start()}catch(e){stat.textContent='تعذّر بدء التعرّف.';stop()}}
 function wav(f32,sr){const o=new DataView(new ArrayBuffer(44+f32.length*2));const W=(p,t)=>{for(let i=0;i<t.length;i++)o.setUint8(p+i,t.charCodeAt(i))};W(0,'RIFF');o.setUint32(4,36+f32.length*2,true);W(8,'WAVEfmt ');o.setUint32(16,16,true);o.setUint16(20,1,true);o.setUint16(22,1,true);o.setUint32(24,sr,true);o.setUint32(28,sr*2,true);o.setUint16(32,2,true);o.setUint16(34,16,true);W(36,'data');o.setUint32(40,f32.length*2,true);for(let i=0;i<f32.length;i++){const v=Math.max(-1,Math.min(1,f32[i]));o.setInt16(44+i*2,v<0?v*32768:v*32767,true)}return new Blob([o],{type:'audio/wav'})}
 async function start(){if(lisA){lisA.pause();lisA=null;lis.textContent='🔊 استمع للقارئ'}if(mode==='fast'&&SR)return startFast();if(!navigator.mediaDevices){stat.textContent='هذا الجهاز لا يدعم التسجيل الصوتي.';return}try{stream=await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:true,noiseSuppression:true,channelCount:1}})}catch(e){stat.textContent='لم يُسمح بالميكروفون. فعّله من إعدادات الهاتف.';return}on=true;pcm=[];pcmN=0;
  const AC=window.AudioContext||window.webkitAudioContext,ac=new AC(),src=ac.createMediaStreamSource(stream),sr0=ac.sampleRate;aCtx=ac;proc=ac.createScriptProcessor(4096,1,1);const z=ac.createGain();z.gain.value=0;
  proc.onaudioprocess=e=>{const d=e.inputBuffer.getChannelData(0),c=new Float32Array(d);pcm.push(c);pcmN+=c.length;while(pcmN-pcm[0].length>sr0*4){pcmN-=pcm.shift().length}let s=0;for(let i=0;i<c.length;i+=8)s+=c[i]*c[i];const r=Math.sqrt(s/(c.length/8));const v=r*900;floor=floor===0?v:(v<floor?v:floor*0.995+v*0.005);lvl.firstChild.style.width=Math.min(100,v)+'%';maxLv=Math.max(maxLv,v);nz.textContent=floor>14?'🔊 المكان صاخب، اقترب من الهاتف أو انتقل لمكان هادئ':'';};
  const hp=ac.createBiquadFilter();hp.type='highpass';hp.frequency.value=120;const lp=ac.createBiquadFilter();lp.type='lowpass';lp.frequency.value=4200;src.connect(hp);hp.connect(lp);lp.connect(proc);proc.connect(z);floor=0;z.connect(ac.destination);
  btn.textContent='⏹ إيقاف';stat.textContent='🎙 أسمعك... اقرأ الآية.';
  tmr=setInterval(()=>{if(!on||busy||maxLv<Math.max(4,floor*2.2)||pcmN<sr0*1.2)return;maxLv=0;const all=new Float32Array(pcmN);let p=0;for(const c of pcm){all.set(c,p);p+=c.length}const k=Math.max(1,Math.round(sr0/16000)),n=Math.floor(all.length/k),o=new Float32Array(n);for(let i=0;i<n;i++){let a=0;for(let j=0;j<k;j++)a+=all[i*k+j];o[i]=a/k}let pk=0;for(let i=0;i<n;i++){const t=Math.abs(o[i]);if(t>pk)pk=t}if(pk>0.01){const g=Math.min(8,0.9/pk);for(let i=0;i<n;i++)o[i]*=g}send(wav(o,Math.round(sr0/k)))},1300)}
 function stop(){on=false;try{if(NSR)ZNative.stopListen()}catch(e){}try{if(rec){rec.onend=null;rec.stop();rec=null}}catch(e){}prevAll=allLive();curW=[];try{lvl.firstChild.style.width='0'}catch(e){}clearTimeout(segT);clearInterval(tmr);clearTimeout(wdog);try{proc&&proc.disconnect()}catch(e){}proc=null;try{aCtx&&aCtx.close()}catch(e){}aCtx=null;if(stream){stream.getTracks().forEach(t=>t.stop());stream=null}btn.textContent='🎙 ابدأ التسميع'}
 btn.onclick=()=>on?stop():start();
 ss.addEventListener('change',()=>{stop();sura=Number(ss.value);store.set('zy_qs',sura);load()});as.addEventListener('change',()=>{go(Number(as.value))});
 box.append(el('p',{class:'hint'},'يستمع المعلّم لتلاوتك، ويُظهر الآية بألوان التجويد، ويُبرز الكلمات التي تحتاج مراجعة. التفريغ الصوتي تقريبي، فاستعن بمعلّم مختص في أحكام المدّ والغنّة.'),el('div',{class:'row'},ss,as),view,lvl,nz,heardEl,fixEl,stat,el('div',{class:'row'},pv,btn,nx),el('div',{class:'row'},lis,rs,mb),el('div',{class:'row'},hb,rv,gl,pgb),legend);
 try{rs.value=store.get('zy_qrc','Alafasy_128kbps')||'Alafasy_128kbps'}catch(e){}
 load()}
/* ===== الصوتيات + آية اليوم ===== */
const QREC=[['bandar','بندر بليلة'],['Alafasy_128kbps','مشاري العفاسي'],['Husary_128kbps','الحصري'],['Minshawy_Murattal_128kbps','المنشاوي'],['Abdul_Basit_Murattal_192kbps','عبد الباسط'],['Hudhaify_128kbps','الحذيفي'],['Abdurrahmaan_As-Sudais_192kbps','السديس']];
async function qUrls(rec,s,a){if(rec==='bandar'){const r=await api('/api/quran/aud?s='+s+(a?'&a='+a:''));return r.map(x=>({n:x.n,u:x.u}))}
 const p=n=>String(n).padStart(3,'0'),A=a?[a]:Array.from({length:QN[s-1]},(_,i)=>i+1);return A.map(n=>({n,u:'https://everyayah.com/data/'+rec+'/'+p(s)+p(n)+'.mp3'}))}
function xAudio(){let list=[],i=0,au=new Audio(),on=false;au.preload='auto';
 const rs=el('select',{'aria-label':'القارئ'},...QREC.map(([v,n])=>el('option',{value:v},n))),ss=el('select',{'aria-label':'السورة'},...QSURA.map((n,k)=>el('option',{value:k+1},(k+1)+'. '+n))),info=el('div',{class:'hint',style:'text-align:center;min-height:1.4em'}),pb=el('button',{class:'btn',type:'button'},'▶ تشغيل السورة'),sp=el('select',{'aria-label':'السرعة',style:'width:auto'},...[['1','سرعة عادية'],['0.85','أبطأ'],['0.7','أبطأ جدًا'],['1.25','أسرع']].map(([v,n])=>el('option',{value:v},n)));
 try{rs.value=store.get('zy_arc','bandar');ss.value=store.get('zy_as',1)}catch(e){}
 const stop=()=>{on=false;try{au.pause()}catch(e){}pb.textContent='▶ تشغيل السورة'},rst=el('button',{class:'btn sec sm',type:'button',onclick:()=>{stop();i=0;info.textContent='تم الإيقاف'}},'⏹ إيقاف'),
  play=()=>{if(!on||i>=list.length){stop();if(i>=list.length)info.textContent='انتهت السورة، تقبّل الله.';return}au.src=list[i].u;au.playbackRate=Number(sp.value)||1;info.textContent=list[i].n?'الآية '+list[i].n+' من '+list.length:'تُشغَّل السورة كاملة...';au.play().catch(()=>{info.textContent='تعذّر تشغيل الصوت، تحقّق من الإنترنت.';stop()})};
 au.onended=()=>{i++;play()};
 pb.onclick=async()=>{if(on&&!au.paused){au.pause();pb.textContent='▶ متابعة';info.textContent='⏸ متوقّف مؤقتًا';return}if(on&&au.paused&&au.src){au.play().catch(()=>{});pb.textContent='⏸ إيقاف مؤقت';return}try{info.textContent='جارٍ التحميل...';store.set('zy_arc',rs.value);store.set('zy_as',ss.value);list=await qUrls(rs.value,Number(ss.value));i=0;on=true;pb.textContent='⏸ إيقاف مؤقت';play()}catch(e){info.textContent=e.message;stop()}};
 sp.onchange=()=>{au.playbackRate=Number(sp.value)||1};
 const nx=el('button',{class:'btn sec sm',type:'button',onclick:()=>{if(on){i=Math.min(list.length,i+1);play()}}},'التالية ›'),pv=el('button',{class:'btn sec sm',type:'button',onclick:()=>{if(on){i=Math.max(0,i-1);play()}}},'‹ السابقة');
 xOv('🎧 الصوتيات',el('div',{class:'vpad'},el('p',{class:'hint'},'استمع للقرآن مرتّلًا بصوت القارئ الذي تختار، آيةً آية مع التحكم بالسرعة.'),rs,ss,info,el('div',{class:'row'},pv,pb,nx),el('div',{class:'row'},rst,sp)),()=>{stop();au.src=''})}
const QOD=[[2,255],[2,286],[3,185],[13,28],[14,7],[17,80],[18,10],[20,25],[25,74],[39,53],[59,22],[65,3],[93,3],[94,5],[94,6],[2,152],[2,186],[29,69],[3,159],[9,51]];
async function xQod(box){try{const d=new Date(),k=Math.floor(d.getTime()/864e5)%QOD.length,[s,a]=QOD[k],r=await api('/api/quran/ayat?s='+s+'&a='+a);if(!r||!r[0])return;const v=el('div',{class:'qview mushaf',dir:'rtl',style:'font-size:1.35rem;line-height:2.2;max-height:none;margin:0'},el('div',{class:'qhead',style:'font-size:.95rem'},'آية اليوم · '+QSURA[s-1]+' · '+a));const t=el('div',{class:'qbody'});t.innerHTML=qWords(r[0].h).join(' ');v.append(t);const b=el('button',{class:'btn sec sm',type:'button',style:'margin-top:6px',onclick:()=>{const au=new Audio('https://everyayah.com/data/Alafasy_128kbps/'+String(s).padStart(3,'0')+String(a).padStart(3,'0')+'.mp3');au.play().catch(()=>toast('تعذّر تشغيل الصوت'))}},'🔊 استمع');box.replaceChildren(v,b)}catch(e){}}
/* ===== سؤال وجواب: اختبر نفسك في الشريعة (اختيار، صح/خطأ، أكمل، وصل) ===== */
const QZ=[
['العقيدة','mcq','كم عدد أركان الإيمان؟',['4','5','6','7'],2,'أركان الإيمان ستة: الإيمان بالله وملائكته وكتبه ورسله واليوم الآخر والقدر خيره وشره.'],
['العقيدة','mcq','من هو خاتم الأنبياء والمرسلين؟',['عيسى عليه السلام','محمد ﷺ','موسى عليه السلام','إبراهيم عليه السلام'],1,'محمد ﷺ هو خاتم الأنبياء، لا نبي بعده.'],
['العقيدة','tf','القرآن الكريم كلام الله تعالى.',null,true,'القرآن كلام الله منزَّل غير مخلوق، نزل به جبريل عليه السلام على النبي ﷺ.'],
['العقيدة','mcq','أيُّ الملائكة موكَّل بالوحي إلى الأنبياء؟',['ميكائيل','إسرافيل','جبريل','ملك الموت'],2,'جبريل عليه السلام هو الأمين على الوحي.'],
['العقيدة','match','صِل كل ملَك بمهمته',[['جبريل','الوحي'],['ميكائيل','القطر والنبات'],['إسرافيل','النفخ في الصور'],['ملك الموت','قبض الأرواح']],null,'هذه مهام معروفة للملائكة الكرام عليهم السلام.'],
['العقيدة','tf','الشرك بالله من أعظم الذنوب.',null,true,'الشرك أعظم الذنوب، ولا يغفره الله لمن مات عليه دون توبة.'],
['العقيدة','mcq','المصدر الثاني للتشريع بعد القرآن الكريم هو:',['القياس','السنة النبوية','العرف','الإجماع'],1,'السنة النبوية هي المصدر الثاني، وهي تبيّن القرآن وتفصّله.'],
['العقيدة','mcq','ما المقصود بالإجماع عند الفقهاء؟',['رأي عالم واحد','اتفاق مجتهدي الأمة على حكم شرعي','عادة الناس','قول الأغلبية في بلد'],1,'الإجماع: اتفاق المجتهدين من الأمة في عصر على حكم شرعي.'],
['الصلاة والطهارة','mcq','كم عدد الصلوات المفروضة في اليوم والليلة؟',['3','4','5','6'],2,'الصلوات المفروضة خمس: الفجر والظهر والعصر والمغرب والعشاء.'],
['الصلاة والطهارة','mcq','كم ركعة في صلاة الفجر؟',['2','3','4','5'],0,'الفجر ركعتان.'],
['الصلاة والطهارة','match','صِل كل صلاة بعدد ركعاتها المفروضة',[['الفجر','ركعتان'],['الظهر','أربع ركعات'],['المغرب','ثلاث ركعات'],['العشاء','أربع ركعات']],null,'الفجر 2، الظهر 4، العصر 4، المغرب 3، العشاء 4.'],
['الصلاة والطهارة','mcq','أول ما يُحاسَب عليه العبد يوم القيامة من عمله:',['الصيام','الصلاة','الزكاة','الحج'],1,'جاء في الحديث أن أول ما يحاسب عليه العبد من عمله الصلاة.'],
['الصلاة والطهارة','tf','يجوز للمسافر الجمع بين الظهر والعصر.',null,true,'من رخص السفر جمع الظهر مع العصر والمغرب مع العشاء.'],
['الصلاة والطهارة','mcq','أيٌّ مما يلي ينقض الوضوء؟',['قص الأظافر','شرب الماء','خروج الريح','أكل الخبز'],2,'خروج الريح من نواقض الوضوء المتفق عليها.'],
['الصلاة والطهارة','mcq','إلى أي جهة يتجه المسلم في صلاته؟',['بيت المقدس','المسجد النبوي','الكعبة المشرفة','أقرب مسجد'],2,'قبلة المسلمين الكعبة المشرفة.'],
['الصلاة والطهارة','tf','يُشرع التيمم عند فقد الماء أو العجز عن استعماله.',null,true,'التيمم بدل عن الوضوء والغسل عند عدم وجود الماء أو العجز عن استعماله.'],
['الصلاة والطهارة','mcq','كم ركعة في صلاة الجمعة؟',['2','3','4','6'],0,'صلاة الجمعة ركعتان بعد الخطبتين.'],
['الصلاة والطهارة','tf','قراءة الفاتحة ركن في كل ركعة من الصلاة.',null,true,'قراءة الفاتحة من أركان الصلاة في كل ركعة عند جمهور العلماء.'],
['الصيام والزكاة والحج','mcq','في أي شهر فُرض صيام المسلمين؟',['شعبان','رمضان','رجب','شوال'],1,'صيام شهر رمضان ركن من أركان الإسلام.'],
['الصيام والزكاة والحج','mcq','ما مقدار زكاة النقود إذا بلغت النصاب وحال عليها الحول؟',['1%','2.5%','5%','10%'],1,'زكاة النقود ربع العشر، أي 2.5%.'],
['الصيام والزكاة والحج','mcq','الركن الأعظم من أركان الحج:',['الطواف','السعي','الوقوف بعرفة','رمي الجمرات'],2,'قال ﷺ: «الحج عرفة».'],
['الصيام والزكاة والحج','match','صِل كل عبادة بما يخصها',[['الصوم','شهر رمضان'],['الحج','مكة المكرمة'],['الزكاة','النصاب وحولان الحول'],['الصلاة','خمس مرات يوميًا']],null,'لكل عبادة من أركان الإسلام زمانها أو مكانها أو شرطها.'],
['الصيام والزكاة والحج','tf','يبدأ شهر رمضان برؤية الهلال أو إتمام شعبان ثلاثين يومًا.',null,true,'هذا ما دلّت عليه السنة في إثبات دخول الشهر.'],
['الصيام والزكاة والحج','mcq','ليلة القدر تكون في شهر:',['شعبان','رمضان','ذي الحجة','محرم'],1,'ليلة القدر في رمضان، وتُطلب في العشر الأواخر.'],
['الصيام والزكاة والحج','mcq','تُخرج زكاة الفطر قبل:',['صلاة الظهر','صلاة العيد','نصف رمضان','غروب شمس العيد'],1,'السنة إخراجها قبل خروج الناس لصلاة العيد.'],
['السيرة','mcq','في أي بلد وُلد النبي ﷺ؟',['المدينة المنورة','الطائف','مكة المكرمة','القدس'],2,'وُلد ﷺ في مكة المكرمة.'],
['السيرة','mcq','إلى أي مدينة هاجر النبي ﷺ؟',['الحبشة','المدينة المنورة','الطائف','الشام'],1,'هاجر ﷺ إلى المدينة المنورة (يثرب).'],
['السيرة','mcq','أول الرجال إسلامًا:',['عمر بن الخطاب','عثمان بن عفان','أبو بكر الصديق','خالد بن الوليد'],2,'يُعدّ أبو بكر الصديق رضي الله عنه أول الرجال إسلامًا.'],
['السيرة','mcq','في أي غزوة انتصر المسلمون نصرهم الكبير الأول؟',['أحد','بدر','الخندق','حنين'],1,'غزوة بدر الكبرى في السنة الثانية للهجرة.'],
['السيرة','match','صِل كل صحابي بلقبه',[['أبو بكر','الصدّيق'],['عمر بن الخطاب','الفاروق'],['عثمان بن عفان','ذو النورين'],['خالد بن الوليد','سيف الله المسلول']],null,'ألقاب مشهورة لهؤلاء الصحابة رضي الله عنهم.'],
['السيرة','mcq','كم عدد الخلفاء الراشدين؟',['3','4','5','6'],1,'أبو بكر وعمر وعثمان وعلي رضي الله عنهم.'],
['السيرة','tf','وُلد النبي ﷺ في عام الفيل.',null,true,'هذا هو المشهور عند أهل السير.'],
['الأخلاق والآداب','mcq','قال ﷺ: «إنما الأعمال ...»',['بالنيات','بالخواتيم','بالأقوال','بالظاهر'],0,'حديث «إنما الأعمال بالنيات» أصل عظيم في الإخلاص.'],
['الأخلاق والآداب','mcq','ماذا يقول المسلم عند بدء الأكل؟',['الحمد لله','بسم الله','سبحان الله','لا إله إلا الله'],1,'يقول: بسم الله.'],
['الأخلاق والآداب','mcq','حكم بر الوالدين في الإسلام:',['مستحب','مباح','واجب','مكروه'],2,'بر الوالدين واجب، وعقوقهما من الكبائر.'],
['الأخلاق والآداب','tf','الغيبة: ذكرك أخاك بما يكره في غيبته.',null,true,'هكذا عرّفها النبي ﷺ، وهي محرمة.'],
['الأخلاق والآداب','mcq','قال ﷺ: «الدين ...»',['المعاملة','النصيحة','الصلاة','العلم'],1,'جاء في الحديث: «الدين النصيحة».'],
['الأخلاق والآداب','match','صِل كل ذكر بموضعه',[['بسم الله','بدء الأكل'],['الحمد لله','بعد العطاس'],['السلام عليكم','عند اللقاء'],['إن شاء الله','عند العزم على فعل في المستقبل']],null,'من أذكار وآداب المسلم اليومية.'],
['القرآن','mcq','كم عدد سور القرآن الكريم؟',['100','110','114','120'],2,'عدد السور 114 سورة.'],
['القرآن','mcq','أطول سورة في القرآن:',['آل عمران','النساء','البقرة','المائدة'],2,'سورة البقرة.'],
['القرآن','mcq','أقصر سورة في القرآن:',['الإخلاص','الكوثر','العصر','النصر'],1,'سورة الكوثر ثلاث آيات.'],
['القرآن','mcq','أعظم آية في القرآن الكريم:',['آية الكرسي','آية الدَّين','آخر البقرة','أول الفاتحة'],0,'جاء في الحديث أنها آية الكرسي.'],
['الفقه','mcq','كم عدد الأحكام التكليفية؟',['3','4','5','7'],2,'الواجب والمندوب والمباح والمكروه والمحرم.'],
['الفقه','mcq','أيٌّ من هذه ليس من أركان الإسلام؟',['الصلاة','الزكاة','الجهاد','الحج'],2,'أركان الإسلام خمسة: الشهادتان والصلاة والزكاة والصوم والحج.']
];
const H5=['واجب','مندوب (مستحب)','مباح','مكروه','محرّم'];
QZ.push(
['الأحكام الخمسة','mcq','ما حكم أداء الصلوات الخمس؟',H5,0,'الصلوات الخمس فرض عين على كل مسلم مكلف.'],
['الأحكام الخمسة','mcq','ما حكم الربا؟',H5,4,'الربا من كبائر الذنوب وهو محرّم.'],
['الأحكام الخمسة','mcq','ما حكم السواك عند الوضوء والصلاة؟',H5,1,'السواك سنة مستحبة مؤكدة.'],
['الأحكام الخمسة','mcq','ما حكم صوم يوم عيد الفطر؟',H5,4,'يحرم صوم يومي العيدين.'],
['الأحكام الخمسة','mcq','ما حكم صلاة الضحى؟',H5,1,'صلاة الضحى سنة مستحبة.'],
['الأحكام الخمسة','mcq','ما حكم شرب الماء البارد في الأصل؟',H5,2,'الأصل في الطيبات من المأكل والمشرب الإباحة.'],
['الأحكام الخمسة','mcq','ما حكم عقوق الوالدين؟',H5,4,'العقوق من الكبائر.'],
['الأحكام الخمسة','mcq','ما حكم قطيعة الرحم؟',H5,4,'قطيعة الرحم محرّمة وهي من الكبائر.'],
['الأحكام الخمسة','mcq','ما حكم إخراج الزكاة إذا بلغ المال النصاب وحال الحول؟',H5,0,'الزكاة ركن من أركان الإسلام.'],
['الأحكام الخمسة','mcq','ما حكم ركعتي سنة الفجر؟',H5,1,'هما من آكد السنن الرواتب.'],
['الأحكام الخمسة','mcq','ما حكم أكل لحم الخنزير؟',H5,4,'محرّم بنص القرآن.'],
['الأحكام الخمسة','mcq','ما حكم تعجيل الفطر عند غروب الشمس؟',H5,1,'يستحب تعجيل الفطر.'],
['الأحكام الخمسة','mcq','ما حكم الغيبة؟',H5,4,'الغيبة محرّمة.'],
['من أنا؟','mcq','أنا أول من أذّن في الإسلام، وكنت حبشيّ الأصل. من أنا؟',['بلال بن رباح','عمار بن ياسر','خباب بن الأرت','سلمان الفارسي'],0,'بلال بن رباح رضي الله عنه مؤذن النبي ﷺ.'],
['من أنا؟','mcq','لقّبني النبي ﷺ «أمين هذه الأمة». من أنا؟',['أبو عبيدة بن الجراح','سعد بن معاذ','الزبير بن العوام','طلحة بن عبيد الله'],0,'أبو عبيدة عامر بن الجراح رضي الله عنه.'],
['من أنا؟','mcq','أنا أول امرأة آمنت بالنبي ﷺ وأولى أمهات المؤمنين. من أنا؟',['عائشة','خديجة بنت خويلد','حفصة','أم سلمة'],1,'خديجة رضي الله عنها.'],
['من أنا؟','mcq','أنا الصحابي المكثر من رواية الحديث. من أنا؟',['أبو هريرة','عبد الله بن مسعود','أنس بن مالك','معاذ بن جبل'],0,'أبو هريرة رضي الله عنه أكثر الصحابة رواية للحديث.'],
['من أنا؟','mcq','أنا النبي الذي ابتلعه الحوت. من أنا؟',['يونس عليه السلام','أيوب عليه السلام','يوسف عليه السلام','هود عليه السلام'],0,'يونس عليه السلام.'],
['من أنا؟','mcq','أنا النبي الذي كلّمه الله تكليمًا. من أنا؟',['موسى عليه السلام','عيسى عليه السلام','نوح عليه السلام','داود عليه السلام'],0,'موسى عليه السلام كليم الله.'],
['من أنا؟','mcq','أنا الذي بنيتُ الكعبة مع ابني إسماعيل. من أنا؟',['إبراهيم عليه السلام','نوح عليه السلام','آدم عليه السلام','صالح عليه السلام'],0,'إبراهيم عليه السلام خليل الله.'],
['من أنا؟','mcq','أنا الصحابي الذي جمع القرآن في عهد أبي بكر بأمر منه. من أنا؟',['زيد بن ثابت','أبو ذر الغفاري','أبي بن كعب','جابر بن عبد الله'],0,'كُلّف زيد بن ثابت بجمع القرآن رضي الله عنه.'],
['ترتيب','order','رتّب أعمال الوضوء كما وردت في السنة',['النية','غسل الكفين','المضمضة والاستنشاق','غسل الوجه','غسل اليدين إلى المرفقين','مسح الرأس والأذنين','غسل الرجلين'],null,'هذا ترتيب الوضوء المعروف، والترتيب بين الفرائض واجب عند الجمهور.'],
['ترتيب','order','رتّب أعمال الصلاة',['تكبيرة الإحرام','قراءة الفاتحة','الركوع','السجود','التشهد الأخير','التسليم'],null,'هكذا يؤدي المصلي الركعة وما بعدها حتى السلام.'],
['ترتيب','order','رتّب أحداث السيرة زمنيًا',['الميلاد في مكة','نزول الوحي في غار حراء','الهجرة إلى المدينة','غزوة بدر','فتح مكة'],null,'الولادة ثم البعثة ثم الهجرة ثم بدر (2هـ) ثم الفتح (8هـ).'],
['ترتيب','order','رتّب الخلفاء الراشدين',['أبو بكر','عمر','عثمان','علي'],null,'رضي الله عنهم أجمعين.'],
['ترتيب','order','رتّب الأشهر الهجرية من أولها',['محرم','صفر','ربيع الأول','ربيع الآخر','جمادى الأولى'],null,'محرم أول شهور السنة الهجرية.'],
['ترتيب','order','رتّب مناسك الحج',['الإحرام','الوقوف بعرفة','المبيت بمزدلفة','رمي جمرة العقبة','طواف الإفاضة'],null,'هذا الترتيب الإجمالي لأعمال الحاج بعد الإحرام.'],
['السيرة','mcq','ما اسم والدة النبي ﷺ؟',['آمنة بنت وهب','فاطمة بنت أسد','خديجة بنت خويلد','حليمة السعدية'],0,'آمنة بنت وهب.'],
['السيرة','mcq','في أي غار نزل الوحي لأول مرة؟',['غار ثور','غار حراء','غار أحد','غار الطائف'],1,'غار حراء.'],
['السيرة','mcq','كم كان عمر النبي ﷺ عند نزول الوحي؟',['30 سنة','35 سنة','40 سنة','45 سنة'],2,'بُعث ﷺ على رأس الأربعين.'],
['السيرة','mcq','كم سنة أقام النبي ﷺ يدعو في مكة قبل الهجرة؟',['10','13','15','20'],1,'ثلاث عشرة سنة بعد البعثة.'],
['السيرة','mcq','في أي سنة هجرية كان فتح مكة؟',['6هـ','7هـ','8هـ','10هـ'],2,'فتح مكة في رمضان سنة 8هـ.'],
['السيرة','mcq','ما اسم ناقة النبي ﷺ المشهورة؟',['القصواء','العضباء الكبرى','الجدعاء','السريعة'],0,'القصواء.'],
['السيرة','mcq','أول مسجد بُني في الإسلام بعد الهجرة:',['المسجد النبوي','مسجد قباء','المسجد الأقصى','مسجد القبلتين'],1,'مسجد قباء.'],
['السيرة','match','صِل كل غزوة بسنتها',[['بدر','2هـ'],['أحد','3هـ'],['الخندق','5هـ'],['فتح مكة','8هـ']],null,'التواريخ الهجرية المشهورة للغزوات.'],
['السيرة','match','صِل كل نبي بصفته',[['إبراهيم','خليل الله'],['موسى','كليم الله'],['محمد ﷺ','خاتم النبيين'],['نوح','أول رسول إلى أهل الأرض']],null,'أوصاف جاءت بها النصوص.'],
['السيرة','match','صِل كل كتاب بمن أُنزل عليه',[['التوراة','موسى'],['الإنجيل','عيسى'],['الزبور','داود'],['القرآن','محمد ﷺ']],null,'الكتب السماوية التي ذُكرت في القرآن.'],
['القرآن','mcq','كم عدد أجزاء القرآن الكريم؟',['20','25','30','40'],2,'ثلاثون جزءًا.'],
['القرآن','mcq','السورة التي لا تبدأ بالبسملة:',['التوبة','الأنفال','يونس','هود'],0,'سورة التوبة.'],
['القرآن','mcq','المعوّذتان هما:',['الإخلاص والفلق','الفلق والناس','الناس والكافرون','الكوثر والفلق'],1,'سورتا الفلق والناس.'],
['القرآن','mcq','أول ما نزل من القرآن الكريم:',['صدر سورة العلق','صدر سورة المدثر','الفاتحة','سورة الإخلاص'],0,'«اقرأ باسم ربك الذي خلق».'],
['القرآن','mcq','السورة التي تعدل ثلث القرآن:',['الإخلاص','الكافرون','الفلق','الكوثر'],0,'جاء ذلك في الحديث الصحيح.'],
['القرآن','mcq','أطول آية في القرآن هي آية:',['الكرسي','الدَّين','النور','الصيام'],1,'آية الدَّين في سورة البقرة.'],
['القرآن','match','صِل كل سورة بما اشتهرت به',[['البقرة','أطول سورة'],['الكوثر','أقصر سورة'],['الإخلاص','تعدل ثلث القرآن'],['الفاتحة','أم الكتاب']],null,'من خصائص هذه السور.'],
['الصيام والزكاة والحج','mcq','كم عدد أشواط الطواف؟',['5','6','7','9'],2,'سبعة أشواط، وكذلك السعي.'],
['الصيام والزكاة والحج','mcq','أي مما يلي ليس من الأشهر الحُرُم؟',['رجب','محرم','شعبان','ذو القعدة'],2,'الأشهر الحرم: ذو القعدة وذو الحجة ومحرم ورجب.'],
['الصيام والزكاة والحج','mcq','في أي يوم يكون الوقوف بعرفة؟',['الثامن من ذي الحجة','التاسع من ذي الحجة','العاشر من ذي الحجة','الحادي عشر'],1,'اليوم التاسع من ذي الحجة.'],
['الصيام والزكاة والحج','mcq','كم عدد أيام التشريق؟',['يومان','ثلاثة','أربعة','خمسة'],1,'الحادي عشر والثاني عشر والثالث عشر من ذي الحجة.'],
['الصيام والزكاة والحج','mcq','ما الذي يُفطر الصائم؟',['الأكل والشرب عمدًا','السواك','شم الطيب','الاغتسال'],0,'الأكل والشرب عمدًا من المفطرات.'],
['الصيام والزكاة والحج','match','صِل كل شهر بمناسبته',[['رمضان','الصيام'],['ذو الحجة','الحج'],['شوال','عيد الفطر'],['محرم','يوم عاشوراء']],null,'مناسبات إسلامية معروفة.'],
['الصلاة والطهارة','tf','تُصلّى صلاة العصر جهرًا.',null,false,'العصر سرّية: يُسرّ فيها بالقراءة.'],
['الصلاة والطهارة','tf','يسجد المصلي على سبعة أعضاء.',null,true,'الجبهة مع الأنف، واليدان، والركبتان، وأطراف القدمين.'],
['الصلاة والطهارة','tf','تصح الصلاة بغير وضوء.',null,false,'الطهارة شرط لصحة الصلاة.'],
['الصلاة والطهارة','tf','يُشرع الأذان للصلوات المفروضة.',null,true,'الأذان للصلوات الخمس المفروضة.'],
['الصلاة والطهارة','mcq','الصلاة الوسطى المنصوص عليها هي صلاة:',['الظهر','العصر','المغرب','العشاء'],1,'ثبت في الحديث أنها العصر.'],
['الصيام والزكاة والحج','tf','يجوز للحائض أن تصوم رمضان.',null,false,'الحائض تفطر وتقضي ما فاتها بعد الطهر.'],
['الأخلاق والآداب','tf','الصدقة تطفئ الخطيئة كما يطفئ الماء النار.',null,true,'ثبت ذلك في الحديث.'],
['الأخلاق والآداب','mcq','قال ﷺ: «من لا يرحم لا ...»',['يُرحم','يُعطى','يُحَب','يُقرَّب'],0,'«من لا يَرحم لا يُرحم».'],
['الأخلاق والآداب','mcq','قال ﷺ: «تبسّمك في وجه أخيك ...»',['صدقة','غيبة','تكلّف','عادة'],0,'«تبسمك في وجه أخيك صدقة».'],
['العقيدة','mcq','أول رسول أُرسل إلى أهل الأرض:',['آدم','نوح','إبراهيم','هود'],1,'نوح عليه السلام.'],
['العقيدة','mcq','الكتاب الذي أُنزل على عيسى عليه السلام:',['التوراة','الزبور','الإنجيل','الصحف'],2,'الإنجيل.'],
['العقيدة','mcq','ما أول ركن من أركان الإسلام؟',['الصلاة','الشهادتان','الزكاة','الصوم'],1,'الشهادتان.'],
['العقيدة','tf','الجنة والنار مخلوقتان موجودتان الآن عند أهل السنة.',null,true,'هذا قول أهل السنة والجماعة.'],
['الفقه','mcq','النصاب الشائع لزكاة الذهب بوزن:',['50 جرامًا','85 جرامًا','100 جرام','200 جرام'],1,'نحو 85 جرامًا من الذهب الخالص.'],
['الفقه','mcq','أي مما يلي من الأحكام الوضعية؟',['السبب والشرط والمانع','الواجب','المباح','المحرم'],0,'الحكم الوضعي: السبب والشرط والمانع والصحة والبطلان.']
);
function xQuiz(){const S=store.get('zy_qz',{best:0,played:0,wrong:[],combo:0}),cats=['منوّعة',...new Set(QZ.map(q=>q[0]))],ico={'منوّعة':'≡','الأحكام الخمسة':'⚖','من أنا؟':'❓','ترتيب':'🔢','القرآن':'📖','السيرة':'🕌','العقيدة':'🌙','الصلاة والطهارة':'💧','الصيام والزكاة والحج':'🕋','الأخلاق والآداب':'🌿','الفقه':'📚'},sh=a=>a.map(x=>[Math.random(),x]).sort((a,b)=>a[0]-b[0]).map(x=>x[1]);
 let timed=!!store.get('zy_qt',false);const box=el('div',{class:'vpad'});let tk=0;
 const menu=()=>{clearInterval(tk);const tg=el('label',{class:'card',style:'display:flex;gap:10px;align-items:center;margin:6px 0'},(()=>{const c=el('input',{type:'checkbox'});c.checked=timed;c.onchange=()=>{timed=c.checked;store.set('zy_qt',timed)};return c})(),el('b',{},'⏱ تحدّي السرعة'),el('span',{class:'hint'},'20 ثانية لكل سؤال'));
  box.replaceChildren(el('p',{class:'hint'},'عدد الأسئلة '+QZ.length+' بأنواع: اختيار، صح أو خطأ، وصل، ترتيب، الأحكام الخمسة، من أنا؟ · 🏆 أفضل نتيجة: '+(S.best||0)+'/10 · لُعب: '+(S.played||0)),tg,...cats.map(c=>el('button',{class:'btn sec',type:'button',style:'margin:4px 0;width:100%;text-align:right',onclick:()=>start(c)},(ico[c]||'📖')+' '+c+(c==='منوّعة'?'':' ('+QZ.filter(q=>q[0]===c).length+')'))),S.wrong&&S.wrong.length?el('button',{class:'btn',type:'button',style:'margin-top:8px;width:100%',onclick:()=>start('الأخطاء')},'🔁 أعد أسئلة أخطائي ('+S.wrong.length+')'):null)};
 function start(c){const all=QZ.map((q,i)=>i);let pool=c==='منوّعة'?all:c==='الأخطاء'?S.wrong.slice():all.filter(i=>QZ[i][0]===c);const ids=sh(pool).slice(0,10);let k=0,score=0,combo=0,maxC=0;const wrong=[];
  const done=()=>{clearInterval(tk);S.played=(S.played||0)+1;S.best=Math.max(S.best||0,score);S.wrong=[...new Set([...(c==='الأخطاء'?S.wrong.filter(i=>wrong.includes(i)):S.wrong),...wrong])].slice(-60);store.set('zy_qz',S);const top=score>=ids.length*0.8;if(top){try{xConf()}catch(e){}}
   box.replaceChildren(el('div',{style:'text-align:center;font-size:56px'},top?'🏆':score>=ids.length/2?'⭐':'📚'),el('h3',{style:'text-align:center'},'نتيجتك: '+score+' / '+ids.length),el('p',{class:'hint',style:'text-align:center'},(top?'ما شاء الله! تبارك الله.':score>=ids.length/2?'جيد، راجع ما أخطأت فيه.':'لا بأس، العلم بالتكرار. أعد المحاولة.')+' · أطول سلسلة صحيحة: '+maxC),el('button',{class:'btn',type:'button',style:'width:100%',onclick:menu},'القائمة'))};
  const next=()=>{clearInterval(tk);if(k>=ids.length)return done();const id=ids[k],[cat,t,q,o,a,ex]=QZ[id],bar=el('div',{class:'qlvl'},el('i',{})),tm=el('span',{class:'hint'},'');bar.firstChild.style.width=(k/ids.length*100)+'%';
   const fb=el('div',{class:'hint',style:'margin:8px 0;min-height:2em'}),nx=el('button',{class:'btn',type:'button',style:'width:100%;display:none',onclick:()=>{k++;next()}},k+1>=ids.length?'عرض النتيجة':'التالي ›');let over=false;const lock=[];
   const fin=ok=>{if(over)return;over=true;clearInterval(tk);lock.forEach(f=>f());if(ok){score++;combo++;maxC=Math.max(maxC,combo)}else{combo=0;wrong.push(id)}fb.textContent=(ok?'✅ أحسنت'+(combo>=3?' 🔥 x'+combo:'')+'. ':'❌ ليست هذه. ')+ex;nx.style.display='block'};
   const head=[el('div',{class:'hint',style:'display:flex;justify-content:space-between'},el('span',{},cat+' · '+(k+1)+'/'+ids.length),tm),bar,el('h3',{style:'margin:10px 0'},q)];
   if(timed){let left=20;tm.textContent='⏱ 20';tk=setInterval(()=>{if(!box.isConnected){clearInterval(tk);return}left--;tm.textContent='⏱ '+left;if(left<=0){fb.textContent='⏰ انتهى الوقت. ';fin(false)}},1000)}
   if(t==='match'||t==='order'){let mis=0;
    if(t==='match'){const R=sh(o.map(p=>p[1]));let selL=null,left=0;const lb=[],rb=[];const L=el('div',{style:'flex:1;display:flex;flex-direction:column;gap:6px'}),Rr=el('div',{style:'flex:1;display:flex;flex-direction:column;gap:6px'});
     lock.push(()=>{lb.concat(rb).forEach(b=>b.disabled=true)});
     o.forEach((p,i)=>{const b=el('button',{class:'btn sec',type:'button'},p[0]);b.onclick=()=>{if(b.disabled||over)return;lb.forEach(x=>x.style.outline='');selL=i;b.style.outline='2px solid #b8892b'};lb.push(b);L.append(b)});
     R.forEach(txt=>{const b=el('button',{class:'btn sec',type:'button'},txt);b.onclick=()=>{if(b.disabled||selL===null||over)return;if(o[selL][1]===txt){lb[selL].style.background=b.style.background='#bbf7d0';lb[selL].style.outline='';lb[selL].dataset.d=b.dataset.d=1;selL=null;left++;if(left===o.length){fin(mis===0)}}else{mis++;b.style.background='#fecaca';setTimeout(()=>{if(!b.dataset.d)b.style.background=''},500);toast('ليس صحيحًا، حاول مرة أخرى')}};rb.push(b);Rr.append(b)});
     box.replaceChildren(...head,el('div',{style:'display:flex;gap:8px'},L,Rr),fb,nx)}
    else{let n=0;const items=sh(o.slice()),bl=[];const W=el('div',{style:'display:flex;flex-direction:column;gap:6px'});lock.push(()=>bl.forEach(b=>b.disabled=true));
     items.forEach(txt=>{const b=el('button',{class:'btn sec',type:'button',style:'text-align:right'},txt);b.onclick=()=>{if(b.disabled||over)return;if(txt===o[n]){n++;b.style.background='#bbf7d0';b.disabled=true;b.textContent=n+'. '+txt;if(n===o.length)fin(mis===0)}else{mis++;b.style.background='#fecaca';setTimeout(()=>{b.style.background=''},450);toast('ليس هذا هو التالي في الترتيب')}};bl.push(b);W.append(b)});
     box.replaceChildren(...head,el('p',{class:'hint'},'اضغط العناصر بالترتيب الصحيح من الأول:'),W,fb,nx)}
    return}
   const opts=t==='tf'?['صحيح ✔','خطأ ✖']:o,ans=t==='tf'?(a?0:1):a;
   const bs=opts.map((x,i)=>el('button',{class:'btn sec',type:'button',style:'margin:4px 0;width:100%;text-align:right',onclick:()=>{if(over)return;bs.forEach((b,j)=>{if(j===ans)b.style.background='#bbf7d0'});if(i!==ans)bs[i].style.background='#fecaca';fin(i===ans)}},x));lock.push(()=>bs.forEach(b=>b.disabled=true));
   box.replaceChildren(...head,...bs,fb,nx)};next()}
 menu();xOv('📝 اختبر نفسك',box,()=>clearInterval(tk))}
function xInit(){
 try{if(window.ZNative&&ZNative.setCid){ZNative.setCid(getCid());if(ZNative.setName)ZNative.setName(myName()||'');ZNative.setMuted(store.get('zy_muted',[]).join(','))}}catch(e){}
 try{setSkin(store.get('zy_skin','default'));const fs=store.get('zy_fs',100);if(fs!==100)document.documentElement.style.fontSize=fs+'%'}catch(e){}
 dmBadge();setInterval(()=>{if(!document.hidden)dmBadge()},60000)}
boot().then(()=>{route();applyTab();renderTabs();xInit()});
</script>
<script>(function(){try{var b=document.getElementById('tabsIn');if(!b)return;function f(){var a=b.querySelector('[aria-current=true]');if(a){var l=a.offsetLeft-(b.clientWidth-a.offsetWidth)/2;b.scrollTo({left:l,behavior:'smooth'})}}
new MutationObserver(function(){requestAnimationFrame(f)}).observe(b,{childList:true,subtree:true,attributes:true,attributeFilter:['aria-current']});f()}catch(e){}})()</script><script>(function(){try{var b=document.createElement('button');b.className='xsb';b.type='button';b.setAttribute('aria-label','بحث');b.textContent='🔍';b.onclick=function(){xSearch()};document.body.append(b)}catch(e){}})()</script><script>(function(){try{if(!window.ZNative||!ZNative.notify)return;var K='zy_news_last';function poll(){if(document.hidden||!ZNative.enabled())return;fetch('/api/board?kind=news',{credentials:'same-origin'}).then(function(r){return r.ok?r.json():[]}).then(function(a){if(!a||!a.length)return;var last=Number(localStorage.getItem(K)||0);if(!last){localStorage.setItem(K,a[0].id);return}a.filter(function(x){return x.id>last}).reverse().slice(-3).forEach(function(x){ZNative.notify(x.title||'منصة تعلّم',(x.body||'').slice(0,200),x.id)});if(a[0].id>last)localStorage.setItem(K,a[0].id)}).catch(function(){})}setInterval(poll,45000);setTimeout(poll,4000)}catch(e){}})()</script><script>(function(){try{var L=function(k){return Number(localStorage.getItem(k)||0)},first=localStorage.getItem('zy_nt')===null;function poll(){if(document.hidden)return;var cid=null;try{cid=getCid()}catch(e){}if(!cid)return;fetch('/api/my/notices?cid='+encodeURIComponent(cid)+'&s='+L('zy_ns')+'&r='+L('zy_nr')+'&c='+L('zy_nc')+'&d='+L('zy_nd')+'&g='+L('zy_ng'),{credentials:'same-origin'}).then(function(r){return r.ok?r.json():null}).then(function(d){if(!d)return;var b=d.base||{};if(first||localStorage.getItem('zy_nt')===null){localStorage.setItem('zy_nt','1');first=false;localStorage.setItem('zy_ns',b.s||0);localStorage.setItem('zy_nr',b.r||0);localStorage.setItem('zy_nc',b.c||0);localStorage.setItem('zy_nd',b.d||0);localStorage.setItem('zy_ng',b.g||0);return}(d.items||[]).forEach(function(x){var mu=[];try{mu=JSON.parse(localStorage.getItem('zy_muted')||'[]')}catch(e){}if(x.t==='g'&&mu.indexOf(String(x.gid))>-1){localStorage.setItem('zy_ng',Math.max(L('zy_ng'),x.id));return}var k={s:'zy_ns',r:'zy_nr',c:'zy_nc',d:'zy_nd',g:'zy_ng'}[x.t];localStorage.setItem(k,Math.max(L(k),x.id));if(window.ZNative&&ZNative.seen)try{ZNative.seen(x.t,x.id)}catch(e){}if(window.ZNative&&ZNative.notify&&ZNative.enabled())ZNative.notify(x.title,x.body,x.id+({s:1e6,r:2e6,c:3e6,d:4e6,g:5e6}[x.t]||0));else if(typeof toast==='function')toast(x.title)})}).catch(function(){})}setInterval(poll,45000);setTimeout(poll,6000)}catch(e){}})()</script><script>(function(){try{var b=document.createElement('button');b.className='xsb xsb2';b.type='button';b.setAttribute('aria-label','تنزيلاتي');b.textContent='📥';b.onclick=function(){xDownloads()};document.body.append(b)}catch(e){}})()