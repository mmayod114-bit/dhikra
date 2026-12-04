#!/usr/bin/env python3
"""Drip-feed the Dhikra queue into Buffer (YouTube + TikTok + Facebook).
Dry-run by default. Set LIVE=1 AND BUFFER_API_KEY to really create posts.
queue/queue.json entries: {"slug","title","video_url","due_utc","status":"pending"}
"""
import json, os, sys, urllib.request, datetime as dt

ORG = "6ad7b19dd91d8eb8edeed3e5"
CH = {"youtube": "6ad7b1eb778b240e2f6d68c6", "tiktok": "6ad7b42c778b240e2f6d915c", "facebook": "6ad7b3c9778b240e2f6d8616"}
MAX_PER_CHANNEL = int(os.environ.get("MAX_PER_CHANNEL", "9"))  # Buffer free = 10 scheduled / channel
QUEUE = os.environ.get("QUEUE_FILE", "queue/queue.json")
LIVE = os.environ.get("LIVE") == "1"
KEY = os.environ.get("BUFFER_API_KEY", "")

BLOCK = ("اللهم انفعنا بما علمتنا وعلمنا ما ينفعنا 🤍\nتابع «ذِكْرَى» ليصلك تذكير جديد كل يوم، وشارك الفيديو لعلّه يكون سببًا في خير.\n\n"
         "#ذكرى #تذكير #إسلاميات #مقاطع_دينية #دعاء #ذكر_الله #اللهم_صل_على_محمد #shorts #reels")
TT_TAIL = " 🤍 تابع «ذِكْرَى» لتذكير يومي 🤍 #ذكرى #تذكير #إسلاميات #دعاء #fyp"


def api(query, variables=None):
    req = urllib.request.Request("https://api.buffer.com", json.dumps({"query": query, "variables": variables or {}}).encode(),
                                 {"Content-Type": "application/json", "Authorization": "Bearer " + KEY})
    with urllib.request.urlopen(req, timeout=60) as r:
        d = json.load(r)
    if d.get("errors"):
        raise RuntimeError(json.dumps(d["errors"], ensure_ascii=False))
    return d["data"]


def inputs(e):
    t, v, due = e["title"], e["video_url"], e["due_utc"]
    yt_text, fb_text, tt_text = f"{t}\n\n{BLOCK}", f"{t}\n\n{BLOCK}", t + TT_TAIL
    base = lambda ch, text, meta: {"channelId": CH[ch], "text": text, "assets": [{"video": {"url": v}}], "mode": "customScheduled",
                                   "dueAt": due, "schedulingType": "automatic", "metadata": meta}
    return [
        ("youtube", base("youtube", yt_text, {"youtube": {"title": t, "privacy": "public", "categoryId": "22", "madeForKids": False,
                                                          "notifySubscribers": True, "embeddable": True, "license": "youtube", "isAiGenerated": False}})),
        ("tiktok", base("tiktok", tt_text, {"tiktok": {"title": tt_text, "isAiGenerated": False}})),
        ("facebook", base("facebook", fb_text, {"facebook": {"type": "reel"}})),
    ]


def scheduled_counts():
    q = """query($o: OrganizationId!, $c:[ChannelId!]){ posts(first:100, input:{organizationId:$o, filter:{status:[scheduled], channelIds:$c}}){ edges{ node{ id channelId } } } }"""
    d = api(q, {"o": ORG, "c": list(CH.values())})
    n = {k: 0 for k in CH}
    inv = {v: k for k, v in CH.items()}
    for ed in d["posts"]["edges"] or []:
        n[inv[ed["node"]["channelId"]]] += 1
    return n


CREATE = """mutation($i: CreatePostInput!){ createPost(input:$i){ ... on PostActionSuccess { post { id status dueAt } } ... on MutationError { message } } }"""


def main():
    if "--check" in sys.argv:
        print(json.dumps(api("query{ account{ email } }"), ensure_ascii=False)); return 0
    q = json.load(open(QUEUE, encoding="utf8"))
    pend = sorted([e for e in q if e.get("status") == "pending"], key=lambda e: e["due_utc"])
    if not pend:
        print("queue: nothing pending"); return 0
    counts = scheduled_counts() if KEY else {k: 0 for k in CH}
    print("scheduled now:", counts, "| mode:", "LIVE" if LIVE else "DRY-RUN")
    now = dt.datetime.now(dt.timezone.utc)
    rc = 0
    for e in pend:
        due = dt.datetime.fromisoformat(e["due_utc"].replace("Z", "+00:00"))
        if due <= now + dt.timedelta(minutes=30):
            print("SKIP (due time is past/too close):", e["slug"], e["due_utc"]); rc = 1; continue
        if any(counts[k] >= MAX_PER_CHANNEL for k in CH):
            print("STOP: a channel reached", MAX_PER_CHANNEL, "scheduled posts"); break
        for ch, inp in inputs(e):
            if not LIVE:
                print("DRY would create", ch, e["slug"], e["due_utc"], "| text:", inp["text"][:50].replace("\n", " ")); continue
            r = api(CREATE, {"i": inp})["createPost"]
            if "post" in r:
                e.setdefault("ids", {})[ch] = r["post"]["id"]; counts[ch] += 1
                print("CREATED", ch, r["post"]["id"])
            else:
                e["status"] = "partial"; e["error"] = r.get("message"); json.dump(q, open(QUEUE, "w", encoding="utf8"), ensure_ascii=False, indent=1)
                print("FAILED", ch, r.get("message")); return 2
        if LIVE:
            e["status"] = "scheduled"
            json.dump(q, open(QUEUE, "w", encoding="utf8"), ensure_ascii=False, indent=1)
    return rc


if __name__ == "__main__":
    sys.exit(main())
