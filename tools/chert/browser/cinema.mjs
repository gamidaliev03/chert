import {chromium} from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
const id='leisure_brod_ekran';
const url=process.env.CHERT_URL || 'http://127.0.0.1:8766/chert/?qa=1';
const base=new URL(url).origin;
const artifactDir=path.resolve(process.env.CHERT_QA_DIR || 'work/browser/cinema');
fs.mkdirSync(artifactDir,{recursive:true});
const seed=JSON.parse(fs.readFileSync(new URL('fixtures/cinema-afternoon.json',import.meta.url)));
seed.hero=[17.68,.10,29.30];seed.heading=-Math.PI/2;seed.seated=false;seed.driving=false;
seed.friday.room=''; seed.friday.left_home=true;seed.friday.intro_shown=true;seed.dinner.campaign.intro='passed';
seed.friday.absolute_minute=1260;seed.minutes=1260;seed.dinner.minute=1260;
const payload=JSON.stringify(seed),record=JSON.stringify({version:1,revision:100,hash:createHash('sha256').update(payload).digest('hex'),payload});
const browser=await chromium.launch({...(process.env.CHERT_BROWSER?{executablePath:process.env.CHERT_BROWSER}:{channel:'chrome'}),headless:true});
const page=await browser.newPage({viewport:{width:1360,height:840}}),errors=[];
page.on('pageerror',e=>errors.push(String(e)));page.on('console',m=>{if(m.type()==='error'&&!m.text().includes('404'))errors.push(m.text());});
const qa=()=>page.evaluate(()=>window.chertQA);
const store=()=>page.evaluate(()=>JSON.parse([0,1].map(i=>JSON.parse(window.chertStorage.read(i)||'null')).filter(Boolean).sort((a,b)=>b.revision-a.revision)[0].payload).dinner);
const expect=(k,v)=>page.waitForFunction(([k,v])=>window.chertQA?.[k]===v,[k,v],{timeout:50000,polling:35});
const key=k=>page.keyboard.press(k),snap=n=>page.screenshot({path:path.join(artifactDir,n+'.png')});
async function walk(k,axis,goal,sign){
 await page.keyboard.down(k);
 try{await page.waitForFunction(([axis,goal,sign])=>sign*(window.chertQA.hero[axis]-goal)>=0,[axis,goal,sign],{timeout:6000,polling:24});}finally{await page.keyboard.up(k);}
 await page.waitForTimeout(120);
 console.log('walk',k,goal,(await qa()).hero,(await qa()).context);
}
try{
 await page.goto(base+'/');await page.evaluate(([r,p])=>localStorage.setItem('chert-godot-v1:'+p+':0',r),[record,new URL(url).pathname.replace(/(?:\/index\.html|\/)$/,'')]);
 await page.goto(url);await expect('mode','title'); await key('1');await expect('context',id);
 await snap('outside');console.log('door',(await qa()).hero);
 await key('e');await expect('panel','venue_catalog');await key('1');await expect('mode','play');
 await walk('w',0,20.56,1);
 await expect('context',id);await key('e');await expect('panel','venue_activity');await key('1');await expect('mode','play');
 const start=(await store()).trade.leisure_play.session.start;console.log('chronicle starts',start);
 await walk('w',0,23.0,1);await walk('a',2,28.55,-1);
 await expect('context',id);await key('e');await page.waitForFunction(()=>{const d=JSON.parse([0,1].map(i=>JSON.parse(chertStorage.read(i)||'null')).filter(Boolean).sort((a,b)=>b.revision-a.revision)[0].payload);return d.dinner.trade.leisure_play.session.seat===0});
 await snap('screen');await page.waitForFunction(start=>Math.floor((window.chertQA.absolute-start)/3.8)%3===1,start,{timeout:18000,polling:20});
 await key('e');await expect('panel','venue_photo');assert.equal((await store()).trade.leisure_play.session.photo,1);
 await snap('photo');await key('1');await expect('mode','play');
 await walk('d',2,31.0,1);await expect('context',id);await key('e');await expect('panel','venue_print');await key('1');await expect('panel','venue_result');
 let dinner=await store();assert.equal(dinner.trade.leisure_play.gallery['1'].sent,true);assert.equal(dinner.trade.leisure_play.records[id].last_score,1);
 assert.equal((await qa()).audio,'cinema_reply_1');await snap('reply');console.log('family',dinner.trade.leisure_play.records[id],dinner.region_events.filter(e=>e.kind==='leisure_result').at(-1));
 await page.reload();await expect('mode','title');await key('1');await expect('mode','play');
 await key('Tab');await expect('panel','phone');await key(String(1+(await qa()).choices.findIndex(s=>s.startsWith('Галерея'))));await expect('panel','venue_gallery');await key('1');await expect('panel','venue_photo');await snap('phone-after-reload');
 assert.equal((await store()).trade.leisure_play.gallery['1'].sent,true);
 await key('Escape');await expect('mode','play');
 await walk('a',2,29.75,-1);await walk('s',0,20.95,-1);
 await expect('context',id);await key('e');await expect('panel','venue_catalog');await key('1');await expect('mode','play');
 await key('e');await expect('panel','venue_activity');await key('2');await expect('mode','play');
 await walk('w',0,21.48,1);await walk('d',2,29.96,1);
 await expect('context',id);await key('e');await page.waitForFunction(()=>{const d=JSON.parse([0,1].map(i=>JSON.parse(chertStorage.read(i)||'null')).filter(Boolean).sort((a,b)=>b.revision-a.revision)[0].payload);return d.dinner.trade.leisure_play.session.seat===1},null,{timeout:4000});
 await key('e');await expect('panel','venue_photo');assert.equal((await store()).trade.leisure_play.session.photo,2);await snap('wrong-photo');await key('1');await expect('mode','play');
 await walk('w',0,23.22,1);await walk('d',2,30.92,1);await expect('context',id);await key('e');await expect('panel','venue_print');await key('1');await expect('panel','venue_result');
 dinner=await store(); assert.equal(dinner.trade.leisure_play.records[id].plays,2);assert.equal(dinner.trade.leisure_play.records[id].last_score,0);assert.equal(dinner.trade.leisure_play.records[id].best,1);assert.equal(dinner.trade.leisure_play.gallery['2'].sent,true);
 console.log('second physical admission, separate rear-seat photo, wrong reply, preserved best',dinner.trade.leisure_play.records[id]);assert.equal((await qa()).audio,'cinema_reply_2');await snap('wrong-reply');
 assert.deepEqual(errors,[]);console.log('PASS physical door, chosen seat, timed photo, submission, permanent witness, full localStorage reload and phone photo',await browser.version());
}catch(e){console.log('FAILED',await qa(),errors);await snap('failure');throw e;} finally {await browser.close();}
