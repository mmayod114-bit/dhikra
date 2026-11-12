// كل 12 ساعة: يجلب أحدث مقاطع من مصادر موثوقة تحددها أنت + منشوراً يومياً من قائمة posts.json، ويرسلها للمنصة.
import fs from 'fs';
const cfg = JSON.parse(fs.readFileSync('zaytouna/auto/sources.json', 'utf8')), posts = JSON.parse(fs.readFileSync('zaytouna/auto/posts.json', 'utf8'));
const seenF = 'zaytouna/auto/seen.json', seen = new Set(fs.existsSync(seenF) ? JSON.parse(fs.readFileSync(seenF, 'utf8')) : []);
const bad = new RegExp((cfg.banned_words || []).join('|') || '^$', 'i'), reels = [];
const ids = [], blocked = new Set((cfg.blocked_channels || []).map(x => x.replace(/^@/, '').toLowerCase()));
for (const h of (cfg.handles || []).filter(x => !blocked.has(x.toLowerCase()))) try {
  const html = await (await fetch('https://www.youtube.com/@' + h, { headers: { 'User-Agent': 'Mozilla/5.0', 'Cookie': 'SOCS=CAI; CONSENT=YES+1', 'Accept-Language': 'ar,en' } })).text();
  const id = (html.match(/"channelId":"(UC[\w-]{22})"/) || html.match(/channel_id=(UC[\w-]{22})/) || [])[1]; if (id) ids.push(id); else console.log('no id for', h);
} catch (e) { console.log('handle err', h, e.message); }
/* توسيع المصدر: نقرأ تبويبَي «الشورتس» و«الفيديوهات» للقناة (عشرات المقاطع) لا آخر 15 فقط، ونقرأ العنوان من oEmbed */
const pool = [];
for (const c of ids) for (const tab of ['shorts', 'videos']) try {
  const html = await (await fetch('https://www.youtube.com/channel/' + c + '/' + tab, { headers: { 'User-Agent': 'Mozilla/5.0', 'Cookie': 'SOCS=CAI; CONSENT=YES+1', 'Accept-Language': 'ar,en' } })).text();
  for (const m of html.matchAll(/"videoId":"([\w-]{11})"/g)) if (!pool.includes(m[1])) pool.push(m[1]);
} catch (e) { console.log('tab err', c, tab, e.message); }
const want = Number(process.env.PER_RUN) || cfg.per_run || 3;
for (const v of pool.sort(() => Math.random() - 0.5)) {
  if (reels.length >= want * 3 || seen.has(v)) continue;
  try { const o = await (await fetch('https://www.youtube.com/oembed?format=json&url=https://www.youtube.com/watch?v=' + v)).json(), t = String(o.title || ''); if (!t || bad.test(t)) { seen.add(v); continue; } reels.push({ url: 'https://www.youtube.com/shorts/' + v, title: t }); seen.add(v); } catch (e) { }
}
console.log('pool', pool.length);
const feeds = [...ids.map(c => 'channel_id=' + c), ...(cfg.channels || []).map(c => 'channel_id=' + c), ...(cfg.playlists || []).map(p => 'playlist_id=' + p)];
for (const f of feeds) try {
  const xml = await (await fetch('https://www.youtube.com/feeds/videos.xml?' + f, { headers: { 'User-Agent': 'Mozilla/5.0' } })).text();
  for (const e of xml.split('<entry>').slice(1)) {
    const id = (e.match(/<yt:videoId>([\w-]{11})/) || [])[1], t = ((e.match(/<title>([^<]*)<\/title>/) || [])[1] || '').replace(/&amp;/g, '&').replace(/&quot;/g, '"').replace(/&#39;/g, "'");
    if (!id || seen.has(id) || bad.test(t)) continue;
    reels.push({ url: 'https://www.youtube.com/shorts/' + id, title: t }); seen.add(id);
  }
} catch (e) { console.log('feed err', f, e.message); }
const day = Math.floor(Date.now() / 86400000), post = posts[day % posts.length];
const body = { publish: !!cfg.publish, reels: reels.slice(0, want), posts: [{ ...post, title: post.title }] };
console.log('reels', body.reels.length, 'post', post.title);
const r = await fetch('https://zaytouna-platform.lymwyd265.workers.dev/api/ci/auto', { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + process.env.TOKEN }, body: JSON.stringify(body) });
console.log(r.status, await r.text());
fs.writeFileSync(seenF, JSON.stringify([...seen].slice(-1500)));
