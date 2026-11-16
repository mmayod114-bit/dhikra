import os, sys, time, shutil, subprocess
from gradio_client import Client

SUFFIX = ", single object, centered, isolated on a plain neutral grey background, photorealistic game asset, detailed PBR materials, soft studio lighting, no people, no animals, no text"
OUT = "godot_game/models_custom"
os.makedirs(OUT, exist_ok=True)
tok = os.environ.get("HF_TOKEN") or None

def client(name):
    for i in range(4):
        try:
            return Client(name, hf_token=tok) if tok else Client(name)
        except Exception as e:
            print("client fail", name, str(e)[:120]); time.sleep(20)
    raise SystemExit("no client " + name)

flux = client("black-forest-labs/FLUX.1-schnell")
sf3d = client("stabilityai/stable-fast-3d")
print(sf3d.view_api(return_format="str")[:1500] if hasattr(sf3d, "view_api") else "")

lines = [l.strip() for l in open("scripts/items.txt", encoding="utf-8") if "|" in l]
done = 0
for ln in lines:
    name, prompt = ln.split("|", 1)
    dst = "%s/g_%s.glb" % (OUT, name)
    if os.path.exists(dst):
        continue
    ok = False
    for attempt in range(6):
        try:
            res = flux.predict(prompt + SUFFIX, 0, True, 768, 768, 4, api_name="/infer")
            img = res[0]
            from gradio_client import handle_file
            r = None
            for opts in (("Triangle", 6000, 1024), ("None", -1, 1024)):
                try:
                    r = sf3d.predict(handle_file(img), 0.85, opts[0], opts[1], opts[2], api_name="/run_button")
                    break
                except Exception as e2:
                    print("sf3d opt fail", opts, str(e2)[:160])
            if r is None:
                raise RuntimeError("sf3d failed")
            glb = r[1] if isinstance(r, (list, tuple)) else r
            shutil.copy(glb, dst)
            print("OK", name, os.path.getsize(dst) // 1024, "KB")
            ok = True
            break
        except Exception as e:
            msg = str(e)
            print("retry", name, attempt, msg[:160])
            time.sleep(90 if "quota" in msg.lower() or "gpu" in msg.lower() else 25)
    done += ok
    if done and done % 8 == 0:
        subprocess.run("git add -f godot_game/models_custom && git commit -qm 'gen3d partial' && git pull --rebase -q && git push -q", shell=True)
print("done", done)
