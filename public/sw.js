// Lanka service worker: installable app shell + offline fallback. Data (Supabase) is never cached.
const VERSION = 'lanka-v1'
const SHELL = new URL('./', self.location).pathname

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(VERSION).then(c => c.add(SHELL)).then(() => self.skipWaiting()))
})

self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k !== VERSION).map(k => caches.delete(k))))
    .then(() => self.clients.claim()))
})

self.addEventListener('fetch', (e) => {
  const req = e.request
  const url = new URL(req.url)
  if (req.method !== 'GET' || url.origin !== self.location.origin || !url.pathname.startsWith(SHELL)) return

  // Pages: network first, fall back to the cached SPA shell (works offline and for deep links).
  if (req.mode === 'navigate') {
    e.respondWith(fetch(req).then((res) => {
      if (res.ok && url.pathname === SHELL) caches.open(VERSION).then(c => c.put(SHELL, res.clone()))
      return res.ok ? res : caches.match(SHELL).then(r => r || res)
    }).catch(() => caches.match(SHELL)))
    return
  }

  // Hashed build assets and icons never change: cache first.
  if (url.pathname.includes('/_nuxt/') || url.pathname.includes('/icons/')) {
    e.respondWith(caches.match(req).then(hit => hit || fetch(req).then((res) => {
      if (res.ok) { const copy = res.clone(); caches.open(VERSION).then(c => c.put(req, copy)) }
      return res
    })))
  }
})
