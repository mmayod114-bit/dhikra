#!/usr/bin/env python3
"""مؤثرات mirage من Freesound (CC0 فقط): بحث، فرز، قصّ، تطبيع، ودمج طبقات.
يعمل في GitHub Actions بالسرّ FREESOUND_KEY. بلا موسيقى ولا أصوات بشر أو حيوان."""
import json, os, re, subprocess, sys, time, urllib.parse, urllib.request
import numpy as np

SR = 44100
OUT = "mirage/audio/sfx"
BAD = re.compile(r"music|song|melod|piano|guitar|sing|chant|choir|violin|drum|beat|synthwave|8.?bit|cartoon|game.?over|"
                 r"voice|vocal|speech|talk|human|man\b|woman|girl|boy|people|crowd|breath|grunt|scream|shout|laugh|cry|"
                 r"bird|dog|cat\b|horse|sheep|cow|animal|insect|frog|bell.?church|adhan|prayer", re.I)
# الاسم: (بحث، نوع، العدد، أقصى طول بالثانية، أقصى مدة للمصدر)
# (بحث1;بحث2، يجب أن يطابق الاسم، يُرفض من الاسم، نوع، العدد، أقصى طول، أدنى طول، أقصى مدة للمصدر)
CATS = {
    "step":     ("metal footstep;metal steps", r"step", r"loop", "shots", 6, 0.35, 0.09, 30),
    "jump":     ("servo jump;hydraulic piston short;mechanical spring release", r"servo|piston|hydraul|spring|pneumat", r"walk|loop", "shot", 3, 0.5, 0.15, 10),
    "land":     ("heavy metal impact;metal thud", r"thud|impact|slam|drop", r"loop", "shot", 3, 0.7, 0.25, 10),
    "dash":     ("fast whoosh;swoosh", r"woosh|whoosh|swoosh|swish", r"loop", "shot", 3, 0.6, 0.2, 8),
    "swing":    ("sword swing;blade whoosh", r"swing|swish|whoosh|woosh", r"loop|combo", "shot", 4, 0.45, 0.18, 8),
    "clash":    ("sword clash;sword hit metal", r"clash|sword.?hit|clang", r"loop", "shot", 5, 0.8, 0.18, 10),
    "shot":     ("laser blaster shot;energy weapon shot", r"blaster|laser|energy|plasma", r"charge|loop", "shot", 3, 0.5, 0.15, 6),
    "boom":     ("metal explosion;metal crash", r"explo|crash|boom|bang", r"loop", "shot", 3, 1.6, 0.4, 12),
    "hurt":     ("metal hit dent;metal crunch", r"dent|hit|crunch|impact|steel", r"loop", "shot", 3, 0.6, 0.15, 8),
    "parry":    ("metal ting;metal ping ring", r"ting|ping|ding|clink|ring", r"phone|door|bell|loop", "shot", 2, 0.9, 0.25, 8),
    "servo":    ("servo motor;hydraulic movement", r"servo|hydraul|actuator|robot arm", r"walk|loop", "shot", 3, 0.9, 0.25, 15),
    "clank":    ("metal latch;metal lock clunk;metal clank", r"latch|lock|clank|clunk", r"loop|gate", "shot", 3, 0.6, 0.12, 8),
    "hook":     ("grappling hook;chain throw", r"hook|chain", r"loop", "shot", 2, 0.8, 0.25, 10),
    "pick":     ("coin pickup;coins", r"coin", r"loop|machine", "shot", 2, 0.5, 0.15, 6),
    "paper":    ("page turn;paper rustle", r"paper|page", r"loop|tear", "shot", 2, 0.9, 0.3, 12),
    "ui":       ("interface click;button click soft", r"click|tap", r"door|step|loop|squeak", "shot", 2, 0.15, 0.03, 4),
    "engine":   ("electric motor loop;electric vehicle motor", r"motor|electric|engine", r"horn|start|stop|brake", "loop", 1, 3.0, 2.0, 40),
    "climb":    ("metal scrape;metal slide", r"scrape|slide", r"door|loop", "shot", 3, 0.5, 0.2, 10),
    "amb_sea":  ("water lapping;harbor waves gentle;small waves shore", r"water|wave|lapping", r"horn|ship|engine|storm|fountain|rain", "loop", 1, 12.0, 8.0, 180),
    "amb_wind": ("desert wind;soft wind ambience", r"wind", r"storm|chime|howl", "loop", 1, 12.0, 8.0, 120),
}

# أصوات مركّبة: (الفئة، رقم النسخة، التأخير، الشدة)
MIX = {"transform": [("servo", 0, 0.0, 1.0), ("clank", 0, 0.32, 0.9), ("servo", 1, 0.38, 0.7), ("clank", 1, 0.66, 1.0)],
       "hit_heavy": [("clash", 0, 0.0, 1.0), ("land", 0, 0.01, 0.8)]}

def env(x, ms=5):
    n = int(SR * ms / 1000)
    m = len(x) // n
    return np.sqrt((x[:m * n].reshape(m, n) ** 2).mean(1) + 1e-12), n

def finish(x, peak=0.84):
    x = x - x.mean()
    a, b = int(SR * 0.002), min(int(SR * 0.04), len(x) // 3)
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b) ** 2
    return x * (peak / (np.abs(x).max() + 1e-9))

def onsets(x, maxlen):
    """مقاطع منفصلة: تبدأ عند قفزة الطاقة وتنتهي حين تخفت 32 ديسيبل"""
    e, n = env(x)
    top = e.max()
    out, i = [], 0
    while i < len(e):
        if e[i] > top * 0.18:
            s = max(0, i - 1)
            pk = e[i:i + 8].max()
            j = i + 1
            while j < len(e) and (j - s) * n < maxlen * SR and not (e[j:j + 6] < pk * 0.025).all():
                j += 1
            seg = x[s * n:j * n].copy()
            if len(seg) > SR * 0.05:
                crest = np.abs(seg).max() / (np.sqrt((seg ** 2).mean()) + 1e-9)
                out.append((float(pk * min(crest, 8.0)), seg))
            i = j + 4
        else:
            i += 1
    return out

def loop(x, length):
    """أثبت نافذة، ثم مزج ذيلها برأسها كي لا تُسمع نقطة الإعادة"""
    f = int(SR * min(0.6, length * 0.15))
    want = int(SR * length) + f
    if len(x) < want:
        want = len(x)
        f = want // 6
    best, cost = 0, 1e9
    for s in range(0, len(x) - want + 1, SR // 2):
        e, _ = env(x[s:s + want], 100)
        c = e.std() / (e.mean() + 1e-9)
        if c < cost:
            best, cost = s, c
    w = x[best:best + want].copy()
    t = np.linspace(0, 1, f)
    w[:f] = w[:f] * np.sqrt(t) + w[-f:] * np.sqrt(1 - t)
    w = w[:-f]
    return w * (0.5 / (np.abs(w).max() + 1e-9))

def decode(path):
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-af", "highpass=f=40", "-f", "f32le", "-"],
                       capture_output=True, check=True)
    return np.frombuffer(p.stdout, np.float32).astype(np.float64)

def save(x, name):
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    f"{OUT}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)
    print(f"  {name}.ogg {len(x) / SR:.2f}s peak={np.abs(x).max():.2f}")

def search(key, q, maxdur, sort):
    url = "https://freesound.org/apiv2/search/text/?" + urllib.parse.urlencode({
        "query": q, "token": key, "page_size": 40, "sort": sort,
        "fields": "id,name,duration,previews,username,tags,url,avg_rating,num_downloads",
        "filter": f'license:"Creative Commons 0" duration:[0.1 TO {maxdur}]'})
    return json.load(urllib.request.urlopen(url, timeout=60))["results"]

def main():
    key = os.environ["FREESOUND_KEY"]
    os.makedirs(OUT, exist_ok=True)
    credits, made, missing = [], {}, []
    for f in os.listdir(OUT):  # لا يبقى صوت قديم مرفوض
        if f.endswith((".ogg", ".import")):
            os.remove(os.path.join(OUT, f))
    for cat, (q, need, deny, kind, count, maxlen, minlen, maxdur) in CATS.items():
        print(cat)
        found = []
        for query in q.split(";"):
            try:
                found += search(key, query, maxdur, "score")
            except Exception as e:  # لا يُطبع الرابط لأن فيه المفتاح
                print("  search failed:", type(e).__name__)
        found = list({r["id"]: r for r in found if re.search(need, r["name"], re.I) and not re.search(deny, r["name"], re.I)
                      and not BAD.search(r["name"] + " " + " ".join(r.get("tags", [])))}.values())
        # الأفضل: الأكثر تنزيلًا وتقييمًا بين المطابق
        found = sorted(found[:30], key=lambda r: -(r.get("avg_rating", 0) + np.log10(r.get("num_downloads", 0) + 1)))
        parts = []
        for r in found[:10]:
            if len(parts) >= count:
                break
            raw = f"/tmp/fs_{r['id']}.ogg"
            try:
                with open(raw, "wb") as fh:
                    fh.write(urllib.request.urlopen(r["previews"]["preview-hq-ogg"], timeout=90).read())
                x = decode(raw)
            except Exception as e:
                print("  skip", r["id"], type(e).__name__)
                continue
            if len(x) < SR * 0.08 or np.abs(x).max() < 0.02:
                continue
            if kind == "loop":
                if len(x) < SR * minlen:
                    continue
                got = [loop(x, maxlen)]
            else:
                segs = [s for s in onsets(x / np.abs(x).max(), maxlen) if len(s[1]) >= SR * minlen]
                segs.sort(key=lambda s: -s[0])
                got = [finish(s) for _, s in segs[:count if kind == "shots" else 1]]
            if got:
                parts += got
                credits.append(f"{cat} | {r['name']} | {r['username']} | CC0 | {r['url']}")
            time.sleep(1)
        for i, p in enumerate(parts[:count]):
            save(p, f"{cat}_{i}")
        made[cat] = parts[:count]
        if not parts:
            missing.append(cat)
    for name, layers in MIX.items():
        use = [(made[c][i % len(made[c])], d, g) for c, i, d, g in layers if made.get(c)]
        if not use:
            continue
        x = np.zeros(max(int(d * SR) + len(p) for p, d, g in use))
        for p, d, g in use:
            x[int(d * SR):int(d * SR) + len(p)] += p * g
        print(name)
        save(finish(x), f"{name}_0")
    with open(f"{OUT}/CREDITS.txt", "w", encoding="utf-8") as fh:
        fh.write("\n".join(credits) + "\n")
    print("MISSING:", missing)
    if len(missing) > len(CATS) // 2:
        sys.exit(1)

if __name__ == "__main__":
    main()
