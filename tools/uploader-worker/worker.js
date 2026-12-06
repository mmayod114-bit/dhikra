// وسيط CORS إلى GitHub: /api/* -> api.github.com  و /up/* -> uploads.github.com. أي مسار آخر يخدم الصفحة.
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization,content-type,accept,x-github-api-version',
  'Access-Control-Allow-Methods': 'GET,POST,PUT,PATCH,DELETE,OPTIONS',
  'Access-Control-Max-Age': '86400',
};
export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    let host = '', path = '';
    if (u.pathname.startsWith('/up/')) { host = 'uploads.github.com'; path = u.pathname.slice(3); }
    else if (u.pathname.startsWith('/api/')) { host = 'api.github.com'; path = u.pathname.slice(4); }
    else return env.ASSETS.fetch(req);
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
    const h = new Headers(req.headers);
    h.delete('origin'); h.delete('referer'); h.set('User-Agent', 'gh-uploader-proxy');
    const hasBody = !['GET', 'HEAD'].includes(req.method);
    const r = await fetch('https://' + host + path + u.search, { method: req.method, headers: h, body: hasBody ? req.body : null, redirect: 'manual' });
    const o = new Headers(r.headers);
    for (const k in CORS) o.set(k, CORS[k]);
    return new Response(r.body, { status: r.status, headers: o });
  },
};
