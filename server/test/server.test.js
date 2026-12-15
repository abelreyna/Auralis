import assert from 'node:assert/strict';
import { test } from 'node:test';

import { verifyAppCheck } from '../src/appcheck.js';
import { clientId, handleRequest, parseQuery } from '../src/http.js';
import { SongStore } from '../src/store.js';
import { durationSeconds } from '../src/youtube.js';

const SECRET = 'clave-de-prueba-que-no-debe-salir';

/** Como el almacenamiento de Cloudflare, en memoria y con esperas. */
class FakeStorage {
  data = new Map();
  async get(key) {
    await new Promise(setImmediate);
    if (!Array.isArray(key)) return structuredClone(this.data.get(key));
    return new Map(key.filter((k) => this.data.has(k)).map((k) => [k, this.data.get(k)]));
  }
  async put(key, value) {
    await new Promise(setImmediate);
    const all = typeof key === 'string' ? { [key]: value } : key;
    for (const [k, v] of Object.entries(all)) this.data.set(k, structuredClone(v));
  }
  async delete(keys) {
    assert.ok(keys.length <= 128);
    keys.forEach((key) => this.data.delete(key));
  }
  async list({ limit, startAfter }) {
    const keys = [...this.data.keys()].sort().filter((k) => !startAfter || k > startAfter);
    return new Map(keys.slice(0, limit).map((k) => [k, this.data.get(k)]));
  }
}

function fakeYoutube() {
  const calls = { search: 0, videos: 0, playlistItems: 0 };
  let failure = null;
  const fetcher = async (href, options) => {
    const url = new URL(href);
    const path = url.pathname.split('/').pop();
    calls[path]++;
    assert.equal(url.host, 'www.googleapis.com');
    assert.equal(options.headers['X-Goog-Api-Key'], SECRET);
    assert.ok(!href.includes(SECRET));
    await new Promise(setImmediate);
    if (failure) return Response.json(failure.body, { status: failure.status });
    if (path === 'search') return Response.json({ items: [{ id: { videoId: 'abc' } }, { id: {} }] });
    if (path === 'playlistItems')
      return Response.json({ items: [{ contentDetails: { videoId: 'abc' } }] });
    return Response.json({
      items: [
        {
          id: 'abc',
          snippet: { title: 'Motor y motivo', channelTitle: 'Grupo 5 - Topic', thumbnails: {} },
          contentDetails: { duration: 'PT4M5S' },
          status: { embeddable: true },
        },
      ],
    });
  };
  return { calls, fetcher, fail: (value) => (failure = value) };
}

function setup(vars = {}) {
  const youtube = fakeYoutube();
  const time = { now: Date.UTC(2026, 11, 15, 18) };
  const env = { YOUTUBE_API_KEY: SECRET, DAILY_UNITS: '8000', DAILY_PER_CLIENT: '100', ...vars };
  const storage = new FakeStorage();
  const store = new SongStore({ storage, env, fetcher: youtube.fetcher, clock: () => time.now });
  return { store, storage, youtube, time, env };
}

const search = (text) => ({ type: 'search', text, region: 'PE', lang: 'es' });

test('solo acepta consultas con la forma exacta', () => {
  const ok = (path) => parseQuery(new URL(`https://x.dev${path}`));
  assert.deepEqual(ok('/v1/search?q=Motor%20%20y&region=PE&lang=es'), search('Motor y'));
  assert.deepEqual(ok('/v1/playlist?id=PLabc_-1&region=PE'), {
    type: 'playlist',
    id: 'PLabc_-1',
    region: 'PE',
  });
  for (const bad of [
    '/',
    '/v1/search',
    '/v1/search?q=&region=PE&lang=es',
    '/v1/search?q=%00%E2%80%AE&region=PE&lang=es',
    `/v1/search?q=${'a'.repeat(101)}&region=PE&lang=es`,
    '/v1/search?q=a&region=pe&lang=es',
    '/v1/search?q=a&region=PE&lang=es&key=otra',
    '/v1/search?q=a&q=b&region=PE&lang=es',
    '/v1/search?q=a&region=PE&lang=../',
    '/v1/playlist?id=../videos&region=PE',
    '/v1/playlist?id=a%26key%3D1&region=PE',
    '/v1/videos?id=a&region=PE',
    '/__proto__?q=a',
    '/constructor?q=a',
  ]) {
    assert.equal(ok(bad), null, bad);
  }
});

test('5000 personas buscando lo mismo gastan una búsqueda', async () => {
  const { store, youtube } = setup();
  const results = await Promise.all(
    Array.from({ length: 5000 }, (_, i) =>
      store.songs(search(i % 2 ? 'Motor y Motivo' : 'MÓTOR y motivo'), `c${i}`),
    ),
  );
  assert.ok(results.every((result) => result.status === 'ok' && result.songs.length === 1));
  assert.deepEqual(results[0].songs[0], {
    id: 'abc',
    titulo: 'Motor y motivo',
    artista: 'Grupo 5',
    miniatura: '',
    duracion_s: 245,
  });
  assert.equal(youtube.calls.search, 1);
});

test('una avalancha de búsquedas distintas no pasa del cupo', async () => {
  const { store, youtube } = setup();
  const results = await Promise.all(
    Array.from({ length: 3000 }, (_, i) => store.songs(search(`canción ${i}`), `c${i}`)),
  );
  const done = results.filter((result) => result.status === 'ok').length;
  assert.equal(done, Math.floor(8000 / 101));
  assert.equal(youtube.calls.search, done);
  assert.ok(results.every(({ status }) => status === 'ok' || status === 'quota'));
});

test('una sola conexión no gasta el cupo de todos', async () => {
  const { store } = setup({ DAILY_PER_CLIENT: '5' });
  const attack = await Promise.all(
    Array.from({ length: 200 }, (_, i) => store.songs(search(`x${i}`), 'atacante')),
  );
  assert.equal(attack.filter((result) => result.status === 'ok').length, 5);
  assert.equal((await store.songs(search('otra'), 'vecino')).status, 'ok');
});

test('sin cupo se usa la copia anterior y no se insiste', async () => {
  const { store, youtube, time } = setup();
  await store.songs(search('a'), 'c');
  time.now += 8 * 24 * 3600 * 1000;
  youtube.fail({
    status: 403,
    body: { error: { message: SECRET, errors: [{ reason: 'quotaExceeded' }] } },
  });
  assert.equal((await store.songs(search('a'), 'c')).status, 'ok');
  const before = youtube.calls.search;
  for (let i = 0; i < 50; i++) {
    assert.equal((await store.songs(search(`n${i}`), 'c')).status, 'quota');
  }
  assert.equal(youtube.calls.search, before);
});

test('el cupo se renueva al día siguiente y la limpieza borra lo viejo', async () => {
  const { store, storage, time } = setup({ DAILY_UNITS: '101' });
  assert.equal((await store.songs(search('a'), 'c')).status, 'ok');
  assert.equal((await store.songs(search('b'), 'c')).status, 'quota');
  time.now += 24 * 3600 * 1000;
  assert.equal((await store.songs(search('b'), 'c')).status, 'ok');
  for (let i = 0; i < 1500; i++) storage.data.set(`n:2020-01-01:${i}`, 1);
  assert.equal(await store.cleanUp(), 4);
  time.now += 40 * 24 * 3600 * 1000;
  assert.equal(await store.cleanUp(), 0);
});

const request = (path, options) => new Request(`https://x.dev${path}`, options);
const SEARCH = '/v1/search?q=a&region=PE&lang=es';
const open = { PER_MINUTE: { limit: async () => ({ success: true }) }, REQUIRE_APP_CHECK: 'false' };

test('respuestas: métodos, límites, errores y sin filtrar la clave', async () => {
  const songs = async () => ({ status: 'ok', songs: [] });
  const status = async (path, options, env = open, fn = songs) =>
    (await handleRequest(request(path, options), env, fn)).status;
  assert.equal(await status(SEARCH), 200);
  assert.equal(await status(SEARCH, { method: 'POST', body: 'x' }), 405);
  assert.equal(await status(`/v1/search?q=${'a'.repeat(3000)}`), 414);
  assert.equal(await status('/v1/otra'), 400);
  const slow = { ...open, PER_MINUTE: { limit: async () => ({ success: false }) } };
  assert.equal(await status(SEARCH, {}, slow), 429);
  assert.equal(await status(SEARCH, {}, open, async () => ({ status: 'quota' })), 503);
  assert.equal(await status(SEARCH, {}, open, async () => ({ status: 'client-limit' })), 429);
  // Si falta la configuración, se cierra en vez de abrirse.
  assert.equal(await status(SEARCH, {}, { ...open, REQUIRE_APP_CHECK: undefined }), 401);

  const broken = await handleRequest(request(SEARCH), open, async () => {
    throw new Error(`fallo con ${SECRET}`);
  });
  assert.equal(broken.status, 500);
  assert.ok(!(await broken.text()).includes(SECRET));
  assert.equal(broken.headers.get('Access-Control-Allow-Origin'), null);
});

test('la conexión se guarda sin la dirección IP', async () => {
  const id = await clientId('190.12.1.1', '2026-12-15');
  assert.match(id, /^[0-9a-f]{24}$/);
  assert.notEqual(id, await clientId('190.12.1.1', '2026-12-16'));
  assert.equal(
    await clientId('2800:200:1:2:aaaa::1', 'd'),
    await clientId('2800:200:1:2:bbbb::9', 'd'),
  );
});

test('App Check: solo pasa la prueba firmada por Google para esta app', async () => {
  const env = { FIREBASE_PROJECT_NUMBER: '123', FIREBASE_APP_ID: '1:123:android:abc' };
  const algorithm = {
    name: 'RSASSA-PKCS1-v1_5',
    modulusLength: 2048,
    publicExponent: new Uint8Array([1, 0, 1]),
    hash: 'SHA-256',
  };
  const good = await crypto.subtle.generateKey(algorithm, true, ['sign', 'verify']);
  const evil = await crypto.subtle.generateKey(algorithm, true, ['sign', 'verify']);
  const jwk = { ...(await crypto.subtle.exportKey('jwk', good.publicKey)), kid: 'k1' };
  let downloads = 0;
  const fetcher = async () => {
    downloads++;
    return Response.json({ keys: [jwk] });
  };
  const b64 = (value) => Buffer.from(value).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  const claims = {
    iss: 'https://firebaseappcheck.googleapis.com/123',
    aud: ['projects/123'],
    sub: '1:123:android:abc',
    iat: now - 10,
    exp: now + 3600,
  };
  const sign = async (changes = {}, { header = {}, key = good.privateKey } = {}) => {
    const body = `${b64(JSON.stringify({ alg: 'RS256', kid: 'k1', ...header }))}.${b64(
      JSON.stringify({ ...claims, ...changes }),
    )}`;
    const signature = await crypto.subtle.sign(algorithm.name, key, Buffer.from(body));
    return `${body}.${b64(signature)}`;
  };
  const check = (token) => verifyAppCheck(token, env, fetcher);

  assert.equal(await check(await sign()), true);
  assert.equal(await check(await sign({ exp: now - 1 })), false);
  assert.equal(await check(await sign({ sub: '1:123:android:otra' })), false);
  assert.equal(await check(await sign({ aud: ['projects/999'] })), false);
  assert.equal(await check(await sign({ iss: 'https://malo.com/123' })), false);
  assert.equal(await check(await sign({}, { key: evil.privateKey })), false);
  assert.equal(await check(await sign({}, { header: { alg: 'none' } })), false);
  assert.equal(await check(await sign({}, { header: { alg: 'HS256' } })), false);
  for (const junk of ['', 'a.b.c', '...', 'x'.repeat(9000)]) assert.equal(await check(junk), false);
  // Identificadores inventados no provocan una descarga cada vez.
  for (let i = 0; i < 100; i++) await check(await sign({}, { header: { kid: `x${i}` } }));
  assert.equal(downloads, 1);
  assert.equal(await verifyAppCheck(await sign(), {}, fetcher), false);
});

test('duraciones', () => {
  assert.equal(durationSeconds('PT1H2M3S'), 3723);
  assert.equal(durationSeconds('P1DT1S'), 86401);
  assert.equal(durationSeconds('PT'), null);
  assert.equal(durationSeconds(undefined), null);
});
