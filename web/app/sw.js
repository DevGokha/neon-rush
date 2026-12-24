// Keep game accounts and saves online. Never cache API responses.
self.addEventListener('fetch', event => {
 if (event.request.mode !== 'navigate') return;
 event.respondWith(fetch(event.request).catch(() => new Response(
  '<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1"><title>Neon Rush</title><body style="background:#090c27;color:white;text-align:center;padding:20vh 1rem;font:18px system-ui"><h1 style="color:#39edff">NEON RUSH</h1><p>Reconnect to the internet to play.</p><a style="color:#39edff" href="/">Try again</a>',
  {headers:{'Content-Type':'text/html;charset=utf-8','Cache-Control':'no-store'}}
 )));
});
