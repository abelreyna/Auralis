<div align="center">

<img src="assets/icon/icon.png" alt="Ícono de Auralis" width="128">

# Auralis

</div>

Auralis (antes **Radios Perú Mix**) es un directorio y reproductor de emisoras de radio en vivo del Perú y del mundo, para **Android** e **iOS**. Está en español, inglés y portugués. Está hecho con **Flutter**.

## Funcionalidades

- **Idiomas:** español, inglés y portugués (`lib/l10n/*.arb`).
  - Por defecto la app usa el idioma del teléfono; si no es uno de esos tres, usa inglés.
  - En Ajustes → Idioma se puede elegir otro o volver a «Automático».
- **Radios de cada país:**
  - Por defecto se muestran las radios del país donde está el teléfono. El país sale de la red móvil o del chip y, si no hay, de la región del teléfono; no usa el GPS ni pide permisos. Si no se sabe, se usa Perú.
  - El botón con la bandera junto a «Radios en Vivo» (y Ajustes → País de las radios) abre la lista de países de Radio Browser, con buscador y la opción «Automático».
- **Catálogo híbrido** para el Perú: el JSON curado [`assets/data/radios_peru.json`](assets/data/radios_peru.json), servido desde GitHub, se combina con cientos de emisoras peruanas de [Radio Browser API](https://www.radio-browser.info/) sin duplicados. Los demás países usan solo Radio Browser, con las más escuchadas en «Radios en Vivo».
- **Reproducción en segundo plano** con Anterior, Play/Pausa, Siguiente y Cerrar en la notificación y en la pantalla de bloqueo. Cerrar detiene la radio y saca la app de Recientes.
- **Anterior, siguiente y al azar:** en el reproductor, la notificación, los auriculares y el auto. Recorren la lista donde se tocó la radio (Radios en Vivo, resultados, favoritas o todas las del país) y, si una no conecta, prueban otra, hasta tres. El botón de flechas cruzadas pone una al azar del país; después, Anterior vuelve a la de antes.
- **Radio sorpresa:** una radio al azar de cualquier parte del mundo.
- **Reconexión automática** si se corta internet, y **«Seguir escuchando»** con la última radio.
- **Metadatos en vivo (ICY)**: canción o programa en curso, en la app y en la notificación.
- **Buscador y filtros** por nombre, frecuencia, departamento/región y género.
- **Búsqueda por voz:** el micrófono de cada buscador abre el reconocimiento de voz del teléfono; lo dicho se escribe y se busca solo. Mientras se habla, la radio se pausa. La app no graba audio ni pide el permiso de micrófono.
- **Inicio y Buscar sin repetirse:** Inicio es para escuchar (Radios en Vivo y todas las emisoras del país). Buscar es para encontrar: el buscador, los géneros de radio (tarjetas con el brillo de cada género), las regiones y las radios escuchadas hace poco. Buscar está solo en la barra de abajo.
- **Mis favoritos:** la tercera pestaña, con las radios guardadas con el corazón.
- **Todo el mundo:** opción del selector de país (en Inicio y en Buscar) que busca por nombre en todos los países a la vez.
- **¿Es tu emisora?** En Ajustes y en el reproductor: abre un correo para que el dueño de una emisora pida cambios o su retiro (ver [Retirar una emisora](#retirar-una-emisora)).
- **Cuenta (opcional, Firebase), con Google o con correo:**
  - El registro con correo pide nombre, apellido, edad, correo y contraseña; cada campo se comprueba (`lib/core/validators.dart`) y hay que confirmar el correo para sincronizar.
  - «Continuar con Google» guarda las radios favoritas en la nube y las sincroniza entre teléfonos. Al iniciar sesión se juntan las de la cuenta con las del teléfono sin perder nada; después cada cambio se sube a los pocos segundos y los de otros teléfonos llegan solos.
  - **Mi cuenta:** foto de Google o una de la galería (selector de fotos de Android, sin permisos), nombre y apellido editables, correo, «Miembro desde», estado de la sincronización, cerrar sesión (con la opción de quitar los datos del teléfono) y eliminar la cuenta.
  - Sin `firebase_config.json` al compilar, la app funciona igual pero sin cuenta.
- **Primera vez:** una bienvenida con los beneficios, «Continuar con Google» o «Ahora no», y después un recorrido guiado que señala cada botón («Siguiente» / «Omitir»).
- **Manual de usuario** en Ajustes, con el botón para ver el recorrido otra vez.
- **Temporizador de apagado** de 15, 30, 45 o 60 minutos.
- **Diseño de vidrio con brillos de neón**, en modo oscuro (predeterminado), claro o según el sistema.
- **Compartir** la app o la emisora actual. El enlace `auralis://station/<id>` abre la app reproduciendo esa emisora (los de antes, `radiosperumix://station/<id>`, también).
- **Sin publicidad propia** ni SDK de anuncios.

## Versiones anteriores a la 2.2.0

Hasta la 2.1.1 la app tenía una sección de música. Su código está en la rama [`version-2.1.1`](https://github.com/abelreyna/Auralis/tree/version-2.1.1).

Esto queda **solo para quien aún use la 2.1.1** y se borra cuando nadie la tenga:

- `assets/data/musica_peru.json`: esa versión lo descarga de aquí.
- [`server/`](server/README.md), el servidor de Cloudflare, y sus claves.
- `CloudLibrary.oldPlaylists`: conserva las playlists de las cuentas, sin usarlas. En el teléfono, la app borra los datos de esa sección al abrirse.

## Requisitos

- Flutter 3.50 o superior (Dart 3.14). Desde Flutter 3.50 los widgets de Material vienen en el paquete `material_ui`.
- Android Studio con Android SDK para compilar en Android
- Xcode en macOS para compilar en iOS

## Cómo ejecutarlo

```bash
flutter pub get
flutter run --dart-define-from-file=firebase_config.json
```

`firebase_config.json` **no se sube a GitHub**:

- `firebase_config.json` guarda los datos del proyecto de Firebase (`auralis-7a283`) para las cuentas. Con `"FIREBASE_APP_CHECK": "true"` activa App Check (ver [seguridad](play_store/SEGURIDAD.md)). Cópialo de [`firebase_config.example.json`](firebase_config.example.json) y llénalo con los valores de la consola de Firebase (Configuración del proyecto → app de Android) y el ID de cliente web de OAuth. Sin él, la app funciona sin cuenta.

Las reglas de seguridad de Firestore están en [`firestore.rules`](firestore.rules): cada usuario solo lee y escribe `users/{uid}` (perfil) y `users/{uid}/library/main` (favoritas). Si cambian, publícalas en la consola de Firebase → Firestore → Reglas. Sus pruebas: `npm install` y `npm test` en `tool/reglas` (necesita Java).

Pruebas y análisis estático:

```bash
flutter analyze
flutter test
```

## Estructura

```text
lib/
├── main.dart                         # Audio en segundo plano, Provider, idioma, deep links
├── l10n/                             # Textos en español (plantilla), inglés y portugués; `flutter gen-l10n` genera el resto
├── core/
│   ├── constants.dart                # URLs, Radio Browser, límites y timers
│   ├── theme.dart                    # Colores de vidrio (GlassColors), neón por género, temas claro y oscuro
│   ├── text_utils.dart               # Normalización de texto (búsqueda sin tildes)
│   └── station_classifier.dart       # Deduce región, género y frecuencia de Radio Browser
├── models/                           # Station, StationBlocklist, RadioCountry y la cuenta (account.dart)
├── services/
│   ├── radio_api_service.dart        # Servicio híbrido GitHub JSON + Radio Browser API, y lista de países
│   ├── device_service.dart           # País del teléfono, nombres de países y búsqueda por voz (MainActivity.kt)
│   ├── remote_json_loader.dart       # Red → caché → JSON empaquetado (radios y emisoras retiradas)
│   ├── audio_handler.dart            # just_audio + audio_service, notificación, errores y temporizador
│   ├── reconnector.dart              # Recupera la radio cuando se corta internet
│   ├── cache_store.dart              # Respuestas de internet guardadas en la carpeta de caché
│   ├── guarded_client.dart           # Cliente de red con servidores permitidos y límites
│   ├── storage_service.dart          # Favoritos, tema, recientes, cachés y la primera vez
│   ├── account_service.dart          # Contrato de la cuenta de Google y la nube (falso en las pruebas)
│   ├── firebase_account_service.dart # Google Sign-In, Firebase Auth y Cloud Firestore
│   ├── deep_link_service.dart        # Enlaces auralis://station/<id>
│   └── share_service.dart            # Textos y diálogo nativo para compartir
├── providers/
│   ├── language_provider.dart        # Idioma de la app (automático o elegido)
│   ├── radio_provider.dart           # Radio que suena, anterior/siguiente, favoritas y país
│   ├── account_provider.dart         # Inicio de sesión, perfil y sincronización con la nube
│   └── onboarding_provider.dart      # Bienvenida y recorrido guiado
└── ui/
    ├── shell/                        # AppShell (pestañas), ShellController y recorrido guiado
    ├── screens/                      # Inicio, Buscar, Favoritos, Ajustes, reproductor, Mi cuenta, bienvenida y manual
    └── widgets/                      # Vidrio, tarjetas, mini reproductor…
```

## Catálogo curado

Para agregar, destacar o corregir emisoras, edita [`assets/data/radios_peru.json`](assets/data/radios_peru.json) y súbelo a `main`. La app lo descarga desde:

```
https://raw.githubusercontent.com/abelreyna/Auralis/main/assets/data/radios_peru.json
```

> **Importante:** el enlace *Raw* solo funciona si el repositorio es **público**. Mientras sea privado, la app usa la copia del JSON empaquetada en la versión instalada.

Campos de cada emisora: `id` (único), `nombre`, `frecuencia`, `region` (departamento), `genero` (Noticias, Deportes, Cumbia, Salsa, Rock & Pop, Folklore, Baladas, Urbano o Variado; la app también usa Religiosa, Latina, Clásica, Jazz, Country y Electrónica para las radios de otros países), `url_stream`, `url_logo` y `es_destacada`. Los géneros se escriben en español y la app los traduce.

## Retirar una emisora

Si el dueño de una emisora pide retirarla, confirma que la representa y agrégala a [`assets/data/emisoras_bloqueadas.json`](assets/data/emisoras_bloqueadas.json) en `main`. No hace falta publicar otra versión: cada teléfono lo aplica al abrir la app con internet (desde la 2.2.0).

- `ids`: identificador de la emisora, el que llega en el correo («Referencia»). Es lo más preciso.
- `nombres`: nombre completo, sin importar mayúsculas ni tildes. Retira las emisoras con ese nombre **en todos los países**.
- `servidores`: servidor de la transmisión, con sus subdominios. No uses servidores compartidos por varias emisoras.

```json
{"ids": ["rb_960e57c5-0601-11e8-ae97-52543be04c81"], "nombres": ["Radio Ejemplo"], "servidores": []}
```

Si está en `radios_peru.json`, quítala también de ahí: así deja de verse en las versiones anteriores. La misma emisora puede estar repetida en Radio Browser con otro id; búscala en la app después del cambio.

## Publicar en Google Play

- Identificador de la app: `com.radiosperumix.app`. No se puede cambiar una vez publicada.
- La guía paso a paso, la ficha de la tienda y los gráficos están en [play_store/](play_store/GUIA_PUBLICACION.md).
- **Firma:** `tool/crear_clave_subida.ps1` crea la clave de subida en `C:\Users\ADMIN\keys\` y escribe `android/key.properties`. Ninguno de los dos se sube a GitHub. Sin `key.properties`, la versión de release se firma con la clave de depuración.
- **Paquete para Play:**
  ```bash
  flutter build appbundle --release --dart-define-from-file=firebase_config.json --obfuscate --split-debug-info=build/simbolos
  ```
  El archivo queda en `build/app/outputs/bundle/release/app-release.aab`.
- **Ícono y pantalla de carga:** `tool/generar_graficos.ps1` dibuja las imágenes. Después, `dart run flutter_launcher_icons` y `dart run flutter_native_splash:create` las aplican a Android e iOS.
- **Imagen destacada:** `python tool/generar_imagen_destacada.py` dibuja `play_store/feature-graphic.png` con la marca Auralis (sin logos de emisoras).
- **Capturas de la ficha:** `tool/generar_promo.ps1` combina las capturas reales de `play_store/capturas_app/` con los textos de `tool/promo_textos.json`.
- **R8:** `android/app/proguard-rules.pro` conserva las clases de los plugins de audio. Sin esas reglas, la radio suena pero no aparece la notificación con los controles y Android puede cerrar la app en segundo plano.
- **Política de privacidad:** `docs/privacidad.html`, publicada con GitHub Pages desde la carpeta `/docs`. Incluye los datos de la cuenta y cómo eliminarla (`privacidad.html#eliminar-cuenta`, el enlace que pide Play).

## Pendiente para iOS

- Equipo de firma en Xcode y publicación en App Store.
- Reemplazar `AppConstants.appStoreUrl` por el enlace de App Store cuando la app esté publicada.
