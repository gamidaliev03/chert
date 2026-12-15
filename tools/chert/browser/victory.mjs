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
const browser=await chromium.launch({...(process.env.CHERT_BROWSER?{executablePath:process.env.CHERT_BROWSER}:{channel:'chrome'}),headless:true}),page=await browser.newPage({viewport:{width:1360,height:840}}), errors=[];
page.on('pageerror',e=>errors.push(String(e)));page.on('console',m=>{if(m.type()==='error'&&!m.text().includes('404'))errors.push(m.text())});
const qa=()=>page.evaluate(()=>window.chertQA),press=k=>page.keyboard.press(k);
const wait=(f,arg,t=50000)=>page.waitForFunction(f,arg,{timeout:t,polling:55});
const is=(k,v)=>wait(([k,v])=>window.chertQA?.[k]===v,[k,v]);
const snap=n=>page.screenshot({path:path.join(artifactDir,n+'.png')});
const stored=()=>page.evaluate(()=>JSON.parse([0,1].map(i=>JSON.parse(chertStorage.read(i)||'null')).filter(Boolean).sort((a,b)=>b.revision-a.revision)[0].payload).dinner);
const choose=async text=>{
 const {panel,choices}=await qa();
 const i=choices.findIndex(s=>s.startsWith(text));
 assert.ok(i>=0,`${panel} has no "${text}" in ${choices.join(' | ')}`);
 if(i<9) return press(String(i+1));
 await press('Home');
 for(let step=0;step<i;step++) await press('s');
 await press('Enter');
};
const toSurfClub=async()=>{
 // Keep the original 19/20 fixture. A vendor, rather than the campaign
 // editor, delivers the last refusal. Walk via the in-world phone marker.
 await press('Tab');await is('panel','phone');await choose('Куда сходить');
 await is('panel','recreation_map');await choose('Рядом со мной');
 await is('panel','recreation_list');
 const club='Пенный гребень';
 for(let i=0;i<4;i++){
  const {choices}=await qa();
  if(choices.some(s=>s.startsWith(club)))break;
  await choose('Дальше');
  await wait(first=>chertQA.choices[0]!==first,choices[0]);
 }
 await choose(club);await is('panel','recreation_card');await snap('destination');
 await choose('Отметить вход');await is('mode','play');
 // A nearby bend can replace the club name with «Поворот» on the HUD.
 await wait(()=>chertQA.nav_pin?.length===2 &&
  Math.hypot(chertQA.nav_pin[0]-chertQA.hero[0],chertQA.nav_pin[1]-chertQA.hero[2])<120,null,10000);
 // At the hall the camera faces north. Pass the east side of the shopping
 // centre instead of cutting through its loading bay, then use the HUD pin.
 for(const [key,axis,goal] of [['d',0,4182],['s',2,-1149.8]]){
  await page.keyboard.down(key);
  try{await wait(([axis,goal])=>chertQA.hero[axis]>=goal,[axis,goal],20000);}
  finally{await page.keyboard.up(key);}
 }
 await page.keyboard.down('x');
 await wait(()=>Math.abs(chertQA.heading)>1.35,null,4000);
 for(const key of ['Shift','w']) await page.keyboard.down(key);
 try{await is('context',id);}
 finally{for(const key of ['w','Shift','x']) await page.keyboard.up(key);}
 await snap('entrance');
};
try{
 await page.goto(base+'/');await page.evaluate(([r,p])=>localStorage.setItem('chert-godot-v1:'+p+':0',r),[record,new URL(url).pathname.replace(/(?:\/index\.html|\/)$/,'')]);
 await page.goto(url);await is('mode','title');await press('1');await is('context','kunis_hall');
 await press('e');await is('panel','mayor');await snap('papers');await press('2');await is('panel','mayor');
 await wait(()=>JSON.parse([0,1].map(i=>JSON.parse(chertStorage.read(i)||'null')).filter(Boolean).sort((a,b)=>b.revision-a.revision)[0].payload).dinner.mayor.betrayed);
 assert.equal(Object.keys((await stored()).reputation.qualified).length,19);await press('Escape');await is('mode','play');
 await toSurfClub();
 await press('e');await is('panel','venue_catalog');await snap('before-refusal');await press('2');
 const done=await stored();await snap('refusal');assert.equal(Object.keys(done.reputation.qualified).length,20);assert.equal(done.reputation.final.site,id);assert.equal(done.reputation.final.evaded_capture,true);
 await press('Escape');await is('panel','reputation_final');await snap('award');
 await page.reload();await is('mode','title');await press('1');await is('panel','reputation_final');await snap('restored-award');
 await press('1');await is('mode','play');await page.reload();await is('mode','title');await press('1');await is('mode','play');
 await press('Tab');await is('panel','phone');await choose('Итог кампании');await is('panel','reputation_final');await snap('phone-award');
 assert.equal((await stored()).campaign.reputation_seen,true);assert.equal(Object.keys((await stored()).reputation.qualified).length,20);await press('1');await is('mode','play');
 await press('Tab');await is('panel','phone');await choose('Карта региона');await is('panel','atlas');await snap('red-region-map');
 assert.deepEqual(errors,[]);
 console.log('PASS',await browser.version(),done.reputation.final,'two page reloads and review from phone, no runtime errors');
}catch(e){console.log('FAILED',await qa(),errors);await snap('failure');throw e;}finally{await browser.close();}
