/* سباق المعرفة: لعبة سباق بمحرك Phaser، كل الرسوم أشكال هندسية (بلا كائنات حية ولا صوت) */
function runnerTab(m){
 m.append(el('h2',{},t('race')),
  el('div',{class:'card'},el('p',{},t('raceD')),el('p',{class:'hint'},t('best')+': '+(S.best||0)),el('button',{class:'btn',onclick:startRunner},t('play'))));
}
function startRunner(){
 if(typeof Phaser==='undefined')return toast('Phaser?');
 const hud=el('div',{class:'row sp',style:'font-weight:700;padding:4px 2px'}),box=el('div',{style:'width:360px;max-width:100%;margin:0 auto;border-radius:18px;overflow:hidden;touch-action:none'});
 let game,o;const stop=()=>{try{game&&game.destroy(true)}catch(e){}};
 o=overlay([hud,box,el('p',{class:'hint',style:'text-align:center'},t('raceH'))],stop);
 let score=0,lives=3,dist=0,over=false;
 const draw=()=>{hud.textContent='';hud.append(el('span',{},'✦ '+score),el('span',{},'♥'.repeat(lives)||'—'),el('span',{},Math.floor(dist)+' m'))};draw();
 const W=360,H=540,LANES=[80,180,280];
 const scene={
  create(){
   const g=this.add.graphics();
   // الطريق
   g.fillStyle(0x141c3a).fillRect(0,0,W,64);g.fillStyle(0xf7dc8a).fillRect(58,10,6,26).fillRect(158,10,6,26).fillRect(258,10,6,26);
   g.generateTexture('road',W,64);g.clear();
   g.fillStyle(0x1a2552).fillTriangle(0,200,90,60,180,200).fillTriangle(120,200,230,40,340,200).fillTriangle(240,200,320,80,400,200);g.generateTexture('hill',W,200);g.clear();
   g.fillStyle(0xe0b84a).fillRoundedRect(0,0,44,70,10).fillStyle(0x0a0f1f).fillRoundedRect(6,12,32,16,4).fillStyle(0xb98d22).fillRect(0,52,44,14);g.generateTexture('car',44,70);g.clear();
   g.fillStyle(0xf7dc8a).fillPoints([{x:16,y:0},{x:32,y:16},{x:16,y:32},{x:0,y:16}],true);g.generateTexture('gem',32,32);g.clear();
   g.fillStyle(0x2f9e6b).fillRoundedRect(0,0,34,28,4).fillStyle(0xf6edd2).fillRect(16,2,2,24);g.generateTexture('book',34,28);g.clear();
   g.fillStyle(0xc94a4a).fillPoints([{x:6,y:30},{x:0,y:14},{x:12,y:0},{x:30,y:6},{x:36,y:24},{x:24,y:34}],true);g.generateTexture('rock',36,36);g.clear();
   g.fillStyle(0xffffff).fillCircle(2,2,2);g.generateTexture('dot',4,4);g.destroy();
   this.cameras.main.setBackgroundColor('#0a0f1f');
   for(let i=0;i<30;i++){const s=this.add.image(Math.random()*W,Math.random()*300,'dot').setAlpha(.3+Math.random()*.6);this.tweens.add({targets:s,alpha:.1,duration:800+Math.random()*1500,yoyo:true,repeat:-1})}
   this.hill=this.add.tileSprite(W/2,330,W,200,'hill').setAlpha(.8);
   this.road=this.add.tileSprite(W/2,H-160,W,H-250+160,'road').setOrigin(.5,.5);this.road.y=H/2+110;this.road.height=H-220;
   this.car=this.add.image(LANES[1],H-90,'car');this.lane=1;this.items=[];this.t=0;this.next=500;this.speed=240;
   this.fx=this.add.particles(0,0,'dot',{speed:{min:60,max:200},lifespan:450,scale:{start:2.2,end:0},tint:[0xf7dc8a,0xffffff],emitting:false});
   const go=d=>{this.lane=Phaser.Math.Clamp(this.lane+d,0,2);this.tweens.add({targets:this.car,x:LANES[this.lane],duration:110,ease:'Quad.easeOut'})};
   this.input.on('pointerdown',p=>go(p.x<W/2?-1:1));
   this.input.keyboard&&this.input.keyboard.on('keydown',e=>{if(e.key==='ArrowLeft')go(-1);if(e.key==='ArrowRight')go(1)});
  },
  update(_,dt){
   if(over)return;const d=dt/1000;this.t+=dt;dist+=this.speed*d/20;this.speed=Math.min(520,240+dist*.35);
   this.road.tilePositionY-=this.speed*d;this.hill.tilePositionX+=this.speed*d*.03;
   if(this.t>this.next){this.t=0;this.next=Math.max(260,700-dist*.8);const l=Math.floor(Math.random()*3),r=Math.random(),k=r<.35?'rock':r<.7?'gem':'book';const it=this.add.image(LANES[l],-30,k);it.k=k;this.items.push(it)}
   for(const it of this.items){it.y+=this.speed*d;if(it.k!=='rock')it.rotation+=d*2;
    if(!it.dead&&Math.abs(it.y-this.car.y)<36&&Math.abs(it.x-this.car.x)<32){it.dead=true;it.destroy();
     if(it.k==='rock'){lives--;this.cameras.main.shake(180,.012);this.cameras.main.flash(120,200,60,60);try{navigator.vibrate&&navigator.vibrate(80)}catch(e){}
       if(lives<=0){over=true;finish()}}
     else{score+=it.k==='book'?3:1;this.fx.explode(14,this.car.x,this.car.y-30)}draw()}
    else if(it.y>H+40){it.dead=true;it.destroy()}}
   this.items=this.items.filter(i=>!i.dead);draw()}
 };
 function finish(){
  S.best=Math.max(S.best||0,score);const c=score*2;S.coins+=c;S.know+=Math.floor(score/5);save();head();confetti();
  setTimeout(()=>{box.replaceChildren(el('div',{style:'padding:30px;text-align:center'},el('h2',{},t('raceEnd')),el('p',{},'✦ '+score+'   ·   '+Math.floor(dist)+' m'),el('p',{class:'hint'},'+'+c+' ◆'),el('button',{class:'btn',onclick:()=>{o.close();startRunner()}},t('again')),' ',el('button',{class:'btn sec',onclick:()=>o.close()},t('close'))));stop()},700)}
 game=new Phaser.Game({type:Phaser.AUTO,parent:box,width:W,height:H,scene,scale:{mode:Phaser.Scale.FIT},audio:{noAudio:true}});
}
