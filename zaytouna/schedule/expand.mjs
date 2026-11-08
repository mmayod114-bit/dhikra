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
    if (!m.size) {
      const ids = [...new Set([...html.matchAll(/"(?:videoId|contentId)":"([\w-]{11})"/g)].map(x => x[1]))];
      console.log('html', html.length, 'pvr', html.split('playlistVideoRenderer').length - 1, 'ids', ids.length, /consent/i.test(html.slice(0, 3000)) ? 'CONSENT' : '');
      for (const id of ids) if (m.size < 100) m.set(id, '');
    }
  } catch (e) { console.log('err', e.message); }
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
      if (!vs.length) { items.push(it); continue; }
      vs.slice(0, 100).forEach(([id, t], i) => items.push({ ...it, url: 'https://www.youtube.com/watch?v=' + id, title: t || (it.title + ' - ' + (i + 1)) }));
    } else items.push(it);
  }
  fs.writeFileSync(out + '/' + f, JSON.stringify({ items }));
}
