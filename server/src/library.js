import { normalize } from './youtube.js';

/** Tope por país: cabe de sobra en una entrada del almacenamiento (2 MB). */
const MAX_SONGS = 2500;
const MAX_BYTES = 600_000;
/** Países en memoria a la vez. */
const MAX_REGIONS = 8;
const MAX_RESULTS = 20;

/** Palabras que no ayudan a encontrar una canción. */
const COMMON = new Set('a al da de del do e el en la las los o of os the y'.split(' '));

const words = (text) => normalize(text).split(/[^\p{L}\p{N}]+/u).filter(Boolean);

/** «cumbia» también encuentra «cumbias». */
const has = (list, word) =>
  list.some((other) => other === word || (word.length >= 4 && other.startsWith(word)));

const entry = (song, at) => ({
  song,
  at,
  artist: words(song.artista),
  all: words(`${song.titulo} ${song.artista}`),
});

/**
 * Canciones que ya llegaron de YouTube, por país: un video permitido en uno
 * puede estar bloqueado en otro. Sirve para responder sin gastar cupo.
 */
export class SongLibrary {
  constructor({ storage, clock }) {
    this.storage = storage;
    this.clock = clock;
    this.regions = new Map();
  }

  /** Canciones guardadas hace menos de [maxAge] que tienen todas las palabras. */
  async find({ text, region }, maxAge) {
    const wanted = words(text).filter((word) => !COMMON.has(word));
    if (wanted.length === 0) return [];
    const since = this.clock() - maxAge;
    const found = [];
    for (const { song, at, artist, all } of (await this.load(region)).values()) {
      if (at <= since || !wanted.every((word) => has(all, word))) continue;
      found.push({ song, at, score: wanted.filter((word) => has(artist, word)).length });
    }
    // Primero las del artista buscado y, entre ellas, las más recientes.
    found.sort((a, b) => b.score - a.score || b.at - a.at);
    return found.slice(0, MAX_RESULTS).map(({ song }) => song);
  }

  async add(region, songs) {
    if (songs.length === 0) return;
    const saved = await this.load(region);
    const now = this.clock();
    for (const song of songs) {
      saved.delete(song.id);
      saved.set(song.id, entry(song, now));
    }
    await this.save(region, saved);
  }

  /** Olvida lo que pasó de [maxAge]. Devuelve si al país le queda algo. */
  async prune(region, maxAge) {
    const saved = await this.load(region);
    const since = this.clock() - maxAge;
    for (const [id, { at }] of saved) if (at <= since) saved.delete(id);
    if (saved.size === 0) return false;
    await this.save(region, saved);
    return true;
  }

  load(region) {
    const pending = this.regions.get(region) ?? this.read(region);
    // El último usado queda al final; sale el más antiguo.
    this.regions.delete(region);
    this.regions.set(region, pending);
    if (this.regions.size > MAX_REGIONS) this.regions.delete(this.regions.keys().next().value);
    return pending;
  }

  async read(region) {
    const saved = new Map();
    try {
      const bytes = await this.storage.get(`i:${region}`);
      if (bytes) {
        for (const [at, song] of JSON.parse(new TextDecoder().decode(bytes))) {
          saved.set(song.id, entry(song, at));
        }
      }
    } catch {
      // Dañado o ilegible: se vuelve a llenar con las próximas búsquedas.
      saved.clear();
    }
    return saved;
  }

  async save(region, saved) {
    const encode = () =>
      new TextEncoder().encode(JSON.stringify([...saved.values()].map(({ at, song }) => [at, song])));
    const keep = (count) => {
      for (const id of saved.keys()) {
        if (saved.size <= count) break;
        saved.delete(id);
      }
    };
    keep(MAX_SONGS);
    let bytes = encode();
    while (bytes.length > MAX_BYTES) {
      keep(Math.floor(saved.size * 0.8));
      bytes = encode();
    }
    await this.storage.put(`i:${region}`, bytes);
  }
}
