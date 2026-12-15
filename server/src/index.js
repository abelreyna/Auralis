import { handleRequest } from './http.js';
import { SongStore } from './store.js';

/**
 * Objeto único que guarda las respuestas y lleva la cuenta del cupo. Como es
 * uno solo, dos personas que buscan lo mismo a la vez gastan una búsqueda.
 */
export class Central {
  constructor(state, env) {
    this.state = state;
    this.store = new SongStore({ storage: state.storage, env });
  }

  async fetch(request) {
    const { query, client } = await request.json();
    const result = await this.store.songs(query, client);
    if ((await this.state.storage.getAlarm()) === null) {
      await this.state.storage.setAlarm(Date.now() + 24 * 60 * 60 * 1000);
    }
    return Response.json(result);
  }

  /** Una vez al día borra lo vencido. */
  async alarm() {
    const left = await this.store.cleanUp();
    if (left > 0) {
      await this.state.storage.setAlarm(Date.now() + 24 * 60 * 60 * 1000);
    }
  }
}

export default {
  fetch(request, env) {
    return handleRequest(request, env, async (query, client) => {
      const stub = env.CENTRAL.get(env.CENTRAL.idFromName('central'));
      const response = await stub.fetch('https://central/', {
        method: 'POST',
        body: JSON.stringify({ query, client }),
      });
      return response.json();
    });
  },
};
