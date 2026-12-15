import {chromium} from 'playwright-core';
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
const url=new URL(process.env.CHERT_URL||'http://127.0.0.1:8939/garage/');
const b=await chromium.launch({...(process.env.CHERT_BROWSER?{executablePath:process.env.CHERT_BROWSER}:{channel:'chrome'}),headless:true});
url.searchParams.set("qa","1");
const p=await b.newPage({viewport:{width:1280,height:720}});
const errors=[];p.on('pageerror',e=>errors.push(e.message));p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
const state=()=>p.evaluate(()=>window.chertQA);
const wait=(f,t=15000)=>p.waitForFunction(f,null,{timeout:t,polling:60});
const choice=async text=>{const q=await state();const idx=q.choices.findIndex(s=>s.startsWith(text));assert(idx>=0&&idx<9,text+' '+q.choices);await p.keyboard.press(''+(idx+1));await p.waitForTimeout(250)};
const holdUntil=async(k,f)=>{await p.keyboard.down(k);try{await wait(f)}finally{await p.keyboard.up(k)}};
try {
 const payload=fs.readFileSync(process.env.CHERT_GARAGE_CHECKPOINT || new URL('../../../work/qa/garage/staged-save.json',import.meta.url),'utf8');
 const record=JSON.stringify({revision:12000,version:1,hash:createHash('sha256').update(payload).digest('hex'),payload});
 const key='chert-godot-v1:'+url.pathname.replace(/\/$/,'')+':';
 const fixture=new URL('fixture',url).href;
 await p.route(fixture,r=>r.fulfill({body:'<link rel="icon" href="data:,">',contentType:'text/html'}));await p.goto(fixture);
 await p.evaluate(([k,r])=>localStorage.setItem(k+'0',r),[key,record]);
 await p.goto(url.href);await wait(()=>window.chertQA?.mode==='title',90000);await p.keyboard.press('1');await wait(()=>chertQA.driving,45000);
 assert.equal((await state()).motor_id,'ambulance');
 const start=await state();console.log('begin',start.car,'damage',start.vehicle_damage,'money',start.cash+start.card);
 await holdUntil('w',()=>chertQA.car[0]>-315.0);
 await holdUntil('s',()=>Math.abs(chertQA.motor_speed)<.65);
 await p.keyboard.press('f');await wait(()=>!chertQA.driving);const outside=await state();console.log('exit',outside.hero,'heading',outside.heading);
 // The foreman stands on the north side of the eastbound industrial street.
 await holdUntil('a',()=>chertQA.hero[2]<276.1 || chertQA.context==='employer_brod');
 if((await state()).context!=='employer_brod'){
   const k=(await state()).hero[0]<-310?'w':'s';await holdUntil(k,()=>chertQA.context==='employer_brod');
 }
 await p.keyboard.press('e');await wait(()=>chertQA.panel==='employer');await choice('Покупка и ремонт');await wait(()=>chertQA.panel==='motor_shop');
 await p.screenshot({path:(process.env.CHERT_QA_DIR || '.')+'/garage-estimate.png'});
 await choice('Выправить кузов');await wait(()=>chertQA.vehicle_damage===0);
 await choice('Купить синий');const receipt=await state();console.log('accepted',receipt.cash+receipt.card,receipt.choices);
 await p.reload();await wait(()=>window.chertQA?.mode==='title',90000);await p.keyboard.press('1');await wait(()=>chertQA.mode==='play');const loaded=await state();
 assert.equal(loaded.cash+loaded.card,receipt.cash+receipt.card);assert.equal(loaded.vehicle_damage,0);
 await p.waitForTimeout(600);await p.screenshot({path:(process.env.CHERT_QA_DIR || '.')+'/garage-yard.png'});assert.deepEqual(errors,[]);
 console.log('PASS Chrome van drive, exit, workshop, repair, buy and reload');
} catch(e){console.error('FAIL',e.stack,await state(),errors); await p.screenshot({path:(process.env.CHERT_QA_DIR || '.')+'/garage-fail.png'});process.exitCode=1}finally{await b.close()}
