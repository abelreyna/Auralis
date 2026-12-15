# 📻 Auralis

Auralis (antes **Radios Perú Mix**) es un directorio y reproductor de emisoras de radio en vivo del Perú y del mundo, con música de YouTube y playlists propias, para **Android** e **iOS**. Está en español, inglés y portugués. Está hecho con **Flutter**.

La especificación completa está en [documentacion_proyecto_radio.md](documentacion_proyecto_radio.md).

## Funcionalidades

- **Idiomas:** español, inglés y portugués (`lib/l10n/*.arb`).
  - Por defecto la app usa el idioma del teléfono; si no es uno de esos tres, usa inglés.
  - En Ajustes → Idioma se puede elegir otro o volver a «Automático».
  - Los mixes traen su título y descripción traducidos (`traducciones` en `musica_peru.json`).
- **Radios de cada país:**
  - Por defecto se muestran las radios del país donde está el teléfono. El país sale de la red móvil o del chip y, si no hay, de la región del teléfono; no usa el GPS ni pide permisos. Si no se sabe, se usa Perú.
  - El botón con la bandera junto a «Radios en Vivo» (y Ajustes → País de las radios) abre la lista de países de Radio Browser, con buscador y la opción «Automático».
  - La búsqueda de música de YouTube da prioridad a ese país y al idioma de la app.
- **Catálogo híbrido** para el Perú: el JSON curado [`assets/data/radios_peru.json`](assets/data/radios_peru.json), servido desde GitHub, se combina con cientos de emisoras peruanas de [Radio Browser API](https://www.radio-browser.info/) sin duplicados. Los demás países usan solo Radio Browser, con las más escuchadas en «Radios en Vivo».
- **Reproducción en segundo plano** con controles de Play/Pausa y Cerrar en la notificación y en la pantalla de bloqueo. Cerrar detiene la radio y saca la app de Recientes.
- **Metadatos en vivo (ICY)**: canción o programa en curso, en la app y en la notificación.
- **Buscador y filtros** por nombre, frecuencia, departamento/región y género.
- **Búsqueda por voz:** el micrófono de cada buscador abre el reconocimiento de voz del teléfono; lo dicho se escribe y se busca solo. Mientras se habla, la radio o la música se pausan. La app no graba audio ni pide el permiso de micrófono.
- **Inicio y Buscar sin repetirse:** Inicio es para escuchar (Radios en Vivo y todas las emisoras del país). Buscar es para encontrar: el buscador, los géneros de radio (tarjetas con el brillo de cada género), las regiones y las radios escuchadas hace poco. Buscar está solo en la barra de abajo.
- **Mis favoritos:** en modo Radios, la tercera pestaña es «Favoritos» con las radios guardadas con el corazón; en modo Música es «Mi Mix».
- **Cuenta (opcional, Firebase), con Google o con correo:**
  - El registro con correo pide nombre, apellido, edad, correo y contraseña; cada campo se comprueba (`lib/core/validators.dart`) y hay que confirmar el correo para sincronizar.
  - «Continuar con Google» guarda las playlists y las radios favoritas en la nube y las sincroniza entre teléfonos. Al iniciar sesión se juntan las de la cuenta con las del teléfono sin perder nada; después cada cambio se sube a los pocos segundos y los de otros teléfonos llegan solos.
  - **Mi cuenta:** foto de Google o una de la galería (selector de fotos de Android, sin permisos), nombre y apellido editables, correo, «Miembro desde», estado de la sincronización, cerrar sesión (con la opción de quitar los datos del teléfono) y eliminar la cuenta.
  - Sin `firebase_config.json` al compilar, la app funciona igual pero sin cuenta.
- **Primera vez:** una bienvenida con los beneficios, «Continuar con Google» o «Ahora no», y después un recorrido guiado que señala cada botón («Siguiente» / «Omitir»).
- **Manual de usuario** en Ajustes, con el botón para ver el recorrido otra vez.
- **Música (v2):** canciones de YouTube con su reproductor oficial.
  - **Recomendados:** 9 categorías (cumbia peruana, salsa, huaynos, baladas, bachata, rock en español, música criolla, urbano y pop en español) definidas en `assets/data/musica_peru.json`, que también se descarga de GitHub.
    - Cada categoría junta playlists de canales oficiales de artistas y disqueras, cuyos videos sí se pueden reproducir fuera de YouTube.
    - Suena en un orden distinto cada vez, sin dos canciones seguidas del mismo artista.
    - Al tocar la tarjeta se abre la lista de canciones de la categoría, con su propio buscador (también por voz) que filtra las canciones sin gastar cupo. El botón ▶ de la tarjeta la reproduce directamente.
  - **Búsqueda** con la API de datos de YouTube. En la pestaña Buscar, los Recomendados siguen a la vista debajo del buscador y las categorías que coinciden con la búsqueda pasan adelante.
  - **Mi Mix:** playlists propias e historial, guardados en el teléfono (y en la cuenta, si se inició sesión).
  - El video siempre se ve: a pantalla completa o en una ventana flotante de 200 × 200 dentro de la app.
  - Al salir de la app con una canción sonando, sigue en la ventana flotante de Android (picture-in-picture), con botones de anterior, pausa y siguiente. Con la pantalla apagada o la ventanita cerrada se pausa, porque YouTube no permite que su reproductor suene oculto (`lib/services/player_window.dart` y `MainActivity.kt`).
  - **Pantalla bloqueada:** con el candado del reproductor o de la ventanita, la música sigue en una pantalla negra con reloj, como un protector de pantalla. El video queda en el centro, la pantalla no se apaga sola y se respeta el brillo que el usuario tiene en el teléfono. Los toques se ignoran hasta mantener presionado el candado. Si se apaga la pantalla con el botón de encendido, la música se pausa.
  - **Repetir:** el mini reproductor tiene un botón Repetir: un toque repite la canción que suena (también en los mixes) y otro quita la repetición. El reproductor a pantalla completa además permite repetir la lista.
  - **Canciones bloqueadas:** si YouTube no deja reproducir una canción en la app (por derechos de autor, borrada o privada), se salta sola y se recuerda para no volver a ponerla en los mixes ni en la búsqueda. La búsqueda descarta además los videos que no se pueden ver en el país elegido.
  - La radio y la música nunca suenan a la vez.
- **Temporizador de apagado** de 15, 30, 45 o 60 minutos.
- **Diseño de vidrio con brillos de neón**, en modo oscuro (predeterminado), claro o según el sistema.
- **Compartir** la app o la emisora actual. El enlace `auralis://station/<id>` abre la app reproduciendo esa emisora (los de antes, `radiosperumix://station/<id>`, también).
- **Sin publicidad propia** ni SDK de AdMob (ver [Activar anuncios](#activar-anuncios-admob)). El reproductor de YouTube puede mostrar sus propios anuncios.

## Requisitos

- Flutter 3.50 o superior (Dart 3.14). Desde Flutter 3.50 los widgets de Material vienen en el paquete `material_ui`.
- Android Studio con Android SDK para compilar en Android
- Xcode en macOS para compilar en iOS

## Cómo ejecutarlo

```bash
flutter pub get
flutter run --dart-define-from-file=youtube_api.json --dart-define-from-file=firebase_config.json
```

Ninguno de los dos archivos **se sube a GitHub**:

- `youtube_api.json` guarda la clave de la API de YouTube o, mejor, la dirección del servidor propio ([`server/`](server/README.md)) en `YOUTUBE_PROXY_URL`: así la clave no va dentro de la app. Cópialo de [`youtube_api.example.json`](youtube_api.example.json); los pasos para crear la clave están en la [guía de publicación](play_store/GUIA_PUBLICACION.md). Sin clave, la app funciona, pero la búsqueda de música muestra «Búsqueda no disponible».
- `firebase_config.json` guarda los datos del proyecto de Firebase (`auralis-7a283`) para las cuentas. Con `"FIREBASE_APP_CHECK": "true"` activa App Check (ver [seguridad](play_store/SEGURIDAD.md)). Cópialo de [`firebase_config.example.json`](firebase_config.example.json) y llénalo con los valores de la consola de Firebase (Configuración del proyecto → app de Android) y el ID de cliente web de OAuth. Sin él, la app funciona sin cuenta.

Las reglas de seguridad de Firestore están en [`firestore.rules`](firestore.rules): cada usuario solo lee y escribe `users/{uid}` (perfil) y `users/{uid}/library/main` (playlists y favoritas). Si cambian, publícalas en la consola de Firebase → Firestore → Reglas. Sus pruebas: `npm install` y `npm test` en `tool/reglas` (necesita Java).

Pruebas y análisis estático:

```bash
flutter analyze
flutter test
```

## Estructura

```text
lib/
├── main.dart                         # Audio en segundo plano, Provider, idioma, deep links y exclusión radio/música
├── l10n/                             # Textos en español (plantilla), inglés y portugués; `flutter gen-l10n` genera el resto
├── core/
│   ├── constants.dart                # URLs, Radio Browser, YouTube, límites y timers
│   ├── theme.dart                    # Colores de vidrio (GlassColors), neón por género, temas claro y oscuro
│   ├── text_utils.dart               # Normalización de texto (búsqueda sin tildes)
│   └── station_classifier.dart       # Deduce región, género y frecuencia de Radio Browser
├── models/                           # Station, RadioCountry, Song, Playlist, MusicMix y la cuenta (account.dart)
├── services/
│   ├── radio_api_service.dart        # Servicio híbrido GitHub JSON + Radio Browser API, y lista de países
│   ├── device_service.dart           # País del teléfono, nombres de países y búsqueda por voz (MainActivity.kt)
│   ├── remote_json_loader.dart       # Red → caché → JSON empaquetado (radios y mixes)
│   ├── music_catalog_service.dart    # Mixes recomendados
│   ├── youtube_api_service.dart      # Búsqueda y playlists de YouTube, con caché y avisos de cupo
│   ├── music_video_controller.dart   # Contrato del reproductor de video (falso en las pruebas)
│   ├── youtube_video_controller.dart # Reproductor oficial de YouTube (youtube_player)
│   ├── audio_handler.dart            # just_audio + audio_service, errores de stream y Sleep Timer
│   ├── storage_service.dart          # Favoritos, tema, playlists, historial, cachés y la primera vez
│   ├── account_service.dart          # Contrato de la cuenta de Google y la nube (falso en las pruebas)
│   ├── firebase_account_service.dart # Google Sign-In, Firebase Auth y Cloud Firestore
│   ├── deep_link_service.dart        # Enlaces auralis://station/<id>
│   └── share_service.dart            # Textos y diálogo nativo para compartir
├── providers/
│   ├── language_provider.dart        # Idioma de la app (automático o elegido)
│   ├── radio_provider.dart           # Estado de la radio, favoritas y país de las radios
│   ├── music_provider.dart           # Búsqueda, playlists, cola, aleatorio y repetir
│   ├── account_provider.dart         # Inicio de sesión, perfil y sincronización con la nube
│   └── onboarding_provider.dart      # Bienvenida y recorrido guiado
└── ui/
    ├── shell/                        # AppShell (4 pestañas), capa del video, ShellController y recorrido guiado
    ├── screens/                      # Inicio, Buscar, Favoritos/Mi Mix, Playlist, mix, Ajustes, reproductor, Mi cuenta, bienvenida y manual
    └── widgets/                      # Vidrio, tarjetas, mini reproductor, hojas de playlist…
```

## Catálogo curado

Para agregar, destacar o corregir emisoras, edita [`assets/data/radios_peru.json`](assets/data/radios_peru.json) y súbelo a `main`. La app lo descarga desde:

```
https://raw.githubusercontent.com/abelreyna/Auralis/main/assets/data/radios_peru.json
```

> **Importante:** el enlace *Raw* solo funciona si el repositorio es **público**. Mientras sea privado, la app usa la copia del JSON empaquetada en la versión instalada.

Campos de cada emisora: `id` (único), `nombre`, `frecuencia`, `region` (departamento), `genero` (Noticias, Deportes, Cumbia, Salsa, Rock & Pop, Folklore, Baladas, Urbano o Variado; la app también usa Religiosa, Latina, Clásica, Jazz, Country y Electrónica para las radios de otros países), `url_stream`, `url_logo` y `es_destacada`. Los géneros se escriben en español y la app los traduce.

## Mixes recomendados

[`assets/data/musica_peru.json`](assets/data/musica_peru.json) funciona igual que el catálogo de radios: se descarga de GitHub y, si no hay conexión, se usa la copia empaquetada.

Cada mix tiene estos campos:
- `id`: único.
- `titulo` y `descripcion`, en español. La descripción nombra artistas que de verdad están en sus playlists.
- `traducciones`: título y descripción en otros idiomas, por ejemplo `{"en": {"titulo": "…", "descripcion": "…"}, "pt": {…}}`. Si falta una, se muestra la de español.
- `color`: en formato hexadecimal, para el brillo de la tarjeta.
- `fuentes`: IDs de playlists públicas de YouTube.
  - La app junta sus canciones (hasta 50 por playlist) y descarta las repetidas, las de menos de 1:30 o más de 10 minutos y las que YouTube ya bloqueó.
  - Cada playlist cuesta 2 unidades del cupo diario de 10 000 y queda guardada 3 días en el teléfono (por país, porque lo que se puede ver cambia de un país a otro).
  - Conviene elegir playlists de canales oficiales de artistas y disqueras. Las subidas por terceros (mixes de DJ, recopilaciones) suelen estar bloqueadas fuera de YouTube por derechos de autor.
- `playlist_id`: formato anterior, con una sola playlist; se suma a `fuentes`.
- `consulta`: la búsqueda que se usa si el mix no tiene playlists. Cada vez cuesta 100 unidades del cupo.

Sin clave de YouTube, sin cupo o sin conexión con la API, el mix suena igual: una de sus playlists se reproduce en el reproductor de YouTube, en aleatorio.

## Publicar en Google Play

- Identificador de la app: `com.radiosperumix.app`. No se puede cambiar una vez publicada.
- La guía paso a paso, la ficha de la tienda y los gráficos están en [play_store/](play_store/GUIA_PUBLICACION.md).
- **Firma:** `tool/crear_clave_subida.ps1` crea la clave de subida en `C:\Users\ADMIN\keys\` y escribe `android/key.properties`. Ninguno de los dos se sube a GitHub. Sin `key.properties`, la versión de release se firma con la clave de depuración.
- **Paquete para Play:**
  ```bash
  flutter build appbundle --release --dart-define-from-file=youtube_api.json --dart-define-from-file=firebase_config.json --obfuscate --split-debug-info=build/simbolos
  ```
  El archivo queda en `build/app/outputs/bundle/release/app-release.aab`.
- **Ícono y pantalla de carga:** `tool/generar_graficos.ps1` dibuja las imágenes. Después, `dart run flutter_launcher_icons` y `dart run flutter_native_splash:create` las aplican a Android e iOS.
- **Imagen destacada:** `python tool/generar_imagen_destacada.py` dibuja `play_store/feature-graphic.png` con la marca Auralis (sin logos de emisoras).
- **Capturas de la ficha:** `tool/generar_promo.ps1` combina las capturas reales de `play_store/capturas_app/` con los textos de `tool/promo_textos.json`.
- **R8:** `android/app/proguard-rules.pro` conserva las clases de los plugins de audio. Sin esas reglas, la radio suena pero no aparece la notificación con los controles y Android puede cerrar la app en segundo plano.
- **Política de privacidad:** `docs/privacidad.html`, publicada con GitHub Pages desde la carpeta `/docs`. Incluye la sección de YouTube que exigen sus políticas para desarrolladores, los datos de la cuenta de Google y cómo eliminarla (`privacidad.html#eliminar-cuenta`, el enlace que pide Play).

## Pendiente para iOS

- Equipo de firma en Xcode y publicación en App Store.
- Reemplazar `AppConstants.appStoreUrl` por el enlace de App Store cuando la app esté publicada.

## Activar anuncios (AdMob)

1. Agrega el SDK:
   ```bash
   flutter pub add google_mobile_ads
   ```
2. Agrega el ID de aplicación de AdMob en `AndroidManifest.xml` (`<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" .../>`) y en `Info.plist` (`GADApplicationIdentifier`).
3. En `main.dart`, inicializa con `MobileAds.instance.initialize()`. En `lib/ui/widgets/ad_space.dart`, carga un `BannerAd` y muéstralo con `AdWidget`. Después coloca `AdSpace` donde no tape el video de YouTube; por ejemplo, encima del mini reproductor, en `lib/ui/shell/app_shell.dart`.
4. Cambia `AppConstants.enableAds` a `true`.
5. Actualiza la política de privacidad y la sección de anuncios y datos en Play Console.
