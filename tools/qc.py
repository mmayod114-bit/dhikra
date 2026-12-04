#!/usr/bin/env python3
"""QC for a Dhikra video: python3 tools/qc.py video.mp4 [sheet.png]
Checks: readable (moov), 1080x1920, ~60 fps, h264/aac, loudness (~-14 LUFS), black frames, then makes ONE contact-sheet PNG (12 frames)."""
import json, re, subprocess, sys
v = sys.argv[1]; out = sys.argv[2] if len(sys.argv) > 2 else v.rsplit('.', 1)[0] + '_sheet.png'
def run(c): return subprocess.run(c, capture_output=True, text=True)
p = run(['ffprobe', '-v', 'error', '-show_streams', '-show_format', '-of', 'json', v])
if p.returncode: print('FAIL: unreadable file (moov atom missing?)', p.stderr[:200]); sys.exit(1)
j = json.loads(p.stdout); s = {x['codec_type']: x for x in j['streams']}
vs, au = s.get('video'), s.get('audio'); dur = float(j['format']['duration'])
fr = eval(vs['avg_frame_rate'])
l = run(['ffmpeg', '-v', 'info', '-i', v, '-af', 'loudnorm=print_format=json', '-f', 'null', '-']).stderr
m = json.loads(l[l.rfind('{'):l.rfind('}') + 1]); lufs, tp = float(m['input_i']), float(m['input_tp'])
b = run(['ffmpeg', '-v', 'info', '-i', v, '-vf', 'blackdetect=d=0.3:pix_th=0.05', '-an', '-f', 'null', '-']).stderr
blacks = re.findall(r'black_start:([\d.]+) black_end:([\d.]+)', b)
res = [('size 1080x1920', (vs['width'], vs['height']) == (1080, 1920)), ('fps ~60', abs(fr - 60) < 1), ('h264', vs['codec_name'] == 'h264'),
       ('aac', au is not None and au['codec_name'] == 'aac'), ('LUFS -14±1.5', abs(lufs + 14) <= 1.5),        ('duration <= 60s', dur <= 60), ('no black frames', not blacks)]
for n, ok in res: print(('PASS ' if ok else 'FAIL ') + n)
if tp > -1.0: print(f'WARN true peak {tp:.1f} dBTP is above -1 (possible clipping after platform re-encode)')
print(f'duration {dur:.1f}s | {vs["width"]}x{vs["height"]} @ {fr:.1f}fps | LUFS {lufs:.1f} | TP {tp:.1f} | black segments {blacks}')
step = dur / 13
run(['ffmpeg', '-v', 'error', '-y', '-i', v, '-vf', f'fps=1/{step:.3f},scale=270:-1,tile=6x2', '-frames:v', '1', out])
print('contact sheet:', out)
sys.exit(0 if all(ok for _, ok in res) else 3)
