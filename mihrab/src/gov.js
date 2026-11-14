/* حساب مواقيت الصلاة بلا إنترنت + حوكمة الوقت (إيقاف الصلاة، الحد اليومي، حظر الليل) */
import {CITIES,METHODS} from './data.js';
const D=Math.PI/180,sin=a=>Math.sin(a*D),cos=a=>Math.cos(a*D),tan=a=>Math.tan(a*D),asin=x=>Math.asin(x)/D,acos=x=>Math.acos(x)/D,atan2=(y,x)=>Math.atan2(y,x)/D,acot=x=>Math.atan(1/x)/D;
const fix=(a,b)=>{a=a-b*Math.floor(a/b);return a<0?a+b:a};
function jd(y,m,d){if(m<=2){y--;m+=12}const A=Math.floor(y/100),B=2-A+Math.floor(A/4);return Math.floor(365.25*(y+4716))+Math.floor(30.6001*(m+1))+d+B-1524.5}
function sunPos(j){const d=j-2451545,g=fix(357.529+.98560028*d,360),q=fix(280.459+.98564736*d,360),L=fix(q+1.915*sin(g)+.02*sin(2*g),360),e=23.439-3.6e-7*d,RA=fix(atan2(cos(e)*sin(L),cos(L)),360)/15;return{decl:asin(sin(e)*sin(L)),eqt:q/15-fix(RA,24)}}
/* y,m,d: تاريخ محلي. ترجع ساعات عشرية بالتوقيت المحلي */
export function prayerTimes(y,m,d,lat,lon,tz,mi=0){
 const[,fa,ia]=METHODS[mi],J=jd(y,m,d)-lon/360,mid=t=>fix(12-sunPos(J+t).eqt,24);
 const ang=(a,t,ccw)=>{const dc=sunPos(J+t).decl,v=(-sin(a)-sin(dc)*sin(lat))/(cos(dc)*cos(lat));return mid(t)+(ccw?-1:1)*acos(Math.max(-1,Math.min(1,v)))/15};
 const asr=t=>{const dc=sunPos(J+t).decl;return mid(t)+acos((sin(-acot(1+tan(Math.abs(lat-dc))))-sin(dc)*sin(lat))/(cos(dc)*cos(lat)))/15};
 const o={fajr:ang(fa,.2083,1),sunrise:ang(.833,.25,1),dhuhr:mid(.5),asr:asr(.5417),maghrib:ang(.833,.75,0)};
 o.isha=ia<0?o.maghrib+(-ia)/60:ang(ia,.8333,0);const adj=tz-lon/15;for(const k in o)o[k]=fix(o[k]+adj,24);return o}
export const PN={fajr:'الفجر',dhuhr:'الظهر',asr:'العصر',maghrib:'المغرب',isha:'العشاء'};
export const fmt=h=>{h=fix(h,24);let m=Math.round(h*60),hh=Math.floor(m/60)%24,mm=m%60;return String(hh).padStart(2,'0')+':'+String(mm).padStart(2,'0')};
const KEY='mh1';export let G={city:0,method:0,pin:'',limit:60,lastSeen:0,done:{},played:{},handled:{},lockEnd:0,lockName:''};
try{Object.assign(G,JSON.parse(localStorage.getItem(KEY)||'{}'))}catch(e){}
export const saveG=()=>{try{localStorage.setItem(KEY,JSON.stringify(G))}catch(e){}};
/* زمن موثوق: لا يتراجع حتى لو عُدّلت ساعة الجهاز */
const base=Math.max(Date.now(),G.lastSeen||0),perf0=performance.now();
export const now=()=>base+(performance.now()-perf0);
const tzH=()=>-new Date().getTimezoneOffset()/60;
export function local(ms=now()){const d=new Date(ms+tzH()*3600e3);return{y:d.getUTCFullYear(),m:d.getUTCMonth()+1,d:d.getUTCDate(),h:d.getUTCHours()+d.getUTCMinutes()/60+d.getUTCSeconds()/3600,key:d.toISOString().slice(0,10)}}
export function todayTimes(){const L=local(),c=CITIES[G.city]||CITIES[0];return{L,t:prayerTimes(L.y,L.m,L.d,c[1],c[2],tzH(),G.method)}}
const toMs=(L,h)=>Date.UTC(L.y,L.m-1,L.d)+h*3600e3-tzH()*3600e3;
/* الحالة الحالية: null أو {type,msg,remain} */
let warned={};export function check(banner){
 const{L,t}=todayTimes(),n=now();G.lastSeen=Math.floor(n);
 // إيقاف الصلاة 25 دقيقة
 for(const k of Object.keys(PN)){const at=toMs(L,t[k]),key=L.key+k;
  if(n>=at&&n<at+25*60e3&&!G.handled[key]){G.handled[key]=1;G.lockEnd=at+25*60e3;G.lockName=k;saveG()}
  if(n<at&&at-n<=5*60e3&&!warned[key]){warned[key]=1;banner('اقترب موعد صلاة '+PN[k]+' في مدينتك، استعد للوضوء والذهاب إلى المسجد.')}}
 if(n<G.lockEnd)return{type:'prayer',name:PN[G.lockName],remain:G.lockEnd-n};
 // حظر الليل: من 11 مساءً حتى الفجر
 if(L.h>=23||L.h<t.fajr)return{type:'night',remain:0};
 const used=(G.played[L.key]||0);if(used>=G.limit*60)return{type:'limit',remain:0};
 return null}
export function tick(dt,banner){const L=local(),k=L.key;G.played[k]=(G.played[k]||0)+dt;const m=G.played[k]/60;
 if(m>=20&&!G['w20'+k]){G['w20'+k]=1;banner('مضت 20 دقيقة من وقتك؛ تذكّر إخلاص النية لله في طلب العلم النافع.')}
 if(m>=40&&G.limit>=45&&!G['w40'+k]){G['w40'+k]=1;banner('بقي '+Math.max(1,Math.round(G.limit-m))+' دقيقة على انتهاء وقتك اليومي؛ تفقد واجباتك الأسرية والدراسية.')}
 if(Math.floor(G.played[k])%5===0)saveG()}
export const usedMin=()=>Math.floor((G.played[local().key]||0)/60);
