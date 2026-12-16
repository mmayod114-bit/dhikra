// لوحة النائب وفريق الذكاء الاصطناعي — مسار /console داخل Worker
// يُضاف إلى worker.js بواسطة zaytouna/build.js. أسرار مطلوبة (بالاسم فقط):
//   CONSOLE_KEY (كلمة دخول اللوحة) · GEMINI_API_KEY[...] (أي سرّ يبدأ بـ GEMINI) · GITHUB_TOKEN (اختياري؛ وإلا يُرسل من المتصفح)
// ربط D1 باسم DB (موجود أصلاً).
const consoleRoute = (() => {
  'use strict';
  const DEF_REPO = 'mmayod114-bit/dhikra';
  const MAXOUT = 24000;
  const te = new TextEncoder();
  const now = () => Date.now();
  const rid = () => Math.random().toString(36).slice(2, 10) + Math.random().toString(36).slice(2, 6);
  const msgOf = e => String((e && e.message) || e || 'خطأ غير معروف').slice(0, 600);
  const jres = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } });
  const fail = (m, s = 400) => jres({ error: m }, s);
  const clip = (s, n = MAXOUT) => { s = String(s == null ? '' : s); return s.length > n ? s.slice(0, n) + '\n…[قُطع ' + (s.length - n) + ' حرفًا]' : s; };

  function toB64(buf) { const a = buf instanceof Uint8Array ? buf : new Uint8Array(buf); let s = ''; for (let i = 0; i < a.length; i += 0x8000) s += String.fromCharCode.apply(null, a.subarray(i, i + 0x8000)); return btoa(s); }
  function fromB64(b) { const s = atob(b); const a = new Uint8Array(s.length); for (let i = 0; i < s.length; i++) a[i] = s.charCodeAt(i); return a; }
  const u8b64 = str => toB64(te.encode(str));
  const b64u8 = b => new TextDecoder('utf-8').decode(fromB64(b));

  // ---------- المصادقة ----------
  const fails = new Map();
  async function sha(s) { return new Uint8Array(await crypto.subtle.digest('SHA-256', te.encode(String(s)))); }
  async function authState(req, env) {
    if (!env.CONSOLE_KEY) return 'nokey';
    const ip = req.headers.get('cf-connecting-ip') || 'x';
    const f = fails.get(ip);
    if (f && f.n >= 12 && now() - f.t < 600000) return 'limited';
    const h = req.headers.get('authorization') || '';
    const t = h.startsWith('Bearer ') ? h.slice(7).trim() : '';
    const a = await sha(t), b = await sha(env.CONSOLE_KEY);
    let d = 0; for (let i = 0; i < 32; i++) d |= a[i] ^ b[i];
    if (d === 0) { fails.delete(ip); return 'ok'; }
    fails.set(ip, { n: ((f && now() - f.t < 600000) ? f.n : 0) + 1, t: now() });
    return 'bad';
  }

  // ---------- قاعدة البيانات D1 ----------
  const dbReady = new WeakMap();
  function ensure(env) {
    if (!env.DB) throw new Error('لا يوجد ربط D1 باسم DB في الـWorker');
    if (!dbReady.has(env.DB)) {
      dbReady.set(env.DB, env.DB.batch([
        env.DB.prepare('CREATE TABLE IF NOT EXISTS console_threads (id TEXT PRIMARY KEY, title TEXT, agent TEXT, roles TEXT, fullp INTEGER DEFAULT 1, status TEXT DEFAULT \'idle\', lease INTEGER DEFAULT 0, steps INTEGER DEFAULT 0, created INTEGER, updated INTEGER)'),
        env.DB.prepare('CREATE TABLE IF NOT EXISTS console_msgs (id INTEGER PRIMARY KEY AUTOINCREMENT, thread TEXT, who TEXT, content TEXT, ts INTEGER)'),
        env.DB.prepare('CREATE INDEX IF NOT EXISTS console_msgs_t ON console_msgs(thread, who, id)'),
        env.DB.prepare('CREATE TABLE IF NOT EXISTS console_kv (k TEXT PRIMARY KEY, v TEXT)')
      ]).catch(e => { dbReady.delete(env.DB); throw e; }));
    }
    return dbReady.get(env.DB);
  }
  const q = (env, sql, ...a) => env.DB.prepare(sql).bind(...a);
  async function kvGet(env, k) { const r = await q(env, 'SELECT v FROM console_kv WHERE k=?', k).first(); return r ? r.v : null; }
  async function kvSet(env, k, v) { await q(env, 'INSERT INTO console_kv(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v', k, String(v)).run(); }
  async function getThread(env, id) { return await q(env, 'SELECT * FROM console_threads WHERE id=?', id).first(); }
  async function makeThread(env, o) {
    const id = o.id || ('t_' + rid()), t = now();
    await q(env, 'INSERT INTO console_threads(id,title,agent,roles,fullp,status,lease,steps,created,updated) VALUES(?,?,?,?,?,?,?,?,?,?)', id, o.title || 'محادثة جديدة', o.agent || 'deputy', JSON.stringify(o.roles || []), o.full === 0 ? 0 : 1, 'idle', 0, 0, t, t).run();
    return await getThread(env, id);
  }
  async function addMsg(env, thread, who, content, ts) {
    await q(env, 'INSERT INTO console_msgs(thread,who,content,ts) VALUES(?,?,?,?)', thread, who, JSON.stringify(content), ts || now()).run();
    await q(env, 'UPDATE console_threads SET updated=? WHERE id=?', now(), thread).run();
  }
  async function loadContents(env, thread, who) {
    const r = await q(env, 'SELECT content FROM console_msgs WHERE thread=? AND who=? ORDER BY id', thread, who).all();
    const out = [];
    for (const row of (r.results || [])) { try { out.push(JSON.parse(row.content)); } catch (e) { /* صف تالف: يُتجاهل */ } }
    return out;
  }

  // ---------- GitHub ----------
  const REPO_RE = /^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/;
  const encPath = p => String(p).split('/').map(encodeURIComponent).join('/');
  function mkctx(env, req) {
    const tok = (env.GITHUB_TOKEN || env.GH_TOKEN || (req && req.headers.get('x-gh-token')) || '').trim();
    return { env, tok, repo: DEF_REPO, bud: { n: 0, max: parseInt(env.CONSOLE_SUBREQ_MAX, 10) || 40 } };
  }
  // حدّ Cloudflare: 50 طلبًا خارجيًا لكل استدعاء في الخطة المجانية → نحسبها ونؤجّل بدل الانهيار
  class Wait extends Error { constructor(m, after) { super(m); this.wait = after || 30; } }
  function spend(c, n) { if (!c || !c.bud) return; if (c.bud.n + (n || 1) > c.bud.max) throw new Wait('انتهت ميزانية الطلبات لهذه الجولة (حدّ Cloudflare)', 5); c.bud.n += (n || 1); }
  const sfetch = (c, u, i) => { spend(c, 1); return fetch(u, i); };
  async function pool(items, n, fn) {
    const out = new Array(items.length); let i = 0;
    await Promise.all(Array.from({ length: Math.min(n, items.length) }, async () => { for (;;) { const k = i++; if (k >= items.length) return; out[k] = await fn(items[k]); } }));
    return out;
  }
  async function gh(c, method, path, body, o = {}) {
    if (!c.tok) throw new Error('لا يوجد توكن GitHub (أضف سرّ GITHUB_TOKEN للـWorker أو احفظ التوكن في متصفحك من رافع الملفات)');
    const headers = { Authorization: 'Bearer ' + c.tok, Accept: o.accept || 'application/vnd.github+json', 'User-Agent': 'dhikra-console', 'X-GitHub-Api-Version': '2022-11-28' };
    if (body !== undefined) headers['content-type'] = 'application/json';
    spend(c, 1);
    return await fetch('https://api.github.com' + path, { method, headers, body: body !== undefined ? JSON.stringify(body) : undefined, signal: AbortSignal.timeout(o.timeout || 45000) });
  }
  async function ghJson(c, method, path, body, okCodes) {
    const r = await gh(c, method, path, body);
    const t = await r.text();
    if (!(r.ok || (okCodes || []).includes(r.status))) throw new Error('GitHub ' + r.status + ' ' + method + ' ' + path.split('?')[0] + ' — ' + t.slice(0, 300));
    try { return t ? JSON.parse(t) : {}; } catch (e) { return { raw: t }; }
  }
  const repoOf = (c, a) => { const r = (a && a.repo) || c.repo; if (!REPO_RE.test(r)) throw new Error('اسم مستودع غير صالح: ' + r); return r; };
  const pathOf = p => { p = String(p || '').replace(/^\/+/, ''); if (p.includes('..') || p.length > 400) throw new Error('مسار غير صالح'); return p; };
  async function readText(c, repo, path, ref) {
    const r = await gh(c, 'GET', `/repos/${repo}/contents/${encPath(path)}${ref ? '?ref=' + encodeURIComponent(ref) : ''}`, undefined, { accept: 'application/vnd.github.raw+json' });
    if (r.status === 404) return null;
    if (!r.ok) throw new Error('GitHub ' + r.status + ' قراءة ' + path + ' — ' + (await r.text()).slice(0, 200));
    const buf = new Uint8Array(await r.arrayBuffer());
    const probe = buf.subarray(0, 4000);
    for (let i = 0; i < probe.length; i++) if (probe[i] === 0) return { binary: true, size: buf.length };
    return { text: new TextDecoder('utf-8').decode(buf), size: buf.length };
  }
  async function putFile(c, repo, path, b64, message, branch) {
    for (let attempt = 0; attempt < 3; attempt++) {
      let sha;
      const g = await gh(c, 'GET', `/repos/${repo}/contents/${encPath(path)}${branch ? '?ref=' + encodeURIComponent(branch) : ''}`);
      if (g.ok) { const j = await g.json(); sha = j.sha; } else if (g.status !== 404) throw new Error('GitHub ' + g.status + ' — ' + (await g.text()).slice(0, 200));
      const body = { message, content: b64 }; if (sha) body.sha = sha; if (branch) body.branch = branch;
      const r = await gh(c, 'PUT', `/repos/${repo}/contents/${encPath(path)}`, body, { timeout: 120000 });
      const t = await r.text();
      if (r.ok) { const j = JSON.parse(t); return { sha: j.content && j.content.sha, commit: j.commit && j.commit.sha, created: !sha }; }
      if (r.status === 409 || r.status === 422) { await new Promise(s => setTimeout(s, 700 * (attempt + 1))); continue; }
      throw new Error('GitHub ' + r.status + ' كتابة ' + path + ' — ' + t.slice(0, 300));
    }
    throw new Error('تعذّرت الكتابة بسبب تعارض متكرر: ' + path);
  }

  const BLOCK = [
    /^\/repos\/[^/]+\/[^/]+\/?$/ , /\/transfer\b/, /\/collaborators\b/, /^\/user\b(?!\/repos)/, /^\/orgs\b/, /^\/admin\b/, /\/actions\/secrets\b/, /\/keys\b/, /\/hooks\b/, /^\/applications\b/
  ];
  function apiAllowed(method, path, body) {
    if (!/^\/[A-Za-z0-9_\-./%?&=:+,~@]*$/.test(path) || path.includes('..') || path.includes('//')) return 'مسار غير صالح';
    const p = path.split('?')[0];
    if (method !== 'GET') { for (const re of BLOCK) if (re.test(p)) return 'ممنوع حمايةً للحساب: ' + method + ' ' + p; }
    if (method === 'GET' && /\/actions\/secrets\b/.test(p)) return 'ممنوع';
    return '';
  }

  // ---------- Gemini ----------
  const modelCache = new Map();
  let keyRot = 0;
  const hasCalls = c => (c.parts || []).some(p => p.functionCall);
  const hasResp = c => (c.parts || []).some(p => p.functionResponse);
  function geminiKeyPairs(env) {
    const out = [], seen = new Set();
    for (const n of Object.keys(env).sort()) {
      const v = env[n];
      if (/^GEMINI/i.test(n) && !/(MODEL|URL|ENDPOINT|NAME|PROJECT|REGION)/i.test(n) && typeof v === 'string') {
        const t = v.trim();
        if (t.length >= 2 && !/\s/.test(t) && !/^(models\/)?gemini-\d/i.test(t) && !/^https?:/i.test(t) && !seen.has(t)) { seen.add(t); out.push([n, t]); }
      }
    }
    return out;
  }
  const geminiKeys = env => geminiKeyPairs(env).map(p => p[1]);
  const BAD_KEY = /API key not valid|API_KEY_INVALID|API key expired|key.*(?:invalid|revoked|suspended)|PERMISSION_DENIED/i;
  const STALE_MODELS = ['gemini-3.1-pro-preview', 'gemini-3.8-flash', 'gemini-2.5-flash'];
  function rankModels(names) {
    const sc = n => { const m = /^gemini-(\d+(?:\.\d+)?)-(pro|flash)(-lite)?/.exec(n); if (!m) return -1; return (m[2] === 'pro' ? 100 : 0) + parseFloat(m[1]) - (m[3] ? 3 : 0) - (/preview|exp/.test(n) ? 0.2 : 0); };
    return names.filter(n => /^gemini-/.test(n) && !/(tts|image|embed|live|audio|robotics|computer|vision|learnlm|gemma|native|thinking-exp|customtools|-latest$)/.test(n) && sc(n) >= 0).sort((a, b) => sc(b) - sc(a));
  }
  const fnv = s => { let h = 2166136261; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return (h >>> 0).toString(36); };
  async function loadHealth(env) { try { const v = await kvGet(env, 'gem_health'); const o = v ? JSON.parse(v) : {}; const t = now(); for (const k of Object.keys(o)) if (o[k] < t) delete o[k]; return o; } catch (e) { return {}; } }
  async function saveHealth(env, o) { try { await kvSet(env, 'gem_health', JSON.stringify(o)); } catch (e) { /* أفضل جهد */ } }
  async function modelList(c, keys, health) {
    const mem = modelCache.get('list'); if (mem && now() - mem.t < 6 * 3600000) return mem.list;
    let stale = null;
    try { const v = await kvGet(c.env, 'gem_models'); if (v) { const o = JSON.parse(v); if (o.list && o.list.length) { stale = o; if (now() - o.t < 6 * 3600000) { modelCache.set('list', o); return o.list; } } } } catch (e) { /* تابع */ }
    let list = [];
    for (const key of keys.slice(0, 4)) {
      if (health && health['K' + fnv(key)] > now()) continue;
      try {
        const r = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=200', { headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(20000) });
        if (r.ok) { const j = await r.json(); list = rankModels((j.models || []).filter(m => (m.supportedGenerationMethods || []).includes('generateContent')).map(m => String(m.name).split('/').pop())); if (list.length) break; }
        else { const tx = await r.text(); if (health && (r.status === 400 || r.status === 401 || r.status === 403) && BAD_KEY.test(tx)) { health['K' + fnv(key)] = now() + 6 * 3600000; await saveHealth(c.env, health); } }
      } catch (e) { if (e && e.wait) throw e; }
    }
    if (list.length) { const o = { t: now(), list }; modelCache.set('list', o); try { await kvSet(c.env, 'gem_models', JSON.stringify(o)); } catch (e) { /* تابع */ } return list; }
    const fb = stale ? stale.list : STALE_MODELS;
    modelCache.set('list', { t: now() - 5.5 * 3600000, list: fb });
    return fb;
  }
  // يصلح أي سياق يرفضه Gemini بـ400: أدوار فارغة، استجابة أداة يتيمة، نداء بلا استجابة، أجزاء نص فارغة
  function sanitize(cs) {
    let out = [];
    for (const c of cs || []) {
      if (!c || !Array.isArray(c.parts)) continue;
      const parts = c.parts.filter(p => p && (p.functionCall || p.functionResponse || p.inlineData || (typeof p.text === 'string' && p.text.length)));
      if (!parts.length) continue;
      const role = c.role === 'model' ? 'model' : 'user';
      const last = out[out.length - 1];
      if (last && last.role === role && !hasCalls(last) && !hasCalls({ parts }) && !hasResp(last) && !hasResp({ parts })) last.parts = last.parts.concat(parts);
      else out.push({ role, parts });
    }
    for (let pass = 0; pass < 3; pass++) {
      const nx = [];
      for (let i = 0; i < out.length; i++) {
        const t = out[i], prev = nx[nx.length - 1], next = out[i + 1];
        if (hasResp(t) && !(prev && prev.role === 'model' && hasCalls(prev))) continue;
        if (hasCalls(t) && next && !(next.role === 'user' && hasResp(next))) continue;
        nx.push(t);
      }
      out = nx;
    }
    while (out.length && (out[0].role !== 'user' || hasResp(out[0]))) out.shift();
    return out;
  }
  const textOnly = cs => sanitize(cs.map(c => ({ role: c.role, parts: c.parts.filter(p => typeof p.text === 'string' && p.text).map(p => ({ text: p.text })) })).filter(c => c.parts.length));
  const keyName = (env, k) => { const p = geminiKeyPairs(env).find(x => x[1] === k); return p ? p[0] : ''; };
  function gmsg(t) { try { const j = JSON.parse(t); return String((j.error && j.error.message) || t); } catch (e) { return String(t); } }
  async function callGemini(c, o) {
    const env = c.env, ks = geminiKeys(env);
    if (!ks.length) throw new Error('لا يوجد مفتاح Gemini: أضف سرًّا اسمه يبدأ بـ GEMINI إلى أسرار الـWorker');
    const health = await loadHealth(env); let dirty = false;
    let list = (await modelList(c, ks, health)).slice(0, 6);
    if (o.fast) list = list.slice().sort((a, b) => (/flash/.test(b) ? 1 : 0) - (/flash/.test(a) ? 1 : 0));
    const rot = keyRot++ % ks.length, cands = [];
    for (const m of list) for (let i = 0; i < ks.length; i++) { const k = ks[(rot + i) % ks.length]; cands.push({ k, m, id: fnv(k) + '|' + m, kid: 'K' + fnv(k) }); }
    const t0 = now();
    const live = cands.filter(x => !(health[x.id] > t0) && !(health[x.kid] > t0));
    if (!live.length) {
      const soon = Math.min.apply(null, cands.map(x => Math.max(health[x.id] || 0, 0) || Infinity));
      throw new Wait('كل نماذج Gemini في فترة راحة (حصة أو ازدحام)', isFinite(soon) ? Math.max(5, Math.ceil((soon - t0) / 1000)) : 60);
    }
    const build = (cs, withTools) => {
      const b = { systemInstruction: { parts: [{ text: o.system }] }, contents: cs, generationConfig: { maxOutputTokens: o.maxTokens || 32000, temperature: 0.4 } };
      if (withTools && o.tools && o.tools.length) { b.tools = [{ functionDeclarations: o.tools }]; b.toolConfig = { functionCallingConfig: { mode: 'AUTO' } }; }
      return b;
    };
    const clean = sanitize(o.contents.map(c0 => ({ role: c0.role, parts: c0.parts.map(p => { const r = Object.assign({}, p); delete r.note; return r; }) })));
    if (!clean.length) throw new Error('سياق المحادثة فارغ بعد التنظيف');
    const errs = []; let tries = 0, transient = false;
    const send = async (x, body) => {
      const r = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models/' + x.m + ':generateContent', { method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': x.k }, body: JSON.stringify(body), signal: AbortSignal.timeout(170000) });
      return { r, t: await r.text() };
    };
    const okOut = (x, t) => {
      let j; try { j = JSON.parse(t); } catch (e) { errs.push(x.m + ': رد غير مفهوم'); return null; }
      const cand = j.candidates && j.candidates[0];
      if (cand && cand.content && cand.content.parts && cand.content.parts.length) return { content: { role: 'model', parts: cand.content.parts }, finish: cand.finishReason || '' };
      errs.push(x.m + ': رد فارغ (' + ((cand && cand.finishReason) || (j.promptFeedback && j.promptFeedback.blockReason) || '?') + ')');
      health[x.id] = now() + 15000; dirty = true;
      return null;
    };
    for (const x of live) {
      if (tries >= 4) break;
      if (health[x.kid] > now()) continue;
      tries++;
      let res;
      try { res = await send(x, build(clean, true)); }
      catch (e) { if (e && e.wait) { if (dirty) await saveHealth(env, health); if (errs.length) break; throw e; } errs.push(x.m + ': ' + msgOf(e).slice(0, 80)); health[x.id] = now() + 20000; dirty = true; transient = true; continue; }
      let { r, t } = res;
      if (r.status === 400 && BAD_KEY.test(t)) { health[x.kid] = now() + 6 * 3600000; dirty = true; errs.push(x.m + ': مفتاح غير صالح (' + (keyName(env, x.k) || '?') + ')'); continue; }
      if (r.status === 400) {
        const m400 = gmsg(t).slice(0, 140);
        try { const r2 = await send(x, build(textOnly(clean), false)); r = r2.r; t = r2.t; if (r.ok) errs.push('(400 بالأدوات → نجح نصيًا: ' + m400 + ')'); else errs.push(x.m + ': 400 ' + m400); }
        catch (e) { if (e && e.wait) { if (dirty) await saveHealth(env, health); throw e; } }
      }
      if (r.ok) { const out = okOut(x, t); if (out) { if (dirty) await saveHealth(env, health); return out; } continue; }
      const msg = gmsg(t).slice(0, 120), n = now();
      errs.push(x.m + ': ' + r.status + (r.status === 429 || r.status >= 500 ? '' : ' ' + msg));
      if (r.status === 404) health[x.id] = n + (/no longer available|deprecated/i.test(t) ? 7 * 86400000 : 86400000);
      else if (r.status === 429) { const mm = /retry(?:Delay)?"?[^0-9]{0,12}(\d+(?:\.\d+)?)s/i.exec(t); health[x.id] = n + (/PerDay|per day/i.test(t) ? 3600000 : Math.min(Math.max(((mm && parseFloat(mm[1])) || 60) * 1000, 20000), 600000)); transient = true; }
      else if (r.status === 401 || r.status === 403) health[x.kid] = n + (BAD_KEY.test(t) ? 6 * 3600000 : 3600000);
      else if (r.status >= 500) { health[x.id] = n + 20000; transient = true; }
      else health[x.id] = n + 30000;
      dirty = true;
    }
    if (dirty) await saveHealth(env, health);
    if (transient) {
      const n = now(), soon = Math.min.apply(null, cands.map(x => health[x.id] > n ? health[x.id] : Infinity));
      throw new Wait('Gemini مشغول أو وصل حدّ الحصة (' + errs.slice(0, 4).join(' | ') + ')', isFinite(soon) ? Math.max(10, Math.ceil((soon - n) / 1000)) : 45);
    }
    throw new Error('فشلت محاولات Gemini — ' + errs.slice(0, 6).join(' | '));
  }

  async function geminiCheck(c, opt) {
    const env = c.env, pairs = geminiKeyPairs(env), health = await loadHealth(env), res = [];
    if (opt && opt.reset) { try { await kvSet(env, 'gem_health', '{}'); await kvSet(env, 'gem_models', ''); modelCache.delete('list'); } catch (e) { /* تابع */ } for (const k of Object.keys(health)) delete health[k]; }
    for (const [name, key] of pairs.slice(0, 8)) {
      const row = { name, valid: false, status: 0, models: 0, note: '' };
      try {
        const r = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=200', { headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(20000) });
        row.status = r.status;
        if (r.ok) { const j = await r.json(); const l = rankModels((j.models || []).filter(m => (m.supportedGenerationMethods || []).includes('generateContent')).map(m => String(m.name).split('/').pop())); row.valid = true; row.models = l.length; row.top = l.slice(0, 3);
          if (opt && opt.deep && l.length) { const m = (l.find(x => /flash/.test(x)) || l[0]); const g = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models/' + m + ':generateContent', { method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': key }, body: JSON.stringify({ contents: [{ role: 'user', parts: [{ text: 'قل: تمام' }] }], generationConfig: { maxOutputTokens: 16 } }), signal: AbortSignal.timeout(30000) }); row.test = m + ' → ' + g.status; if (g.status === 429) row.note = 'الحصة منتهية الآن لهذا المفتاح/النموذج'; } }
        else { const tx = await r.text(); row.note = BAD_KEY.test(tx) ? 'المفتاح غير صالح — أنشئ مفتاحًا جديدًا من Google AI Studio' : gmsg(tx).slice(0, 100); }
      } catch (e) { if (e && e.wait) { row.note = 'تجاوز ميزانية الطلبات'; break; } row.note = msgOf(e).slice(0, 80); }
      res.push(row);
    }
    const n = now(), cool = Object.keys(health).filter(k => health[k] > n && k.indexOf('|') > 0).map(k => k.split('|')[1] + ' (' + Math.ceil((health[k] - n) / 1000) + 'ث)').slice(0, 12);
    return { keys: res, cooling: cool, total: pairs.length, ok: res.filter(r => r.valid).length };
  }

  // ---------- أدوات الوكيل ----------
  const S = (d, extra) => Object.assign({ type: 'STRING', description: d }, extra || {});
  const O = (props, req) => ({ type: 'OBJECT', properties: props, required: req || [] });
  const REPO_P = S('المستودع owner/name (الافتراضي ' + DEF_REPO + ')');
  const TOOLS = [
    { name: 'gh_tree', description: 'يعرض محتويات مجلد في مستودع.', parameters: O({ path: S('المسار (فارغ = الجذر)'), repo: REPO_P, ref: S('فرع أو commit') }), ro: 1 },
    { name: 'gh_read', description: 'يقرأ ملفًا نصيًا بأرقام الأسطر (نافذة start_line..end_line، الافتراضي أول 400 سطر).', parameters: O({ path: S('مسار الملف'), repo: REPO_P, ref: S('فرع'), start_line: { type: 'INTEGER' }, end_line: { type: 'INTEGER' } }, ['path']), ro: 1 },
    { name: 'gh_search', description: 'بحث في كود المستودع (الفرع الافتراضي فقط).', parameters: O({ query: S('نص البحث'), repo: REPO_P }, ['query']), ro: 1 },
    { name: 'gh_write', description: 'ينشئ ملفًا أو يستبدله كاملًا بـ commit على main (أو branch).', parameters: O({ path: S('المسار'), content: S('المحتوى الكامل'), message: S('رسالة الـcommit'), repo: REPO_P, branch: S('فرع') }, ['path', 'content', 'message']) },
    { name: 'gh_patch', description: 'يستبدل نصًا يظهر مرة واحدة بالضبط في ملف (للتعديلات الدقيقة على الملفات الكبيرة).', parameters: O({ path: S('المسار'), old: S('النص القديم تمامًا كما هو'), new: S('النص الجديد'), message: S('رسالة الـcommit'), repo: REPO_P, replace_all: { type: 'BOOLEAN' } }, ['path', 'old', 'new', 'message']) },
    { name: 'gh_delete', description: 'يحذف ملفًا بـ commit.', parameters: O({ path: S('المسار'), message: S('رسالة'), repo: REPO_P }, ['path', 'message']) },
    { name: 'gh_workflows', description: 'يسرد ملفات سير العمل.', parameters: O({ repo: REPO_P }), ro: 1 },
    { name: 'gh_runs', description: 'آخر تشغيلات Actions (مختصرة).', parameters: O({ workflow: S('اسم ملف سير العمل مثل mirage_render.yml'), status: S('completed|in_progress|queued|failure|success|action_required'), limit: { type: 'INTEGER' }, repo: REPO_P }), ro: 1 },
    { name: 'gh_run_logs', description: 'تفاصيل تشغيل: حالة المهام والخطوات الفاشلة وذيل سجلاتها.', parameters: O({ run_id: { type: 'INTEGER' }, tail: { type: 'INTEGER', description: 'عدد الأحرف من ذيل كل سجل (6000 افتراضيًا)' }, repo: REPO_P }, ['run_id']), ro: 1 },
    { name: 'gh_dispatch', description: 'يشغّل سير عمل workflow_dispatch.', parameters: O({ workflow: S('اسم الملف'), inputs: { type: 'OBJECT', description: 'مدخلات (نصوص)', properties: {} }, ref: S('الفرع (main)'), repo: REPO_P }, ['workflow']) },
    { name: 'gh_cancel_run', description: 'يلغي تشغيلًا.', parameters: O({ run_id: { type: 'INTEGER' }, repo: REPO_P }, ['run_id']) },
    { name: 'gh_rerun', description: 'يعيد تشغيل run (الفاشلة فقط اختياريًا).', parameters: O({ run_id: { type: 'INTEGER' }, failed_only: { type: 'BOOLEAN' }, repo: REPO_P }, ['run_id']) },
    { name: 'gh_view_image', description: 'يجلب صورة من المستودع (مثل ci_out/r_a.png) ويعرضها لك وللمستخدم في المحادثة.', parameters: O({ path: S('مسار الصورة'), repo: REPO_P, ref: S('فرع') }, ['path']), ro: 1 },
    { name: 'gemini_status', description: 'يفحص مفاتيح Gemini (صالحة؟ حصة؟) والنماذج الموقوفة مؤقتًا.', parameters: O({ deep: { type: 'BOOLEAN' } }), ro: 1 },
    { name: 'gh_repos', description: 'يسرد مستودعات الحساب.', parameters: O({}), ro: 1 },
    { name: 'gh_api', description: 'استدعاء GitHub REST مباشر (للحالات غير المغطاة). ممنوع: حذف/نقل المستودع، المتعاونون، الأسرار، المفاتيح، الخطافات.', parameters: O({ method: S('GET|POST|PUT|PATCH|DELETE'), path: S('مثل /repos/o/r/issues'), body: { type: 'OBJECT', description: 'جسم JSON', properties: {} } }, ['method', 'path']) },
    { name: 'web_fetch', description: 'يقرأ صفحة ويب عامة (https) نصيًا.', parameters: O({ url: S('رابط https') }, ['url']), ro: 1 },
    { name: 'ask_team', description: 'يستشير عضوًا متخصصًا من فريق Gemini (story, art, research, gaps, engine, audit, review). أدخل «فكّر بعمق» في السؤال.', parameters: O({ role: S('رمز العضو'), question: S('السؤال أو المهمة') }, ['role', 'question']), ro: 1 },
    { name: 'journal', description: 'يضيف سطرًا إلى ai/deputy/JOURNAL.md (ذاكرة الأعمال).', parameters: O({ text: S('السطر') }, ['text']) }
  ];
  const toolDecls = full => TOOLS.filter(t => full || t.ro).map(t => ({ name: t.name, description: t.description, parameters: t.parameters }));

  function slice(text, a, b) {
    const lines = text.split('\n'), total = lines.length;
    let s = Math.max(1, parseInt(a, 10) || 1), e = parseInt(b, 10) || (s + 399);
    if (e < s) e = s; e = Math.min(e, total, s + 1999);
    let out = '', n = 0;
    for (let i = s; i <= e; i++) { const l = i + '| ' + lines[i - 1] + '\n'; if (out.length + l.length > MAXOUT) break; out += l; n = i; }
    return `[${n ? s + '–' + n : 'فارغ'} من ${total} سطرًا]\n` + out;
  }
  const IMG = { png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', webp: 'image/webp', gif: 'image/gif', pdf: 'application/pdf' };
  const extOf = p => (String(p).split('.').pop() || '').toLowerCase();
  function privateHost(h) {
    h = h.toLowerCase();
    if (h === 'localhost' || h.endsWith('.local') || h.endsWith('.internal') || h.endsWith('.localhost') || !h.includes('.')) return true;
    if (/^\d+\.\d+\.\d+\.\d+$/.test(h) || h.includes(':') || h.startsWith('[')) return true;
    return false;
  }
  const rolesCache = { t: 0, v: null };
  async function loadRoles(c) {
    if (rolesCache.v && now() - rolesCache.t < 300000) return rolesCache.v;
    let v = { rules: '', roles: {} };
    try { const kvr = await kvGet(c.env, 'roles_json'); if (kvr) { const ko = JSON.parse(kvr); if (now() - ko.t < 600000 && ko.v && ko.v.roles) { rolesCache.t = now(); rolesCache.v = ko.v; return ko.v; } } } catch (e) { /* تابع */ }
    try { const r = await readText(c, DEF_REPO, 'ai/roles.json'); if (r && r.text) v = JSON.parse(r.text); } catch (e) { /* احتياط */ }
    if (rolesCache.v || v.roles) { rolesCache.t = now(); rolesCache.v = v; }
    if (v.roles && Object.keys(v.roles).length) { try { await kvSet(c.env, 'roles_json', JSON.stringify({ t: now(), v })); } catch (e) { /* تابع */ } }
    return v;
  }

  async function runTool(c, name, a, sink) {
    a = a || {};
    switch (name) {
      case 'gh_tree': {
        const repo = repoOf(c, a), p = pathOf(a.path);
        const j = await ghJson(c, 'GET', `/repos/${repo}/contents/${encPath(p)}${a.ref ? '?ref=' + encodeURIComponent(a.ref) : ''}`);
        if (!Array.isArray(j)) return { note: 'هذا ملف لا مجلد', name: j.name, size: j.size };
        const rows = j.slice(0, 400).map(x => (x.type === 'dir' ? 'd ' : 'f ') + x.name + (x.type === 'file' ? ' ' + x.size : ''));
        return { count: j.length, entries: rows.join('\n') };
      }
      case 'gh_read': {
        const repo = repoOf(c, a), p = pathOf(a.path);
        const r = await readText(c, repo, p, a.ref);
        if (!r) return { error: 'الملف غير موجود: ' + p };
        if (r.binary) return { error: 'ملف ثنائي (' + r.size + ' بايت)، استعمل gh_view_image للصور' };
        return { text: slice(r.text, a.start_line, a.end_line), size: r.size };
      }
      case 'gh_search': {
        const repo = repoOf(c, a);
        const r = await gh(c, 'GET', `/search/code?q=${encodeURIComponent(String(a.query).slice(0, 200) + ' repo:' + repo)}&per_page=15`, undefined, { accept: 'application/vnd.github.text-match+json' });
        const t = await r.text(); if (!r.ok) throw new Error('GitHub ' + r.status + ' بحث — ' + t.slice(0, 200));
        const j = JSON.parse(t);
        return { total: j.total_count, results: (j.items || []).map(i => i.path + (i.text_matches && i.text_matches[0] ? ' :: ' + String(i.text_matches[0].fragment).replace(/\s+/g, ' ').slice(0, 160) : '')).join('\n') };
      }
      case 'gh_write': {
        const repo = repoOf(c, a), p = pathOf(a.path);
        if (!p) throw new Error('المسار مطلوب');
        if (/^mirage\/assets\//.test(p)) throw new Error('ممنوع لمس mirage/assets');
        if (typeof a.content !== 'string' || a.content.length > 900000) throw new Error('المحتوى مفقود أو أكبر من 900KB');
        const r = await putFile(c, repo, p, u8b64(a.content), 'deputy: ' + String(a.message).slice(0, 180), a.branch);
        return { ok: true, path: p, commit: r.commit, created: r.created, bytes: a.content.length };
      }
      case 'gh_patch': {
        const repo = repoOf(c, a), p = pathOf(a.path);
        const r = await readText(c, repo, p);
        if (!r) throw new Error('الملف غير موجود: ' + p);
        if (r.binary) throw new Error('ملف ثنائي');
        const old = String(a.old), nw = String(a.new);
        if (!old) throw new Error('old فارغ');
        const cnt = r.text.split(old).length - 1;
        if (cnt === 0) throw new Error('النص القديم غير موجود حرفيًا (تحقق من المسافات وأسطر القراءة)');
        if (cnt > 1 && !a.replace_all) throw new Error('النص القديم يظهر ' + cnt + ' مرات؛ وسّعه ليصير فريدًا أو استعمل replace_all');
        const out = a.replace_all ? r.text.split(old).join(nw) : r.text.replace(old, () => nw);
        const w = await putFile(c, repo, p, u8b64(out), 'deputy: ' + String(a.message).slice(0, 180));
        return { ok: true, path: p, replaced: a.replace_all ? cnt : 1, commit: w.commit };
      }
      case 'gh_delete': {
        const repo = repoOf(c, a), p = pathOf(a.path);
        const g = await ghJson(c, 'GET', `/repos/${repo}/contents/${encPath(p)}`);
        await ghJson(c, 'DELETE', `/repos/${repo}/contents/${encPath(p)}`, { message: 'deputy: ' + String(a.message).slice(0, 180), sha: g.sha });
        return { ok: true, deleted: p };
      }
      case 'gh_workflows': {
        const j = await ghJson(c, 'GET', `/repos/${repoOf(c, a)}/actions/workflows?per_page=100`);
        return { workflows: (j.workflows || []).map(w => w.path.split('/').pop() + ' [' + w.state + ']').join('\n') };
      }
      case 'gh_runs': {
        const repo = repoOf(c, a), lim = Math.min(Math.max(parseInt(a.limit, 10) || 8, 1), 30);
        const base = a.workflow ? `/repos/${repo}/actions/workflows/${encodeURIComponent(a.workflow)}/runs` : `/repos/${repo}/actions/runs`;
        const j = await ghJson(c, 'GET', base + `?per_page=${lim}` + (a.status ? '&status=' + encodeURIComponent(a.status) : ''));
        return { runs: (j.workflow_runs || []).map(r => `#${r.id} ${r.name} | ${r.status}/${r.conclusion || '-'} | ${r.created_at} | ${String(r.display_title || '').slice(0, 70)}`).join('\n') };
      }
      case 'gh_run_logs': {
        const repo = repoOf(c, a), id = parseInt(a.run_id, 10), tail = Math.min(Math.max(parseInt(a.tail, 10) || 6000, 500), 12000);
        if (!id) throw new Error('run_id مطلوب');
        const run = await ghJson(c, 'GET', `/repos/${repo}/actions/runs/${id}`);
        const jobs = (await ghJson(c, 'GET', `/repos/${repo}/actions/runs/${id}/jobs?per_page=50`)).jobs || [];
        const out = [`#${id} ${run.name}: ${run.status}/${run.conclusion || '-'}`];
        let shown = 0;
        for (const jb of jobs) {
          const bad = (jb.steps || []).filter(s => s.conclusion === 'failure').map(s => s.name);
          out.push(`- ${jb.name}: ${jb.status}/${jb.conclusion || '-'}` + (bad.length ? ' | خطوات فاشلة: ' + bad.join(', ') : ''));
          if (jb.conclusion === 'failure' && shown < 3) {
            shown++;
            try { const r = await gh(c, 'GET', `/repos/${repo}/actions/jobs/${jb.id}/logs`, undefined, { timeout: 60000 }); out.push('  ---- ذيل السجل ----\n' + (await r.text()).slice(-tail)); } catch (e) { out.push('  (تعذّر جلب السجل: ' + msgOf(e) + ')'); }
          }
        }
        return { text: clip(out.join('\n')) };
      }
      case 'gh_dispatch': {
        const repo = repoOf(c, a), wf = String(a.workflow || '').replace(/[^A-Za-z0-9_.-]/g, '');
        if (!wf) throw new Error('اسم سير العمل مطلوب');
        const inputs = {}; for (const k of Object.keys(a.inputs || {})) inputs[k] = String(a.inputs[k]);
        const r = await gh(c, 'POST', `/repos/${repo}/actions/workflows/${wf}/dispatches`, { ref: a.ref || 'main', inputs });
        if (r.status !== 204) throw new Error('GitHub ' + r.status + ' dispatch — ' + (await r.text()).slice(0, 250) + (r.status === 404 ? ' (قد يتأخر ظهور سير عمل جديد ثوانٍ؛ أعد بعد قليل)' : ''));
        return { ok: true, dispatched: wf };
      }
      case 'gh_cancel_run': { const r = await gh(c, 'POST', `/repos/${repoOf(c, a)}/actions/runs/${parseInt(a.run_id, 10)}/cancel`); return { ok: r.status === 202, status: r.status }; }
      case 'gh_rerun': { const r = await gh(c, 'POST', `/repos/${repoOf(c, a)}/actions/runs/${parseInt(a.run_id, 10)}/${a.failed_only ? 'rerun-failed-jobs' : 'rerun'}`); return { ok: r.status === 201, status: r.status }; }
      case 'gh_view_image': {
        const repo = repoOf(c, a), p = pathOf(a.path), mime = IMG[extOf(p)];
        if (!mime) throw new Error('امتداد غير مدعوم للعرض');
        const r = await gh(c, 'GET', `/repos/${repo}/contents/${encPath(p)}${a.ref ? '?ref=' + encodeURIComponent(a.ref) : ''}`, undefined, { accept: 'application/vnd.github.raw+json', timeout: 90000 });
        if (!r.ok) throw new Error('GitHub ' + r.status + ' تعذّر جلب الصورة ' + p);
        const buf = new Uint8Array(await r.arrayBuffer());
        if (buf.length > 7000000) throw new Error('الصورة أكبر من 7MB');
        if (sink) sink.push({ inlineData: { mimeType: mime, data: toB64(buf) }, note: p });
        return { ok: true, image: p, repo, size: buf.length, ref: a.ref || '' };
      }
      case 'gemini_status': return await geminiCheck(c, { deep: !!a.deep });
      case 'gh_repos': {
        const j = await ghJson(c, 'GET', '/user/repos?per_page=100&sort=pushed');
        return { repos: (Array.isArray(j) ? j : []).map(r => r.full_name + (r.private ? ' (خاص)' : '')).join('\n') };
      }
      case 'gh_api': {
        const m = String(a.method || '').toUpperCase();
        if (!['GET', 'POST', 'PUT', 'PATCH', 'DELETE'].includes(m)) throw new Error('طريقة غير صالحة');
        const bad = apiAllowed(m, String(a.path || ''), a.body);
        if (bad) throw new Error(bad);
        if (m === 'PATCH' && /^\/repos\/[^/]+\/[^/]+\/?$/.test(String(a.path).split('?')[0])) throw new Error('ممنوع تعديل إعدادات المستودع');
        const r = await gh(c, m, a.path, m === 'GET' ? undefined : (a.body || {}));
        const t = await r.text();
        return { status: r.status, body: clip(t, 12000) };
      }
      case 'web_fetch': {
        let u; try { u = new URL(String(a.url)); } catch (e) { throw new Error('رابط غير صالح'); }
        if (u.protocol !== 'https:' || privateHost(u.hostname)) throw new Error('مسموح بروابط https العامة فقط');
        spend(c, 1);
        const r = await fetch(u.toString(), { headers: { 'User-Agent': 'dhikra-console', Accept: 'text/html,text/plain,application/json' }, redirect: 'follow', signal: AbortSignal.timeout(25000) });
        let t = await r.text();
        if (/html/i.test(r.headers.get('content-type') || '')) t = t.replace(/<(script|style)[\s\S]*?<\/\1>/gi, ' ').replace(/<[^>]+>/g, ' ').replace(/&nbsp;/g, ' ').replace(/\s+/g, ' ');
        return { status: r.status, text: clip(t, 14000) };
      }
      case 'ask_team': {
        const rl = await loadRoles(c), role = String(a.role || '');
        const info = rl.roles && rl.roles[role];
        if (!info) return { error: 'عضو غير موجود. المتاحون: ' + Object.keys(rl.roles || {}).join(', ') };
        const res = await callGemini(c, { system: (rl.rules || '') + '\n\n' + info.system, contents: [{ role: 'user', parts: [{ text: String(a.question).slice(0, 20000) }] }], maxTokens: 12000 });
        return { role, answer: clip(res.content.parts.map(p => p.text || '').join(''), 14000) };
      }
      case 'journal': {
        const p = 'ai/deputy/JOURNAL.md', r = await readText(c, DEF_REPO, p);
        let old = r && r.text ? r.text : '# سجل النائب\n';
        old += '- ' + new Date().toISOString().slice(0, 16).replace('T', ' ') + ' UTC — ' + String(a.text).replace(/\n+/g, ' ').slice(0, 600) + '\n';
        if (old.length > 60000) old = '# سجل النائب (مقتطع)\n' + old.slice(-50000);
        await putFile(c, DEF_REPO, p, u8b64(old), 'deputy: journal');
        return { ok: true };
      }
      default: return { error: 'أداة غير معروفة: ' + name };
    }
  }

  // ---------- بناء التعليمات ----------
  const sysCache = new Map();
  async function fileTxt(c, p, cap, tail) {
    try { const r = await readText(c, DEF_REPO, p); if (r && r.text) return tail ? r.text.slice(-cap) : r.text.slice(0, cap); } catch (e) { /* اختياري */ }
    return '';
  }
  async function systemFor(c, who) {
    const key = who;
    const hit = sysCache.get(key);
    if (hit && now() - hit.t < 120000) return hit.v;
    try { const sv = await kvGet(c.env, 'sys_' + key); if (sv) { const so = JSON.parse(sv); if (now() - so.t < 600000) { sysCache.set(key, so); return so.v; } } } catch (e) { /* تابع */ }
    let v;
    const date = 'التاريخ (UTC): ' + new Date().toISOString().slice(0, 16).replace('T', ' ') + '. ';
    if (who === 'deputy') {
      const [dep, m1, m2, hand, jr, kn, gp] = await Promise.all([fileTxt(c, 'ai/DEPUTY.md', 14000), fileTxt(c, 'ai/MANDATE.md', 6000), fileTxt(c, 'ai/MANDATE2.md', 10000), fileTxt(c, 'ai/deputy/HANDOFF.md', 10000), fileTxt(c, 'ai/deputy/JOURNAL.md', 5000, true), fileTxt(c, 'ai/ENGINE_KNOWLEDGE.md', 9000), fileTxt(c, 'ai/UNREAL_GAPS.md', 9000)]);
      v = date + (dep || 'أنت النائب: وكيل مستقل يعمل على مستودع ' + DEF_REPO + ' بالعربية وبإيجاز، ويتحقق من عمله، ولا يكشف أسرارًا.') + '\n\n--- MANDATE ---\n' + m1 + '\n' + m2 + '\n\n--- معرفة المحرك ---\n' + kn + '\n\n--- النواقص ---\n' + gp + '\n\n--- HANDOFF ---\n' + hand + '\n\n--- آخر السجل ---\n' + jr;
    } else {
      const rl = await loadRoles(c), info = rl.roles && rl.roles[who];
      const dep = await fileTxt(c, 'ai/DEPUTY.md', 6000);
      v = date + (rl.rules || '') + '\n\n' + (info ? info.system : 'أنت عضو في فريق Gemini.') + '\n\nأنت تحاور المستخدم مباشرة في لوحة الفريق. أجب بالعربية بإيجاز ودقة، وتحقق بأدواتك قبل الجزم.\n\n--- قواعد المستخدم ---\n' + dep;
    }
    sysCache.set(key, { t: now(), v });
    try { await kvSet(c.env, 'sys_' + key, JSON.stringify({ t: now(), v })); } catch (e) { /* تابع */ }
    return v;
  }

  // ---------- حلقة الوكيل ----------
  function trimContents(cs) {
    let size = JSON.stringify(cs).length;
    for (let i = 0; i < cs.length - 4 && size > 650000; i++) {
      for (const p of cs[i].parts || []) {
        if (p.functionResponse) { const s = JSON.stringify(p.functionResponse.response).length; if (s > 400) { p.functionResponse.response = { output: '[حُذف لتوفير السياق]' }; size -= s; } }
        if (p.inlineData) { size -= p.inlineData.data.length; delete p.inlineData; p.text = '[مرفق محذوف من السياق]'; }
      }
    }
    return cs;
  }
  const strip = content => ({ role: content.role, parts: content.parts.map(p => p.inlineData ? { text: '[مرفق ' + (p.note || p.inlineData.mimeType) + ' — لم يُحفظ بالسياق]' } : p) });

  async function agentLoop(c, o) {
    // o: {thread, who, system, full, emit, maxSteps, userContent?}
    const env = c.env, emit = o.emit || (() => { });
    let contents = await loadContents(env, o.thread, o.who);
    if (o.userContent) { await addMsg(env, o.thread, o.who, strip(o.userContent), o.ts); contents.push(o.userContent); }
    const decls = toolDecls(o.full);
    let steps = 0, ended = false;
    const lease = async () => { await q(env, 'UPDATE console_threads SET lease=?, status=\'run\' WHERE id=?', now() + 75000, o.thread).run(); };
    while (steps < (o.maxSteps || 18)) {
      const th = await getThread(env, o.thread);
      if (!th || th.status === 'stop') { emit({ t: 'info', who: o.who, d: 'أُوقفت المحادثة' }); return 'stopped'; }
      await lease();
      if (c.bud && c.bud.n + 4 > c.bud.max) break;
      let last = contents[contents.length - 1];
      let calls;
      if (last && last.role === 'model' && hasCalls(last)) {
        calls = last.parts.filter(p => p.functionCall); // استئناف: نُفّذ الاستدعاء ولم تُحفظ نتيجته
      } else if (last && last.role === 'model') { ended = true; break; }
      else {
        steps++;
        let res;
        try { res = await callGemini(c, { system: o.system, contents: trimContents(contents), tools: decls, fast: o.who !== 'deputy' }); }
        catch (e) {
          if (e && e.wait) { const after = Math.min(e.wait, 300); await q(env, 'UPDATE console_threads SET status=\'run\', lease=? WHERE id=?', now() + after * 1000, o.thread).run(); emit({ t: 'info', who: o.who, d: '⏳ ' + msgOf(e) + ' — سأكمل تلقائيًا بعد نحو ' + after + ' ثانية، لا تعد الإرسال.' }); return 'more'; } emit({ t: 'error', who: o.who, d: msgOf(e) }); await addMsg(env, o.thread, o.who, { role: 'model', parts: [{ text: '⚠ ' + msgOf(e) }], err: 1 }); ended = true; break; }
        const cnt = res.content;
        await addMsg(env, o.thread, o.who, cnt);
        contents.push(cnt);
        for (const p of cnt.parts) { if (p.text && !p.thought) emit({ t: 'text', who: o.who, d: p.text }); }
        calls = cnt.parts.filter(p => p.functionCall);
        if (!calls.length) { ended = true; break; }
      }
      if (c.bud && c.bud.n + calls.length * 3 + 1 > c.bud.max) break;
      const respParts = [], sink = [];
      for (const cp of calls) {
        const name = cp.functionCall.name, args = cp.functionCall.args || {};
        emit({ t: 'call', who: o.who, name, args: clip(JSON.stringify(args), 400) });
        let out, ok = true;
        try {
          if (!o.full && !TOOLS.find(t => t.name === name && t.ro)) throw new Error('هذه الأداة غير متاحة في وضع القراءة فقط');
          out = await runTool(c, name, args, sink);
        } catch (e) { ok = false; out = { error: msgOf(e) }; }
        let outStr = typeof out === 'string' ? out : JSON.stringify(out === undefined ? {} : out);
        if (outStr.length > 28000) outStr = JSON.stringify({ text: clip(outStr, 27000) });
        const resp = { functionResponse: { name, response: { output: outStr } } };
        respParts.push(resp);
        const sum = out && out.error ? 'خطأ: ' + out.error : clip(JSON.stringify(out), 260);
        emit({ t: 'result', who: o.who, name, ok: ok && !(out && out.error), d: sum, image: out && out.image ? { repo: out.repo, path: out.image, ref: out.ref } : undefined });
      }
      const respContent = { role: 'user', parts: respParts };
      await addMsg(env, o.thread, o.who, respContent);
      contents.push(respContent);
      if (sink.length) {
        const imgContent = { role: 'user', parts: sink.map(s => ({ inlineData: s.inlineData, note: s.note })).concat([{ text: 'اللقطات أعلاه من الأداة؛ افحصها بصريًا وصف ما تراه بدقة.' }]) };
        await addMsg(env, o.thread, o.who, strip(imgContent));
        contents.push({ role: 'user', parts: imgContent.parts.map(p => p.inlineData ? { inlineData: p.inlineData } : p) });
      }
    }
    if (!ended) {
      await q(env, 'UPDATE console_threads SET status=\'run\', lease=0, steps=steps+? WHERE id=?', steps, o.thread).run();
      emit({ t: 'info', who: o.who, d: 'بلغ الحدّ الأقصى للخطوات في هذه الجولة؛ سيكمل تلقائيًا في الخلفية.' });
      return 'more';
    }
    return 'done';
  }
  async function finishThread(env, id, anyMore) {
    if (anyMore) return;
    await q(env, 'UPDATE console_threads SET status=\'idle\', lease=0 WHERE id=? AND status<>\'stop\'', id).run();
    await q(env, 'UPDATE console_threads SET status=\'idle\' WHERE id=? AND status=\'stop\'', id).run();
  }

  // ---------- مرفقات المستخدم ----------
  const safeName = n => String(n || 'file').replace(/[^\w.\-؀-ۿ]+/g, '_').slice(-80) || 'file';
  async function buildUser(c, text, atts, saveNotes) {
    const parts = []; let total = 0;
    const notes = [];
    for (const a of (atts || []).slice(0, 8)) {
      try {
        if (!a || typeof a.data !== 'string' || !a.data) continue;
        const bytes = fromB64(a.data); total += bytes.length;
        if (total > 15000000) { notes.push('تجاوز حجم المرفقات 15MB: تُجاهل ' + a.name); continue; }
        const mime = String(a.mime || 'application/octet-stream'), name = safeName(a.name);
        let saved = '';
        if (c.tok) { try { const p = 'ai/inbox/' + now() + '-' + name; await putFile(c, DEF_REPO, p, a.data, 'inbox: ' + name); saved = p; } catch (e) { notes.push('تعذّر حفظ ' + name + ' في المستودع: ' + msgOf(e).slice(0, 100)); } }
        const isText = /^text\//.test(mime) || /(json|xml|yaml|javascript|x-sh|csv)/.test(mime) || /\.(md|gd|py|txt|json|yml|yaml|cfg|tscn|tres|shader|gdshader|log|js|html|css|ini|toml)$/i.test(name);
        if (isText && bytes.length <= 400000) { parts.push({ text: '[ملف مرفق: ' + name + (saved ? ' — حُفظ في ' + saved : '') + ']\n' + new TextDecoder('utf-8').decode(bytes) }); }
        else if (/^(image|audio|video)\//.test(mime) || mime === 'application/pdf') {
          if (bytes.length <= 14000000) { parts.push({ inlineData: { mimeType: mime, data: a.data }, note: name }); parts.push({ text: '[مرفق: ' + name + (saved ? ' — حُفظ في ' + saved : '') + ']' }); }
          else parts.push({ text: '[مرفق كبير: ' + name + (saved ? ' — حُفظ في ' + saved : '') + ']' });
        } else parts.push({ text: '[مرفق ثنائي: ' + name + ' (' + bytes.length + ' بايت)' + (saved ? ' — حُفظ في ' + saved : '') + ']' });
      } catch (e) { notes.push('مرفق تالف: ' + msgOf(e).slice(0, 80)); }
    }
    parts.push({ text: String(text || '').slice(0, 60000) || '(بلا نص)' });
    if (saveNotes) saveNotes.push(...notes);
    return { role: 'user', parts };
  }

  // ---------- تحويل السجل لعرض ----------
  function toUi(rows) {
    const items = [], seen = new Set();
    for (const r of rows) {
      let ct; try { ct = JSON.parse(r.content); } catch (e) { continue; }
      for (const p of (ct.parts || [])) {
        if (ct.role === 'user') {
          if (p.functionResponse) {
            const o = p.functionResponse.response && p.functionResponse.response.output;
            let img; try { const j = typeof o === 'string' ? JSON.parse(o) : o; if (j && j.image) img = { repo: j.repo, path: j.image, ref: j.ref }; } catch (e) { /* لا شيء */ }
            items.push({ k: 'res', who: r.who, name: p.functionResponse.name, d: clip(typeof o === 'string' ? o : JSON.stringify(o), 300), image: img, ts: r.ts });
          } else if (p.text && !/^اللقطات أعلاه/.test(p.text)) {
            const key = 'u|' + r.ts + '|' + p.text;
            if (seen.has(key)) continue; seen.add(key);
            items.push({ k: 'user', text: p.text, ts: r.ts });
          }
        } else if (p.functionCall) items.push({ k: 'call', who: r.who, name: p.functionCall.name, d: clip(JSON.stringify(p.functionCall.args || {}), 300), ts: r.ts });
        else if (p.text && !p.thought) items.push({ k: ct.err ? 'err' : 'ai', who: r.who, text: p.text, ts: r.ts });
      }
    }
    return items;
  }

  // ---------- SSE ----------
  function sse(ctx, fn) {
    const { readable, writable } = new TransformStream();
    const w = writable.getWriter();
    let closed = false;
    const emit = o => { if (closed) return; w.write(te.encode('data: ' + JSON.stringify(o) + '\n\n')).catch(() => { closed = true; }); };
    const p = (async () => {
      const iv = setInterval(() => emit({ t: 'ping' }), 8000);
      try { await fn(emit); } catch (e) { emit({ t: 'error', d: msgOf(e) }); }
      finally { clearInterval(iv); emit({ t: 'done' }); try { await w.close(); } catch (e) { /* مغلق */ } }
    })();
    if (ctx && ctx.waitUntil) ctx.waitUntil(p);
    return { res: new Response(readable, { headers: { 'content-type': 'text/event-stream; charset=utf-8', 'cache-control': 'no-store', 'x-accel-buffering': 'no' } }), p };
  }

  // ---------- المسارات ----------
  async function health(env, c) {
    const h = { console: true, db: false, gemini: geminiKeys(env).length, github: false, ghUser: '', repo: false, autopilot: env.CONSOLE_AUTOPILOT === '1', tokenSource: env.GITHUB_TOKEN || env.GH_TOKEN ? 'worker' : (c.tok ? 'browser' : 'none'), problems: [] };
    try { await ensure(env); await q(env, 'SELECT 1 AS x').first(); h.db = true; } catch (e) { h.problems.push('D1: ' + msgOf(e)); }
    if (!h.gemini) h.problems.push('لا يوجد سرّ Gemini في الـWorker (اسم يبدأ بـ GEMINI)');
    if (c.tok) {
      try {
        const r = await gh(c, 'GET', '/user', undefined, { timeout: 15000 });
        if (r.ok) { h.github = true; h.ghUser = (await r.json()).login; } else h.problems.push('توكن GitHub مرفوض (' + r.status + ')');
        if (h.github) { const r2 = await gh(c, 'GET', '/repos/' + DEF_REPO, undefined, { timeout: 15000 }); h.repo = r2.ok; if (!r2.ok) h.problems.push('لا وصول إلى ' + DEF_REPO + ' (' + r2.status + ')'); }
      } catch (e) { h.problems.push('GitHub: ' + msgOf(e)); }
    } else h.problems.push('لا يوجد توكن GitHub');
    return h;
  }

  async function handleApi(req, env, ctx, sub, url) {
    const c = mkctx(env, req);
    const m = req.method;
    if (sub === 'health') return jres(await health(env, c));
    await ensure(env);
    if (sub === 'gemini-check') return jres(await geminiCheck(c, { deep: url.searchParams.get('deep') === '1', reset: url.searchParams.get('reset') === '1' }));
    if (sub === 'threads' && m === 'GET') {
      const r = await q(env, 'SELECT id,title,agent,status,updated FROM console_threads ORDER BY updated DESC LIMIT 80').all();
      return jres({ threads: r.results || [] });
    }
    if (sub === 'thread') {
      if (m === 'GET') {
        const id = url.searchParams.get('id'); const th = await getThread(env, id);
        if (!th) return fail('محادثة غير موجودة', 404);
        const rows = (await q(env, 'SELECT who,content,ts FROM console_msgs WHERE thread=? ORDER BY id', id).all()).results || [];
        return jres({ thread: { id: th.id, title: th.title, agent: th.agent, roles: JSON.parse(th.roles || '[]'), full: !!th.fullp, status: th.status }, items: toUi(rows) });
      }
      if (m === 'POST') {
        const b = await req.json().catch(() => ({}));
        const th = await makeThread(env, { title: String(b.title || '').slice(0, 80), agent: b.agent === 'team' ? 'team' : 'deputy', roles: Array.isArray(b.roles) ? b.roles.slice(0, 12) : [], full: b.full === 0 ? 0 : 1 });
        return jres({ thread: th });
      }
      if (m === 'PATCH') {
        const b = await req.json().catch(() => ({}));
        if (!b.id) return fail('id مطلوب');
        if (typeof b.title === 'string') await q(env, 'UPDATE console_threads SET title=? WHERE id=?', b.title.slice(0, 80), b.id).run();
        if (b.full !== undefined) await q(env, 'UPDATE console_threads SET fullp=? WHERE id=?', b.full ? 1 : 0, b.id).run();
        if (Array.isArray(b.roles)) await q(env, 'UPDATE console_threads SET roles=? WHERE id=?', JSON.stringify(b.roles.slice(0, 12)), b.id).run();
        return jres({ ok: true });
      }
      if (m === 'DELETE') {
        const id = url.searchParams.get('id');
        await q(env, 'DELETE FROM console_msgs WHERE thread=?', id).run(); await q(env, 'DELETE FROM console_threads WHERE id=?', id).run();
        return jres({ ok: true });
      }
    }
    if (sub === 'stop' && m === 'POST') {
      const b = await req.json().catch(() => ({}));
      await q(env, 'UPDATE console_threads SET status=\'stop\', lease=0 WHERE id=?', b.id).run();
      return jres({ ok: true });
    }
    if (sub === 'roles') { const rl = await loadRoles(c); return jres({ roles: Object.keys(rl.roles || {}).map(k => ({ id: k, title: rl.roles[k].title })) }); }
    if (sub === 'status') {
      if (!c.tok) return jres({ runs: [], note: 'لا توكن' });
      const j = await ghJson(c, 'GET', `/repos/${DEF_REPO}/actions/runs?per_page=8`);
      return jres({ runs: (j.workflow_runs || []).map(r => ({ id: r.id, name: r.name, status: r.status, conclusion: r.conclusion, at: r.created_at, title: String(r.display_title || '').slice(0, 60) })) });
    }
    if (sub === 'raw' && m === 'GET') {
      const repo = url.searchParams.get('repo') || DEF_REPO, p = pathOf(url.searchParams.get('path')), ref = url.searchParams.get('ref') || '';
      if (!REPO_RE.test(repo)) return fail('مستودع غير صالح');
      const mime = IMG[extOf(p)]; if (!mime) return fail('امتداد غير مسموح', 415);
      const r = await gh(c, 'GET', `/repos/${repo}/contents/${encPath(p)}${ref ? '?ref=' + encodeURIComponent(ref) : ''}`, undefined, { accept: 'application/vnd.github.raw+json', timeout: 90000 });
      if (!r.ok) return fail('GitHub ' + r.status, r.status === 404 ? 404 : 502);
      return new Response(r.body, { headers: { 'content-type': mime, 'cache-control': 'private, max-age=300', 'x-content-type-options': 'nosniff' } });
    }
    if (sub === 'log' && m === 'POST') {
      const b = await req.json().catch(() => ({}));
      const k = 'errlog'; const old = (await kvGet(env, k)) || '';
      await kvSet(env, k, (old + new Date().toISOString().slice(0, 19) + ' ' + String(b.msg || '').slice(0, 300).replace(/\n/g, ' ') + '\n').slice(-8000));
      return jres({ ok: true });
    }
    if (sub === 'chat' && m === 'POST') return chat(req, env, ctx, c);
    return fail('مسار غير معروف', 404);
  }

  async function chat(req, env, ctx, c) {
    let b; try { b = await req.json(); } catch (e) { return fail('جسم الطلب غير صالح'); }
    const text = String(b.text || '').slice(0, 60000), atts = Array.isArray(b.attachments) ? b.attachments : [];
    if (!text.trim() && !atts.length) return fail('الرسالة فارغة');
    let th = b.thread ? await getThread(env, b.thread) : null;
    if (!th) th = await makeThread(env, { agent: b.agent === 'team' ? 'team' : 'deputy', roles: Array.isArray(b.roles) ? b.roles.slice(0, 12) : [], full: b.full === 0 ? 0 : 1, title: (text.trim().slice(0, 40) || 'محادثة') });
    if (th.status === 'run' && th.lease > now()) return fail('المحادثة تعمل الآن؛ انتظر أو أوقفها', 409);
    if (b.full !== undefined) { await q(env, 'UPDATE console_threads SET fullp=? WHERE id=?', b.full ? 1 : 0, th.id).run(); th.fullp = b.full ? 1 : 0; }
    if (th.agent === 'team' && Array.isArray(b.roles) && b.roles.length) { await q(env, 'UPDATE console_threads SET roles=? WHERE id=?', JSON.stringify(b.roles.slice(0, 12)), th.id).run(); th.roles = JSON.stringify(b.roles.slice(0, 12)); }
    const notes = [];
    const userContent = await buildUser(c, text, atts, notes);
    const ts = now();
    await q(env, 'UPDATE console_threads SET status=\'run\', lease=? WHERE id=?', now() + 75000, th.id).run();
    const { res } = sse(ctx, async emit => {
      emit({ t: 'thread', id: th.id, title: th.title });
      for (const n of notes) emit({ t: 'info', d: n });
      let more = false;
      try {
        const full = !!th.fullp;
        if (th.agent === 'team') {
          let roles = []; try { roles = JSON.parse(th.roles || '[]'); } catch (e) { roles = []; }
          if (!roles.length) { const rl = await loadRoles(c); roles = Object.keys(rl.roles || {}); }
          if (!roles.length) throw new Error('لا يوجد أعضاء فريق (ai/roles.json غير موجود في المستودع)');
          const rs = await pool(roles, 2, async role => {
            try { return await agentLoop(c, { thread: th.id, who: role, system: await systemFor(c, role), full, emit, maxSteps: 6, userContent, ts }); }
            catch (e) { emit({ t: 'error', who: role, d: msgOf(e) }); return 'done'; }
          });
          more = rs.includes('more');
        } else {
          const r = await agentLoop(c, { thread: th.id, who: 'deputy', system: await systemFor(c, 'deputy'), full, emit, maxSteps: 18, userContent, ts });
          more = r === 'more';
        }
      } finally { await finishThread(env, th.id, more); }
    });
    return res;
  }

  // ---------- العمل في الخلفية (cron كل دقيقة) ----------
  async function tick(env, ctx) {
    if (!env.DB || !env.CONSOLE_KEY) return;
    await ensure(env);
    const c = mkctx(env, null);
    if (!geminiKeys(env).length) return;
    const t0 = now();
    const rows = (await q(env, 'SELECT * FROM console_threads WHERE status=\'run\' AND lease<? ORDER BY updated LIMIT 2', t0).all()).results || [];
    for (const th of rows) {
      const claim = await q(env, 'UPDATE console_threads SET lease=? WHERE id=? AND lease<?', now() + 120000, th.id, t0).run();
      if (!(claim.meta && claim.meta.changes > 0)) continue;
      if (th.steps > 150) { await q(env, 'UPDATE console_threads SET status=\'idle\' WHERE id=?', th.id).run(); continue; }
      let more = false;
      try {
        const full = !!th.fullp;
        if (th.agent === 'team') {
          let roles = []; try { roles = JSON.parse(th.roles || '[]'); } catch (e) { roles = []; }
          c.bud.n = 0;
          const rs = await pool(roles, 2, async role => { try { return await agentLoop(c, { thread: th.id, who: role, system: await systemFor(c, role), full, maxSteps: 6 }); } catch (e) { return 'done'; } });
          more = rs.includes('more');
        } else { c.bud.n = 0; more = (await agentLoop(c, { thread: th.id, who: 'deputy', system: await systemFor(c, 'deputy'), full, maxSteps: 6 })) === 'more'; }
      } catch (e) { /* يُعاد لاحقًا */ }
      await finishThread(env, th.id, more);
    }
    if (env.CONSOLE_AUTOPILOT === '1' && c.tok && new Date().getUTCMinutes() % 5 === 0) await autopilot(env, c).catch(() => { });
  }
  async function autopilot(env, c) {
    const hourKey = 'ap_' + new Date().toISOString().slice(0, 13);
    const used = parseInt((await kvGet(env, hourKey)) || '0', 10);
    if (used >= 4) return;
    const j = await ghJson(c, 'GET', `/repos/${DEF_REPO}/actions/runs?per_page=15&status=failure`);
    const seen = new Set(((await kvGet(env, 'ap_seen')) || '').split(',').filter(Boolean));
    let n = 0;
    for (const r of (j.workflow_runs || [])) {
      if (seen.has(String(r.id)) || now() - Date.parse(r.created_at) > 7200000 || n >= 2 || used + n >= 4) continue;
      seen.add(String(r.id)); n++;
      let th = await getThread(env, 'auto');
      if (!th) th = await makeThread(env, { id: 'auto', title: 'المراقب التلقائي', agent: 'deputy', full: 1 });
      if (th.status === 'run' && th.lease > now()) break;
      const uc = { role: 'user', parts: [{ text: `[تنبيه آلي] فشل التشغيل #${r.id} لسير العمل «${r.name}» (${String(r.display_title || '').slice(0, 80)}). شخّص السبب من السجل؛ إن كان الإصلاح واضحًا وآمنًا وصغيرًا فأصلحه وتحقق، وإلا أبلغ بالتفصيل. لا تكرر التشغيل أكثر من مرة واحدة.` }] };
      await addMsg(env, th.id, 'deputy', uc);
      await q(env, 'UPDATE console_threads SET status=\'run\', lease=0 WHERE id=?', th.id).run();
    }
    await kvSet(env, 'ap_seen', [...seen].slice(-60).join(','));
    await kvSet(env, hourKey, String(used + n));
  }

  // ---------- المدخل ----------
  const SETUP = `<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>إعداد اللوحة</title><body style="font:16px system-ui;padding:20px;max-width:640px;margin:auto;line-height:1.9;background:#0e1218;color:#e8edf3"><h2>اللوحة تحتاج سرًّا واحدًا</h2><p>أضف في Cloudflare → الـWorker → Settings → Variables and Secrets سرًّا (Secret) اسمه <b>CONSOLE_KEY</b> وقيمته كلمة دخول تختارها، ثم أعد النشر.</p><p>الأسرار الأخرى: <b>GEMINI_API_KEY</b> (وأي سرّ يبدأ بـ GEMINI)، واختياريًا <b>GITHUB_TOKEN</b> لتعمل الأتمتة في الخلفية.</p></body></html>`;
  async function route(req, env, path, ctx) {
    try {
      if (req.method === 'OPTIONS') return new Response(null, { status: 204 });
      if (path === '/console' || path === '/console/') {
        if (!env.CONSOLE_KEY) return new Response(SETUP, { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' } });
        return new Response(CONSOLE_PAGE, { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff', 'referrer-policy': 'no-referrer' } });
      }
      if (!path.startsWith('/console/api/')) return new Response('not found', { status: 404 });
      const st = await authState(req, env);
      if (st === 'nokey') return fail('CONSOLE_KEY غير مضبوط في أسرار الـWorker', 503);
      if (st === 'limited') return fail('محاولات كثيرة، انتظر عشر دقائق', 429);
      if (st !== 'ok') return fail('كلمة الدخول غير صحيحة', 401);
      return await handleApi(req, env, ctx, path.slice('/console/api/'.length), new URL(req.url));
    } catch (e) {
      const id = rid();
      try { console.error('console', id, e && e.stack || e); } catch (x) { /* لا شيء */ }
      return jres({ error: msgOf(e), id }, 500);
    }
  }
  route.tick = tick;
  route._t = { callGemini, runTool, agentLoop, toUi, rankModels, apiAllowed, ensure, systemFor, buildUser, geminiKeys };
  return route;
})();
if (typeof module !== 'undefined' && module.exports) module.exports = { consoleRoute };
