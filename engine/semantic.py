"""Offline meaning->icon matcher (no AI needed). Icon keys carry meaning tags; Arabic text is mapped to concepts by a keyword lexicon."""
import re
DIAC=re.compile('[ً-ْٰـ]')
def norm(s): return re.sub('[إأآا]','ا',DIAC.sub('',s)).replace('ى','ي').replace('ة','ه')
# icon key (digits/suffix letters stripped) -> concepts it can express
KEYTAGS={
 'sunr':['morning','light','hope'],'sun':['light','hope','morning'],'rug':['prayer','worship'],'heart':['heart','mercy'],'heartw':['heart','mercy'],
 'book':['book','knowledge'],'bk':['book','knowledge'],'scrl':['book','revelation'],'scrollp':['book','revelation'],'q':['question','book'],
 'hg':['time','death','patience'],'moonc':['night','dua'],'skyup':['dua','hope','rise'],'deepw':['depth','heart','secret'],'globe':['world','people'],
 'quad':['people','community'],'rain':['mercy','water','provision'],'sprout':['growth','good','patience'],'stairs':['steps','rise'],'road':['path','journey'],
 'gate':['paradise','door','protect'],'door':['door','opportunity'],'drop':['water','tear'],'waves':['trial','sea'],'dome':['worship','place'],'bricks':['build','steps'],
 'bolt':['power','speed'],'flame':['anger','hell'],'warn':['sin','warning'],'gear':['work','system'],'swap':['change'],'cycle':['change','habit'],
 'qmark':['question'],'net':['social','connection'],'screen':['phone','media'],'spk':['speak'],'play':['media','start'],'focus':['focus'],
 'cloudw':['sky','mercy'],'beads':['dhikr'],'envl':['message'],'barsup':['growth'],'cup':['patience','drink'],'flag':['goal','victory'],'check':['done','truth'],
 'up':['rise','help'],'gvl':['justice'],'links':['help','together','bond','protect'],'hand':['help','give','protect'],'gift':['give','reward'],'rock':['trial','patience'],
 'near':['near','closeness'],'loop':['habit','repeat'],'walnut':['mind','secret'],'sprt':['spirit'],'pad':['phone'],'blocks':['build'],'pixel':['media'],'frame':['view'],
}
# concept -> Arabic stems (normalised)
LEX={
 'morning':['فجر','صباح','شروق','اصبح'],'prayer':['صلاه','صلي','مسجد','ركع','سجد','اذان','خشوع'],'heart':['قلب','حب','محبه','لطف','عطف','ود'],
 'mercy':['رحم','رحمه','غفر','عفو','يرحم'],'book':['كتاب','قران','ايه','ايات','قرا','تعلم','علم','سوره','تدبر'],'knowledge':['علم','فقه','فهم','معرفه','عالم'],
 'time':['وقت','عمر','موت','اجل','ساعه','يوم','سنه','عام','زمن','لحظه'],'death':['موت','قبر','اخره','وفاه','اجل'],'patience':['صبر','تحمل','ثبات','ابتلاء','بلاء','مصيبه'],
 'night':['ليل','قيام','تهجد','سحر','ظلام'],'dua':['دعاء','دعا','ادعو','يارب','اللهم','سال'],'world':['الدنيا','الناس','عالم','امه','مجتمع'],'people':['الناس','قوم','اهل','جماعه','امه'],
 'sin':['ذنب','معصيه','حرام','ظلم','اثم','غيبه','نميمه','كذب','خطا'],'warning':['حذر','احذر','تحذير','خطر','انتبه','خوف'],'anger':['غضب','نار','جهنم','حرق','ثور'],'hell':['نار','جهنم','عذاب'],
 'paradise':['جنه','فردوس','نعيم','اجر','ثواب'],'door':['باب','ابواب','مفتاح','فتح'],'path':['طريق','سبيل','صراط','هدايه','سير'],'journey':['رحله','سفر','مسير'],
 'water':['ماء','نهر','بحر','سقي'],'tear':['دمع','بكي','دموع'],'provision':['رزق','بركه','نعمه','فضل'],'rain':['مطر','غيث','سحاب'],'growth':['زيد','نمو','زرع','بذر','بركه','ارتقاء','تحسن'],
 'good':['خير','حسن','صالح','طيب','معروف'],'steps':['درجه','مرتبه','خطوه','تدريج','مقام'],'rise':['رفع','ارتقاء','علو','صعود','نهض'],'speak':['قال','كلام','لسان','حديث','قول','نطق','تكلم'],
 'phone':['جوال','هاتف','موبايل','تطبيق'],'media':['شاشه','فيديو','تيك','يوتيوب','مقطع','تصوير','صور'],'social':['تواصل','فيسبوك','نت','انترنت','منشور'],
 'help':['ساعد','انصر','عون','اخ','اخاك','نصره','تدخل','يد'],'give':['هديه','عطاء','صدقه','انفق','اعط','وهب','زكاه'],'justice':['عدل','حكم','قاض','حق','انصاف'],
 'goal':['نصر','فوز','هدف','غايه','نجاح','طموح'],'victory':['نصر','فوز','غلب'],'question':['لماذا','هل','سوال','كيف','ماذا'],'change':['تغيير','بدل','غير','تحول','توبه'],'habit':['عاده','يومي','دوام','استمرار','مداومه'],
 'work':['عمل','جهد','اجتهاد','وظيفه','عمل'],'power':['قوه','قوي','شدي','قدره','بطل','رجوله','شجاع'],'together':['معا','تعاون','اخو','وحده','جماعه','تعاونوا'],'bond':['اخوه','قرابه','صله','رحم','ارحام'],
 'truth':['صدق$','حق$','يقين','تاكد','صحيح'],'dhikr':['ذكر','تسبيح','استغفر','سبحان','حمد','تهليل'],'message':['رساله','وصيه','نصيحه','بلغ'],'place':['مسجد','بيت','دار','مكان'],
 'hope':['امل','رجاء','تفاءل','نور','فرج'],'light':['نور','ضياء','اضاء','مصباح'],'trial':['فتنه','بلاء','امتحان','اختبار','محنه','ابتلاء'],'sea':['بحر','موج','امواج'],
 'protect':['حمايه','دفاع','منع','تحرش','يتحرش','ستر','حفظ','تدخل','ظالم','ظلم','مظلوم','امان','حجاب','فتاه','مراه'],'secret':['سر','خفي','باطن','نيه','اخلاص','ضمير'],'depth':['عمق','اعماق','باطن'],'near':['قريب','قرب','اقرب','يسمع'],'closeness':['قرب','اقرب'],'focus':['تركيز','انتباه','وعي','يقظه'],
 'view':['نظر','راي','شاهد'],'build':['بناء','بني','اساس','عمار'],'system':['نظام','قانون','سنه'],'repeat':['تكرار','مرارا','دائما'],'speed':['سرعه','بسرعه','عجل','فورا'],'drink':['شرب','كاس','ارتوي'],
 'start':['بدا','ابدا','ابتداء','اول','انطلق'],'revelation':['وحي','انزل','تنزيل'],'worship':['عباده','عبد','طاعه','تعبد'],'community':['مجتمع','اسره','عائله','جيران'],'spirit':['روح','نفس','تزكيه'],'mind':['عقل','فكر','تفكر','تامل','ذهن'],'sky':['سماء','فوق','علا','غيم'],
}
def _base(k): return re.sub(r'(\d+[a-z]?|[2-9]|w)$','',k) if len(k)>3 else re.sub(r'\d+$','',k)
import json,os
try: LIBTAGS=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'icons_lib_tags.json')))
except Exception: LIBTAGS={}
def tags(key):
    if key in LIBTAGS: return LIBTAGS[key]
    b=_base(key);return KEYTAGS.get(key) or KEYTAGS.get(b) or KEYTAGS.get(re.sub(r'\d+','',key)) or []
def concepts(text):
    toks=[]
    for w in norm(text).split():
        w=re.sub(r'^(و|ف|ب|ل)?(ال)?','',w) if len(w)>3 else w
        if w: toks.append(w)
    found={}
    for c,stems in LEX.items():
        for st in stems:
            ex=st.endswith('$');st=st.rstrip('$')
            if any((t==st) if ex else (t.startswith(st) and len(t)<=len(st)+3) for t in toks): found[c]=found.get(c,0)+1;break
    return found
def pick(text,keys,recent=()):
    """best icon key for the text, never one used in `recent`; None when nothing matches"""
    cs=concepts(text);best=None;bs=0
    for k in keys:
        if k in recent: continue
        sc=sum(cs.get(t,0) for t in tags(k))
        if sc>bs: best,bs=k,sc
    return best
def describe(keys): return ', '.join(f"{k} ({'/'.join(tags(k)) or 'generic'})" for k in keys)
