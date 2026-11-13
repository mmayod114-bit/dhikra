const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--enable-webgl']});const p=await b.newPage({viewport:{width:800,height:420}});const E=[];p.on('pageerror',e=>E.push(e.message));p.on('console',m=>m.type()==='error'&&E.push(m.text()));
await p.addInitScript(()=>localStorage.setItem('dd3',JSON.stringify({lang:'ar',coins:500})));
await p.goto('file://'+process.cwd()+'/dist/play.html');await p.waitForTimeout(4000);await p.screenshot({path:'dist/s1.png'});
await p.keyboard.down('ArrowUp');await p.waitForTimeout(4000);await p.keyboard.down('ArrowLeft');await p.waitForTimeout(1000);await p.screenshot({path:'dist/s2.png'});
await p.keyboard.up('ArrowLeft');await p.keyboard.press('v');await p.waitForTimeout(800);await p.screenshot({path:'dist/s3.png'});
// حماية المسجد: اقتحام مباشر
await p.evaluate(()=>window.__dbg.tp(50,95,0));await p.waitForTimeout(5000);
const d=await p.evaluate(()=>Math.hypot(window.__dbg.P.x-50,window.__dbg.P.z-150));console.log('mosque dist',d.toFixed(1));
await p.keyboard.up('ArrowUp');await p.evaluate(()=>window.__dbg.tpTarget());await p.waitForTimeout(3500);await p.screenshot({path:'dist/s4.png'});
const btn=await p.$('#opts button');if(btn){await btn.click();await p.waitForTimeout(2500)}await p.screenshot({path:'dist/s5.png'});
console.log('chat',await p.evaluate(()=>document.querySelector('#chat').className),'errors',JSON.stringify(E));
await b.close();if(E.length||d<45)process.exit(1)})()
