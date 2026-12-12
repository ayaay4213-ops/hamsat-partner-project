/* HAMSAT PWA shell worker — versioned cache, never caches authenticated API responses. */
const CACHE_NAME = 'hamsat-shell-v54';
const APP_SHELL = [
  './',
  './index.html',
  './manifest.json',
  './HAMSAT_ICON_UPLOAD/file_00000000ed008243bbbe53ba993de093%20%D8%A7%D9%8A%D9%82%D9%88%D9%86%D8%A9%20%D9%87%D9%85%D8%B3%D8%A7%D8%AA.png',
  './css/styles.css?v=20261211-global-reset-v1',
  './css/manager-frame-animation.css?v=20261203-hamsat-final-me-v3',
  './css/gift-cinematic.css?v=20261211-royal-cannon-v3',
  './css/hamsat-visual-refresh.css?v=20261203-room-v1',
  './css/hamsat-corrections.css?v=20261203-fix1',
  './css/hamsat-main-me-refresh.css?v=20261203-main-me-v1',
  './css/room-premium.css?v=20261203-hamsat-final-room-v3',
  './css/hamsat-ui-repair.css?v=20261211-moments-dark-v2',
  './js/app.js?v=20261211-authfix-v4',
  './assets/me-icons.svg',
  './css/hamsat-main-me-refresh.css',
  './HAMSAT_ICON_UPLOAD/file_00000000ed008243bbbe53ba993de093%20%D8%A7%D9%8A%D9%82%D9%88%D9%86%D8%A9%20%D9%87%D9%85%D8%B3%D8%A7%D8%AA.png',
  './icons/maskable-512.png',
  './icons/apple-touch-icon-180.png'
];

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    await Promise.allSettled(APP_SHELL.map(path => cache.add(path)));
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(key => key.startsWith('hamsat-shell-') && key !== CACHE_NAME).map(key => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname.startsWith('/rest/') || url.pathname.startsWith('/auth/') || url.pathname.startsWith('/functions/')) return;

  if (request.mode === 'navigate') {
    event.respondWith((async () => {
      try {
        const response = await fetch(request, { cache: 'no-store' });
        if (response && response.ok) {
          const cache = await caches.open(CACHE_NAME);
          cache.put('./index.html', response.clone()).catch(() => {});
        }
        return response;
      } catch {
        return (await caches.match('./index.html')) || (await caches.match('./')) || Response.error();
      }
    })());
    return;
  }

  if (['script', 'style', 'image', 'font'].includes(request.destination)) {
    event.respondWith((async () => {
      const cached = await caches.match(request);
      try {
        // Online-first prevents a previously installed PWA from pinning old UI assets.
        const response = await fetch(request, { cache: 'no-store' });
        if (response && response.ok && response.type === 'basic' && !response.headers.has('set-cookie')) {
          const cache = await caches.open(CACHE_NAME);
          cache.put(request, response.clone()).catch(() => {});
        }
        return response;
      } catch {
        return cached || Response.error();
      }
    })());
  }
});
