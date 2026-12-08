import fs from 'node:fs';
import path from 'node:path';
import {gunzipSync} from 'node:zlib';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {chromium} from 'playwright-core';
const url=process.env.CHERT_URL || 'http://127.0.0.1:8766/chert/?qa=1';
const base=new URL(url).origin, id='leisure_bereg_surf';
const artifactDir=path.resolve(process.env.CHERT_QA_DIR || 'work/browser/victory');
fs.mkdirSync(artifactDir,{recursive:true});
const payload=process.env.CHERT_CHECKPOINT
 ? fs.readFileSync(process.env.CHERT_CHECKPOINT,'utf8')
 : gunzipSync(fs.readFileSync(new URL('fixtures/kunis-hall-19.json.gz',import.meta.url))).toString('utf8');
const record=JSON.stringify({version:1,revision:1,hash:createHash('sha256').update(payload).digest('hex'),payload});
const browser=await chromium.launch({channel:'chrome',headless:true}),page=await browser.newPage({viewport:{width:1360,height:840}}), errors=[];
page.on('pageerror',e=>errors.push(String(e)));page.on('console',m=>{if(m.type()==='error'&&!m.text().includes('404'))errors.push(m.text())});
const qa=()=>page.evaluate(()=>window.chertQA),press=k=>page.keyboard.press(k);
const wait=(f,arg,t=16000)=>page.waitForFunction(f,arg,{timeout:t,polling:55});
const is=(k,v)=>wait(([k,v])=>window.chertQA?.[k]===v,[k,v]);
const snap=n=>page.screenshot({path:path.join(artifactDir,n+'.png')});
const stored=()=>page.evaluate(()=>JSON.parse([0,1].map(i=>JSON.parse(chertStorage.read(i)||'null')).filter(Boolean).sort((a,b)=>b.revision-a.revision)[0].payload).dinner);
const move=async(k,axis,goal,way)=>{
 await page.keyboard.down(k);
 try{await wait(([axis,goal,way])=>way*(chertQA.hero[axis]-goal)>=0,[axis,goal,way],22000);}finally{await page.keyboard.up(k);}
 await page.waitForTimeout(150);console.log('walk',k,goal,(await qa()).hero);
};
try{
 await page.goto(base+'/');await page.evaluate(r=>localStorage.setItem('chert-godot-v1:/chert:0',r),record);
 await page.goto(url);await is('mode','title');await press('1');await is('context','kunis_hall');
 await press('e');await is('panel','mayor');await snap('papers');await press('2');await is('panel','mayor');
 await wait(()=>JSON.parse([0,1].map(i=>JSON.parse(chertStorage.read(i)||'null')).filter(Boolean).sort((a,b)=>b.revision-a.revision)[0].payload).dinner.mayor.betrayed);
 assert.equal(Object.keys((await stored()).reputation.qualified).length,19);await press('Escape');await is('mode','play');
 await move('s',2,-1142,1);await move('a',0,4166.7,-1);await is('context',id);
 await press('e');await is('panel','venue_catalog');await snap('before-refusal');await press('2');
 const done=await stored();await snap('refusal');assert.equal(Object.keys(done.reputation.qualified).length,20);assert.equal(done.reputation.final.site,id);assert.equal(done.reputation.final.evaded_capture,true);
 await press('Escape');await is('panel','reputation_final');await snap('award');
 await page.reload();await is('mode','title');await press('1');await is('panel','reputation_final');await snap('restored-award');
 await press('1');await is('mode','play');await page.reload();await is('mode','title');await press('1');await is('mode','play');
 await press('Tab');await is('panel','phone');await press('3');await is('panel','reputation_final');
 assert.equal((await stored()).campaign.reputation_seen,true);assert.equal(Object.keys((await stored()).reputation.qualified).length,20);await press('1');await is('mode','play');
 await press('Tab');await is('panel','phone');await press((await qa()).incoming?'6':'5');await is('panel','atlas');await snap('red-region-map');
 assert.deepEqual(errors,[]);
 console.log('PASS',await browser.version(),done.reputation.final,'two page reloads and review from phone, no runtime errors');
}catch(e){console.log('FAILED',await qa(),errors);await snap('failure');throw e;}finally{await browser.close();}
