/**
 * ذِكْرَى: رد تلقائي آمن على التعليقات الطيبة فقط (يوتيوب).
 * يضاف كملف جديد في نفس مشروع Apps Script (نفس خدمة YouTube Data API v3 المفعّلة).
 * يوتيوب + فيسبوك (الفيسبوك يعمل فقط بعد وضع FB_PAGE_ID و FB_PAGE_TOKEN في Project Settings > Script properties).
 * 1) replyDry()      : تجربة بلا نشر، تعرض ماذا سيرد وماذا سيتجاهل (شغّلها أولاً).
 * 2) installReplies(): ينشئ مشغّلاً كل ساعة (replyComments) دون لمس مشغّل التعليقات الأول.
 * 3) removeReplies() : يوقف الرد التلقائي.
 * القاعدة: لا يرد إلا على تعليق قصير طيب (دعاء/شكر/ثناء) بلا سؤال ولا رابط ولا نقد ولا جدال؛ كل ما عداه يُترك لك.
 */
var R_WINDOW_DAYS = 14, R_MAX_PER_RUN = 8, R_MAX_PER_DAY = 40, R_MAX_LEN = 120;

var POS_DUA = ['آمين','امين','اللهم آمين','اللهم امين','اللهم','يارب','يا رب','رب العالمين'];
var POS_THANKS = ['جزاك الله','جزاكم الله','بارك الله','بارك فيك','بارك فيكم','وفقك الله','وفقكم الله','نفع الله','أحسن الله','احسن الله','سلمت','سلمت يداك','شكرا','شكراً','مشكور','تسلم','يعطيك العافية'];
var POS_PRAISE = ['ماشاء الله','ما شاء الله','ماشاءالله','سبحان الله','جميل','رائع','مبدع','أبدعت','ابدعت','كلام جميل','كلام طيب','نصيحة','مؤثر','أثر فيني','اثر فيني','تذكير','ذكرى','🤍','❤','🤲','🌹','👍'];
var Q_WORDS = ['؟','?','حكم','يجوز','هل ','لماذا','ليش','كيف','متى','فتوى','حرام','حلال','ما هو','ما هي','ماذا'];
var BLOCK = ['http','www.','.com','بدعة','بدعه','كذب','كاذب','تضليل','ضلال','غلط','خطأ','خطا','مو صح','ليس صحيح','لا يصح','دليل','مصدر','تبا','سخيف','تافه','لعن','حمار','غبي','كافر','منافق','شيعة','سني','وهابي','سلفي','صوفي','أنت ','انت ','الغي','يالله','تيك','اشترك','subscribe','sub '];

function norm2_(s){return String(s||'').replace(/[ً-ٰٟـ]/g,'').replace(/[أإآ]/g,'ا').replace(/ى/g,'ي').replace(/ة/g,'ه').replace(/\s+/g,' ').trim().toLowerCase();}
function has_(t,list){for(var i=0;i<list.length;i++){if(t.indexOf(norm2_(list[i]))>=0)return true;}return false;}

/** returns {type:'dua'|'thanks'|'praise'|'emoji'|null, why:'...'} */
function classify_(text){
  var raw=String(text||'');var t=norm2_(raw);
  if(!t) return {type:null,why:'empty'};
  if(raw.length>R_MAX_LEN*2) return {type:null,why:'long'};
  if(has_(t,BLOCK)) return {type:null,why:'blocked word/link'};
  if(has_(t,Q_WORDS)) return fatwaReply_(raw,t);
  var letters=t.replace(/[^؀-ۿa-z0-9]/g,'');
  if(has_(t,POS_DUA)) return {type:'dua'};
  if(has_(t,POS_THANKS)) return {type:'thanks'};
  if(has_(t,POS_PRAISE)) return {type:letters.length<2?'emoji':'praise'};
  var ai=aiClassify_(raw);
  if(ai) return ai;
  return {type:null,why:'no clear positive signal'};
}
/* ---------- ذكاء اصطناعي اختياري (Gemini المجاني): يعمل فقط إذا وضعت GEMINI_API_KEY ---------- */
var AI_SYSTEM_='أنت مساعد لصفحة إسلامية اسمها «ذِكْرَى». ستقرأ تعليقاً واحداً. أجب بـ JSON فقط: {"action":"reply"|"skip","reply":"..."}. اختر reply فقط إذا كان التعليق ودياً أو دعاءً أو شكراً أو ثناءً أو كلمة طيبة بسيطة. اختر skip إذا كان سؤالاً، أو طلب فتوى أو حكم، أو نقداً، أو جدالاً، أو شتماً، أو إعلاناً، أو رابطاً، أو موضوعاً سياسياً أو خلافياً، أو لا تفهمه، أو فيه ألم نفسي أو مصيبة. الرد: عربي بسيط دافئ، 3 إلى 12 كلمة، ينتهي بـ 🤍، بلا آيات ولا أحاديث ولا أحكام ولا معلومات دينية ولا وعود ولا روابط.';
var AI_BAD_=['يجوز','حرام','حلال','حكم','فتوى','قال النبي','قال رسول','قال الله','http','www','واجب','يأثم','كفر','بدعة','سياس'];
function aiClassify_(text){
  var P=PropertiesService.getScriptProperties(),key=P.getProperty('GEMINI_API_KEY');
  if(!key||String(text).length<3||String(text).length>300) return null;
  try{
    var model=P.getProperty('GEMINI_MODEL')||'gemini-2.5-flash';
    var r=UrlFetchApp.fetch('https://generativelanguage.googleapis.com/v1beta/models/'+model+':generateContent?key='+encodeURIComponent(key),{method:'post',contentType:'application/json',muteHttpExceptions:true,
      payload:JSON.stringify({systemInstruction:{parts:[{text:AI_SYSTEM_}]},contents:[{parts:[{text:'التعليق: '+text}]}],generationConfig:{temperature:0.3,maxOutputTokens:200,responseMimeType:'application/json'}})});
    var j=JSON.parse(r.getContentText());if(!j.candidates||!j.candidates[0]||!j.candidates[0].content){Logger.log('AI no answer: '+((j.error&&j.error.message)||(j.promptFeedback&&JSON.stringify(j.promptFeedback))||'empty').slice(0,150));return null;}var o=JSON.parse(j.candidates[0].content.parts[0].text);
    if(o.action!=='reply'||!o.reply) return {type:null,why:'AI skip'};
    var rep=String(o.reply).trim();var n=norm2_(rep);
    if(rep.length>110||has_(n,AI_BAD_)) return {type:null,why:'AI reply rejected by safety filter'};
    Utilities.sleep(1200);
    return {type:'ai',reply:rep};
  }catch(e){Logger.log('AI error: '+e.message);return null;}
}

/* ---------- الاستفسار الشرعي: حالة واحدة فقط ----------
   لا يكتب السكربت أي حكم من عنده. يبحث في الموقعين الرسميين (binbaz.org.sa و islamweb.net)،
   وإذا وجد فتوى عنوانها يطابق السؤال بدرجة كافية يرد برابطها فقط. وإلا يتجاهل ويسجل السؤال لك للمراجعة. */
var F_MAX_PER_DAY = 10, F_MIN_OVERLAP = 0.6;
var F_STOP_ = ['حكم','هل','ما','هو','هي','في','من','على','عن','الى','إلى','يجوز','لا','لم','ان','أن','إن','هذا','هذه','ذلك','اذا','إذا','كان','مع','او','أو','و','يا','شيخ','لو','كيف','ماذا','فتوى','الاسلام','الإسلام'];
function words_(t){return norm2_(t).replace(/[^؀-ۿa-z0-9 ]/g,' ').split(/\s+/).filter(function(w){return w.length>2&&F_STOP_.map(norm2_).indexOf(w)<0;});}
function fSearch_(site,q){
  var urls={bin:'https://binbaz.org.sa/search?query=',isl:'https://www.islamweb.net/ar/fatwa/search?q='};
  var re={bin:/<a[^>]+href="((?:https?:\/\/binbaz\.org\.sa)?\/fatwas\/\d+[^"#?]*)"[^>]*>([\s\S]{8,300}?)<\/a>/g,
          isl:/<a[^>]+href="((?:https?:\/\/www\.islamweb\.net)?\/ar\/fatwa\/\d+[^"#?]*)"[^>]*>([\s\S]{8,300}?)<\/a>/g};
  var best=null,qw=words_(q);if(qw.length<2) return null;
  try{
    var r=UrlFetchApp.fetch(urls[site]+encodeURIComponent(q.slice(0,90)),{muteHttpExceptions:true,followRedirects:true,headers:{'Accept-Language':'ar'}});
    if(r.getResponseCode()!==200) return null;
    var html=r.getContentText(),m,base=site==='bin'?'https://binbaz.org.sa':'https://www.islamweb.net';
    while((m=re[site].exec(html))){
      var title=m[2].replace(/<[^>]+>/g,' ').replace(/&[a-z#0-9]+;/g,' ').replace(/\s+/g,' ').trim();
      var tw=words_(title);if(!tw.length) continue;
      var hit=qw.filter(function(w){return tw.some(function(x){return x.indexOf(w)>=0||w.indexOf(x)>=0;});}).length/qw.length;
      if(hit>=F_MIN_OVERLAP&&(!best||hit>best.hit)) best={hit:hit,title:title,url:m[1].indexOf('http')===0?m[1]:base+m[1]};
    }
  }catch(e){Logger.log('fatwa search '+site+': '+e.message);}
  return best;
}
function logQuestion_(raw,why){
  try{var n='dhikra_questions_for_review.txt',f=DriveApp.getFilesByName(n);var line=Utilities.formatDate(new Date(),'Africa/Tripoli','yyyy-MM-dd HH:mm')+' | '+why+' | '+String(raw).replace(/\s+/g,' ').slice(0,300)+'\n';
    if(f.hasNext()){var x=f.next();x.setContent(x.getBlob().getDataAsString()+line);}else DriveApp.createFile(n,line);}catch(e){}
}
function fatwaReply_(raw,t){
  var P=PropertiesService.getScriptProperties(),day=Utilities.formatDate(new Date(),'Africa/Tripoli','yyyy-MM-dd');
  var fc=(P.getProperty('fat_day')===day)?Number(P.getProperty('fat_cnt')||0):0;
  if(fc>=F_MAX_PER_DAY) return {type:null,why:'fatwa daily cap'};
  var q=raw.replace(/[؟?!.،,]/g,' ').replace(/\s+/g,' ').trim();
  var a=fSearch_('bin',q),b=fSearch_('isl',q);
  if(!a&&!b){logQuestion_(raw,'no official match');return {type:null,why:'question: no confident official match (logged for you)'};}
  var parts=[];if(a)parts.push('موقع ابن باز: '+a.url);if(b)parts.push('إسلام ويب: '+b.url);
  return {type:'fatwa',reply:'جزاك الله خيرًا على سؤالك. وجدنا ما يتعلق به في الموقع الرسمي، فراجعه هناك:\n'+parts.join('\n')+'\nوالله أعلم 🤍',fatwa:true};
}
function countFatwa_(){var P=PropertiesService.getScriptProperties(),day=Utilities.formatDate(new Date(),'Africa/Tripoli','yyyy-MM-dd');
  var fc=(P.getProperty('fat_day')===day)?Number(P.getProperty('fat_cnt')||0):0;P.setProperty('fat_day',day);P.setProperty('fat_cnt',String(fc+1));}
var REPLIES={
  dua:['آمين، ولك بمثل ما دعوت 🤍','اللهم آمين، وإياك 🤍','آمين يا رب العالمين 🤍'],
  thanks:['وجزاك الله خيرًا، وبارك فيك 🤍','وإياك، جزاك الله خيرًا 🤍','بارك الله فيك 🤍'],
  praise:['حياك الله، سعدنا بك 🤍','نفعنا الله وإياك بما نسمع 🤍','أسعدنا مرورك 🤍'],
  emoji:['🤍','حياك الله 🤍']
};
function pick_(type,id){var a=REPLIES[type];var h=0;for(var i=0;i<id.length;i++)h=(h*31+id.charCodeAt(i))>>>0;return a[h%a.length];}

function seen_(id){try{return !!CacheService.getScriptCache().get('s_'+id);}catch(e){return false;}}
function mark_(id){try{CacheService.getScriptCache().put('s_'+id,'1',21600);}catch(e){}}
function runReplies_(dry){
  var props=PropertiesService.getScriptProperties();
  var day=Utilities.formatDate(new Date(),'Africa/Tripoli','yyyy-MM-dd');
  var cnt=(props.getProperty('rep_day')===day)?Number(props.getProperty('rep_cnt')||0):0;
  var done=0,me=YouTube.Channels.list('id,contentDetails',{mine:true}).items[0];
  var myId=me.id,up=me.contentDetails.relatedPlaylists.uploads;
  var items=YouTube.PlaylistItems.list('snippet',{playlistId:up,maxResults:15}).items||[];
  for(var v=0;v<items.length;v++){
    var pub=new Date(items[v].snippet.publishedAt);
    if((Date.now()-pub.getTime())>R_WINDOW_DAYS*86400000) continue;
    var vid=items[v].snippet.resourceId.videoId;
    var ths=YouTube.CommentThreads.list('snippet,replies',{videoId:vid,maxResults:50,order:'time',textFormat:'plainText'}).items||[];
    for(var k=0;k<ths.length;k++){
      var th=ths[k],top=th.snippet.topLevelComment,sn=top.snippet;
      if(sn.authorChannelId&&sn.authorChannelId.value===myId) continue;
      var mine=((th.replies&&th.replies.comments)||[]).some(function(r){return r.snippet.authorChannelId&&r.snippet.authorChannelId.value===myId;});
      if(mine) continue;
      if(!dry&&seen_(top.id)) continue;
      var c=classify_(sn.textDisplay);
      if(!c.type){Logger.log('SKIP ['+c.why+'] '+String(sn.textDisplay).slice(0,60));if(!dry)mark_(top.id);continue;}
      var rep=c.reply||pick_(c.type,top.id);
      Logger.log((dry?'WOULD REPLY ':'REPLY ')+c.type+' -> '+rep+'  | to: '+String(sn.textDisplay).slice(0,60));
      if(dry) continue;
      if(done>=R_MAX_PER_RUN||cnt>=R_MAX_PER_DAY){Logger.log('cap reached');props.setProperty('rep_day',day);props.setProperty('rep_cnt',String(cnt));return;}
      YouTube.Comments.insert({snippet:{parentId:top.id,textOriginal:rep}},'snippet');
      if(c.fatwa)countFatwa_();
      done++;cnt++;Utilities.sleep(1200);
    }
  }
  props.setProperty('rep_day',day);props.setProperty('rep_cnt',String(cnt));
  Logger.log('replies sent this run: '+done);
}
/* ---------- Facebook (صفحة ذِكْرَى): يحتاج خصائص السكربت FB_PAGE_ID و FB_PAGE_TOKEN ---------- */
var GRAPH_='https://graph.facebook.com/v21.0';
function fb_(path,params,method){
  var t=PropertiesService.getScriptProperties().getProperty('FB_PAGE_TOKEN');
  var q=Object.keys(params||{}).map(function(k){return k+'='+encodeURIComponent(params[k]);}).concat('access_token='+encodeURIComponent(t)).join('&');
  var r=UrlFetchApp.fetch(GRAPH_+path+(method==='post'?'':'?'+q),{method:method||'get',payload:method==='post'?q:undefined,muteHttpExceptions:true});
  var j=JSON.parse(r.getContentText());if(j.error)throw new Error(j.error.message);return j;
}
function runFbReplies_(dry){
  var P=PropertiesService.getScriptProperties(),pid=P.getProperty('FB_PAGE_ID');
  if(!pid||!P.getProperty('FB_PAGE_TOKEN')){Logger.log('FB: no FB_PAGE_ID/FB_PAGE_TOKEN, skipped');return;}
  var day=Utilities.formatDate(new Date(),'Africa/Tripoli','yyyy-MM-dd');
  var cnt=(P.getProperty('fbrep_day')===day)?Number(P.getProperty('fbrep_cnt')||0):0,done=0;
  var vids=[];
  ['video_reels','videos'].forEach(function(e){try{vids=vids.concat((fb_('/'+pid+'/'+e,{fields:'id,created_time',limit:15}).data)||[]);}catch(x){Logger.log('FB '+e+': '+x.message);}});
  vids.forEach(function(v){
    if((Date.now()-new Date(v.created_time).getTime())>R_WINDOW_DAYS*86400000) return;
    var cs;try{cs=fb_('/'+v.id+'/comments',{filter:'toplevel',order:'reverse_chronological',limit:50,fields:'id,message,from,user_likes,comments.limit(25){from}'}).data||[];}catch(x){Logger.log('FB comments '+v.id+': '+x.message);return;}
    cs.forEach(function(c){
      if(c.from&&String(c.from.id)===String(pid)) return;
      if(!dry&&seen_(c.id)) return;
      var k=classify_(c.message);
      var positive=k.type&&k.type!=='fatwa';
      if(positive&&!c.user_likes){
        Logger.log((dry?'FB WOULD LIKE':'FB LIKE')+' | '+String(c.message).slice(0,40));
        if(!dry){try{fb_('/'+c.id+'/likes',{},'post');Utilities.sleep(600);}catch(x){Logger.log('FB like failed: '+x.message);}}
      }
      var mine=((c.comments&&c.comments.data)||[]).some(function(r){return r.from&&String(r.from.id)===String(pid);});
      if(mine) return;
      if(!k.type){Logger.log('FB SKIP ['+k.why+'] '+String(c.message).slice(0,60));if(!dry)mark_(c.id);return;}
      var rep=k.reply||pick_(k.type,c.id);
      Logger.log((dry?'FB WOULD REPLY ':'FB REPLY ')+k.type+' -> '+rep.replace(/\n/g,' ')+' | to: '+String(c.message).slice(0,60));
      if(dry) return;
      if(done>=R_MAX_PER_RUN||cnt>=R_MAX_PER_DAY) return;
      try{fb_('/'+c.id+'/comments',{message:rep},'post');if(k.fatwa)countFatwa_();done++;cnt++;Utilities.sleep(1200);}catch(x){Logger.log('FB reply failed: '+x.message);}
    });
  });
  P.setProperty('fbrep_day',day);P.setProperty('fbrep_cnt',String(cnt));Logger.log('FB replies sent this run: '+done);
}
function replyAll(){runReplies_(false);try{runFbReplies_(false);}catch(x){Logger.log('FB error: '+x.message);}}
function replyDry(){runReplies_(true);try{runFbReplies_(true);}catch(x){Logger.log('FB error: '+x.message);}}
function replyComments(){runReplies_(false);}
function installReplies(){
  removeReplies();
  ScriptApp.newTrigger('replyAll').timeBased().everyMinutes(15).create();
  Logger.log('installed 15-minute trigger for replyAll (YouTube + Facebook)');
}
function removeReplies(){
  ScriptApp.getProjectTriggers().forEach(function(t){var h=t.getHandlerFunction();if(h==='replyAll'||h==='replyComments')ScriptApp.deleteTrigger(t);});
}
