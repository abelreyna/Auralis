import { QuotaError, searchSongs, playlistSongs, normalize } from './youtube.js';

const DAY = 24 * 60 * 60 * 1000;
const TTL = { search: 7 * DAY, playlist: 3 * DAY };
/** YouTube no deja guardar sus datos más de 30 días. */
const MAX_AGE = 30 * DAY;

/** El cupo de YouTube se renueva a medianoche en California. */
const quotaDay = (now) =>
  new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Los_Angeles' }).format(now);

const number = (value, fallback) => {
  const parsed = Number.parseInt(value, 10);
  return Number.isFinite(parsed) && parsed >= 0 ? parsed : fallback;
};

/** Canciones guardadas, y cupo general y por conexión. */
export class SongStore {
  constructor({ storage, env, fetcher = fetch, clock = Date.now }) {
    this.storage = storage;
    this.env = env;
    this.fetcher = (...args) => fetcher(...args);
    this.clock = clock;
    this.running = new Map();
    this.pausedUntil = 0;
    this.turn = Promise.resolve();
  }

  async songs(query, client) {
    const key =
      query.type === 'search'
        ? `c:s:${query.region}:${query.lang}:${normalize(query.text)}`
        : `c:p:${query.region}:${query.id}`;
    const cached = await this.storage.get(key);
    const age = cached ? this.clock() - cached.at : Infinity;
    if (age < TTL[query.type]) return { status: 'ok', songs: cached.songs };

    // Lo mismo, pedido a la vez por varios: una sola consulta.
    let request = this.running.get(key);
    if (!request) {
      request = this.load(query, client, key).finally(() => this.running.delete(key));
      this.running.set(key, request);
    }
    const result = await request;
    // Sin cupo, una copia de hace unas semanas es mejor que nada.
    if (result.status !== 'ok' && age < MAX_AGE) return { status: 'ok', songs: cached.songs };
    return result;
  }

  async load(query, client, key) {
    if (this.clock() < this.pausedUntil) return { status: 'quota' };
    const refused = await this.spend(query.type === 'search' ? 101 : 2, client);
    if (refused) return { status: refused };
    try {
      const api = { key: this.env.YOUTUBE_API_KEY, fetcher: this.fetcher };
      const songs =
        query.type === 'search' ? await searchSongs(query, api) : await playlistSongs(query, api);
      await this.storage.put(key, { at: this.clock(), songs });
      return { status: 'ok', songs };
    } catch (error) {
      if (error instanceof QuotaError) {
        // YouTube dice que no hay más: no se insiste por 15 minutos.
        this.pausedUntil = this.clock() + 15 * 60 * 1000;
        return { status: 'quota' };
      }
      return { status: 'error' };
    }
  }

  /**
   * Anota el gasto antes de hacerlo. Devuelve el motivo si no alcanza. Va de
   * uno en uno: dos consultas a la vez no pueden leer la misma cuenta.
   */
  spend(units, client) {
    const turn = this.turn.then(() => this.count(units, client));
    this.turn = turn.catch(() => {});
    return turn;
  }

  async count(units, client) {
    const day = quotaDay(this.clock());
    const unitsKey = `u:${day}`;
    const clientKey = `n:${day}:${client}`;
    const saved = await this.storage.get([unitsKey, clientKey]);
    const used = saved.get(unitsKey) ?? 0;
    const mine = saved.get(clientKey) ?? 0;
    if (mine >= number(this.env.DAILY_PER_CLIENT, 100)) return 'client-limit';
    if (used + units > number(this.env.DAILY_UNITS, 8000)) return 'quota';
    await this.storage.put({ [unitsKey]: used + units, [clientKey]: mine + 1 });
    return null;
  }

  /** Borra lo vencido y las cuentas de otros días. Devuelve lo que queda. */
  async cleanUp() {
    const today = quotaDay(this.clock());
    let left = 0;
    let start;
    for (;;) {
      const page = await this.storage.list({ limit: 500, ...(start && { startAfter: start }) });
      if (page.size === 0) return left;
      const expired = [];
      for (const [key, value] of page) {
        start = key;
        const old = key.startsWith('c:')
          ? this.clock() - value.at > MAX_AGE
          : !key.includes(today);
        if (old) expired.push(key);
        else left++;
      }
      for (let i = 0; i < expired.length; i += 128) {
        await this.storage.delete(expired.slice(i, i + 128));
      }
    }
  }
}
