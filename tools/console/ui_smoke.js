// اختبار الواجهة في متصفح حقيقي بحجم هاتف: لا أخطاء في الـconsole، الدخول، الإرسال، المرفقات، لوحة الفريق، لقطة شاشة
const http = require('http'), fs = require('fs'), path = require('path');
const { mkD1, mkWorld } = require('./harness.js');
const { chromium } = require('playwright');
globalThis.CONSOLE_PAGE = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
const { consoleRoute } = require('./consolepart.js');
const world = mkWorld(); globalThis.fetch = world.fetch;
world.put('.github/workflows/voice_lab.yml', 'on:\n  workflow_dispatch:\n    inputs:\n      text:\n        description: النص\n        required: true\n      voice:\n        default: Charon\n        type: choice\n        options: [Charon, Orus]\n'); world.put('mirage/audio_lab/index.json', JSON.stringify([{ file: 'x_Charon_t1.mp3', voice: 'Charon', style: '', text: 'نص تجريبي', at: 1 }])); world.put('mirage/audio_lab/x_Charon_t1.mp3', 'ID3'); world.put('mirage/assets/a.glb', 'glTFxx'); world.put('mirage/audio/r1.mp3', 'ID3');
world.runs = [{ id: 7, name: 'mirage_render', path: '.github/workflows/mirage_render.yml', status: 'in_progress', conclusion: null, created_at: '2026-12-17T10:00:00Z', display_title: 'رسم' }];
const env = { DB: mkD1(), CONSOLE_KEY: 'k1', GEMINI_API_KEY: 'g1', GITHUB_TOKEN: 'ghp_x' };
const pend = []; const ctx = { waitUntil: p => pend.push(p) };
const srv = http.createServer(async (rq, rs) => {
  const chunks = []; for await (const c of rq) chunks.push(c);
  const req = new Request('http://127.0.0.1:' + srv.address().port + rq.url, { method: rq.method, headers: rq.headers, body: ['GET', 'HEAD'].includes(rq.method) ? undefined : Buffer.concat(chunks) });
  const r = await consoleRoute(req, env, new URL(req.url).pathname, ctx);
  rs.writeHead(r.status, Object.fromEntries(r.headers)); if (r.body) { const rd = r.body.getReader(); for (;;) { const { done, value } = await rd.read(); if (done) break; rs.write(value); } } rs.end();
});
(async () => {
  await new Promise(r => srv.listen(0, r)); const base = 'http://127.0.0.1:' + srv.address().port;
  const b = await chromium.launch(); const errs = [];
  const pg = await (await b.newContext({ viewport: { width: 390, height: 780 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true })).newPage();
  pg.on('pageerror', e => errs.push('pageerror ' + e.message)); pg.on('console', m => { if (m.type() === 'error') errs.push('console ' + m.text()); });
  pg.on('requestfailed', r => { const t = (r.failure() || {}).errorText || ''; if (!/ABORTED/i.test(t)) errs.push('reqfail ' + r.url() + ' ' + t); });
  await pg.goto(base + '/console'); await pg.waitForSelector('#login', { state: 'visible' });
  await pg.fill('#lk', 'wrong'); await pg.click('#lb'); await pg.waitForTimeout(800);
  await pg.screenshot({ path: '/tmp/ui_wrongkey.png' });
  await pg.evaluate(() => { localStorage.clear(); }); await pg.reload(); await pg.waitForSelector('#login', { state: 'visible' });
  await pg.fill('#lk', 'k1'); await pg.click('#lb'); await pg.waitForTimeout(800);
  world.script = [[{ text: 'مرحبًا موعد، أنا النائب. **جاهز**.\n\n```js\nconsole.log(1)\n```' }]];
  const ta = pg.locator('#paneMain textarea'); await ta.fill('مرحبا'); await pg.click('#paneMain [data-a=send]');
  await pg.waitForSelector('#paneMain .msgs >> text=جاهز', { timeout: 8000 });
  // مرفق نصي
  await pg.locator('#paneMain input[type=file]').first().setInputFiles({ name: 'log.txt', mimeType: 'text/plain', buffer: Buffer.from('خطأ في البناء') });
  world.script = [[{ text: 'قرأت المرفق.' }]]; await ta.fill('هذا السجل'); await pg.click('#paneMain [data-a=send]');
  await pg.waitForSelector('#paneMain .msgs >> text=قرأت المرفق', { timeout: 8000 });
  await pg.screenshot({ path: '/tmp/ui_chat.png' });
  await pg.click('#bTeam'); await pg.waitForTimeout(700);
  world.script = [[{ text: 'رأي الفريق 1' }], [{ text: 'رأي الفريق 2' }], [{ text: 'رأي الفريق 3' }], [{ text: 'رأي الفريق 4' }], [{ text: 'رأي الفريق 5' }], [{ text: 'رأي الفريق 6' }], [{ text: 'رأي الفريق 7' }]];
  const ta2 = pg.locator('#paneTeam textarea'); await ta2.fill('ما رأيكم بالمرحلة؟'); await pg.click('#paneTeam [data-a=send]');
  await pg.waitForSelector('#paneTeam .msgs >> text=رأي الفريق', { timeout: 10000 });
  await pg.screenshot({ path: '/tmp/ui_team.png' });
  await pg.click('#dTeam [data-close]'); await pg.waitForTimeout(400);
  await pg.click('#bThreads'); await pg.waitForTimeout(500); await pg.screenshot({ path: '/tmp/ui_threads.png' });
  await pg.click('#dThreads [data-close]'); await pg.waitForTimeout(400);
  await pg.click('#bHealth').catch(() => {}); await pg.waitForTimeout(600); await pg.screenshot({ path: '/tmp/ui_health.png' });
  await pg.click('.modal [data-x]'); // الاستوديو
  await pg.click('#bStudio'); await pg.waitForSelector('.sheet .sb >> text=ما يحفظه', { timeout: 6000 });
  await pg.click('#madd'); await pg.fill('.modal textarea', 'يفضّل موعد الإيجاز'); await pg.click('.modal [data-ok]');
  await pg.waitForSelector('.sheet .card >> text=يفضّل موعد الإيجاز', { timeout: 6000 }); await pg.screenshot({ path: '/tmp/ui_mem.png' });
  await pg.click('.tab >> text=المهارات'); await pg.waitForSelector('.sheet .card >> text=مراجعة بناء فاشل', { timeout: 6000 }); await pg.screenshot({ path: '/tmp/ui_skills.png' });
  await pg.click('.tab >> text=الربط'); await pg.waitForSelector('[data-p]', { timeout: 6000 });
  await pg.click('[data-p="0"]'); await pg.fill('.modal [data-k=secret]', 'CLOUDFLARE_API_TOKEN'); await pg.click('.modal [data-ok]');
  await pg.waitForSelector('.sheet .card >> text=Cloudflare API', { timeout: 6000 }); await pg.screenshot({ path: '/tmp/ui_conns.png' });
  if (!(await pg.locator('.sheet .card input[type=checkbox]').first().isChecked())) errs.push('مفتاح تفعيل الربط غير مفعّل بعد الحفظ');
  await pg.click('.tab >> text=مفاتيح'); await pg.click('#kt'); await pg.waitForSelector('#kres >> text=GEMINI_API_KEY', { timeout: 15000 }); await pg.screenshot({ path: '/tmp/ui_keys.png' });
  await pg.click('.tab >> text=البيانات'); await pg.waitForSelector('#ex', { timeout: 4000 });
  await pg.click('.sheet [data-x]');
  // الورشة
  await pg.route('**/cdn.jsdelivr.net/**', r => r.abort());
  await pg.click('#bWork'); await pg.waitForSelector('.sheet .card >> text=mirage_render', { timeout: 8000 }); await pg.waitForTimeout(500); await pg.screenshot({ path: '/tmp/ui_work_live.png' });
  await pg.click('.tab >> text=الداخل'); await pg.waitForSelector('#ib2', { timeout: 8000 }); await pg.waitForTimeout(400); await pg.screenshot({ path: '/tmp/ui_work_inside.png' });
  await pg.click('.tab >> text=اللقطات'); await pg.waitForSelector('.gi', { timeout: 8000 }); await pg.waitForSelector('.gi img[src^=blob]', { state: 'attached', timeout: 8000 });
  await pg.click('.gi'); await pg.waitForSelector('#sn', { timeout: 6000 }); await pg.waitForSelector('#hs option >> nth=1', { state: 'attached', timeout: 8000 }); await pg.waitForTimeout(500); await pg.screenshot({ path: '/tmp/ui_work_shot.png' });
  await pg.click('.sheet[style] [data-x]');
  await pg.click('.tab >> text=المجسمات'); await pg.waitForSelector('[data-v]', { timeout: 8000 });
  await pg.click('[data-v$="a.glb"]'); await pg.waitForSelector('.pv >> text=تعذّر عرض 3D', { timeout: 20000 }); await pg.screenshot({ path: '/tmp/ui_work_models.png' });
  await pg.click('.tab >> text=الأصوات'); await pg.waitForSelector('#lab .card >> text=نص تجريبي', { timeout: 8000 });
  await pg.click('#lab [data-v]'); await pg.waitForSelector('#lab audio', { timeout: 8000 }); await pg.waitForTimeout(400); await pg.screenshot({ path: '/tmp/ui_work_audio.png' });
  await pg.fill('#vt', 'دمت في حفظ النظام'); await pg.click('#vg'); await pg.waitForSelector('.toast.er >> text=الشرعية', { timeout: 6000 });
  await pg.click('.tab >> text=الأدوات'); await pg.waitForSelector('[data-w="voice_lab.yml"]', { timeout: 8000 }); await pg.click('[data-w="voice_lab.yml"]');
  await pg.waitForSelector('.modal [data-k=text]', { timeout: 8000 }); await pg.screenshot({ path: '/tmp/ui_work_tools.png' }); await pg.click('.modal [data-no]');
  await pg.fill('#wtx', 'الإضاءة باهتة'); await pg.click('#wgo'); await pg.waitForTimeout(500);
  await pg.click('.sheet [data-x]');
  await pg.setViewportSize({ width: 1280, height: 800 }); await pg.waitForTimeout(500); await pg.screenshot({ path: '/tmp/ui_desktop.png' });
  await Promise.all(pend); await b.close(); srv.close();
  const ign = errs.filter(e => !/401|jsdelivr|ERR_FAILED|400 \(Bad Request\)/.test(e)); // 401 متوقع لمفتاح خاطئ
  console.log(ign.length ? 'أخطاء:\n' + ign.join('\n') : 'الواجهة نظيفة: لا أخطاء'); process.exit(ign.length ? 1 : 0);
})().catch(e => { console.error('فشل', e); process.exit(2); });
