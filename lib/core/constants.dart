/// Configuración global de Auralis.
///
/// Todo lo que pueda cambiar entre versiones (URLs, servidores, banderas de
/// monetización) se centraliza aquí para no tener que buscarlo en el código.
abstract final class AppConstants {
  static const String appName = 'Auralis';

  /// Créditos y soporte (Ajustes → Acerca de).
  static const String developerName = 'Juan Abel Reyna Gonzales';
  static const String supportEmail = 'abel.reynago@gmail.com';

  /// Logo de la app dentro de la app (Acerca de, bienvenida y manual).
  static const String logoAssetPath = 'assets/images/auralis_logo.png';

  /// Debe coincidir con `version` de `pubspec.yaml`.
  static const String appVersion = '2.2.0';

  /// Versión del recorrido guiado. Se sube cuando hay algo nuevo que contar:
  /// quien ya vio uno anterior ve solo el aviso de novedades.
  /// - 1 y 2: botones de la app y música de YouTube (hasta la 2.1.1).
  /// - 3: Auralis se dedica solo a la radio (2.2.0).
  static const int tourVersion = 3;

  // ---------------------------------------------------------------------------
  // Catálogo curado (JSON en GitHub)
  // ---------------------------------------------------------------------------

  /// Enlace *Raw* del catálogo curado. El repositorio debe ser **público** para
  /// que la app pueda descargarlo; si no responde se usa la última copia
  /// descargada y, en último caso, la versión empaquetada en [curatedAssetPath].
  static const String curatedJsonUrl =
      'https://raw.githubusercontent.com/abelreyna/Auralis/main/assets/data/radios_peru.json';

  /// Copia del catálogo incluida en la app (funciona sin conexión).
  static const String curatedAssetPath = 'assets/data/radios_peru.json';

  /// Emisoras retiradas (por ejemplo, porque su dueño lo pidió). Se descarga de
  /// GitHub, así que una emisora se retira sin publicar otra versión.
  static const String blocklistUrl =
      'https://raw.githubusercontent.com/abelreyna/Auralis/main/assets/data/emisoras_bloqueadas.json';
  static const String blocklistAssetPath =
      'assets/data/emisoras_bloqueadas.json';
  static const String blocklistCacheKey = 'emisoras-bloqueadas';

  /// Logos corregidos de emisoras de Radio Browser.
  static const String logosUrl =
      'https://raw.githubusercontent.com/abelreyna/Auralis/main/assets/data/logos_radios.json';
  static const String logosAssetPath = 'assets/data/logos_radios.json';
  static const String logosCacheKey = 'logos-radios';

  // ---------------------------------------------------------------------------
  // Límites
  // ---------------------------------------------------------------------------

  static const int maxFavorites = 1000;

  /// Firestore no acepta documentos de más de 1 MiB.
  static const int maxLibraryBytes = 900 * 1024;

  /// Radios escuchadas hace poco que se muestran en Buscar.
  static const int recentStationsLimit = 6;

  // ---------------------------------------------------------------------------
  // Radio Browser API
  // ---------------------------------------------------------------------------

  /// Servidores espejo de Radio Browser; se prueban en orden hasta que uno
  /// responda.
  static const List<String> radioBrowserHosts = [
    'de1.api.radio-browser.info',
    'fi1.api.radio-browser.info',
    'de2.api.radio-browser.info',
  ];

  /// Emisoras por descarga. Un país grande tiene miles (más de 10 MB), así que
  /// se traen por partes, de las más escuchadas a las menos.
  static const int radioBrowserLimit = 500;

  /// Emisoras que trae una búsqueda por nombre en el catálogo completo.
  static const int radioBrowserSearchLimit = 100;

  /// Tope de emisoras de un país en memoria. El país con más radios tiene unas
  /// 12 000.
  static const int maxStationsInMemory = 20000;

  /// Los catálogos guardados se usan sin ir a internet durante este tiempo. Al
  /// deslizar hacia abajo siempre se descargan de nuevo.
  static const Duration catalogCacheTtl = Duration(hours: 6);
  static const Duration stationSearchCacheTtl = Duration(days: 1);

  static const String curatedCacheKey = 'catalogo-curado';
  static const String countriesCacheKey = 'paises';

  /// País de las radios cuando no se puede saber dónde está el teléfono.
  static const String defaultCountryCode = 'PE';

  /// País del catálogo curado (`radios_peru.json`): sus radios se suman a las
  /// de Radio Browser solo cuando se eligen las radios de este país.
  static const String curatedCountryCode = 'PE';

  /// «Todo el mundo» en el selector de país: las radios de todos juntos.
  static const String worldCode = 'WORLD';

  /// Países que aparecen en el selector: los que tienen al menos estas radios
  /// en Radio Browser.
  static const int radioBrowserMinStations = 5;

  /// La lista de países cambia poco: se guarda una semana.
  static const Duration countriesCacheTtl = Duration(days: 7);

  /// Radio Browser pide identificar la app en cada petición.
  static const String userAgent = 'Auralis/2.0';
  static const Duration networkTimeout = Duration(seconds: 12);

  // ---------------------------------------------------------------------------
  // Compartir y enlaces profundos
  // ---------------------------------------------------------------------------

  static const String androidPackageId = 'com.radiosperumix.app';
  static const String iosBundleId = 'com.radiosperumix.app';

  /// Canal de `MainActivity.kt`: cerrar la app y leer datos del teléfono.
  static const String appChannelName = 'com.radiosperumix.app/app';

  /// Canal de `MainActivity.kt` para la búsqueda por voz.
  static const String voiceChannelName = 'com.radiosperumix.app/voice';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$androidPackageId';

  /// Enlace de App Store. Se deja vacío hasta publicar la app en iOS; mientras
  /// esté vacío no se incluye en los mensajes de compartir.
  static const String appStoreUrl = '';

  /// Política de privacidad publicada con GitHub Pages (carpeta `docs/`).
  /// Google Play exige enlazarla en la ficha y dentro de la app.
  static const String privacyPolicyUrl =
      'https://abelreyna.github.io/Auralis/privacidad.html';

  static const String termsUrl =
      'https://abelreyna.github.io/Auralis/terminos.html';

  /// Esquema propio: `auralis://station/<id>` abre la app y reproduce la
  /// emisora indicada.
  static const String deepLinkScheme = 'auralis';

  /// Esquema de cuando la app se llamaba Radios Perú Mix: los enlaces que ya
  /// se compartieron siguen funcionando.
  static const String legacyDeepLinkScheme = 'radiosperumix';
  static const String deepLinkStationHost = 'station';

  // ---------------------------------------------------------------------------
  // Monetización (AdMob)
  // ---------------------------------------------------------------------------

  /// Interruptor de anuncios. La v1.0 sale sin publicidad y sin el SDK de
  /// AdMob; el README explica cómo agregarlo y activar los banners.
  static const bool enableAds = false;

  // ---------------------------------------------------------------------------
  // Reproductor
  // ---------------------------------------------------------------------------

  /// Opciones del temporizador de apagado, en minutos.
  static const List<int> sleepTimerMinutes = [15, 30, 45, 60];

  /// Si una emisora no responde en este tiempo, se avisa.
  static const Duration connectTimeout = Duration(seconds: 20);

  /// Tras una pausa larga se reconecta el stream para volver al directo en
  /// lugar de continuar con audio atrasado del búfer.
  static const Duration liveResyncAfterPause = Duration(seconds: 30);

  /// Orden en que se muestran los géneros en los filtros. Se guardan en
  /// español; `genreLabel` los traduce.
  static const List<String> genreOrder = [
    'Noticias',
    'Deportes',
    'Cumbia',
    'Salsa',
    'Latina',
    'Rock & Pop',
    'Baladas',
    'Urbano',
    'Folklore',
    'Electrónica',
    'Clásica',
    'Jazz',
    'Country',
    'Religiosa',
    'Variado',
  ];
}
