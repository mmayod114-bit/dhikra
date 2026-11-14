const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--enable-webgl']});const p=await b.newPage({viewport:{width:820,height:420}});const E=[];p.on('pageerror',e=>E.push(e.message));p.on('console',m=>m.type()==='error'&&E.push(m.text()));
await p.addInitScript(()=>{const b=Date.UTC(2026,10,14,9,30);Date.now=()=>b+performance.now()});await p.goto('file://'+process.cwd()+'/dist/mihrab.html');await p.waitForTimeout(3000);await p.evaluate(()=>window.__dbg.hour(15.5));await p.evaluate(()=>window.__dbg.start());await p.waitForTimeout(1500);await p.screenshot({path:'dist/m1.png'});
await p.evaluate(()=>window.__dbg.tp(0,26,0));await p.waitForTimeout(800);await p.screenshot({path:'dist/m2.png'});
await p.evaluate(()=>window.__dbg.tp(0,12,0));await p.waitForTimeout(800);await p.screenshot({path:'dist/m3.png'});
await p.evaluate(()=>window.__dbg.tp(0,-14,0));await p.waitForTimeout(800);await p.screenshot({path:'dist/m4.png'});
await p.evaluate(()=>window.__dbg.tp(100,38,Math.PI/2));await p.waitForTimeout(800);await p.screenshot({path:'dist/m5.png'});
await p.evaluate(()=>{window.__dbg.tp(0,7,0);window.__dbg.open('1.1')});await p.waitForTimeout(600);await p.screenshot({path:'dist/m6.png'});
await p.evaluate(()=>window.__dbg.hour(21));await p.evaluate(()=>window.__dbg.tp(0,40,0));await p.waitForTimeout(800);await p.screenshot({path:'dist/m7.png'});
await p.evaluate(()=>window.__dbg.lock({type:'prayer',name:'الظهر',remain:1500000}));await p.waitForTimeout(500);await p.screenshot({path:'dist/m8.png'});
await p.evaluate(()=>window.__dbg.hour(15.5));await p.evaluate(()=>window.__dbg.tp(0,98,Math.PI));await p.waitForTimeout(900);await p.screenshot({path:'dist/m9.png'});
await p.evaluate(()=>window.__dbg.tp(0,112,Math.PI));await p.waitForTimeout(900);await p.screenshot({path:'dist/m10.png'});
await p.evaluate(()=>window.__dbg.tp(0,-92,0));await p.waitForTimeout(900);await p.screenshot({path:'dist/m11.png'});
await p.evaluate(()=>window.__dbg.tp(112,-84,0));await p.waitForTimeout(900);await p.screenshot({path:'dist/m12.png'});
await p.evaluate(()=>window.__dbg.tp(-90,40,Math.PI/2));await p.waitForTimeout(900);await p.screenshot({path:'dist/m13.png'});
await p.evaluate(()=>window.__dbg.tp(-120,36,Math.PI));await p.waitForTimeout(900);await p.screenshot({path:'dist/m14.png'});
await p.evaluate(()=>window.__dbg.tp(-120,32,0));await p.waitForTimeout(900);await p.screenshot({path:'dist/m15.png'});
await p.evaluate(()=>window.__dbg.tp(-60,32,-0.6));await p.waitForTimeout(900);await p.screenshot({path:'dist/m16.png'});
console.log('errors',JSON.stringify(E));await b.close();if(E.length)process.exit(1)})()
