/**
 * ذِكْرَى — ينشر تعليقًا جاهزًا تحت كل فيديو جديد على يوتيوب وفيسبوك.
 * لا يثبّت التعليق (لا تسمح المنصات بذلك). تيك توك غير مدعوم.
 * يعمل كل ساعة، ولا يكرر التعليق إن كان موجودًا.
 *
 * قبل التشغيل:
 *  1) الخدمات (Services +) ← أضف «YouTube Data API v3».
 *  2) إعدادات المشروع ← Script properties: FB_PAGE_ID و FB_PAGE_TOKEN (لفيسبوك فقط).
 *  3) شغّل testDry مرة واحدة (يعرض ما سيفعله دون نشر)، ثم شغّل install مرة واحدة.
 */
var WINDOW_HOURS = 72;
var C = [
  ['ليس الشديد بالصرعة', 'اللهم ارزقنا حلمًا يُطفئ الغضب 🤍\nما الذي يعينك على ضبط نفسك وقت الغضب؟ شاركنا في التعليقات.'],
  ['الحل في التوكل على الله', '﴿حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ﴾ [آل عمران: 173] 🤍\nما الذي يطمئن قلبك حين يشتد عليك الهمّ؟'],
  ['دعاء إذا رأيت مبتلى', 'اللهم عافنا واعفُ عنا 🤍\nاكتب «آمين» لكل مبتلى.'],
  ['جوالك: هلاكك أو نجاتك', 'اللهم اجعل ما بين أيدينا حجةً لنا لا علينا 🤍\nكم ساعة تقضيها على جوالك يوميًا؟ جرّب اليوم أن تنقص منها قليلًا.'],
  ['لا تحرص على رضا الناس', 'رضا الله أولًا 🤍\nما أكثر ما شغلك من رضا الناس؟ شاركنا بكلمة.'],
  ['لا تتمن الموت', 'اللهم اجعل حياتنا زيادةً لنا في كل خير 🤍\nاكتب «آمين».'],
  ['احذر الصحبة السيئة', 'اللهم ارزقنا صحبةً صالحة تعيننا على طاعتك 🤍\nاذكر صفةً تحبها في الصاحب الصالح.'],
  ['بر الوالدين', '﴿رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا﴾ [الإسراء: 24] 🤍\nاكتب دعاءً لوالديك.'],
  ['هل يستوي الذين يعلمون', '﴿رَبِّ زِدْنِي عِلْمًا﴾ [طه: 114] 🤍\nما العلم الذي تنوي أن تتعلمه هذا الأسبوع؟']
];

function norm_(s) {
  return String(s || '').replace(/[ً-ٰٟـ]/g, '').replace(/\s+/g, ' ').trim();
}
var LIST_ = null;
// التعليقات المدمجة في الكود + ملفات Drive التي اسمها dhikra_comments_*.json (الأحدث اسمًا يتغلب)
function all_() {
  if (LIST_) return LIST_;
  var list = C.map(function (x) { return {m: x[0], t: x[1]}; });
  try {
    var it = DriveApp.searchFiles("title contains 'dhikra_comments_' and trashed = false"), files = [];
    while (it.hasNext()) { var f = it.next(); if (/\.json$/.test(f.getName())) files.push(f); }
    files.sort(function (a, b) { return a.getName() < b.getName() ? -1 : 1; });
    files.forEach(function (f) {
      try {
        JSON.parse(f.getBlob().getDataAsString('UTF-8')).forEach(function (e) { if (e.match && e.text) list.push({m: e.match, t: e.text}); });
      } catch (e) { Logger.log('Drive ملف غير صالح: ' + f.getName() + ' ' + e); }
    });
  } catch (e) { Logger.log('Drive خطأ: ' + e); }
  LIST_ = list;
  return list;
}
function find_(title) {
  var t = norm_(title), list = all_();
  for (var i = list.length - 1; i >= 0; i--) if (t.indexOf(norm_(list[i].m)) >= 0) return list[i].t;
  return null;
}
function recent_(iso) {
  var d = new Date(iso);
  return isNaN(d) || (Date.now() - d.getTime()) < WINDOW_HOURS * 3600 * 1000;
}

function run_(dry) {
  var log = [];
  // ---- YouTube ----
  try {
    var up = YouTube.Channels.list('contentDetails', {mine: true}).items[0].contentDetails.relatedPlaylists.uploads;
    var items = YouTube.PlaylistItems.list('snippet', {playlistId: up, maxResults: 15}).items || [];
    items.forEach(function (it) {
      var sn = it.snippet, vid = sn.resourceId.videoId;
      if (!recent_(sn.publishedAt)) return;
      var text = find_(sn.title);
      if (!text) return;
      var ths = YouTube.CommentThreads.list('snippet', {videoId: vid, maxResults: 50, textFormat: 'plainText'}).items || [];
      var have = ths.some(function (t) { return norm_(t.snippet.topLevelComment.snippet.textDisplay) === norm_(text); });
      if (have) { log.push('YT موجود: ' + sn.title); return; }
      log.push('YT سيُنشر: ' + sn.title);
      if (!dry) YouTube.CommentThreads.insert({snippet: {videoId: vid, topLevelComment: {snippet: {textOriginal: text}}}}, 'snippet');
    });
  } catch (e) { log.push('YT خطأ: ' + e); }
  // ---- Facebook ----
  try {
    var p = PropertiesService.getScriptProperties(), page = p.getProperty('FB_PAGE_ID'), tok = p.getProperty('FB_PAGE_TOKEN');
    if (page && tok) {
      var g = 'https://graph.facebook.com/v21.0/';
      ['video_reels', 'videos'].some(function (edge) {
        var r = JSON.parse(UrlFetchApp.fetch(g + page + '/' + edge + '?fields=id,description,title,created_time&limit=15&access_token=' + tok, {muteHttpExceptions: true}).getContentText());
        (r.data || []).forEach(function (v) {
          if (!recent_(v.created_time)) return;
          var text = find_(String(v.description || v.title || '').split('\n')[0]);
          if (!text) return;
          var cs = JSON.parse(UrlFetchApp.fetch(g + v.id + '/comments?fields=message&limit=50&access_token=' + tok, {muteHttpExceptions: true}).getContentText());
          if ((cs.data || []).some(function (c) { return norm_(c.message) === norm_(text); })) { log.push('FB موجود: ' + v.id); return; }
          log.push('FB سيُنشر: ' + v.id);
          if (!dry) UrlFetchApp.fetch(g + v.id + '/comments', {method: 'post', payload: {message: text, access_token: tok}, muteHttpExceptions: true});
        });
        return r.data && r.data.length;
      });
    } else log.push('FB: لا توجد مفاتيح، تم التخطي');
  } catch (e) { log.push('FB خطأ: ' + e); }
  Logger.log(log.join('\n'));
}
function testDry() { run_(true); }
function postComments() { run_(false); }
function install() {
  ScriptApp.getProjectTriggers().forEach(function (t) { ScriptApp.deleteTrigger(t); });
  ScriptApp.newTrigger('postComments').timeBased().everyHours(1).create();
}
