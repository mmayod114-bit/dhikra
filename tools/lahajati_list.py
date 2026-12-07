#!/usr/bin/env python3
"""يسرد أصوات/لهجات/أنماط أداء lahajati.ai إلى ai/lahajati_options.json (يحتاج LAHAJATI_API_KEY)."""
import json, os, urllib.request
k = os.environ.get("LAHAJATI_API_KEY", "").strip()
out = {}
for n in ("voices", "dialect", "performance"):
    req = urllib.request.Request(f"https://lahajati.ai/api/v1/{n}-absolute-control", headers={"Authorization": "Bearer " + k})
    try:
        out[n] = json.load(urllib.request.urlopen(req, timeout=60))
    except Exception as e:
        out[n] = {"error": str(e)[:200]}
open("ai/lahajati_options.json", "w", encoding="utf8").write(json.dumps(out, ensure_ascii=False, indent=1))
print({a: (len(b) if isinstance(b, (list, dict)) else b) for a, b in out.items()})
