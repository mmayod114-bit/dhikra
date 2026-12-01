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
  else if (env.AI) { txt = await callLlama(env, user); engine = 'workers-ai'; }
  else return J({ error: 'no AI configured' }, 501);
  const m = txt.match(/\{[\s\S]*\}/);
  if (!m) return J({ error: 'AI returned no JSON', raw: txt.slice(0, 300) }, 502);
  let out; try { out = JSON.parse(m[0]); } catch { return J({ error: 'bad JSON from AI' }, 502); }
  if (task !== 'review' && (!Array.isArray(out.lines) || out.lines.length !== lines.length)) out.lines = lines; // never break the count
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

export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (!u.pathname.startsWith('/api/')) return env.ASSETS.fetch(req);
    if (env.ACCESS_CODE && req.headers.get('x-code') !== env.ACCESS_CODE) return J({ error: 'code' }, 401);
    try {
      if (u.pathname === '/api/status') return J({ claude: !!env.ANTHROPIC_API_KEY, workersAI: !!env.AI });
      if (u.pathname === '/api/transcribe' && req.method === 'POST') return await transcribe(req, env);
      if (u.pathname === '/api/ai' && req.method === 'POST') return await ai(req, env);
    } catch (e) { return J({ error: String(e.message || e) }, 500); }
    return J({ error: 'not found' }, 404);
  }
};
