// Guarda o app no aparelho para funcionar no campo, sem internet.
//
// Cada build tem seu próprio cache, com todos os arquivos da mesma versão.
'use strict';

// Trocado pelo tool/build_web.sh.
const VERSION = '__BUILD_ID__';
const PREFIX = 'stolfapp-';
const CACHE = PREFIX + VERSION;

const SHELL = ['./', 'start.js', 'flutter_bootstrap.js', 'manifest.json', 'favicon.svg'];
const ENGINE = 'canvaskit/';
const NOT_NEEDED_OFFLINE = /NOTICES|\.symbols$|\.map$|^icons\/|^version\.json$|^index\.html$/;

const scoped = (path) => new URL(path, self.registration.scope).href;

const store = async (cache, url) => {
  const response = await fetch(url, { cache: 'no-cache' });
  if (!response.ok) throw new Error(`${response.status} ${url}`);
  await cache.put(url, response);
};

const oldCaches = async () =>
  (await caches.keys()).filter((name) => name.startsWith(PREFIX) && name !== CACHE);

// O motor gráfico que este navegador já usava na versão anterior.
const knownEngineFiles = async () => {
  const names = await oldCaches();
  const requests = await Promise.all(
    names.map(async (name) => (await caches.open(name)).keys()),
  );
  const urls = requests.flat().map((request) => request.url);
  return [...new Set(urls.filter((url) => url.startsWith(scoped(ENGINE))))];
};

const install = async () => {
  const manifest = await (await fetch('precache_manifest.json', { cache: 'no-cache' })).json();
  const files = manifest.entries
    .map((entry) => entry.url)
    .filter((url) => !url.startsWith(ENGINE) && !NOT_NEEDED_OFFLINE.test(url));
  const urls = new Set([
    ...SHELL.map(scoped),
    ...files.map(scoped),
    ...(await knownEngineFiles()),
  ]);
  const cache = await caches.open(CACHE);
  await Promise.all([...urls].map((url) => store(cache, url)));
};

const activate = async () => {
  await Promise.all((await oldCaches()).map((name) => caches.delete(name)));
  await self.clients.claim();
};

const keep = async (urls) => {
  const cache = await caches.open(CACHE);
  await Promise.all(
    urls
      .filter((url) => url.startsWith(self.registration.scope))
      .map(async (url) => (await cache.match(url)) ?? store(cache, url).catch(() => {})),
  );
};

// O Safari só toca áudio que responde a pedidos parciais.
const partial = async (response, range) => {
  const match = /^bytes=(\d+)-(\d*)$/.exec(range ?? '');
  if (!match) return response;
  const body = await response.arrayBuffer();
  const start = Number(match[1]);
  const end = Math.min(match[2] ? Number(match[2]) : Infinity, body.byteLength - 1);
  const headers = new Headers(response.headers);
  headers.set('Content-Range', `bytes ${start}-${end}/${body.byteLength}`);
  headers.set('Content-Length', String(end - start + 1));
  return new Response(body.slice(start, end + 1), { status: 206, headers });
};

const respond = async (request) => {
  const cache = await caches.open(CACHE);
  const target = request.mode === 'navigate' ? scoped('./') : request;
  const cached = await cache.match(target);
  return cached ? partial(cached, request.headers.get('range')) : fetch(request);
};

self.addEventListener('install', (event) => event.waitUntil(install()));
self.addEventListener('activate', (event) => event.waitUntil(activate()));

self.addEventListener('message', (event) => {
  switch (event.data?.type) {
    case 'activate':
      self.skipWaiting();
      break;
    case 'keep':
      event.waitUntil(keep(event.data.urls));
      break;
    default:
      break;
  }
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method === 'GET' && request.url.startsWith(self.registration.scope)) {
    event.respondWith(respond(request));
  }
});
