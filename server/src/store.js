import { SongLibrary } from './library.js';
import { QuotaError, searchSongs, playlistSongs, normalize } from './youtube.js';

const DAY = 24 * 60 * 60 * 1000;
const TTL = { search: 7 * DAY, playlist: 3 * DAY };
/** YouTube no deja guardar sus datos más de 30 días. */
const MAX_AGE = 30 * DAY;

/** Con estas canciones guardadas ya no hace falta preguntar a YouTube. */
const ENOUGH = 10;
/** Sin cupo, con menos que esto es mejor avisar que responder a medias. */
const FEW = 5;
/** Búsquedas que una conexión siempre puede hacer mientras quede cupo. */
const MIN_SHARE = 3;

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
    this.pausedUntil = { search: 0, playlist: 0 };
    this.library = new SongLibrary({ storage, clock });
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
      request = this.load(query, client, key, !cached).finally(() => this.running.delete(key));
      this.running.set(key, request);
    }
    const result = await request;
    if (result.status === 'ok') return result;
    // Sin cupo, una copia de hace unas semanas es mejor que nada.
    if (age < MAX_AGE) return { status: 'ok', songs: cached.songs };
    if (query.type === 'search') {
      const songs = await this.library.find(query, MAX_AGE);
      if (songs.length >= FEW) return { status: 'ok', songs };
    }
    return result;
  }

  async load(query, client, key, isNew) {
    // Lo que ya se buscó antes se vuelve a pedir a YouTube al vencer: así las
    // búsquedas populares reciben canciones nuevas.
    if (query.type === 'search' && isNew) {
      const songs = await this.library.find(query, TTL.search);
      if (songs.length >= ENOUGH) return { status: 'ok', songs };
    }
    if (this.clock() < this.pausedUntil[query.type]) return { status: 'quota' };
    const refused = await this.spend(query.type, client);
    if (refused) return { status: refused };
    try {
      const api = { key: this.env.YOUTUBE_API_KEY, fetcher: this.fetcher };
      const songs =
        query.type === 'search' ? await searchSongs(query, api) : await playlistSongs(query, api);
      await this.storage.put(key, { at: this.clock(), songs });
      // Si esto falla, la búsqueda ya está resuelta: no se pierde.
      await this.library.add(query.region, songs).catch(() => {});
      return { status: 'ok', songs };
    } catch (error) {
      if (error instanceof QuotaError) {
        // YouTube dice que no hay más: no se insiste por 15 minutos.
        this.pausedUntil[query.type] = this.clock() + 15 * 60 * 1000;
        return { status: 'quota' };
      }
      return { status: 'error' };
    }
  }

  /**
   * Anota el gasto antes de hacerlo. Devuelve el motivo si no alcanza. Va de
   * uno en uno: dos consultas a la vez no pueden leer la misma cuenta.
   */
  spend(type, client) {
    const turn = this.turn.then(() => this.count(type, client));
    this.turn = turn.catch(() => {});
    return turn;
  }

  /**
   * YouTube cuenta las búsquedas aparte (100 al día) del resto de consultas
   * (10 000 unidades). Una búsqueda gasta además 1 unidad por los datos de los
   * videos; una playlist, 2.
   */
  async count(type, client) {
    const day = quotaDay(this.clock());
    const keys = {
      units: `u:${day}`,
      searches: `b:${day}`,
      mine: `n:${day}:${client}`,
      mySearches: `m:${day}:${client}`,
    };
    const saved = await this.storage.get(Object.values(keys));
    const used = (name) => saved.get(keys[name]) ?? 0;
    const units = type === 'search' ? 1 : 2;

    if (used('mine') >= number(this.env.DAILY_PER_CLIENT, 100)) return 'client-limit';
    if (used('units') + units > number(this.env.DAILY_UNITS, 8000)) return 'quota';
    const changes = { [keys.units]: used('units') + units, [keys.mine]: used('mine') + 1 };
    if (type === 'search') {
      const left = number(this.env.DAILY_SEARCHES, 80) - used('searches');
      if (left <= 0) return 'quota';
      // Cada conexión puede usar hasta la cuarta parte de lo que queda: unas
      // pocas no acaban con las búsquedas de todos.
      if (used('mySearches') >= Math.max(MIN_SHARE, Math.ceil(left / 4))) return 'client-limit';
      changes[keys.searches] = used('searches') + 1;
      changes[keys.mySearches] = used('mySearches') + 1;
    }
    await this.storage.put(changes);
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
        if (key.startsWith('i:')) {
          if (await this.library.prune(key.slice(2), MAX_AGE)) left++;
          else expired.push(key);
          continue;
        }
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
