import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @tabHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get tabHome;

  /// No description provided for @tabSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get tabSearch;

  /// No description provided for @tabLibrary.
  ///
  /// In es, this message translates to:
  /// **'Mi Mix'**
  String get tabLibrary;

  /// No description provided for @tabSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get tabSettings;

  /// No description provided for @modeRadios.
  ///
  /// In es, this message translates to:
  /// **'Radios'**
  String get modeRadios;

  /// No description provided for @modeMusic.
  ///
  /// In es, this message translates to:
  /// **'Música'**
  String get modeMusic;

  /// No description provided for @lightMode.
  ///
  /// In es, this message translates to:
  /// **'Modo claro'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In es, this message translates to:
  /// **'Modo oscuro'**
  String get darkMode;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @clear.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get clear;

  /// No description provided for @clearFilters.
  ///
  /// In es, this message translates to:
  /// **'Limpiar filtros'**
  String get clearFilters;

  /// No description provided for @seeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get seeAll;

  /// No description provided for @close.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get close;

  /// No description provided for @play.
  ///
  /// In es, this message translates to:
  /// **'Reproducir'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get pause;

  /// No description provided for @stop.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get stop;

  /// No description provided for @next.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In es, this message translates to:
  /// **'Anterior'**
  String get previous;

  /// No description provided for @save.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get delete;

  /// No description provided for @create.
  ///
  /// In es, this message translates to:
  /// **'Crear'**
  String get create;

  /// No description provided for @liveBadge.
  ///
  /// In es, this message translates to:
  /// **'EN VIVO'**
  String get liveBadge;

  /// No description provided for @liveShort.
  ///
  /// In es, this message translates to:
  /// **'LIVE'**
  String get liveShort;

  /// No description provided for @youtube.
  ///
  /// In es, this message translates to:
  /// **'YouTube'**
  String get youtube;

  /// No description provided for @playlistButton.
  ///
  /// In es, this message translates to:
  /// **'Playlist'**
  String get playlistButton;

  /// No description provided for @stationsLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las emisoras'**
  String get stationsLoadError;

  /// No description provided for @checkConnection.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu conexión a internet e inténtalo de nuevo.'**
  String get checkConnection;

  /// No description provided for @liveRadios.
  ///
  /// In es, this message translates to:
  /// **'Radios en Vivo'**
  String get liveRadios;

  /// No description provided for @recommended.
  ///
  /// In es, this message translates to:
  /// **'Recomendados'**
  String get recommended;

  /// No description provided for @stationCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 emisora} other{{count} emisoras}}'**
  String stationCount(int count);

  /// No description provided for @allStations.
  ///
  /// In es, this message translates to:
  /// **'Todas las emisoras'**
  String get allStations;

  /// No description provided for @catalogProgress.
  ///
  /// In es, this message translates to:
  /// **'Se cargaron {loaded} de las {total} emisoras del catálogo, empezando por las más escuchadas. Las repetidas se muestran una sola vez.'**
  String catalogProgress(int loaded, int total);

  /// No description provided for @loadMoreStations.
  ///
  /// In es, this message translates to:
  /// **'Cargar más radios'**
  String get loadMoreStations;

  /// No description provided for @loadMoreFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar más radios. Revisa tu conexión.'**
  String get loadMoreFailed;

  /// No description provided for @missingStation.
  ///
  /// In es, this message translates to:
  /// **'¿Falta una radio?'**
  String get missingStation;

  /// No description provided for @addStationTitle.
  ///
  /// In es, this message translates to:
  /// **'Agregar una radio'**
  String get addStationTitle;

  /// No description provided for @addStationBody.
  ///
  /// In es, this message translates to:
  /// **'Las radios salen de Radio Browser, un catálogo público al que cualquiera puede sumar emisoras.\n\nEn su formulario (en inglés) escribe el nombre, la dirección del stream, el país y las etiquetas, como «news» o «rock»: de ellas sale la categoría. Cuando el catálogo la publique, aparecerá en Auralis al actualizar la lista.'**
  String get addStationBody;

  /// No description provided for @openRadioBrowser.
  ///
  /// In es, this message translates to:
  /// **'Abrir Radio Browser'**
  String get openRadioBrowser;

  /// No description provided for @surpriseTitle.
  ///
  /// In es, this message translates to:
  /// **'Radio sorpresa'**
  String get surpriseTitle;

  /// No description provided for @surpriseHint.
  ///
  /// In es, this message translates to:
  /// **'Una al azar de cualquier parte del mundo'**
  String get surpriseHint;

  /// No description provided for @surpriseFinding.
  ///
  /// In es, this message translates to:
  /// **'Buscando una radio…'**
  String get surpriseFinding;

  /// No description provided for @surpriseFailed.
  ///
  /// In es, this message translates to:
  /// **'No se encontró ninguna radio. Revisa tu conexión.'**
  String get surpriseFailed;

  /// No description provided for @noResults.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get noResults;

  /// No description provided for @noStationsMatch.
  ///
  /// In es, this message translates to:
  /// **'No hay emisoras que coincidan con tu búsqueda.'**
  String get noStationsMatch;

  /// No description provided for @offlineNotice.
  ///
  /// In es, this message translates to:
  /// **'Mostrando solo el catálogo principal. Desliza hacia abajo para volver a cargar todas las emisoras.'**
  String get offlineNotice;

  /// No description provided for @yourPlaylists.
  ///
  /// In es, this message translates to:
  /// **'Tus playlists'**
  String get yourPlaylists;

  /// No description provided for @recentlyPlayed.
  ///
  /// In es, this message translates to:
  /// **'Escuchado recientemente'**
  String get recentlyPlayed;

  /// No description provided for @recentSearches.
  ///
  /// In es, this message translates to:
  /// **'Búsquedas recientes'**
  String get recentSearches;

  /// No description provided for @createFirstPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera playlist'**
  String get createFirstPlaylist;

  /// No description provided for @createFirstPlaylistHint.
  ///
  /// In es, this message translates to:
  /// **'Busca canciones y guárdalas con «+ Playlist».'**
  String get createFirstPlaylistHint;

  /// No description provided for @allRegions.
  ///
  /// In es, this message translates to:
  /// **'Todas las regiones'**
  String get allRegions;

  /// No description provided for @allGenres.
  ///
  /// In es, this message translates to:
  /// **'Todos los géneros'**
  String get allGenres;

  /// No description provided for @newPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Nueva playlist'**
  String get newPlaylist;

  /// No description provided for @playlists.
  ///
  /// In es, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// No description provided for @noPlaylistsYet.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes playlists. Busca canciones y toca «+» para guardarlas.'**
  String get noPlaylistsYet;

  /// No description provided for @favoriteRadios.
  ///
  /// In es, this message translates to:
  /// **'Radios favoritas'**
  String get favoriteRadios;

  /// No description provided for @noFavoritesYet.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes favoritas. Toca el corazón de una emisora para tenerla siempre a mano.'**
  String get noFavoritesYet;

  /// No description provided for @nowListening.
  ///
  /// In es, this message translates to:
  /// **'Escuchando ahora'**
  String get nowListening;

  /// No description provided for @shareStation.
  ///
  /// In es, this message translates to:
  /// **'Compartir emisora'**
  String get shareStation;

  /// No description provided for @addFavorite.
  ///
  /// In es, this message translates to:
  /// **'Agregar a favoritos'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In es, this message translates to:
  /// **'Quitar de favoritos'**
  String get removeFavorite;

  /// No description provided for @playlistNeedsSong.
  ///
  /// In es, this message translates to:
  /// **'«+ Playlist» se activa cuando la emisora indica la canción que suena.'**
  String get playlistNeedsSong;

  /// No description provided for @stationPlayError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reproducir la emisora.'**
  String get stationPlayError;

  /// No description provided for @connecting.
  ///
  /// In es, this message translates to:
  /// **'Conectando…'**
  String get connecting;

  /// No description provided for @paused.
  ///
  /// In es, this message translates to:
  /// **'En pausa'**
  String get paused;

  /// No description provided for @connectFailedTapRetry.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar · toca para reintentar'**
  String get connectFailedTapRetry;

  /// No description provided for @sleepTimer.
  ///
  /// In es, this message translates to:
  /// **'Temporizador de apagado'**
  String get sleepTimer;

  /// No description provided for @sleepTimerEndsIn.
  ///
  /// In es, this message translates to:
  /// **'Se apagará en {time}'**
  String sleepTimerEndsIn(String time);

  /// No description provided for @sleepTimerTitle.
  ///
  /// In es, this message translates to:
  /// **'Apagar la radio en…'**
  String get sleepTimerTitle;

  /// No description provided for @minutes.
  ///
  /// In es, this message translates to:
  /// **'{minutes} minutos'**
  String minutes(int minutes);

  /// No description provided for @cancelSleepTimer.
  ///
  /// In es, this message translates to:
  /// **'Cancelar temporizador'**
  String get cancelSleepTimer;

  /// No description provided for @lockScreen.
  ///
  /// In es, this message translates to:
  /// **'Bloquear pantalla'**
  String get lockScreen;

  /// No description provided for @unlockScreen.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear pantalla'**
  String get unlockScreen;

  /// No description provided for @holdToUnlockHint.
  ///
  /// In es, this message translates to:
  /// **'Mantén presionado'**
  String get holdToUnlockHint;

  /// No description provided for @holdLockToUnlock.
  ///
  /// In es, this message translates to:
  /// **'Mantén presionado el candado para desbloquear'**
  String get holdLockToUnlock;

  /// No description provided for @openPlayer.
  ///
  /// In es, this message translates to:
  /// **'Abrir reproductor'**
  String get openPlayer;

  /// No description provided for @closeMusic.
  ///
  /// In es, this message translates to:
  /// **'Cerrar música'**
  String get closeMusic;

  /// No description provided for @minimize.
  ///
  /// In es, this message translates to:
  /// **'Minimizar'**
  String get minimize;

  /// No description provided for @nowPlayingHeader.
  ///
  /// In es, this message translates to:
  /// **'REPRODUCIENDO'**
  String get nowPlayingHeader;

  /// No description provided for @shuffleOn.
  ///
  /// In es, this message translates to:
  /// **'Activar aleatorio'**
  String get shuffleOn;

  /// No description provided for @shuffleOff.
  ///
  /// In es, this message translates to:
  /// **'Desactivar aleatorio'**
  String get shuffleOff;

  /// No description provided for @shuffle.
  ///
  /// In es, this message translates to:
  /// **'Aleatorio'**
  String get shuffle;

  /// No description provided for @repeatList.
  ///
  /// In es, this message translates to:
  /// **'Repetir la lista'**
  String get repeatList;

  /// No description provided for @repeatSong.
  ///
  /// In es, this message translates to:
  /// **'Repetir la canción'**
  String get repeatSong;

  /// No description provided for @noRepeat.
  ///
  /// In es, this message translates to:
  /// **'No repetir'**
  String get noRepeat;

  /// No description provided for @repeatThisSong.
  ///
  /// In es, this message translates to:
  /// **'Repetir esta canción'**
  String get repeatThisSong;

  /// No description provided for @stopRepeating.
  ///
  /// In es, this message translates to:
  /// **'Quitar repetir'**
  String get stopRepeating;

  /// No description provided for @youtubeMixNote.
  ///
  /// In es, this message translates to:
  /// **'Mix de YouTube: las canciones pasan solas.'**
  String get youtubeMixNote;

  /// No description provided for @upNext.
  ///
  /// In es, this message translates to:
  /// **'A continuación'**
  String get upNext;

  /// No description provided for @addToPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Agregar a playlist'**
  String get addToPlaylist;

  /// No description provided for @alreadyInPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Ya estaba en «{name}»'**
  String alreadyInPlaylist(String name);

  /// No description provided for @addedToPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Agregada a «{name}»'**
  String addedToPlaylist(String name);

  /// No description provided for @songCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 canción} other{{count} canciones}}'**
  String songCount(int count);

  /// No description provided for @playlistNameHint.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la playlist'**
  String get playlistNameHint;

  /// No description provided for @defaultPlaylistName.
  ///
  /// In es, this message translates to:
  /// **'Mi playlist'**
  String get defaultPlaylistName;

  /// No description provided for @playingOnRadio.
  ///
  /// In es, this message translates to:
  /// **'Suena en la radio'**
  String get playingOnRadio;

  /// No description provided for @chooseRadioSong.
  ///
  /// In es, this message translates to:
  /// **'«{query}». Elige la canción para guardarla.'**
  String chooseRadioSong(String query);

  /// No description provided for @songNotFoundOnYoutube.
  ///
  /// In es, this message translates to:
  /// **'No se encontró esta canción en YouTube.'**
  String get songNotFoundOnYoutube;

  /// No description provided for @playlistOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones de la playlist'**
  String get playlistOptions;

  /// No description provided for @rename.
  ///
  /// In es, this message translates to:
  /// **'Cambiar nombre'**
  String get rename;

  /// No description provided for @deletePlaylist.
  ///
  /// In es, this message translates to:
  /// **'Eliminar playlist'**
  String get deletePlaylist;

  /// No description provided for @deletePlaylistQuestion.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar playlist?'**
  String get deletePlaylistQuestion;

  /// No description provided for @deletePlaylistMessage.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará «{name}» de este teléfono. Las canciones siguen en YouTube.'**
  String deletePlaylistMessage(String name);

  /// No description provided for @emptyPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Esta playlist está vacía. Busca canciones y toca «+» para agregarlas.'**
  String get emptyPlaylist;

  /// No description provided for @searchSongs.
  ///
  /// In es, this message translates to:
  /// **'Buscar canciones'**
  String get searchSongs;

  /// No description provided for @removeFromPlaylist.
  ///
  /// In es, this message translates to:
  /// **'Quitar de la playlist'**
  String get removeFromPlaylist;

  /// No description provided for @songOrArtistHint.
  ///
  /// In es, this message translates to:
  /// **'Canción o artista'**
  String get songOrArtistHint;

  /// No description provided for @stationSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar por nombre o frecuencia'**
  String get stationSearchHint;

  /// No description provided for @clearSearch.
  ///
  /// In es, this message translates to:
  /// **'Borrar búsqueda'**
  String get clearSearch;

  /// No description provided for @searchUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda no disponible'**
  String get searchUnavailable;

  /// No description provided for @searchUnavailableMessage.
  ///
  /// In es, this message translates to:
  /// **'Esta versión no tiene configurada la búsqueda de YouTube. Los mixes recomendados sí suenan.'**
  String get searchUnavailableMessage;

  /// No description provided for @searchFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo buscar'**
  String get searchFailed;

  /// No description provided for @tryWith.
  ///
  /// In es, this message translates to:
  /// **'Prueba con'**
  String get tryWith;

  /// No description provided for @radioSearchTip.
  ///
  /// In es, this message translates to:
  /// **'Escribe el nombre o la frecuencia de una radio, o elige un género o una región. Las radios que escuches aparecerán aquí.'**
  String get radioSearchTip;

  /// No description provided for @youtubeNote.
  ///
  /// In es, this message translates to:
  /// **'Las canciones vienen de YouTube y se ven en su reproductor. Al salir de la app siguen en una ventana flotante; con la pantalla apagada se pausan.'**
  String get youtubeNote;

  /// No description provided for @noSongResults.
  ///
  /// In es, this message translates to:
  /// **'Prueba con otro nombre de canción o artista.'**
  String get noSongResults;

  /// No description provided for @searchResults.
  ///
  /// In es, this message translates to:
  /// **'Resultados'**
  String get searchResults;

  /// No description provided for @voiceSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar por voz'**
  String get voiceSearch;

  /// No description provided for @voicePromptMusic.
  ///
  /// In es, this message translates to:
  /// **'Di una canción o artista'**
  String get voicePromptMusic;

  /// No description provided for @voicePromptRadio.
  ///
  /// In es, this message translates to:
  /// **'Di el nombre de una emisora'**
  String get voicePromptRadio;

  /// No description provided for @voiceUnavailable.
  ///
  /// In es, this message translates to:
  /// **'La búsqueda por voz no está disponible en este teléfono.'**
  String get voiceUnavailable;

  /// No description provided for @playMix.
  ///
  /// In es, this message translates to:
  /// **'Reproducir {title}'**
  String playMix(String title);

  /// No description provided for @goToNowPlaying.
  ///
  /// In es, this message translates to:
  /// **'Ir a lo que suena'**
  String get goToNowPlaying;

  /// No description provided for @youtubeMix.
  ///
  /// In es, this message translates to:
  /// **'Mix de YouTube'**
  String get youtubeMix;

  /// No description provided for @loadingSongs.
  ///
  /// In es, this message translates to:
  /// **'Cargando canciones…'**
  String get loadingSongs;

  /// No description provided for @newOrderEachTime.
  ///
  /// In es, this message translates to:
  /// **'orden nuevo cada vez'**
  String get newOrderEachTime;

  /// No description provided for @shuffleAndPlay.
  ///
  /// In es, this message translates to:
  /// **'Mezclar y reproducir'**
  String get shuffleAndPlay;

  /// No description provided for @noMixSongs.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron canciones para este mix.'**
  String get noMixSongs;

  /// No description provided for @searchInMix.
  ///
  /// In es, this message translates to:
  /// **'Buscar en {title}'**
  String searchInMix(String title);

  /// No description provided for @filteredSongCount.
  ///
  /// In es, this message translates to:
  /// **'{shown} de {total}'**
  String filteredSongCount(int shown, int total);

  /// No description provided for @noMixMatches.
  ///
  /// In es, this message translates to:
  /// **'Ninguna canción de esta categoría coincide con tu búsqueda.'**
  String get noMixMatches;

  /// No description provided for @settings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @languageAndCountry.
  ///
  /// In es, this message translates to:
  /// **'Idioma y país'**
  String get languageAndCountry;

  /// No description provided for @automatic.
  ///
  /// In es, this message translates to:
  /// **'Automático'**
  String get automatic;

  /// No description provided for @automaticWith.
  ///
  /// In es, this message translates to:
  /// **'Automático · {value}'**
  String automaticWith(String value);

  /// No description provided for @languageAutomaticHint.
  ///
  /// In es, this message translates to:
  /// **'El idioma de tu teléfono'**
  String get languageAutomaticHint;

  /// No description provided for @radioCountry.
  ///
  /// In es, this message translates to:
  /// **'País de las radios'**
  String get radioCountry;

  /// No description provided for @yourCountry.
  ///
  /// In es, this message translates to:
  /// **'Tu país'**
  String get yourCountry;

  /// No description provided for @yourCountryWith.
  ///
  /// In es, this message translates to:
  /// **'Tu país · {country}'**
  String yourCountryWith(String country);

  /// No description provided for @yourCountryHint.
  ///
  /// In es, this message translates to:
  /// **'La app siempre abre con este país. Cámbialo en Ajustes.'**
  String get yourCountryHint;

  /// No description provided for @homeCountryHint.
  ///
  /// In es, this message translates to:
  /// **'Auralis siempre abrirá con las radios de este país. Desde Inicio puedes explorar otros sin cambiarlo.'**
  String get homeCountryHint;

  /// No description provided for @countryAutomaticHint.
  ///
  /// In es, this message translates to:
  /// **'Según la red o el chip de tu teléfono'**
  String get countryAutomaticHint;

  /// No description provided for @chooseCountry.
  ///
  /// In es, this message translates to:
  /// **'Elige un país'**
  String get chooseCountry;

  /// No description provided for @searchCountry.
  ///
  /// In es, this message translates to:
  /// **'Buscar país'**
  String get searchCountry;

  /// No description provided for @noCountries.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la lista de países.'**
  String get noCountries;

  /// No description provided for @shareApp.
  ///
  /// In es, this message translates to:
  /// **'Compartir la app'**
  String get shareApp;

  /// No description provided for @privacyPolicy.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad'**
  String get privacyPolicy;

  /// No description provided for @about.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get about;

  /// No description provided for @aboutLegalese.
  ///
  /// In es, this message translates to:
  /// **'Directorio independiente de radios. Los nombres, logos y transmisiones pertenecen a cada emisora. La música se reproduce con el reproductor oficial de YouTube.'**
  String get aboutLegalese;

  /// No description provided for @youtubeMusic.
  ///
  /// In es, this message translates to:
  /// **'Música de YouTube'**
  String get youtubeMusic;

  /// No description provided for @youtubeTermsNote.
  ///
  /// In es, this message translates to:
  /// **'Al buscar y escuchar música aceptas los Términos de servicio de YouTube. Google trata esos datos según su política de privacidad.'**
  String get youtubeTermsNote;

  /// No description provided for @youtubeTerms.
  ///
  /// In es, this message translates to:
  /// **'Términos de servicio de YouTube'**
  String get youtubeTerms;

  /// No description provided for @googlePrivacy.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad de Google'**
  String get googlePrivacy;

  /// No description provided for @couldNotOpen.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir {url}'**
  String couldNotOpen(String url);

  /// No description provided for @youtubeNotConfigured.
  ///
  /// In es, this message translates to:
  /// **'La búsqueda de música no está disponible en esta versión. Los mixes recomendados sí suenan.'**
  String get youtubeNotConfigured;

  /// No description provided for @youtubeQuotaExceeded.
  ///
  /// In es, this message translates to:
  /// **'Se alcanzó el límite diario de búsquedas de YouTube. Vuelve a intentarlo mañana; tus playlists y los mixes siguen sonando.'**
  String get youtubeQuotaExceeded;

  /// No description provided for @youtubeKeyRejected.
  ///
  /// In es, this message translates to:
  /// **'YouTube no aceptó la búsqueda. Inténtalo más tarde o actualiza la app.'**
  String get youtubeKeyRejected;

  /// No description provided for @youtubeNetwork.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar con YouTube. Revisa tu conexión.'**
  String get youtubeNetwork;

  /// No description provided for @noSongsForMix.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron canciones para {title}.'**
  String noSongsForMix(String title);

  /// No description provided for @songUnavailableSkipping.
  ///
  /// In es, this message translates to:
  /// **'Canción no disponible; pasando a la siguiente…'**
  String get songUnavailableSkipping;

  /// No description provided for @songCannotPlay.
  ///
  /// In es, this message translates to:
  /// **'Esta canción no se puede reproducir aquí.'**
  String get songCannotPlay;

  /// No description provided for @sharedStationUnavailable.
  ///
  /// In es, this message translates to:
  /// **'La emisora compartida ya no está disponible.'**
  String get sharedStationUnavailable;

  /// No description provided for @stationConnectError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar con {name}. Revisa tu conexión o intenta con otra emisora.'**
  String stationConnectError(String name);

  /// No description provided for @theStation.
  ///
  /// In es, this message translates to:
  /// **'la emisora'**
  String get theStation;

  /// No description provided for @notificationChannelName.
  ///
  /// In es, this message translates to:
  /// **'Reproducción de radio'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In es, this message translates to:
  /// **'Controles de la emisora que se está escuchando'**
  String get notificationChannelDescription;

  /// No description provided for @shareStationText.
  ///
  /// In es, this message translates to:
  /// **'Estoy escuchando {details} en {app} 📻\nÁbrela en la app: {link}\n\n¿Aún no tienes la app? Descárgala gratis:\n{links}'**
  String shareStationText(
    String details,
    String app,
    String link,
    String links,
  );

  /// No description provided for @shareAppText.
  ///
  /// In es, this message translates to:
  /// **'Escucha radios en vivo de tu país y del mundo, y música de YouTube, con {app} 📻\n\n{links}'**
  String shareAppText(String app, String links);

  /// No description provided for @genreNews.
  ///
  /// In es, this message translates to:
  /// **'Noticias'**
  String get genreNews;

  /// No description provided for @genreSports.
  ///
  /// In es, this message translates to:
  /// **'Deportes'**
  String get genreSports;

  /// No description provided for @genreReligious.
  ///
  /// In es, this message translates to:
  /// **'Religiosa'**
  String get genreReligious;

  /// No description provided for @genreCumbia.
  ///
  /// In es, this message translates to:
  /// **'Cumbia'**
  String get genreCumbia;

  /// No description provided for @genreSalsa.
  ///
  /// In es, this message translates to:
  /// **'Salsa'**
  String get genreSalsa;

  /// No description provided for @genreFolk.
  ///
  /// In es, this message translates to:
  /// **'Folklore'**
  String get genreFolk;

  /// No description provided for @genreUrban.
  ///
  /// In es, this message translates to:
  /// **'Urbano'**
  String get genreUrban;

  /// No description provided for @genreBallads.
  ///
  /// In es, this message translates to:
  /// **'Baladas'**
  String get genreBallads;

  /// No description provided for @genreLatin.
  ///
  /// In es, this message translates to:
  /// **'Latina'**
  String get genreLatin;

  /// No description provided for @genreClassical.
  ///
  /// In es, this message translates to:
  /// **'Clásica'**
  String get genreClassical;

  /// No description provided for @genreJazz.
  ///
  /// In es, this message translates to:
  /// **'Jazz y blues'**
  String get genreJazz;

  /// No description provided for @genreCountry.
  ///
  /// In es, this message translates to:
  /// **'Country'**
  String get genreCountry;

  /// No description provided for @genreElectronic.
  ///
  /// In es, this message translates to:
  /// **'Electrónica'**
  String get genreElectronic;

  /// No description provided for @genreRockPop.
  ///
  /// In es, this message translates to:
  /// **'Rock & Pop'**
  String get genreRockPop;

  /// No description provided for @genreVaried.
  ///
  /// In es, this message translates to:
  /// **'Variado'**
  String get genreVaried;

  /// No description provided for @tabFavorites.
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get tabFavorites;

  /// No description provided for @myFavorites.
  ///
  /// In es, this message translates to:
  /// **'Mis favoritos'**
  String get myFavorites;

  /// No description provided for @noFavoritesTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu lista está vacía'**
  String get noFavoritesTitle;

  /// No description provided for @exploreRadios.
  ///
  /// In es, this message translates to:
  /// **'Explorar radios'**
  String get exploreRadios;

  /// No description provided for @addedToFavorites.
  ///
  /// In es, this message translates to:
  /// **'{name} está en Mis favoritos'**
  String addedToFavorites(String name);

  /// No description provided for @view.
  ///
  /// In es, this message translates to:
  /// **'Ver'**
  String get view;

  /// No description provided for @radioGenres.
  ///
  /// In es, this message translates to:
  /// **'Géneros'**
  String get radioGenres;

  /// No description provided for @genreFilterHint.
  ///
  /// In es, this message translates to:
  /// **'Toca un género para ver sus radios'**
  String get genreFilterHint;

  /// No description provided for @genreSelected.
  ///
  /// In es, this message translates to:
  /// **'{genre}, seleccionado'**
  String genreSelected(String genre);

  /// No description provided for @developedBy.
  ///
  /// In es, this message translates to:
  /// **'Desarrollada por'**
  String get developedBy;

  /// No description provided for @developerTitle.
  ///
  /// In es, this message translates to:
  /// **'Ingeniero Industrial'**
  String get developerTitle;

  /// No description provided for @supportContact.
  ///
  /// In es, this message translates to:
  /// **'Soporte y contacto'**
  String get supportContact;

  /// No description provided for @supportHint.
  ///
  /// In es, this message translates to:
  /// **'Escríbeme por cualquier consulta sobre la app.'**
  String get supportHint;

  /// No description provided for @versionLabel.
  ///
  /// In es, this message translates to:
  /// **'Versión {version}'**
  String versionLabel(String version);

  /// No description provided for @licenses.
  ///
  /// In es, this message translates to:
  /// **'Licencias'**
  String get licenses;

  /// No description provided for @account.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get account;

  /// No description provided for @myAccount.
  ///
  /// In es, this message translates to:
  /// **'Mi cuenta'**
  String get myAccount;

  /// No description provided for @signInWithGoogle.
  ///
  /// In es, this message translates to:
  /// **'Continuar con Google'**
  String get signInWithGoogle;

  /// No description provided for @accountBenefitsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu música, en todos tus teléfonos'**
  String get accountBenefitsTitle;

  /// No description provided for @accountBenefits.
  ///
  /// In es, this message translates to:
  /// **'Inicia sesión y tus playlists y radios favoritas se guardan en tu cuenta. Entra desde otro teléfono y las tendrás listas.'**
  String get accountBenefits;

  /// No description provided for @syncSynced.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado'**
  String get syncSynced;

  /// No description provided for @syncSyncing.
  ///
  /// In es, this message translates to:
  /// **'Sincronizando…'**
  String get syncSyncing;

  /// No description provided for @syncError.
  ///
  /// In es, this message translates to:
  /// **'Sin sincronizar. Se reintentará con el próximo cambio.'**
  String get syncError;

  /// No description provided for @profile.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get profile;

  /// No description provided for @firstName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In es, this message translates to:
  /// **'Apellido'**
  String get lastName;

  /// No description provided for @email.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get email;

  /// No description provided for @memberSince.
  ///
  /// In es, this message translates to:
  /// **'Miembro desde {date}'**
  String memberSince(String date);

  /// No description provided for @changePhoto.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get changePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In es, this message translates to:
  /// **'Elegir de la galería'**
  String get chooseFromGallery;

  /// No description provided for @useGooglePhoto.
  ///
  /// In es, this message translates to:
  /// **'Usar la foto de Google'**
  String get useGooglePhoto;

  /// No description provided for @profileSaved.
  ///
  /// In es, this message translates to:
  /// **'Perfil guardado'**
  String get profileSaved;

  /// No description provided for @savedInAccount.
  ///
  /// In es, this message translates to:
  /// **'Guardado en tu cuenta'**
  String get savedInAccount;

  /// No description provided for @playlistCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 playlist} other{{count} playlists}}'**
  String playlistCount(int count);

  /// No description provided for @favoriteCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 radio favorita} other{{count} radios favoritas}}'**
  String favoriteCount(int count);

  /// No description provided for @signOut.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get signOut;

  /// No description provided for @signOutTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Cerrar sesión?'**
  String get signOutTitle;

  /// No description provided for @signOutMessage.
  ///
  /// In es, this message translates to:
  /// **'Tus playlists y favoritas siguen guardadas en tu cuenta. ¿También las quitamos de este teléfono?'**
  String get signOutMessage;

  /// No description provided for @signOutKeep.
  ///
  /// In es, this message translates to:
  /// **'Dejarlas aquí'**
  String get signOutKeep;

  /// No description provided for @signOutClear.
  ///
  /// In es, this message translates to:
  /// **'Quitarlas'**
  String get signOutClear;

  /// No description provided for @deleteAccount.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cuenta'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar tu cuenta?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán para siempre tu perfil y las playlists y favoritas guardadas en la nube. Lo que está en este teléfono se queda. No se puede deshacer.'**
  String get deleteAccountMessage;

  /// No description provided for @accountDeleted.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta se eliminó'**
  String get accountDeleted;

  /// No description provided for @signedInAs.
  ///
  /// In es, this message translates to:
  /// **'¡Hola, {name}! Tus playlists y favoritas ya se guardan en tu cuenta.'**
  String signedInAs(String name);

  /// No description provided for @signInNetworkError.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión a internet. Inténtalo otra vez.'**
  String get signInNetworkError;

  /// No description provided for @signInConfigError.
  ///
  /// In es, this message translates to:
  /// **'Google no reconoce esta versión de la app. Instálala desde Google Play.'**
  String get signInConfigError;

  /// No description provided for @accountActionFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo completar. Revisa tu conexión e inténtalo otra vez.'**
  String get accountActionFailed;

  /// No description provided for @accountDataNote.
  ///
  /// In es, this message translates to:
  /// **'Guardamos tu nombre, edad, correo, foto, playlists y radios favoritas solo para tu cuenta y para sincronizarlos entre tus teléfonos. Puedes eliminar tu cuenta cuando quieras.'**
  String get accountDataNote;

  /// No description provided for @accountPhoto.
  ///
  /// In es, this message translates to:
  /// **'Foto de perfil'**
  String get accountPhoto;

  /// No description provided for @tourProgress.
  ///
  /// In es, this message translates to:
  /// **'{current} de {total}'**
  String tourProgress(int current, int total);

  /// No description provided for @tourNext.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get tourNext;

  /// No description provided for @tourSkip.
  ///
  /// In es, this message translates to:
  /// **'Omitir'**
  String get tourSkip;

  /// No description provided for @tourFinish.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get tourFinish;

  /// No description provided for @tourWelcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Te mostramos la app'**
  String get tourWelcomeTitle;

  /// No description provided for @tourWelcomeBody.
  ///
  /// In es, this message translates to:
  /// **'Un recorrido corto por cada botón. Toca «Siguiente» para avanzar u «Omitir» si ya la conoces.'**
  String get tourWelcomeBody;

  /// No description provided for @tourModeTitle.
  ///
  /// In es, this message translates to:
  /// **'Radios o música'**
  String get tourModeTitle;

  /// No description provided for @tourModeBody.
  ///
  /// In es, this message translates to:
  /// **'Este botón cambia entre las radios en vivo y tu música de YouTube. Inicio, Buscar y la tercera pestaña cambian con él.'**
  String get tourModeBody;

  /// No description provided for @tourAccountTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta'**
  String get tourAccountTitle;

  /// No description provided for @tourAccountBody.
  ///
  /// In es, this message translates to:
  /// **'Tu foto: aquí cambias tu foto y tu nombre, y ves que tus playlists y favoritas están guardadas en tu cuenta.'**
  String get tourAccountBody;

  /// No description provided for @tourAccountSignedOutBody.
  ///
  /// In es, this message translates to:
  /// **'Aquí inicias sesión con Google o con tu correo para guardar tus playlists y favoritas en tu cuenta y tenerlas en cualquier teléfono.'**
  String get tourAccountSignedOutBody;

  /// No description provided for @tourCountryTitle.
  ///
  /// In es, this message translates to:
  /// **'País de las radios'**
  String get tourCountryTitle;

  /// No description provided for @tourCountryBody.
  ///
  /// In es, this message translates to:
  /// **'Este botón elige de qué país son las radios: el tuyo o cualquier otro del mundo. Al abrir la app vuelves siempre al tuyo, que se cambia en Ajustes.'**
  String get tourCountryBody;

  /// No description provided for @tourLiveTitle.
  ///
  /// In es, this message translates to:
  /// **'Radios en vivo'**
  String get tourLiveTitle;

  /// No description provided for @tourLiveBody.
  ///
  /// In es, this message translates to:
  /// **'Toca una radio para escucharla. La radio sí sigue sonando aunque bloquees el celular, y la controlas desde la notificación. ¿Te duermes escuchándola? En el reproductor pones el temporizador y se apaga sola.'**
  String get tourLiveBody;

  /// No description provided for @tourVoiceTitle.
  ///
  /// In es, this message translates to:
  /// **'Buscar y por voz'**
  String get tourVoiceTitle;

  /// No description provided for @tourVoiceBody.
  ///
  /// In es, this message translates to:
  /// **'Aquí buscas una radio o una canción: escríbela o toca el micrófono y dila en voz alta. En Radios también están los géneros, las regiones y las radios que escuchaste hace poco.'**
  String get tourVoiceBody;

  /// No description provided for @tourLibraryTitle.
  ///
  /// In es, this message translates to:
  /// **'Favoritos y Mi Mix'**
  String get tourLibraryTitle;

  /// No description provided for @tourLibraryBody.
  ///
  /// In es, this message translates to:
  /// **'En Radios esta pestaña guarda tus radios favoritas (toca el corazón de una radio). En Música es Mi Mix: tus playlists y lo que escuchaste.'**
  String get tourLibraryBody;

  /// No description provided for @tourSettingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get tourSettingsTitle;

  /// No description provided for @tourSettingsBody.
  ///
  /// In es, this message translates to:
  /// **'Tema claro u oscuro, idioma, país, tu cuenta y este manual de usuario, por si quieres verlo otra vez.'**
  String get tourSettingsBody;

  /// No description provided for @tourImportant.
  ///
  /// In es, this message translates to:
  /// **'Importante'**
  String get tourImportant;

  /// No description provided for @tourLockTitle.
  ///
  /// In es, this message translates to:
  /// **'Bloquea con el candado'**
  String get tourLockTitle;

  /// No description provided for @tourLockBody.
  ///
  /// In es, this message translates to:
  /// **'¿Vas a correr, caminar o guardar el celular en el bolsillo con música? No uses el botón de bloqueo de tu celular: al apagarse la pantalla, YouTube pausa la música. Toca el candado de Auralis, arriba del video: la pantalla se bloquea, nada se toca por accidente y la música sigue sonando. Para desbloquear, mantén presionado el candado. Con la radio no hace falta: suena aunque bloquees el celular.'**
  String get tourLockBody;

  /// No description provided for @tourLockPhoneLabel.
  ///
  /// In es, this message translates to:
  /// **'Botón de bloqueo del celular'**
  String get tourLockPhoneLabel;

  /// No description provided for @tourLockPhoneResult.
  ///
  /// In es, this message translates to:
  /// **'La música se pausa'**
  String get tourLockPhoneResult;

  /// No description provided for @tourLockAppLabel.
  ///
  /// In es, this message translates to:
  /// **'Candado de Auralis'**
  String get tourLockAppLabel;

  /// No description provided for @tourLockAppResult.
  ///
  /// In es, this message translates to:
  /// **'La música sigue sonando'**
  String get tourLockAppResult;

  /// No description provided for @tourFloatingTitle.
  ///
  /// In es, this message translates to:
  /// **'Música encima de otras apps'**
  String get tourFloatingTitle;

  /// No description provided for @tourFloatingBody.
  ///
  /// In es, this message translates to:
  /// **'Si sales de Auralis mientras suena una canción, el video sigue en una ventana flotante: puedes chatear, revisar tus mensajes o navegar sin dejar de escucharla. Desde esa ventana pasas de canción, pausas o bloqueas con el candado.'**
  String get tourFloatingBody;

  /// No description provided for @tourDoneTitle.
  ///
  /// In es, this message translates to:
  /// **'¡Todo listo!'**
  String get tourDoneTitle;

  /// No description provided for @tourDoneBody.
  ///
  /// In es, this message translates to:
  /// **'Con tu cuenta de Google, tus playlists y radios favoritas se guardan en la nube: inicia sesión en otro teléfono y las tendrás listas. Y recuerda: para escuchar música con el celular en el bolsillo, usa el candado de Auralis, no el botón de bloqueo. Este recorrido está en Ajustes → Manual de usuario.'**
  String get tourDoneBody;

  /// No description provided for @tourDoneBodyNoAccount.
  ///
  /// In es, this message translates to:
  /// **'Ya conoces lo principal. Recuerda: para escuchar música con el celular en el bolsillo, usa el candado de Auralis, no el botón de bloqueo. Este recorrido está en Ajustes → Manual de usuario.'**
  String get tourDoneBodyNoAccount;

  /// No description provided for @welcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Bienvenido a {appName}'**
  String welcomeTitle(String appName);

  /// No description provided for @welcomeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Radios en vivo y tu música de YouTube, en un solo lugar.'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeRadiosTitle.
  ///
  /// In es, this message translates to:
  /// **'Radios en vivo'**
  String get welcomeRadiosTitle;

  /// No description provided for @welcomeRadiosBody.
  ///
  /// In es, this message translates to:
  /// **'Del Perú y del mundo, sonando aunque apagues la pantalla.'**
  String get welcomeRadiosBody;

  /// No description provided for @welcomeMusicTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu música'**
  String get welcomeMusicTitle;

  /// No description provided for @welcomeMusicBody.
  ///
  /// In es, this message translates to:
  /// **'Mixes con canciones oficiales y playlists propias con lo que busques en YouTube. Con el candado, tu música sigue sonando con el celular en el bolsillo.'**
  String get welcomeMusicBody;

  /// No description provided for @welcomeCloudTitle.
  ///
  /// In es, this message translates to:
  /// **'En todos tus teléfonos'**
  String get welcomeCloudTitle;

  /// No description provided for @welcomeCloudBody.
  ///
  /// In es, this message translates to:
  /// **'Inicia sesión con Google: tus playlists y favoritas se guardan en tu cuenta y te esperan en cualquier teléfono.'**
  String get welcomeCloudBody;

  /// No description provided for @notNow.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get notNow;

  /// No description provided for @getStarted.
  ///
  /// In es, this message translates to:
  /// **'Empezar'**
  String get getStarted;

  /// No description provided for @userManual.
  ///
  /// In es, this message translates to:
  /// **'Manual de usuario'**
  String get userManual;

  /// No description provided for @replayTour.
  ///
  /// In es, this message translates to:
  /// **'Ver el recorrido otra vez'**
  String get replayTour;

  /// No description provided for @manualIntro.
  ///
  /// In es, this message translates to:
  /// **'Todo lo que puedes hacer en Auralis. Si prefieres, el recorrido guiado te muestra cada botón en la pantalla.'**
  String get manualIntro;

  /// No description provided for @manualRadiosTitle.
  ///
  /// In es, this message translates to:
  /// **'Radios en vivo'**
  String get manualRadiosTitle;

  /// No description provided for @manualRadiosBody.
  ///
  /// In es, this message translates to:
  /// **'En Inicio, con «Radios» elegido, toca cualquier radio para escucharla. Sigue sonando si sales de la app o apagas la pantalla, y la pausas o la detienes desde la notificación. Desliza la lista hacia abajo para actualizarla.'**
  String get manualRadiosBody;

  /// No description provided for @manualCountryTitle.
  ///
  /// In es, this message translates to:
  /// **'Países, géneros y regiones'**
  String get manualCountryTitle;

  /// No description provided for @manualCountryBody.
  ///
  /// In es, this message translates to:
  /// **'En Inicio, el botón con la bandera te deja explorar las radios de otros países. La app siempre abre con tu país, que eliges en Ajustes. Con «Radio sorpresa» suena una al azar de cualquier parte del mundo. En Buscar, los géneros y las regiones filtran las emisoras; tócalos otra vez para quitarlos.'**
  String get manualCountryBody;

  /// No description provided for @manualMusicTitle.
  ///
  /// In es, this message translates to:
  /// **'Música de YouTube'**
  String get manualMusicTitle;

  /// No description provided for @manualMusicBody.
  ///
  /// In es, this message translates to:
  /// **'Elige «Música» arriba. Toca un mix para escuchar canciones oficiales sin parar, o busca la que quieras. Como pide YouTube, el video siempre se ve y se pausa si sales de la app; al salir puede seguir en una ventanita flotante.'**
  String get manualMusicBody;

  /// No description provided for @manualSearchTitle.
  ///
  /// In es, this message translates to:
  /// **'Buscar y búsqueda por voz'**
  String get manualSearchTitle;

  /// No description provided for @manualSearchBody.
  ///
  /// In es, this message translates to:
  /// **'En Buscar escribe el nombre de una radio o de una canción, o toca el micrófono y dilo en voz alta. Antes de buscar ves lo reciente: en Radios, los géneros, las regiones y las radios que escuchaste hace poco; en Música, los mixes y tus búsquedas recientes.'**
  String get manualSearchBody;

  /// No description provided for @manualFavoritesTitle.
  ///
  /// In es, this message translates to:
  /// **'Mis favoritos'**
  String get manualFavoritesTitle;

  /// No description provided for @manualFavoritesBody.
  ///
  /// In es, this message translates to:
  /// **'Toca el corazón de una radio para guardarla. Las encuentras en la pestaña Favoritos cuando estás en Radios.'**
  String get manualFavoritesBody;

  /// No description provided for @manualPlaylistsTitle.
  ///
  /// In es, this message translates to:
  /// **'Playlists y Mi Mix'**
  String get manualPlaylistsTitle;

  /// No description provided for @manualPlaylistsBody.
  ///
  /// In es, this message translates to:
  /// **'Con «+ Playlist» guardas una canción en tus playlists, incluso la que suena en la radio. En Mi Mix las reproduces, en orden o aleatorio, y puedes reordenar, renombrar o eliminar.'**
  String get manualPlaylistsBody;

  /// No description provided for @manualPlayerTitle.
  ///
  /// In es, this message translates to:
  /// **'Reproductor y temporizador'**
  String get manualPlayerTitle;

  /// No description provided for @manualPlayerBody.
  ///
  /// In es, this message translates to:
  /// **'Toca el reproductor de abajo para abrirlo. Desde ahí compartes la radio, la marcas como favorita o pones el temporizador para que se apague sola.'**
  String get manualPlayerBody;

  /// No description provided for @manualLockTitle.
  ///
  /// In es, this message translates to:
  /// **'Candado: música en el bolsillo'**
  String get manualLockTitle;

  /// No description provided for @manualLockBody.
  ///
  /// In es, this message translates to:
  /// **'Para escuchar música mientras corres, caminas o llevas el celular en el bolsillo, usa el candado de Auralis y no el botón de bloqueo de tu celular: con la pantalla apagada, YouTube pausa la música. El candado está arriba del video, en el reproductor y en la ventana flotante. Bloquea la pantalla para que nada se toque por accidente y la música sigue sonando; la pantalla queda encendida con el brillo de tu celular. Para desbloquear, mantén presionado el candado.'**
  String get manualLockBody;

  /// No description provided for @manualAccountTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta'**
  String get manualAccountTitle;

  /// No description provided for @manualAccountBody.
  ///
  /// In es, this message translates to:
  /// **'Inicia sesión con Google o crea una cuenta con tu correo para guardar tus playlists y radios favoritas. En otro teléfono, entra con la misma cuenta y las tendrás listas. En Mi cuenta cambias tu foto, tu nombre y tu edad, cierras sesión o eliminas la cuenta.'**
  String get manualAccountBody;

  /// No description provided for @manualSettingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get manualSettingsTitle;

  /// No description provided for @manualSettingsBody.
  ///
  /// In es, this message translates to:
  /// **'Tema claro u oscuro, idioma, país de las radios, compartir la app, política de privacidad y Acerca de, con el contacto de soporte.'**
  String get manualSettingsBody;

  /// No description provided for @youtubeTooManySearches.
  ///
  /// In es, this message translates to:
  /// **'Ya hiciste muchas búsquedas nuevas hoy. Las que ya hiciste, tus playlists y los mixes siguen funcionando; mañana puedes buscar más.'**
  String get youtubeTooManySearches;

  /// No description provided for @signIn.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get signUp;

  /// No description provided for @continueWithEmail.
  ///
  /// In es, this message translates to:
  /// **'Continuar con correo'**
  String get continueWithEmail;

  /// No description provided for @signUpSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Completa tus datos. Te enviaremos un correo para confirmar que es tuyo.'**
  String get signUpSubtitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Entra con el correo y la contraseña de tu cuenta de Auralis.'**
  String get signInSubtitle;

  /// No description provided for @age.
  ///
  /// In es, this message translates to:
  /// **'Edad'**
  String get age;

  /// No description provided for @password.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In es, this message translates to:
  /// **'Repite la contraseña'**
  String get confirmPassword;

  /// No description provided for @passwordHint.
  ///
  /// In es, this message translates to:
  /// **'Al menos 10 caracteres, con letras y números'**
  String get passwordHint;

  /// No description provided for @showPassword.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In es, this message translates to:
  /// **'Ocultar contraseña'**
  String get hidePassword;

  /// No description provided for @forgotPassword.
  ///
  /// In es, this message translates to:
  /// **'Olvidé mi contraseña'**
  String get forgotPassword;

  /// No description provided for @passwordResetSent.
  ///
  /// In es, this message translates to:
  /// **'Si hay una cuenta con ese correo, te llegará un mensaje para cambiar la contraseña. Revisa también el correo no deseado.'**
  String get passwordResetSent;

  /// No description provided for @haveAccount.
  ///
  /// In es, this message translates to:
  /// **'Ya tengo cuenta'**
  String get haveAccount;

  /// No description provided for @noAccountYet.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tengo cuenta'**
  String get noAccountYet;

  /// No description provided for @signUpLegal.
  ///
  /// In es, this message translates to:
  /// **'Al crear la cuenta aceptas los Términos del Servicio y la Política de privacidad.'**
  String get signUpLegal;

  /// No description provided for @termsOfService.
  ///
  /// In es, this message translates to:
  /// **'Términos del Servicio'**
  String get termsOfService;

  /// No description provided for @fieldRequired.
  ///
  /// In es, this message translates to:
  /// **'Completa este campo'**
  String get fieldRequired;

  /// No description provided for @fieldNameTooShort.
  ///
  /// In es, this message translates to:
  /// **'Escribe al menos 2 letras'**
  String get fieldNameTooShort;

  /// No description provided for @fieldNameTooLong.
  ///
  /// In es, this message translates to:
  /// **'Máximo 40 letras'**
  String get fieldNameTooLong;

  /// No description provided for @fieldNameInvalid.
  ///
  /// In es, this message translates to:
  /// **'Usa solo letras, sin números ni símbolos'**
  String get fieldNameInvalid;

  /// No description provided for @fieldEmailInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe un correo válido, como nombre@correo.com'**
  String get fieldEmailInvalid;

  /// No description provided for @fieldAgeInvalid.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu edad en años, solo con números'**
  String get fieldAgeInvalid;

  /// No description provided for @fieldAgeTooYoung.
  ///
  /// In es, this message translates to:
  /// **'Debes tener al menos 13 años'**
  String get fieldAgeTooYoung;

  /// No description provided for @fieldPasswordTooShort.
  ///
  /// In es, this message translates to:
  /// **'Usa al menos 10 caracteres'**
  String get fieldPasswordTooShort;

  /// No description provided for @fieldPasswordTooLong.
  ///
  /// In es, this message translates to:
  /// **'Máximo 128 caracteres'**
  String get fieldPasswordTooLong;

  /// No description provided for @fieldPasswordNeedsBoth.
  ///
  /// In es, this message translates to:
  /// **'Combina letras y números'**
  String get fieldPasswordNeedsBoth;

  /// No description provided for @fieldPasswordTooEasy.
  ///
  /// In es, this message translates to:
  /// **'Es fácil de adivinar. No uses tu nombre, tu correo ni series como 12345'**
  String get fieldPasswordTooEasy;

  /// No description provided for @fieldPasswordsDiffer.
  ///
  /// In es, this message translates to:
  /// **'Las contraseñas no son iguales'**
  String get fieldPasswordsDiffer;

  /// No description provided for @wrongCredentials.
  ///
  /// In es, this message translates to:
  /// **'El correo o la contraseña no son correctos.'**
  String get wrongCredentials;

  /// No description provided for @emailInUse.
  ///
  /// In es, this message translates to:
  /// **'No se pudo crear la cuenta con ese correo. Si ya tienes una, inicia sesión o usa Google.'**
  String get emailInUse;

  /// No description provided for @weakPassword.
  ///
  /// In es, this message translates to:
  /// **'Elige una contraseña más difícil de adivinar.'**
  String get weakPassword;

  /// No description provided for @tooManyAttempts.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Espera unos minutos y vuelve a probar.'**
  String get tooManyAttempts;

  /// No description provided for @emailSignInUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El registro con correo todavía no está disponible. Usa Google mientras tanto.'**
  String get emailSignInUnavailable;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In es, this message translates to:
  /// **'Confirma tu correo'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In es, this message translates to:
  /// **'Abre el enlace que te enviamos. Hasta entonces, tus playlists y favoritas se quedan solo en este teléfono.'**
  String get verifyEmailBody;

  /// No description provided for @verifyEmailDone.
  ///
  /// In es, this message translates to:
  /// **'Ya lo confirmé'**
  String get verifyEmailDone;

  /// No description provided for @verifyEmailResend.
  ///
  /// In es, this message translates to:
  /// **'Enviar otra vez'**
  String get verifyEmailResend;

  /// No description provided for @verifyEmailSent.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos otro correo. Revisa también el correo no deseado.'**
  String get verifyEmailSent;

  /// No description provided for @verifyEmailWait.
  ///
  /// In es, this message translates to:
  /// **'Espera un minuto antes de pedir otro correo.'**
  String get verifyEmailWait;

  /// No description provided for @verifyEmailPending.
  ///
  /// In es, this message translates to:
  /// **'Todavía no está confirmado. Abre el enlace del correo y vuelve a probar.'**
  String get verifyEmailPending;

  /// No description provided for @verifyEmailConfirmed.
  ///
  /// In es, this message translates to:
  /// **'Correo confirmado. Tus playlists y favoritas ya se guardan en tu cuenta.'**
  String get verifyEmailConfirmed;

  /// No description provided for @syncFull.
  ///
  /// In es, this message translates to:
  /// **'Tu biblioteca es muy grande para la cuenta. Quita algunas canciones o playlists para volver a sincronizar.'**
  String get syncFull;

  /// No description provided for @deleteAccountPassword.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu contraseña para confirmar'**
  String get deleteAccountPassword;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
