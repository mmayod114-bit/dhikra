// يوسّع روابط قوائم يوتيوب إلى حلقات منفصلة قبل الإرسال للمنصة
import fs from 'fs';
const dir = 'zaytouna/schedule', out = '/tmp/sched';
fs.mkdirSync(out, { recursive: true });
const H = { 'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/124 Safari/537.36', 'Cookie': 'SOCS=CAI; CONSENT=YES+1', 'Accept-Language': 'ar,en' };
async function list(lid) {
  const m = new Map();
  try {
    const html = await (await fetch('https://www.youtube.com/playlist?list=' + lid, { headers: H })).text();
    for (const ch of html.split('"playlistVideoRenderer":{"videoId":"').slice(1)) {
      const id = ch.slice(0, 11), t = ch.match(/"title":\{"runs":\[\{"text":"((?:[^"\\]|\\.)*)"/);
      let ti = ''; try { ti = t ? JSON.parse('"' + t[1] + '"') : ''; } catch {}
      if (/^[\w-]{11}$/.test(id) && !m.has(id)) m.set(id, ti);
    }
    try {
      const key = (html.match(/"INNERTUBE_API_KEY":"([^"]+)"/) || [])[1], ver = (html.match(/"INNERTUBE_CLIENT_VERSION":"([^"]+)"/) || [])[1];
      let tok = ([...html.matchAll(/"continuationCommand":\{"token":"([^"]+)"/g)].pop() || [])[1]; console.log('key', !!key, 'tok', !!tok);
      for (let k = 0; key && tok && k < 6 && m.size < 300; k++) {
        const j = await (await fetch('https://www.youtube.com/youtubei/v1/browse?key=' + key, { method: 'POST', headers: { ...H, 'Content-Type': 'application/json' }, body: JSON.stringify({ context: { client: { clientName: 'WEB', clientVersion: ver || '2.20240101.00.00', hl: 'ar' } }, continuation: tok }) })).text();
        let c = 0; for (const x of j.matchAll(/"(?:videoId|contentId)":"([\w-]{11})"/g)) { if (!m.has(x[1])) { m.set(x[1], ''); c++; } }
        console.log('cont', k, c, j.length, j.slice(0, 160).replace(/\s+/g, ' '));
        tok = (j.match(/"continuationCommand":\{"token":"([^"]+)"/) || j.match(/"token":"([^"]{40,})"/) || [])[1]; if (!c) break;
      }
    } catch (e) { console.log('cont err', e.message); }
    console.log('title', lid, ((html.match(/<meta property="og:title" content="([^"]*)"/) || [])[1] || '').slice(0, 90));
    if (!m.size) {
      const ids = [...new Set([...html.matchAll(/"(?:videoId|contentId)":"([\w-]{11})"/g)].map(x => x[1]))];
      console.log('html', html.length, 'pvr', html.split('playlistVideoRenderer').length - 1, 'ids', ids.length, /consent/i.test(html.slice(0, 3000)) ? 'CONSENT' : '');
      for (const id of ids) if (m.size < 100) m.set(id, '');
    }
  } catch (e) { console.log('err', e.message); }
  if (m.size) try {
    const first = [...m.keys()][0], w = await (await fetch('https://www.youtube.com/watch?v=' + first + '&list=' + lid, { headers: H })).text();
    const pm = new Map();
    for (const ch of w.split('"playlistPanelVideoRenderer":{').slice(1)) { const id = (ch.match(/"videoId":"([\w-]{11})"/) || [])[1], t = ch.match(/"title":\{"(?:simpleText":"((?:[^"\\]|\\.)*)"|accessibility)/); let ti = ''; try { ti = t && t[1] ? JSON.parse('"' + t[1] + '"') : ''; } catch {} if (id && !pm.has(id)) pm.set(id, ti); }
    console.log('panel', pm.size);
    if (pm.size > m.size) { const old = new Map(m); m.clear(); for (const [id, t] of pm) m.set(id, t || old.get(id) || ''); }
  } catch (e) { console.log('panel err', e.message); }
  if (m.size < 16) try {
    const xml = await (await fetch('https://www.youtube.com/feeds/videos.xml?playlist_id=' + lid, { headers: H })).text();
    for (const e of xml.split('<entry>').slice(1)) { const id = (e.match(/<yt:videoId>([\w-]{11})/) || [])[1], t = (e.match(/<title>([^<]*)<\/title>/) || [])[1]; if (id) m.set(id, t || ''); }
  } catch {}
  return [...m];
}
for (const f of fs.readdirSync(dir).filter(x => x.endsWith('.json'))) {
  const j = JSON.parse(fs.readFileSync(dir + '/' + f, 'utf8')), items = [];
  for (const it of j.items || []) {
    let u; try { u = new URL(it.url); } catch { continue; }
    const lid = u.searchParams.get('list');
    if (lid && /youtube\.com$/.test(u.hostname.replace(/^www\./, '')) && !u.searchParams.get('v')) {
      const vs = await list(lid);
      console.log(f, lid, vs.length, 'videos');
      if (!vs.length) { console.log('EMPTY', lid); continue; }
      vs.slice(0, 300).forEach(([id, t], i) => items.push({ ...it, url: 'https://www.youtube.com/watch?v=' + id, title: t || (it.title + ' - ' + (i + 1)) }));
    } else items.push(it);
  }
  for (let k = 0; k < Math.max(1, Math.ceil(items.length / 150)); k++) fs.writeFileSync(out + '/' + f.replace(/\.json$/, '') + '.p' + k + '.json', JSON.stringify({ items: items.slice(k * 150, k * 150 + 150) }));
}
