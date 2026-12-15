const JWKS = 'https://firebaseappcheck.googleapis.com/v1/jwks';
const KEYS_TTL = 6 * 60 * 60 * 1000;
let keys = { at: 0, byId: new Map() };

const decode = (text) => {
  const binary = atob(text.replaceAll('-', '+').replaceAll('_', '/'));
  return Uint8Array.from(binary, (char) => char.charCodeAt(0));
};
const decodeJson = (text) => JSON.parse(new TextDecoder().decode(decode(text)));

async function publicKey(kid, fetcher) {
  const age = Date.now() - keys.at;
  // Una clave desconocida solo obliga a descargarlas otra vez si pasó un
  // minuto: así no se puede usar para saturar a Google desde aquí.
  if (age > KEYS_TTL || (!keys.byId.has(kid) && age > 60 * 1000)) {
    const response = await fetcher(JWKS);
    if (!response.ok) throw new Error('jwks');
    const list = (await response.json()).keys.filter((key) => key.kty === 'RSA');
    keys = { at: Date.now(), byId: new Map(list.map((key) => [key.kid, key])) };
  }
  const jwk = keys.byId.get(kid);
  return (
    jwk &&
    crypto.subtle.importKey(
      'jwk',
      { kty: jwk.kty, n: jwk.n, e: jwk.e },
      { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
      false,
      ['verify'],
    )
  );
}

/**
 * Comprueba la prueba de Firebase App Check: que la firmó Google, que es para
 * este proyecto y esta app, y que no venció.
 */
export async function verifyAppCheck(token, env, fetcher = fetch) {
  const project = env.FIREBASE_PROJECT_NUMBER;
  const app = env.FIREBASE_APP_ID;
  if (!project || !app || token.length === 0 || token.length > 4096) return false;
  const parts = token.split('.');
  if (parts.length !== 3) return false;
  try {
    const header = decodeJson(parts[0]);
    const claims = decodeJson(parts[1]);
    if (header.alg !== 'RS256' || typeof header.kid !== 'string') return false;
    const now = Date.now() / 1000;
    if (!(claims.exp > now) || !(claims.iat <= now + 60)) return false;
    if (claims.iss !== `https://firebaseappcheck.googleapis.com/${project}`) return false;
    if (!Array.isArray(claims.aud) || !claims.aud.includes(`projects/${project}`)) return false;
    if (claims.sub !== app) return false;
    const key = await publicKey(header.kid, fetcher);
    return (
      !!key &&
      (await crypto.subtle.verify(
        'RSASSA-PKCS1-v1_5',
        key,
        decode(parts[2]),
        new TextEncoder().encode(`${parts[0]}.${parts[1]}`),
      ))
    );
  } catch {
    return false;
  }
}
