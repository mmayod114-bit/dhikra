#!/usr/bin/env python3
"""حارس شرعي للنصوص المنطوقة: يمنع ألفاظًا فيها تشبّه بعبارات دينية أو شركية على لسان آلة/نظام (مثل «في حفظ النظام»)."""
import json, re, sys
BAN = "الله|حفظ|استودع|بارك|مبرك|مبارك|بركة|عسى|إن شاء|ان شاء|السلام|دهر|سبحان|الحمد|بسم|دعاء|والله|لعن|الروح|أرواح|جنة|جحيم|سحر|مقدس|خلود|يا رب|ربي|حياك|رعاك|وفقك"
def scan():
    bad = []
    def walk(x, f):
        if isinstance(x, str):
            m = re.search("(?<![ء-ي])(" + BAN + ")", re.sub("[ً-ْٰ]", "", x))
            if m: bad.append(f"{f}: «{m.group(1)}» في: {x[:60]}")
        elif isinstance(x, dict):
            for v in x.values(): walk(v, f)
        elif isinstance(x, list):
            for v in x: walk(v, f)
    for f in ("mirage/data/radio_lines.json", "mirage/data/vendor_lines.json", "mirage/data/quests.json"):
        try: walk(json.load(open(f, encoding="utf-8")), f.split("/")[-1])
        except FileNotFoundError: pass
    return bad
if __name__ == "__main__":
    b = scan(); print("\n".join(b) or "شرعي: نظيف"); sys.exit(1 if b else 0)
