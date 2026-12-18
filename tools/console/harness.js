// محاكاة كاملة (D1 + GitHub + Gemini) لاختبار اللوحة بلا شبكة. يُستعمل من test_console.js ومن اختبار الواجهة.
const { DatabaseSync } = require('node:sqlite');

function mkD1() {
  const db = new DatabaseSync(':memory:');
  const stmt = sql => {
    const o = { sql, args: [] };
    o.bind = (...a) => { o.args = a; return o; };
    o.run = async () => { const r = db.prepare(sql).run(...o.args); return { success: true, meta: { changes: Number(r.changes) } }; };
    o.first = async () => { const r = db.prepare(sql).get(...o.args); return r ? Object.assign({}, r) : null; };
    o.all = async () => ({ results: db.prepare(sql).all(...o.args).map(r => Object.assign({}, r)) });
    return o;
  };
  return { prepare: stmt, batch: async list => { for (const s of list) await s.run(); return []; }, _db: db };
}

function mkWorld(opts = {}) {
  const files = new Map(); // path -> Buffer
  const w = { files, commits: [], dispatched: [], geminiCalls: [], script: [], runs: [], keysSeen: [], failKeys: new Set(opts.failKeys || []), calls: [] };
  const put = (p, s) => files.set(p, Buffer.isBuffer(s) ? s : Buffer.from(s, 'utf8'));
  w.put = put;
  put('ai/DEPUTY.md', '# النائب\nتعليمات'); put('ai/MANDATE.md', 'm1'); put('ai/MANDATE2.md', 'm2');
  put('ai/roles.json', JSON.stringify({ rules: 'قواعد', roles: { audit: { title: 'المدقق', system: 'أنت مدقق' }, art: { title: 'الفن', system: 'أنت ناقد فن' } } }));
  put('mirage/main.gd', 'extends Node\nfunc a():\n\tpass\nfunc b():\n\tpass\n');
  put('ci_out/r_a.png', Buffer.from('89504e470d0a1a0a0000', 'hex'));
  const json = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { 'content-type': 'application/json' } });
  w.fetch = async (url, init = {}) => {
    url = String(url); const method = (init.method || 'GET').toUpperCase();
    w.calls.push(method + ' ' + url);
    if (url.startsWith('https://generativelanguage.googleapis.com')) {
      const key = (init.headers || {})['x-goog-api-key'];
      if (w.badKeys && w.badKeys.has(key)) return new Response(JSON.stringify({ error: { message: 'API key not valid. Please pass a valid API key.' } }), { status: 400 });
      if (url.includes('/models?')) return json({ models: [{ name: 'models/gemini-2.5-pro', supportedGenerationMethods: ['generateContent'] }, { name: 'models/gemini-2.5-flash', supportedGenerationMethods: ['generateContent'] }, { name: 'models/gemini-2.5-flash-preview-tts', supportedGenerationMethods: ['generateContent'] }, { name: 'models/gemma-3-27b-it', supportedGenerationMethods: ['generateContent'] }] });
      w.keysSeen.push(key);
      if (w.failKeys.has(key)) return new Response('quota', { status: 429 });
      const mname = (/models\/([^:]+):/.exec(url) || [])[1]; w.modelsSeen = (w.modelsSeen || []).concat(mname);
      if (w.modelStatus && w.modelStatus[mname]) return new Response(JSON.stringify({ error: { message: 'mock ' + w.modelStatus[mname] } }), { status: w.modelStatus[mname] });
      const body = JSON.parse(init.body); w.geminiCalls.push(body);
      if (w.toolsBad && body.tools) return new Response(JSON.stringify({ error: { message: 'Please ensure that function response turn comes immediately after a function call turn' } }), { status: 400 });
      const step = w.script.shift();
      if (!step) return json({ candidates: [{ content: { role: 'model', parts: [{ text: 'تم.' }] }, finishReason: 'STOP' }] });
      if (typeof step === 'function') return step(body, json);
      return json({ candidates: [{ content: { role: 'model', parts: step }, finishReason: 'STOP' }] });
    }
    if (url.startsWith('https://api.github.com')) {
      const u = new URL(url), p = decodeURIComponent(u.pathname);
      let m;
      if (p === '/user') return json({ login: 'tester' });
      if (p === '/repos/mmayod114-bit/dhikra') return json({ full_name: 'x' });
      if ((m = p.match(/^\/repos\/([^/]+\/[^/]+)\/contents\/(.*)$/))) {
        const path = m[2];
        if (method === 'GET') {
          const accept = (init.headers || {}).Accept || '';
          const dirItems = [...files.keys()].filter(k => k.startsWith(path ? path + '/' : '')).map(k => k.slice(path ? path.length + 1 : 0)).map(k => k.split('/')[0]);
          if (files.has(path)) {
            if (accept.includes('raw')) return new Response(files.get(path), { status: 200 });
            return json({ name: path.split('/').pop(), sha: 'sha' + files.get(path).length, size: files.get(path).length });
          }
          if (dirItems.length) return json([...new Set(dirItems)].map(n => ({ name: n, type: files.has((path ? path + '/' : '') + n) ? 'file' : 'dir', size: 1 })));
          return json({ message: 'Not Found' }, 404);
        }
        if (method === 'PUT') {
          const b = JSON.parse(init.body);
          if (files.has(path) && b.sha !== 'sha' + files.get(path).length) return json({ message: 'conflict' }, 409);
          put(path, Buffer.from(b.content, 'base64')); w.commits.push(b.message + ' :: ' + path);
          return json({ content: { sha: 'sha' + files.get(path).length }, commit: { sha: 'c' + w.commits.length } }, files.has(path) ? 200 : 201);
        }
        if (method === 'DELETE') { files.delete(path); w.commits.push('del ' + path); return json({}); }
      }
      if (p.match(/\/repos\/[^/]+\/[^/]+\/commits$/)) return json([{ sha: 'abcdef1234567', commit: { message: 'تعديل الإضاءة\nتفاصيل', author: { name: 'bot', date: '2026-12-17T10:00:00Z' } } }, { sha: '1111111222222', commit: { message: 'قديم', author: { name: 'bot', date: '2026-12-16T10:00:00Z' } } }]);
      if (p.match(/\/releases\/tags\/assetsph$/)) return json({ assets: [{ name: 'rock_01.zip', size: 5000000 }, { name: 'barrel_02.zip', size: 800000 }, { name: 'notes.txt', size: 1 }] });
      if (p.match(/\/actions\/workflows$/)) return json({ workflows: [{ path: '.github/workflows/voice_lab.yml', name: 'voice-lab', state: 'active' }, { path: '.github/workflows/decimate.yml', name: 'decimate', state: 'active' }] });
      if (p.match(/\/actions\/workflows\/[^/]+\/dispatches$/)) { w.dispatched.push({ p, body: JSON.parse(init.body) }); return new Response(null, { status: 204 }); }
      if (p.match(/\/actions\/runs$/) || p.match(/\/actions\/workflows\/[^/]+\/runs$/)) return json({ workflow_runs: w.runs });
      if ((m = p.match(/\/actions\/runs\/(\d+)\/jobs$/))) return json({ jobs: [{ id: 9, name: 'build', status: 'completed', conclusion: 'failure', steps: [{ name: 'Run render', conclusion: 'failure' }] }] });
      if ((m = p.match(/\/actions\/runs\/(\d+)$/))) return json({ name: 'mirage_render', status: 'completed', conclusion: 'failure' });
      if (p.match(/\/actions\/jobs\/9\/logs$/)) return new Response('line1\nSCRIPT ERROR: boom\n', { status: 200 });
      if (p.match(/^\/search\/code/)) return json({ total_count: 1, items: [{ path: 'mirage/main.gd', text_matches: [{ fragment: 'func a' }] }] });
      if (p === '/user/repos') return json([{ full_name: 'mmayod114-bit/dhikra', private: false }]);
      if (p.match(/\/repos\/[^/]+\/[^/]+\/issues$/) && method === 'GET') return json([]);
      return json({ message: 'no mock ' + method + ' ' + p }, 404);
    }
    if (url.startsWith('https://jwks.test/')) return json({ keys: w.jwks || [] });
    if (url.startsWith('https://api.svc.test/')) { w.svcCalls = (w.svcCalls || []).concat([{ url, method, auth: (init.headers || {}).Authorization, body: init.body }]); return json({ echo: (init.headers || {}).Authorization || 'none', ok: true }); }
    if (url.startsWith('https://example.com/')) return new Response('<html><script>x</script><p>مرحبا</p></html>', { headers: { 'content-type': 'text/html' } });
    throw new Error('شبكة غير مسموحة في الاختبار: ' + url);
  };
  return w;
}

async function readSse(res) {
  const text = await res.text(); const ev = [];
  for (const block of text.split('\n\n')) { const l = block.trim(); if (l.startsWith('data: ')) ev.push(JSON.parse(l.slice(6))); }
  return ev;
}
module.exports = { mkD1, mkWorld, readSse };
