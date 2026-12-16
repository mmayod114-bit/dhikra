const fs = require('fs');
let html = fs.readFileSync('index.html', 'utf8');
// توافق مع متصفحات أندرويد القديمة: تحويل السكربتات إلى ES2017 (إن توفر esbuild)
try {
  const es = require('esbuild');
  html = html.replace(/<script>([\s\S]*?)<\/script>/g, (all, code) => '<script>' + es.transformSync(code, { target: 'es2017' }).code.replace(/<\/script/gi, '<\\/script') + '</script>');
  console.log('es2017 ok');
} catch (e) { console.log('esbuild skipped', String(e.message).slice(0, 80)); }
const src = fs.readFileSync('worker.src.js', 'utf8');
if (!src.includes('__HTML__')) { console.error('placeholder missing'); process.exit(1); }
// نقسّم الصفحة إلى سطور قصيرة حتى لا يثقل محرر Cloudflare على الهاتف
const cps = Array.from(html), parts = [];
for (let i = 0; i < cps.length; i += 100) parts.push('  ' + JSON.stringify(cps.slice(i, i + 100).join('')));
const lit = '[\n' + parts.join(',\n') + '\n].join(\'\')';
const out = src.replace('__HTML__', () => lit);
const mw = fs.readFileSync('../montage/src/worker.js', 'utf8').split('export default')[0];
let mh = fs.readFileSync('../montage/public/index.html', 'utf8');
const mj = fs.readFileSync('../montage/public/app.js', 'utf8').replace(/<\/script/gi, '<\\/script');
mh = mh.replace('<script src="app.js"></script>', () => '<script>' + mj + '</script>');
const mpart = '\nconst montageRoute = (() => {\n' + mw + '\nconst PAGE = ' + JSON.stringify(mh) + ';\nreturn async (req, env, path) => {\n  if (path === "/montage" || path === "/montage/") return new Response(PAGE, { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-cache" } });\n  const sub = path.slice(8);\n  if (sub.indexOf("/api/") !== 0) return new Response("not found", { status: 404 });\n  const url = new URL(req.url);\n  if (env.MONTAGE_CODE && (req.headers.get("x-code") || url.searchParams.get("code")) !== env.MONTAGE_CODE) return J({ error: "code" }, 401);\n  try {\n    if (sub === "/api/status") return J({ claude: !!env.ANTHROPIC_API_KEY, workersAI: !!env.AI });\n    if (sub === "/api/transcribe" && req.method === "POST") return await transcribe(req, env);\n    if (sub === "/api/ai" && req.method === "POST") return await ai(req, env);\n    if (sub === "/api/job" && req.method === "POST") return await jobCreate(req, env);\n    if (sub === "/api/job") return await jobStatus(env, url.searchParams.get("id") || "");\n    if (sub === "/api/result") return await jobResult(env, url.searchParams.get("id") || "");\n  } catch (e) { return J({ error: String(e.message || e) }, 500); }\n  return J({ error: "not found" }, 404);\n};\n})();\n';
const uh = fs.readFileSync('../tools/uploader/index.html', 'utf8');
const upart = '\nconst UPLOADER_PAGE = ' + JSON.stringify(uh) + ';\nconst UP_CORS = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization,content-type,accept,x-github-api-version", "Access-Control-Allow-Methods": "GET,POST,PUT,PATCH,DELETE,OPTIONS", "Access-Control-Max-Age": "86400" };\nasync function uploaderRoute(req, env, path) {\n  if (path === "/uploader" || path === "/uploader/") return new Response(UPLOADER_PAGE, { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-cache" } });\n  let host = "", p = "";\n  if (path.indexOf("/uploader/up/") === 0) { host = "uploads.github.com"; p = path.slice(12); }\n  else if (path.indexOf("/uploader/api/") === 0) { host = "api.github.com"; p = path.slice(13); }\n  else return new Response("not found", { status: 404 });\n  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: UP_CORS });\n  const h = new Headers(req.headers);\n  h.delete("origin"); h.delete("referer"); h.set("User-Agent", "gh-uploader-proxy");\n  const hasBody = req.method !== "GET" && req.method !== "HEAD";\n  const r = await fetch("https://" + host + p + new URL(req.url).search, { method: req.method, headers: h, body: hasBody ? req.body : null, redirect: "manual" });\n  const o = new Headers(r.headers);\n  for (const k in UP_CORS) o.set(k, UP_CORS[k]);\n  return new Response(r.body, { status: r.status, headers: o });\n}\n';
const ch = fs.readFileSync('../tools/console/index.html', 'utf8');
const cpart = '\nconst CONSOLE_PAGE = ' + JSON.stringify(ch) + ';\n' + fs.readFileSync('../tools/console/consolepart.js', 'utf8') + '\n';
fs.writeFileSync('worker.js', out + mpart + upart + cpart);
const m = html.match(/<script>([\s\S]*)<\/script>\s*<\/body>/);
fs.writeFileSync('page-script.js', m[1]);
const lines = out.split('\n'); console.log('bytes', out.length, 'lines', lines.length, 'longest', Math.max(...lines.map(l => l.length)));
