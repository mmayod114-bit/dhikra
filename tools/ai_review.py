"""Gemini team reviews the unreviewed Sketchfab assets in releases mass-* from their thumbnails.
Writes ai/asset_review.json (id -> [verdict, note]) and ai/asset_review.md. Resumable."""
import io, json, os, subprocess, sys, time, urllib.error, urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ["ALL_SECRETS"] = json.dumps({k: v for k, v in os.environ.items() if k.startswith("GEMINI") and v})
import ai_team  # noqa: E402  (Gemini only)
from PIL import Image, ImageDraw  # noqa: E402

REPO = os.environ["GITHUB_REPOSITORY"]
TOK = os.environ.get("SKETCHFAB_TOKEN", "")
END = time.time() + float(os.environ.get("MINUTES", "300")) * 60
OUT, MD = "ai/asset_review.json", "ai/asset_review.md"
N = 36

SYSTEM = """أنت مراجع موارد ثلاثية الأبعاد للعبة واقعية. فكّر بعمق. أمامك شبكة صور مرقّمة.
احكم على كل رقم بإحدى: ok (صالح: نبات أو شجر أو صخر أو عمارة أو أثاث أو أداة أو آلة، واقعي وجيد)،
weak (جودة ضعيفة أو كرتوني أو قطعة ممسوحة مشوهة أو غير مفيد)،
banned (كائن حي أو ما يشبهه: إنسان، حيوان، طائر، حشرة، تمثال، وجه أو عينان؛ أو عظام وجماجم ودم؛ أو آلة موسيقية؛ أو رمز أو مبنى ديني: صليب، قبر، مئذنة، معبد، كنيسة، مسجد).
عند أي شك في المحظور اختر banned. أجب بـ JSON فقط: {"0":["ok","وصف من ثلاث كلمات"], ...}"""


def api(path, *extra):
    return subprocess.run(["gh", "api", path, *extra], check=True, capture_output=True).stdout


def fetch(url, headers=()):
    for wait in (5, 30, 120, 0):
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers=dict(headers)), timeout=60).read()
        except urllib.error.HTTPError as e:
            if e.code != 429 or not wait:
                raise
            time.sleep(wait)


def catalog():
    rows = {}
    for i in range(1, 30):
        try:
            rid = api(f"repos/{REPO}/releases/tags/mass-{i}", "-q", ".id").decode().strip()
        except subprocess.CalledProcessError:
            break
        urls = api(f"repos/{REPO}/releases/{rid}/assets?per_page=100", "--paginate", "-q", '.[]|select(.name|startswith("catalog_"))|.url').decode().split()
        for u in urls:
            data = json.loads(api(u, "-H", "Accept: application/octet-stream"))
            for r in data if isinstance(data, list) else data.get("rows", data.get("assets", [])):
                if r.get("source") == "sketchfab":
                    rows[r["id"]] = r
    return rows


def thumb(uid):
    h = {"Authorization": "Token " + TOK} if TOK else {}
    m = json.loads(fetch("https://api.sketchfab.com/v3/models/" + uid, h))
    im = min(m["thumbnails"]["images"], key=lambda x: abs(x["width"] - 256))
    return Image.open(io.BytesIO(fetch(im["url"]))).convert("RGB")


def save(done, rows):
    os.makedirs("ai", exist_ok=True)
    json.dump(done, open(OUT, "w"), ensure_ascii=False, separators=(",", ":"))
    count = {v: sum(1 for x in done.values() if x[0] == v) for v in ("ok", "weak", "banned", "gone")}
    with open(MD, "w") as fh:
        fh.write(f"# مراجعة الموارد\n\nروجع {len(done)} من {len(rows)}: {count}\n\n## محظور (يُحذف من الإصدارات)\n\n")
        for u, x in done.items():
            if x[0] == "banned":
                fh.write(f"- `sk_{u}.zip` ({rows.get(u, {}).get('release', '')}) {x[1]}\n")


def main():
    rows = catalog()
    done = json.load(open(OUT)) if os.path.exists(OUT) else {}
    todo = [u for u in rows if u not in done]
    print("catalog", len(rows), "todo", len(todo))
    fails = 0
    while todo and time.time() < END and fails < 4:
        sheet = Image.new("RGB", (256 * 6, 276 * 6), (20, 20, 20))
        draw, ids = ImageDraw.Draw(sheet), []
        while todo and len(ids) < N:
            u = todo.pop(0)
            try:
                im = thumb(u)
            except urllib.error.HTTPError as e:
                if e.code == 404:
                    done[u] = ["gone", ""]
                continue
            except Exception as e:
                print("thumb", u, str(e)[:80])
                continue
            im.thumbnail((256, 256))
            x, y = len(ids) % 6 * 256, len(ids) // 6 * 276
            sheet.paste(im, (x, y))
            draw.rectangle((x, y + 256, x + 255, y + 275), fill=(0, 0, 0))
            draw.text((x + 6, y + 260), str(len(ids)), fill=(255, 255, 0))
            ids.append(u)
            time.sleep(0.6)
        if not ids:
            break
        sheet.save("/tmp/sheet.jpg", quality=85)
        a = ai_team.ask_gemini(SYSTEM, "احكم على كل الأرقام من 0 إلى %d." % (len(ids) - 1), ["/tmp/sheet.jpg"])
        try:
            verdict = json.loads(a[a.index("{"):a.rindex("}") + 1])
            for i, u in enumerate(ids):
                if str(i) in verdict:
                    done[u] = verdict[str(i)][:2]
            fails = 0
        except Exception:
            fails += 1
            print("gemini", a[:300])
            todo += ids
            time.sleep(90)
        save(done, rows)
        print("done", len(done), "/", len(rows), flush=True)
    save(done, rows)


if __name__ == "__main__":
    main()
