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
fs.writeFileSync('worker.js', out);
const m = html.match(/<script>([\s\S]*)<\/script>\s*<\/body>/);
fs.writeFileSync('page-script.js', m[1]);
const lines = out.split('\n'); console.log('bytes', out.length, 'lines', lines.length, 'longest', Math.max(...lines.map(l => l.length)));
