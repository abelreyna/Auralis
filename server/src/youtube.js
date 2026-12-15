const API = 'https://www.googleapis.com/youtube/v3/';
const QUOTA = new Set([
  'quotaExceeded',
  'dailyLimitExceeded',
  'rateLimitExceeded',
  'userRateLimitExceeded',
]);
const VIDEO_ID = /^[0-9A-Za-z_-]{1,64}$/;

export class QuotaError extends Error {}
class InvalidRegion extends Error {}

/** Misma búsqueda escrita de otra forma: sin mayúsculas ni tildes. */
export const normalize = (text) =>
  text
    .toLowerCase()
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/\s+/g, ' ')
    .trim();

async function get(path, params, { key, fetcher }) {
  const url = new URL(path, API);
  for (const [name, value] of Object.entries(params)) url.searchParams.set(name, value);
  // La clave va en un encabezado: así no aparece en direcciones ni registros.
  const response = await fetcher(url.href, {
    headers: { Accept: 'application/json', 'X-Goog-Api-Key': key ?? '' },
    signal: AbortSignal.timeout(10000),
  });
  const body = await response.json().catch(() => null);
  if (response.ok && body) return body;
  const reasons = (body?.error?.errors ?? []).map((error) => error?.reason);
  if (reasons.some((reason) => QUOTA.has(reason))) throw new QuotaError();
  if (reasons.includes('invalidRegionCode')) throw new InvalidRegion();
  throw new Error('youtube');
}

const items = (json) => (Array.isArray(json.items) ? json.items : []);

export async function searchSongs({ text, region, lang }, api) {
  const params = {
    part: 'id',
    type: 'video',
    q: text,
    maxResults: '20',
    videoCategoryId: '10',
    videoEmbeddable: 'true',
    videoSyndicated: 'true',
    relevanceLanguage: lang,
  };
  let json;
  try {
    json = await get('search', { ...params, regionCode: region }, api);
  } catch (error) {
    // YouTube no tiene todos los países: se busca sin país.
    if (!(error instanceof InvalidRegion)) throw error;
    json = await get('search', params, api);
  }
  return videos(items(json).map((item) => item?.id?.videoId), region, api);
}

export async function playlistSongs({ id, region }, api) {
  const json = await get(
    'playlistItems',
    { part: 'contentDetails', playlistId: id, maxResults: '50' },
    api,
  );
  return videos(items(json).map((item) => item?.contentDetails?.videoId), region, api);
}

async function videos(found, region, api) {
  const ids = found.filter((id) => typeof id === 'string' && VIDEO_ID.test(id));
  if (ids.length === 0) return [];
  const json = await get(
    'videos',
    { part: 'snippet,contentDetails,status', id: ids.join(','), maxResults: '50' },
    api,
  );
  const byId = new Map();
  for (const item of items(json)) {
    const { id, snippet, status, contentDetails } = item ?? {};
    if (!snippet || status?.embeddable === false) continue;
    if (!availableIn(contentDetails?.regionRestriction, region)) continue;
    const seconds = durationSeconds(contentDetails?.duration);
    byId.set(id, {
      id,
      titulo: String(snippet.title ?? '').slice(0, 200),
      artista: cleanChannelName(String(snippet.channelTitle ?? '').slice(0, 120)),
      miniatura: ['high', 'medium', 'default']
        .map((size) => snippet.thumbnails?.[size]?.url)
        .find((url) => typeof url === 'string') ?? '',
      ...(seconds !== null && { duracion_s: seconds }),
    });
  }
  return ids.map((id) => byId.get(id)).filter(Boolean);
}

function availableIn(restriction, region) {
  if (Array.isArray(restriction?.allowed)) return restriction.allowed.includes(region);
  if (Array.isArray(restriction?.blocked)) return !restriction.blocked.includes(region);
  return true;
}

export function durationSeconds(value) {
  const match = /^P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$/.exec(value ?? '');
  if (!match || value === 'P' || value === 'PT') return null;
  const [days, hours, minutes, seconds] = match.slice(1).map((part) => Number(part ?? 0));
  return days * 86400 + hours * 3600 + minutes * 60 + seconds;
}

/** Quita del canal los sufijos automáticos de YouTube. */
export const cleanChannelName = (name) =>
  name.replace(/\s*-\s*Topic$/i, '').replace(/VEVO$/, '').trim();
