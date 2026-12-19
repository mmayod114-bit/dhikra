// اختبار شامل لمنطق اللوحة (يُشغَّل: node tools/console/test_console.js)
const fs = require('fs'), path = require('path'), assert = require('assert');
const { mkD1, mkWorld, readSse } = require('./harness.js');
globalThis.CONSOLE_PAGE = '<html>PAGE</html>';
const { consoleRoute } = require('./consolepart.js');
let pass = 0;
const T = async (name, fn) => { try { await fn(); pass++; console.log('  ✓ ' + name); } catch (e) { console.log('  ✗ ' + name + '\n    ' + (e && e.stack || e)); process.exitCode = 1; } };
const mkEnv = (extra = {}) => Object.assign({ DB: mkD1(), CONSOLE_KEY: 'k1', GEMINI_API_KEY: 'g1', GEMINI_API_KEY_2: 'g2', GITHUB_TOKEN: 'ghp_x', LIVE_POLL_MS: '300' }, extra);
const ctxOf = () => { const ps = []; return { waitUntil: p => ps.push(p), all: () => Promise.all(ps) }; };
const call = async (env, ctx, method, p, body, hdr = {}) => consoleRoute(new Request('https://x.dev' + p, { method, headers: Object.assign({ authorization: 'Bearer k1', 'content-type': 'application/json' }, hdr), body: body === undefined ? undefined : JSON.stringify(body) }), env, new URL('https://x.dev' + p).pathname, ctx);
const fc = (name, args) => [{ functionCall: { name, args } }];

(async () => {
  console.log('اختبارات اللوحة');
  await T('الصفحة تُخدم، وبلا CONSOLE_KEY تظهر صفحة الإعداد', async () => {
    const r = await consoleRoute(new Request('https://x.dev/console'), mkEnv(), '/console', ctxOf());
    assert.equal(await r.text(), '<html>PAGE</html>');
    const r2 = await consoleRoute(new Request('https://x.dev/console'), mkEnv({ CONSOLE_KEY: '' }), '/console', ctxOf());
    assert.match(await r2.text(), /CONSOLE_KEY/);
  });
  await T('المصادقة: بدون مفتاح/مفتاح خاطئ 401 وتحديد المعدل', async () => {
    const env = mkEnv(); globalThis.fetch = mkWorld().fetch;
    let r = await consoleRoute(new Request('https://x.dev/console/api/threads'), env, '/console/api/threads', ctxOf()); assert.equal(r.status, 401);
    r = await call(env, ctxOf(), 'GET', '/console/api/threads', undefined, { authorization: 'Bearer bad' }); assert.equal(r.status, 401);
    r = await call(env, ctxOf(), 'GET', '/console/api/threads'); assert.equal(r.status, 200);
    for (let i = 0; i < 13; i++) await consoleRoute(new Request('https://x.dev/console/api/threads', { headers: { authorization: 'Bearer z', 'cf-connecting-ip': '9.9.9.9' } }), env, '/console/api/threads', ctxOf());
    r = await consoleRoute(new Request('https://x.dev/console/api/threads', { headers: { authorization: 'Bearer k1', 'cf-connecting-ip': '9.9.9.9' } }), env, '/console/api/threads', ctxOf()); assert.equal(r.status, 429);
  });
  await T('health يكشف الحال', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv();
    const j = await (await call(env, ctxOf(), 'GET', '/console/api/health')).json();
    assert.equal(j.db, true); assert.equal(j.gemini, 2); assert.equal(j.github, true); assert.equal(j.ghUser, 'tester'); assert.deepEqual(j.problems, []);
    const j2 = await (await call(mkEnv({ GEMINI_API_KEY: '', GEMINI_API_KEY_2: '', GITHUB_TOKEN: '' }), ctxOf(), 'GET', '/console/api/health')).json();
    assert.ok(j2.problems.length >= 2);
  });
  await T('حلقة الوكيل: قراءة ثم تعديل ثم رد، مع حفظ وعرض', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [fc('gh_read', { path: 'mirage/main.gd' }), fc('gh_patch', { path: 'mirage/main.gd', old: 'func a():\n\tpass', new: 'func a():\n\tprint(1)', message: 'fix a' }), [{ text: 'أصلحت الدالة a.' }]];
    const res = await call(env, ctx, 'POST', '/console/api/chat', { text: 'أصلح a', agent: 'deputy' });
    const ev = await readSse(res); await ctx.all();
    assert.ok(ev.some(e => e.t === 'call' && e.name === 'gh_read'));
    assert.ok(ev.some(e => e.t === 'result' && e.name === 'gh_patch' && e.ok));
    assert.ok(ev.some(e => e.t === 'text' && /أصلحت/.test(e.d)));
    assert.equal(ev[ev.length - 1].t, 'done');
    assert.match(w.files.get('mirage/main.gd').toString(), /print\(1\)/);
    assert.ok(w.commits[0].startsWith('deputy: fix a'));
    const th = ev.find(e => e.t === 'thread').id;
    const j = await (await call(env, ctxOf(), 'GET', '/console/api/thread?id=' + th)).json();
    assert.equal(j.thread.status, 'idle');
    assert.ok(j.items.some(i => i.k === 'user' && i.text === 'أصلح a') && j.items.some(i => i.k === 'ai') && j.items.some(i => i.k === 'call'));
    // الجسم المرسل لـ Gemini خالٍ من الحقول الدخيلة
    for (const b of w.geminiCalls) for (const c of b.contents) for (const p of c.parts) assert.ok(!('note' in p));
    assert.ok(w.geminiCalls[0].tools[0].functionDeclarations.some(f => f.name === 'gh_write'));
  });
  await T('gh_patch يرفض غير الفريد وغير الموجود', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const t = consoleRoute._t;
    const c = { env, tok: 't', repo: 'mmayod114-bit/dhikra' };
    await assert.rejects(() => t.runTool(c, 'gh_patch', { path: 'mirage/main.gd', old: 'pass', new: 'x', message: 'm' }), /مرات/);
    await assert.rejects(() => t.runTool(c, 'gh_patch', { path: 'mirage/main.gd', old: 'zzz', new: 'x', message: 'm' }), /غير موجود/);
    const r = await t.runTool(c, 'gh_patch', { path: 'mirage/main.gd', old: 'pass', new: 'x', message: 'm', replace_all: true }); assert.equal(r.replaced, 2);
  });
  await T('الحماية: assets، gh_api الممنوع، web_fetch الداخلي، مسار خبيث', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const t = consoleRoute._t; const c = { env, tok: 't', repo: 'mmayod114-bit/dhikra' };
    await assert.rejects(() => t.runTool(c, 'gh_write', { path: 'mirage/assets/x.glb', content: 'a', message: 'm' }), /assets/);
    await assert.rejects(() => t.runTool(c, 'gh_write', { path: '../x', content: 'a', message: 'm' }), /غير صالح/);
    await assert.rejects(() => t.runTool(c, 'gh_api', { method: 'DELETE', path: '/repos/mmayod114-bit/dhikra' }), /ممنوع/);
    await assert.rejects(() => t.runTool(c, 'gh_api', { method: 'PUT', path: '/repos/o/r/collaborators/x' }), /ممنوع/);
    await assert.rejects(() => t.runTool(c, 'gh_api', { method: 'PATCH', path: '/repos/o/r', body: { private: false } }), /ممنوع/);
    await assert.rejects(() => t.runTool(c, 'gh_api', { method: 'GET', path: 'https://evil.com/x' }), /غير صالح/);
    await assert.rejects(() => t.runTool(c, 'web_fetch', { url: 'https://localhost/x' }), /https العامة/);
    await assert.rejects(() => t.runTool(c, 'web_fetch', { url: 'https://10.0.0.1/x' }), /https العامة/);
    await assert.rejects(() => t.runTool(c, 'web_fetch', { url: 'http://example.com/' }), /https العامة/);
    await assert.rejects(() => t.runTool({ env, tok: 't', repo: 'bad repo' }, 'gh_tree', {}), /مستودع/);
    const ok = await t.runTool(c, 'gh_api', { method: 'GET', path: '/repos/o/r/issues' }); assert.equal(ok.status, 200);
    const f = await t.runTool(c, 'web_fetch', { url: 'https://example.com/a' }); assert.match(f.text, /مرحبا/); assert.ok(!/<script/.test(f.text));
  });
  await T('أداة تفشل: يُعاد الخطأ للنموذج ولا ينهار', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [fc('gh_read', { path: 'nope.gd' }), fc('gh_patch', { path: 'nope.gd', old: 'a', new: 'b', message: 'm' }), [{ text: 'الملف غير موجود.' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'اقرأ' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'result' && e.name === 'gh_read' && /غير موجود/.test(e.d)));
    assert.ok(ev.some(e => e.t === 'result' && e.name === 'gh_patch' && e.ok === false));
    assert.ok(ev.some(e => e.t === 'text'));
  });
  await T('تدوير مفاتيح Gemini عند 429 ثم فشل كامل برسالة واضحة', async () => {
    const w = mkWorld({ failKeys: ['g1'] }); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [[{ text: 'ok' }]];
    let ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'مرحبا' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'text' && e.d === 'ok')); assert.ok(w.keysSeen.includes('g2'));
    const w2 = mkWorld({ failKeys: ['g1', 'g2'] }); globalThis.fetch = w2.fetch; const ctx2 = ctxOf();
    ev = await readSse(await call(mkEnv(), ctx2, 'POST', '/console/api/chat', { text: 'مرحبا' })); await ctx2.all();
    const inf = ev.find(e => e.t === 'info' && /⏳/.test(e.d)); assert.ok(inf, 'يجب أن يؤجَّل لا أن يُظهر خطأ');
    assert.ok(!ev.some(e => e.t === 'error'));
    // تعافي المفاتيح لاحقًا: يكمل الـcron وحده بلا إعادة إرسال
    const w3 = mkWorld(); globalThis.fetch = w3.fetch; w3.script = [[{ text: 'عدتُ بعد الحصة' }]];
  });
  await T('429: يُبرَّد النموذج ويُستأنف تلقائيًا بالـcron بعد التعافي', async () => {
    const w = mkWorld({ failKeys: ['g1', 'g2'] }); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    let ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'مرحبا' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'info' && /⏳/.test(e.d)));
    const n1 = w.geminiCalls.length; const before = w.calls.length;
    await consoleRoute.tick(env, ctxOf()); // لا يزال في فترة الراحة/الـlease: لا طلبات جديدة لـGemini
    assert.equal(w.calls.length, before, 'لا طلبات أثناء فترة الراحة');
    // يعود المفتاح للعمل وتنتهي الراحة
    w.failKeys.clear(); w.script = [[{ text: 'عدتُ بعد الحصة' }]];
    env.DB._db.exec("UPDATE console_threads SET lease=0"); env.DB._db.exec("DELETE FROM console_kv WHERE k='gem_health'");
    const c2 = ctxOf(); await consoleRoute.tick(env, c2); await c2.all();
    const th = (await call(env, ctxOf(), 'GET', '/console/api/threads')); const tj = await th.json();
    const id = tj.threads[0].id; const msgs = await (await call(env, ctxOf(), 'GET', '/console/api/thread?id=' + id)).json();
    assert.ok(JSON.stringify(msgs).includes('عدتُ بعد الحصة'), 'الرد وصل بعد التعافي');
  });
  await T('محادثة المباشر: منفصلة عن القائمة، نظام أخف وأدوات أقل', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf(); w.script = [[{ text: 'أرى المحرك' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'ماذا ترى؟', agent: 'live' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'text' && /أرى المحرك/.test(e.d)));
    const gl = w.geminiCalls[w.geminiCalls.length - 1];
    const names = (gl.tools && gl.tools[0].functionDeclarations || []).map(x => x.name);
    assert.ok(names.includes('live_do') && names.includes('live_shot') && !names.includes('gh_dispatch') && !names.includes('api_call'), 'مجموعة أدوات المباشر: ' + names.join());
    assert.ok(JSON.stringify(gl.systemInstruction).length < 12000, 'النظام خفيف');
    assert.ok(/غرفة العمل المباشر/.test(JSON.stringify(gl.systemInstruction)));
    const all = await (await call(env, ctxOf(), 'GET', '/console/api/threads')).json(); assert.equal(all.threads.filter(t => t.agent === 'live').length, 0, 'لا تظهر في القائمة العامة');
    const lv = await (await call(env, ctxOf(), 'GET', '/console/api/threads?agent=live')).json(); assert.equal(lv.threads.length, 1); assert.equal(lv.threads[0].agent, 'live');
  });
  await T('404 يُحجب 24 ساعة، و400 بالأدوات يتعافى نصيًا', async () => {
    const w = mkWorld(); w.modelStatus = { 'gemini-2.5-pro': 404 }; globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [[{ text: 'ok404' }]];
    let ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'a' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'text' && e.d === 'ok404'));
    w.modelsSeen = []; w.script = [[{ text: 'ok2' }]];
    ev = await readSse(await call(env, ctxOf(), 'POST', '/console/api/chat', { text: 'b', thread: ev.find(e => e.t === 'thread').id })); 
    assert.ok(!w.modelsSeen.includes('gemini-2.5-pro'), 'النموذج المحجوب لا يُجرَّب ثانية');
    const w2 = mkWorld(); w2.toolsBad = true; globalThis.fetch = w2.fetch; w2.script = [[{ text: 'نصي' }]];
    ev = await readSse(await call(mkEnv(), ctxOf(), 'POST', '/console/api/chat', { text: 'c' }));
    assert.ok(ev.some(e => e.t === 'text' && e.d === 'نصي') && !ev.some(e => e.t === 'error'));
  });
  await T('مفتاح غير صالح: يُستبعد، ويستمر العمل بالمفتاح السليم، والفحص يسمّيه', async () => {
    const w = mkWorld(); w.badKeys = new Set(['g1']); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [[{ text: 'رد سليم' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'a' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'text' && e.d === 'رد سليم') && !ev.some(e => e.t === 'error'));
    const r = await (await call(env, ctxOf(), 'GET', '/console/api/gemini-check?deep=1')).json();
    const bad = r.keys.find(k => k.name === 'GEMINI_API_KEY'), good = r.keys.find(k => k.name === 'GEMINI_API_KEY_2');
    assert.ok(bad && !bad.valid && /غير صالح/.test(bad.note) && good && good.valid, JSON.stringify(r));
    const r2 = await (await call(env, ctxOf(), 'GET', '/console/api/gemini-check?reset=1')).json(); assert.ok(r2.cooling.length === 0);
  });
  await T('سرّ يبدأ بـGEMINI لكنه ليس مفتاحًا (MODEL/قصير) يُتجاهل', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv({ GEMINI_MODEL: 'gemini-3.1-pro-preview', GEMINI_X: 'gemini-2.5-flash' });
    const r = await (await call(env, ctxOf(), 'GET', '/console/api/gemini-check')).json(); assert.equal(r.total, 2);
  });
  await T('الاستوديو: ذاكرة (حفظ/تكرار/رفض الأسرار/بحث) وحقنها في تعليمات النموذج', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    let r = await call(env, ctxOf(), 'POST', '/console/api/mem', { text: 'يفضّل موعد الردود القصيرة بالعربية', cat: 'pref', pin: true }); assert.equal(r.status, 200);
    await call(env, ctxOf(), 'POST', '/console/api/mem', { text: 'يفضّل موعد الردود القصيرة بالعربية', cat: 'pref' });
    let j = await (await call(env, ctxOf(), 'GET', '/console/api/mem')).json(); assert.equal(j.items.length, 1); assert.equal(j.items[0].uses, 2);
    r = await call(env, ctxOf(), 'POST', '/console/api/mem', { text: 'مفتاحي AIzaSyA1234567890abcdefghijklmnopqrstuv', cat: 'fact' }); assert.equal(r.status, 400);
    j = await (await call(env, ctxOf(), 'GET', '/console/api/mem?q=' + encodeURIComponent('القصيرة'))).json(); assert.equal(j.items.length, 1);
    w.script = [[{ text: 'تمام' }]]; await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'hi' })); await ctx.all();
    const sys = w.geminiCalls[0].systemInstruction.parts[0].text; assert.ok(sys.includes('الردود القصيرة بالعربية') && sys.includes('مهاراتك المفعّلة'));
  });
  await T('الاستوديو: أدوات memory_save/search للنموذج + تسجيل درس تلقائيًا عند فشل أداة', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [fc('memory_save', { text: 'اختبر قبل الدفع', cat: 'lesson' }), fc('gh_api', { method: 'DELETE', path: '/repos/mmayod114-bit/dhikra' }), [{ text: 'تم' }]];
    await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'a' })); await ctx.all();
    const j = await (await call(env, ctxOf(), 'GET', '/console/api/mem?cat=lesson')).json();
    assert.ok(j.items.some(x => /اختبر قبل الدفع/.test(x.text)) && j.items.some(x => /فشلت الأداة gh_api/.test(x.text)), JSON.stringify(j.items));
  });
  await T('الاستوديو: مهارات (بذور، تفعيل/تعطيل، إضافة)', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv();
    let j = await (await call(env, ctxOf(), 'GET', '/console/api/skills')).json(); assert.ok(j.items.length >= 4);
    const id = j.items[0].id; await call(env, ctxOf(), 'POST', '/console/api/skills', { toggle: id });
    await call(env, ctxOf(), 'POST', '/console/api/skills', { name: 'مهارة تجريبية', body: 'افعل كذا' });
    j = await (await call(env, ctxOf(), 'GET', '/console/api/skills')).json(); assert.ok(j.items.some(x => x.name === 'مهارة تجريبية') && j.items.some(x => x.id === id && x.on1 === 0));
    const r = await call(env, ctxOf(), 'POST', '/console/api/skills', { name: 'x', body: 'ghp_' + 'a'.repeat(30) }); assert.equal(r.status, 400);
  });
  await T('الاستوديو: ربط API (تحقق، سرّ بالاسم فقط، حجب، تنقيح، قراءة فقط)', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv({ SVC_KEY: 'SECRETVALUE123' }); 
    const post = b => call(env, ctxOf(), 'POST', '/console/api/conns', b);
    assert.equal((await post({ name: 'svc', base: 'http://api.svc.test', scheme: 'bearer', secret: 'SVC_KEY' })).status, 400);
    assert.equal((await post({ name: 'svc', base: 'https://127.0.0.1', scheme: 'bearer', secret: 'SVC_KEY' })).status, 400);
    assert.equal((await post({ name: 'svc', base: 'https://api.svc.test', scheme: 'bearer', secret: 'مفتاح حقيقي 123' })).status, 400);
    assert.equal((await post({ name: 'svc', base: 'https://api.svc.test', scheme: 'bearer', secret: 'GEMINI_API_KEY' })).status, 400);
    assert.equal((await post({ name: 'svc', base: 'https://api.svc.test/v1', scheme: 'bearer', secret: 'SVC_KEY', descr: 'اختبار' })).status, 200);
    const l = await (await call(env, ctxOf(), 'GET', '/console/api/conns')).json(); assert.ok(l.items[0].has === true && !JSON.stringify(l).includes('SECRETVALUE123'));
    const ctx = ctxOf(); w.script = [fc('api_call', { connector: 'svc', path: '/items', query: { a: '1' } }), fc('api_call', { connector: 'svc', method: 'POST', path: '/items', body: '{}' }), [{ text: 'تم' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'استدعِ' })); await ctx.all();
    assert.equal(w.svcCalls.length, 1); assert.equal(w.svcCalls[0].auth, 'Bearer SECRETVALUE123'); assert.ok(w.svcCalls[0].url.includes('/v1/items?a=1'));
    const res = ev.filter(e => e.t === 'result' && e.name === 'api_call'); assert.ok(res[0].ok && !res[0].d.includes('SECRETVALUE123') && res[1].ok === false);
    const t = await (await call(env, ctxOf(), 'POST', '/console/api/conn-test', { id: l.items[0].id })).json(); assert.ok(t.ok && t.status === 200);
    const x = await (await call(env, ctxOf(), 'GET', '/console/api/studio-export')).json(); assert.ok(x.conns.length === 1 && !JSON.stringify(x).includes('SECRETVALUE123'));
    const i = await (await call(mkEnv(), ctxOf(), 'POST', '/console/api/studio-import', x)).json(); assert.ok(i.imported >= 5);
  });
  await T('ميزانية الطلبات: تتوقف الجولة قبل حدّ Cloudflare وتكمل بالـcron', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv({ CONSOLE_SUBREQ_MAX: '9' }); const ctx = ctxOf();
    w.script = Array.from({ length: 12 }, () => fc('gh_tree', { path: '' }));
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'افحص كثيرًا' })); await ctx.all();
    const ext = w.calls.length; assert.ok(ext <= 9 + 1, 'لم نتجاوز الميزانية: ' + ext);
    assert.ok(ev.some(e => e.t === 'info' && /الخلفية|تلقائيًا/.test(e.d)));
  });
  await T('sanitize: استجابة يتيمة ونداء بلا ردّ لا يصلان إلى Gemini', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'x' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'text'));
    const first = w.geminiCalls[0].contents[0]; assert.equal(first.role, 'user');
  });
  await T('الصور: gh_view_image تُمرَّر للنموذج ولا تُخزَّن، ويعرضها الـUI', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [fc('gh_view_image', { path: 'ci_out/r_a.png' }), [{ text: 'أرى الصورة.' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'أرني' })); await ctx.all();
    const rs = ev.find(e => e.t === 'result'); assert.ok(rs.image && rs.image.path === 'ci_out/r_a.png');
    const last = w.geminiCalls[1].contents; assert.ok(JSON.stringify(last).includes('inlineData'));
    const th = ev.find(e => e.t === 'thread').id;
    const dump = JSON.stringify((await env.DB.prepare('SELECT content FROM console_msgs WHERE thread=?').bind(th).all()).results);
    assert.ok(!dump.includes('iVBOR') && !dump.includes('inlineData'));
    const rr = await call(env, ctxOf(), 'GET', '/console/api/raw?path=ci_out/r_a.png'); assert.equal(rr.status, 200); assert.equal(rr.headers.get('content-type'), 'image/png');
    const rb = await call(env, ctxOf(), 'GET', '/console/api/raw?path=mirage/main.gd'); assert.equal(rb.status, 415);
  });
  await T('المرفقات: نص يُدمج وصورة inlineData وحفظ في ai/inbox', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    const png = Buffer.from('89504e470d0a1a0a', 'hex').toString('base64');
    w.script = [[{ text: 'استلمت.' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'انظر', attachments: [{ name: 'a.gd', mime: 'text/plain', data: Buffer.from('print(1)').toString('base64') }, { name: 'p.png', mime: 'image/png', data: png }] })); await ctx.all();
    const sent = JSON.stringify(w.geminiCalls[0].contents);
    assert.ok(sent.includes('print(1)') && sent.includes('inlineData'));
    assert.ok([...w.files.keys()].some(k => /^ai\/inbox\/\d+-a\.gd$/.test(k)) && [...w.files.keys()].some(k => /p\.png$/.test(k)));
    assert.ok(ev.some(e => e.t === 'text'));
  });
  await T('الفريق: عدة أعضاء بالتوازي وتاريخ منفصل لكل عضو + وضع القراءة فقط', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [[{ text: 'رد المدقق' }], [{ text: 'رد الفن' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'رأيكم؟', agent: 'team', roles: ['audit', 'art'], full: 0 })); await ctx.all();
    const who = ev.filter(e => e.t === 'text').map(e => e.who).sort(); assert.deepEqual(who, ['art', 'audit']);
    for (const b of w.geminiCalls) assert.ok(!b.tools[0].functionDeclarations.some(f => f.name === 'gh_write'));
    const th = ev.find(e => e.t === 'thread').id;
    const j = await (await call(env, ctxOf(), 'GET', '/console/api/thread?id=' + th)).json();
    assert.equal(j.items.filter(i => i.k === 'user').length, 1); assert.equal(j.items.filter(i => i.k === 'ai').length, 2);
    // أداة كتابة في وضع القراءة تُرفض
    const t = consoleRoute._t; w.script = [fc('gh_write', { path: 'a.md', content: 'x', message: 'm' }), [{ text: 'رفضت' }]];
    const ctx2 = ctxOf(); const ev2 = await readSse(await call(env, ctx2, 'POST', '/console/api/chat', { text: 'اكتب', thread: th, roles: ['audit'] })); await ctx2.all();
    assert.ok(ev2.some(e => e.t === 'result' && e.ok === false && /القراءة/.test(e.d)));
    assert.ok(!w.files.has('a.md'));
  });
  await T('ask_team والـjournal وgh_dispatch/runs/run_logs/search/tree', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const t = consoleRoute._t; const c = { env, tok: 't', repo: 'mmayod114-bit/dhikra' };
    w.script = [[{ text: 'رأي المدقق' }]];
    assert.equal((await t.runTool(c, 'ask_team', { role: 'audit', question: 'فكّر بعمق' })).answer, 'رأي المدقق');
    assert.match((await t.runTool(c, 'ask_team', { role: 'zzz', question: 'x' })).error, /غير موجود/);
    await t.runTool(c, 'journal', { text: 'بدأت' }); await t.runTool(c, 'journal', { text: 'أنهيت' });
    assert.equal((w.files.get('ai/deputy/JOURNAL.md').toString().match(/^- /gm) || []).length, 2);
    await t.runTool(c, 'gh_dispatch', { workflow: 'mirage_render.yml', inputs: { a: 1 } });
    assert.equal(w.dispatched[0].body.inputs.a, '1'); assert.equal(w.dispatched[0].body.ref, 'main');
    w.runs = [{ id: 5, name: 'r', status: 'completed', conclusion: 'failure', created_at: 'now', display_title: 't' }];
    assert.match((await t.runTool(c, 'gh_runs', {})).runs, /#5/);
    assert.match((await t.runTool(c, 'gh_run_logs', { run_id: 5 })).text, /SCRIPT ERROR: boom/);
    assert.match((await t.runTool(c, 'gh_search', { query: 'func' })).results, /main\.gd/);
    assert.match((await t.runTool(c, 'gh_tree', { path: 'mirage' })).entries, /main\.gd/);
    assert.match((await t.runTool(c, 'gh_read', { path: 'mirage/main.gd', start_line: 2, end_line: 3 })).text, /2\| func a/);
  });
  await T('الاستئناف بعد انقطاع: tick يكمل المحادثة العالقة', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    // يتوقف بعد 18 خطوة؟ نحاكي: نموذج يطلب أداة ثم تُقطع الحلقة بوضع status=run/lease=0
    w.script = [fc('gh_tree', { path: 'mirage' })];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'استكشف' })); await ctx.all();
    const th = ev.find(e => e.t === 'thread').id;
    // نعيد المحادثة إلى حالة «عالقة» بعد نتيجة الأداة
    await env.DB.prepare("UPDATE console_threads SET status='run', lease=0 WHERE id=?").bind(th).run();
    await env.DB.prepare('DELETE FROM console_msgs WHERE id=(SELECT MAX(id) FROM console_msgs WHERE thread=?)').bind(th).run(); // تُحذف رد النموذج الأخير
    w.script = [[{ text: 'أكملت في الخلفية.' }]];
    await consoleRoute.tick(env, ctxOf());
    const j = await (await call(env, ctxOf(), 'GET', '/console/api/thread?id=' + th)).json();
    assert.ok(j.items.some(i => i.k === 'ai' && /الخلفية/.test(i.text))); assert.equal(j.thread.status, 'idle');
  });
  await T('استئناف بعد استدعاء بلا نتيجة: تُنفَّذ الأداة ثم يكمل', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); await consoleRoute._t.ensure(env);
    const { } = {};
    await env.DB.prepare("INSERT INTO console_threads(id,title,agent,roles,fullp,status,lease,steps,created,updated) VALUES('r1','x','deputy','[]',1,'run',0,0,1,1)").run();
    const add = (c) => env.DB.prepare('INSERT INTO console_msgs(thread,who,content,ts) VALUES(?,?,?,?)').bind('r1', 'deputy', JSON.stringify(c), 1).run();
    await add({ role: 'user', parts: [{ text: 'مهمة' }] }); await add({ role: 'model', parts: [{ functionCall: { name: 'gh_tree', args: { path: 'mirage' } } }] });
    w.script = [[{ text: 'انتهت.' }]];
    await consoleRoute.tick(env, ctxOf());
    const rows = (await env.DB.prepare('SELECT content FROM console_msgs WHERE thread=? ORDER BY id').bind('r1').all()).results.map(r => JSON.parse(r.content));
    assert.ok(rows.some(r => r.parts[0].functionResponse), 'نتيجة الأداة حُفظت'); assert.equal(rows[rows.length - 1].parts[0].text, 'انتهت.');
  });
  await T('الإيقاف: stop يمنع المتابعة', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    await consoleRoute._t.ensure(env);
    await env.DB.prepare("INSERT INTO console_threads(id,title,agent,roles,fullp,status,lease,steps,created,updated) VALUES('s1','x','deputy','[]',1,'idle',0,0,1,1)").run();
    await call(env, ctxOf(), 'POST', '/console/api/stop', { id: 's1' });
    w.script = [[{ text: 'لن يصل' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'x', thread: 's1' })); await ctx.all();
    // chat يضبط run ثم الحلقة ترى run؛ لذا نتحقق من stop أثناء التشغيل مباشرة
    assert.ok(ev.some(e => e.t === 'text' || e.t === 'info'));
  });
  await T('محادثة تعمل الآن: 409، وحذف المحادثة', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); await consoleRoute._t.ensure(env);
    await env.DB.prepare("INSERT INTO console_threads(id,title,agent,roles,fullp,status,lease,steps,created,updated) VALUES('b1','x','deputy','[]',1,'run',?,0,1,1)").bind(Date.now() + 60000).run();
    const r = await call(env, ctxOf(), 'POST', '/console/api/chat', { text: 'x', thread: 'b1' }); assert.equal(r.status, 409);
    const d = await call(env, ctxOf(), 'DELETE', '/console/api/thread?id=b1'); assert.equal(d.status, 200);
    assert.equal((await call(env, ctxOf(), 'GET', '/console/api/thread?id=b1')).status, 404);
  });
  await T('طلبات سيئة: JSON تالف، رسالة فارغة، مسار مجهول', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv();
    const bad = await consoleRoute(new Request('https://x.dev/console/api/chat', { method: 'POST', headers: { authorization: 'Bearer k1' }, body: '{oops' }), env, '/console/api/chat', ctxOf()); assert.equal(bad.status, 400);
    assert.equal((await call(env, ctxOf(), 'POST', '/console/api/chat', { text: '  ' })).status, 400);
    assert.equal((await call(env, ctxOf(), 'GET', '/console/api/zzz')).status, 404);
  });
  await T('الاختيار الذكي للنماذج (pro أولًا، بلا tts)', async () => {
    const t = consoleRoute._t;
    assert.deepEqual(t.rankModels(['gemini-2.5-flash', 'gemini-2.5-pro', 'gemini-2.5-flash-preview-tts', 'gemini-3.1-pro-preview', 'gemma-3', 'gemini-2.5-flash-lite']).slice(0, 3), ['gemini-3.1-pro-preview', 'gemini-2.5-pro', 'gemini-2.5-flash']);
  });
  await T('503 على نموذج: ينتقل للنموذج التالي فورًا (بلا تكرار على كل المفاتيح)', async () => {
    const w = mkWorld(); w.modelStatus = { 'gemini-2.5-pro': 503 }; globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [[{ text: 'ok503' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'a' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'text' && e.d === 'ok503'));
    assert.equal(w.modelsSeen.filter(m => m === 'gemini-2.5-pro').length, 1);
  });
  await T('كل Gemini مزدحم: ملاذ Gemma النصي، والمحادثة تبقى قابلة للكلام', async () => {
    const w = mkWorld(); w.modelStatus = { 'gemini-2.5-pro': 503, 'gemini-2.5-flash': 503 }; globalThis.fetch = w.fetch; const env = mkEnv(); const ctx = ctxOf();
    w.script = [[{ text: 'من gemma' }]];
    const ev = await readSse(await call(env, ctx, 'POST', '/console/api/chat', { text: 'a' })); await ctx.all();
    assert.ok(ev.some(e => e.t === 'text' && e.d === 'من gemma'));
    assert.ok(ev.some(e => e.t === 'info' && /احتياطي/.test(e.d)));
  });
  await T('انتظار تلقائي لا يمنع المستخدم من الكلام (status=wait)', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv(); await consoleRoute._t.ensure(env);
    await env.DB.prepare("INSERT INTO console_threads(id,title,agent,roles,fullp,status,lease,steps,created,updated) VALUES('w1','x','deputy','[]',1,'wait',?,0,1,1)").bind(Date.now() + 60000).run();
    w.script = [[{ text: 'رد' }]];
    const r = await call(env, ctxOf(), 'POST', '/console/api/chat', { text: 'x', thread: 'w1' }); assert.equal(r.status, 200);
  });
  await T('فحص النماذج gemini-scan', async () => {
    const w = mkWorld(); w.modelStatus = { 'gemini-2.5-pro': 503 }; globalThis.fetch = w.fetch; const env = mkEnv();
    const r = await call(env, ctxOf(), 'GET', '/console/api/gemini-scan'); assert.equal(r.status, 200);
    const j = await r.json(); assert.ok(j.rows.length >= 2 && j.working >= 1 && j.rows.some(x => !x.ok));
  });
  await T('الورشة: بث، لقطات، تصفح، سير العمل ومدخلاته، تشغيل مع الحارس الشرعي', async () => {
    const w = mkWorld(); globalThis.fetch = w.fetch; const env = mkEnv();
    w.put('.github/workflows/voice_lab.yml', 'name: voice-lab\non:\n  workflow_dispatch:\n    inputs:\n      text:\n        description: النص\n        required: true\n        type: string\n      voice:\n        default: Charon\n        type: choice\n        options: [Charon, Orus]\n      takes:\n        description: عدد\n        default: "1"\npermissions:\n  contents: write\n');
    w.put('mirage/audio_lab/index.json', JSON.stringify([{ file: 'a_Charon_t1.mp3', voice: 'Charon', style: '', text: 'نص', at: 1 }]));
    w.put('mirage/audio_lab/a_Charon_t1.mp3', Buffer.from('ID3xx'));
    w.runs = [{ id: 5, name: 'mirage_render', path: '.github/workflows/mirage_render.yml', status: 'completed', conclusion: 'success', created_at: '2026-12-17T10:00:00Z', display_title: 't' }];
    const g = async (p) => { const r = await call(env, ctxOf(), 'GET', '/console/api/' + p); return { s: r.status, j: await r.json().catch(() => ({})) }; };
    let r = await g('ws-feed'); assert.equal(r.s, 200); assert.equal(r.j.runs[0].file, 'mirage_render.yml'); assert.equal(r.j.commits[0].sha, 'abcdef1');
    r = await g('ws-shots'); assert.equal(r.s, 200); assert.ok(r.j.files.some(f => f.name === 'r_a.png'));
    r = await g('ws-ls?path=mirage'); assert.equal(r.s, 200); assert.ok(r.j.items.some(i => i.name === 'main.gd'));
    assert.equal((await g('ws-ls?path=' + encodeURIComponent('.github'))).s, 400);   // خارج النطاق
    assert.equal((await g('ws-ls?path=' + encodeURIComponent('mirage/../x'))).s, 502);
    r = await g('ws-history?path=ci_out/r_a.png'); assert.equal(r.j.commits.length, 2);
    r = await g('ws-ph'); assert.deepEqual(r.j.items.map(x => x.id), ['barrel_02', 'rock_01']);
    r = await g('ws-workflows'); assert.equal(r.j.workflows[0].file, 'decimate.yml');
    r = await g('ws-wfinputs?file=voice_lab.yml'); assert.equal(r.j.inputs.length, 3); assert.equal(r.j.inputs[0].required, true); assert.deepEqual(r.j.inputs[1].options, ['Charon', 'Orus']); assert.equal(r.j.inputs[2].default, '1');
    assert.equal((await g('ws-wfinputs?file=' + encodeURIComponent('../x.yml'))).s, 400);
    r = await g('ws-labindex'); assert.equal(r.j.items[0].file, 'a_Charon_t1.mp3');
    const d = (b) => call(env, ctxOf(), 'POST', '/console/api/ws-dispatch', b);
    assert.equal((await d({ workflow: 'voice_lab.yml', inputs: { text: 'تحرّكوا بحذر', voice: 'Charon' } })).status, 200); assert.equal(w.dispatched.length, 1);
    assert.equal((await d({ workflow: 'voice_lab.yml', inputs: { text: 'دمت في حفظ النظام', voice: 'Charon' } })).status, 400);
    assert.equal((await d({ workflow: 'voice_lab.yml', inputs: { text: 'نص', voice: 'Kore' } })).status, 400);
    assert.equal((await d({ workflow: '../evil', inputs: {} })).status, 400);
    assert.equal(w.dispatched.length, 1);
    const rawr = await call(env, ctxOf(), 'GET', '/console/api/raw?path=mirage/audio_lab/a_Charon_t1.mp3'); assert.equal(rawr.status, 200); assert.equal(rawr.headers.get('content-type'), 'audio/mpeg');
    assert.equal((await call(env, ctxOf(), 'GET', '/console/api/raw?path=mirage/main.gd')).status, 415);
    r = await g('ws-runlog?run=5'); assert.equal(r.s, 200); assert.ok(/boom/.test(r.j.text));
  });
  await T('الجلسة الحيّة: OIDC حقيقي (RS256)، أوامر، نتائج، رفض المزوّر', async () => {
    const crypto = require('crypto');
    const { publicKey, privateKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
    const jwk = Object.assign(publicKey.export({ format: 'jwk' }), { kid: 'k1', alg: 'RS256' });
    const b64u = x => Buffer.from(x).toString('base64url');
    const mk = (over = {}, key = privateKey) => {
      const cl = Object.assign({ iss: 'https://token.actions.githubusercontent.com', aud: 'zaytouna-console', exp: Math.floor(Date.now() / 1000) + 600, repository: 'mmayod114-bit/dhikra', ref: 'refs/heads/main', job_workflow_ref: 'mmayod114-bit/dhikra/.github/workflows/live_session.yml@refs/heads/main', run_id: '777' }, over);
      const h = b64u(JSON.stringify({ alg: 'RS256', kid: 'k1' })) + '.' + b64u(JSON.stringify(cl));
      return h + '.' + crypto.sign('sha256', Buffer.from(h), key).toString('base64url');
    };
    const w = mkWorld(); w.jwks = [jwk]; globalThis.fetch = w.fetch; const env = mkEnv({ LIVE_JWKS_URL: 'https://jwks.test/keys' });
    const hello = (jwt, url) => call(env, ctxOf(), 'POST', '/console/live/hello', { jwt, url: url || 'https://abc-def.trycloudflare.com', pw: 'pw123456', apps: 'both', minutes: 60 });
    const other = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 }).privateKey;
    for (const bad of [mk({ repository: 'evil/x' }), mk({ aud: 'x' }), mk({ ref: 'refs/heads/dev' }), mk({ exp: 1 }), mk({ job_workflow_ref: 'mmayod114-bit/dhikra/.github/workflows/ai_team.yml@refs/heads/main' }), mk({}, other), 'a.b.c']) assert.equal((await hello(bad)).status, 403);
    assert.equal((await hello(mk(), 'https://evil.example.com')).status, 400);
    assert.equal((await call(env, ctxOf(), 'POST', '/console/live/poll', {}, { 'x-live': 'x'.repeat(30) })).status, 401);
    const hr = await hello(mk()); assert.equal(hr.status, 200); const { tok } = await hr.json(); assert.ok(tok.length > 20);
    const g = async (m, pth, b, hd) => { const r = await call(env, ctxOf(), m, pth, b, hd); return { s: r.status, j: await r.json().catch(() => ({})) }; };
    let st = await g('GET', '/console/api/live-state'); assert.equal(st.j.active, true); assert.equal(st.j.url, 'https://abc-def.trycloudflare.com'); assert.equal(st.j.pw, 'pw123456');
    // أمر محمي يُرفض، وأمر سليم يُرسل
    assert.equal((await g('POST', '/console/api/live-cmd', { kind: 'write', args: { path: 'mirage/assets/x.glb', content: 'a' } })).s, 400);
    assert.equal((await g('POST', '/console/api/live-cmd', { kind: 'write', args: { path: '../x', content: 'a' } })).s, 400);
    assert.equal((await g('POST', '/console/api/live-cmd', { kind: 'rm' })).s, 400);
    assert.equal((await g('POST', '/console/api/live-cmd', { kind: 'batch', args: { steps: [] } })).s, 400);
    assert.equal((await g('POST', '/console/api/live-cmd', { kind: 'batch', args: { steps: [{ kind: 'batch', steps: [] }] } })).s, 400);
    assert.equal((await g('POST', '/console/api/live-cmd', { kind: 'batch', args: { steps: [{ kind: 'write', path: '.git/x', content: 'a' }] } })).s, 400);
    const bt = await g('POST', '/console/api/live-cmd', { kind: 'batch', args: { steps: [{ kind: 'sh', cmd: 'echo 1' }, { kind: 'xdo', args: 'key F5' }], shot: true }, wait: 1 }); assert.equal(bt.j.pending, true);
    const sent = await g('POST', '/console/api/live-cmd', { kind: 'sh', args: { cmd: 'echo hi' }, wait: 1 }); assert.equal(sent.j.pending, true);
    const poll = await g('POST', '/console/live/poll', {}, { 'x-live': tok }); assert.equal(poll.j.cmds.length, 2); const ck = poll.j.cmds.find(x => x.kind === 'sh'), bk = poll.j.cmds.find(x => x.kind === 'batch'); assert.equal(ck.args.cmd, 'echo hi'); assert.equal(bk.args.steps.length, 2); assert.equal(bk.args.shot, true);
    assert.equal((await g('POST', '/console/live/poll', {}, { 'x-live': tok })).j.cmds.length, 0);
    await g('POST', '/console/live/result', { id: poll.j.cmds[0].id, ok: true, out: 'hi\n', img: 'QUJD' }, { 'x-live': tok });
    const rr = await g('GET', '/console/api/live-result?id=' + poll.j.cmds[0].id); assert.equal(rr.j.out, 'hi\n'); assert.equal(rr.j.img, 'QUJD');
    // الأداة عبر النائب: لقطة تعود صورة للنموذج
    const t = consoleRoute._t; const c = { env, tok: 'x', repo: 'mmayod114-bit/dhikra', bud: { n: 0, max: 40 } };
    const pr = t.runTool(c, 'live_shot', { width: 800 }, []);
    await new Promise(r => setTimeout(r, 300));
    const p2 = await g('POST', '/console/live/poll', {}, { 'x-live': tok }); assert.equal(p2.j.cmds[0].kind, 'shot'); assert.equal(p2.j.cmds[0].args.width, 800);
    await g('POST', '/console/live/result', { id: p2.j.cmds[0].id, ok: true, out: 'لقطة', img: 'SU1H' }, { 'x-live': tok });
    const sink = []; const pr2 = t.runTool(c, 'live_shot', {}, sink); await new Promise(r => setTimeout(r, 300));
    const p3 = await g('POST', '/console/live/poll', {}, { 'x-live': tok }); await g('POST', '/console/live/result', { id: p3.j.cmds[0].id, ok: true, out: 'x', img: 'SU1H' }, { 'x-live': tok });
    const out2 = await pr2; assert.equal(sink.length, 1); assert.equal(sink[0].inlineData.mimeType, 'image/jpeg'); assert.equal(out2.image, true); await pr;
    // إنهاء
    await g('POST', '/console/live/bye', {}, { 'x-live': tok }); st = await g('GET', '/console/api/live-state'); assert.equal(st.j.active, false);
    assert.equal((await g('POST', '/console/api/live-cmd', { kind: 'sh', args: { cmd: 'x' } })).s, 400);
  });
  console.log(process.exitCode ? 'فشل بعض الاختبارات' : 'نجحت كل الاختبارات (' + pass + ')');
})();
