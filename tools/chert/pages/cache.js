// Capture a validated snapshot of this exact launcher before the engine starts.
// Audio worklets, title art, Godot bootstrap and the block list live in the HTML.
(() => {
  'use strict';
  const manifest = window.chertRelease;
  const root = new URL('./', location.href);
  const fetchFile = window.fetch.bind(window);
  const cacheName = 'chert-pages-v1:' + root.pathname;
  const playable = new URL('playable', root).href;
  const note = document.getElementById('transfer');
  const info = window.chertTransfer = {
    bytes:0, local:0, total:manifest.transfer, retries:0, chunks:0, missing:0,
    release:manifest.name, complete:false, offline:false
  };
  const hasBackup = new URL(location.href).searchParams.get('lastgood') === '1';
  if (hasBackup) {
    const clean = new URL(location.href);
    clean.searchParams.delete('lastgood');
    history.replaceState(null, '', clean);
  }
  const mb = n => (n / 1048576).toLocaleString('ru-RU',{maximumFractionDigits:1});
  function refresh() {
    if (note) note.textContent = info.complete ?
      (info.offline ? 'Игра в кэше' : 'Открываем город') + '   ·   ' + manifest.name :
      (info.local ? 'Из кэша ' + mb(info.local) + ' МБ    ·    ' : '') +
      'Из сети ' + mb(info.bytes) + ' МБ    ·    Всего ' + mb(info.total) + ' МБ';
    if (!info.complete && typeof window.chertKeepAlive === 'function') window.chertKeepAlive();
  }
  let store = null;
  const opened = (async () => {
    try { store = await caches.open(cacheName); } catch {}
    if (!store) return;
    try {
      const previous = await store.match(playable);
      if (previous?.headers.get('X-Chert-Release') && previous.headers.get('X-Chert-Release') !== manifest.name) {
        const link = document.getElementById('fallback');
        const url = new URL(location.href);
        url.searchParams.set('lastgood','1');
        link.href = url.href;
        link.textContent = 'Открыть предыдущую версию';
        link.dataset.available = '1';
      }
    } catch {}
  })();
  let service = Promise.resolve(null);
  if ('serviceWorker' in navigator) {
    service = navigator.serviceWorker.register(new URL('offline.js',root),{scope:root.href,updateViaCache:'none'})
      .then(() => navigator.serviceWorker.ready).catch(() => null);
  }
  let ready = false;
  let published = false;
  window.chertCacheReady = async () => {
    ready = true;
    if (!info.complete || info.missing || !store || published) return;
    published = true;
    if (!await service) return;
    try {
      // Never displace a working copy with an incomplete download.
      const before = await store.match(playable);
      const lastTime = Number(before?.headers.get('X-Chert-Created') || 0);
      if (lastTime > manifest.created || hasBackup) return;
      if (before?.headers.get('X-Chert-Release') !== manifest.name) {
        // Read the actual delivered HTML. Never store the live DOM or any
        // player data, browser extension markup, or modified scripts.
        const page = await fetchFile(location.href,{cache:'force-cache'});
        if (!page.ok) return;
        const source = await page.text();
        if (!source.includes('<meta name="chert-release" content="'+manifest.name+'">') ||
            !source.trimEnd().endsWith('</html>')) return;
        await store.put(playable, new Response(source, {headers:{
          'Content-Type':'text/html; charset=utf-8', 'X-Chert-Release':manifest.name,
          'X-Chert-Created': String(manifest.created)
        }}));
      }
      info.offline = true;
      refresh();
      // Keep the active and preceding manifests. Never touch other games,
      // actual save slots, or a second release still being downloaded.
      const history = new URL('kept',root).href;
      const beforeList = await store.match(history);
      const batches = beforeList ? await beforeList.json() : [];
      if (batches[0]?.name === manifest.name) return;
      const now = {name:manifest.name,keys:Object.values(manifest.files).flat().map(part => part[0])};
      const protectedKeys = new Set([...now.keys, ...(batches[0]?.keys || [])]);
      const stale = (batches[1]?.keys || []).filter(key => !protectedKeys.has(key));
      await store.put(history,new Response(JSON.stringify([now,...batches.slice(0,1)])));
      for (const key of stale) await store.delete(blockURL(key));
    } catch {}
  };
  function blockURL(hash) {
    return new URL('blocks/'+hash+'.bin', root).href;
  }
  async function checked(buffer, hash, size) {
    if (!buffer || buffer.byteLength !== size) return false;
    const digest = new Uint8Array(await crypto.subtle.digest('SHA-256',buffer));
    return Array.from(digest, b => b.toString(16).padStart(2,'0')).join('') === hash;
  }
  const delay = n => new Promise(resolve => setTimeout(resolve,n));
  const received = new Set();
  async function load(part) {
    const [hash, size, length, compressed] = part;
    let fromStore = false;
    await opened;
    const address = blockURL(hash);
    let block;
    if (store) {
      try {
        const response = await store.match(address);
        if (response && await checked(block = await response.arrayBuffer(), hash, size)) {
          fromStore = true;
        } else block = null;
      } catch { block=null; }
    }
    if (!block) {
      for (let n=0; n<4; n++) {
        if (n) { info.retries++; await delay(370 * n * n); }
        try {
          const response = await fetchFile(address,{cache:n?'reload':'default',credentials:'omit'});
          if (!response.ok) throw new Error('HTTP '+response.status);
          block = await response.arrayBuffer();
          if (!await checked(block,hash,size)) throw new Error('Неполный блок');
          try {
            if (store) await store.put(address,new Response(block));
            else info.missing++;
          } catch { info.missing++; }
          break;
        } catch (error) {
          block=null;
          if (n===3 || !navigator.onLine) throw error;
        }
      }
    }
    let raw = block;
    if (compressed) {
      const stream = new Response(block).body.pipeThrough(new DecompressionStream('gzip'));
      raw = await new Response(stream).arrayBuffer();
    }
    if (raw.byteLength !== length) throw new Error('Файл не распаковался');
    // The engine may retry an entire stream after losing just one block.
    if (!received.has(part)) {
      received.add(part);
      if (fromStore) info.local += size;
      else info.bytes += size;
      info.chunks++;
    }
    info.complete = info.local + info.bytes === info.total;
    refresh();
    if (ready && info.complete) window.chertCacheReady();
    return new Uint8Array(raw);
  }
  function archive(ext) {
    const parts = manifest.files[ext];
    const size = parts.reduce((n,part) => n+part[2],0);
    let next=0, sent=0, cancelled=false;
    const incoming = [];
    function queue() {
      while (!cancelled && incoming.length < (ext === 'wasm' ? 2 : 3) && next < parts.length) {
        incoming.push(load(parts[next++]).catch(error=>({error})));
      }
    }
    const stream = new ReadableStream({
      async pull(controller) {
        queue();
        const data = await incoming.shift();
        if (cancelled) return;
        if (data.error) {cancelled=true; controller.error(data.error); return;}
        controller.enqueue(data);
        if (++sent===parts.length) controller.close();
        else queue();
      },
      cancel(){cancelled=true;}
    });
    return new Response(stream,{headers:{
      'Content-Type':ext==='wasm'?'application/wasm':'application/octet-stream',
      'Content-Length':String(size)
    }});
  }
  window.fetch = function(input, options) {
    const address = new URL(input instanceof Request ? input.url : input, root).href;
    for (const ext of ['wasm','pck']) {
      if (address === root.href+'index.'+ext) return Promise.resolve(archive(ext));
    }
    return fetchFile(input,options);
  };
  refresh();
})();
