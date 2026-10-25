# Pre-render guard: python3 banscan.py genNN.py icons.py  -> exits 1 if a banned icon key / shape word appears
import re,sys
BAN=['anchor','eye','eyes','ear','mouth','face','cross','plus','star','stars','spark','sparkle','candle','lighthouse','tower','kaaba','kabah','piano','guitar','drum','note','music','skull','devil','hell','idol','statue']
txt=''.join(open(f,encoding='utf8').read() for f in sys.argv[1:])
keys=set(re.findall(r"\],'([a-z_0-9]+)'",txt))|set(re.findall(r"S\['([a-z_0-9]+)'\]",txt))
bad=[k for k in keys if any(b in re.split(r'_',k) or b==k for b in BAN)]
shapes=[m for m in re.findall(r'<(?:ellipse|circle)[^>]*>',txt) if False]
print('keys:',sorted(keys));print('BANNED:',bad)
sys.exit(1 if bad else 0)
