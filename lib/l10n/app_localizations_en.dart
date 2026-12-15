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
  String catalogProgress(int loaded, int total) {
    return 'Loaded $loaded of the $total stations in the catalog, starting with the most played. Duplicates are shown only once.';
  }

  @override
  String get loadMoreStations => 'Load more stations';

  @override
  String get loadMoreFailed =>
      'Couldn\'t load more stations. Check your connection.';

  @override
  String get missingStation => 'Missing a station?';

  @override
  String get addStationTitle => 'Add a station';

  @override
  String get addStationBody =>
      'Stations come from Radio Browser, a public catalog that anyone can add stations to.\n\nIn its form, enter the name, the stream address, the country and the tags, such as “news” or “rock”: the category comes from them. Once the catalog publishes it, it will appear in Auralis when you refresh the list.';

  @override
  String get openRadioBrowser => 'Open Radio Browser';

  @override
  String get surpriseTitle => 'Surprise station';

  @override
  String get surpriseHint => 'A random one from anywhere in the world';

  @override
  String get surpriseFinding => 'Finding a station…';

  @override
  String get surpriseFailed => 'No station was found. Check your connection.';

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
  String get radioSearchTip =>
      'Type a station’s name or frequency, or pick a genre or a region. The stations you play will show up here.';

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
  String get yourCountry => 'Your country';

  @override
  String yourCountryWith(String country) {
    return 'Your country · $country';
  }

  @override
  String get yourCountryHint =>
      'The app always opens with this country. Change it in Settings.';

  @override
  String get homeCountryHint =>
      'Auralis will always open with this country\'s stations. From Home you can explore others without changing it.';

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

  @override
  String get account => 'Account';

  @override
  String get myAccount => 'My account';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get accountBenefitsTitle => 'Your music on all your phones';

  @override
  String get accountBenefits =>
      'Sign in and your playlists and favorite radios are saved to your account. Sign in on another phone and they will be ready.';

  @override
  String get syncSynced => 'Synced';

  @override
  String get syncSyncing => 'Syncing…';

  @override
  String get syncError => 'Not synced. It will retry with your next change.';

  @override
  String get profile => 'Profile';

  @override
  String get firstName => 'First name';

  @override
  String get lastName => 'Last name';

  @override
  String get email => 'Email';

  @override
  String memberSince(String date) {
    return 'Member since $date';
  }

  @override
  String get changePhoto => 'Change photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get useGooglePhoto => 'Use my Google photo';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get savedInAccount => 'Saved in your account';

  @override
  String playlistCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return '$_temp0';
  }

  @override
  String favoriteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favorite stations',
      one: '1 favorite station',
    );
    return '$_temp0';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutMessage =>
      'Your playlists and favorites stay saved in your account. Should we also remove them from this phone?';

  @override
  String get signOutKeep => 'Keep them here';

  @override
  String get signOutClear => 'Remove them';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountMessage =>
      'Your profile and the playlists and favorites saved in the cloud will be deleted forever. What\'s on this phone stays. This can\'t be undone.';

  @override
  String get accountDeleted => 'Your account was deleted';

  @override
  String signedInAs(String name) {
    return 'Hi, $name! Your playlists and favorites are now saved to your account.';
  }

  @override
  String get signInNetworkError => 'No internet connection. Please try again.';

  @override
  String get signInConfigError =>
      'Google doesn\'t recognize this version of the app. Install it from Google Play.';

  @override
  String get accountActionFailed =>
      'Couldn\'t finish. Check your connection and try again.';

  @override
  String get accountDataNote =>
      'We store your name, age, email, photo, playlists and favorite radios only for your account and to sync them between your phones. You can delete your account whenever you want.';

  @override
  String get accountPhoto => 'Profile photo';

  @override
  String tourProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String get tourNext => 'Next';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourFinish => 'Done';

  @override
  String get tourWelcomeTitle => 'Let us show you around';

  @override
  String get tourWelcomeBody =>
      'A quick tour of each button. Tap \"Next\" to continue or \"Skip\" if you already know it.';

  @override
  String get tourModeTitle => 'Radio or music';

  @override
  String get tourModeBody =>
      'This button switches between live radio and your YouTube music. Home, Search and the third tab change with it.';

  @override
  String get tourAccountTitle => 'Your account';

  @override
  String get tourAccountBody =>
      'Your photo: change your photo and name here, and see that your playlists and favorites are saved to your account.';

  @override
  String get tourAccountSignedOutBody =>
      'Sign in here with Google or your email to save your playlists and favorites to your account and have them on any phone.';

  @override
  String get tourCountryTitle => 'Radio country';

  @override
  String get tourCountryBody =>
      'This button chooses which country the stations are from: yours or any other in the world. The app always opens with yours, which you change in Settings.';

  @override
  String get tourLiveTitle => 'Live radio';

  @override
  String get tourLiveBody =>
      'Tap a station to listen. Radio keeps playing even when you lock your phone, and you control it from the notification. Falling asleep to it? Set the sleep timer in the player and it turns off by itself.';

  @override
  String get tourVoiceTitle => 'Search and voice';

  @override
  String get tourVoiceBody =>
      'Search for a station or a song here: type it or tap the microphone and say it out loud. In Radio you also find genres, regions and the stations you played recently.';

  @override
  String get tourLibraryTitle => 'Favorites and My Mix';

  @override
  String get tourLibraryBody =>
      'In Radio this tab keeps your favorite stations (tap a station\'s heart). In Music it\'s My Mix: your playlists and what you played.';

  @override
  String get tourSettingsTitle => 'Settings';

  @override
  String get tourSettingsBody =>
      'Light or dark theme, language, country, your account and this user guide, in case you want to see it again.';

  @override
  String get tourImportant => 'Important';

  @override
  String get tourLockTitle => 'Lock with the padlock';

  @override
  String get tourLockBody =>
      'Going for a run, a walk or putting your phone in your pocket with music on? Don\'t use your phone\'s lock button: when the screen turns off, YouTube pauses the music. Tap the Auralis padlock above the video instead: the screen locks, nothing gets tapped by accident and the music keeps playing. To unlock, press and hold the padlock. Radio doesn\'t need it: it keeps playing even when you lock your phone.';

  @override
  String get tourLockPhoneLabel => 'Your phone\'s lock button';

  @override
  String get tourLockPhoneResult => 'Music pauses';

  @override
  String get tourLockAppLabel => 'Auralis padlock';

  @override
  String get tourLockAppResult => 'Music keeps playing';

  @override
  String get tourFloatingTitle => 'Music over other apps';

  @override
  String get tourFloatingBody =>
      'If you leave Auralis while a song is playing, the video keeps going in a floating window: chat, check your messages or browse without stopping the music. From that window you can skip songs, pause or lock with the padlock.';

  @override
  String get tourDoneTitle => 'All set!';

  @override
  String get tourDoneBody =>
      'With your Google account, your playlists and favorite stations are saved in the cloud: sign in on another phone and they\'ll be ready. And remember: to listen to music with your phone in your pocket, use the Auralis padlock, not the lock button. This tour is in Settings → User guide.';

  @override
  String get tourDoneBodyNoAccount =>
      'You know the basics. Remember: to listen to music with your phone in your pocket, use the Auralis padlock, not the lock button. This tour is in Settings → User guide.';

  @override
  String welcomeTitle(String appName) {
    return 'Welcome to $appName';
  }

  @override
  String get welcomeSubtitle =>
      'Live radio and your YouTube music, all in one place.';

  @override
  String get welcomeRadiosTitle => 'Live radio';

  @override
  String get welcomeRadiosBody =>
      'From Peru and around the world, playing even with the screen off.';

  @override
  String get welcomeMusicTitle => 'Your music';

  @override
  String get welcomeMusicBody =>
      'Mixes of official songs and your own playlists with anything you find on YouTube. With the padlock, your music keeps playing with your phone in your pocket.';

  @override
  String get welcomeCloudTitle => 'On all your phones';

  @override
  String get welcomeCloudBody =>
      'Sign in with Google: your playlists and favorites are saved to your account and wait for you on any phone.';

  @override
  String get notNow => 'Not now';

  @override
  String get getStarted => 'Get started';

  @override
  String get userManual => 'User guide';

  @override
  String get replayTour => 'Replay the tour';

  @override
  String get manualIntro =>
      'Everything you can do in Auralis. If you prefer, the guided tour shows you each button on screen.';

  @override
  String get manualRadiosTitle => 'Live radio';

  @override
  String get manualRadiosBody =>
      'On Home, with \"Radio\" selected, tap any station to listen. It keeps playing if you leave the app or turn off the screen, and you pause or stop it from the notification. Pull the list down to refresh it.';

  @override
  String get manualCountryTitle => 'Countries, genres and regions';

  @override
  String get manualCountryBody =>
      'On Home, the button with the flag lets you explore stations from other countries. The app always opens with your country, which you choose in Settings. “Surprise station” plays a random one from anywhere in the world. In Search, genres and regions filter the stations; tap them again to clear them.';

  @override
  String get manualMusicTitle => 'YouTube music';

  @override
  String get manualMusicBody =>
      'Choose \"Music\" at the top. Tap a mix to hear official songs non-stop, or search for any song. As YouTube requires, the video is always visible and pauses if you leave the app; when you leave it can continue in a small floating window.';

  @override
  String get manualSearchTitle => 'Search and voice search';

  @override
  String get manualSearchBody =>
      'In Search, type a station or song name, or tap the microphone and say it out loud. Before you search you see what is recent: in Radio, genres, regions and the stations you played recently; in Music, the mixes and your recent searches.';

  @override
  String get manualFavoritesTitle => 'My favorites';

  @override
  String get manualFavoritesBody =>
      'Tap a station\'s heart to save it. You\'ll find them in the Favorites tab while in Radio.';

  @override
  String get manualPlaylistsTitle => 'Playlists and My Mix';

  @override
  String get manualPlaylistsBody =>
      'With \"+ Playlist\" you save a song to your playlists, even the one playing on the radio. In My Mix you play them, in order or shuffled, and can reorder, rename or delete.';

  @override
  String get manualPlayerTitle => 'Player and sleep timer';

  @override
  String get manualPlayerBody =>
      'Tap the player at the bottom to open it. From there you share the station, add it to favorites or set the sleep timer so it turns off by itself.';

  @override
  String get manualLockTitle => 'Padlock: music in your pocket';

  @override
  String get manualLockBody =>
      'To listen to music while you run, walk or carry your phone in your pocket, use the Auralis padlock instead of your phone\'s lock button: with the screen off, YouTube pauses the music. The padlock is above the video, in the player and in the floating window. It locks the screen so nothing gets tapped by accident and the music keeps playing; the screen stays on at your phone\'s brightness. To unlock, press and hold the padlock.';

  @override
  String get manualAccountTitle => 'Your account';

  @override
  String get manualAccountBody =>
      'Sign in with Google or create an account with your email to save your playlists and favorite radios. On another phone, sign in with the same account and they will be ready. In My account you can change your photo, name and age, sign out or delete the account.';

  @override
  String get manualSettingsTitle => 'Settings';

  @override
  String get manualSettingsBody =>
      'Light or dark theme, language, radio country, share the app, privacy policy and About, with the support contact.';

  @override
  String get youtubeTooManySearches =>
      'You have made many new searches today. Your past searches, playlists and mixes still work; you can search more tomorrow.';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Create account';

  @override
  String get continueWithEmail => 'Continue with email';

  @override
  String get signUpSubtitle =>
      'Fill in your details. We will send you an email to confirm it is yours.';

  @override
  String get signInSubtitle =>
      'Sign in with the email and password of your Auralis account.';

  @override
  String get age => 'Age';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Repeat the password';

  @override
  String get passwordHint => 'At least 10 characters, with letters and numbers';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get forgotPassword => 'I forgot my password';

  @override
  String get passwordResetSent =>
      'If there is an account with that email, you will get a message to change the password. Check your spam folder too.';

  @override
  String get haveAccount => 'I already have an account';

  @override
  String get noAccountYet => 'I don\'t have an account yet';

  @override
  String get signUpLegal =>
      'By creating an account you accept the Terms of Service and the Privacy Policy.';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get fieldRequired => 'Fill in this field';

  @override
  String get fieldNameTooShort => 'Enter at least 2 letters';

  @override
  String get fieldNameTooLong => '40 letters at most';

  @override
  String get fieldNameInvalid => 'Use letters only, no numbers or symbols';

  @override
  String get fieldEmailInvalid => 'Enter a valid email, like name@mail.com';

  @override
  String get fieldAgeInvalid => 'Enter your age in years, numbers only';

  @override
  String get fieldAgeTooYoung => 'You must be at least 13';

  @override
  String get fieldPasswordTooShort => 'Use at least 10 characters';

  @override
  String get fieldPasswordTooLong => '128 characters at most';

  @override
  String get fieldPasswordNeedsBoth => 'Combine letters and numbers';

  @override
  String get fieldPasswordTooEasy =>
      'Easy to guess. Don\'t use your name, your email or sequences like 12345';

  @override
  String get fieldPasswordsDiffer => 'The passwords don\'t match';

  @override
  String get wrongCredentials => 'The email or password is incorrect.';

  @override
  String get emailInUse =>
      'The account could not be created with that email. If you already have one, sign in or use Google.';

  @override
  String get weakPassword => 'Choose a password that is harder to guess.';

  @override
  String get tooManyAttempts =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String get emailSignInUnavailable =>
      'Email sign-up is not available yet. Use Google in the meantime.';

  @override
  String get verifyEmailTitle => 'Confirm your email';

  @override
  String get verifyEmailBody =>
      'Open the link we sent you. Until then, your playlists and favorites stay on this phone only.';

  @override
  String get verifyEmailDone => 'I confirmed it';

  @override
  String get verifyEmailResend => 'Send again';

  @override
  String get verifyEmailSent =>
      'We sent you another email. Check your spam folder too.';

  @override
  String get verifyEmailWait =>
      'Wait a minute before asking for another email.';

  @override
  String get verifyEmailPending =>
      'Not confirmed yet. Open the link in the email and try again.';

  @override
  String get verifyEmailConfirmed =>
      'Email confirmed. Your playlists and favorites are now saved to your account.';

  @override
  String get syncFull =>
      'Your library is too big for the account. Remove some songs or playlists to sync again.';

  @override
  String get deleteAccountPassword => 'Enter your password to confirm';
}
