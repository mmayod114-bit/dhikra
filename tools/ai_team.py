#!/usr/bin/env python3
"""فريق الذكاء الاصطناعي: كل نموذج بدور مطوّر. المفاتيح من متغيرات البيئة فقط."""
import json, os, sys, urllib.request, urllib.error, datetime, pathlib
sys.path.insert(0, os.path.dirname(__file__))
from ai_guard import check as guard

RULES = """قاعدة أساسية: لا تلجأ لأقرب خيار وأسهله؛ اختر أفضل خيار وأقوى نتيجة حتى لو كان صعبًا، ولا تسلّم مسودة بدائية أو ضعيفة، ولا تماطل: قدّم أفضل ما عندك مباشرة كاملًا ومتقنًا.\nقيد شرعي صارم: لا تستعمل عبارات دينية أو دعائية أو تشبّهًا بها على لسان آلة (مثل «في حفظ النظام»، «حياك الله»، «استودعناك»، «عسى»، «السلام على»، «مباركة»، ذكر الله أو الأرواح أو السحر أو الدهر). الوداع والترحيب بعبارات محايدة (أهلاً بك، إلى اللقاء، بالتوفيق في عملك).\nالتزم أيضًا بميثاق الهندسة المرفق في ai/MANDATE.md (صرامة Redot 3D: بلا كود ناقص ولا رموز مخترعة، حالات وقفل أفعال، طبقات تصادم، Poly Haven 2K/4K، ذاكرة وإطارات).\nفكّر بعمق قبل كل إجابة، وبدقة عالية بمستوى Unreal وAAAA، ولا تقبل بحل ضعيف أو عام.
قيود اللعبة (mirage «المنقِّب»، عالم مفتوح مثل Assassin's Creed Mirage، محرك Redot/Godot 4.5، GDScript، موبايل):
- اللاعب والشخصيات آلات (لا بشر ولا حيوانات ولا ذوات أرواح)، بلا دم، بلا موسيقى (مؤثرات فقط)، بلا مخالفات شرعية.
- القصة الرئيسية «ساعة الصفر»، الخريطة الأولى «نداء المدينة القديمة». الحوار بالعربية الفصحى الطبيعية، صوت ذكوري.
- المعيار: جودة AAAA كأنها Unreal، وأداء مقبول على الهاتف. أجب بالعربية، باختصار وبنقاط عملية، ولا تخترع ميزات غير ممكنة."""

ROLES = {
  "story": ("gemini", "كاتب القصة والحوار", "أنت كاتب حوار وقصة. اكتب حوارات قصيرة لآلات المدينة ونصوص مخطوطات ومهام جانبية (هدف، مكافأة)، بالفصحى الطبيعية، كل سطر ≤120 حرفًا."),
  "art": ("gemini", "ناقد الفن والمظهر", "أنت مدير فن. قارن اللقطات بمظهر Assassin's Creed Mirage وحدّد أكبر الفجوات البصرية (إضاءة، مواد، تنوع، عناصر تشبه البلوكات) مع حلول قابلة للتنفيذ في Godot."),
  "research": ("gemini", "باحث الويب", "أنت باحث. أجب بنقاط قصيرة عن أحدث ممارسات Godot 4.5 للأداء على الهاتف وللعالم المفتوح وأمثلة جاهزة على GitHub."),
  "gaps": ("gemini", "محلل المحرك والنواقص", "أنت مهندس محرك Redot/Godot 4.5 (C++ وGDScript) وخبير Unreal Engine 5. أمامك خريطة المحرك الحقيقية (أصنافه وخصائصه وقيود المصيّرات). أنتج وثيقتين محكمتين بين العلامتين ===KNOWLEDGE=== و ===GAPS===: (1) ===KNOWLEDGE===: معرفة دائمة عن المحرك لنعتمد عليها لاحقًا: ما يملكه فعلًا (مع أسماء الأصناف والخصائص الحقيقية فقط)، وقيود مصيّر Compatibility على الهاتف، وما يعمل على Android وما لا يعمل، وأفضل الممارسات. (2) ===GAPS===: قائمة بكل ما ينقصنا مقارنة بمزايا Unreal (فيزياء Chaos والتحطيم، Nanite/LOD، Lumen/GI، Niagara، Control Rig/IK، Mass AI والحشود، Sequencer، PCG، World Partition والبث، المياه، الطقس، الصوت المكاني، Gameplay Ability، Motion Matching…) مرتبة بالأثر، ولكل بند: ماذا يوفّره المحرك الآن، والنقص الفعلي، والحل الأمثل بأحد ثلاثة: وحدة GDScript/shader داخل اللعبة، أو GDExtension، أو تعديل C++ للمحرك (الملف/الدالة)، مع الجهد (ساعات) والمخاطر وأداء الهاتف. لا تخترع رموزًا غير موجودة في الخريطة، وإن لم تتأكد فاكتب «يحتاج تحققًا»."),
  "engine": ("gemini", "مهندس المحرك", "أنت مهندس محرك Redot/Godot 4.5 مفتوح المصدر (C++). اقرأ احتياجاتنا ومقتطفات المصدر المرفقة، وقدّم لكل حاجة: السبب الجذري، وأصغر تعديل آمن كـ diff جاهز (الملف/الدالة)، أو بديلًا بلا بناء محرك إن كان أرخص، مع الخطر والاختبار. لا تخترع رموزًا غير موجودة في المقتطفات؛ إن نقصك ملف فاذكره بالاسم."),
  "audit": ("gemini", "المدقق الشامل", "أنت مدقق كود أول وكبير مهندسي ألعاب Redot/Godot 4.5. افحص كل الكود المرفق فعلًا سطرًا سطرًا. اكتب تقريرًا طويلًا مفصّلًا بالعربية داخل الرسالة نفسها: (1) أخطاء حقيقية مؤكدة (ملف ودالة وسطر وسبب وإصلاح بكود)، (2) خطر الأداء على الهاتف، (3) مشاكل فيزياء وتصادم وتنفق، (4) فجوات الواقعية والتفاعل، (5) ميزات ناقصة قوية مرتبة بالأثر مع كود جاهز لأهمها. لا تخترع رموزًا غير موجودة؛ استشهد بالأسطر."),
  "review": ("gemini", "مراجع الكود", "أنت مراجع كود GDScript صارم. راجع الكود المرفق فعليًا واذكر اسم الدالة والسطر. ابحث عن أخطاء فعلية، تسريبات ذاكرة، وكلفة أداء على الهاتف، وحلول محددة."),
}

def post(url, headers, body):
    req = urllib.request.Request(url, json.dumps(body).encode(), {"Content-Type": "application/json", **headers})
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        return {"_err": f"HTTP {e.code}: {e.read().decode()[:300]}"}
    except Exception as e:
        return {"_err": str(e)[:300]}

def _all_secrets():
    try:
        return json.loads(os.environ.get("ALL_SECRETS", "{}") or "{}")
    except Exception:
        return {}

def key(*names):
    for n in names:
        v = os.environ.get(n, "").strip()
        if v:
            return v
    word = names[0].split("_")[0]
    for n, v in _all_secrets().items():
        if word in n.upper() and v and v.strip():
            return v.strip()
    return ""

def _key_old(*names):
    for n in names:
        v = os.environ.get(n, "").strip()
        if v:
            return v
    return ""

def _gem_models(k):
    try:
        with urllib.request.urlopen(f"https://generativelanguage.googleapis.com/v1beta/models?key={k}&pageSize=200", timeout=60) as r:
            ms = json.load(r).get("models", [])
        names = [m["name"].split("/")[-1] for m in ms if "generateContent" in m.get("supportedGenerationMethods", []) and ("flash" in m["name"] or ("pro" in m["name"] and os.environ.get("GEM_PRO"))) and "image" not in m["name"] and "tts" not in m["name"]]
        return sorted(names, key=lambda n: ("pro" not in n, n), reverse=False)[:6] if os.environ.get("GEM_PRO") else sorted(names, reverse=True)[:5]
    except Exception:
        return []

_GEM_N = [0]

def _gem_keys():
    """كل مفاتيح Gemini (GEMINI_API_KEY / _2 / _3 / KEY4 ...) بلا تكرار."""
    seen, ks = set(), []
    pool = dict(_all_secrets())
    for n in ("GEMINI_KEY", "GEMINI_API_KEY", "GOOGLE_API_KEY"):
        if os.environ.get(n, "").strip():
            pool.setdefault(n, os.environ[n].strip())
    for n in sorted(pool):
        v = (pool[n] or "").strip()
        if n.upper().startswith("GEMINI") and v and v not in seen:
            seen.add(v); ks.append(v)
    return ks

def ask_gemini(system, prompt, images=()):
    """يوزّع الطلبات على مفاتيح Gemini بالتناوب، وينتقل للتالي عند الفشل."""
    ks = _gem_keys()
    if not ks: return "⚠ لا يوجد مفتاح Gemini"
    i = _GEM_N[0] % len(ks); _GEM_N[0] += 1
    errs = []
    for k in ks[i:] + ks[:i]:
        a = _ask_gemini_key(k, system, prompt, images)
        if not a.startswith("⚠"):
            return a
        errs.append(a[:120])
    return "⚠ فشلت كل مفاتيح Gemini: " + " | ".join(errs)

def _ask_gemini_key(k, system, prompt, images=()):
    errs = []
    import base64
    parts = [{"text": prompt}]
    for im in images:
        pth = pathlib.Path(im)
        if pth.exists():
            parts.append({"inline_data": {"mime_type": "image/png" if pth.suffix == ".png" else "image/jpeg", "data": base64.b64encode(pth.read_bytes()).decode()}})
    for m in _gem_models(k) + ["gemini-3.8-flash"]:
        r = post(f"https://generativelanguage.googleapis.com/v1beta/models/{m}:generateContent?key={k}", {},
                 {"systemInstruction": {"parts": [{"text": system}]}, "contents": [{"parts": parts}], "generationConfig": {"maxOutputTokens": 60000}})
        try:
            return r["candidates"][0]["content"]["parts"][0]["text"]
        except Exception:
            errs.append(m + ": " + r.get("_err", str(r))[:160])
    return "⚠ فشل Gemini: " + " | ".join(errs)

def ask_brave(system, prompt):
    """Brave Answers API. النموذج الخلفي غير معلن من Brave؛ نمنع أي اسم محظور ونفحص الردّ."""
    k = key("BRIVE_AI", "BRAVE_API_KEY", "BRAVE_KEY", "BRIVE_API_KEY", "BRIVE_KEY")
    if not k: return "⚠ لا يوجد مفتاح Brave"
    url = "https://api.search.brave.com/res/v1/chat/completions"
    guard(url, "brave", what="brave config")
    r = post(url, {"x-subscription-token": k},
             {"model": "brave", "stream": False, "messages": [{"role": "user", "content": (system + "\n\n" + prompt)[:12000]}]})
    try:
        guard(r.get("model"), what="brave response model")
        return r["choices"][0]["message"]["content"]
    except RuntimeError as e:
        return "⚠ " + str(e)
    except Exception:
        return "⚠ فشل Brave: " + r.get("_err", str(r))[:200]

def ask_zai(system, prompt):
    """Z.ai (Zhipu GLM-4.7-Flash). مع الحارس."""
    k = key("ZAI_KEY", "ZAI_API_KEY", "Z_AI_API_KEY", "ZHIPU_API_KEY", "ZAI")
    if not k: return "⚠ لا يوجد مفتاح Z.ai"
    url = "https://api.z.ai/api/paas/v4/chat/completions"
    last = ""
    for m in ("glm-4.7-flash", "glm-4.5-flash"):
        guard(url, m, what="zai config")
        r = post(url, {"Authorization": "Bearer " + k},
                 {"model": m, "temperature": 0.3, "stream": False,
                  "messages": [{"role": "system", "content": system}, {"role": "user", "content": prompt[:90000]}]})
        try:
            guard(r.get("model"), what="zai response model")
            return r["choices"][0]["message"]["content"]
        except RuntimeError as e:
            return "⚠ " + str(e)
        except Exception:
            last = m + ": " + r.get("_err", str(r))[:200]
    return "⚠ فشل Z.ai: " + last

def ask_mistral(system, prompt):
    k = key("MISTRAL_API_KEY", "MISTRAL_KEY")
    if not k: return "⚠ لا يوجد مفتاح Mistral (MISTRAL_API_KEY)"
    errs = []
    for m in ("mistral-large-latest", "codestral-latest", "mistral-medium-latest", "mistral-small-latest", "open-mistral-nemo"):
        r = post("https://api.mistral.ai/v1/chat/completions", {"Authorization": "Bearer " + k},
                 {"model": m, "temperature": 0.3,
                  "messages": [{"role": "system", "content": system}, {"role": "user", "content": prompt[:90000]}]})
        try:
            return r["choices"][0]["message"]["content"]
        except Exception:
            errs.append(m + ": " + r.get("_err", str(r))[:90])
    return "⚠ فشل Mistral: " + " | ".join(errs)

def _knowledge():
    t = ""
    for f in ("ai/ENGINE_KNOWLEDGE.md", "ai/UNREAL_GAPS.md"):
        q = pathlib.Path(f)
        if q.exists(): t += f"\n\n--- {f} (معرفة محفوظة عن المحرك والنواقص) ---\n" + q.read_text(encoding="utf8")[:40000]
    return t

def main():
    global RULES
    RULES += _knowledge()
    task = pathlib.Path("ai/task.md").read_text(encoding="utf8").strip()
    roles = [l.split(":", 1)[1].strip() for l in task.splitlines() if l.lower().startswith("roles:")]
    wanted = [x.strip() for x in roles[0].split(",")] if roles else list(ROLES)
    body = "\n".join(l for l in task.splitlines() if not l.lower().startswith("roles:"))
    code = ""
    if "review" in wanted:
        code = "\n".join(pathlib.Path(f).read_text(encoding="utf8") for f in ["mirage/main.gd","mirage/lib/quarter.gd","mirage/lib/interact.gd","mirage/lib/world.gd"])[:85000]
    out = [f"# تقرير فريق الذكاء الاصطناعي — {datetime.datetime.utcnow():%Y-%m-%d %H:%M} UTC\n", f"## المهمة\n{body}\n"]
    for r in wanted:
        if r not in ROLES: continue
        prov, title, role_sys = ROLES[r]
        prompt = body + ("\n\n--- main.gd (مقتطع) ---\n" + code if r in ("review",) else "")
        if r == "audit":
            allc = ""
            for f in sorted(pathlib.Path("mirage").rglob("*.gd")):
                if "assets" in f.parts: continue
                allc += f"\n\n===== {f} =====\n" + f.read_text(encoding="utf8")
            prompt += "\n\n--- كود اللعبة كاملًا ---\n" + allc[:600000]
        if r == "gaps":
            mp = pathlib.Path("ai/engine_map.txt"); aud = pathlib.Path("ai/report_audit_last.md")
            prompt += "\n\n--- خريطة المحرك ---\n" + (mp.read_text(encoding="utf8")[:230000] if mp.exists() else "(غير متوفرة)")
            allc = ""
            for f in sorted(pathlib.Path("mirage").rglob("*.gd")):
                if "assets" in f.parts: continue
                allc += f"\n===== {f} =====\n" + f.read_text(encoding="utf8")
            prompt += "\n\n--- كود لعبتنا (لمعرفة ما نملكه) ---\n" + allc[:300000]
        if r == "engine":
            ex = "".join(pathlib.Path(f).read_text(encoding="utf8") + "\n" for f in ("tools/engine_needs.md", "ai/MANDATE.md") if pathlib.Path(f).exists())
            ex += pathlib.Path("ai/engine_src.txt").read_text(encoding="utf8") if pathlib.Path("ai/engine_src.txt").exists() else ""
            prompt += "\n\n--- احتياجاتنا + الميثاق + مقتطفات مصدر المحرك ---\n" + ex[:85000]
        if prov == "zai":
            ans = ask_zai(role_sys + "\n\n" + RULES, prompt)
            if ans.startswith("⚠"):
                ans = "(احتياط: Gemini؛ " + ans[:200] + ")\n" + ask_gemini(role_sys + "\n\n" + RULES, prompt)
            out.append(f"## {title} ({prov})\n{ans}\n")
            continue
        if prov == "brave":
            ans = ask_brave(role_sys + "\n\n" + RULES, prompt)
            out.append(f"## {title} ({prov})\n{ans}\n")
            continue
        ans = ask_gemini(role_sys + "\n\n" + RULES, prompt, sorted(str(x) for x in pathlib.Path("ai").glob("shot_*.jpg"))) if (prov == "gemini" and r == "art") else (ask_gemini if prov == "gemini" else ask_mistral)(role_sys + "\n\n" + RULES, prompt)
        if ans.startswith("⚠") and prov == "mistral":
            why = ans[:400]
            ans = "(احتياط: Gemini بدل Mistral — سبب فشل Mistral: " + why + ")\n" + ask_gemini(role_sys + "\n\n" + RULES, prompt)
        if r == "gaps" and "===KNOWLEDGE===" in ans and "===GAPS===" in ans:
            kk, gg = ans.split("===GAPS===", 1)
            pathlib.Path("ai/ENGINE_KNOWLEDGE.md").write_text(kk.split("===KNOWLEDGE===", 1)[1].strip(), encoding="utf8")
            pathlib.Path("ai/UNREAL_GAPS.md").write_text(gg.strip(), encoding="utf8")
        out.append(f"## {title} ({prov})\n{ans}\n")
    p = pathlib.Path("ai/report.md")
    p.write_text("\n".join(out), encoding="utf8")
    print(p.read_text(encoding="utf8")[:3000])

if __name__ == "__main__":
    main()
