import glob, json, os, stable_whisper
os.makedirs('align_out', exist_ok=True)
m = stable_whisper.load_model('medium', device='cpu')
for mp3 in sorted(glob.glob('align_jobs/*.mp3')):
    n = os.path.splitext(os.path.basename(mp3))[0]
    if os.path.exists(f'align_out/{n}_free.json'): continue
    def dump(res, suffix):
        words = [{'w': w.word.strip(), 's': round(w.start, 2), 'e': round(w.end, 2)} for s in res.segments for w in s.words]
        json.dump(words, open(f'align_out/{n}{suffix}.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0)
    txt = f'align_jobs/{n}.txt'
    if os.path.exists(txt):
        dump(m.align(mp3, open(txt, encoding='utf8').read(), language='ar'), '_aligned')
    dump(m.transcribe(mp3, language='ar', word_timestamps=True, fp16=False), '_free')
