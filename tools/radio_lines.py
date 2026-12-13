#!/usr/bin/env python3
"""يولّد حوارات الراديو للسكان عبر فريق Gemini (مفاتيح متعددة) إلى mirage/data/radio_lines.json
هيكل: {مكان: {موضوع: [جمل]}}. خمسة أماكن × 8 مواضيع × 6 جمل بلا تكرار، لكل مكان مواضيعه الخاصة.
الاستدعاء: python3 tools/radio_lines.py   (يُكمل الناقص فقط)"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
import ai_team as T
OUT = "mirage/data/radio_lines.json"
PLACES = {
 "city": "المدينة الأساسية «نداء المدينة القديمة»: سوق مزدحم مظلّل بمظلة فاخرة، ساحة بنافورة، حرس، تجار، ميكانيكيون، أرشيف مخطوطات، ساعة الصفر القادمة",
 "oasis": "قرية الواحة: بئر الساحة، نخيل، قوافل عابرة، شحّ قطع الغيار، زحف الكثبان",
 "quarry": "قرية الحجّارين: محاجر، آلات حفر، غبار، عقود توريد الحجارة، انهيارات",
 "outpost": "مخفر الكثبان: حرس حدود، عواصف رملية، إشارات لاسلكية غامضة، دوريات",
 "town": "بلدة الأحجار: سوق أسبوعي كبير، ورش، قوافل، شائعات المدن، ممرات تجارية",
}
RULES = """فكّر بعمق. اكتب حوارات راديو قصيرة تقولها آلات (لا بشر ولا حيوانات ولا دم ولا موسيقى) في عالم المنقِّب.
الفصحى الكلاسيكية الخفيفة، ونهايات الجمل بالسكون، كل جملة 8 إلى 22 كلمة، بنبرة مختلفة، دون تكرار أفكار أو صياغات بين الجمل.
كل موضوع يختلف تمامًا عن غيره: أخبار، إشاعات، تحذيرات، فكاهة آلية خفيفة، طقس الرمال، تجارة، أسرار الأرشيف، طلبات مساعدة.
أجب JSON فقط بلا شرح: {"مواضيع": {"اسم الموضوع": ["جملة", ...6 جمل]}} بثمانية مواضيع."""
data = json.load(open(OUT, encoding="utf-8")) if os.path.exists(OUT) else {}
for pl, desc in PLACES.items():
    if pl in data and len(data[pl]) >= 8: continue
    for _ in range(3):
        try:
            r = T.ask_gemini(RULES, f"المكان: {desc}\nاكتب الثمانية مواضيع الخاصة بهذا المكان فقط.")
            j = json.loads(re.search(r"\{.*\}", r, re.S).group(0))["مواضيع"]
            if len(j) >= 6: data[pl] = {k: [s.strip() for s in v][:6] for k, v in j.items()}; break
        except Exception as e: print("  خطأ", pl, str(e)[:120])
    print(pl, len(data.get(pl, {})), flush=True)
os.makedirs("mirage/data", exist_ok=True)
json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
