#!/usr/bin/env python3
"""فريق الذكاء الاصطناعي: كل نموذج بدور مطوّر. المفاتيح من متغيرات البيئة فقط."""
import json, os, sys, urllib.request, urllib.error, datetime, pathlib

RULES = """قيود اللعبة (squad3d، لعبة مركبات مسلّحة ثلاثية الأبعاد، محرك Redot/Godot 4.5، GDScript، موبايل أفقي 1280x576):
- بلا دم، بلا موسيقى (مؤثرات صوتية فقط)، بلا جنود أو بشر أو حيوانات أو روبوتات، بلا شخصيات غير محتشمة.
- المركبات فقط: دبابات، مدرعات، طائرات، مروحيات، أبراج.
- الزعيم اسمه «الحارس الأكبر». لا محتوى ديني في هذه اللعبة.
- الأولوية: الواقعية، إحساس القتال مثل Call of Duty وMWT Tank Battles، أداء مقبول على الهاتف.
أجب بالعربية، باختصار وبنقاط عملية قابلة للتنفيذ، ولا تخترع ميزات غير ممكنة في المحرك."""

ROLES = {
  "mission": ("gemini", "مصمم المهام وأسلوب اللعب",
     "أنت مصمم مهام وأسلوب لعب محترف. اقترح مهامًا جديدة متنوعة (هدف، شرط فوز/خسارة، مهام جانبية، أحداث أثناء المهمة) وتدرّجًا للصعوبة."),
  "story": ("gemini", "كاتب القصة والحوار",
     "أنت كاتب قصة وحوار عسكري خيالي. اكتب نصوص إيجاز المهمة ورسائل الراديو القصيرة (≤150 حرفًا للإيجاز) بلا محتوى ديني وبلا بشر أو دم."),
  "review": ("mistral", "مراجع الكود",
     "أنت مراجع كود GDScript صارم. ابحث عن أخطاء فعلية، تسريبات ذاكرة، كلفة أداء على الهاتف، وحالات حدّية. اذكر السطر أو الدالة وسبب الخطأ والإصلاح المقترح."),
  "realism": ("mistral", "ناقد الواقعية والأسلحة",
     "أنت خبير إحساس قتالي وواقعية. اقترح تحسينات للأسلحة (ارتداد، مدى، سقوط القذيفة، ضرر، تبريد)، والتفاعل معها، والمؤثرات، بما يناسب لعبة مركبات على الموبايل."),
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
        names = [m["name"].split("/")[-1] for m in ms if "generateContent" in m.get("supportedGenerationMethods", []) and "flash" in m["name"] and "image" not in m["name"] and "tts" not in m["name"]]
        return sorted(names, reverse=True)[:5]
    except Exception:
        return []

def ask_gemini(system, prompt, images=()):
    k = key("GEMINI_KEY", "GEMINI_API_KEY", "GOOGLE_API_KEY")
    if not k: return "⚠ لا يوجد مفتاح Gemini (GEMINI_KEY)"
    errs = []
    import base64
    parts = [{"text": prompt}]
    for im in images:
        pth = pathlib.Path(im)
        if pth.exists():
            parts.append({"inline_data": {"mime_type": "image/png" if pth.suffix == ".png" else "image/jpeg", "data": base64.b64encode(pth.read_bytes()).decode()}})
    for m in _gem_models(k) + ["gemini-3.8-flash"]:
        r = post(f"https://generativelanguage.googleapis.com/v1beta/models/{m}:generateContent?key={k}", {},
                 {"systemInstruction": {"parts": [{"text": system}]}, "contents": [{"parts": parts}]})
        try:
            return r["candidates"][0]["content"]["parts"][0]["text"]
        except Exception:
            errs.append(m + ": " + r.get("_err", str(r))[:160])
    return "⚠ فشل Gemini: " + " | ".join(errs)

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

def main():
    task = pathlib.Path("ai/task.md").read_text(encoding="utf8").strip()
    roles = [l.split(":", 1)[1].strip() for l in task.splitlines() if l.lower().startswith("roles:")]
    wanted = [x.strip() for x in roles[0].split(",")] if roles else list(ROLES)
    body = "\n".join(l for l in task.splitlines() if not l.lower().startswith("roles:"))
    code = ""
    if "review" in wanted or "realism" in wanted:
        code = pathlib.Path("squad3d/main.gd").read_text(encoding="utf8")[:150000]
    out = [f"# تقرير فريق الذكاء الاصطناعي — {datetime.datetime.utcnow():%Y-%m-%d %H:%M} UTC\n", f"## المهمة\n{body}\n"]
    for r in wanted:
        if r not in ROLES: continue
        prov, title, role_sys = ROLES[r]
        prompt = body + ("\n\n--- main.gd (مقتطع) ---\n" + code if r in ("review", "realism") else "")
        ans = (ask_gemini if prov == "gemini" else ask_mistral)(role_sys + "\n\n" + RULES, prompt)
        if ans.startswith("⚠") and prov == "mistral":
            why = ans[:400]
            ans = "(احتياط: Gemini بدل Mistral — سبب فشل Mistral: " + why + ")\n" + ask_gemini(role_sys + "\n\n" + RULES, prompt)
        out.append(f"## {title} ({prov})\n{ans}\n")
    p = pathlib.Path("ai/report.md")
    p.write_text("\n".join(out), encoding="utf8")
    print(p.read_text(encoding="utf8")[:3000])

main()
