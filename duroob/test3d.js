const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--enable-webgl']});const p=await b.newPage({viewport:{width:800,height:420}});const E=[];p.on('pageerror',e=>E.push(e.message));p.on('console',m=>m.type()==='error'&&E.push(m.text()));
await p.addInitScript(()=>localStorage.setItem('dd3',JSON.stringify({lang:'ar',coins:500})));
await p.goto('file://'+process.cwd()+'/dist/play.html');await p.waitForTimeout(3500);await p.screenshot({path:'dist/s1.png'});
await p.keyboard.down('ArrowUp');await p.waitForTimeout(4000);await p.keyboard.down('ArrowLeft');await p.waitForTimeout(1200);await p.screenshot({path:'dist/s2.png'});
await p.keyboard.up('ArrowUp');await p.keyboard.up('ArrowLeft');
await p.evaluate(()=>window.__dbg.tpTarget());await p.waitForTimeout(1500);await p.screenshot({path:'dist/s3.png'});
console.log('modal',await p.evaluate(()=>document.querySelector('#modal').classList.contains('show')),'speed',await p.evaluate(()=>document.querySelector('#sv').textContent),'errors',JSON.stringify(E));
await b.close();if(E.length)process.exit(1)})()
