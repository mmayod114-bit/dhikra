'use strict';
// ذِكْرَى montage engine. Rules baked in: no music, no faces, no stars/cross/eye-like icons, new design on every axis.
const API = location.pathname.indexOf('/montage') === 0 ? '/montage' : '';
const W = 1080, H = 1920, TOTAL_SHAPES = 1200;
const $ = (i) => document.getElementById(i);
const cv = $('stage'); let ctx = cv.getContext('2d'); const mainCtx = ctx; let voiceG = null, EXPORTING = false;
const audioEl = new Audio();
if (!CanvasRenderingContext2D.prototype.roundRect) CanvasRenderingContext2D.prototype.roundRect = function (x, y, w, h, r) { r = Math.min(r, w / 2, h / 2); this.moveTo(x + r, y); this.arcTo(x + w, y, x + w, y + h, r); this.arcTo(x + w, y + h, x, y + h, r); this.arcTo(x, y + h, x, y, r); this.arcTo(x, y, x + w, y, r); this.closePath(); };
let Q = 0.5, audioSrc = null;
const FS = { fs: 1, hl: true, tcol: '' };
const DIAC = /[ً-ْٰـ]/g;

const PALS = [
  { n: 'أبيض وزعفران', bg: ['#FFFFFF', '#FFF4DC'], tx: '#16181D', a: '#FFB400', b: '#16181D' },
  { n: 'تيل ومرجان', bg: ['#0B3C49', '#0E5566'], tx: '#F7F2E8', a: '#FF7F6B', b: '#7FD1C3' },
  { n: 'رمل وبني', bg: ['#EFE0C3', '#E2CBA0'], tx: '#3B2414', a: '#8A5A2B', b: '#C98A3D' },
  { n: 'زمردي', bg: ['#06281F', '#0B3D2E'], tx: '#F1F5EC', a: '#2FBF8F', b: '#D9B25A' },
  { n: 'برقوقي ونحاسي', bg: ['#2B1030', '#3F1A45'], tx: '#FBEFE6', a: '#D9825B', b: '#E8C4A0' },
  { n: 'نيلي وكريمي', bg: ['#EAE6DA', '#F7F3E8'], tx: '#1B2250', a: '#3B4BC8', b: '#E4572E' },
  { n: 'غابة', bg: ['#1E2A24', '#2F4036'], tx: '#EEF3EA', a: '#9CC57A', b: '#E6C66B' },
  { n: 'كحلي وذهبي', bg: ['#0A1630', '#13284F'], tx: '#F6F1E3', a: '#E2B24A', b: '#5FA8D3' },
  { n: 'وردي', bg: ['#FBE7E4', '#F4CFCB'], tx: '#3A1620', a: '#C2415D', b: '#7A2E48' },
  { n: 'أردوازي وليموني', bg: ['#1C1F26', '#2A2F3A'], tx: '#F4F5F0', a: '#B7E04A', b: '#F2994A' }
];
const TRANS = ['بابان عموديان', 'مسح قطري', 'ستائر عمودية', 'صعود', 'دائرة من الزاوية', 'شرائط أفقية'];
const CAMS = ['اقتراب بطيء', 'ابتعاد بطيء', 'انجراف جانبي', 'ميلان رأسي'];
const DUSTS = ['كرات ناعمة صاعدة', 'خطوط هابطة', 'قصاصات ورق', 'فقاعات سداسية', 'حلقات صغيرة'];
const LAYS = ['النص أعلى والشكل أسفل', 'الشكل أعلى والنص أسفل', 'نص في الوسط وشكل شبحي'];
const SFXS = ['ريح خفيفة + نقرات خشب', 'همس ماء + فقاعات', 'غرفة هادئة + ورق', 'ريح جبلية + سحب', 'لا محيط + نقرات خفيفة'];

let S = { scenes: [], d: { pal: 0, tr: 0, cam: 0, dust: 0, lay: 0, sfx: 0, seed: 1 }, dur: 0, hasAudio: false, file: null };
let playing = false, t0 = 0, tBase = 0, lastIdx = -1, ac = null, bus = null, dest = null, ambNodes = null, srcWired = false;

const log = (m, c) => { const e = $('log'); e.innerHTML += `\n<span class="${c || ''}">${m}</span>`; e.scrollTop = e.scrollHeight; };
const clean = (s) => s.replace(DIAC, '');
const h = (n) => { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const hdr = () => ({ 'x-code': $('code').value || '' });

/* ---------------- text / scenes ---------------- */
function tok(s) {
  s = (s || '').trim().replace(',', '.'); const p = s.split(':');
  if (p.length === 2) return parseFloat(p[0]) * 60 + parseFloat(p[1]);
  const v = parseFloat(s); return isNaN(v) ? null : v;
}
function parseLines(raw) {
  const out = [];
  raw.split(/\r?\n/).map((l) => l.trim()).filter(Boolean).forEach((l) => {
    const m = l.match(/^\[?\s*(\d{1,2}:\d{2}(?:[.,]\d+)?|\d+(?:[.,]\d+)?)\s*[-–—]\s*(\d{1,2}:\d{2}(?:[.,]\d+)?|\d+(?:[.,]\d+)?)\s*\]?\s*(.*)$/);
    if (m) out.push({ start: tok(m[1]), end: tok(m[2]), text: m[3].trim() });
    else out.push({ start: null, end: null, text: l });
  });
  return out;
}
function shapeFor(text, i) {
  let x = S.d.seed * 37 + (i + 1) * 19;
  for (const c of text) x = (x * 31 + c.charCodeAt(0)) % 1000003;
  return (Math.abs(x) % TOTAL_SHAPES) + 1;
}
function normalize() {
  S.scenes.sort((a, b) => a.start - b.start);
  let pe = 0;
  S.scenes.forEach((s, i) => {
    s.start = Math.max(pe, +s.start || 0);
    if (!(s.end > s.start + 0.4)) s.end = s.start + Math.max(1.6, clean(s.text).length * 0.08);
    if (!s.shape || s.shape < 1 || s.shape > TOTAL_SHAPES) s.shape = shapeFor(s.text, i);
    s.start = +s.start.toFixed(2); s.end = +s.end.toFixed(2); pe = s.end;
  });
}
const total = () => { normalize(); const e = S.scenes.length ? S.scenes[S.scenes.length - 1].end : 3; return Math.max(e, S.dur || 0, 3); };

/* snap proportional boundaries to Whisper segment edges (pauses) */
function align(lines, segs, dur) {
  const n = lines.length; if (!n) return;
  const w = lines.map((l) => Math.max(6, clean(l.text).length));
  const sw = w.reduce((a, b) => a + b, 0);
  const a0 = segs && segs.length ? Math.max(0, segs[0].start - 0.05) : 0.15;
  const a1 = segs && segs.length ? segs[segs.length - 1].end : (dur || 3 * n);
  const cand = []; (segs || []).forEach((s) => { cand.push(s.start, s.end); });
  const b = [a0]; let acc = 0;
  for (let i = 0; i < n - 1; i++) {
    acc += w[i]; let x = a0 + (acc / sw) * (a1 - a0);
    let best = x, bd = 0.7; cand.forEach((c) => { const d = Math.abs(c - x); if (d < bd) { bd = d; best = c; } });
    b.push(Math.max(best, b[b.length - 1] + 0.5));
  }
  b.push(a1 + 0.25);
  S.scenes = lines.map((l, i) => ({ start: b[i], end: Math.min(b[i + 1], dur || 1e9), text: l.text, shape: 0 }));
  normalize();
}

/* ---------------- design ---------------- */
function lastUsed() { try { return JSON.parse(localStorage.getItem('dk_log') || '[]'); } catch { return []; } }
function newDesign() {
  const L = lastUsed(), d = { seed: (S.d.seed + 13 + Math.floor(Math.random() * 97)) % 99999 };
  const axes = { pal: PALS.length, tr: TRANS.length, cam: CAMS.length, dust: DUSTS.length, lay: LAYS.length, sfx: SFXS.length };
  for (const k in axes) {
    let v, g = 0; const avoid = L.slice(-2).map((x) => x[k]);
    do { v = Math.floor(Math.random() * axes[k]); g++; } while (avoid.includes(v) && g < 20);
    d[k] = v;
  }
  S.d = d; S.scenes.forEach((s, i) => { s.shape = shapeFor(s.text, i); });
  try { L.push(d); localStorage.setItem('dk_log', JSON.stringify(L.slice(-8))); } catch (e) { }
  syncSel(); list(); draw(cur());
  log('تصميم جديد: ' + [PALS[d.pal].n, TRANS[d.tr], CAMS[d.cam], DUSTS[d.dust], LAYS[d.lay]].join(' • '));
}

/* ---------------- geometric shapes (no stars, no cross, no eye-like rings) ---------------- */
function poly(n, r, rot) {
  ctx.beginPath();
  for (let i = 0; i <= n; i++) { const a = rot + (i * Math.PI * 2) / n; const x = Math.cos(a) * r, y = Math.sin(a) * r; i ? ctx.lineTo(x, y) : ctx.moveTo(x, y); }
  ctx.stroke();
}
function shape(id, size, t, P) {
  const fam = id % 10, k = Math.floor(id / 10) % 120, n = 3 + (k % 6), m = 4 + ((k >> 1) % 8), lw = 4 + (k % 4);
  ctx.save(); ctx.rotate(((id * 17) % 360) * Math.PI / 180 * (fam === 2 || fam === 4 ? 0 : 1) + Math.sin(t * 0.5 + id) * 0.05);
  ctx.lineWidth = lw; ctx.lineJoin = 'round'; ctx.lineCap = 'round';
  const col = (i) => (i % 2 ? P.b : P.a);
  if (fam === 0) { for (let r = 1; r <= n + 1; r++) { ctx.strokeStyle = col(r); poly(6, size * 0.85 * r / (n + 1), r * 0.1); } }
  else if (fam === 1) { for (let r = 1; r <= n + 3; r++) { ctx.save(); ctx.rotate(r * 0.13); ctx.strokeStyle = col(r); const q = size * 0.62 * r / (n + 3); ctx.strokeRect(-q, -q, 2 * q, 2 * q); ctx.restore(); } }
  else if (fam === 2) { const c = m + 1, w = (size * 2) / c; for (let i = 0; i < c; i++) { const x = -size + i * w, top = -size * 0.15 - h(id + i) * size * 0.5; ctx.strokeStyle = col(i); ctx.beginPath(); ctx.moveTo(x + 4, size * 0.7); ctx.lineTo(x + 4, top); ctx.arc(x + w / 2, top, w / 2 - 4, Math.PI, 0); ctx.lineTo(x + w - 4, size * 0.7); ctx.stroke(); } }
  else if (fam === 3) { for (let r = 0; r < n + 2; r++) { ctx.strokeStyle = col(r); ctx.beginPath(); for (let x = -size; x <= size; x += 12) { const y = (r - (n + 1) / 2) * size * 0.3 + Math.sin(x / size * (2 + m / 3) * 3 + t * 1.2 + r) * size * 0.1; x === -size ? ctx.moveTo(x, y) : ctx.lineTo(x, y); } ctx.stroke(); } }
  else if (fam === 4) { const c = m + 3, w = (size * 2) / c; for (let i = 0; i < c; i++) { const hh = size * (0.3 + h(id * 3 + i) * 1.0); ctx.fillStyle = col(i); ctx.globalAlpha = 0.9; const x = -size + i * w + w * 0.15; ctx.beginPath(); ctx.roundRect(x, size * 0.7 - hh, w * 0.7, hh, w * 0.2); ctx.fill(); } ctx.globalAlpha = 1; }
  else if (fam === 5) { const rows = n + 1, tw = (size * 1.8) / (m / 2 + 2); for (let r = 0; r < rows; r++) for (let c = 0; c < m / 2 + 2; c++) { const x = -size * 0.9 + c * tw + (r % 2) * tw / 2, y = -size * 0.7 + r * tw * 0.9; ctx.strokeStyle = col(r + c); ctx.beginPath(); ctx.moveTo(x, y + tw * 0.8); ctx.lineTo(x + tw / 2, y); ctx.lineTo(x + tw, y + tw * 0.8); ctx.closePath(); ctx.stroke(); } }
  else if (fam === 6) { ctx.strokeStyle = P.a; ctx.beginPath(); const turns = 2 + n / 2; for (let a = 0; a < turns * Math.PI * 2; a += 0.08) { const r = size * 0.9 * a / (turns * Math.PI * 2); const x = Math.cos(a) * r, y = Math.sin(a) * r; a === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y); } ctx.stroke(); }
  else if (fam === 7) { for (let r = 1; r <= n + 2; r++) { ctx.strokeStyle = col(r); const q = size * 0.9 * r / (n + 2), ar = r % 2 ? 0.7 : 1; ctx.beginPath(); ctx.roundRect(-q, -q * ar, 2 * q, 2 * q * ar, q * 0.3); ctx.stroke(); } }
  else if (fam === 8) { const R = size * 0.22; for (let q = -2; q <= 2; q++) for (let r = -2; r <= 2; r++) { if (Math.abs(q + r) > 2) continue; ctx.save(); ctx.translate(R * 1.73 * (q + r / 2), R * 1.5 * r); ctx.strokeStyle = col(q + r + 4); poly(6, R * 0.95, Math.PI / 6); ctx.restore(); } }
  else { const c = m / 2 + 2, s = (size * 1.8) / c; for (let i = 0; i < c; i++) for (let j = 0; j < c; j++) { const x = -size * 0.9 + i * s + s / 2, y = -size * 0.9 + j * s + s / 2; if ((i + j) % 2) continue; ctx.strokeStyle = col(i + j); ctx.beginPath(); ctx.moveTo(x, y - s / 2); ctx.lineTo(x + s / 2, y); ctx.lineTo(x, y + s / 2); ctx.lineTo(x - s / 2, y); ctx.closePath(); ctx.stroke(); } }
  ctx.restore();
}

/* ---------------- background layers ---------------- */
function dust(t, P, type) {
  ctx.save();
  for (let i = 0; i < 34; i++) {
    const r1 = h(i + 1), r2 = h(i + 50), r3 = h(i + 99);
    if (type === 0) { const y = H - ((r2 * H + t * (30 + r3 * 50)) % H), x = (r1 * W + Math.sin(t * 0.4 + i) * 30), rad = 8 + r3 * 18; ctx.globalAlpha = 0.11; ctx.fillStyle = P.a; ctx.beginPath(); ctx.arc(x, y, rad, 0, 7); ctx.fill(); }
    else if (type === 1) { const y = (r2 * H + t * (260 + r3 * 260)) % H, x = r1 * W; ctx.globalAlpha = 0.14; ctx.strokeStyle = P.b; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(x, y); ctx.lineTo(x - 6, y + 70); ctx.stroke(); }
    else if (type === 2) { const x = (r1 * W + t * (20 + r3 * 40)) % W, y = (r2 * H + t * (30 + r3 * 30)) % H; ctx.save(); ctx.translate(x, y); ctx.rotate(t * 0.3 + i); ctx.globalAlpha = 0.16; ctx.fillStyle = i % 2 ? P.a : P.b; ctx.fillRect(-14, -9, 28 + r3 * 14, 18); ctx.restore(); }
    else if (type === 3) { const x = (r1 * W + t * 14 * (1 + r3)) % W, y = H - ((r2 * H + t * (20 + r3 * 30)) % H); ctx.save(); ctx.translate(x, y); ctx.globalAlpha = 0.1; ctx.strokeStyle = P.a; ctx.lineWidth = 3; poly(6, 34 + r3 * 50, 0); ctx.restore(); }
    else { const y = H - ((r2 * H + t * (40 + r3 * 60)) % H), x = r1 * W + Math.sin(t * 0.6 + i) * 20; ctx.globalAlpha = 0.18; ctx.strokeStyle = P.b; ctx.lineWidth = 2.5; ctx.beginPath(); ctx.arc(x, y, 12 + r3 * 20, 0, 7); ctx.stroke(); }
  }
  ctx.restore();
}
function overlay(type, f, color) {
  if (f <= 0) return; f = Math.min(1, f); ctx.save(); ctx.fillStyle = color;
  if (type === 0) { ctx.fillRect(0, 0, (W / 2) * f, H); ctx.fillRect(W - (W / 2) * f, 0, (W / 2) * f, H); }
  else if (type === 1) { ctx.translate(W / 2, H / 2); ctx.rotate(0.35); ctx.fillRect(-W * 1.6, -H * 1.3, W * 3.2 * f, H * 2.6); }
  else if (type === 2) { for (let i = 0; i < 10; i++) ctx.fillRect(i * W / 10, 0, (W / 10) * f + 1, H); }
  else if (type === 3) ctx.fillRect(0, H * (1 - f), W, H * f);
  else if (type === 4) { ctx.beginPath(); ctx.arc(0, H, Math.hypot(W, H) * f, 0, 7); ctx.fill(); }
  else { for (let i = 0; i < 12; i++) ctx.fillRect(0, i * H / 12, W * f, H / 12 + 1); }
  ctx.restore();
}

/* ---------------- text ---------------- */
const FONT = (px) => `700 ${px}px Amiri, "Noto Naskh Arabic", "Noto Sans Arabic", "DejaVu Sans", serif`;
function wrap(text, maxW) {
  let px = Math.round(84 * FS.fs / 4) * 4, lines;
  for (; px >= 40; px -= 4) {
    ctx.font = FONT(px); const words = text.trim().split(/\s+/); lines = []; let cur = '';
    for (const w of words) { const tt = cur ? cur + ' ' + w : w; if (ctx.measureText(tt).width > maxW && cur) { lines.push(cur); cur = w; } else cur = tt; }
    if (cur) lines.push(cur);
    if (lines.length <= 3 && lines.every((l) => ctx.measureText(l).width <= maxW)) break;
  }
  px = Math.max(px, 40); ctx.font = FONT(px);
  return { lines, px };
}
function drawText(text, cy, P, e, lt, dur) {
  const an = +$('sAn').value; ctx.save(); ctx.direction = 'rtl'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  const { lines, px } = wrap(text, W - 200), lh = px * 1.75, y0 = cy - (lines.length * lh) / 2 + lh / 2 + (an === 0 ? (1 - e) * 36 : 0);
  ctx.globalAlpha = e;
  if (an === 3) { const sc = 0.88 + 0.12 * e; ctx.translate(W / 2, cy); ctx.scale(sc, sc); ctx.translate(-W / 2, -cy); }
  const wp = an === 2 ? Math.min(1, lt / Math.max(0.5, Math.min(1.4, dur * 0.6))) : 1;
  lines.forEach((l, i) => {
    const y = y0 + i * lh, w = ctx.measureText(l).width, lp = an === 2 ? Math.max(0, Math.min(1, wp * lines.length - i)) : 1;
    if (lp <= 0) return; ctx.save();
    if (an === 2) { const xr = W / 2 + w / 2 + 24; ctx.beginPath(); ctx.rect(xr - lp * (w + 48), y - lh / 2, lp * (w + 48) + 1, lh); ctx.clip(); }
    if (FS.hl && (i === lines.length - 1 && lines.length > 1 || lines.length === 1)) { ctx.fillStyle = P.a; ctx.globalAlpha = e * 0.85; ctx.fillRect(W / 2 - w / 2 - 24, y + px * 0.18, w + 48, px * 0.42); ctx.globalAlpha = e; }
    ctx.fillStyle = FS.tcol || P.tx; ctx.fillText(l, W / 2, y); ctx.restore();
  });
  ctx.restore();
}

/* ---------------- frame ---------------- */
function idxAt(t) { let k = -1; for (let i = 0; i < S.scenes.length; i++) if (S.scenes[i].start <= t) k = i; return k; }
function draw(t) {
  ctx.setTransform(Q, 0, 0, Q, 0, 0);
  const T = total(), P = PALS[S.d.pal]; t = Math.max(0, Math.min(T, t));
  const g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0, P.bg[0]); g.addColorStop(1, P.bg[1]);
  ctx.save();
  // camera
  const p = T ? t / T : 0; let sc = 1, tx = 0, ty = 0;
  const c = S.d.cam; if (c === 0) sc = 1.02 + 0.1 * p; else if (c === 1) sc = 1.12 - 0.1 * p; else if (c === 2) { sc = 1.08; tx = Math.sin(t * 0.45) * 50; } else { sc = 1.06; ty = Math.sin(t * 0.4) * 60; }
  ctx.translate(W / 2 + tx, H / 2 + ty); ctx.scale(sc, sc); ctx.translate(-W / 2, -H / 2);
  ctx.fillStyle = g; ctx.fillRect(-100, -100, W + 200, H + 200);
  dust(t, P, S.d.dust);
  const i = idxAt(t), s = S.scenes[i];
  let ov = 0;
  if (s) {
    const lt = t - s.start, rem = s.end - t, shapeY = S.d.lay === 1 ? H * 0.27 : S.d.lay === 0 ? H * 0.74 : H * 0.5;
    const fi = Math.min(1, lt / 0.45), e = 1 - Math.pow(1 - fi, 3);
    ctx.save();
    if (S.d.lay === 2) { ctx.globalAlpha = 0.14 * e; ctx.translate(W / 2, shapeY); shape(s.shape, 360, t, P); }
    else { ctx.globalAlpha = e; ctx.translate(W / 2, shapeY + (1 - e) * 40); shape(s.shape, 270, t, P); }
    ctx.restore();
    const ty2 = S.d.lay === 0 ? H * 0.36 : S.d.lay === 1 ? H * 0.66 : H * 0.5;
    drawText(s.text, ty2, P, e, lt, s.end - s.start);
    ov = Math.max(lt < 0.35 && i > 0 ? 1 - lt / 0.35 : 0, rem >= 0 && rem < 0.35 && i < S.scenes.length - 1 ? 1 - rem / 0.35 : 0);
  }
  ctx.restore();
  overlay(S.d.tr, ov, P.b === '#16181D' || P.b === '#7A2E48' ? P.a : P.b);
  if ($('fade').checked) { const fa = Math.max(0, 0.92 * (1 - t / 0.4), 0.92 * (1 - (T - t) / 0.6)); if (fa > 0) { ctx.fillStyle = 'rgba(0,0,0,' + fa.toFixed(3) + ')'; ctx.fillRect(0, 0, W, H); } }
  if ($('guides').checked && !EXPORTING) { ctx.fillStyle = 'rgba(224,60,60,.22)'; ctx.fillRect(0, 0, W, 220); ctx.fillRect(0, H - 420, W, 420); ctx.fillRect(W - 170, 220, 170, H - 640); ctx.fillStyle = '#fff'; ctx.font = '28px sans-serif'; ctx.textAlign = 'center'; ctx.fillText('منطقة واجهة المنصة', W / 2, 120); }
  $('tm').textContent = `${t.toFixed(1)} / ${T.toFixed(1)}`;
  $('seek').max = T.toFixed(2); $('seek').value = t.toFixed(2);
  document.querySelectorAll('.sc').forEach((el, k) => el.classList.toggle('on', k === i));
  if (typeof drawWave === 'function') drawWave(t);
  return i;
}

/* ---------------- audio: effects + ambience (no music) ---------------- */
function ensureAC() {
  if (!ac) {
    ac = new (window.AudioContext || window.webkitAudioContext)(); dest = ac.createMediaStreamDestination();
    bus = ac.createGain(); bus.gain.value = 1; const comp = ac.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 3; bus.connect(comp); comp.connect(ac.destination); comp.connect(dest);
  }
  if (!audioSrc && S.hasAudio) { audioSrc = ac.createMediaElementSource(audioEl); voiceG = ac.createGain(); voiceG.gain.value = +$('vg').value; audioSrc.connect(voiceG); voiceG.connect(bus); }
  ac.resume(); return ac;
}
function noise(len) { const b = ac.createBuffer(1, ac.sampleRate * len, ac.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; return b; }
function sfx(kind) {
  if (!ac) return; const now = ac.currentTime, g = ac.createGain(), vv = ac.createGain(); vv.gain.value = +$('sv').value; g.connect(vv); vv.connect(bus);
  if (kind === 0) { const s = ac.createBufferSource(); s.buffer = noise(0.4); const f = ac.createBiquadFilter(); f.type = 'bandpass'; f.frequency.setValueAtTime(400, now); f.frequency.exponentialRampToValueAtTime(1800, now + 0.3); g.gain.setValueAtTime(0.0001, now); g.gain.exponentialRampToValueAtTime(0.1, now + 0.12); g.gain.exponentialRampToValueAtTime(0.0001, now + 0.38); s.connect(f); f.connect(g); s.start(now); }
  else { const o = ac.createOscillator(); o.type = kind === 1 ? 'sine' : 'triangle'; const f0 = [0, 170, 650, 1100, 900][kind] || 300; o.frequency.setValueAtTime(f0, now); o.frequency.exponentialRampToValueAtTime(f0 * 0.4, now + 0.12); g.gain.setValueAtTime(0.0001, now); g.gain.exponentialRampToValueAtTime(kind === 1 ? 0.22 : 0.1, now + 0.01); g.gain.exponentialRampToValueAtTime(0.0001, now + 0.14); o.connect(g); o.start(now); o.stop(now + 0.2); }
}
function ambienceStart() {
  if (!ac || ambNodes || S.d.sfx === 4) return;
  const s = ac.createBufferSource(); s.buffer = noise(3); s.loop = true; const f = ac.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = [0, 520, 380, 700, 300][S.d.sfx] || 500;
  const g = ac.createGain(); g.gain.value = 0.025 * +$('av').value; s.connect(f); f.connect(g); g.connect(bus); s.start(); ambNodes = { s, g };
}
function ambienceStop() { if (ambNodes) { try { ambNodes.s.stop(); } catch (e) { } ambNodes = null; } }

/* ---------------- playback ---------------- */
let audEndPerf = 0; audioEl.onended = () => { audEndPerf = performance.now(); };
const cur = () => {
  if (!playing) return +$('seek').value || 0;
  if (S.hasAudio) { if (audioEl.ended || (S.dur && audioEl.currentTime >= S.dur - 0.03)) { if (!audEndPerf) audEndPerf = performance.now(); return S.dur + (performance.now() - audEndPerf) / 1000; } return audioEl.currentTime; }
  return tBase + (performance.now() - t0) / 1000;
};
function loop() {
  if (!playing) return;
  const T = total(), t = cur(), i = draw(t);
  if (i !== lastIdx) { if (i >= 0) { const k = (i + S.d.sfx) % 4; sfx(k); } lastIdx = i; }
  if (t >= T - 0.02) { stop(); return; }
  requestAnimationFrame(loop);
}
function play(from) {
  ensureAC(); const T = total(); let st = from != null ? from : +$('seek').value || 0; if (st >= T - 0.1) st = 0;
  playing = true; lastIdx = -1; audEndPerf = 0; $('bPlay').textContent = 'إيقاف'; ambienceStart();
  if (S.hasAudio) { audioEl.currentTime = st; audioEl.play().catch(() => { }); } else { t0 = performance.now(); tBase = st; }
  requestAnimationFrame(loop);
}
function stop() { playing = false; $('bPlay').textContent = 'تشغيل'; if (S.hasAudio) audioEl.pause(); ambienceStop(); }

async function exportVideo() {
  if (!window.MediaRecorder) return log('متصفحك لا يدعم التسجيل.', 'bad');
  stop(); EXPORTING = true; await document.fonts.load('700 40px Amiri', 'بسم'); ensureAC(); draw(0);
  const qv = $('sq').value, fps = qv === '1080' ? 60 : 30; setQ(qv === '1080' ? 1 : qv === '720' ? 0.667 : 0.5);
  const stream = cv.captureStream(fps); dest.stream.getAudioTracks().forEach((tr) => stream.addTrack(tr));
  const mimes = ['video/mp4;codecs=avc1,mp4a.40.2', 'video/webm;codecs=vp9,opus', 'video/webm'];
  const mime = mimes.find((m) => MediaRecorder.isTypeSupported(m)) || '';
  const rec = new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: qv === '1080' ? 9e6 : 5e6 }), chunks = [];
  rec.ondataavailable = (e) => e.data.size && chunks.push(e.data);
  const done = new Promise((r) => { rec.onstop = r; }); rec.start(500); log('جارٍ التسجيل… أبقِ التبويب مفتوحًا حتى النهاية.');
  play(0);
  await new Promise((res) => { const iv = setInterval(() => { if (!playing) { clearInterval(iv); res(); } }, 200); });
  await new Promise((r) => setTimeout(r, 400)); rec.stop(); await done;
  const ext = mime.includes('mp4') ? 'mp4' : 'webm', blob = new Blob(chunks, { type: mime || 'video/webm' }), a = document.createElement('a');
  a.href = URL.createObjectURL(blob); a.download = `dhikra_${Date.now()}.${ext}`; a.click();
  EXPORTING = false; setQ(0.5); log(`تم التصدير (${(blob.size / 1048576).toFixed(1)} MB, ${ext}).`, 'ok');
}

/* ---------------- AI ---------------- */
async function api(path, body, raw) {
  const r = await fetch(path, { method: 'POST', headers: raw ? hdr() : { ...hdr(), 'content-type': 'application/json' }, body: raw ? body : JSON.stringify(body) });
  const j = await r.json().catch(() => ({})); if (!r.ok) throw new Error(j.error || r.status); return j;
}
async function transcribe() {
  if (!S.file) return null; log('تفريغ الصوت بـ Whisper…');
  const j = await api(API+'/api/transcribe', await S.file.arrayBuffer(), true); log(`تم: ${j.segments.length} مقطعًا.`, 'ok'); return j;
}
function regroup(items) {
  const wc = items.reduce((n, x) => n + x.text.split(/\s+/).length, 0);
  if (items.length <= 25 || wc / items.length >= 3) return items;
  const out = []; for (let i = 0; i < items.length; i += 5) { const g = items.slice(i, i + 5); out.push({ start: g[0].start, end: g[g.length - 1].end, text: g.map((x) => x.text).join(' ') }); }
  log(`النص ${items.length} سطرًا قصيرًا (جدول كلمات)، جمعته في ${out.length} عبارات.`); return out;
}
async function aiLines(task) {
  const texts = S.scenes.map((s) => s.text), flags = [], dial = [], all = []; let eng = '';
  for (let i = 0; i < texts.length; i += 40) {
    const j = await api(API + '/api/ai', { task, lines: texts.slice(i, i + 40) }); eng = j.engine; flags.push(...(j.flags || []));
    if (task !== 'review') { all.push(...j.lines); dial.push(...(j.dialect || [])); }
  }
  log(`(${eng})`);
  if (task === 'review') { log(flags.length ? 'ملاحظات شرعية:' : 'الفحص الشرعي: لا ملاحظات.', flags.length ? 'bad' : 'ok'); flags.forEach((f) => log('• ' + f, 'bad')); return; }
  all.forEach((l, i) => { if (S.scenes[i] && l && l !== S.scenes[i].text) { log(`${i + 1}: «${S.scenes[i].text}» ← «${l}»`); S.scenes[i].text = l; } });
  dial.length && log('كلمات عامية محفوظة: ' + [...new Set(dial)].join('، '));
  flags.forEach((f) => log('• ' + f, 'bad')); list(); draw(cur());
}
async function auto() {
  let lines = parseLines($('txt').value); if (!lines.length) return log('اكتب النص أولًا.', 'bad'); lines = regroup(lines);
  $('bAuto').disabled = true;
  try {
    let segs = null; try { const tr = await transcribe(); segs = tr && tr.segments; } catch (e) { log('تعذّر التفريغ: ' + e.message + ' — سأوزّع بالتناسب.', 'bad'); }
    const timed = lines.every((l) => l.start != null && l.end != null);
    if (timed) S.scenes = lines.map((l) => ({ start: l.start, end: l.end, text: l.text, shape: 0 })); else align(lines, segs, S.dur);
    normalize(); try { await aiLines('fix'); } catch (e) { log('تعذّر التصحيح الذكي: ' + e.message, 'bad'); }
    try { await aiLines('review'); } catch (e) { }
    newDesign(); list();
    log(`جاهز: ${S.scenes.length} مشاهد. راجع الشرائح في القائمة ثم صدّر.`, 'ok');
  } finally { $('bAuto').disabled = false; }
}

const JK = 'dk_jobs', getJobs = () => { try { return JSON.parse(localStorage.getItem(JK) || '[]'); } catch (e) { return []; } }, setJobs = (j) => { try { localStorage.setItem(JK, JSON.stringify(j.slice(-20))); } catch (e) { } };
var STEPN = { 'Set up job': 'تجهيز', 'Run actions/checkout@v4': 'تجهيز', deps: 'تثبيت الأدوات', build: 'المونتاج والتصيير', publish: 'تجهيز التنزيل' }, STEPW = { deps: [0, 25], build: [25, 95], publish: [95, 99] };
function eta(j) {
  const mins = Math.round((Date.now() - j.t) / 6e4), s = j.step || ''; let pct = 3, lbl = 'في الانتظار';
  for (const k in STEPW) if (s.indexOf(k) >= 0) { pct = STEPW[k][0]; lbl = STEPN[k]; if (k === 'build') pct += Math.min(60, mins * 4); if (k === 'deps') pct += Math.min(20, mins * 3); }
  pct = Math.min(97, pct); const left = Math.max(1, Math.round(mins * (100 - pct) / Math.max(pct, 8)));
  return `${lbl} — ${pct}% — مضى ${mins} د، المتبقي تقريبًا ${Math.min(left, 40)} د`;
}
function inApp() { return !!(window.DkSaver || (window.Capacitor && Capacitor.isNativePlatform && Capacitor.isNativePlatform())); }
function openExt(u) {
  try { if (window.DkSaver && DkSaver.openExternal) return DkSaver.openExternal(u); } catch (e) { }
  location.href = 'googlechrome://navigate?url=' + encodeURIComponent(u);
  setTimeout(() => log('إن لم يفتح المتصفح: اضغط «نسخ الرابط» والصقه في أي متصفح.', 'bad'), 2500);
}
function copyLink(u) { try { navigator.clipboard.writeText(u); log('تم نسخ رابط التنزيل.', 'ok'); } catch (e) { prompt('انسخ الرابط:', u); } }
function renderJobs() {
  const js = getJobs().slice().reverse(), el = $('jobs'); if (!js.length) { el.textContent = 'لا مهام بعد.'; return; }
  const code = encodeURIComponent($('code').value || '');
  el.innerHTML = js.map((j) => `<div style="padding:4px 0">${new Date(j.t).toLocaleTimeString('ar')} — ${j.id} — ` + (j.state === 'done' ? (inApp() ? `<a style="color:#22b59b" href="#" onclick="openExt('${location.origin}${API}/api/result?id=${j.id}&code=${code}');return false">تنزيل الفيديو (يفتح المتصفح)</a> <a style="color:#9aa" href="#" onclick="copyLink('${location.origin}${API}/api/result?id=${j.id}&code=${code}');return false">نسخ الرابط</a>` : `<a style="color:#22b59b" href="${API}/api/result?id=${j.id}&code=${code}" download>تنزيل الفيديو</a>`) : j.state === 'failed' ? '<span class="bad">فشل' + (j.reason ? ' — ' + String(j.reason).replace(/[<>&]/g, '') : '') + '</span>' : '⏳ ' + eta(j)) + '</div>').join('');
}
async function checkJobs() {
  const js = getJobs(); let ch = false;
  for (const j of js) if (j.state === 'running' || (j.state === 'failed' && Date.now() - j.t < 6 * 3600e3)) {
    try {
      const st = await (await fetch(API + '/api/job?id=' + j.id, { headers: hdr() })).json();
      if (st.state === 'running') { if (j.state === 'failed') { j.state = 'running'; ch = true; } j.step = st.step; }
      else if ((st.state === 'done' || st.state === 'failed') && st.state !== j.state) { j.state = st.state; if (st.reason) j.reason = st.reason; ch = true; log(st.state === 'done' ? 'اكتمل فيديو ' + j.id + ' — انظر قائمة المهام.' : 'فشل فيديو ' + j.id + (st.reason ? ' — ' + st.reason : ''), st.state === 'done' ? 'ok' : 'bad'); }
    } catch (e) { }
    if (j.state === 'running' && Date.now() - j.t > 3 * 3600e3) { j.state = 'failed'; ch = true; }
  }
  if (ch) setJobs(js); else setJobs(js); renderJobs();
}
async function pro() {
  if (!S.file) return log('ارفع الصوت أولًا.', 'bad');
  const lines = regroup(parseLines($('txt').value)).map((l) => l.text); if (!lines.length) return log('اكتب النص أولًا.', 'bad');
  $('bPro').disabled = true;
  try {
    S.scenes = lines.map((t, i) => ({ start: i * 3, end: i * 3 + 3, text: t, shape: 0 }));
    try { await aiLines('fix'); await aiLines('review'); } catch (e) { log('تخطّيت التصحيح الذكي: ' + e.message, 'bad'); }
    const fd = new FormData(); fd.append('audio', S.file); fd.append('text', S.scenes.map((s) => s.text).join('\n')); fd.append('look', $('sLook').value); if ($('sTrans')) fd.append('trans', $('sTrans').value);
    const r = await fetch(API + '/api/job', { method: 'POST', headers: hdr(), body: fd }), j = await r.json().catch(() => ({}));
    if (!r.ok) throw new Error(j.error || r.status);
    const js = getJobs(); js.push({ id: j.id, t: Date.now(), state: 'running' }); setJobs(js); renderJobs();
    log('أُرسل إلى المحرّك (' + j.id + '). يمكنك إغلاق الصفحة؛ ستجد الرابط في «مهام الإنتاج» عند العودة.', 'ok');
  } catch (e) { log('خطأ: ' + e.message, 'bad'); } finally { $('bPro').disabled = false; }
}
$('bPro').onclick = pro;
/* ---------------- UI ---------------- */
function fillSel(id, arr, key) { const s = $(id); s.innerHTML = arr.map((x, i) => `<option value="${i}">${typeof x === 'string' ? x : x.n}</option>`).join(''); s.onchange = () => { S.d[key] = +s.value; draw(cur()); }; }
function syncSel() { [['sPal', 'pal'], ['sTr', 'tr'], ['sCam', 'cam'], ['sDust', 'dust'], ['sLay', 'lay'], ['sSfx', 'sfx']].forEach(([i, k]) => { $(i).value = S.d[k]; }); }
function list() {
  normalize(); const el = $('list'); el.innerHTML = '';
  S.scenes.forEach((s, i) => {
    const d = document.createElement('div'); d.className = 'sc' + (i === S.sel ? ' sel' : '');
    d.innerHTML = `<input type="number" step="0.1" value="${s.start}" title="بداية"><input type="number" step="0.1" value="${s.end}" title="نهاية"><input type="number" min="1" max="1200" value="${s.shape}" title="الشكل"><input class="t" type="text" value="${s.text.replace(/"/g, '&quot;')}"><button class="dan">حذف</button>`;
    const [a, b, c, t, x] = d.querySelectorAll('input,button');
    a.onchange = () => { snap(); s.start = +a.value; draw(s.start); }; b.onchange = () => { snap(); s.end = +b.value; draw(s.start); };
    c.onchange = () => { snap(); s.shape = Math.max(1, Math.min(1200, +c.value || 1)); draw(s.start); };
    t.onchange = () => { snap(); s.text = t.value; draw(s.start); }; x.onclick = (ev) => { ev.stopPropagation(); snap(); S.scenes.splice(i, 1); S.sel = Math.max(0, Math.min(S.sel, S.scenes.length - 1)); list(); draw(0); };
    d.onclick = (ev) => { if (ev.target.tagName === 'BUTTON') return; S.sel = i; document.querySelectorAll('.sc').forEach((e2, k) => e2.classList.toggle('sel', k === i)); };
    el.appendChild(d);
  });
  autosave();
}
$('aud').onchange = (e) => {
  const f = e.target.files[0]; if (!f) return; S.file = f; audioEl.src = URL.createObjectURL(f); S.hasAudio = true;
  audioEl.onloadedmetadata = () => { S.dur = audioEl.duration; log(`الصوت: ${S.dur.toFixed(1)} ث`, 'ok'); draw(0); };
};
$('bPlay').onclick = () => (playing ? stop() : play());
$('bNew').onclick = newDesign; $('bExp').onclick = exportVideo; $('bAuto').onclick = auto;
$('bFix').onclick = () => aiLines('fix').catch((e) => log(e.message, 'bad'));
$('bRev').onclick = () => aiLines('review').catch((e) => log(e.message, 'bad'));
$('bAlign').onclick = async () => { const ls = S.scenes.map((s) => ({ text: s.text })); let segs = null; try { segs = (await transcribe()).segments; } catch (e) { } align(ls, segs, S.dur); list(); draw(0); log('أُعيد التوقيت.', 'ok'); };
$('bAdd').onclick = () => { const e = S.scenes.length ? S.scenes[S.scenes.length - 1].end : 0; S.scenes.push({ start: e, end: e + 2.5, text: 'مشهد جديد', shape: 0 }); list(); draw(e); };
$('bRep').onclick = async () => { normalize(); const r = ['تقرير المونتاج', `الصوت: ${S.dur.toFixed(2)} ث`, ...S.scenes.map((s, i) => `${i + 1}) [${s.start}-${s.end}] ${s.text}`)].join('\n'); try { await navigator.clipboard.writeText(r); log('نُسخ التقرير.', 'ok'); } catch { log(r); } };
$('seek').oninput = () => { if (playing) stop(); const v = +$('seek').value; if (S.hasAudio) audioEl.currentTime = v; draw(v); };
try { $('code').value = localStorage.getItem('dk_code') || ''; $('code').onchange = () => localStorage.setItem('dk_code', $('code').value); } catch (e) { }
fillSel('sPal', PALS, 'pal'); fillSel('sTr', TRANS, 'tr'); fillSel('sCam', CAMS, 'cam'); fillSel('sDust', DUSTS, 'dust'); fillSel('sLay', LAYS, 'lay'); fillSel('sSfx', SFXS, 'sfx');
$('txt').value = 'ابدأ يومك بنية صافية\nالكلمة الطيبة أثرها باقٍ\nنظّم وقتك بهدوء';
S.scenes = parseLines($('txt').value).map((l, i) => ({ start: i * 2.8, end: i * 2.8 + 2.8, text: l.text, shape: 0 }));
normalize(); syncSel(); list(); document.fonts.load('700 40px Amiri', 'بسم').finally(() => draw(0));

/* ---------------- extra features ---------------- */
S.hist = []; S.fut = []; S.env = []; S.pauses = []; S.sel = 0;
function snap() { S.hist.push(JSON.stringify(S.scenes)); if (S.hist.length > 60) S.hist.shift(); S.fut = []; }
function undo() { if (!S.hist.length) return; S.fut.push(JSON.stringify(S.scenes)); S.scenes = JSON.parse(S.hist.pop()); list(); draw(cur()); }
function redo() { if (!S.fut.length) return; S.hist.push(JSON.stringify(S.scenes)); S.scenes = JSON.parse(S.fut.pop()); list(); draw(cur()); }
function sel() { return S.scenes[S.sel]; }
function split() {
  const c = sel(); if (!c) return; const w = c.text.split(/\s+/); if (w.length < 2) return log('النص كلمة واحدة.', 'bad');
  snap(); const h2 = Math.ceil(w.length / 2), m = +(c.start + (c.end - c.start) / 2).toFixed(2);
  S.scenes.splice(S.sel + 1, 0, { start: m, end: c.end, text: w.slice(h2).join(' '), shape: 0 }); c.text = w.slice(0, h2).join(' '); c.end = m; list(); draw(c.start);
}
function merge() { const c = sel(), n = S.scenes[S.sel + 1]; if (!c || !n) return; snap(); c.text += ' ' + n.text; c.end = n.end; S.scenes.splice(S.sel + 1, 1); list(); draw(c.start); }
function dup() { const c = sel(); if (!c) return; snap(); S.scenes.splice(S.sel + 1, 0, { ...c, start: c.end, end: c.end + (c.end - c.start) }); list(); }
function mv(dir) { const j = S.sel + dir; if (j < 0 || j >= S.scenes.length) return; snap(); const a = S.scenes[S.sel], b = S.scenes[j]; [a.text, b.text] = [b.text, a.text]; [a.shape, b.shape] = [b.shape, a.shape]; S.sel = j; list(); draw(b.start); }
async function analyzeAudio(file) {
  try {
    const a = new (window.AudioContext || window.webkitAudioContext)(), au = await a.decodeAudioData(await file.arrayBuffer()); a.close();
    const ch = au.getChannelData(0), step = Math.floor(au.sampleRate * 0.05), env = [];
    for (let i = 0; i < ch.length; i += step) { let q = 0, n = 0; for (let j = i; j < Math.min(i + step, ch.length); j += 8) { q += ch[j] * ch[j]; n++; } env.push(Math.sqrt(q / Math.max(1, n))); }
    let mx = 0; env.forEach((v) => { if (v > mx) mx = v; }); mx = mx || 1; S.env = env.map((v) => v / mx); S.pauses = []; let st = null;
    S.env.forEach((v, i) => { if (v < 0.06) { if (st === null) st = i; } else { if (st !== null && (i - st) * 0.05 >= 0.28) S.pauses.push({ s: st * 0.05, e: i * 0.05 }); st = null; } });
    log(`حُلّل الصوت: ${S.pauses.length} وقفة.`, 'ok'); drawWave(cur());
  } catch (e) { log('تعذّر تحليل الصوت: ' + e.message, 'bad'); }
}
function drawWave(t) {
  const c = $('wave'), x = c.getContext('2d'), w = c.width, h = c.height, T = total(); x.clearRect(0, 0, w, h);
  if (!S.env.length) { x.fillStyle = '#98aec0'; x.font = '14px sans-serif'; x.textAlign = 'center'; x.fillText('ارفع الصوت لتظهر الموجة', w / 2, h / 2); return; }
  x.fillStyle = 'rgba(224,164,59,.18)'; S.pauses.forEach((p) => x.fillRect(p.s / T * w, 0, (p.e - p.s) / T * w, h));
  x.fillStyle = '#22b59b'; S.env.forEach((v, i) => { const px = i * 0.05 / T * w, bh = Math.max(1, v * h * 0.9); x.fillRect(px, (h - bh) / 2, Math.max(1, w / S.env.length * 0.8), bh); });
  x.strokeStyle = '#e06c53'; S.scenes.forEach((s) => { x.beginPath(); x.moveTo(s.start / T * w, 0); x.lineTo(s.start / T * w, h); x.stroke(); });
  x.strokeStyle = '#fff'; x.lineWidth = 2; x.beginPath(); x.moveTo(t / T * w, 0); x.lineTo(t / T * w, h); x.stroke(); x.lineWidth = 1;
}
$('wave').onclick = (e) => { const r = $('wave').getBoundingClientRect(), v = (e.clientX - r.left) / r.width * total(); if (playing) stop(); if (S.hasAudio) audioEl.currentTime = v; draw(v); };
function snapPauses() {
  if (!S.pauses.length) return log('ارفع الصوت أولًا.', 'bad'); snap();
  for (let i = 1; i < S.scenes.length; i++) { const b = S.scenes[i].start; let best = null, bd = 0.9; S.pauses.forEach((p) => { const m = (p.s + p.e) / 2, d = Math.abs(m - b); if (d < bd) { bd = d; best = m; } }); if (best != null) { S.scenes[i].start = +best.toFixed(2); S.scenes[i - 1].end = +(best - 0.02).toFixed(2); } }
  normalize(); list(); draw(cur()); log('التقطت الحدود على أقرب وقفات.', 'ok');
}
function srtT(t) { const ms = Math.round(t * 1000), p = (n, l) => String(n).padStart(l, '0'); return `${p(Math.floor(ms / 3600000), 2)}:${p(Math.floor(ms / 60000) % 60, 2)}:${p(Math.floor(ms / 1000) % 60, 2)},${p(ms % 1000, 3)}`; }
function dl(name, text, type) { const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([text], { type: type || 'text/plain;charset=utf-8' })); a.download = name; a.click(); }
function projectJSON() { return JSON.stringify({ v: 1, txt: $('txt').value, scenes: S.scenes, d: S.d, FS }); }
function loadProject(o) { $('txt').value = o.txt || ''; S.scenes = o.scenes || []; S.d = o.d || S.d; Object.assign(FS, o.FS || {}); $('fs').value = FS.fs; $('fsv').textContent = (+FS.fs).toFixed(1); $('hl').checked = FS.hl; $('tcOn').checked = !!FS.tcol; S.sel = 0; syncSel(); list(); draw(0); }
var asTimer = 0; function autosave() { clearTimeout(asTimer); asTimer = setTimeout(() => { try { localStorage.setItem('dk_proj', projectJSON()); } catch (e) { } }, 800); }
async function caps() {
  let title = S.scenes[0] ? S.scenes[0].text : '';
  try { const j = await api(API + '/api/ai', { task: 'title', lines: S.scenes.map((x) => x.text) }); if (j.title) title = j.title; } catch (e) { log('العنوان من أول سطر (تعذّر الذكاء).'); }
  const tag = '#ذكرى #تذكير #إسلاميات #مقاطع_دينية #دعاء #ذكر_الله #اللهم_صل_على_محمد #shorts #reels';
  const yt = `${title}\n\nاللهم انفعنا بما علمتنا وعلمنا ما ينفعنا 🤍\nتابع «ذِكْرَى» ليصلك تذكير جديد كل يوم، وشارك الفيديو لعلّه يكون سببًا في خير.\n\n${tag}`;
  const tt = `${title} 🤍 تابع «ذِكْرَى» لتذكير يومي 🤍 #ذكرى #تذكير #إسلاميات #دعاء #fyp`;
  const el = $('caps'); el.innerHTML = '';
  [['يوتيوب وفيسبوك', yt], ['تيك توك', tt]].forEach(([n, v]) => { const d = document.createElement('div'); d.innerHTML = `<label>${n}</label><textarea style="min-height:120px"></textarea><button style="margin-top:4px">نسخ</button>`; const ta = d.querySelector('textarea'); ta.value = v; d.querySelector('button').onclick = () => navigator.clipboard.writeText(ta.value).then(() => log('نُسخ: ' + n, 'ok')); el.appendChild(d); });
}
$('bUndo').onclick = undo; $('bRedo').onclick = redo; $('bSplit').onclick = split; $('bMerge').onclick = merge; $('bDup').onclick = dup; $('bUp').onclick = () => mv(-1); $('bDown').onclick = () => mv(1); $('bSnap').onclick = snapPauses;
$('bSrt').onclick = () => { normalize(); dl('dhikra.srt', S.scenes.map((x, i) => `${i + 1}\n${srtT(x.start)} --> ${srtT(x.end)}\n${x.text}\n`).join('\n')); };
$('bSave').onclick = () => dl('dhikra_project.json', projectJSON(), 'application/json');
$('load').onchange = async (e) => { const f = e.target.files[0]; if (f) { try { loadProject(JSON.parse(await f.text())); log('فُتح المشروع.', 'ok'); } catch (er) { log('ملف غير صالح.', 'bad'); } } };
$('bCaps').onclick = caps;
$('fs').oninput = () => { FS.fs = +$('fs').value; $('fsv').textContent = FS.fs.toFixed(1); draw(cur()); autosave(); };
$('hl').onchange = () => { FS.hl = $('hl').checked; draw(cur()); autosave(); };
const tcUpd = () => { FS.tcol = $('tcOn').checked ? $('tc').value : ''; draw(cur()); autosave(); }; $('tcOn').onchange = tcUpd; $('tc').oninput = tcUpd;
document.addEventListener('keydown', (e) => { const tg = e.target.tagName; if (tg === 'INPUT' || tg === 'TEXTAREA' || tg === 'SELECT') return;
  if (e.code === 'Space') { e.preventDefault(); playing ? stop() : play(); } else if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') { const v = Math.max(0, cur() + (e.key === 'ArrowRight' ? 1 : -1)); if (playing) stop(); if (S.hasAudio) audioEl.currentTime = v; draw(v); } else if (e.key === 'n') newDesign(); else if (e.ctrlKey && e.key === 'z') undo(); else if (e.ctrlKey && e.key === 'y') redo(); });
const _aud = $('aud').onchange; $('aud').onchange = (e) => { _aud(e); if (e.target.files[0]) analyzeAudio(e.target.files[0]); };
try { const o = localStorage.getItem('dk_proj'); if (o) loadProject(JSON.parse(o)); } catch (e) { }
renderJobs(); checkJobs(); setInterval(checkJobs, 30000);

function setQ(q) { Q = q; cv.width = Math.round(W * q); cv.height = Math.round(H * q); draw(cur()); }
$('endc').onchange = () => { snap(); const last = S.scenes[S.scenes.length - 1], has = last && last.text === 'ذِكْرَى';
  if ($('endc').checked && !has) { const e = last ? last.end : 0; S.scenes.push({ start: e, end: e + 1.6, text: 'ذِكْرَى', shape: 7 }); } else if (!$('endc').checked && has) S.scenes.pop();
  list(); draw(cur()); };
setQ(0.5);

/* ---------------- more features ---------------- */
$('vg').oninput = () => { if (voiceG) voiceG.gain.value = +$('vg').value; };
$('sAn').onchange = () => draw(cur()); $('fade').onchange = () => draw(cur()); $('guides').onchange = () => draw(cur());
function speechSpan() { let a = -1, b = -1; S.env.forEach((v, i) => { if (v >= 0.06) { if (a < 0) a = i; b = i; } }); return a < 0 ? null : [a * 0.05, (b + 1) * 0.05]; }
function byPauses() {
  const n = S.scenes.length - 1; if (n < 1) return log('تحتاج مشهدين على الأقل.', 'bad'); if (!S.pauses.length) return log('ارفع الصوت أولًا.', 'bad');
  const ps = S.pauses.slice().sort((a, b) => (b.e - b.s) - (a.e - a.s)).slice(0, n).sort((a, b) => a.s - b.s);
  if (ps.length < n) return log(`الوقفات المسموعة (${S.pauses.length}) أقل من الحدود المطلوبة (${n}). استخدم «التقاط الصمت» أو الإنتاج الاحترافي.`, 'bad');
  snap(); const sp = speechSpan() || [0.1, S.dur], b = [sp[0], ...ps.map((p) => (p.s + p.e) / 2), sp[1] + 0.3];
  S.scenes.forEach((c, i) => { c.start = +b[i].toFixed(2); c.end = +(i === n ? b[i + 1] : b[i + 1] - 0.02).toFixed(2); }); normalize(); list(); draw(S.scenes[0].start); log('وُزّعت المشاهد على أطول ' + n + ' وقفة.', 'ok');
}
let galPage = 0;
function gallery() {
  const g = $('gal'); g.style.display = 'block'; const grid = $('gGrid'); grid.innerHTML = ''; const P = PALS[S.d.pal]; $('gPg').textContent = `${galPage + 1} / 20`;
  for (let k = 1; k <= 60; k++) {
    const id = galPage * 60 + k, c = document.createElement('canvas'); c.width = c.height = 120; c.style.cssText = 'width:100%;height:auto;aspect-ratio:1;border-radius:8px;cursor:pointer;max-width:none';
    const x = c.getContext('2d'); x.fillStyle = P.bg[0]; x.fillRect(0, 0, 120, 120);
    try { ctx = x; ctx.save(); ctx.translate(60, 60); ctx.scale(0.2, 0.2); shape(id, 270, 0, P); ctx.restore(); } finally { ctx = mainCtx; }
    x.fillStyle = P.tx; x.font = '12px sans-serif'; x.fillText(id, 4, 14);
    c.onclick = () => { const sc = sel(); if (!sc) return; snap(); sc.shape = id; g.style.display = 'none'; list(); draw(sc.start); }; grid.appendChild(c);
  }
}
$('bGal').onclick = gallery; $('gClose').onclick = () => { $('gal').style.display = 'none'; };
$('gPrev').onclick = () => { galPage = (galPage + 19) % 20; gallery(); }; $('gNext').onclick = () => { galPage = (galPage + 1) % 20; gallery(); };
$('bByP').onclick = byPauses;
$('bThumb').onclick = () => { const t = S.scenes[0] ? S.scenes[0].start + 0.6 : 0, q = Q, f = $('fade').checked; $('fade').checked = false; EXPORTING = true; setQ(1); draw(t); cv.toBlob((b) => { const a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = 'dhikra_cover.png'; a.click(); }); EXPORTING = false; $('fade').checked = f; setTimeout(() => setQ(q), 300); };
$('srtIn').onchange = async (e) => {
  const f = e.target.files[0]; if (!f) return; const out = [];
  (await f.text()).replace(/\r/g, '').split(/\n\n+/).forEach((b) => { const m = b.match(/(\d+):(\d+):(\d+)[,.](\d+)\s*-->\s*(\d+):(\d+):(\d+)[,.](\d+)\s*\n([\s\S]+)/); if (m) { const T = (h2, mi, se, ms) => +h2 * 3600 + +mi * 60 + +se + +ms / 1000; out.push({ start: T(m[1], m[2], m[3], m[4]), end: T(m[5], m[6], m[7], m[8]), text: m[9].trim().replace(/\n+/g, ' '), shape: 0 }); } });
  if (!out.length) return log('لا مشاهد في الملف.', 'bad'); snap(); S.scenes = out; S.sel = 0; $('txt').value = out.map((x) => x.text).join('\n'); list(); draw(0); log(`استُوردت ${out.length} مشاهد.`, 'ok');
};
const DIALECT = ['شفت', 'عشان', 'عشانْ', 'اللي', 'لساتك', 'ليش', 'وين', 'هاذا', 'هاد', 'شو', 'كيفك', 'مش', 'بدي', 'دلوقتي', 'إيش', 'ايش', 'شنو', 'مو', 'يبغى', 'بغيت', 'زي', 'حاجة', 'قاعد', 'هسا', 'لسه', 'جوز', 'سوى', 'يقولون'];
function lint() {
  const out = [];
  S.scenes.forEach((s, i) => {
    const t = s.text, n = i + 1, w = t.split(/\s+/).filter(Boolean);
    if (/\s{2,}/.test(t)) out.push(`${n}: مسافات مزدوجة`); if (/[A-Za-z]/.test(t)) out.push(`${n}: حروف لاتينية`);
    if ((t.match(/﴿/g) || []).length !== (t.match(/﴾/g) || []).length) out.push(`${n}: ﴿ ﴾ غير متطابقة`);
    if ((t.match(/«/g) || []).length !== (t.match(/»/g) || []).length) out.push(`${n}: « » غير متطابقة`);
    for (let k = 1; k < w.length; k++) if (w[k] === w[k - 1]) out.push(`${n}: كلمة مكررة «${w[k]}»`);
    if (/ﷺ/.test(t)) out.push(`${n}: الرمز ﷺ قد لا يظهر في الخط، اكتب «صلى الله عليه وسلم»`);
    if (t.length > 60) out.push(`${n}: سطر طويل (${t.length} حرفًا)، فكّر في التقسيم`);
    const d = DIALECT.filter((x) => w.some((y) => clean(y) === clean(x))); if (d.length) out.push(`${n}: كلمات عامية تُحفظ كما نُطقت: ${d.join('، ')}`);
    if (t.length > 12 && (t.match(/[ً-ْ]/g) || []).length < clean(t).replace(/\s/g, '').length * 0.2) out.push(`${n}: تشكيل قليل`);
  });
  log(out.length ? 'نتيجة الفحص:\n• ' + out.join('\n• ') : 'الفحص المحلي: لا ملاحظات.', out.length ? '' : 'ok');
}
$('bLint').onclick = lint;

if (/Android|iPhone|iPad|Mobile/i.test(navigator.userAgent)) $('sq').value = '720';
