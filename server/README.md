# Servidor de Auralis

> **Solo lo usa la 2.1.1.** Desde la 2.2.0 la app no tiene música. Apágalo cuando nadie use esa versión. `youtube_servidor.json` está en la etiqueta `musica-youtube-2.1.1`.

Busca canciones en YouTube para la app. La clave de YouTube queda aquí, como secreto: no va dentro de la app, de donde cualquiera podría sacarla.

Qué hace:

- **Caché para todos:** si 5000 personas buscan lo mismo, se gasta una sola búsqueda. Dura 7 días (3 en los mixes).
- **Primero lo guardado:** si ya hay 10 canciones o más del mismo país con las palabras buscadas, responde con ellas sin preguntar a YouTube. Sin cupo, le bastan 5. Nada se guarda más de 30 días, como pide YouTube.
- **Límites:** 60 peticiones por minuto y 100 consultas nuevas al día por conexión. Para todos, 80 búsquedas nuevas al día (`DAILY_SEARCHES`; YouTube da 100) y un tope de unidades para lo demás (`DAILY_UNITS`).
- **Reparto:** cada conexión puede usar hasta la cuarta parte de las búsquedas que quedan, y siempre al menos 3 mientras haya.
- **Solo la app:** comprueba Firebase App Check. Sin esa prueba responde 401.
- Solo acepta dos consultas (`/v1/search` y `/v1/playlist`), con datos comprobados. No sirve para pedir otra cosa con la clave.
- No guarda quién buscó ni su dirección IP.

Pruebas, que incluyen ataques simulados: `npm test`.

Publicado el 15 de diciembre de 2026 en <https://auralis.auralis-radio.workers.dev>. El límite por minuto es aproximado: Cloudflare tarda unos segundos en aplicarlo.

## Publicarlo (gratis, en Cloudflare)

1. Crea una cuenta en <https://dash.cloudflare.com/sign-up>. El plan gratuito alcanza: 100 000 peticiones al día.
2. En [`wrangler.jsonc`](wrangler.jsonc) escribe `FIREBASE_PROJECT_NUMBER` (Firebase → Configuración del proyecto → Número del proyecto) y `FIREBASE_APP_ID` (la misma que `FIREBASE_APP_ID` de `firebase_config.json`).
3. Crea una **clave nueva** de YouTube en Google Cloud → APIs y servicios → Credenciales, y restríngela a **YouTube Data API v3**. La de la app no sirve: está limitada a Android.
4. En esta carpeta:
   ```
   npx wrangler login
   ```
   ```
   npx wrangler deploy
   ```
   ```
   npx wrangler secret put YOUTUBE_API_KEY
   ```
   El último pide la clave: pégala ahí, no en un archivo.
5. Copia la dirección que muestra (`https://auralis.….workers.dev`) en `YOUTUBE_PROXY_URL` de `youtube_servidor.json` y compila la app con ese archivo en lugar de `youtube_api.json`, que lleva la clave.
6. Cuando casi nadie use las versiones 2.0.x, borra la clave vieja en Google Cloud.
