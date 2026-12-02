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
fs.writeFileSync('worker.js', out + mpart);
const m = html.match(/<script>([\s\S]*)<\/script>\s*<\/body>/);
fs.writeFileSync('page-script.js', m[1]);
const lines = out.split('\n'); console.log('bytes', out.length, 'lines', lines.length, 'longest', Math.max(...lines.map(l => l.length)));
