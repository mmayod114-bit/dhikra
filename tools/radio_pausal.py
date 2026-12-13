#!/usr/bin/env python3
"""وقف صحيح: آخر كلمة في كل جملة بلا حركة إعراب نهائية (سكون)، وحركات الإعراب داخل الجملة تبقى كاملة."""
import json, re
P = "mirage/data/radio_lines.json"
D = json.load(open(P, encoding="utf-8"))
HAR = "ًٌٍَُِْ"
def pausal(s):
    s = s.strip().rstrip(".،؛!؟ ").strip()
    m = re.search(r"(\S+)$", s)
    if not m: return s
    return s[:m.start()] + re.sub("[" + HAR + "]+$", "", m.group(1))
n = 0
for pl, tps in D.items():
    for tp, ls in tps.items():
        for i, l in enumerate(ls):
            x = pausal(l)
            if x != l: ls[i] = x; n += 1
json.dump(D, open(P, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("عُدّلت", n)
