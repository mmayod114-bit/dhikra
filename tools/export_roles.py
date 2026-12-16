#!/usr/bin/env python3
"""يولّد ai/roles.json لوحة /console من tools/ai_team.py (مصدر واحد للأدوار والقواعد)."""
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import ai_team as T
root = pathlib.Path(__file__).resolve().parent.parent
rules = T.RULES
for f in ("ai/MANDATE.md", "ai/MANDATE2.md"):
    p = root / f
    if p.exists(): rules += f"\n\n--- {f} ---\n" + p.read_text(encoding="utf8")[:20000]
try: rules += T._knowledge()
except Exception: pass
roles = {k: {"title": v[1], "system": v[2]} for k, v in T.ROLES.items() if v[0] == "gemini"}
out = root / "ai" / "roles.json"
new = json.dumps({"rules": rules, "roles": roles}, ensure_ascii=False, indent=1)
if not out.exists() or out.read_text(encoding="utf8") != new:
    out.write_text(new, encoding="utf8"); print("roles.json updated", len(roles), "roles")
else: print("roles.json unchanged")
