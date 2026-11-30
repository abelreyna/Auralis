// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tabHome => 'Home';

  @override
  String get tabSearch => 'Search';

  @override
  String get tabLibrary => 'My Mix';

  @override
  String get tabSettings => 'Settings';

  @override
  String get modeRadios => 'Radio';

  @override
  String get modeMusic => 'Music';

  @override
  String get lightMode => 'Light mode';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get clear => 'Clear';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get seeAll => 'See all';

  @override
  String get close => 'Close';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get stop => 'Stop';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get create => 'Create';

  @override
  String get liveBadge => 'LIVE';

  @override
  String get liveShort => 'LIVE';

  @override
  String get youtube => 'YouTube';

  @override
  String get playlistButton => 'Playlist';

  @override
  String get stationsLoadError => 'Couldn\'t load the stations';

  @override
  String get checkConnection => 'Check your internet connection and try again.';

  @override
  String get liveRadios => 'Live Radio';

  @override
  String get recommended => 'Recommended';

  @override
  String stationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stations',
      one: '1 station',
    );
    return '$_temp0';
  }

  @override
  String get allStations => 'All stations';

  @override
  String get noResults => 'No results';

  @override
  String get noStationsMatch => 'No stations match your search.';

  @override
  String get offlineNotice =>
      'Showing only the main catalog. Pull down to reload all stations.';

  @override
  String get yourPlaylists => 'Your playlists';

  @override
  String get recentlyPlayed => 'Recently played';

  @override
  String get recentSearches => 'Recent searches';

  @override
  String get createFirstPlaylist => 'Create your first playlist';

  @override
  String get createFirstPlaylistHint =>
      'Search for songs and save them with “+ Playlist”.';

  @override
  String get allRegions => 'All regions';

  @override
  String get allGenres => 'All genres';

  @override
  String get newPlaylist => 'New playlist';

  @override
  String get playlists => 'Playlists';

  @override
  String get noPlaylistsYet =>
      'You don\'t have any playlists yet. Search for songs and tap “+” to save them.';

  @override
  String get favoriteRadios => 'Favorite stations';

  @override
  String get noFavoritesYet =>
      'No favorites yet. Tap the heart on a station to keep it close at hand.';

  @override
  String get nowListening => 'Now listening';

  @override
  String get shareStation => 'Share station';

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String get playlistNeedsSong =>
      '“+ Playlist” turns on when the station shows the song that\'s playing.';

  @override
  String get stationPlayError => 'Couldn\'t play the station.';

  @override
  String get connecting => 'Connecting…';

  @override
  String get paused => 'Paused';

  @override
  String get connectFailedTapRetry => 'Couldn\'t connect · tap to retry';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String sleepTimerEndsIn(String time) {
    return 'Turns off in $time';
  }

  @override
  String get sleepTimerTitle => 'Turn off the radio in…';

  @override
  String minutes(int minutes) {
    return '$minutes minutes';
  }

  @override
  String get cancelSleepTimer => 'Cancel timer';

  @override
  String get lockScreen => 'Lock screen';

  @override
  String get unlockScreen => 'Unlock screen';

  @override
  String get holdToUnlockHint => 'Press and hold';

  @override
  String get holdLockToUnlock => 'Press and hold the lock to unlock';

  @override
  String get openPlayer => 'Open player';

  @override
  String get closeMusic => 'Close music';

  @override
  String get minimize => 'Minimize';

  @override
  String get nowPlayingHeader => 'NOW PLAYING';

  @override
  String get shuffleOn => 'Turn on shuffle';

  @override
  String get shuffleOff => 'Turn off shuffle';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get repeatList => 'Repeat list';

  @override
  String get repeatSong => 'Repeat song';

  @override
  String get noRepeat => 'Don\'t repeat';

  @override
  String get repeatThisSong => 'Repeat this song';

  @override
  String get stopRepeating => 'Stop repeating';

  @override
  String get youtubeMixNote => 'YouTube mix: songs play one after another.';

  @override
  String get upNext => 'Up next';

  @override
  String get addToPlaylist => 'Add to playlist';

  @override
  String alreadyInPlaylist(String name) {
    return 'Already in “$name”';
  }

  @override
  String addedToPlaylist(String name) {
    return 'Added to “$name”';
  }

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get playlistNameHint => 'Playlist name';

  @override
  String get defaultPlaylistName => 'My playlist';

  @override
  String get playingOnRadio => 'Playing on the radio';

  @override
  String chooseRadioSong(String query) {
    return '“$query”. Choose the song to save it.';
  }

  @override
  String get songNotFoundOnYoutube => 'This song wasn\'t found on YouTube.';

  @override
  String get playlistOptions => 'Playlist options';

  @override
  String get rename => 'Rename';

  @override
  String get deletePlaylist => 'Delete playlist';

  @override
  String get deletePlaylistQuestion => 'Delete playlist?';

  @override
  String deletePlaylistMessage(String name) {
    return '“$name” will be deleted from this phone. The songs stay on YouTube.';
  }

  @override
  String get emptyPlaylist =>
      'This playlist is empty. Search for songs and tap “+” to add them.';

  @override
  String get searchSongs => 'Search songs';

  @override
  String get removeFromPlaylist => 'Remove from playlist';

  @override
  String get songOrArtistHint => 'Song or artist';

  @override
  String get stationSearchHint => 'Search by name or frequency';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get searchUnavailable => 'Search unavailable';

  @override
  String get searchUnavailableMessage =>
      'This version doesn\'t have YouTube search set up. The recommended mixes still play.';

  @override
  String get searchFailed => 'Couldn\'t search';

  @override
  String get tryWith => 'Try';

  @override
  String get youtubeNote =>
      'Songs come from YouTube and play in its player. When you leave the app they keep playing in a floating window; with the screen off they pause.';

  @override
  String get noSongResults => 'Try another song or artist name.';

  @override
  String get searchResults => 'Results';

  @override
  String get voiceSearch => 'Voice search';

  @override
  String get voicePromptMusic => 'Say a song or artist';

  @override
  String get voicePromptRadio => 'Say a station name';

  @override
  String get voiceUnavailable => 'Voice search isn\'t available on this phone.';

  @override
  String playMix(String title) {
    return 'Play $title';
  }

  @override
  String get goToNowPlaying => 'Go to what\'s playing';

  @override
  String get youtubeMix => 'YouTube mix';

  @override
  String get loadingSongs => 'Loading songs…';

  @override
  String get newOrderEachTime => 'new order every time';

  @override
  String get shuffleAndPlay => 'Shuffle and play';

  @override
  String get noMixSongs => 'No songs were found for this mix.';

  @override
  String searchInMix(String title) {
    return 'Search in $title';
  }

  @override
  String filteredSongCount(int shown, int total) {
    return '$shown of $total';
  }

  @override
  String get noMixMatches => 'No song in this category matches your search.';

  @override
  String get settings => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageAndCountry => 'Language and country';

  @override
  String get automatic => 'Automatic';

  @override
  String automaticWith(String value) {
    return 'Automatic · $value';
  }

  @override
  String get languageAutomaticHint => 'Your phone\'s language';

  @override
  String get radioCountry => 'Radio country';

  @override
  String get countryAutomaticHint => 'Based on your phone\'s network or SIM';

  @override
  String get chooseCountry => 'Choose a country';

  @override
  String get searchCountry => 'Search country';

  @override
  String get noCountries => 'Couldn\'t load the list of countries.';

  @override
  String get shareApp => 'Share the app';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get about => 'About';

  @override
  String get aboutLegalese =>
      'Independent radio directory. Station names, logos and streams belong to each station. Music plays in the official YouTube player.';

  @override
  String get youtubeMusic => 'YouTube music';

  @override
  String get youtubeTermsNote =>
      'By searching and listening to music you accept the YouTube Terms of Service. Google handles that data according to its privacy policy.';

  @override
  String get youtubeTerms => 'YouTube Terms of Service';

  @override
  String get googlePrivacy => 'Google Privacy Policy';

  @override
  String couldNotOpen(String url) {
    return 'Couldn\'t open $url';
  }

  @override
  String get youtubeNotConfigured =>
      'Music search isn\'t available in this version. The recommended mixes still play.';

  @override
  String get youtubeQuotaExceeded =>
      'The daily YouTube search limit was reached. Try again tomorrow; your playlists and the mixes keep playing.';

  @override
  String get youtubeKeyRejected =>
      'YouTube didn\'t accept the search. Try again later or update the app.';

  @override
  String get youtubeNetwork =>
      'Couldn\'t connect to YouTube. Check your connection.';

  @override
  String noSongsForMix(String title) {
    return 'No songs were found for $title.';
  }

  @override
  String get songUnavailableSkipping =>
      'Song unavailable; skipping to the next one…';

  @override
  String get songCannotPlay => 'This song can\'t be played here.';

  @override
  String get sharedStationUnavailable =>
      'The shared station is no longer available.';

  @override
  String stationConnectError(String name) {
    return 'Couldn\'t connect to $name. Check your connection or try another station.';
  }

  @override
  String get theStation => 'the station';

  @override
  String get notificationChannelName => 'Radio playback';

  @override
  String get notificationChannelDescription =>
      'Controls for the station you\'re listening to';

  @override
  String shareStationText(
    String details,
    String app,
    String link,
    String links,
  ) {
    return 'I\'m listening to $details on $app 📻\nOpen it in the app: $link\n\nDon\'t have the app yet? Get it free:\n$links';
  }

  @override
  String shareAppText(String app, String links) {
    return 'Listen to live radio from your country and around the world, plus YouTube music, with $app 📻\n\n$links';
  }

  @override
  String get genreNews => 'News';

  @override
  String get genreSports => 'Sports';

  @override
  String get genreReligious => 'Religious';

  @override
  String get genreCumbia => 'Cumbia';

  @override
  String get genreSalsa => 'Salsa';

  @override
  String get genreFolk => 'Folk';

  @override
  String get genreUrban => 'Urban';

  @override
  String get genreBallads => 'Ballads';

  @override
  String get genreLatin => 'Latin';

  @override
  String get genreClassical => 'Classical';

  @override
  String get genreJazz => 'Jazz & blues';

  @override
  String get genreCountry => 'Country';

  @override
  String get genreElectronic => 'Electronic';

  @override
  String get genreRockPop => 'Rock & Pop';

  @override
  String get genreVaried => 'Variety';

  @override
  String get tabFavorites => 'Favorites';

  @override
  String get myFavorites => 'My favorites';

  @override
  String get noFavoritesTitle => 'Your list is empty';

  @override
  String get exploreRadios => 'Explore radios';

  @override
  String addedToFavorites(String name) {
    return '$name is in My favorites';
  }

  @override
  String get view => 'View';

  @override
  String get radioGenres => 'Genres';

  @override
  String get genreFilterHint => 'Tap a genre to see its stations';

  @override
  String genreSelected(String genre) {
    return '$genre, selected';
  }

  @override
  String get developedBy => 'Developed by';

  @override
  String get developerTitle => 'Industrial Engineer';

  @override
  String get supportContact => 'Support and contact';

  @override
  String get supportHint => 'Write to me with any question about the app.';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get licenses => 'Licenses';
}
