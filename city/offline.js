// The site also hosts an older game. Only handle the 3D game's launch page.
// New version first online, last version that *booted* when disconnected.
const base = self.registration.scope;
const shelf = 'chert-pages-v1:' + new URL(base).pathname;
const ready = new URL('playable', base).href;
self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));
self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.mode !== 'navigate' || request.method !== 'GET') return;
  const url = new URL(request.url);
  const plain = url.origin + url.pathname;
  if (plain !== base && plain !== base + 'index.html') return;
  event.respondWith((async () => {
    const forceBackup = url.searchParams.get('lastgood') === '1';
    let response;
    if (!forceBackup) {
      try {
        response = await fetch(request, {cache:'no-cache'});
        if (response.ok) return response;
      } catch {}
    }
    const store = await caches.open(shelf);
    const match = await store.match(ready);
    if (match) return match;
    return response || fetch(request);
  })());
});
