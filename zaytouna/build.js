const fs = require('fs');
const html = fs.readFileSync('index.html', 'utf8');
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
