// ذِكْرَى montage: Worker = static assets + AI endpoints.
// Secrets (optional): ANTHROPIC_API_KEY (Claude), ACCESS_CODE (protects /api). Binding: AI (Workers AI, free tier).
const J = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { 'content-type': 'application/json; charset=utf-8' } });

const SYS = `أنت مدقق لغوي وشرعي لمقاطع «ذِكْرَى» الدينية القصيرة. القواعد الثابتة:
1) صحّح الأخطاء الإملائية الواضحة فقط، دون تغيير المعنى ودون إضافة كلام جديد.
2) الكلمات العامية (اللهجة) تبقى حرفيًا كما نُطقت ولا تُحوَّل إلى الفصحى؛ اذكرها في dialect.
3) لا تذكر مصدر آية أو حديث إلا إذا كنت متأكدًا منه؛ وإلا اكتب «يحتاج تحقق» في flags.
4) أي مضمون مخالف للشرع أو يصوّر الله أو الأنبياء أو الصحابة يوضع في flags.
أخرج JSON صالحًا فقط بلا أي شرح خارجه.`;

function prompt(task, lines) {
  const data = JSON.stringify(lines);
  if (task === 'title') return `اقترح عنوانًا قصيرًا (أقل من 60 حرفًا) أمينًا لمحتوى هذه الأسطر، دون مبالغة ودون وعود لا يقولها النص. أخرج {"title":"..."}\n${data}`;
  if (task === 'review') return `افحص هذه الأسطر شرعيًا. أخرج {"ok":true|false,"flags":["..."]}\n${data}`;
  return `صحّح هذه الأسطر (نفس العدد ونفس الترتيب). أخرج {"lines":["..."],"changes":["..."],"dialect":["..."],"flags":["..."]}\n${data}`;
}

async function callClaude(env, user) {
  const r = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: { 'x-api-key': env.ANTHROPIC_API_KEY, 'anthropic-version': '2023-06-01', 'content-type': 'application/json' },
    body: JSON.stringify({ model: env.CLAUDE_MODEL || 'claude-sonnet-5-5', max_tokens: 1500, system: SYS, messages: [{ role: 'user', content: user }] })
  });
  const j = await r.json();
  if (!r.ok) throw new Error(j.error?.message || 'claude error');
  return j.content?.map(c => c.text || '').join('') || '';
}

async function callGemini(env, user) {
  const r = await fetch('https://generativelanguage.googleapis.com/v1beta/models/' + (env.GEMINI_MODEL || 'gemini-2.5-flash') + ':generateContent', {
    method: 'POST', headers: { 'x-goog-api-key': env.GEMINI_API_KEY, 'content-type': 'application/json' },
    body: JSON.stringify({ systemInstruction: { parts: [{ text: SYS }] }, contents: [{ role: 'user', parts: [{ text: user }] }], generationConfig: { responseMimeType: 'application/json', temperature: 0.2 } })
  });
  const j = await r.json();
  if (!r.ok) throw new Error(j.error?.message || 'gemini error');
  return j.candidates?.[0]?.content?.parts?.map((x) => x.text || '').join('') || '';
}

async function callLlama(env, user) {
  const r = await env.AI.run('@cf/meta/llama-3.3-70b-instruct-fp8-fast', {
    messages: [{ role: 'system', content: SYS }, { role: 'user', content: user }], max_tokens: 1200
  });
  return r.response || '';
}

async function ai(req, env) {
  const { task = 'fix', lines = [] } = await req.json();
  if (!Array.isArray(lines) || !lines.length || lines.length > 60) return J({ error: 'bad lines' }, 400);
  const user = prompt(task, lines);
  let txt, engine;
  if (env.ANTHROPIC_API_KEY) { txt = await callClaude(env, user); engine = 'claude'; }
  else if (env.GEMINI_API_KEY) { txt = await callGemini(env, user); engine = 'gemini'; }
  else if (env.AI) { txt = await callLlama(env, user); engine = 'workers-ai'; }
  else return J({ error: 'no AI configured' }, 501);
  const m = txt.match(/\{[\s\S]*\}/);
  if (!m) return J({ error: 'AI returned no JSON', raw: txt.slice(0, 300) }, 502);
  let out; try { out = JSON.parse(m[0]); } catch { return J({ error: 'bad JSON from AI' }, 502); }
  if (task === 'fix' && (!Array.isArray(out.lines) || out.lines.length !== lines.length)) out.lines = lines; // never break the count
  return J({ engine, ...out });
}

function b64(buf) {
  const u = new Uint8Array(buf); let s = '';
  for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000));
  return btoa(s);
}

async function transcribe(req, env) {
  if (!env.AI) return J({ error: 'Workers AI not bound' }, 501);
  const buf = await req.arrayBuffer();
  if (buf.byteLength > 8 * 1024 * 1024) return J({ error: 'audio too large (max 8MB)' }, 413);
  const r = await env.AI.run('@cf/openai/whisper-large-v3-turbo', { audio: b64(buf), language: 'ar', task: 'transcribe', vad_filter: true });
  const segs = (r.segments || []).map(s => ({ start: s.start, end: s.end, text: (s.text || '').trim() }));
  return J({ text: r.text || '', segments: segs });
}


const GH = (env, path, init = {}) => fetch('https://api.github.com/repos/' + (env.GH_REPO || 'mmayod114-bit/dhikra') + path, { ...init, headers: { Authorization: 'Bearer ' + env.GH_TOKEN, 'User-Agent': 'dhikra-montage', Accept: 'application/vnd.github+json', ...(init.headers || {}) } });

async function jobCreate(req, env) {
  if (!env.GH_TOKEN) return J({ error: 'GH_TOKEN غير مضاف في أسرار الـ Worker' }, 501);
  if (!(env.MONTAGE_CODE || env.ACCESS_CODE)) return J({ error: 'أضف سرًّا باسم MONTAGE_CODE أولًا (حماية من إساءة الاستخدام)' }, 403);
  const f = await req.formData(), audio = f.get('audio'), text = String(f.get('text') || '').trim();
  if (!audio || !text) return J({ error: 'الصوت والنص مطلوبان' }, 400);
  const buf = await audio.arrayBuffer(); if (buf.byteLength > 20 * 1024 * 1024) return J({ error: 'الصوت أكبر من 20MB' }, 413);
  const id = 'w' + Date.now().toString(36), put = (name, content) => GH(env, '/contents/web_jobs/' + id + '/' + name, { method: 'PUT', body: JSON.stringify({ message: 'web job ' + id, content, branch: 'main' }) });
  const r1 = await put('audio.mp3', b64(buf)); if (!r1.ok) return J({ error: 'github audio: ' + r1.status }, 502);
  const r2 = await put('text.txt', btoa(String.fromCharCode(...new TextEncoder().encode(text)))); if (!r2.ok) return J({ error: 'github text: ' + r2.status }, 502);
  const look = String(f.get('look') || ''), trans = String(f.get('trans') || ''), o = {}; if (look) o.look = look; if (['few', 'normal', 'many'].includes(trans)) o.trans = trans; if (Object.keys(o).length) await put('opts.json', btoa(JSON.stringify(o)));
  const r3 = await GH(env, '/actions/workflows/web_job.yml/dispatches', { method: 'POST', body: JSON.stringify({ ref: 'main', inputs: { id } }) });
  if (!r3.ok) return J({ error: 'dispatch: ' + r3.status }, 502);
  return J({ id });
}
async function jobStatus(env, id) {
  if (!env.GH_TOKEN) return J({ error: 'GH_TOKEN' }, 501);
  if (!/^w[a-z0-9]{5,12}$/.test(id)) return J({ error: 'bad id' }, 400);
  try {
    const rr = await (await GH(env, '/actions/workflows/web_job.yml/runs?per_page=20')).json();
    const run = (rr.workflow_runs || []).find((x) => x.name === 'web ' + id || x.display_title === 'web ' + id);
    if (run && run.status !== 'completed') {
      const jj = await (await GH(env, '/actions/runs/' + run.id + '/jobs')).json(), steps = ((jj.jobs || [])[0] || {}).steps || [];
      const cur = steps.find((x) => x.status === 'in_progress') || steps.filter((x) => x.status === 'completed').pop() || {};
      return J({ state: 'running', step: cur.name || 'queued', done: steps.filter((x) => x.status === 'completed').length, total: steps.length, started: run.run_started_at || run.created_at });
    }
  } catch (e) { }
  const r = await GH(env, '/contents/status.json?ref=web-' + id, { headers: { Accept: 'application/vnd.github.raw+json' } });
  if (r.status === 404) return J({ state: 'running' });
  if (!r.ok) return J({ error: 'github ' + r.status }, 502);
  return J(await r.json());
}
async function jobResult(env, id) {
  if (!/^w[a-z0-9]{5,12}$/.test(id)) return J({ error: 'bad id' }, 400);
  const r = await GH(env, '/contents/final.mp4?ref=web-' + id, { headers: { Accept: 'application/vnd.github.raw+json' } });
  if (!r.ok) return J({ error: 'not ready' }, 404);
  return new Response(r.body, { headers: { 'content-type': 'video/mp4', 'content-disposition': 'attachment; filename="dhikra_' + id + '.mp4"' } });
}

export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (!u.pathname.startsWith('/api/')) return env.ASSETS.fetch(req);
    if (env.ACCESS_CODE && (req.headers.get('x-code') || u.searchParams.get('code')) !== env.ACCESS_CODE) return J({ error: 'code' }, 401);
    try {
      if (u.pathname === '/api/status') return J({ claude: !!env.ANTHROPIC_API_KEY, workersAI: !!env.AI });
      if (u.pathname === '/api/transcribe' && req.method === 'POST') return await transcribe(req, env);
      if (u.pathname === '/api/ai' && req.method === 'POST') return await ai(req, env);
      if (u.pathname === '/api/job' && req.method === 'POST') return await jobCreate(req, env);
      if (u.pathname === '/api/job') return await jobStatus(env, u.searchParams.get('id') || '');
      if (u.pathname === '/api/result') return await jobResult(env, u.searchParams.get('id') || '');
    } catch (e) { return J({ error: String(e.message || e) }, 500); }
    return J({ error: 'not found' }, 404);
  }
};
