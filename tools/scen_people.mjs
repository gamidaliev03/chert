// Проверка модуля людей: жители, LOD, разговоры, стук, дождь, убежища.
// Запуск: tools/g.sh tools/scen_people.mjs
export default async ({ goto, eval: ev, shot, sleep, key, press, logs, errors }) => {
  const url = process.env.URL || 'file://' + process.cwd() + '/chert.html';
  await goto(url);
  await sleep(6000);
  await ev('__dbg.start(true)');
  await sleep(2500);

  const info = () => ev('JSON.stringify({frames:__dbg.frames, people:(__dbg.W.people||[]).length, houses:(__dbg.W.houses||[]).length, hideouts:(__dbg.W.hideouts||[]).length, inst:__dbg.scene.children.filter(o=>o.isInstancedMesh).map(o=>o.count), near:(__dbg.call("npcs")||[]).filter(n=>n.h).length, vis:(()=>{let k=0;__dbg.scene.traverse(o=>{if((o.isMesh||o.isPoints||o.isSprite||o.isLine)&&o.visible)k++;});return k;})(), pos:[+__dbg.PL.x.toFixed(1),+__dbg.PL.z.toFixed(1)]})');
  // настоящие draw calls: копим renderer.info за несколько кадров (autoReset выключен)
  const draw = async () => {
    await ev('__dbg.renderer.info.autoReset=false; __dbg.renderer.info.reset(); __dbg.__f0=__dbg.frames;');
    await sleep(700);
    const d = await ev('JSON.stringify({f:__dbg.frames-__dbg.__f0, calls:__dbg.renderer.info.render.calls, tris:__dbg.renderer.info.render.triangles})');
    const o = JSON.parse(d);
    const p = await ev('(function(){ var k=0; __dbg.scene.traverse(function(o){ if(o.userData&&o.userData.ai===1){ o.traverse(function(c){ if(c.isMesh&&c.visible) k++; }); } }); var inst=0; __dbg.scene.children.forEach(function(o){ if(o.isInstancedMesh&&o.visible&&o.count>0) inst++; }); return JSON.stringify({people:k, instMeshes:inst}); })()');
    const pp = JSON.parse(p);
    return 'frames=' + o.f + ' calls/frame=' + (o.calls / Math.max(1, o.f)).toFixed(1) + ' tris/frame=' + (o.tris / Math.max(1, o.f)).toFixed(0) + ' | drawCallsлюдей=' + pp.people + ' + инстансов=' + pp.instMeshes;
  };

  console.log('START', await info());
  console.log('DRAW start', await draw());
  await shot('shots/people_1_start.png');

  // --- площадь: толпа в городе ---
  await ev('(function(){ var t=__dbg.W.cfg.town; __dbg.PL.x=t.x+1; __dbg.PL.z=t.z+30; __dbg.PL.y=__dbg.fn.heightAt(t.x+1,t.z+30); __dbg.CAM.yaw=0; __dbg.CAM.pitch=-0.16; __dbg.CAM.dist=10; })()');
  await sleep(3200);
  console.log('TOWN', await info());
  console.log('DRAW town', await draw());
  await shot('shots/people_2_town.png');
  await ev('__dbg.CAM.pitch=-0.55; __dbg.CAM.dist=17;');
  await sleep(1400);
  await shot('shots/people_2b_town_top.png');
  await ev('__dbg.CAM.pitch=-0.16; __dbg.CAM.dist=10;');
  await sleep(800);

  // --- разговор с жителем ---
  const talk = await ev('(function(){ var ns=__dbg.call("npcs")||[]; var b=null,bd=1e9; for (var i=0;i<ns.length;i++){ var d=Math.hypot(ns[i].x-__dbg.PL.x, ns[i].z-__dbg.PL.z); if(d<bd && ns[i].role!=="mother"){bd=d;b=ns[i];} } if(!b) return "нет никого"; __dbg.call("talkTo", b); return b.name+" ("+b.role+") d="+bd.toFixed(1); })()');
  console.log('TALK', talk);
  await sleep(900);
  await shot('shots/people_3_talk.png');
  await ev('__dbg.UI.dlg ? (function(){var o=__dbg.UI.dlg; if(o.opts&&o.opts[0]) __dbg.call("talkTo", o.npc||null);})() : 0');
  await ev('__dbg.UI.dlg = null; document.getElementById("dialog").classList.add("hidden");');
  await sleep(300);

  // --- стук в дверь ---
  const knock = await ev('(function(){ var ps=__dbg.W.people||[]; for(var i=0;i<ps.length;i++){ if(ps[i].home && ps[i].home.door){ __dbg.PL.x=ps[i].home.door[0]+1.2; __dbg.PL.z=ps[i].home.door[1]+1.2; var r=__dbg.call("knock", ps[i].home); return JSON.stringify({state:r.state, person:r.person&&r.person.name, residents:(ps[i].home.residents||[]).length}); } } return "нет домов"; })()');
  console.log('KNOCK', knock);
  await sleep(900);
  await shot('shots/people_4_knock.png');
  await ev('__dbg.UI.dlg = null; document.getElementById("dialog").classList.add("hidden");');
  await sleep(300);

  // --- дождь: зонты у половины ---
  await ev('(function(){ var t=__dbg.W.cfg.town; __dbg.PL.x=t.x+1; __dbg.PL.z=t.z+30; __dbg.G.weather.kind="rain"; __dbg.G.weather.t=9999; })()');
  await sleep(4500);
  const rain = await ev('JSON.stringify({envRain:+__dbg.ENV.rain.toFixed(2), umb:(__dbg.W.people||[]).filter(p=>p.umb).length, wet:(__dbg.W.people||[]).filter(p=>p.wet>0.2).length, calls:__dbg.renderer.info.render.calls, inst:__dbg.scene.children.filter(o=>o.isInstancedMesh).map(o=>o.count)})');
  console.log('RAIN', rain);
  console.log('DRAW rain', await draw());
  await shot('shots/people_5_rain.png');

  // --- снег ---
  await ev('__dbg.G.weather.kind="snow"; __dbg.G.weather.t=9999;');
  await sleep(3500);
  console.log('SNOW', await ev('JSON.stringify({snow:(__dbg.W.people||[]).filter(p=>p.hat).length, calls:__dbg.renderer.info.render.calls})'));
  await shot('shots/people_6_snow.png');
  await ev('__dbg.G.weather.kind="clear"; __dbg.G.weather.t=9999;');
  await sleep(2000);

  // --- убежище без погони ---
  const hide = await ev('(function(){ var hs=__dbg.W.hideouts||[]; if(!hs.length) return "нет убежищ"; var h=hs[0]; __dbg.PL.x=h.x; __dbg.PL.z=h.z; __dbg.CAM.yaw=1.2; __dbg.CAM.pitch=-0.2; return h.id+" @ "+h.x.toFixed(0)+","+h.z.toFixed(0); })()');
  console.log('HIDE', hide);
  await sleep(1800);
  console.log('HIDEIN', await ev('JSON.stringify({hidden:__dbg.PL.hidden, wanted:__dbg.G.wanted})'));
  await shot('shots/people_7_hideout.png');

  // --- убежище с погоней: палатку жгут ---
  await ev('(function(){ var hs=__dbg.W.hideouts||[]; var h=hs[1]||hs[0]; __dbg.PL.hidden=false; __dbg.PL.x=h.x+18; __dbg.PL.z=h.z+6; __dbg.G.wanted=1; __dbg.G.wantedBy="collector"; })()');
  await sleep(2600);
  console.log('TAIL', await ev('JSON.stringify({chase:(__dbg.call("npcs")||[]).filter(n=>n.role==="collector").length, wanted:__dbg.G.wanted})'));
  await ev('(function(){ var hs=__dbg.W.hideouts||[]; var h=hs[1]||hs[0]; __dbg.PL.x=h.x; __dbg.PL.z=h.z; })()');
  await sleep(6500);
  console.log('BURN', await ev('JSON.stringify({alive:(__dbg.W.hideouts||[]).map(h=>h.alive), flags:Object.keys(__dbg.G.flags).filter(k=>k.indexOf("hide_")===0), wanted:__dbg.G.wanted, hidden:__dbg.PL.hidden, dbg:window.__aidbg})'));
  await shot('shots/people_8_burn.png');

  // --- реакции NPC на предметы и действия ---
  const react = await ev('(function(){ var ns=__dbg.call("npcs")||[]; var errs=[]; var kinds=["hit","kick","push","splash","smell","noise","see","gift","scare"]; var items=["socks","smoke","cracker","pie","spray","banana","decoy","swatter","gum","wipes","potion","cloak","pad","soap","energy","disguise"]; var n=0; for(var i=0;i<ns.length && i<6;i++){ for(var k=0;k<kinds.length;k++){ try{ __dbg.call("npcReact", ns[i], kinds[k], 7, items[k]); n++; }catch(e){ errs.push(kinds[k]+": "+e.message); } } } return JSON.stringify({reacted:n, errs:errs}); })()');
  console.log('REACT', react);
  await ev('__dbg.UI.dlg = null; document.getElementById("dialog").classList.add("hidden");');

  // --- ночной стук ---
  await ev('__dbg.G.time = 0.96;');
  await sleep(700);
  console.log('NIGHTKNOCK', await ev('(function(){ var ps=__dbg.W.people||[]; for(var i=0;i<ps.length;i++){ if(ps[i].home && ps[i].home.door){ var r=__dbg.call("knock", ps[i].home); return JSON.stringify({state:r.state, person:r.person&&r.person.name}); } } return "нет домов"; })()'));
  await ev('__dbg.UI.dlg = null; document.getElementById("dialog").classList.add("hidden");');
  await sleep(300);

  console.log('INFO', await info());
  console.log('ERRORS', errors.length);
};
