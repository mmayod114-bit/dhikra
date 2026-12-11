#!/usr/bin/env python3
"""حارس: يمنع أي استخدام لنماذج/خدمات OpenAI (gpt, chatgpt, openai, luna, o1/o3/o4, davinci...) في فريق الـAI.
الاستعمال: from ai_guard import check; أو تشغيله مباشرة لفحص المستودع (يفشل إن وجد استعمالًا)."""
import re, sys, pathlib

BANNED = re.compile(r"(gpt|chatgpt|openai|open-ai|luna|davinci|\bo[134]\b|o[134]-mini|oai|api\.openai\.com|openai\.azure)", re.I)

def check(*texts, what="request"):
    """ارفع استثناء إن ظهر أي مصطلح محظور في اسم نموذج/عنوان/ردّ يحمل اسم النموذج."""
    for t in texts:
        if t and BANNED.search(str(t)):
            raise RuntimeError(f"ai_guard: محظور (OpenAI) في {what}: {str(t)[:80]}")

def scan_repo(root="."):
    bad = []
    for pat in ("tools/*.py", ".github/workflows/*.yml"):
        for f in pathlib.Path(root).glob(pat):
            if f.name == "ai_guard.py" or f.name == "ai_guard.yml":
                continue
            for i, l in enumerate(f.read_text(encoding="utf8", errors="ignore").splitlines(), 1):
                if BANNED.search(l):
                    bad.append(f"{f}:{i}: {l.strip()[:100]}")
    return bad

if __name__ == "__main__":
    b = scan_repo()
    print("\n".join(b) if b else "ai_guard: نظيف")
    sys.exit(1 if b else 0)
