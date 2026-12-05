"""AI art-director (Gemini). Decides ONLY structure: how words group into on-screen cards, which icon key fits each card,
and where transition wipes go. It never writes or changes text (religious wording is untouched).
Every answer is validated; any failure returns None and the deterministic director (director.py) is used instead.
Needs env GEMINI_API_KEY (free key from aistudio.google.com) and optional GEMINI_MODEL."""
import os,json,re,urllib.request,urllib.error

RULES = """You are the art director of ذِكْرَى, an Arabic Islamic short-video brand (vertical 1080x1920, voice only, no music, no faces).
You receive the spoken words with start times (seconds) and must plan the on-screen cards. Think like a careful editor:
PACING
- A card = one on-screen phrase (2 display lines). Ideal card length 1.6-3.2 s, never below 1.3 s, never above 4.2 s. 2-7 words per card.
- Break at MEANING boundaries: end of a sentence/clause, after a vocative or quotation lead (e.g. "قال:"), at a pause (gap between words > 0.3 s), never between a preposition and its noun, never in the middle of a Quran verse or hadith phrase.
- Fast speech -> slightly longer cards (more words); slow speech with pauses -> shorter cards aligned to the pauses. Keep the rhythm balanced, avoid a burst of very short cards.
ICONS
- For each card choose ONE key from ALLOWED_ICONS that matches the card's MEANING using the meanings in brackets (concrete metaphor; the topic of the whole video should be visible in the choices), or null for abstract/closing cards. Never choose the same key within 4 consecutive cards. Prefer variety. Last card: null.
TRANSITIONS
- wipe_at = indices of cards that get a big wipe transition before them. Use them at topic shifts / after the longest pauses / when the tone changes. Keep >= 4 s between wipes, none in the first 2 cards or the last card. Typical count: one per 4-6 seconds of audio, fewer for solemn/slow content, more for energetic content.
OUTPUT strictly JSON: {"cards":[[first_word_index,last_word_index],...], "icons":[key_or_null,...], "wipe_at":[card_index,...]}
cards must cover EVERY word index exactly once, in order, contiguous. icons has one entry per card."""

def _call(prompt,key,model):
    body=json.dumps({"contents":[{"parts":[{"text":prompt}]}],"generationConfig":{"responseMimeType":"application/json","temperature":0.4}}).encode()
    rq=urllib.request.Request(f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",data=body,headers={"Content-Type":"application/json","x-goog-api-key":key})
    with urllib.request.urlopen(rq,timeout=60) as r: j=json.load(r)
    return json.loads(j["candidates"][0]["content"]["parts"][0]["text"])

def validate(p,FW,keys):
    n=len(FW);C=p["cards"];I=p.get("icons") or [None]*len(C)
    if not C or len(I)!=len(C): return None
    nxt=0;groups=[]
    for a,b in C:
        if a!=nxt or b<a or b>=n: return None
        if b-a+1>8: return None
        groups.append(list(range(a,b+1)));nxt=b+1
    if nxt!=n: return None
    # drop-in repair of durations: merge too-short cards into the previous one
    out=[]
    for g in groups:
        d=FW[g[-1]][2]-FW[g[0]][1]
        if out and d<1.0 and len(out[-1])+len(g)<=8: out[-1]=out[-1]+g
        else: out.append(g)
    if len(out)!=len(groups): I=[None]*len(out)   # icon list no longer aligned -> let the fallback assign icons
    icons=[]
    for k in I:
        icons.append(k if k in keys else None)
    wipes=sorted({int(w) for w in (p.get("wipe_at") or []) if isinstance(w,int) and 2<=w<len(out)-1})
    pick=[]
    for w in wipes:
        if all(abs(FW[out[w][0]][1]-FW[out[q][0]][1])>=3.5 for q in pick): pick.append(w)
    return {"groups":out,"icons":icons if len(icons)==len(out) else None,"wipe_at":pick}

def _models(key):
    """candidate model names: env override, known names, then whatever ListModels says supports generateContent"""
    out=[m for m in (os.environ.get("GEMINI_MODEL"),"gemini-flash-latest","gemini-2.5-flash","gemini-2.0-flash") if m]
    try:
        rq=urllib.request.Request("https://generativelanguage.googleapis.com/v1beta/models?pageSize=100",headers={"x-goog-api-key":key})
        with urllib.request.urlopen(rq,timeout=30) as r: j=json.load(r)
        ms=[m["name"].split("/")[-1] for m in j.get("models",[]) if "generateContent" in m.get("supportedGenerationMethods",[]) and "flash" in m["name"] and "preview" not in m["name"] and "image" not in m["name"] and "tts" not in m["name"]]
        out+= [m for m in ms if m not in out]
    except Exception as e: print("ai_director: list models failed",str(e)[:100])
    return out

def plan(FW,keys,look=None):
    key=os.environ.get("GEMINI_API_KEY")
    if not key: return None
    words="\n".join(f"{i}:{w}@{s:.2f}{' <line-end>' if le else ''}" for i,(w,s,e,le) in enumerate(FW))
    prompt=f"{RULES}\n\nALLOWED_ICONS (key (meanings)): {__import__('semantic').describe(keys)}\nTOTAL_DURATION: {FW[-1][2]:.1f}s, WORDS: {len(FW)}\n\nWORDS:\n{words}\n"
    tried=0
    for model in _models(key):
        if tried>=4: break
        tried+=1
        try:
            v=validate(_call(prompt,key,model),FW,set(keys))
            if v: print("ai_director: used",model);return v
            print("ai_director: invalid plan from",model)
        except urllib.error.HTTPError as e:
            print("ai_director:",model,"HTTP",e.code,(e.read() or b"")[:120].decode("utf8","ignore").replace("\n"," "))
        except Exception as e:
            print("ai_director:",model,str(e)[:120])
    return None
