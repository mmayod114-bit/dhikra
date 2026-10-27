/**
 * ذِكْرَى: رد تلقائي آمن على التعليقات الطيبة فقط (يوتيوب).
 * يضاف كملف جديد في نفس مشروع Apps Script (نفس خدمة YouTube Data API v3 المفعّلة).
 * 1) replyDry()      : تجربة بلا نشر، تعرض ماذا سيرد وماذا سيتجاهل (شغّلها أولاً).
 * 2) installReplies(): ينشئ مشغّلاً كل ساعة (replyComments) دون لمس مشغّل التعليقات الأول.
 * 3) removeReplies() : يوقف الرد التلقائي.
 * القاعدة: لا يرد إلا على تعليق قصير طيب (دعاء/شكر/ثناء) بلا سؤال ولا رابط ولا نقد ولا جدال؛ كل ما عداه يُترك لك.
 */
var R_WINDOW_DAYS = 14, R_MAX_PER_RUN = 8, R_MAX_PER_DAY = 40, R_MAX_LEN = 120;

var POS_DUA = ['آمين','امين','اللهم آمين','اللهم امين','اللهم','يارب','يا رب','رب العالمين'];
var POS_THANKS = ['جزاك الله','جزاكم الله','بارك الله','بارك فيك','بارك فيكم','وفقك الله','وفقكم الله','نفع الله','أحسن الله','احسن الله','سلمت','سلمت يداك','شكرا','شكراً','مشكور','تسلم','يعطيك العافية'];
var POS_PRAISE = ['ماشاء الله','ما شاء الله','ماشاءالله','سبحان الله','جميل','رائع','مبدع','أبدعت','ابدعت','كلام جميل','كلام طيب','نصيحة','مؤثر','أثر فيني','اثر فيني','تذكير','ذكرى','🤍','❤','🤲','🌹','👍'];
var BLOCK = ['http','www.','.com','؟','?','حكم','يجوز','هل ','لماذا','ليش','كيف','متى','فتوى','حرام','بدعة','بدعه','كذب','كاذب','تضليل','ضلال','غلط','خطأ','خطا','مو صح','ليس صحيح','لا يصح','دليل','مصدر','تبا','سخيف','تافه','لعن','حمار','غبي','كافر','منافق','شيعة','سني','وهابي','سلفي','صوفي','أنت ','انت ','الغي','يالله','تيك','اشترك','subscribe','sub '];

function norm2_(s){return String(s||'').replace(/[ً-ٰٟـ]/g,'').replace(/[أإآ]/g,'ا').replace(/ى/g,'ي').replace(/ة/g,'ه').replace(/\s+/g,' ').trim().toLowerCase();}
function has_(t,list){for(var i=0;i<list.length;i++){if(t.indexOf(norm2_(list[i]))>=0)return true;}return false;}

/** returns {type:'dua'|'thanks'|'praise'|'emoji'|null, why:'...'} */
function classify_(text){
  var raw=String(text||'');var t=norm2_(raw);
  if(!t) return {type:null,why:'empty'};
  if(raw.length>R_MAX_LEN) return {type:null,why:'long'};
  if(has_(t,BLOCK)) return {type:null,why:'blocked word/question/link'};
  var letters=t.replace(/[^؀-ۿa-z0-9]/g,'');
  if(has_(t,POS_DUA)) return {type:'dua'};
  if(has_(t,POS_THANKS)) return {type:'thanks'};
  if(has_(t,POS_PRAISE)) return {type:letters.length<2?'emoji':'praise'};
  return {type:null,why:'no clear positive signal'};
}
var REPLIES={
  dua:['آمين، ولك بمثل ما دعوت 🤍','اللهم آمين، وإياك 🤍','آمين يا رب العالمين 🤍'],
  thanks:['وجزاك الله خيرًا، وبارك فيك 🤍','وإياك، جزاك الله خيرًا 🤍','بارك الله فيك 🤍'],
  praise:['حياك الله، سعدنا بك 🤍','نفعنا الله وإياك بما نسمع 🤍','أسعدنا مرورك 🤍'],
  emoji:['🤍','حياك الله 🤍']
};
function pick_(type,id){var a=REPLIES[type];var h=0;for(var i=0;i<id.length;i++)h=(h*31+id.charCodeAt(i))>>>0;return a[h%a.length];}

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
      var c=classify_(sn.textDisplay);
      if(!c.type){Logger.log('SKIP ['+c.why+'] '+String(sn.textDisplay).slice(0,60));continue;}
      var rep=pick_(c.type,top.id);
      Logger.log((dry?'WOULD REPLY ':'REPLY ')+c.type+' -> '+rep+'  | to: '+String(sn.textDisplay).slice(0,60));
      if(dry) continue;
      if(done>=R_MAX_PER_RUN||cnt>=R_MAX_PER_DAY){Logger.log('cap reached');props.setProperty('rep_day',day);props.setProperty('rep_cnt',String(cnt));return;}
      YouTube.Comments.insert({snippet:{parentId:top.id,textOriginal:rep}},'snippet');
      done++;cnt++;Utilities.sleep(2500);
    }
  }
  props.setProperty('rep_day',day);props.setProperty('rep_cnt',String(cnt));
  Logger.log('replies sent this run: '+done);
}
function replyDry(){runReplies_(true);}
function replyComments(){runReplies_(false);}
function installReplies(){
  removeReplies();
  ScriptApp.newTrigger('replyComments').timeBased().everyHours(1).create();
  Logger.log('installed hourly trigger for replyComments');
}
function removeReplies(){
  ScriptApp.getProjectTriggers().forEach(function(t){if(t.getHandlerFunction()==='replyComments')ScriptApp.deleteTrigger(t);});
}
