// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tabHome => 'Inicio';

  @override
  String get tabSearch => 'Buscar';

  @override
  String get tabLibrary => 'Mi Mix';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get modeRadios => 'Radios';

  @override
  String get modeMusic => 'Música';

  @override
  String get lightMode => 'Modo claro';

  @override
  String get darkMode => 'Modo oscuro';

  @override
  String get retry => 'Reintentar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Limpiar';

  @override
  String get clearFilters => 'Limpiar filtros';

  @override
  String get seeAll => 'Ver todo';

  @override
  String get close => 'Cerrar';

  @override
  String get play => 'Reproducir';

  @override
  String get pause => 'Pausar';

  @override
  String get stop => 'Detener';

  @override
  String get next => 'Siguiente';

  @override
  String get previous => 'Anterior';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get create => 'Crear';

  @override
  String get liveBadge => 'EN VIVO';

  @override
  String get liveShort => 'LIVE';

  @override
  String get youtube => 'YouTube';

  @override
  String get playlistButton => 'Playlist';

  @override
  String get stationsLoadError => 'No se pudieron cargar las emisoras';

  @override
  String get checkConnection =>
      'Revisa tu conexión a internet e inténtalo de nuevo.';

  @override
  String get liveRadios => 'Radios en Vivo';

  @override
  String get recommended => 'Recomendados';

  @override
  String stationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emisoras',
      one: '1 emisora',
    );
    return '$_temp0';
  }

  @override
  String get allStations => 'Todas las emisoras';

  @override
  String get noResults => 'Sin resultados';

  @override
  String get noStationsMatch =>
      'No hay emisoras que coincidan con tu búsqueda.';

  @override
  String get offlineNotice =>
      'Mostrando solo el catálogo principal. Desliza hacia abajo para volver a cargar todas las emisoras.';

  @override
  String get yourPlaylists => 'Tus playlists';

  @override
  String get recentlyPlayed => 'Escuchado recientemente';

  @override
  String get recentSearches => 'Búsquedas recientes';

  @override
  String get createFirstPlaylist => 'Crea tu primera playlist';

  @override
  String get createFirstPlaylistHint =>
      'Busca canciones y guárdalas con «+ Playlist».';

  @override
  String get allRegions => 'Todas las regiones';

  @override
  String get allGenres => 'Todos los géneros';

  @override
  String get newPlaylist => 'Nueva playlist';

  @override
  String get playlists => 'Playlists';

  @override
  String get noPlaylistsYet =>
      'Aún no tienes playlists. Busca canciones y toca «+» para guardarlas.';

  @override
  String get favoriteRadios => 'Radios favoritas';

  @override
  String get noFavoritesYet =>
      'Aún no tienes favoritas. Toca el corazón de una emisora para tenerla siempre a mano.';

  @override
  String get nowListening => 'Escuchando ahora';

  @override
  String get shareStation => 'Compartir emisora';

  @override
  String get addFavorite => 'Agregar a favoritos';

  @override
  String get removeFavorite => 'Quitar de favoritos';

  @override
  String get playlistNeedsSong =>
      '«+ Playlist» se activa cuando la emisora indica la canción que suena.';

  @override
  String get stationPlayError => 'No se pudo reproducir la emisora.';

  @override
  String get connecting => 'Conectando…';

  @override
  String get paused => 'En pausa';

  @override
  String get connectFailedTapRetry =>
      'No se pudo conectar · toca para reintentar';

  @override
  String get sleepTimer => 'Temporizador de apagado';

  @override
  String sleepTimerEndsIn(String time) {
    return 'Se apagará en $time';
  }

  @override
  String get sleepTimerTitle => 'Apagar la radio en…';

  @override
  String minutes(int minutes) {
    return '$minutes minutos';
  }

  @override
  String get cancelSleepTimer => 'Cancelar temporizador';

  @override
  String get lockScreen => 'Bloquear pantalla';

  @override
  String get unlockScreen => 'Desbloquear pantalla';

  @override
  String get holdToUnlockHint => 'Mantén presionado';

  @override
  String get holdLockToUnlock =>
      'Mantén presionado el candado para desbloquear';

  @override
  String get openPlayer => 'Abrir reproductor';

  @override
  String get closeMusic => 'Cerrar música';

  @override
  String get minimize => 'Minimizar';

  @override
  String get nowPlayingHeader => 'REPRODUCIENDO';

  @override
  String get shuffleOn => 'Activar aleatorio';

  @override
  String get shuffleOff => 'Desactivar aleatorio';

  @override
  String get shuffle => 'Aleatorio';

  @override
  String get repeatList => 'Repetir la lista';

  @override
  String get repeatSong => 'Repetir la canción';

  @override
  String get noRepeat => 'No repetir';

  @override
  String get repeatThisSong => 'Repetir esta canción';

  @override
  String get stopRepeating => 'Quitar repetir';

  @override
  String get youtubeMixNote => 'Mix de YouTube: las canciones pasan solas.';

  @override
  String get upNext => 'A continuación';

  @override
  String get addToPlaylist => 'Agregar a playlist';

  @override
  String alreadyInPlaylist(String name) {
    return 'Ya estaba en «$name»';
  }

  @override
  String addedToPlaylist(String name) {
    return 'Agregada a «$name»';
  }

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String get playlistNameHint => 'Nombre de la playlist';

  @override
  String get defaultPlaylistName => 'Mi playlist';

  @override
  String get playingOnRadio => 'Suena en la radio';

  @override
  String chooseRadioSong(String query) {
    return '«$query». Elige la canción para guardarla.';
  }

  @override
  String get songNotFoundOnYoutube => 'No se encontró esta canción en YouTube.';

  @override
  String get playlistOptions => 'Opciones de la playlist';

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get deletePlaylist => 'Eliminar playlist';

  @override
  String get deletePlaylistQuestion => '¿Eliminar playlist?';

  @override
  String deletePlaylistMessage(String name) {
    return 'Se eliminará «$name» de este teléfono. Las canciones siguen en YouTube.';
  }

  @override
  String get emptyPlaylist =>
      'Esta playlist está vacía. Busca canciones y toca «+» para agregarlas.';

  @override
  String get searchSongs => 'Buscar canciones';

  @override
  String get removeFromPlaylist => 'Quitar de la playlist';

  @override
  String get songOrArtistHint => 'Canción o artista';

  @override
  String get stationSearchHint => 'Buscar por nombre o frecuencia';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get searchUnavailable => 'Búsqueda no disponible';

  @override
  String get searchUnavailableMessage =>
      'Esta versión no tiene configurada la búsqueda de YouTube. Los mixes recomendados sí suenan.';

  @override
  String get searchFailed => 'No se pudo buscar';

  @override
  String get tryWith => 'Prueba con';

  @override
  String get youtubeNote =>
      'Las canciones vienen de YouTube y se ven en su reproductor. Al salir de la app siguen en una ventana flotante; con la pantalla apagada se pausan.';

  @override
  String get noSongResults => 'Prueba con otro nombre de canción o artista.';

  @override
  String get searchResults => 'Resultados';

  @override
  String get voiceSearch => 'Buscar por voz';

  @override
  String get voicePromptMusic => 'Di una canción o artista';

  @override
  String get voicePromptRadio => 'Di el nombre de una emisora';

  @override
  String get voiceUnavailable =>
      'La búsqueda por voz no está disponible en este teléfono.';

  @override
  String playMix(String title) {
    return 'Reproducir $title';
  }

  @override
  String get goToNowPlaying => 'Ir a lo que suena';

  @override
  String get youtubeMix => 'Mix de YouTube';

  @override
  String get loadingSongs => 'Cargando canciones…';

  @override
  String get newOrderEachTime => 'orden nuevo cada vez';

  @override
  String get shuffleAndPlay => 'Mezclar y reproducir';

  @override
  String get noMixSongs => 'No se encontraron canciones para este mix.';

  @override
  String searchInMix(String title) {
    return 'Buscar en $title';
  }

  @override
  String filteredSongCount(int shown, int total) {
    return '$shown de $total';
  }

  @override
  String get noMixMatches =>
      'Ninguna canción de esta categoría coincide con tu búsqueda.';

  @override
  String get settings => 'Ajustes';

  @override
  String get appearance => 'Apariencia';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get language => 'Idioma';

  @override
  String get languageAndCountry => 'Idioma y país';

  @override
  String get automatic => 'Automático';

  @override
  String automaticWith(String value) {
    return 'Automático · $value';
  }

  @override
  String get languageAutomaticHint => 'El idioma de tu teléfono';

  @override
  String get radioCountry => 'País de las radios';

  @override
  String get countryAutomaticHint => 'Según la red o el chip de tu teléfono';

  @override
  String get chooseCountry => 'Elige un país';

  @override
  String get searchCountry => 'Buscar país';

  @override
  String get noCountries => 'No se pudo cargar la lista de países.';

  @override
  String get shareApp => 'Compartir la app';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get about => 'Acerca de';

  @override
  String get aboutLegalese =>
      'Directorio independiente de radios. Los nombres, logos y transmisiones pertenecen a cada emisora. La música se reproduce con el reproductor oficial de YouTube.';

  @override
  String get youtubeMusic => 'Música de YouTube';

  @override
  String get youtubeTermsNote =>
      'Al buscar y escuchar música aceptas los Términos de servicio de YouTube. Google trata esos datos según su política de privacidad.';

  @override
  String get youtubeTerms => 'Términos de servicio de YouTube';

  @override
  String get googlePrivacy => 'Política de privacidad de Google';

  @override
  String couldNotOpen(String url) {
    return 'No se pudo abrir $url';
  }

  @override
  String get youtubeNotConfigured =>
      'La búsqueda de música no está disponible en esta versión. Los mixes recomendados sí suenan.';

  @override
  String get youtubeQuotaExceeded =>
      'Se alcanzó el límite diario de búsquedas de YouTube. Vuelve a intentarlo mañana; tus playlists y los mixes siguen sonando.';

  @override
  String get youtubeKeyRejected =>
      'YouTube no aceptó la búsqueda. Inténtalo más tarde o actualiza la app.';

  @override
  String get youtubeNetwork =>
      'No se pudo conectar con YouTube. Revisa tu conexión.';

  @override
  String noSongsForMix(String title) {
    return 'No se encontraron canciones para $title.';
  }

  @override
  String get songUnavailableSkipping =>
      'Canción no disponible; pasando a la siguiente…';

  @override
  String get songCannotPlay => 'Esta canción no se puede reproducir aquí.';

  @override
  String get sharedStationUnavailable =>
      'La emisora compartida ya no está disponible.';

  @override
  String stationConnectError(String name) {
    return 'No se pudo conectar con $name. Revisa tu conexión o intenta con otra emisora.';
  }

  @override
  String get theStation => 'la emisora';

  @override
  String get notificationChannelName => 'Reproducción de radio';

  @override
  String get notificationChannelDescription =>
      'Controles de la emisora que se está escuchando';

  @override
  String shareStationText(
    String details,
    String app,
    String link,
    String links,
  ) {
    return 'Estoy escuchando $details en $app 📻\nÁbrela en la app: $link\n\n¿Aún no tienes la app? Descárgala gratis:\n$links';
  }

  @override
  String shareAppText(String app, String links) {
    return 'Escucha radios en vivo de tu país y del mundo, y música de YouTube, con $app 📻\n\n$links';
  }

  @override
  String get genreNews => 'Noticias';

  @override
  String get genreSports => 'Deportes';

  @override
  String get genreReligious => 'Religiosa';

  @override
  String get genreCumbia => 'Cumbia';

  @override
  String get genreSalsa => 'Salsa';

  @override
  String get genreFolk => 'Folklore';

  @override
  String get genreUrban => 'Urbano';

  @override
  String get genreBallads => 'Baladas';

  @override
  String get genreLatin => 'Latina';

  @override
  String get genreClassical => 'Clásica';

  @override
  String get genreJazz => 'Jazz y blues';

  @override
  String get genreCountry => 'Country';

  @override
  String get genreElectronic => 'Electrónica';

  @override
  String get genreRockPop => 'Rock & Pop';

  @override
  String get genreVaried => 'Variado';

  @override
  String get tabFavorites => 'Favoritos';

  @override
  String get myFavorites => 'Mis favoritos';

  @override
  String get noFavoritesTitle => 'Tu lista está vacía';

  @override
  String get exploreRadios => 'Explorar radios';

  @override
  String addedToFavorites(String name) {
    return '$name está en Mis favoritos';
  }

  @override
  String get view => 'Ver';

  @override
  String get radioGenres => 'Géneros';

  @override
  String get genreFilterHint => 'Toca un género para ver sus radios';

  @override
  String genreSelected(String genre) {
    return '$genre, seleccionado';
  }

  @override
  String get developedBy => 'Desarrollada por';

  @override
  String get developerTitle => 'Ingeniero Industrial';

  @override
  String get supportContact => 'Soporte y contacto';

  @override
  String get supportHint => 'Escríbeme por cualquier consulta sobre la app.';

  @override
  String versionLabel(String version) {
    return 'Versión $version';
  }

  @override
  String get licenses => 'Licencias';
}
