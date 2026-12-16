// اختبار الواجهة في متصفح حقيقي بحجم هاتف: لا أخطاء في الـconsole، الدخول، الإرسال، المرفقات، لوحة الفريق، لقطة شاشة
const http = require('http'), fs = require('fs'), path = require('path');
const { mkD1, mkWorld } = require('./harness.js');
const { chromium } = require('playwright');
globalThis.CONSOLE_PAGE = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
const { consoleRoute } = require('./consolepart.js');
const world = mkWorld(); globalThis.fetch = world.fetch;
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
  await pg.setViewportSize({ width: 1280, height: 800 }); await pg.waitForTimeout(500); await pg.screenshot({ path: '/tmp/ui_desktop.png' });
  await Promise.all(pend); await b.close(); srv.close();
  const ign = errs.filter(e => !/401/.test(e)); // 401 متوقع لمفتاح خاطئ
  console.log(ign.length ? 'أخطاء:\n' + ign.join('\n') : 'الواجهة نظيفة: لا أخطاء'); process.exit(ign.length ? 1 : 0);
})().catch(e => { console.error('فشل', e); process.exit(2); });
