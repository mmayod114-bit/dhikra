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
        env.DB.prepare('CREATE TABLE IF NOT EXISTS console_kv (k TEXT PRIMARY KEY, v TEXT)'),
        env.DB.prepare('CREATE TABLE IF NOT EXISTS console_mem (id TEXT PRIMARY KEY, cat TEXT, text TEXT, pin INTEGER DEFAULT 0, ts INTEGER, uses INTEGER DEFAULT 1)'),
        env.DB.prepare('CREATE TABLE IF NOT EXISTS console_skills (id TEXT PRIMARY KEY, name TEXT, descr TEXT, body TEXT, on1 INTEGER DEFAULT 1, ts INTEGER)'),
        env.DB.prepare('CREATE TABLE IF NOT EXISTS console_conn (id TEXT PRIMARY KEY, name TEXT, base TEXT, hdr TEXT, scheme TEXT, secret TEXT, mode TEXT, descr TEXT, on1 INTEGER DEFAULT 1, ts INTEGER)')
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
  async function loadContents(env, thread, who, lim) {
    const r = lim ? await q(env, 'SELECT content FROM (SELECT id,content FROM console_msgs WHERE thread=? AND who=? ORDER BY id DESC LIMIT ?) ORDER BY id', thread, who, lim).all() : await q(env, 'SELECT content FROM console_msgs WHERE thread=? AND who=? ORDER BY id', thread, who).all();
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
  const splitModels = names => ({ list: rankModels(names), extra: names.filter(n => /^gemma-\d/.test(n) && !/(-1b|-e\d|-2b)/.test(n)).sort().reverse().slice(0, 2) });
  async function modelList(c, keys, health) {
    const mem = modelCache.get('list'); if (mem && now() - mem.t < 6 * 3600000) return mem;
    let stale = null;
    try { const v = await kvGet(c.env, 'gem_models'); if (v) { const o = JSON.parse(v); if (o.list && o.list.length) { stale = o; if (now() - o.t < 6 * 3600000) { modelCache.set('list', o); return o; } } } } catch (e) { /* تابع */ }
    let got = null;
    for (const key of keys.slice(0, 4)) {
      if (health && health['K' + fnv(key)] > now()) continue;
      try {
        const r = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=200', { headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(20000) });
        if (r.ok) { const j = await r.json(); const sp = splitModels((j.models || []).filter(m => (m.supportedGenerationMethods || []).includes('generateContent')).map(m => String(m.name).split('/').pop())); if (sp.list.length) { got = sp; break; } }
        else { const tx = await r.text(); if (health && (r.status === 400 || r.status === 401 || r.status === 403) && BAD_KEY.test(tx)) { health['K' + fnv(key)] = now() + 6 * 3600000; await saveHealth(c.env, health); } }
      } catch (e) { if (e && e.wait) throw e; }
    }
    if (got) { const o = { t: now(), list: got.list, extra: got.extra }; modelCache.set('list', o); try { await kvSet(c.env, 'gem_models', JSON.stringify(o)); } catch (e) { /* تابع */ } return o; }
    const fb = { t: now() - 5.5 * 3600000, list: stale ? stale.list : STALE_MODELS, extra: stale ? (stale.extra || []) : [] };
    modelCache.set('list', fb); return fb;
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
    const ml = await modelList(c, ks, health);
    let list = ml.list.slice(0, 10);
    if (o.fast) list = list.slice().sort((a, b) => (/flash/.test(b) ? 1 : 0) - (/flash/.test(a) ? 1 : 0));
    const t0 = now(), slack = o.force ? 120000 : 0, cool = k => health[k] > t0 + slack;   // رسالة المستخدم تتجاوز الراحات القصيرة (<دقيقتين)
    const rot = keyRot++ % ks.length;
    const build = (cs, withTools, sysInTurn) => {
      const b = { contents: cs, generationConfig: { maxOutputTokens: o.maxTokens || 32000, temperature: 0.4 } };
      if (!sysInTurn) b.systemInstruction = { parts: [{ text: o.system }] };
      if (withTools && o.tools && o.tools.length) { b.tools = [{ functionDeclarations: o.tools }]; b.toolConfig = { functionCallingConfig: { mode: 'AUTO' } }; }
      return b;
    };
    const clean = sanitize(o.contents.map(c0 => ({ role: c0.role, parts: c0.parts.map(p => { const r = Object.assign({}, p); delete r.note; return r; }) })));
    if (!clean.length) throw new Error('سياق المحادثة فارغ بعد التنظيف');
    const errs = []; let tries = 0, transient = false; const MAX = 12;
    const send = async (m, k, body) => {
      const r = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models/' + m + ':generateContent', { method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': k }, body: JSON.stringify(body), signal: AbortSignal.timeout(150000) });
      return { r, t: await r.text() };
    };
    const okOut = (m, id, t) => {
      let j; try { j = JSON.parse(t); } catch (e) { errs.push(m + ': رد غير مفهوم'); return null; }
      const cand = j.candidates && j.candidates[0];
      if (cand && cand.content && cand.content.parts && cand.content.parts.length) return { content: { role: 'model', parts: cand.content.parts }, finish: cand.finishReason || '' };
      errs.push(m + ': رد فارغ (' + ((cand && cand.finishReason) || (j.promptFeedback && j.promptFeedback.blockReason) || '?') + ')');
      health[id] = now() + 15000; dirty = true; return null;
    };
    const done = async out => { if (dirty) await saveHealth(env, health); return out; };
    outer:
    for (let mi = 0; mi < list.length; mi++) {
      const m = list[mi]; if (cool('M|' + m)) continue;
      let kt = 0;
      for (let i = 0; i < ks.length && kt < 3; i++) {
        const k = ks[(rot + mi + i) % ks.length], id = fnv(k) + '|' + m, kid = 'K' + fnv(k);
        if (cool(id) || cool(kid)) continue;
        if (tries >= MAX) break outer;
        tries++; kt++;
        let res;
        try { res = await send(m, k, build(clean, true)); }
        catch (e) {
          if (e && e.wait) { if (errs.length) break outer; await done(); throw e; }
          errs.push(m + ': ' + (e && e.name === 'TimeoutError' ? 'انتهت المهلة' : msgOf(e).slice(0, 60))); health['M|' + m] = now() + 20000; dirty = true; transient = true; break;
        }
        let { r, t } = res;
        if (r.status === 400 && BAD_KEY.test(t)) { health[kid] = now() + 6 * 3600000; dirty = true; errs.push(m + ': مفتاح غير صالح (' + (keyName(env, k) || '?') + ')'); continue; }
        if (r.status === 400) {
          const m400 = gmsg(t).slice(0, 140);
          try { const r2 = await send(m, k, build(textOnly(clean), false)); r = r2.r; t = r2.t; if (r.ok) errs.push('(400 بالأدوات → نجح نصيًا: ' + m400 + ')'); else errs.push(m + ': 400 ' + m400); }
          catch (e) { if (e && e.wait) { await done(); throw e; } }
        }
        if (r.ok) { const out = okOut(m, id, t); if (out) return await done(out); break; }
        const n = now();
        errs.push(m + ': ' + r.status);
        if (r.status === 404) { health['M|' + m] = n + (/no longer available|deprecated/i.test(t) ? 7 * 86400000 : 86400000); dirty = true; break; }
        if (r.status === 429) { const mm = /retry(?:Delay)?"?[^0-9]{0,12}(\d+(?:\.\d+)?)s/i.exec(t); health[id] = n + (/PerDay|per day/i.test(t) ? 3600000 : Math.min(Math.max(((mm && parseFloat(mm[1])) || 60) * 1000, 20000), 600000)); transient = true; dirty = true; continue; }
        if (r.status === 401 || r.status === 403) { health[kid] = n + (BAD_KEY.test(t) ? 6 * 3600000 : 3600000); dirty = true; continue; }
        if (r.status >= 500) { health['M|' + m] = n + 15000; transient = true; dirty = true; break; }   // الازدحام على مستوى النموذج: انتقل لنموذج آخر فورًا
        health[id] = n + 30000; dirty = true; break;
      }
    }
    // ملاذ أخير: نموذج Gemma نصي (بلا أدوات) كي لا تنقطع المحادثة نهائيًا
    if ((transient || !errs.length) && (ml.extra || []).length && !o.noFallback) {
      const sys = o.system.length > 9000 ? o.system.slice(0, 9000) : o.system;
      const tc = textOnly(clean); if (tc.length) {
        tc[0] = { role: 'user', parts: [{ text: '[تعليمات النظام]\n' + sys + '\n\n[المحادثة]\n' + tc[0].parts.map(p => p.text).join('\n') }].concat(tc[0].parts.slice(1)) };
        for (const m of ml.extra) {
          if (cool('M|' + m)) continue;
          const k = ks[(rot + tries) % ks.length]; tries++;
          try { const { r, t } = await send(m, k, build(tc, false, true)); if (r.ok) { const out = okOut(m, fnv(k) + '|' + m, t); if (out) { out.degraded = m; return await done(out); } } else { errs.push(m + ': ' + r.status); if (r.status === 404 || r.status >= 500) { health['M|' + m] = now() + 60000; dirty = true; } } }
          catch (e) { if (e && e.wait) break; errs.push(m + ': ' + msgOf(e).slice(0, 40)); }
        }
      }
    }
    if (dirty) await saveHealth(env, health);
    if (transient) {
      const n = now(), ids = Object.keys(health).filter(k => health[k] > n && (k.indexOf('|') > 0));
      const soon = Math.min.apply(null, ids.map(k => health[k]));
      throw new Wait('Gemini مشغول أو وصل حدّ الحصة (' + errs.slice(0, 5).join(' | ') + ')', isFinite(soon) ? Math.min(Math.max(10, Math.ceil((soon - n) / 1000)), 90) : 30);
    }
    throw new Error('فشلت محاولات Gemini — ' + errs.slice(0, 6).join(' | '));
  }

  // فحص حيّ لكل النماذج: أيها يعمل الآن؟ ويحدّث ذاكرة الصحة بالنتيجة
  async function geminiScan(c) {
    const env = c.env, ks = geminiKeys(env); if (!ks.length) throw new Error('لا يوجد مفتاح Gemini');
    const health = await loadHealth(env), ml = await modelList(c, ks, health), names = ml.list.slice(0, 10).concat(ml.extra || []).slice(0, 12);
    const good = ks.filter(k => !(health['K' + fnv(k)] > now()));
    if (!good.length) throw new Error('كل المفاتيح غير صالحة — راجع تبويب المفاتيح');
    const rows = await pool(names, 12, async (m, idx) => {
      const k = good[(names.indexOf(m)) % good.length], t0 = now(), row = { model: m, status: 0, ms: 0, ok: false, note: '' };
      try {
        const r = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models/' + m + ':generateContent', { method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': k }, body: JSON.stringify({ contents: [{ role: 'user', parts: [{ text: 'قل: تمام' }] }], generationConfig: { maxOutputTokens: 24 } }), signal: AbortSignal.timeout(20000) });
        row.status = r.status; row.ms = now() - t0; row.ok = r.ok;
        if (r.ok) { delete health['M|' + m]; delete health[fnv(k) + '|' + m]; }
        else { const tx = await r.text(); row.note = r.status === 429 ? 'حصة' : r.status === 503 ? 'مزدحم' : r.status === 404 ? 'غير متاح' : gmsg(tx).slice(0, 50); if (r.status === 404) health['M|' + m] = now() + 86400000; else if (r.status >= 500) health['M|' + m] = now() + 30000; else if (r.status === 429) health[fnv(k) + '|' + m] = now() + 90000; }
      } catch (e) { row.note = e && e.wait ? 'تجاوز الميزانية' : 'انتهت المهلة'; }
      return row;
    });
    await saveHealth(env, health);
    return { rows, working: rows.filter(r => r.ok).length };
  }

  // ---------- الورشة ----------
  const WS_ROOTS = /^(mirage|ci_out|samples|ai|tools|demo|nature|house)(\/|$)/;
  const WF_RE = /^[A-Za-z0-9_-]+\.ya?ml$/;
  const wsCache = new Map();
  const wsMemo = async (k, ttl, fn) => { const h = wsCache.get(k); if (h && now() - h.t < ttl) return h.v; const v = await fn(); wsCache.set(k, { t: now(), v }); if (wsCache.size > 60) wsCache.delete(wsCache.keys().next().value); return v; };
  const SHAR_BAN = /(?<![ء-ي])(الله|حفظ|استودع|بارك|مبرك|مبارك|بركة|عسى|إن شاء|ان شاء|السلام|دهر|سبحان|الحمد|بسم|دعاء|والله|لعن|الروح|أرواح|جنة|جحيم|سحر|مقدس|خلود|يا رب|ربي|حياك|رعاك|وفقك)/;
  const MALE_VOICES = ['Charon', 'Orus', 'Fenrir', 'Alnilam', 'Enceladus', 'Iapetus', 'Algieba', 'Rasalgethi', 'Umbriel', 'Puck', 'Algenib', 'Achird', 'Schedar', 'Sadaltager'];
  // قراءة مدخلات workflow_dispatch من نص YAML بلا مكتبة
  function parseDispatchInputs(txt) {
    const L = String(txt).replace(/\r/g, '').split('\n'), ind = s => s.length - s.trimStart().length;
    let i = L.findIndex(s => /^\s*workflow_dispatch\s*:/.test(s)); if (i < 0) return { dispatch: /workflow_dispatch/.test(txt), inputs: [] };
    const base = ind(L[i]); i++;
    while (i < L.length && (!L[i].trim() || L[i].trim()[0] === '#')) i++;
    if (i >= L.length || ind(L[i]) <= base || !/^\s*inputs\s*:/.test(L[i])) return { dispatch: true, inputs: [] };
    const ib = ind(L[i]); i++; const out = []; let cur = null, ei = -1;
    for (; i < L.length; i++) {
      const s = L[i]; if (!s.trim() || s.trim()[0] === '#') continue;
      const d = ind(s); if (d <= ib) break;
      const t = s.trim();
      if (ei < 0 || d <= ei) { const mm = /^([A-Za-z0-9_-]+)\s*:\s*$/.exec(t); if (mm) { ei = d; cur = { name: mm[1], type: 'string', description: '', required: false, default: '', options: [] }; out.push(cur); continue; } }
      if (!cur) continue;
      const kv = /^([a-z]+)\s*:\s*(.*)$/.exec(t);
      if (kv) {
        const k = kv[1]; let v = kv[2].replace(/\s+#.*$/, '').trim().replace(/^["']|["']$/g, '');
        if (k === 'options') { if (v[0] === '[') cur.options = v.replace(/^\[|\]$/g, '').split(',').map(x => x.trim().replace(/^["']|["']$/g, '')).filter(Boolean); else cur._opt = true; }
        else if (k === 'required') cur.required = v === 'true'; else if (k === 'description' || k === 'type' || k === 'default') cur[k] = v;
      } else if (t[0] === '-' && cur._opt) cur.options.push(t.slice(1).trim().replace(/^["']|["']$/g, ''));
    }
    out.forEach(o => { delete o._opt; }); return { dispatch: true, inputs: out };
  }
  async function workshop(c, sub, m, url, req) {
    const repo = url.searchParams.get('repo') || DEF_REPO; if (!REPO_RE.test(repo)) return fail('مستودع غير صالح');
    if (!c.tok) return fail('لا توكن GitHub — أضف GITHUB_TOKEN للـWorker', 400);
    if (sub === 'ws-feed') {
      return jres(await wsMemo('feed|' + repo, 6000, async () => {
        const [runs, commits] = await Promise.all([ghJson(c, 'GET', `/repos/${repo}/actions/runs?per_page=14`), ghJson(c, 'GET', `/repos/${repo}/commits?per_page=10`)]);
        const rs = (runs.workflow_runs || []).map(r => ({ id: r.id, name: r.name, file: String(r.path || '').split('/').pop(), status: r.status, conclusion: r.conclusion, at: r.run_started_at || r.created_at, upd: r.updated_at, title: String(r.display_title || '').slice(0, 90), actor: r.actor && r.actor.login }));
        const live = rs.filter(r => r.status === 'in_progress' || r.status === 'queued').slice(0, 2);
        await pool(live, 2, async r => { try { const jb = (await ghJson(c, 'GET', `/repos/${repo}/actions/runs/${r.id}/jobs?per_page=20`)).jobs || []; r.jobs = jb.map(j => ({ name: j.name, status: j.status, conclusion: j.conclusion, steps: (j.steps || []).map(s => ({ n: s.name, s: s.status, c: s.conclusion })) })); } catch (e) { r.jobs = []; } });
        const cs = (Array.isArray(commits) ? commits : []).map(x => ({ sha: String(x.sha).slice(0, 7), full: x.sha, msg: String((x.commit && x.commit.message) || '').split('\n')[0].slice(0, 110), at: x.commit && x.commit.author && x.commit.author.date, who: (x.commit && x.commit.author && x.commit.author.name) || '' }));
        return { runs: rs, commits: cs, t: now() };
      }));
    }
    if (sub === 'ws-ls') {
      const p = pathOf(url.searchParams.get('path') || 'mirage'); if (!WS_ROOTS.test(p + '/')) return fail('مسار خارج النطاق المسموح');
      const j = await wsMemo('ls|' + repo + '|' + p, 20000, () => ghJson(c, 'GET', `/repos/${repo}/contents/${encPath(p)}`));
      if (!Array.isArray(j)) return fail('ليس مجلدًا', 400);
      const items = j.slice(0, 400).map(x => ({ name: x.name, path: x.path || (p + '/' + x.name), type: x.type, size: x.size || 0, ext: extOf(x.name) }));
      return jres({ path: p, items });
    }
    if (sub === 'ws-shots') {
      return jres(await wsMemo('shots|' + repo, 15000, async () => {
        const j = await ghJson(c, 'GET', `/repos/${repo}/contents/ci_out`, undefined, [404]);
        const files = (Array.isArray(j) ? j : []).filter(x => x.type === 'file' && /\.(png|jpe?g|webp)$/i.test(x.name)).map(x => ({ name: x.name, path: x.path || ('ci_out/' + x.name), size: x.size, sha: String(x.sha || '').slice(0, 8) }));
        let captions = ''; try { const t = await readText(c, repo, 'ci_out/shots_list.txt'); if (t && t.text) captions = t.text.slice(0, 4000); } catch (e) { /* بلا عناوين */ }
        let logTail = ''; try { const t = await readText(c, repo, 'ci_out/render_tail.log'); if (t && t.text) logTail = t.text.slice(-1800); } catch (e) { /* تابع */ }
        return { files, captions, logTail };
      }));
    }
    if (sub === 'ws-history') {
      const p = pathOf(url.searchParams.get('path')); const j = await ghJson(c, 'GET', `/repos/${repo}/commits?path=${encodeURIComponent(p)}&per_page=8`);
      return jres({ path: p, commits: (Array.isArray(j) ? j : []).map(x => ({ sha: x.sha, short: String(x.sha).slice(0, 7), msg: String((x.commit && x.commit.message) || '').split('\n')[0].slice(0, 90), at: x.commit && x.commit.author && x.commit.author.date })) });
    }
    if (sub === 'ws-labindex') {
      const t = await readText(c, repo, 'mirage/audio_lab/index.json'); let items = [];
      if (t && t.text) { try { const a = JSON.parse(t.text); if (Array.isArray(a)) items = a.slice(-60).map(x => ({ file: String(x.file || '').replace(/[^A-Za-z0-9_.-]/g, ''), voice: String(x.voice || ''), style: String(x.style || '').slice(0, 120), text: String(x.text || '').slice(0, 400), at: +x.at || 0 })).filter(x => x.file); } catch (e) { /* فهرس تالف */ } }
      return jres({ items });
    }
    if (sub === 'ws-ph') {
      return jres(await wsMemo('ph|' + repo, 300000, async () => {
        const items = [];
        for (let pg = 1; pg <= 1; pg++) {
          const rel = await ghJson(c, 'GET', `/repos/${repo}/releases/tags/assetsph`, undefined, [404]);
          if (!rel || !Array.isArray(rel.assets)) break;
          for (const x of rel.assets) if (/^[A-Za-z0-9_.-]+\.zip$/.test(x.name)) items.push({ id: x.name.replace(/\.zip$/, ''), size: x.size });
          break;   // الإصدار يرجع حتى 1000 أصل في مصفوفة واحدة
        }
        items.sort((a, b) => a.id < b.id ? -1 : 1); return { items };
      }));
    }
    if (sub === 'ws-workflows') {
      return jres(await wsMemo('wfs|' + repo, 60000, async () => {
        const j = await ghJson(c, 'GET', `/repos/${repo}/actions/workflows?per_page=100`);
        return { workflows: (j.workflows || []).map(w => ({ file: w.path.split('/').pop(), name: w.name, state: w.state })).sort((a, b) => a.file < b.file ? -1 : 1) };
      }));
    }
    if (sub === 'ws-wfinputs') {
      const f = url.searchParams.get('file') || ''; if (!WF_RE.test(f)) return fail('اسم سير عمل غير صالح');
      const t = await wsMemo('wfi|' + repo + '|' + f, 60000, () => readText(c, repo, '.github/workflows/' + f));
      if (!t || !t.text) return fail('تعذّرت قراءة السير', 404);
      return jres(Object.assign({ file: f }, parseDispatchInputs(t.text)));
    }
    if (sub === 'ws-dispatch' && m === 'POST') {
      const b = await req.json().catch(() => ({})), f = String(b.workflow || ''); if (!WF_RE.test(f)) return fail('اسم سير عمل غير صالح');
      const inputs = {}; for (const k of Object.keys(b.inputs || {}).slice(0, 25)) { if (!/^[A-Za-z0-9_-]+$/.test(k)) continue; const v = String(b.inputs[k]); if (v !== '') inputs[k] = v.slice(0, 2000); }
      if (f === 'voice_lab.yml') {
        if (!inputs.text) return fail('اكتب النص أولًا'); if (MALE_VOICES.indexOf(inputs.voice || 'Charon') < 0) return fail('الأصوات الذكورية فقط');
        const mt = SHAR_BAN.exec(inputs.text.replace(/[\u064B-\u0652\u0670]/g, '')); if (mt) return fail('القاعدة الشرعية: لفظة «' + mt[1] + '» ممنوعة على لسان آلة/نظام');
      }
      const r = await gh(c, 'POST', `/repos/${repo}/actions/workflows/${f}/dispatches`, { ref: 'main', inputs });
      if (r.status !== 204) return fail('GitHub ' + r.status + ' — ' + (await r.text()).slice(0, 250), 502);
      wsCache.delete('feed|' + repo); return jres({ ok: true });
    }
    if (sub === 'ws-cancel' && m === 'POST') {
      const b = await req.json().catch(() => ({})), id = parseInt(b.run, 10); if (!id) return fail('run مطلوب');
      const r = await gh(c, 'POST', `/repos/${repo}/actions/runs/${id}/cancel`); wsCache.delete('feed|' + repo); return jres({ ok: r.status === 202, status: r.status });
    }
    if (sub === 'ws-runlog') {
      const id = parseInt(url.searchParams.get('run'), 10); if (!id) return fail('run مطلوب');
      const o = await runTool(c, 'gh_run_logs', { run_id: id, tail: 5000, repo }); return jres({ text: o.text || '' });
    }
    return fail('مسار الورشة مجهول', 404);
  }

  // ---------- الجلسة الحيّة: المحرك وبلندر من الداخل (شاشة تُبثّ + أوامر يقودها النائب) ----------
  const LIVE_AUD = 'zaytouna-console', LIVE_WF = 'live_session.yml', OIDC_ISS = 'https://token.actions.githubusercontent.com';
  const lvGet = async (env, k) => { const v = await kvGet(env, k); try { return v ? JSON.parse(v) : null; } catch (e) { return null; } };
  const lvSet = (env, k, o) => kvSet(env, k, JSON.stringify(o));
  const unb64u = s => { s = String(s).replace(/-/g, '+').replace(/_/g, '/'); return fromB64(s + '==='.slice((s.length + 3) % 4)); };
  // يتحقق من هوية تشغيل GitHub Actions عبر OIDC (توقيع RS256 + المستودع + الفرع + السير) — بلا أسرار مشتركة
  async function verifyOidc(env, jwt, repo) {
    const p = String(jwt || '').split('.'); if (p.length !== 3) throw new Error('رمز الهوية غير صالح');
    let hd, cl; try { hd = JSON.parse(b64u8(p[0].replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((p[0].length + 3) % 4))); cl = JSON.parse(b64u8(p[1].replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((p[1].length + 3) % 4))); } catch (e) { throw new Error('رمز الهوية تالف'); }
    if (hd.alg !== 'RS256' || !hd.kid) throw new Error('خوارزمية غير مدعومة');
    const findKey = async force => {
      let o = force ? null : await lvGet(env, 'live_jwks');
      if (!o || now() - o.t > 6 * 3600000) { const r = await fetch(env.LIVE_JWKS_URL || (OIDC_ISS + '/.well-known/jwks'), { signal: AbortSignal.timeout(15000) }); if (!r.ok) throw new Error('تعذّر جلب مفاتيح GitHub ' + r.status); o = { t: now(), keys: (await r.json()).keys || [] }; await lvSet(env, 'live_jwks', o); }
      return o.keys.find(k => k.kid === hd.kid);
    };
    let jwk = await findKey(false); if (!jwk) jwk = await findKey(true); if (!jwk) throw new Error('مفتاح التوقيع غير معروف');
    const key = await crypto.subtle.importKey('jwk', { kty: jwk.kty, n: jwk.n, e: jwk.e, alg: 'RS256', ext: true }, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
    if (!(await crypto.subtle.verify('RSASSA-PKCS1-v1_5', key, unb64u(p[2]), te.encode(p[0] + '.' + p[1])))) throw new Error('توقيع الهوية خاطئ');
    const t = Math.floor(now() / 1000);
    if (cl.iss !== OIDC_ISS) throw new Error('جهة الإصدار خاطئة');
    if (cl.aud !== LIVE_AUD) throw new Error('الجمهور خاطئ');
    if (!cl.exp || cl.exp < t - 30) throw new Error('انتهت صلاحية الرمز');
    if (cl.nbf && cl.nbf > t + 60) throw new Error('الرمز لم يبدأ بعد');
    if (cl.repository !== repo) throw new Error('مستودع غير مطابق');
    if (cl.ref !== 'refs/heads/main') throw new Error('فرع غير مسموح');
    if (!String(cl.job_workflow_ref || '').startsWith(repo + '/.github/workflows/' + LIVE_WF + '@')) throw new Error('سير عمل غير مسموح');
    return cl;
  }
  const LIVE_KINDS = ['shot', 'sh', 'xdo', 'write', 'gd', 'blender', 'push', 'app', 'read', 'batch'];
  const PROTECTED = /^(\.git\/|\.github\/workflows\/live_session\.yml$|mirage\/assets\/|mirage\/\.godot\/|tools\/live\/)/;
  function cleanCmd(kind, a) {
    a = a || {}; const o = {};
    if (LIVE_KINDS.indexOf(kind) < 0) throw new Error('نوع أمر غير معروف: ' + kind + ' (المتاح: ' + LIVE_KINDS.join(', ') + ')');
    const str = (v, n) => String(v === undefined || v === null ? '' : v).slice(0, n);
    if (kind === 'shot') { o.width = Math.min(Math.max(parseInt(a.width, 10) || 1000, 400), 1600); }
    if (kind === 'sh') { o.cmd = str(a.cmd, 4000); if (!o.cmd.trim()) throw new Error('cmd مطلوب'); o.timeout = Math.min(Math.max(parseInt(a.timeout, 10) || 60, 3), 170); }
    if (kind === 'xdo') { o.args = str(a.args, 400); if (!o.args.trim()) throw new Error('args مطلوب (مثل: key ctrl+s)'); }
    if (kind === 'write') {
      o.path = pathOf(a.path); if (PROTECTED.test(o.path)) throw new Error('مسار محمي: ' + o.path);
      o.content = str(a.content, 300000); if (a.content === undefined) throw new Error('content مطلوب');
    }
    if (kind === 'read') { o.path = pathOf(a.path); }
    if (kind === 'gd' || kind === 'blender') { o.code = str(a.code, 60000); if (!o.code.trim()) throw new Error('code مطلوب'); }
    if (kind === 'push') {
      o.message = str(a.message || 'تعديلات الجلسة الحيّة', 200); o.paths = (Array.isArray(a.paths) ? a.paths : []).slice(0, 60).map(x => pathOf(x));
      if (!o.paths.length) throw new Error('paths مطلوبة'); for (const x of o.paths) if (PROTECTED.test(x)) throw new Error('مسار محمي: ' + x);
    }
    if (kind === 'batch') {
      const st = Array.isArray(a.steps) ? a.steps.slice(0, 12) : []; if (!st.length) throw new Error('steps مطلوبة');
      o.steps = st.map(x => { const k = String((x && x.kind) || ''); if (k === 'batch') throw new Error('لا دفعات متداخلة'); return Object.assign({ kind: k }, { args: cleanCmd(k, x) }); });
    }
    if (kind !== 'shot' && kind !== 'batch' && a.shot) o.shot = true;
    if (kind === 'batch' && a.shot) o.shot = true;
    if (kind === 'app') { o.name = /^(redot|blender)$/.test(a.name) ? a.name : 'redot'; o.action = /^(focus|restart|open)$/.test(a.action) ? a.action : 'focus'; o.file = a.file ? pathOf(a.file) : ''; }
    return o;
  }
  const liveAlive = s => !!(s && s.tok && now() - (s.seen || 0) < 45000 && !s.ended);
  async function liveEnqueue(env, kind, args) {
    const s = await lvGet(env, 'live_sess'); if (!liveAlive(s)) throw new Error('لا توجد جلسة حيّة تعمل. ابدأها من «الورشة ← 🖥 الداخل» أو بأداة live_start.');
    const cmd = { id: rid(), kind, args: cleanCmd(kind, args), t: now() };
    const qq = (await lvGet(env, 'live_q')) || []; qq.push(cmd); await lvSet(env, 'live_q', qq.slice(-20)); return cmd.id;
  }
  async function liveWait(c, id, ms) {
    const end = now() + ms; let it = 0;
    for (;;) {
      const r = await lvGet(c.env, 'live_r:' + id); if (r) return r;
      if (now() >= end) return null;
      if (c.bud && c.bud.n + 3 > c.bud.max) return null;
      if ((it = (it || 0) + 1) % 4 === 0) spend(c, 1); await new Promise(res => setTimeout(res, 300));
    }
  }
  async function liveDo(c, kind, args, waitMs) {
    const id = await liveEnqueue(c.env, kind, args);
    const r = await liveWait(c, id, waitMs === undefined ? 25000 : waitMs);
    return r ? Object.assign({ id }, r) : { id, pending: true, out: 'الأمر أُرسل ولم تصل نتيجته بعد؛ اطلبها لاحقًا بـ live_result' };
  }
  async function liveState(env) {
    const s = await lvGet(env, 'live_sess'); const qq = (await lvGet(env, 'live_q')) || [];
    if (!s) return { active: false };
    return { active: liveAlive(s), starting: !!s.starting && !s.tok, url: s.url || '', pw: s.pw || '', apps: s.apps || '', started: s.started, seen: s.seen, prep: s.prep || '', run: s.run, until: s.until, pending: qq.length, ended: !!s.ended };
  }
  // نقاط نهاية المشغّل (الجهاز الافتراضي على GitHub): مصادقتها OIDC ثم رمز جلسة قصير العمر
  async function liveRunner(req, env, sub) {
    if (req.method !== 'POST') return fail('POST فقط', 405);
    await ensure(env);
    const b = await req.json().catch(() => null); if (!b) return fail('جسم غير صالح');
    if (sub === 'hello') {
      const cl = await verifyOidc(env, b.jwt, DEF_REPO).catch(e => { throw new Error('رُفض: ' + msgOf(e)); });
      const url = String(b.url || '').slice(0, 300); if (!/^https:\/\/[a-z0-9.-]+\.trycloudflare\.com(\/|$)/.test(url)) return fail('رابط البث غير مقبول');
      const tok = rid() + rid() + rid();
      const mins = Math.min(Math.max(parseInt(b.minutes, 10) || 120, 5), 340);
      await lvSet(env, 'live_sess', { tok, url, pw: String(b.pw || '').slice(0, 40), apps: String(b.apps || '').slice(0, 40), run: cl.run_id, started: now(), seen: now(), until: now() + mins * 60000 });
      await lvSet(env, 'live_q', []); return jres({ tok, poll_ms: 1500 });
    }
    const s = await lvGet(env, 'live_sess'), tk = req.headers.get('x-live') || '';
    if (!s || !s.tok || tk.length < 20 || tk !== s.tok) return fail('جلسة غير معروفة', 401);
    if (sub === 'poll') {
      s.seen = now(); if (b.apps) s.apps = String(b.apps).slice(0, 40); if (b.prep !== undefined) s.prep = String(b.prep).slice(0, 120);
      await lvSet(env, 'live_sess', s);
      let qq = (await lvGet(env, 'live_q')) || [];
      const until = now() + (parseInt(env.LIVE_POLL_MS, 10) || 7000);
      while (!qq.length && now() < until && !s.stop) {   // استطلاع طويل: الأمر يصل خلال ~0.3 ثانية بدل 1.5–4
        await new Promise(res => setTimeout(res, 300));
        qq = (await lvGet(env, 'live_q')) || [];
        const s2 = await lvGet(env, 'live_sess'); if (s2 && s2.stop) { s.stop = true; }
      }
      if (qq.length) await lvSet(env, 'live_q', []);
      return jres({ cmds: qq, stop: !!s.stop, active: qq.length > 0 });
    }
    if (sub === 'result') {
      const id = String(b.id || '').replace(/[^a-z0-9]/g, '').slice(0, 20); if (!id) return fail('id مطلوب');
      const r = { ok: !!b.ok, out: String(b.out || '').slice(0, 9000), err: String(b.err || '').slice(0, 2000), t: now() };
      if (b.img && String(b.img).length < 1200000) r.img = String(b.img);
      await lvSet(env, 'live_r:' + id, r);
      const ids = ((await lvGet(env, 'live_rids')) || []).concat([id]); while (ids.length > 10) await q(env, 'DELETE FROM console_kv WHERE k=?', 'live_r:' + ids.shift()).run();
      await lvSet(env, 'live_rids', ids); return jres({ ok: true });
    }
    if (sub === 'bye') { s.ended = true; s.seen = 0; await lvSet(env, 'live_sess', s); return jres({ ok: true }); }
    return fail('مجهول', 404);
  }

  async function geminiCheck(c, opt) {
    const env = c.env, pairs = geminiKeyPairs(env), health = await loadHealth(env);
    if (opt && opt.reset) { try { await kvSet(env, 'gem_health', '{}'); await kvSet(env, 'gem_models', ''); modelCache.delete('list'); } catch (e) { /* تابع */ } for (const k of Object.keys(health)) delete health[k]; }
    const one = async ([name, key]) => {
      const row = { name, valid: false, status: 0, models: 0, note: '' };
      try {
        const r = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=200', { headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(12000) });
        row.status = r.status;
        if (r.ok) {
          const j = await r.json(); const l = rankModels((j.models || []).filter(m => (m.supportedGenerationMethods || []).includes('generateContent')).map(m => String(m.name).split('/').pop()));
          row.valid = true; row.models = l.length; row.top = l.slice(0, 3); row.names = l;
          if (opt && opt.deep && l.length) {
            const m = (l.find(x => /flash/.test(x)) || l[0]);
            const g = await sfetch(c, 'https://generativelanguage.googleapis.com/v1beta/models/' + m + ':generateContent', { method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': key }, body: JSON.stringify({ contents: [{ role: 'user', parts: [{ text: 'قل: تمام' }] }], generationConfig: { maxOutputTokens: 16 } }), signal: AbortSignal.timeout(14000) });
            row.test = m + ' → ' + g.status; if (g.status === 429) row.note = 'الحصة منتهية الآن لهذا المفتاح/النموذج'; else if (g.status >= 500) row.note = 'Gemini مشغول مؤقتًا';
          }
        } else { const tx = await r.text(); row.note = BAD_KEY.test(tx) ? 'المفتاح غير صالح — أنشئ مفتاحًا جديدًا من Google AI Studio' : gmsg(tx).slice(0, 100); }
      } catch (e) { row.note = (e && e.wait) ? 'تجاوز ميزانية الطلبات' : (e && e.name === 'TimeoutError' ? 'انتهت المهلة' : msgOf(e).slice(0, 80)); }
      return row;
    };
    const res = await pool(pairs.slice(0, 8), 8, one);
    const n = now(), cool = Object.keys(health).filter(k => health[k] > n && k.indexOf('|') > 0).map(k => k.split('|')[1] + ' (' + Math.ceil((health[k] - n) / 1000) + 'ث)').slice(0, 12);
    return { keys: res, cooling: cool, total: pairs.length, ok: res.filter(r => r.valid).length };
  }

  // ---------- الاستوديو: ذاكرة + مهارات + ربط API ----------
  const SECRET_RE = /(AIza[0-9A-Za-z_\-]{25,}|ghp_[0-9A-Za-z]{20,}|github_pat_[0-9A-Za-z_]{20,}|sk-[0-9A-Za-z]{20,}|AKIA[0-9A-Z]{12,}|xox[bap]-[0-9A-Za-z-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY)/;
  const CATS = ['pref', 'lesson', 'project', 'person', 'fact'];
  async function memAdd(env, o) {
    const text = String(o.text || '').trim().slice(0, 1200); if (!text) throw new Error('النص فارغ');
    if (SECRET_RE.test(text)) throw new Error('يبدو أن النص يحتوي سرًّا (مفتاح/توكن). لا تُحفظ الأسرار في الذاكرة.');
    const cat = CATS.includes(o.cat) ? o.cat : 'fact', id = o.id || ('m_' + fnv(cat + text.toLowerCase().replace(/\s+/g, ' ')));
    await q(env, 'INSERT INTO console_mem(id,cat,text,pin,ts,uses) VALUES(?,?,?,?,?,1) ON CONFLICT(id) DO UPDATE SET text=excluded.text, cat=excluded.cat, ts=excluded.ts, uses=console_mem.uses+1, pin=MAX(console_mem.pin, excluded.pin)', id, cat, text, o.pin ? 1 : 0, now()).run();
    const cnt = await q(env, 'SELECT COUNT(*) AS n FROM console_mem').first();
    if (cnt && cnt.n > 600) await q(env, 'DELETE FROM console_mem WHERE id IN (SELECT id FROM console_mem WHERE pin=0 ORDER BY uses ASC, ts ASC LIMIT ?)', cnt.n - 560).run();
    return id;
  }
  async function memList(env, qs, cat, lim) {
    let sql = 'SELECT id,cat,text,pin,ts,uses FROM console_mem WHERE 1=1', a = [];
    if (cat && CATS.includes(cat)) { sql += ' AND cat=?'; a.push(cat); }
    if (qs) { sql += " AND text LIKE ? ESCAPE '\\'"; a.push('%' + String(qs).slice(0, 80).replace(/[%_\\]/g, m => '\\' + m) + '%'); }
    sql += ' ORDER BY pin DESC, ts DESC LIMIT ?'; a.push(lim || 300);
    return (await q(env, sql, ...a).all()).results || [];
  }
  const SKILL_SEEDS = [
    ['مراجعة بناء فاشل', 'تشخيص فشل GitHub Actions خطوة بخطوة', 'عند فشل بناء: 1) gh_runs لآخر تشغيل فاشل. 2) gh_run_logs واستخرج أول سطر SCRIPT ERROR أو Error حقيقي (لا الضجيج). 3) gh_read للملف والسطر المذكورين. 4) أصلح بأصغر تعديل بـgh_patch. 5) أعد التشغيل مرة واحدة فقط بـgh_dispatch وتحقق من النتيجة. 6) احفظ الدرس بـmemory_save (cat=lesson). لا تكرر المحاولة أكثر من مرتين دون أن تبلغ المستخدم.'],
    ['تقرير الحالة', 'ملخص قصير بالعربية لما حدث', 'عند طلب «ماذا حصل»: اقرأ ai/deputy/HANDOFF.md وآخر 5 تشغيلات (gh_runs) ثم أجب في 6 أسطر كحدّ أقصى: ما نجح، ما فشل وسببه، ما قيد التنفيذ، الخطوة التالية. لا تسرد الخطوات.'],
    ['فحص كود Redot قبل الدفع', 'قائمة تحقق للشيفرة', 'قبل كتابة أي .gd: أنواع صريحة للمتغيرات، لا تخصيصات في _process، لا get_node في الحلقات، طبقات التصادم من MANDATE2، واجهة can_interact/get_interaction_prompt/interact. بعد الدفع شغّل mirage_check وتأكد من خلوه من SCRIPT ERROR.'],
    ['حارس الأسرار', 'منع تسريب الأسرار', 'لا تطبع ولا تكتب قيم أسرار أو توكنات أبدًا (في ملفات أو ذاكرة أو رد). اذكر أسماء الأسرار فقط. إن رأيت سرًّا مكتوبًا في ملف فأبلغ المستخدم فورًا واقترح تدويره.']
  ];
  async function skillsList(env) {
    const cnt = await q(env, 'SELECT COUNT(*) AS n FROM console_skills').first();
    if (cnt && cnt.n === 0 && !(await kvGet(env, 'skills_seeded'))) {
      for (const [name, d, body] of SKILL_SEEDS) await q(env, 'INSERT INTO console_skills(id,name,descr,body,on1,ts) VALUES(?,?,?,?,1,?)', 's_' + fnv(name), name, d, body, now()).run();
      await kvSet(env, 'skills_seeded', '1');
    }
    return (await q(env, 'SELECT id,name,descr,body,on1,ts FROM console_skills ORDER BY ts DESC LIMIT 60').all()).results || [];
  }
  async function skillSave(env, o) {
    const name = String(o.name || '').trim().slice(0, 80), body = String(o.body || '').trim().slice(0, 6000);
    if (!name || !body) throw new Error('اسم المهارة ونصها مطلوبان');
    if (SECRET_RE.test(body)) throw new Error('لا تضع أسرارًا داخل المهارة');
    const id = o.id || ('s_' + fnv(name.toLowerCase()));
    await q(env, 'INSERT INTO console_skills(id,name,descr,body,on1,ts) VALUES(?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name, descr=excluded.descr, body=excluded.body, on1=excluded.on1, ts=excluded.ts', id, name, String(o.descr || '').slice(0, 160), body, o.on === 0 || o.on === false ? 0 : 1, now()).run();
    return id;
  }
  const SECRET_NAME = /^[A-Z][A-Z0-9_]{1,63}$/;
  const FORBID_SECRETS = /^(CONSOLE_KEY|GEMINI.*)$/;
  function connCheckBase(b) {
    let u; try { u = new URL(String(b)); } catch (e) { throw new Error('رابط الخدمة غير صالح'); }
    if (u.protocol !== 'https:' || privateHost(u.hostname) || u.username || u.password) throw new Error('مسموح بروابط https العامة فقط (بلا مستخدم/كلمة مرور في الرابط)');
    return u.origin + u.pathname.replace(/\/+$/, '');
  }
  async function connSave(env, o) {
    const name = String(o.name || '').trim().slice(0, 40); if (!/^[\w\-؀-ۿ ]{2,40}$/.test(name)) throw new Error('اسم الربط: حروف وأرقام وشرطة فقط');
    const base = connCheckBase(o.base), scheme = ['bearer', 'header', 'basic', 'query', 'none'].includes(o.scheme) ? o.scheme : 'bearer';
    const secret = String(o.secret || '').trim();
    if (scheme !== 'none') { if (!SECRET_NAME.test(secret)) throw new Error('اسم السرّ يجب أن يكون بصيغة MY_API_KEY (اسم فقط، لا القيمة)'); if (FORBID_SECRETS.test(secret)) throw new Error('هذا السرّ محجوز'); }
    const hdr = String(o.hdr || (scheme === 'query' ? 'key' : scheme === 'header' ? 'x-api-key' : 'Authorization')).slice(0, 40);
    if (!/^[A-Za-z0-9_\-]{1,40}$/.test(hdr)) throw new Error('اسم الترويسة غير صالح');
    const id = o.id || ('c_' + fnv(name.toLowerCase()));
    await q(env, 'INSERT INTO console_conn(id,name,base,hdr,scheme,secret,mode,descr,on1,ts) VALUES(?,?,?,?,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name, base=excluded.base, hdr=excluded.hdr, scheme=excluded.scheme, secret=excluded.secret, mode=excluded.mode, descr=excluded.descr, on1=excluded.on1, ts=excluded.ts', id, name, base, hdr, scheme, scheme === 'none' ? '' : secret, o.mode === 'rw' ? 'rw' : 'ro', String(o.descr || '').slice(0, 200), o.on === 0 || o.on === false ? 0 : 1, now()).run();
    return id;
  }
  const connList = async env => (await q(env, 'SELECT id,name,base,hdr,scheme,secret,mode,descr,on1,ts FROM console_conn ORDER BY ts DESC LIMIT 40').all()).results || [];
  function connAuth(env, cn, headers, url) {
    if (cn.scheme === 'none') return '';
    const v = env[cn.secret]; if (typeof v !== 'string' || !v) throw new Error('السرّ ' + cn.secret + ' غير موجود في أسرار الـWorker — أضفه في Cloudflare ثم أعد المحاولة');
    if (cn.scheme === 'bearer') headers[cn.hdr] = 'Bearer ' + v;
    else if (cn.scheme === 'basic') headers[cn.hdr] = 'Basic ' + btoa(v);
    else if (cn.scheme === 'header') headers[cn.hdr] = v;
    else if (cn.scheme === 'query') url.searchParams.set(cn.hdr, v);
    return v;
  }
  async function connCall(c, a, full) {
    const env = c.env, nm = String(a.connector || '').trim();
    const cn = (await connList(env)).find(x => x.on1 && (x.name === nm || x.id === nm));
    if (!cn) throw new Error('لا يوجد ربط مفعّل باسم «' + nm + '». المتاح: ' + ((await connList(env)).filter(x => x.on1).map(x => x.name).join('، ') || 'لا شيء'));
    const method = String(a.method || 'GET').toUpperCase();
    if (!['GET', 'POST', 'PUT', 'PATCH', 'DELETE'].includes(method)) throw new Error('طريقة غير مدعومة');
    if (method !== 'GET' && (cn.mode !== 'rw' || !full)) throw new Error(cn.mode !== 'rw' ? 'هذا الربط للقراءة فقط (GET). فعّل وضع القراءة والكتابة من الاستوديو إن أردت.' : 'وضع القراءة فقط في هذه المحادثة');
    const path = String(a.path || '/'); if (!/^\/[A-Za-z0-9_\-./%:@+,~=]*$/.test(path) || path.includes('..') || path.includes('//')) throw new Error('مسار غير صالح');
    const url = new URL(cn.base + path);
    if (url.origin !== new URL(cn.base).origin) throw new Error('مسار يخرج عن نطاق الخدمة');
    if (a.query && typeof a.query === 'object') for (const k of Object.keys(a.query).slice(0, 30)) url.searchParams.set(k, String(a.query[k]).slice(0, 500));
    const headers = { 'User-Agent': 'dhikra-console', Accept: 'application/json, text/plain;q=0.8, */*;q=0.5' };
    const sec = connAuth(env, cn, headers, url);
    let body; if (a.body !== undefined && method !== 'GET') { body = typeof a.body === 'string' ? a.body : JSON.stringify(a.body); headers['content-type'] = 'application/json'; }
    spend(c, 1);
    const r = await fetch(url.toString(), { method, headers, body, redirect: 'manual', signal: AbortSignal.timeout(30000) });
    let t = await r.text(); if (sec) t = t.split(sec).join('***');
    return { status: r.status, body: clip(t, 12000) };
  }
  async function dynBlock(c, who) {
    const env = c.env; let out = '';
    try {
      const pinned = await q(env, 'SELECT cat,text FROM console_mem WHERE pin=1 ORDER BY ts DESC LIMIT 40').all();
      const rest = await q(env, 'SELECT cat,text FROM console_mem WHERE pin=0 ORDER BY (CASE cat WHEN \'lesson\' THEN uses*2 ELSE uses END) DESC, ts DESC LIMIT 40').all();
      let mem = '', lim = 6500; for (const r of (pinned.results || []).concat(rest.results || [])) { const ln = '- [' + r.cat + '] ' + r.text + '\n'; if (mem.length + ln.length > lim) break; mem += ln; }
      if (mem) out += '\n\n--- ذاكرتك الدائمة (تفضيلات المستخدم ودروس من أخطاء سابقة؛ التزم بها) ---\n' + mem;
      const sk = (await skillsList(env)).filter(x => x.on1);
      let st = '', sl = 14000; for (const k of sk) { const blk = '### ' + k.name + '\n' + k.body + '\n'; if (st.length + blk.length > sl) break; st += blk; }
      if (st) out += '\n\n--- مهاراتك المفعّلة (طبّقها عند انطباق الحالة) ---\n' + st;
      const cs = (await connList(env)).filter(x => x.on1);
      if (cs.length) out += '\n\n--- روابط API الخارجية المتاحة (استعملها بأداة api_call) ---\n' + cs.map(x => '- ' + x.name + ': ' + x.base + ' [' + (x.mode === 'rw' ? 'قراءة/كتابة' : 'قراءة فقط') + '] ' + (x.descr || '')).join('\n');
      out += '\n\nقواعد الذاكرة: عندما يذكر المستخدم تفضيلًا دائمًا أو قاعدة أو معلومة عن مشروعه فاحفظها فورًا بـmemory_save (cat=pref أو project). وعندما تُصلح خطأً أو تكتشف سببًا حقيقيًا لفشل فاحفظ الدرس بـmemory_save (cat=lesson) في جملة واحدة. لا تحفظ أسرارًا أبدًا.';
    } catch (e) { /* الاستوديو اختياري: لا يكسر المحادثة */ }
    return out;
  }
  async function recordLesson(env, name, err) {
    try {
      const e = String(err || ''); if (/غير موجود|404|وضع القراءة|مرة واحدة|الأداة غير متاحة|Not Found|مهلة|انتهت/i.test(e)) return;
      await memAdd(env, { cat: 'lesson', text: 'فشلت الأداة ' + name + ': ' + e.replace(/\s+/g, ' ').slice(0, 220) });
    } catch (x) { /* تابع */ }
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
    { name: 'memory_save', description: 'يحفظ معلومة في الذاكرة الدائمة (تفضيل للمستخدم، درس من خطأ، معلومة مشروع). جملة واحدة واضحة. لا أسرار.', parameters: O({ text: S('الجملة'), cat: S('pref | lesson | project | person | fact'), pin: { type: 'BOOLEAN' } }, ['text']) },
    { name: 'memory_search', description: 'يبحث في الذاكرة الدائمة (أو يسردها إن كان البحث فارغًا).', parameters: O({ query: S('كلمة'), cat: S('تصنيف اختياري') }), ro: 1 },
    { name: 'memory_delete', description: 'يحذف عنصرًا من الذاكرة بمعرّفه (id من memory_search).', parameters: O({ id: S('المعرّف') }, ['id']) },
    { name: 'skill_save', description: 'ينشئ مهارة جديدة أو يحدّثها (تعليمات قابلة لإعادة الاستعمال).', parameters: O({ name: S('اسم المهارة'), body: S('نص المهارة'), descr: S('وصف قصير') }, ['name', 'body']) },
    { name: 'api_call', description: 'يستدعي واجهة API خارجية مربوطة من الاستوديو بالاسم (الأسرار تُضاف تلقائيًا).', parameters: O({ connector: S('اسم الربط'), method: S('GET|POST|PUT|PATCH|DELETE'), path: S('مسار يبدأ بـ /'), query: { type: 'OBJECT', description: 'معاملات الاستعلام', properties: {} }, body: S('جسم JSON كنص') }, ['connector', 'path']), ro: 1 },
    { name: 'gemini_status', description: 'يفحص مفاتيح Gemini (صالحة؟ حصة؟) والنماذج الموقوفة مؤقتًا.', parameters: O({ deep: { type: 'BOOLEAN' } }), ro: 1 },
    { name: 'live_status', description: 'حالة الجلسة الحيّة (شاشة Redot وBlender على GitHub): هل تعمل وكم أمرًا ينتظر.', parameters: O({}), ro: 1 },
    { name: 'live_shot', description: 'لقطة للشاشة الحيّة الآن (ترى المحرك/بلندر كما يراهما المستخدم). استعملها بعد كل تعديل لتتحقق بعينك.', parameters: O({ width: { type: 'INTEGER', description: '400-1600' } }), ro: 1 },
    { name: 'live_start', description: 'يبدأ جلسة حيّة (يشغّل Redot وBlender على شاشة يراها المستخدم). تستغرق عدة دقائق للتجهيز؛ افحص live_status.', parameters: O({ apps: { type: 'STRING', description: 'redot | blender | both' }, minutes: { type: 'INTEGER' } }) },
    { name: 'live_do', description: 'ينفّذ أمرًا داخل الجلسة الحيّة. kind: sh (cmd,timeout) | write (path,content) | read (path) | gd (code: سكربت GDScript فيه func run(ed) يُنفَّذ داخل محرر Redot المفتوح) | blender (code: بايثون يُنفَّذ داخل نافذة Blender المفتوحة، ضع النتيجة في result) | xdo (args لـxdotool مثل \'key ctrl+s\') | app (name: redot|blender, action: focus|restart|open, file) | push (paths[], message) يرفع الملفات للمستودع. المستخدم يرى كل شيء مباشرة.', parameters: O({ kind: S('نوع الأمر'), cmd: S('لـsh'), timeout: { type: 'INTEGER' }, path: S('لـwrite/read'), content: S('لـwrite'), code: S('لـgd/blender'), args: S('لـxdo'), name: S('لـapp'), action: S('لـapp'), file: S('لـapp'), paths: { type: 'ARRAY', items: { type: 'STRING' } }, message: S('لـpush'), shot: { type: 'BOOLEAN', description: 'true = أرفق لقطة شاشة بعد التنفيذ (يوفّر خطوة)' } }, ['kind']) },
    { name: 'live_batch', description: 'ينفّذ عدّة أوامر متتالية داخل الجلسة الحيّة في طلب واحد (أسرع بكثير من live_do المتكرر). steps: قائمة أوامر كل واحد {kind, cmd|code|path|content|args|name|action|file|paths|message} بنفس معاني live_do. shot=true يُرفق لقطة شاشة في النهاية. استخدمه دائمًا عندما تعرف عدة خطوات مسبقًا (مثلًا gd ثم xdo ثم لقطة).', parameters: O({ steps: { type: 'ARRAY', items: { type: 'OBJECT', properties: { kind: S('sh|write|read|gd|blender|xdo|app|push'), cmd: S(''), code: S(''), path: S(''), content: S(''), args: S(''), name: S(''), action: S(''), file: S(''), message: S(''), timeout: { type: 'INTEGER' }, paths: { type: 'ARRAY', items: { type: 'STRING' } } }, required: ['kind'] } }, shot: { type: 'BOOLEAN' } }, ['steps']) },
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
  const MEDIA = Object.assign({ glb: 'model/gltf-binary', gltf: 'model/gltf+json', mp3: 'audio/mpeg', wav: 'audio/wav', ogg: 'audio/ogg', m4a: 'audio/mp4', mp4: 'video/mp4', webm: 'video/webm' }, IMG);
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
      case 'live_status': { const st = await liveState(c.env); return Object.assign({}, st, { url: undefined, pw: undefined }); }
      case 'live_start': {
        const st = await liveState(c.env); if (st.active) return { ok: true, already: true };
        const apps = /^(redot|blender|both)$/.test(a.apps) ? a.apps : 'both', minutes = Math.min(Math.max(parseInt(a.minutes, 10) || 120, 10), 340);
        const r = await gh(c, 'POST', `/repos/${DEF_REPO}/actions/workflows/${LIVE_WF}/dispatches`, { ref: 'main', inputs: { apps, minutes: String(minutes) } });
        if (r.status !== 204) throw new Error('GitHub ' + r.status + ' — ' + (await r.text()).slice(0, 200));
        await lvSet(c.env, 'live_sess', { starting: true, started: now(), seen: 0, apps }); return { ok: true, note: 'بدأ التجهيز (3-8 دقائق). افحص live_status لاحقًا.' };
      }
      case 'live_batch': {
        const r = await liveDo(c, 'batch', { steps: a.steps, shot: a.shot }, 55000);
        if (r.img && sink) sink.push({ inlineData: { mimeType: 'image/jpeg', data: r.img }, note: 'live-shot' });
        return { id: r.id, ok: r.ok, out: r.out, err: r.err, pending: r.pending, image: !!r.img };
      }
      case 'live_shot': case 'live_do': {
        const kind = name === 'live_shot' ? 'shot' : String(a.kind || '');
        const r = await liveDo(c, kind, name === 'live_shot' ? { width: a.width } : a, kind === 'shot' ? 30000 : (kind === 'sh' ? 40000 : 28000));
        if (r.img && sink) sink.push({ inlineData: { mimeType: 'image/jpeg', data: r.img }, note: 'live-shot' });
        return { id: r.id, ok: r.ok, out: r.out, err: r.err, pending: r.pending, image: !!r.img };
      }
      case 'memory_save': { const id = await memAdd(c.env, { text: a.text, cat: a.cat, pin: a.pin }); return { ok: true, id }; }
      case 'memory_search': return { items: (await memList(c.env, a.query, a.cat, 40)).map(r => ({ id: r.id, cat: r.cat, text: r.text, pin: !!r.pin })) };
      case 'memory_delete': { await q(c.env, 'DELETE FROM console_mem WHERE id=?', String(a.id)).run(); return { ok: true }; }
      case 'skill_save': { const id = await skillSave(c.env, { name: a.name, body: a.body, descr: a.descr }); return { ok: true, id }; }
      case 'api_call': return await connCall(c, a, !!c.full);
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
  const LIVE_PREFIX = 'أنت «النائب» في غرفة العمل المباشر: المستخدم موعد (ليبي، عربي، هاتف) يشاهد شاشة Redot وBlender كبثّ حيّ ويكتب لك في نافذة صغيرة. المستودع mmayod114-bit/dhikra، اللعبة في mirage/. اعمل فورًا بلا مقدّمات: جملة قصيرة جدًا ثم أداة. لا تُعد سرد التعليمات. بعد كل تعديل مؤثر خذ live_shot وعلّق بجملة. إن لم تكن هناك جلسة حيّة فاعرض تشغيلها بـlive_start (apps حسب الحاجة). التزم بالجودة العالية بلا حلول بدائية، بالأصول الخاصة به فقط، ولا أسرارًا ولا عبارات دينية/دعاء على لسان آلة، والأصوات ذكورية فصحى. إن قاطعك برسالة جديدة فهي توجيه فوري: أجبه بجملة وتابع. السرعة أهم شيء: اجمع الخطوات المعروفة في live_batch واحد مع shot=true بدل استدعاءات متفرقة، ونفّذ مباشرة على المحرك (gd/blender) بدل الشرح. الحفظ تلقائي كل ~45 ثانية ويُرفع للمستودع، فلا تقلق من الإغلاق. فكّر بعمق قبل التنفيذ لكن أجب بإيجاز. إن كان المحرك قيد التجهيز (prep في live_status) فاعمل على Blender أو انتظر ولا تكرّر المحاولات.';
  async function systemFor(c, who) {
    const key = who;
    const hit = sysCache.get(key);
    if (hit && now() - hit.t < 120000) return hit.v;
    try { const sv = await kvGet(c.env, 'sys_' + key); if (sv) { const so = JSON.parse(sv); if (now() - so.t < 600000) { sysCache.set(key, so); return so.v; } } } catch (e) { /* تابع */ }
    let v;
    const date = 'التاريخ (UTC): ' + new Date().toISOString().slice(0, 16).replace('T', ' ') + '. ';
    if (who === 'live') {
      const dep = await fileTxt(c, 'ai/DEPUTY.md', 14000);
      const i = dep ? dep.indexOf('## الجلسة الحيّة') : -1, sec = i >= 0 ? dep.slice(i, i + 4500) : '';
      v = date + LIVE_PREFIX + '\n\n' + sec;
    } else if (who === 'deputy') {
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

  const LIVE_TOOLSET = new Set(['live_batch', 'gh_tree', 'gh_read', 'gh_search', 'gh_write', 'gh_patch', 'gh_view_image', 'web_fetch', 'memory_search', 'live_status', 'live_shot', 'live_start', 'live_do']);
  async function liveDyn(c) {
    let out = '';
    try {
      const pinned = await q(c.env, 'SELECT cat,text FROM console_mem WHERE pin=1 ORDER BY ts DESC LIMIT 20').all();
      let mem = ''; for (const r of (pinned.results || [])) { const ln = '- ' + r.text + '\n'; if (mem.length + ln.length > 2500) break; mem += ln; }
      if (mem) out += '\n\n--- تفضيلات المستخدم الدائمة ---\n' + mem;
    } catch (e) { /* اختياري */ }
    return out;
  }
  async function agentLoop(c, o) {
    // o: {thread, who, system, full, emit, maxSteps, userContent?}
    const env = c.env, emit = o.emit || (() => { });
    let contents = await loadContents(env, o.thread, o.who, o.live ? 40 : 0);
    if (o.userContent) { await addMsg(env, o.thread, o.who, strip(o.userContent), o.ts); contents.push(o.userContent); }
    const decls = o.live ? toolDecls(o.full).filter(t => LIVE_TOOLSET.has(t.name)) : toolDecls(o.full);
    c.full = !!o.full;
    const dyn = o.live ? await liveDyn(c) : await dynBlock(c, o.who);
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
        try { res = await callGemini(c, { system: o.system + dyn, contents: trimContents(contents), tools: decls, fast: o.live || o.who !== 'deputy', maxTokens: o.live ? 4096 : 0, force: !!o.userContent }); }
        catch (e) {
          if (e && e.wait) { const after = Math.min(e.wait, 300); await q(env, 'UPDATE console_threads SET status=\'wait\', lease=? WHERE id=?', now() + after * 1000, o.thread).run(); emit({ t: 'info', who: o.who, d: '⏳ ' + msgOf(e) + ' — سأكمل تلقائيًا بعد نحو ' + after + ' ثانية، لا تعد الإرسال.' }); return 'more'; } emit({ t: 'error', who: o.who, d: msgOf(e) }); await addMsg(env, o.thread, o.who, { role: 'model', parts: [{ text: '⚠ ' + msgOf(e) }], err: 1 }); ended = true; break; }
        const cnt = res.content;
        if (res.degraded) emit({ t: 'info', d: '⚠ نموذج احتياطي نصي (' + res.degraded + ') بلا أدوات — الرئيسية مشغولة' });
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
        if (out && out.error) await recordLesson(env, name, out.error);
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
    if (sub === 'mem') {
      if (m === 'GET') return jres({ items: await memList(env, url.searchParams.get('q'), url.searchParams.get('cat'), 400), cats: CATS });
      if (m === 'DELETE') { await q(env, 'DELETE FROM console_mem WHERE id=?', String(url.searchParams.get('id') || '')).run(); return jres({ ok: true }); }
      const b = await req.json().catch(() => null); if (!b) return fail('جسم الطلب غير صالح');
      if (b.toggle) { await q(env, 'UPDATE console_mem SET pin=1-pin WHERE id=?', String(b.toggle)).run(); return jres({ ok: true }); }
      try { return jres({ ok: true, id: await memAdd(env, b) }); } catch (e) { return fail(msgOf(e)); }
    }
    if (sub === 'skills') {
      if (m === 'GET') return jres({ items: await skillsList(env) });
      if (m === 'DELETE') { await q(env, 'DELETE FROM console_skills WHERE id=?', String(url.searchParams.get('id') || '')).run(); return jres({ ok: true }); }
      const b = await req.json().catch(() => null); if (!b) return fail('جسم الطلب غير صالح');
      if (b.toggle) { await q(env, 'UPDATE console_skills SET on1=1-on1 WHERE id=?', String(b.toggle)).run(); return jres({ ok: true }); }
      try { return jres({ ok: true, id: await skillSave(env, b) }); } catch (e) { return fail(msgOf(e)); }
    }
    if (sub === 'conns') {
      if (m === 'GET') return jres({ items: (await connList(env)).map(x => Object.assign({}, x, { has: x.scheme === 'none' || typeof env[x.secret] === 'string' && !!env[x.secret] })) });
      if (m === 'DELETE') { await q(env, 'DELETE FROM console_conn WHERE id=?', String(url.searchParams.get('id') || '')).run(); return jres({ ok: true }); }
      const b = await req.json().catch(() => null); if (!b) return fail('جسم الطلب غير صالح');
      if (b.toggle) { await q(env, 'UPDATE console_conn SET on1=1-on1 WHERE id=?', String(b.toggle)).run(); return jres({ ok: true }); }
      try { return jres({ ok: true, id: await connSave(env, b) }); } catch (e) { return fail(msgOf(e)); }
    }
    if (sub === 'conn-test' && m === 'POST') {
      const b = await req.json().catch(() => ({})); const cn = (await connList(env)).find(x => x.id === b.id); if (!cn) return fail('الربط غير موجود', 404);
      try {
        const u = new URL(cn.base + (b.path && /^\/[\w\-./]*$/.test(b.path) ? b.path : '')), h = { 'User-Agent': 'dhikra-console' }; const sec = connAuth(env, cn, h, u);
        const r = await fetch(u.toString(), { headers: h, redirect: 'manual', signal: AbortSignal.timeout(15000) });
        return jres({ ok: r.status < 400, status: r.status, note: r.status === 401 || r.status === 403 ? 'الخدمة ردّت لكن المصادقة مرفوضة: تحقق من السرّ' : r.status === 404 ? 'الخدمة ردّت (404): جرّب مسارًا آخر' : r.status < 400 ? 'يعمل' : 'رد غير متوقع' });
      } catch (e) { return jres({ ok: false, status: 0, note: msgOf(e) }); }
    }
    if (sub === 'studio-export') return jres({ mem: await memList(env, '', '', 600), skills: await skillsList(env), conns: (await connList(env)).map(x => { const y = Object.assign({}, x); return y; }) });
    if (sub === 'studio-import' && m === 'POST') {
      const b = await req.json().catch(() => null); if (!b) return fail('جسم الطلب غير صالح'); let n = 0, bad = 0;
      for (const x of (b.mem || []).slice(0, 600)) { try { await memAdd(env, x); n++; } catch (e) { bad++; } }
      for (const x of (b.skills || []).slice(0, 60)) { try { await skillSave(env, { name: x.name, body: x.body, descr: x.descr, on: x.on1 }); n++; } catch (e) { bad++; } }
      for (const x of (b.conns || []).slice(0, 40)) { try { await connSave(env, { name: x.name, base: x.base, hdr: x.hdr, scheme: x.scheme, secret: x.secret, mode: x.mode, descr: x.descr, on: x.on1 }); n++; } catch (e) { bad++; } }
      return jres({ ok: true, imported: n, skipped: bad });
    }
    if (sub === 'gemini-scan') { try { return jres(await geminiScan(c)); } catch (e) { return fail(msgOf(e)); } }
    if (sub === 'gemini-check') return jres(await geminiCheck(c, { deep: url.searchParams.get('deep') === '1', reset: url.searchParams.get('reset') === '1' }));
    if (sub === 'threads' && m === 'GET') {
      const lv = url.searchParams.get('agent') === 'live';
      const r = lv ? await q(env, 'SELECT id,title,agent,status,updated FROM console_threads WHERE agent=\'live\' ORDER BY updated DESC LIMIT 5').all() : await q(env, 'SELECT id,title,agent,status,updated FROM console_threads WHERE agent!=\'live\' ORDER BY updated DESC LIMIT 80').all();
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
        const th = await makeThread(env, { title: String(b.title || '').slice(0, 80), agent: b.agent === 'team' ? 'team' : (b.agent === 'live' ? 'live' : 'deputy'), roles: Array.isArray(b.roles) ? b.roles.slice(0, 12) : [], full: b.full === 0 ? 0 : 1 });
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
    // ============ الورشة (مشاهدة العمل + اللقطات + المجسمات + الأصوات + الأدوات) ============
    if (sub === 'live-state') return jres(await liveState(env));
    if (sub === 'live-start' && m === 'POST') {
      const b = await req.json().catch(() => ({})); const st = await liveState(env); if (st.active || (st.starting && now() - (st.started || 0) < 480000 && !st.ended)) return jres({ ok: true, already: true });
      const apps = /^(redot|blender|both)$/.test(b.apps) ? b.apps : 'both', minutes = Math.min(Math.max(parseInt(b.minutes, 10) || 120, 10), 340);
      const r = await gh(c, 'POST', `/repos/${DEF_REPO}/actions/workflows/${LIVE_WF}/dispatches`, { ref: 'main', inputs: { apps, minutes: String(minutes) } });
      if (r.status !== 204) return fail('GitHub ' + r.status + ' — ' + (await r.text()).slice(0, 200), 502);
      await lvSet(env, 'live_sess', { starting: true, started: now(), seen: 0, apps }); return jres({ ok: true });
    }
    if (sub === 'live-stop' && m === 'POST') {
      const s = await lvGet(env, 'live_sess'); if (!s) return jres({ ok: true });
      s.stop = true; await lvSet(env, 'live_sess', s);
      if (s.run && c.tok && ctx && ctx.waitUntil) {   // إنهاء لطيف: الوكيل يحفظ ويرفع ثم يخرج؛ نلغي قسرًا فقط إن لم يخرج خلال 28 ثانية
        ctx.waitUntil((async () => { await new Promise(r => setTimeout(r, 28000)); try { const s2 = await lvGet(env, 'live_sess'); if (s2 && !s2.ended) await gh(c, 'POST', `/repos/${DEF_REPO}/actions/runs/${parseInt(s.run, 10)}/cancel`); } catch (e) { /* ينتهي بنفسه */ } })());
      }
      return jres({ ok: true });
    }
    if (sub === 'live-cmd' && m === 'POST') {
      const b = await req.json().catch(() => ({}));
      try { return jres(await liveDo(c, String(b.kind || ''), b.args || {}, Math.min(parseInt(b.wait, 10) || 25000, 40000))); } catch (e) { return fail(msgOf(e)); }
    }
    if (sub === 'live-result') { const r = await lvGet(env, 'live_r:' + String(url.searchParams.get('id') || '').replace(/[^a-z0-9]/g, '')); return jres(r || { pending: true }); }
    if (sub.indexOf('ws-') === 0) { try { return await workshop(c, sub, m, url, req); } catch (e) { if (e && e.wait) return fail('ميزانية الطلبات انتهت، أعد المحاولة بعد لحظات', 429); return fail(msgOf(e), 502); } }
    if (sub === 'raw' && m === 'GET') {
      const repo = url.searchParams.get('repo') || DEF_REPO, p = pathOf(url.searchParams.get('path')), ref = url.searchParams.get('ref') || '';
      if (!REPO_RE.test(repo)) return fail('مستودع غير صالح');
      const mime = MEDIA[extOf(p)]; if (!mime) return fail('امتداد غير مسموح', 415);
      const r = await gh(c, 'GET', `/repos/${repo}/contents/${encPath(p)}${ref ? '?ref=' + encodeURIComponent(ref) : ''}`, undefined, { accept: 'application/vnd.github.raw+json', timeout: 90000 });
      if (!r.ok) return fail('GitHub ' + r.status, r.status === 404 ? 404 : 502);
      if (parseInt(r.headers.get('content-length') || '0', 10) > 30000000) return fail('الملف أكبر من 30MB', 413);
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
    if (!th) th = await makeThread(env, { agent: b.agent === 'team' ? 'team' : (b.agent === 'live' ? 'live' : 'deputy'), roles: Array.isArray(b.roles) ? b.roles.slice(0, 12) : [], full: b.full === 0 ? 0 : 1, title: (text.trim().slice(0, 40) || 'محادثة') });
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
        } else if (th.agent === 'live') {
          const r = await agentLoop(c, { thread: th.id, who: 'deputy', live: true, system: await systemFor(c, 'live'), full: true, emit, maxSteps: 14, userContent, ts });
          more = r === 'more';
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
    const rows = (await q(env, 'SELECT * FROM console_threads WHERE status IN (\'run\',\'wait\') AND lease<? ORDER BY updated LIMIT 2', t0).all()).results || [];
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
        } else if (th.agent === 'live') { c.bud.n = 0; more = (await agentLoop(c, { thread: th.id, who: 'deputy', live: true, system: await systemFor(c, 'live'), full: true, maxSteps: 8 })) === 'more'; }
        else { c.bud.n = 0; more = (await agentLoop(c, { thread: th.id, who: 'deputy', system: await systemFor(c, 'deputy'), full, maxSteps: 6 })) === 'more'; }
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
      if (path.startsWith('/console/live/')) { try { return await liveRunner(req, env, path.slice('/console/live/'.length)); } catch (e) { return fail(msgOf(e), 403); } }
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
