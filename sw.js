/* HAMSAT PWA shell worker — versioned cache, never caches authenticated API responses. */
const CACHE_NAME = 'hamsat-shell-v48';
const APP_SHELL = [
  './',
  './index.html',
  './manifest.json',
  './icon.svg?v=20261211-green-brand',
  './css/styles.css?v=20261203-hamsat-final-v4',
  './css/manager-frame-animation.css?v=20261203-hamsat-final-me-v3',
  './css/gift-cinematic.css?v=20261203-hamsat-final-gift-v3',
  './css/hamsat-visual-refresh.css?v=20261203-room-v1',
  './css/hamsat-corrections.css?v=20261203-fix1',
  './css/hamsat-main-me-refresh.css?v=20261203-main-me-v1',
  './css/room-premium.css?v=20261203-hamsat-final-room-v3',
  './css/hamsat-ui-repair.css?v=20261211-room-gifts-audio-top-v6',
  './js/app.js?v=20261211-room-gifts-audio-top-v6',
  './assets/me-icons.svg',
  './css/hamsat-main-me-refresh.css',
  './icons/icon-192.png',
  './icons/icon-512.png',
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
