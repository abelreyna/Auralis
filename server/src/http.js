import { verifyAppCheck } from './appcheck.js';

const HEADERS = {
  'Content-Type': 'application/json; charset=utf-8',
  'Cache-Control': 'no-store',
  'X-Content-Type-Options': 'nosniff',
  'Content-Security-Policy': "default-src 'none'; frame-ancestors 'none'",
  'Strict-Transport-Security': 'max-age=31536000',
  'Referrer-Policy': 'no-referrer',
};

const reply = (status, body, extra) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...HEADERS, ...extra },
  });

// Caracteres de control, invisibles y los que invierten la escritura.
const HIDDEN = /[\p{Cc}\p{Cf}]/gu;

/** Lee y comprueba la consulta. `null` si algo no es como debe. */
export function parseQuery(url) {
  const params = url.searchParams;
  const allowed = { '/v1/search': ['q', 'region', 'lang'], '/v1/playlist': ['id', 'region'] }[
    url.pathname
  ];
  if (!allowed) return null;
  const names = [...params.keys()];
  if (names.length !== allowed.length || !allowed.every((name) => names.includes(name))) {
    return null;
  }
  const region = params.get('region');
  if (!/^[A-Z]{2}$/.test(region)) return null;
  if (url.pathname === '/v1/playlist') {
    const id = params.get('id');
    return /^[0-9A-Za-z_-]{1,64}$/.test(id) ? { type: 'playlist', id, region } : null;
  }
  const lang = params.get('lang');
  if (!/^[a-z]{2}$/.test(lang)) return null;
  const text = params.get('q').replace(HIDDEN, ' ').replace(/\s+/g, ' ').trim();
  if (text.length === 0 || text.length > 100) return null;
  return { type: 'search', text, region, lang };
}

/** Un identificador de la conexión que no permite recuperar su dirección IP. */
export async function clientId(ip, day) {
  // En IPv6 cada casa tiene un bloque entero: cuenta como una conexión.
  const network = ip.includes(':') ? ip.split(':').slice(0, 4).join(':') : ip;
  const digest = await crypto.subtle.digest(
    'SHA-256',
    new TextEncoder().encode(`${day}|${network}`),
  );
  return [...new Uint8Array(digest).slice(0, 12)]
    .map((byte) => byte.toString(16).padStart(2, '0'))
    .join('');
}

export async function handleRequest(request, env, songs) {
  if (request.method !== 'GET') return reply(405, { error: 'metodo' }, { Allow: 'GET' });
  if (request.url.length > 1500) return reply(414, { error: 'largo' });

  const ip = request.headers.get('CF-Connecting-IP') ?? 'desconocida';
  const { success } = await env.PER_MINUTE.limit({ key: ip });
  if (!success) return reply(429, { error: 'limite' }, { 'Retry-After': '60' });

  const query = parseQuery(new URL(request.url));
  if (!query) return reply(400, { error: 'consulta' });

  if (env.REQUIRE_APP_CHECK !== 'false') {
    const token = request.headers.get('X-Firebase-AppCheck') ?? '';
    if (!(await verifyAppCheck(token, env))) return reply(401, { error: 'app' });
  }

  try {
    const day = new Date().toISOString().slice(0, 10);
    const result = await songs(query, await clientId(ip, day));
    switch (result.status) {
      case 'ok':
        return reply(200, { canciones: result.songs });
      case 'client-limit':
        return reply(429, { error: 'limite' }, { 'Retry-After': '300' });
      case 'quota':
        return reply(503, { error: 'cupo' }, { 'Retry-After': '300' });
      default:
        return reply(502, { error: 'youtube' });
    }
  } catch {
    // Sin detalles: un error nunca debe mostrar nada del servidor.
    return reply(500, { error: 'interno' });
  }
}
