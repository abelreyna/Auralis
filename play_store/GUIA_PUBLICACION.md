# Guía de publicación en Google Play — Auralis

> La app se llamó **Radios Perú Mix** hasta la versión 1.0.1. Desde la 2.0.0 se llama **Auralis**. El identificador `com.radiosperumix.app` no cambia, porque Play no permite cambiarlo.

Todo lo que hay que subir está en esta carpeta (`play_store/`). Los pasos marcados con 🔒 solo los puedes hacer tú: piden tu cuenta de Google, pagos o aceptar acuerdos.

| Archivo | Para qué sirve |
| --- | --- |
| `app-release.aab` | El paquete de la app que se sube a Play (se genera con `flutter build appbundle`) |
| `icon-512.png` | Ícono de la ficha (512 × 512) |
| `feature-graphic.png` | Imagen destacada (1024 × 500), con la marca Auralis. Se genera con `python tool/generar_imagen_destacada.py` |
| `screenshots/*.png` | Capturas promocionales de teléfono (1080 × 1920, proporción 9:16 que exige Play) |
| `capturas_app/*.png` | Capturas reales de la app (1080 × 2160) con las que se arman las promocionales |

Las capturas promocionales se generan con `tool/generar_promo.ps1`; los títulos están en `tool/promo_textos.json`. Para actualizarlas, reemplaza las capturas de `capturas_app/` y vuelve a ejecutar:

```
powershell -ExecutionPolicy Bypass -File tool\generar_promo.ps1
```

---

> **Desde la 2.2.0 la app es solo de radio.** Para publicarla sigue la sección [Versión 2.2.0 (7)](#versión-220-7-solo-radio). Lo que más abajo habla de la música de YouTube es historia de las versiones 2.0.0 a 2.1.1.

## 1. 🔒 Crear la cuenta de desarrollador

1. Entra a <https://play.google.com/console/signup> con la cuenta de Google que será la dueña de la app.
2. Elige **Cuenta personal** (para tu nombre) u **Organización** (necesita número D-U-N-S).
3. Paga la tarifa única de **25 USD** y completa la **verificación de identidad** (documento de identidad y, a veces, verificación del teléfono). Google puede tardar unos días en aprobarla.

> **Importante (cuentas personales nuevas):** antes de publicar en producción, Google exige una **prueba cerrada con al menos 12 testers que se mantengan inscritos durante 14 días seguidos**. Ve juntando a 12 amigos o familiares con Android y una cuenta de Gmail.

## 2. 🔒 Activar la política de privacidad (GitHub Pages)

La política (`docs/privacidad.html`) ya nombra como responsable a **Juan Abel Reyna Gonzales** y al nombre de desarrollador en Google Play, **ABELREYNA**. Si cambias el nombre de desarrollador en Play Console, actualízalo también en la política.

1. En GitHub: **Settings → General → Danger Zone → Change visibility → Public**.
2. En GitHub: **Settings → Pages → Build and deployment → Source: Deploy from a branch → Branch: `main` / carpeta `/docs` → Save**.
3. En unos minutos la política estará en:
   **<https://abelreyna.github.io/Auralis/privacidad.html>**

Al hacer público el repositorio, la app también empieza a descargar el catálogo `assets/data/radios_peru.json` desde GitHub, así que puedes agregar o corregir emisoras sin publicar una actualización.

## 3. 🔒 Crear la app en Play Console

**Inicio → Crear app**:

| Campo | Valor |
| --- | --- |
| Nombre de la app | Auralis |
| Idioma predeterminado | Español (Latinoamérica) – es-419 |
| App o juego | App |
| Gratis o de pago | Gratis |

Acepta las declaraciones (políticas del programa y leyes de exportación de EE. UU.).

## 4. Ficha de Play Store

**Crecer → Presencia en Play Store → Ficha principal**

**Nombre (máx. 30):**
```
Auralis: Radios del Perú
```

**Descripción breve (máx. 80):**
```
Escucha radios del Perú en vivo: noticias, cumbia, salsa, rock y mucho más.
```

**Descripción completa (máx. 4000):**
```
Auralis reúne en una sola app las emisoras del Perú para que las escuches en vivo, estés donde estés.

📻 CIENTOS DE EMISORAS PERUANAS
Radios nacionales, regionales y locales: noticias, cumbia, salsa, rock & pop, folklore, baladas, música urbana y más.

🔍 ENCUENTRA TU RADIO AL TOQUE
Busca por nombre o frecuencia y filtra por departamento (Lima, Arequipa, Cusco, Piura, La Libertad, Áncash y todas las regiones) o por género.

🎵 SIGUE ESCUCHANDO CON LA PANTALLA APAGADA
La radio continúa sonando en segundo plano, con controles de Play, Pausa y Cerrar en la notificación y en la pantalla de bloqueo.

🎤 QUÉ ESTÁ SONANDO
Si la emisora lo transmite, verás en tiempo real el nombre de la canción, el artista o el programa.

❤️ TUS FAVORITAS A UN TOQUE
Guarda tus emisoras preferidas sin crear cuentas ni iniciar sesión.

🌙 TEMPORIZADOR PARA DORMIR
Programa el apagado automático a los 15, 30, 45 o 60 minutos.

🌗 MODO CLARO Y OSCURO
El modo oscuro usa negro puro para ahorrar batería en pantallas OLED.

📲 COMPARTE
Envía a tus amigos la emisora que estás escuchando o el enlace para descargar la app.

✅ Gratis, sin registro y sin publicidad.

Aviso: Auralis es un directorio independiente. Los nombres, logos y transmisiones de cada emisora pertenecen a sus respectivos propietarios; la app no está afiliada a ninguna de ellas. La disponibilidad de cada transmisión depende de la emisora.
```

**Gráficos:**
- Ícono: `icon-512.png`
- Imagen destacada: `feature-graphic.png`
- Capturas de teléfono: todas las de `screenshots/` (mínimo 2, máximo 8)

**Crecer → Presencia en Play Store → Configuración de la tienda:**
- Categoría: **Música y audio**
- Etiquetas: radio, música, noticias
- Correo de contacto: el que quieras mostrar públicamente
- Sitio web (opcional): `https://abelreyna.github.io/Auralis/`

## 5. Contenido de la app (Política → Contenido de la app)

| Sección | Qué responder |
| --- | --- |
| **Política de privacidad** | `https://abelreyna.github.io/Auralis/privacidad.html` |
| **Anuncios** | **No**, la app no contiene anuncios |
| **Acceso a la app** | **Todas las funciones están disponibles sin restricciones** (no hay inicio de sesión) |
| **Clasificación del contenido** | Categoría «Todos los demás tipos de apps». Responde con sinceridad: la app no tiene violencia, contenido sexual, apuestas ni compras; los usuarios no interactúan entre sí ni comparten su ubicación. Ten en cuenta que reproduce radio en vivo de terceros (puede haber canciones con letras explícitas). |
| **Público objetivo** | 13 a 15, 16 a 17 y 18 o más. **No** marques menores de 13 (activaría el programa de Familias). Ante «¿Podría atraer a niños?», responde **No**. |
| **Seguridad de los datos** | ¿Recopila o comparte datos obligatorios? → **No**. La app no tiene cuentas, analítica ni anuncios, y los favoritos solo se guardan en el teléfono. |
| **App de noticias** | **No** (es un reproductor y directorio de radios) |
| **Apps gubernamentales / Funciones financieras / Salud** | **No** |
| **Permisos de servicio en primer plano** | Marca **Reproducción de contenido multimedia** (ver abajo) |

**Texto para la declaración de servicio en primer plano:**
```
Auralis es un reproductor de radio en vivo. Cuando el usuario toca una emisora, la app inicia un servicio en primer plano de tipo mediaPlayback para que el audio siga sonando con la pantalla apagada o mientras usa otras apps. El servicio muestra una notificación con los controles Play, Pausa y Cerrar, y termina cuando el usuario detiene la radio, cuando pulsa Cerrar, cuando vence el temporizador de apagado o cuando cierra la app desde Recientes.
```
**Video de demostración** (Play puede pedirlo). Grábalo tú con la grabadora de pantalla del teléfono para controlar lo que aparece:
1. Primero **borra o silencia tus notificaciones personales** (WhatsApp, etc.) para que no salgan en el video.
2. Inicia la grabación de pantalla, abre Auralis y toca una emisora.
3. Pulsa el botón de inicio: la radio sigue sonando.
4. Baja la barra de notificaciones y muestra los controles de la radio. Toca Pausa y luego Play.
5. Detén la grabación (unos 20 segundos bastan).
6. Súbelo a YouTube como **Oculto** (no listado) y pega el enlace en la declaración.

## 6. Firma de la app

- La clave de subida está en `C:\Users\ADMIN\keys\radiosperumix-upload.jks` y su contraseña en `android\key.properties`. **Ninguno de los dos se sube a GitHub.**
- **Haz una copia de seguridad del `.jks` y anota la contraseña** (por ejemplo, en un gestor de contraseñas o en un USB). Sin la clave no podrás subir actualizaciones. Si la pierdes, puedes pedir a Google que la reemplace desde Play Console.
- Al subir el primer `.aab`, acepta **Firma de apps de Play**: Google guarda la clave definitiva y tú firmas las subidas con la clave de subida.

## 7. 🔒 Prueba cerrada (obligatoria en cuentas personales)

1. **Prueba → Prueba cerrada → Crear pista** (o usa «Alpha»).
2. **Testers:** crea una lista de correos con al menos 12 cuentas de Gmail, o usa un Grupo de Google.
3. **Países:** Perú (y los que quieras).
4. **Crear versión** → sube `play_store/app-release.aab` → nombre de la versión `1.0.0 (1)`.
5. **Notas de la versión** (es-419):
   ```
   <es-419>
   Primera versión de Radios Perú Mix: emisoras del Perú en vivo, búsqueda y filtros por región y género, favoritos, temporizador de apagado, modo oscuro y reproducción en segundo plano.
   </es-419>
   ```
6. **Revisar versión → Iniciar el lanzamiento**. Google la revisa (de unas horas a unos días).
7. Cuando esté aprobada, copia el **enlace para unirse a la prueba** y envíalo a tus testers. Cada uno debe aceptar la invitación e instalar la app desde Play.
8. Espera **14 días seguidos** con al menos 12 testers inscritos.

## 8. 🔒 Producción

1. En **Panel → Solicitar acceso a producción**, responde las preguntas sobre la prueba cerrada (cómo la probaron y qué mejoraste).
2. Cuando Google lo apruebe: **Producción → Crear versión** → reutiliza el mismo `.aab` de la prueba cerrada (o sube uno nuevo con versión mayor) → **Iniciar el lanzamiento a producción**.

## Versión 2.0.0 (3): música de YouTube

La versión 2 agrega la pestaña de música: búsqueda en YouTube, playlists propias y mixes recomendados. La música suena en el **reproductor oficial de YouTube**, que debe verse siempre (mínimo 200 × 200). Al salir de la app, la canción sigue en la ventana flotante de Android (picture-in-picture). Con el candado, la pantalla queda bloqueada como un protector de pantalla: no se apaga sola y el video sigue a la vista. Si se apaga la pantalla, la música se pausa. La radio no cambia.

### 1. 🔒 Crear la clave de la API de YouTube (gratis)

Sin clave, la app funciona, pero la búsqueda de canciones muestra «Búsqueda no disponible». Los mixes que tengan `playlist_id` sí suenan.

1. Entra a <https://console.cloud.google.com/> con tu cuenta de Google y crea el proyecto **Auralis**.
2. **APIs y servicios → Biblioteca →** busca **YouTube Data API v3 → Habilitar**.
3. **APIs y servicios → Credenciales → Crear credenciales → Clave de API.**
4. Abre la clave y restríngela:
   - **Restricciones de aplicaciones → Apps para Android → Agregar**, con el paquete `com.radiosperumix.app` y estas huellas SHA-1. Agrega una fila por cada huella, con el mismo paquete:

     | Huella | Para qué sirve | Dónde se saca |
     | --- | --- | --- |
     | Clave de firma de apps | La app instalada desde Play | Play Console → **Prueba y lanzamiento → Integridad de la app → Firma de apps** → «Certificado de la clave de firma de apps» |
     | Clave de subida | Un APK de lanzamiento instalado a mano | `3A:8C:4E:55:D8:46:7C:58:D7:43:21:68:A6:9E:2F:82:0D:A9:A1:B3` (también en Play Console, misma página → «Certificado de la clave de subida») |
     | Depuración de esta PC | `flutter run` | `04:51:EF:4B:49:4F:E7:9F:DE:13:ED:25:20:DD:84:5D:86:32:8A:B8` |
   - **Restricciones de API → Restringir clave →** marca solo **YouTube Data API v3**.
5. Copia `youtube_api.example.json` como `youtube_api.json` en la raíz del proyecto y pega ahí la clave. **`youtube_api.json` no se sube a GitHub** (está en `.gitignore`).

La clave entra a la app al compilar, con `--dart-define-from-file=youtube_api.json`:

```
flutter run --dart-define-from-file=youtube_api.json
flutter build appbundle --release --dart-define-from-file=youtube_api.json
```

### 2. Cupo de YouTube

- El cupo gratuito es de **100 búsquedas nuevas al día para todos los usuarios juntos**, más 10 000 unidades para el resto de consultas.
  - El servidor usa 80 y deja el resto a las versiones que aún consultan directo. Cuando ya nadie las use, sube `DAILY_SEARCHES` a 95 en `server/wrangler.jsonc`.
  - Cada teléfono guarda sus búsquedas 7 días y no las repite.
- Un mix **con** `playlist_id` en `assets/data/musica_peru.json` suena sin gastar cupo. Un mix **sin** `playlist_id` gasta una búsqueda la primera vez que alguien lo toca.
  - Conviene llenar los `playlist_id` con playlists públicas de YouTube. Se pueden cambiar en GitHub sin publicar otra versión.
- Cuando se acaba el cupo, la app avisa «Se alcanzó el límite diario de búsquedas» y se recupera al día siguiente (medianoche, hora del Pacífico).
- Si la app crece, pide más cupo gratis en **Google Cloud → IAM y administración → Cuotas**, con el formulario de extensión de cuota de la API de YouTube. Google revisa que la app cumpla sus políticas antes de aprobarlo.

### 3. 🔒 Cambios en «Contenido de la app»

Revisa cada respuesta con calma: la declaración es tuya.

| Sección | Qué cambia en la versión 2 |
| --- | --- |
| **Política de privacidad** | Antes de enviar la versión a revisión, publica la política nueva (sección «Música de YouTube»): lleva `docs/privacidad.html` a la rama `main`. |
| **Anuncios** | Marca **Sí**. El reproductor de YouTube puede mostrar anuncios de YouTube, y Play cuenta también los anuncios de terceros. La app no agrega anuncios propios. |
| **Seguridad de los datos** | Marca **Sí recopila**, con **Actividad en la app → Historial de búsqueda en la app**:<br>• **Se comparte:** No. Va a la API de YouTube solo para responder la búsqueda.<br>• **Procesamiento efímero:** Sí. La app no la guarda en ningún servidor.<br>• **Obligatorio u opcional:** Opcional. Solo se envía si el usuario busca.<br>• **Finalidad:** Funcionalidad de la app.<br>• **Encriptado en tránsito:** Sí (HTTPS).<br>Las playlists y las favoritas se declaran en la sección «Cuenta de Google» (más abajo), porque se guardan en la nube cuando el usuario inicia sesión.<br><br>Agrega también **Ubicación → Ubicación aproximada**, porque la app envía el código del país del teléfono (sale de la red móvil o del chip, por ejemplo «PE») a Radio Browser y a la API de YouTube para pedir las radios y la música de ese país:<br>• **Se comparte:** No. Solo se envía para responder esa consulta.<br>• **Procesamiento efímero:** Sí.<br>• **Obligatorio u opcional:** Obligatorio (sin él se usa Perú; el usuario puede elegir otro país en Ajustes).<br>• **Finalidad:** Funcionalidad de la app.<br>La app no pide permisos de ubicación ni de micrófono. La búsqueda por voz la hace el reconocimiento de voz del teléfono (de Google) y la app solo recibe el texto, así que no se declara audio. |
| **Clasificación del contenido** | Vuelve a llenar el cuestionario. Ahora la app reproduce **videos musicales de YouTube que el usuario elige**, y pueden tener letras explícitas. Los usuarios no se comunican entre sí. |

### 4. Ficha de Play Store (versión 2)

**Descripción breve (máx. 80):**
```
Radios del Perú en vivo y tu música de YouTube en playlists propias.
```

**Agrega a la descripción completa, después de «CIENTOS DE EMISORAS PERUANAS»:**
```
🎶 MÚSICA Y PLAYLISTS
Busca tus canciones favoritas, escúchalas con el reproductor oficial de YouTube y arma tus propias playlists. Descubre mixes de cumbia, salsa, rock en español, criollo, huayno y más.
```

**Cambia la última línea** «✅ Gratis, sin registro y sin publicidad.» por:
```
✅ Gratis y sin registro. La música se reproduce desde YouTube y, al salir de la app, sigue en una ventana flotante; la radio sigue sonando en segundo plano, incluso con la pantalla apagada.
```

**Notas de la versión `2.0.0 (3)`:**
```
<es-419>
¡Nueva versión! Diseño renovado con modo oscuro, Radios en Vivo y una pestaña de música: busca canciones, escúchalas con el reproductor de YouTube (también en ventana flotante mientras usas otras apps o con la pantalla bloqueada) y arma tus playlists en Mi Mix. Ahora en español, inglés y portugués, con radios de otros países y búsqueda por voz.
</es-419>
```

Las capturas de esta versión se reemplazaron en la 2.0.0 (3); ver abajo.

## Versión 2.0.0 (3): cuenta de Google

La cuenta es **opcional**: toda la app funciona sin iniciar sesión. Con «Continuar con Google» las playlists y las radios favoritas se guardan en la nube (Firebase) y llegan a cualquier teléfono con la misma cuenta. El perfil tiene foto (la de Google o una de la galería), nombre y apellido editables, correo y «Miembro desde». También se puede cerrar sesión y eliminar la cuenta desde la app.

### 1. Proyecto de Firebase (ya creado)

- Proyecto **Auralis** (`auralis-7a283`), plan gratuito Spark, en la misma cuenta de Google de Play Console.
- **Authentication:** proveedor **Google** activado (nombre público «Auralis», correo de asistencia abel.reynago@gmail.com).
- **Firestore:** edición Standard en `southamerica-west1` (Santiago), con las reglas de [`firestore.rules`](../firestore.rules) publicadas.
- **App de Android** `com.radiosperumix.app` con estas huellas SHA-1. Sin la huella correcta, Google rechaza el inicio de sesión («Google no reconoce esta versión de la app»):

  | Huella SHA-1 | Para qué sirve |
  | --- | --- |
  | `C2:B7:48:CB:8E:A8:6C:73:DD:D0:82:CB:2E:28:A2:92:78:31:73:7E` | Clave de firma de apps de Play (la app instalada desde Play) |
  | `86:DA:BB:8F:54:3B:D9:EA:E7:8A:7B:95:C2:43:28:AF:7A:F6:81:6E` y `CF:AD:A6:2A:8F:DD:8A:5E:7D:D6:B3:A7:34:2C:99:CA:5B:B9:A5:20` | Las otras claves de firma que muestra Play Console (poscuántica y anterior) |
  | `3A:8C:4E:55:D8:46:7C:58:D7:43:21:68:A6:9E:2F:82:0D:A9:A1:B3` | Clave de subida (un APK instalado a mano) |
  | `04:51:EF:4B:49:4F:E7:9F:DE:13:ED:25:20:DD:84:5D:86:32:8A:B8` | Depuración de esta PC (`flutter run`) |

  Si Play cambia la clave de firma, copia las huellas nuevas de Play Console → **Protegida con Play → Gestiona la firma de aplicaciones de Play** y agrégalas en Firebase → Configuración del proyecto → app de Android → **Agregar huella digital**.
- `firebase_config.json` (no se sube a GitHub) guarda la clave de la API, el ID de la app, el remitente, el ID del proyecto y el **ID de cliente web de OAuth** (Google Cloud → APIs y servicios → Credenciales → «Web client (auto created by Google Service)»). Los campos están en `firebase_config.example.json`.

### 2. 🔒 Recomendado: restringir la clave de Firebase

En Google Cloud (proyecto `auralis-7a283`) → **APIs y servicios → Credenciales → Android key (auto created by Firebase)**:
- **Restricciones de aplicaciones → Apps para Android:** `com.radiosperumix.app` con las huellas SHA-1 de la tabla.
- **Restricciones de API:** Identity Toolkit API, Token Service API, Cloud Firestore API, Firebase Installations API y Firebase App Check API.

### 3. Compilar

```
flutter build appbundle --release --dart-define-from-file=youtube_api.json --dart-define-from-file=firebase_config.json --obfuscate --split-debug-info=build/simbolos
```

### 4. 🔒 Cambios en «Contenido de la app»

| Sección | Qué cambia |
| --- | --- |
| **Política de privacidad** | Lleva la política nueva a `main` (con la sección «Cuenta de Google» y «Cómo eliminar tu cuenta») antes de enviar a revisión. |
| **Acceso a la app** | Todas las funciones se pueden usar sin iniciar sesión; el inicio de sesión es opcional y acepta cualquier cuenta de Google. Si Play pide instrucciones, escribe: «El inicio de sesión es opcional: toca Ajustes → Continuar con Google y usa cualquier cuenta de Google. Toda la app funciona sin cuenta.» |
| **Seguridad de los datos** | Además de lo de la música (búsquedas y ubicación aproximada, abajo), declara estos datos como **recopilados**, **no compartidos**, **opcionales** (solo si el usuario inicia sesión), **encriptados en tránsito** y que **el usuario puede pedir que se eliminen**:<br>• **Información personal → Nombre** — Funcionalidad de la app; Administración de la cuenta.<br>• **Información personal → Dirección de correo electrónico** — Funcionalidad de la app; Administración de la cuenta.<br>• **Información personal → ID de usuario** — Funcionalidad de la app; Administración de la cuenta.<br>• **Fotos y videos → Fotos** — solo la foto de perfil que el usuario elige; Funcionalidad de la app; Administración de la cuenta.<br>• **Actividad en la app → Otro contenido generado por el usuario** (playlists y radios favoritas) — Funcionalidad de la app.<br>Ninguno es de **procesamiento efímero**: se guardan en Firestore mientras exista la cuenta. |
| **Eliminación de la cuenta** | La app permite crear cuentas, así que Play pide un enlace para eliminarlas: `https://abelreyna.github.io/Auralis/privacidad.html#eliminar-cuenta`. La app también tiene **Mi cuenta → Eliminar cuenta**. |

### 5. Ficha de Play Store

**Agrega a la descripción completa, después de «MÚSICA Y PLAYLISTS»:**
```
☁️ TU MÚSICA EN TODOS TUS TELÉFONOS
Inicia sesión con Google (opcional) y tus playlists y radios favoritas se guardan en tu cuenta. Entra desde otro teléfono y las tendrás listas. Elige tu foto y tu nombre de perfil.

🧭 RECORRIDO GUIADO Y MANUAL
La primera vez, un recorrido corto te muestra para qué sirve cada botón. El manual de usuario está siempre en Ajustes.
```

**Cambia la última línea** por:
```
✅ Gratis y sin publicidad propia. Úsala sin cuenta o inicia sesión con Google para sincronizar. La música se reproduce desde YouTube y, al salir de la app, sigue en una ventana flotante; la radio sigue sonando en segundo plano, incluso con la pantalla apagada.
```

**Notas de la versión `2.0.0 (3)`** (reemplazan las de arriba):
```
<es-419>
¡Ahora somos Auralis! Diseño renovado con modo oscuro, Radios en Vivo, Mis favoritos y una pestaña de música para buscar canciones de YouTube y armar tus playlists. Inicia sesión con Google para tener tus playlists y favoritas en todos tus teléfonos. Incluye recorrido guiado, manual de usuario, radios de otros países, búsqueda por voz y español, inglés y portugués.
</es-419>
```

**Capturas:** las 6 de `screenshots/` ya son de Auralis, con el fondo violeta de la marca:
1. Radios en Vivo.
2. Reproductor de radio.
3. Buscar con géneros y radios recientes.
4. Música con los mixes.
5. Mis favoritos.
6. Modo claro.

Se suben todas en **Ficha de Play Store → Capturas de pantalla del teléfono**, reemplazando las de la versión 1.

**Servicio en primer plano:** la declaración pide un video. `play_store/video-servicio-primer-plano.mp4` (no está en git) muestra:
1. La radio sonando.
2. La app en segundo plano.
3. Pausa y reproducción desde el Centro de control.

Súbelo a YouTube como «No listado» y pega el enlace en **Contenido de la aplicación → Permisos de servicios en primer plano → Reproducción de contenido multimedia**.

## Publicar actualizaciones

1. Sube el número de versión en `pubspec.yaml`, por ejemplo `version: 2.0.1+4`. El número después de `+` siempre debe aumentar. En Play, el nombre de la versión se escribe `2.0.1 (4)`.
2. Genera el paquete con la configuración de Firebase:
   ```
   flutter build appbundle --release --dart-define-from-file=firebase_config.json --obfuscate --split-debug-info=build/simbolos
   ```
3. Sube `build/app/outputs/bundle/release/app-release.aab` en Play Console.

## Versión 2.1.0 (5): velocidad, registro con correo y seguridad

Antes de enviarla a revisión:

1. Sigue los pasos de [SEGURIDAD.md](SEGURIDAD.md), en orden.
2. Lleva a `main` la política de privacidad y los Términos nuevos.
3. En **Seguridad de los datos** agrega **Información personal → Otra información** (la edad): recopilada, no compartida, opcional, encriptada en tránsito; Funcionalidad de la app y Administración de la cuenta. En los métodos de creación de cuenta marca también **nombre de usuario y contraseña**.
4. En **Acceso a la app** aclara que también se puede entrar con correo y contraseña, y que todo funciona sin cuenta.

## Versión 2.2.0 (7): solo radio

Se retiró la música de YouTube. Es la versión pensada para el primer lanzamiento a producción. Orden para publicarla:

1. Prueba la app instalada desde la prueba cerrada: radios, favoritas, cuenta, temporizador y «¿Es tu emisora?».
2. **Páginas web:** copia `play_store/web_2.2/*.html` sobre `docs/`, cambia `FECHA_DE_PUBLICACION` por la fecha y súbelo a `main`. Hasta entonces las páginas siguen describiendo la 2.1.1.
3. **Ficha:** pega los textos de [ficha_auralis.md](ficha_auralis.md) y sube la imagen destacada y las capturas nuevas.
4. **Contenido de la app** (revisa cada respuesta; la declaración es tuya):
   - **Anuncios:** pasa a **No**. Era Sí por los anuncios de YouTube; la app no tiene propios. Solo cuando ninguna pista activa tenga una versión con música.
   - **Seguridad de los datos:** quita las playlists y la búsqueda en YouTube. Sigue declarado el historial de búsqueda en la app, porque la búsqueda de una radio puede ir a Radio Browser, además de la ubicación aproximada (país), los datos de la cuenta y las favoritas.
   - **Clasificación del contenido:** vuelve a llenarla; ya no hay videos elegidos por el usuario.
5. **Producción:** elige los países y lanza primero a un porcentaje de usuarios.

Cuando nadie use la 2.1.1: borra las claves de YouTube, apaga el servidor de Cloudflare y quita `assets/data/musica_peru.json`.

## Riesgos a tener en cuenta

- **Marcas de las emisoras:** Google puede retirar la app si una emisora reclama por el uso de su nombre o logo. La descripción ya aclara que la app es un directorio independiente; si alguna emisora lo pide, sigue «Retirar una emisora» del [README](../README.md#retirar-una-emisora).
- **Streams caídos:** las URLs de las emisoras cambian con el tiempo. Revisa de vez en cuando que las del catálogo curado sigan sonando.

## Versión 2.1.1 (6): la búsqueda pasa por el servidor

La clave de YouTube ya no va dentro de la app: las búsquedas pasan por el servidor de Auralis en Cloudflare ([`server/`](../server/README.md)), que solo responde a la app instalada desde Play. Por eso un APK instalado por cable no puede buscar canciones.

No borres la clave «Auralis Android» mientras alguien use la 2.1.0 o una versión anterior.
